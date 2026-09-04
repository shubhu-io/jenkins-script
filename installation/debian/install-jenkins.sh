#!/usr/bin/env bash
set -euo pipefail

# Jenkins Installation Script for Debian 11/12/13
# Usage: sudo ./install-jenkins.sh

JENKINS_PORT=8080
AGENT_PORT=50000
JAVA_VERSION="17"

log() { echo -e "\033[1;32m[INFO]\033[0m $1"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $1"; }
error() { echo -e "\033[1;31m[ERROR]\033[0m $1" >&2; exit 1; }

check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root. Use: sudo $0"
    fi
}

detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        if [[ "${ID}" != "debian" ]]; then
            error "This script is for Debian only. Detected: ${ID}"
        fi
        log "Detected Debian ${VERSION_ID}"
    else
        error "Cannot detect OS"
    fi
}

update_system() {
    log "Updating package lists..."
    apt-get update -y
}

install_prerequisites() {
    log "Installing prerequisites..."
    apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release wget
}

install_java() {
    log "Installing OpenJDK ${JAVA_VERSION}..."
    apt-get install -y "openjdk-${JAVA_VERSION}-jdk"
    log "Java installed: $(java -version 2>&1 | head -1)"
}

add_jenkins_repo() {
    log "Adding Jenkins repository..."
    curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key \
        | gpg --dearmor -o /usr/share/keyrings/jenkins-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.gpg] https://pkg.jenkins.io/debian-stable binary/" \
        > /etc/apt/sources.list.d/jenkins.list
}

install_jenkins() {
    log "Installing Jenkins..."
    apt-get update -y
    apt-get install -y jenkins
}

configure_firewall() {
    log "Configuring firewall..."
    if command -v ufw &>/dev/null; then
        ufw allow "${JENKINS_PORT}/tcp" 2>/dev/null || true
        ufw allow "${AGENT_PORT}/tcp" 2>/dev/null || true
    fi
}

start_jenkins() {
    log "Starting Jenkins..."
    systemctl enable jenkins
    systemctl start jenkins

    RETRIES=30
    while [[ $RETRIES -gt 0 ]]; do
        if curl -sf "http://localhost:${JENKINS_PORT}/login" >/dev/null 2>&1; then
            log "Jenkins is running!"
            break
        fi
        RETRIES=$((RETRIES - 1))
        sleep 2
    done
}

print_summary() {
    local pass
    pass=$(cat /var/lib/jenkins/secrets/initialAdminPassword 2>/dev/null || echo "UNAVAILABLE")
    local ip
    ip=$(hostname -I | awk '{print $1}' || echo "<SERVER_IP>")
    echo ""
    echo "============================================"
    echo "  Jenkins Installed Successfully!"
    echo "  URL:        http://${ip}:${JENKINS_PORT}"
    echo "  Admin Pass: ${pass}"
    echo "  Service:    systemctl [start|stop|restart] jenkins"
    echo "============================================"
}

main() {
    log "Starting Jenkins installation on Debian..."
    check_root
    detect_os
    update_system
    install_prerequisites
    install_java
    add_jenkins_repo
    install_jenkins
    configure_firewall
    start_jenkins
    print_summary
}

main "$@"
