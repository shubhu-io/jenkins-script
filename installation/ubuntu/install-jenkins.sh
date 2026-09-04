#!/usr/bin/env bash
set -euo pipefail

# Jenkins Installation Script for Ubuntu 22.04 / 24.04
# Usage: sudo ./install-jenkins.sh

JENKINS_PORT=8080
AGENT_PORT=50000
JENKINS_VERSION=""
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
        OS_ID="${ID}"
        OS_VERSION="${VERSION_ID}"
    else
        error "Cannot detect OS. /etc/os-release not found."
    fi

    case "$OS_ID" in
        ubuntu)
            log "Detected Ubuntu $OS_VERSION"
            ;;
        *)
            error "This script is designed for Ubuntu only. Detected: $OS_ID"
            ;;
    esac
}

update_system() {
    log "Updating package lists..."
    apt-get update -y
}

install_prerequisites() {
    log "Installing prerequisites..."
    apt-get install -y \
        apt-transport-https \
        ca-certificates \
        curl \
        gnupg \
        lsb-release \
        software-properties-common \
        wget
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

    if [[ -n "${JENKINS_VERSION}" ]]; then
        log "Installing specific version: ${JENKINS_VERSION}"
        apt-get install -y "jenkins=${JENKINS_VERSION}"
    else
        apt-get install -y jenkins
    fi
}

configure_firewall() {
    log "Configuring firewall rules..."
    if command -v ufw &>/dev/null; then
        ufw allow "${JENKINS_PORT}/tcp" 2>/dev/null || true
        ufw allow "${AGENT_PORT}/tcp" 2>/dev/null || true
        log "Firewall rules added for ports ${JENKINS_PORT} and ${AGENT_PORT}"
    else
        warn "ufw is not installed. Skipping firewall configuration."
        warn "Make sure ports ${JENKINS_PORT} and ${AGENT_PORT} are open."
    fi
}

start_jenkins() {
    log "Enabling and starting Jenkins..."
    systemctl enable jenkins
    systemctl start jenkins

    log "Waiting for Jenkins to start..."
    RETRIES=30
    while [[ $RETRIES -gt 0 ]]; do
        if curl -sf "http://localhost:${JENKINS_PORT}/login" >/dev/null 2>&1; then
            log "Jenkins is running!"
            break
        fi
        RETRIES=$((RETRIES - 1))
        sleep 2
    done

    if [[ $RETRIES -eq 0 ]]; then
        warn "Jenkins may still be starting. Check: systemctl status jenkins"
    fi
}

print_summary() {
    INITIAL_PASSWORD=$(cat /var/lib/jenkins/secrets/initialAdminPassword 2>/dev/null || echo "UNAVAILABLE")
    SERVER_IP=$(hostname -I | awk '{print $1}' || echo "<SERVER_IP>")

    echo ""
    echo "============================================"
    echo "  Jenkins Installation Complete!"
    echo "============================================"
    echo ""
    echo "  URL:          http://${SERVER_IP}:${JENKINS_PORT}"
    echo "  Admin Pass:   ${INITIAL_PASSWORD}"
    echo "  Config Dir:   /var/lib/jenkins"
    echo "  Log File:     /var/log/jenkins/jenkins.log"
    echo "  Service:      systemctl [start|stop|restart] jenkins"
    echo ""
    echo "  Next steps:"
    echo "    1. Open the URL above in your browser"
    echo "    2. Enter the admin password"
    echo "    3. Install suggested plugins"
    echo "    4. Create an admin user"
    echo ""
    echo "============================================"
}

main() {
    log "Starting Jenkins installation on Ubuntu..."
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
