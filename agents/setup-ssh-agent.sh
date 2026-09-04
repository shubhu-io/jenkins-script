#!/usr/bin/env bash
set -euo pipefail

# Setup Jenkins SSH Agent
# Usage: ./setup-ssh-agent.sh --host HOST --user USER --key KEY [options]
# Options:
#   --host HOST        Remote host IP/hostname
#   --port PORT        SSH port (default: 22)
#   --user USER        SSH user on remote host
#   --key PATH         Path to SSH private key
#   --name NAME        Agent name in Jenkins (default: hostname)
#   --labels LABELS    Comma-separated labels
#   --jenkins-url URL  Jenkins URL (default: http://localhost:8080)
#   --creds-user USER  Jenkins admin username (default: admin)
#   --creds-token TOKEN Jenkins admin API token

HOST=""
SSH_PORT=22
SSH_USER=""
SSH_KEY=""
AGENT_NAME=""
LABELS="linux remote"
JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
JENKINS_USER="${JENKINS_USER:-admin}"
JENKINS_TOKEN="${JENKINS_TOKEN:-}"
NUM_EXECUTORS=2
JAVA_PATH="/usr/bin/java"
REMOTE_WORKSPACE="/home/jenkins/agent"

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --host) HOST="$2"; shift 2 ;;
        --port) SSH_PORT="$2"; shift 2 ;;
        --user) SSH_USER="$2"; shift 2 ;;
        --key) SSH_KEY="$2"; shift 2 ;;
        --name) AGENT_NAME="$2"; shift 2 ;;
        --labels) LABELS="$2"; shift 2 ;;
        --jenkins-url) JENKINS_URL="$2"; shift 2 ;;
        --creds-user) JENKINS_USER="$2"; shift 2 ;;
        --creds-token) JENKINS_TOKEN="$2"; shift 2 ;;
        --num-executors) NUM_EXECUTORS="$2"; shift 2 ;;
        *) error "Unknown option: $1" ;;
    esac
done

validate_inputs() {
    [[ -z "${HOST}" ]] && error "--host is required"
    [[ -z "${SSH_USER}" ]] && error "--user is required"
    [[ -z "${SSH_KEY}" ]] && error "--key is required"
    [[ -z "${JENKINS_TOKEN}" ]] && error "--creds-token is required"
    [[ ! -f "${SSH_KEY}" ]] && error "SSH key not found: ${SSH_KEY}"
    AGENT_NAME="${AGENT_NAME:-${HOST}}"
}

test_ssh_connection() {
    log "Testing SSH connection to ${SSH_USER}@${HOST}..."
    ssh -i "${SSH_KEY}" -p "${SSH_PORT}" -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
        "${SSH_USER}@${HOST}" "echo 'SSH connection successful'" || error "Cannot connect to remote host"
    log "SSH connection OK"
}

install_java_on_remote() {
    log "Checking Java on remote host..."
    local java_check
    java_check=$(ssh -i "${SSH_KEY}" -p "${SSH_PORT}" -o StrictHostKeyChecking=no \
        "${SSH_USER}@${HOST}" "command -v java" 2>/dev/null || echo "")

    if [[ -z "${java_check}" ]]; then
        log "Installing Java on remote host..."
        ssh -i "${SSH_KEY}" -p "${SSH_PORT}" -o StrictHostKeyChecking=no \
            "${SSH_USER}@${HOST}" "
                if command -v yum &>/dev/null; then
                    sudo yum install -y java-17-openjdk java-17-openjdk-devel
                elif command -v apt-get &>/dev/null; then
                    sudo apt-get update && sudo apt-get install -y openjdk-17-jdk
                else
                    echo 'ERROR: Cannot install Java - unknown package manager'
                    exit 1
                fi
            "
        log "Java installed"
    else
        log "Java found: ${java_check}"
    fi
}

setup_remote_workspace() {
    log "Setting up remote workspace..."
    ssh -i "${SSH_KEY}" -p "${SSH_PORT}" -o StrictHostKeyChecking=no \
        "${SSH_USER}@${HOST}" "
            mkdir -p ${REMOTE_WORKSPACE}
            mkdir -p ${REMOTE_WORKSPACE}/bin
            mkdir -p ${REMOTE_WORKSPACE}/workspace
        "
}

