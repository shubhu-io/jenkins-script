#!/usr/bin/env bash
set -euo pipefail

# Jenkins Installation Script for SUSE/openSUSE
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
        case "${ID}" in
            opensuse*|sles)
                log "Detected ${PRETTY_NAME}"
                ;;
            *)
                error "This script is for SUSE/openSUSE only. Detected: ${ID}"
                ;;
        esac
    else
        error "Cannot detect OS"
    fi
}

install_java() {
    log "Installing OpenJDK ${JAVA_VERSION}..."
    zypper install -y java-"${JAVA_VERSION}"-openjdk java-"${JAVA_VERSION}"-openjdk-devel
    log "Java installed: $(java -version 2>&1 | head -1)"
}

add_jenkins_repo() {
    log "Adding Jenkins repository..."
    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
    zypper addrepo https://pkg.jenkins.io/redhat-stable/jenkins.repo
    zypper refresh
}

configure_apparmor() {
    if command -v aa-status &>/dev/null; then
        log "AppArmor detected. Checking Jenkins profile..."
        if aa-status 2>/dev/null | grep -q jenkins; then
            warn "If Jenkins fails to start, try: sudo aa-complain /usr/sbin/jenkins"
        fi
    fi
}

install_jenkins() {
    log "Installing Jenkins..."
    zypper install -y jenkins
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
    log "Starting Jenkins installation on SUSE/openSUSE..."
    check_root
    detect_os
    install_java
    add_jenkins_repo
    configure_apparmor
    install_jenkins
    configure_firewall
    start_jenkins
    print_summary
}

main "$@"
