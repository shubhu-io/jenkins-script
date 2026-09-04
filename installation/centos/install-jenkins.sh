#!/usr/bin/env bash
set -euo pipefail

# Jenkins Installation Script for CentOS/Rocky Linux/AlmaLinux 8/9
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
        OS_ID="${ID}"
        OS_VERSION="${VERSION_ID}"
    else
        error "Cannot detect OS"
    fi

    case "$OS_ID" in
        centos|rocky|almalinux)
            log "Detected ${OS_ID^} ${OS_VERSION}"
            ;;
        *)
            error "This script is for CentOS/Rocky/AlmaLinux only. Detected: ${OS_ID}"
            ;;
    esac
}

install_java() {
    log "Installing OpenJDK ${JAVA_VERSION}..."
    dnf install -y java-"${JAVA_VERSION}"-openjdk java-"${JAVA_VERSION}"-openjdk-devel
    log "Java installed: $(java -version 2>&1 | head -1)"
}

add_jenkins_repo() {
    log "Adding Jenkins repository..."
    wget -q -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
}

configure_selinux() {
    if command -v getenforce &>/dev/null && [[ "$(getenforce)" == "Enforcing" ]]; then
        log "Configuring SELinux for Jenkins..."
        setsebool -P httpd_can_network_connect 1 2>/dev/null || warn "Could not set SELinux boolean"
    fi
}

install_jenkins() {
    log "Installing Jenkins..."
    dnf install -y jenkins
}

configure_firewall() {
    log "Configuring firewall..."
    if systemctl is-active --quiet firewalld; then
        firewall-cmd --permanent --add-port="${JENKINS_PORT}/tcp"
        firewall-cmd --permanent --add-port="${AGENT_PORT}/tcp"
        firewall-cmd --reload
    else
        warn "firewalld not running. Ensure ports ${JENKINS_PORT} and ${AGENT_PORT} are open."
    fi
}

start_jenkins() {
    log "Starting Jenkins..."
    systemctl daemon-reload
    systemctl enable jenkins
    systemctl start jenkins

    log "Waiting for Jenkins..."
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
    log "Starting Jenkins installation on ${OS_ID:-CentOS/Rocky/AlmaLinux}..."
    check_root
    detect_os
    install_java
    add_jenkins_repo
    configure_selinux
    install_jenkins
    configure_firewall
    start_jenkins
    print_summary
}

main "$@"
