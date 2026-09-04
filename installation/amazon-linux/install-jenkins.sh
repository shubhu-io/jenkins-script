#!/usr/bin/env bash
set -euo pipefail

# Jenkins Installation Script for Amazon Linux 2 / 2023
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
        amzn)
            log "Detected Amazon Linux $OS_VERSION"
            PKG_MANAGER="dnf"
            if command -v yum &>/dev/null && ! command -v dnf &>/dev/null; then
                PKG_MANAGER="yum"
            fi
            ;;
        *)
            error "This script is designed for Amazon Linux only. Detected: $OS_ID"
            ;;
    esac
}

install_java() {
    log "Installing OpenJDK ${JAVA_VERSION}..."
    $PKG_MANAGER install -y java-"${JAVA_VERSION}"-openjdk java-"${JAVA_VERSION}"-openjdk-devel

    JAVA_HOME="/usr/lib/jvm/java-${JAVA_VERSION}-openjdk"
    if [[ -d "${JAVA_HOME}" ]]; then
        export JAVA_HOME
    fi

    if command -v alternatives &>/dev/null; then
        JAVA_BIN=$(find /usr/lib/jvm/java-"${JAVA_VERSION}"-openjdk-*/bin/java -print -quit 2>/dev/null || true)
        if [[ -n "${JAVA_BIN}" ]]; then
            alternatives --set java "${JAVA_BIN}" 2>/dev/null || true
        fi
    fi

    log "Java installed: $(java -version 2>&1 | head -1)"
}

add_jenkins_repo() {
    log "Adding Jenkins repository..."
    wget -q -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
}

install_jenkins() {
    log "Installing Jenkins..."
    $PKG_MANAGER install -y jenkins

    if [[ -n "${JENKINS_VERSION}" ]]; then
        log "Installing specific version: ${JENKINS_VERSION}"
        $PKG_MANAGER install -y jenkins-"${JENKINS_VERSION}"
    fi
}

configure_firewall() {
    log "Configuring firewall rules..."
    if systemctl is-active --quiet firewalld; then
        firewall-cmd --permanent --add-port="${JENKINS_PORT}/tcp"
        firewall-cmd --permanent --add-port="${AGENT_PORT}/tcp"
        firewall-cmd --reload
        log "Firewall rules added for ports ${JENKINS_PORT} and ${AGENT_PORT}"
    else
        warn "firewalld is not running. Skipping firewall configuration."
        warn "Make sure ports ${JENKINS_PORT} and ${AGENT_PORT} are open in your security group."
    fi
}

configure_selinux() {
    if command -v getenforce &>/dev/null; then
        SELINUX_STATUS=$(getenforce)
        if [[ "${SELINUX_STATUS}" == "Enforcing" ]]; then
            log "SELinux is enforcing. Configuring Jenkins permissions..."
            setsebool -P httpd_can_network_connect 1 2>/dev/null || warn "Could not set httpd_can_network_connect"
        fi
    fi
}

start_jenkins() {
    log "Enabling and starting Jenkins..."
    systemctl daemon-reload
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
    SERVER_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4 2>/dev/null || echo "<SERVER_IP>")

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
    log "Starting Jenkins installation on Amazon Linux..."
    check_root
    detect_os
    install_java
    add_jenkins_repo
    install_jenkins
    configure_firewall
    configure_selinux
    start_jenkins
    print_summary
}

main "$@"
