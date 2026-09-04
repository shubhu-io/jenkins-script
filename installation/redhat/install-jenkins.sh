#!/usr/bin/env bash
set -euo pipefail

# Jenkins Installation Script for Red Hat Enterprise Linux (RHEL) 8/9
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

detect_rhel() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        if [[ "${ID}" != "rhel" ]]; then
            error "This script is designed for RHEL only. Detected: ${ID}"
        fi
        log "Detected RHEL ${VERSION_ID}"
    else
        error "Cannot detect OS"
    fi
}

check_subscription() {
    if command -v subscription-manager &>/dev/null; then
        local status
        status=$(subscription-manager status 2>/dev/null | grep -i "overall" || echo "")
        if echo "${status}" | grep -qi "not registered\|expired"; then
            warn "Red Hat subscription may not be active. Repository access may fail."
        else
            log "Subscription status OK"
        fi
    fi
}

install_java() {
    log "Installing OpenJDK ${JAVA_VERSION}..."
    dnf install -y java-"${JAVA_VERSION}"-openjdk java-"${JAVA_VERSION}"-openjdk-devel

    JAVA_HOME="/usr/lib/jvm/java-${JAVA_VERSION}-openjdk"
    export JAVA_HOME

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

configure_selinux() {
    if command -v getenforce &>/dev/null; then
        local selinux_status
        selinux_status=$(getenforce)
        if [[ "${selinux_status}" == "Enforcing" ]]; then
            log "SELinux is enforcing. Configuring Jenkins permissions..."
            setsebool -P httpd_can_network_connect 1 2>/dev/null || warn "Could not set httpd_can_network_connect"

            if command -v semanage &>/dev/null; then
                semanage fcontext -a -t jenkins_home_t "/opt/jenkins(/.*)?" 2>/dev/null || true
                restorecon -Rv /opt/jenkins 2>/dev/null || true
            fi
        fi
    fi
}

install_jenkins() {
    log "Installing Jenkins..."
    dnf install -y jenkins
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
    local initial_password
    initial_password=$(cat /var/lib/jenkins/secrets/initialAdminPassword 2>/dev/null || echo "UNAVAILABLE")
    local server_ip
    server_ip=$(hostname -I | awk '{print $1}' || echo "<SERVER_IP>")

    echo ""
    echo "============================================"
    echo "  Jenkins Installation Complete!"
    echo "============================================"
    echo ""
    echo "  URL:          http://${server_ip}:${JENKINS_PORT}"
    echo "  Admin Pass:   ${initial_password}"
    echo "  Config Dir:   /var/lib/jenkins"
    echo "  Log File:     /var/log/jenkins/jenkins.log"
    echo "  Service:      systemctl [start|stop|restart] jenkins"
    echo ""
    echo "============================================"
}

main() {
    log "Starting Jenkins installation on RHEL..."
    check_root
    detect_rhel
    check_subscription
    install_java
    add_jenkins_repo
    configure_selinux
    install_jenkins
    configure_firewall
    start_jenkins
    print_summary
}

main "$@"
