#!/usr/bin/env bash
set -euo pipefail

# Install Jenkins plugins from plugins.txt
# Usage: ./install-plugins.sh [jenkins_url] [plugins_file]

JENKINS_URL="${1:-http://localhost:8080}"
PLUGINS_FILE="$(dirname "$0")/plugins.txt"
JENKINS_CLI_JAR="/tmp/jenkins-cli.jar"
JENKINS_ADMIN_USER="${JENKINS_ADMIN_USER:-admin}"
JENKINS_ADMIN_PASS="${JENKINS_ADMIN_PASS:-admin}"

log() { echo -e "\033[1;32m[INFO]\033[0m $1"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $1"; }
error() { echo -e "\033[1;31m[ERROR]\033[0m $1" >&2; exit 1; }

download_cli() {
    if [[ ! -f "${JENKINS_CLI_JAR}" ]]; then
        log "Downloading Jenkins CLI..."
        curl -fsSL "${JENKINS_URL}/jnlpJars/jenkins-cli.jar" -o "${JENKINS_CLI_JAR}"
    fi
}

check_jenkins() {
    log "Checking Jenkins at ${JENKINS_URL}..."
    if ! curl -sf "${JENKINS_URL}/login" >/dev/null 2>&1; then
        error "Cannot connect to Jenkins at ${JENKINS_URL}"
    fi
}

install_plugin() {
    local plugin="$1"
    local name="${plugin%%:*}"
    local version="${plugin#*:}"

    if [[ "${name}" == "${version}" ]]; then
        # No version specified — install latest
        log "Installing latest: ${name}"
        java -jar "${JENKINS_CLI_JAR}" -s "${JENKINS_URL}" \
            -auth "${JENKINS_ADMIN_USER}:${JENKINS_ADMIN_PASS}" \
            install-plugin "${name}" 2>/dev/null || warn "Failed to install ${name}"
    else
        log "Installing ${name}@${version}"
        java -jar "${JENKINS_CLI_JAR}" -s "${JENKINS_URL}" \
            -auth "${JENKINS_ADMIN_USER}:${JENKINS_ADMIN_PASS}" \
            install-plugin "${name}:${version}" 2>/dev/null || warn "Failed to install ${name}@${version}"
    fi
}

safe_restart() {
    log "Restarting Jenkins..."
    java -jar "${JENKINS_CLI_JAR}" -s "${JENKINS_URL}" \
        -auth "${JENKINS_ADMIN_USER}:${JENKINS_ADMIN_PASS}" \
        safe-restart

    log "Waiting for Jenkins to restart..."
    RETRIES=60
    while [[ $RETRIES -gt 0 ]]; do
        if curl -sf "${JENKINS_URL}/login" >/dev/null 2>&1; then
            log "Jenkins is back online!"
            return
        fi
        RETRIES=$((RETRIES - 1))
        sleep 5
    done
    warn "Jenkins may still be restarting. Check manually."
}

main() {
    if [[ ! -f "${PLUGINS_FILE}" ]]; then
        error "Plugins file not found: ${PLUGINS_FILE}"
    fi

    check_jenkins
    download_cli

    local count=0
    while IFS= read -r line; do
        # Skip comments and empty lines
        [[ "${line}" =~ ^#.*$ || -z "${line}" ]] && continue

        install_plugin "${line}"
        count=$((count + 1))
    done < "${PLUGINS_FILE}"

    log "Installed ${count} plugins."
    safe_restart
    log "Done!"
}

main
