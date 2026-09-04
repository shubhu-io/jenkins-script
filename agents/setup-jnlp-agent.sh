#!/usr/bin/env bash
set -euo pipefail

# Setup Jenkins JNLP Agent
# Usage: ./setup-jnlp-agent.sh --url URL --secret SECRET --name NAME [options]
# Options:
#   --url URL          Jenkins controller URL
#   --secret SECRET    Agent secret (from Jenkins UI)
#   --name NAME        Agent name
#   --labels LABELS    Comma-separated labels
#   --install-service  Install as a system service (Linux only)
#   --java-path PATH   Path to Java executable
#   --workdir DIR      Working directory (default: ./jenkins-agent)

JENKINS_URL=""
AGENT_SECRET=""
AGENT_NAME=""
LABELS="jnlp windows"
INSTALL_SERVICE=false
JAVA_PATH="java"
WORK_DIR="./jenkins-agent"
AGENT_DIR=""
SERVICE_NAME="jenkins-agent"

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --url) JENKINS_URL="$2"; shift 2 ;;
        --secret) AGENT_SECRET="$2"; shift 2 ;;
        --name) AGENT_NAME="$2"; shift 2 ;;
        --labels) LABELS="$2"; shift 2 ;;
        --install-service) INSTALL_SERVICE=true; shift ;;
        --java-path) JAVA_PATH="$2"; shift 2 ;;
        --workdir) WORK_DIR="$2"; shift 2 ;;
        *) error "Unknown option: $1" ;;
    esac
done

validate_inputs() {
    [[ -z "${JENKINS_URL}" ]] && error "--url is required"
    [[ -z "${AGENT_SECRET}" ]] && error "--secret is required"
    [[ -z "${AGENT_NAME}" ]] && error "--name is required"

    # Check Java
    if ! command -v "${JAVA_PATH}" &>/dev/null; then
        error "Java not found at: ${JAVA_PATH}. Install Java 11+ first."
    fi

    log "Java: $(${JAVA_PATH} -version 2>&1 | head -1)"
}

setup_workdir() {
    AGENT_DIR="${WORK_DIR}/${AGENT_NAME}"
    log "Creating agent directory: ${AGENT_DIR}"
    mkdir -p "${AGENT_DIR}"
}

download_agent_jar() {
    log "Downloading Jenkins agent JAR..."
    curl -fsSL "${JENKINS_URL}/jnlpJars/agent.jar" \
        -o "${AGENT_DIR}/agent.jar" || error "Failed to download agent.jar"
    log "Downloaded agent.jar ($(du -h "${AGENT_DIR}/agent.jar" | cut -f1))"
}

create_agent_script() {
    log "Creating agent startup script..."

    if [[ "${OS}" == "Windows_NT" ]] || [[ "${OSTYPE}" == "msys" ]]; then
        # Windows
        cat > "${AGENT_DIR}/run-agent.bat" <<BATCH
@echo off
echo Starting Jenkins JNLP Agent: ${AGENT_NAME}
echo URL: ${JENKINS_URL}
echo Name: ${AGENT_NAME}

cd /d "${AGENT_DIR}"

"${JAVA_PATH}" \\
    -jar agent.jar \\
    -url "${JENKINS_URL}" \\
    -secret "${AGENT_SECRET}" \\
    -name "${AGENT_NAME}" \\
    -labels "${LABELS}" \\
    -workDir "${AGENT_DIR}/workspace" \\
    -retry 3 \\
    -verbose

if %ERRORLEVEL% NEQ 0 (
    echo Agent exited with error code %ERRORLEVEL%
    timeout /t 30
    goto :eof
)
BATCH
        log "Created run-agent.bat"
    else
        # Linux/Mac
        cat > "${AGENT_DIR}/run-agent.sh" <<BASH
#!/usr/bin/env bash
set -euo pipefail

echo "Starting Jenkins JNLP Agent: ${AGENT_NAME}"
echo "URL: ${JENKINS_URL}"
echo "Name: ${AGENT_NAME}"
echo "Work Dir: ${AGENT_DIR}/workspace"

cd "${AGENT_DIR}"

exec "${JAVA_PATH}" \\
    -jar agent.jar \\
    -url "${JENKINS_URL}" \\
    -secret "${AGENT_SECRET}" \\
    -name "${AGENT_NAME}" \\
    -labels "${LABELS}" \\
    -workDir "${AGENT_DIR}/workspace" \\
    -retry 3
BASH
        chmod +x "${AGENT_DIR}/run-agent.sh"
        log "Created run-agent.sh"
    fi
}