download_agent_jar() {
    log "Downloading agent JAR on remote host..."
    ssh -i "${SSH_KEY}" -p "${SSH_PORT}" -o StrictHostKeyChecking=no \
        "${SSH_USER}@${HOST}" "
            curl -fsSL ${JENKINS_URL}/jnlpJars/agent.jar \
                -o ${REMOTE_WORKSPACE}/bin/agent.jar
        "
}

register_agent_in_jenkins() {
    log "Registering agent in Jenkins..."

    local node_xml
    node_xml=$(cat <<EOF
<slave>
    <name>${AGENT_NAME}</name>
    <description>Jenkins SSH agent - ${HOST}</description>
    <remoteFS>${REMOTE_WORKSPACE}</remoteFS>
    <numExecutors>${NUM_EXECUTORS}</numExecutors>
    <mode>NORMAL</mode>
    <retentionStrategy class="hudson.slaves.RetentionStrategy$Always"/>
    <launcher class="hudson.plugins.sshslaves.SSHLauncher">
        <host>${HOST}</host>
        <port>${SSH_PORT}</port>
        <credentialsId>agent-ssh-${AGENT_NAME}</credentialsId>
        <launchTimeoutSeconds>60</launchTimeoutSeconds>
        <maxNumRetries>3</maxNumRetries>
        <retryWaitTime>10</retryWaitTime>
        <sshHostKeyVerificationStrategy class="hudson.plugins.sshslaves.verifiers.KnownHostsFileKeyVerificationStrategy"/>
    </launcher>
    <label>${LABELS}</label>
    <nodeProperties/>
</slave>
EOF
)

    # Upload SSH credentials first
    java -jar /tmp/jenkins-cli.jar -s "${JENKINS_URL}" \
        -auth "${JENKINS_USER}:${JENKINS_TOKEN}" \
        create-credentials-by-xml system::system::'(jenkins.getFolder(null))' \
        -credentials \
        <<CRED_XML
<com.cloudbees.jenkins.plugins.sshcredentials.impl.BasicSSHUserPrivateKey plugin="ssh-credentials">
    <scope>GLOBAL</scope>
    <id>agent-ssh-${AGENT_NAME}</id>
    <description>SSH key for agent ${AGENT_NAME}</description>
    <username>${SSH_USER}</username>
    <privateKeySource class="com.cloudbees.jenkins.plugins.sshcredentials.impl.BasicSSHUserPrivateKey$FileOnMasterPrivateKeySource">
        <keyPath>${SSH_KEY}</keyPath>
    </privateKeySource>
</com.cloudbees.jenkins.plugins.sshcredentials.impl.BasicSSHUserPrivateKey>
CRED_XML

    # Create the node
    echo "${node_xml}" | java -jar /tmp/jenkins-cli.jar -s "${JENKINS_URL}" \
        -auth "${JENKINS_USER}:${JENKINS_TOKEN}" \
        create-node

    log "Agent registered in Jenkins"
}

verify_agent() {
    log "Verifying agent connectivity..."
    sleep 5

    local status
    status=$(java -jar /tmp/jenkins-cli.jar -s "${JENKINS_URL}" \
        -auth "${JENKINS_USER}:${JENKINS_TOKEN}" \
        list-nodes 2>/dev/null || echo "")

    if echo "${status}" | grep -q "${AGENT_NAME}"; then
        log "Agent '${AGENT_NAME}' is registered and should connect shortly"
    else
        error "Agent registration could not be verified"
    fi
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  SSH Agent Setup Complete!"
    echo "============================================"
    echo "  Agent Name:  ${AGENT_NAME}"
    echo "  Host:        ${SSH_USER}@${HOST}:${SSH_PORT}"
    echo "  Labels:      ${LABELS}"
    echo "  Executors:   ${NUM_EXECUTORS}"
    echo "  Workspace:   ${REMOTE_WORKSPACE}"
    echo ""
    echo "  Next steps:"
    echo "    1. Go to Jenkins > Manage Jenkins > Nodes"
    echo "    2. Verify the agent connects"
    echo "    3. Test with a pipeline: agent { label '${AGENT_NAME}' }"
    echo "============================================"
}

main() {
    log "Setting up SSH agent..."
    validate_inputs
    test_ssh_connection
    install_java_on_remote
    setup_remote_workspace
    download_agent_jar
    register_agent_in_jenkins
    verify_agent
    print_summary
}

main