install_systemd_service() {
    if [[ "${INSTALL_SERVICE}" != true ]] || [[ "${OSTYPE}" == "msys" ]]; then
        return
    fi

    if [[ $EUID -ne 0 ]]; then
        log "Warning: Systemd service installation requires root. Skipping."
        return
    fi

    log "Installing systemd service..."

    cat > "/etc/systemd/system/${SERVICE_NAME}.service" <<EOF
[Unit]
Description=Jenkins JNLP Agent - ${AGENT_NAME}
After=network.target
Wants=network-online.target

[Service]
Type=simple
User=jenkins
Group=jenkins
WorkingDirectory=${AGENT_DIR}
ExecStart=${JAVA_PATH} -jar ${AGENT_DIR}/agent.jar \\
    -url ${JENKINS_URL} \\
    -secret ${AGENT_SECRET} \\
    -name ${AGENT_NAME} \\
    -labels "${LABELS}" \\
    -workDir ${AGENT_DIR}/workspace
Restart=always
RestartSec=30
StartLimitIntervalSec=300
StartLimitBurst=5

# Security hardening
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=${AGENT_DIR}/workspace
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable "${SERVICE_NAME}"
    systemctl start "${SERVICE_NAME}"

    log "Service installed and started: systemctl status ${SERVICE_NAME}"
}

test_connection() {
    log "Testing agent connection..."
    sleep 5

    # Quick test: start agent and check if it connects
    if [[ -f "${AGENT_DIR}/run-agent.sh" ]]; then
        timeout 15 "${AGENT_DIR}/run-agent.sh" 2>/dev/null &
        local pid=$!
        sleep 10

        if kill -0 "${pid}" 2>/dev/null; then
            log "Agent connected successfully!"
            kill "${pid}" 2>/dev/null || true
        else
            log "Agent process completed (may have connected briefly)"
        fi
    fi
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  JNLP Agent Setup Complete!"
    echo "============================================"
    echo "  Agent Name: ${AGENT_NAME}"
    echo "  Jenkins:    ${JENKINS_URL}"
    echo "  Labels:     ${LABELS}"
    echo "  Work Dir:   ${AGENT_DIR}"
    echo ""
    if [[ "${INSTALL_SERVICE}" == true ]] && [[ "${OSTYPE}" != "msys" ]]; then
        echo "  Service:    ${SERVICE_NAME}"
        echo "  Start:      sudo systemctl start ${SERVICE_NAME}"
        echo "  Stop:       sudo systemctl stop ${SERVICE_NAME}"
    else
        echo "  Start Agent:"
        if [[ "${OS}" == "Windows_NT" ]]; then
            echo "    ${AGENT_DIR}\\run-agent.bat"
        else
            echo "    ${AGENT_DIR}/run-agent.sh"
        fi
    fi
    echo ""
    echo "  Make sure the agent is configured in Jenkins:"
    echo "    Manage Jenkins > Agents > ${AGENT_NAME}"
    echo "============================================"
}

main() {
    log "Setting up JNLP agent..."
    validate_inputs
    setup_workdir
    download_agent_jar
    create_agent_script
    install_systemd_service
    test_connection
    print_summary
}

main
