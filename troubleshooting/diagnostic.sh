#!/usr/bin/env bash
set -euo pipefail

# Jenkins Diagnostic Script
# Collects system and Jenkins information for troubleshooting
# Usage: ./diagnostic.sh [options]
# Options:
#   --url URL       Jenkins URL (default: http://localhost:8080)
#   --output DIR    Output directory (default: /tmp/jenkins-diagnostics)
#   --user USER     Admin username
#   --token TOKEN   Admin API token
#   --full          Collect full diagnostics (may take a while)

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
OUTPUT_DIR="/tmp/jenkins-diagnostics-$(date +%Y%m%d_%H%M%S)"
JENKINS_USER="${JENKINS_USER:-}"
JENKINS_TOKEN="${JENKINS_TOKEN:-}"
JENKINS_HOME="${JENKINS_HOME:-/var/lib/jenkins}"
FULL_DIAGNOSTICS=false

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --url) JENKINS_URL="$2"; shift 2 ;;
        --output) OUTPUT_DIR="$2"; shift 2 ;;
        --user) JENKINS_USER="$2"; shift 2 ;;
        --token) JENKINS_TOKEN="$2"; shift 2 ;;
        --full) FULL_DIAGNOSTICS=true; shift ;;
        *) echo "Unknown option: $1"; shift ;;
    esac
done

mkdir -p "${OUTPUT_DIR}"

collect_system_info() {
    log "Collecting system information..."
    {
        echo "=== System Information ==="
        echo "Date: $(date)"
        echo "Hostname: $(hostname -f 2>/dev/null || hostname)"
        echo "Kernel: $(uname -a)"
        echo "OS: $(cat /etc/os-release 2>/dev/null || echo 'N/A')"
        echo ""

        echo "=== CPU ==="
        lscpu 2>/dev/null || echo "lscpu not available"
        echo ""

        echo "=== Memory ==="
        free -h 2>/dev/null || echo "free not available"
        echo ""

        echo "=== Disk Usage ==="
        df -h 2>/dev/null || echo "df not available"
        echo ""

        echo "=== Network Interfaces ==="
        ip addr 2>/dev/null || ifconfig 2>/dev/null || echo "Network info not available"
        echo ""

        echo "=== Open Ports ==="
        ss -tlnp 2>/dev/null || netstat -tlnp 2>/dev/null || echo "Port info not available"
    } > "${OUTPUT_DIR}/system_info.txt" 2>&1
}

collect_jenkins_info() {
    log "Collecting Jenkins information..."
    {
        echo "=== Jenkins Service ==="
        systemctl status jenkins 2>/dev/null || service jenkins status 2>/dev/null || echo "Service status not available"
        echo ""

        echo "=== Jenkins Process ==="
        ps aux | grep -E "[j]enkins|[j]ava.*jenkins" 2>/dev/null || echo "Process not found"
        echo ""

        echo "=== Jenkins Version ==="
        if [[ -f "${JENKINS_HOME}/config.xml" ]]; then
            grep -o '<version>[^<]*</version>' "${JENKINS_HOME}/config.xml" 2>/dev/null || echo "Version not found in config"
        fi
        echo ""

        echo "=== Jenkins Home ==="
        echo "JENKINS_HOME: ${JENKINS_HOME}"
        ls -la "${JENKINS_HOME}" 2>/dev/null || echo "JENKINS_HOME not accessible"
        echo ""

        echo "=== Disk Usage (Jenkins Home) ==="
        du -sh "${JENKINS_HOME}" 2>/dev/null || echo "Cannot calculate size"
        du -sh "${JENKINS_HOME}"/*/ 2>/dev/null | sort -rh | head -20
        echo ""

        echo "=== Jenkins Ports ==="
        ss -tlnp | grep -E "8080|50000|java" 2>/dev/null || echo "Port info not available"
    } > "${OUTPUT_DIR}/jenkins_info.txt" 2>&1
}

collect_java_info() {
    log "Collecting Java information..."
    {
        echo "=== Java Version ==="
        java -version 2>&1
        echo ""

        echo "=== JAVA_HOME ==="
        echo "${JAVA_HOME:-not set}"
        echo ""

        echo "=== JVM Arguments ==="
        local jenkins_pid
        jenkins_pid=$(pgrep -f "jenkins" | head -1 || echo "")
        if [[ -n "${jenkins_pid}" ]]; then
            ps -p "${jenkins_pid}" -o args= 2>/dev/null || echo "Cannot read process args"
            echo ""
            echo "=== JVM Memory ==="
            jcmd "${jenkins_pid}" GC.heap_info 2>/dev/null || echo "jcmd not available"
        fi
    } > "${OUTPUT_DIR}/java_info.txt" 2>&1
}

collect_logs() {
    log "Collecting Jenkins logs..."
    {
        echo "=== Recent Jenkins Logs (last 200 lines) ==="
        journalctl -u jenkins --no-pager -n 200 2>/dev/null || \
        tail -200 /var/log/jenkins/jenkins.log 2>/dev/null || \
        echo "Logs not available"
    } > "${OUTPUT_DIR}/jenkins_logs.txt" 2>&1

    {
        echo "=== Recent System Logs (errors) ==="
        journalctl -p err --no-pager -n 50 2>/dev/null || \
        dmesg | tail -50 2>/dev/null || \
        echo "System logs not available"
    } > "${OUTPUT_DIR}/system_errors.txt" 2>&1
}

collect_plugin_info() {
    log "Collecting plugin information..."
    {
        echo "=== Installed Plugins ==="
        if [[ -d "${JENKINS_HOME}/plugins" ]]; then
            ls -1 "${JENKINS_HOME}/plugins/"*.jpi 2>/dev/null | while read -r plugin; do
                local name
                name=$(basename "${plugin}" .jpi)
                local version
                version=$(unzip -p "${plugin}" META-INF/MANIFEST.MF 2>/dev/null | grep -o 'Plugin-Version: [^ ]*' | cut -d' ' -f2 || echo "unknown")
                echo "${name}@${version}"
            done
        else
            echo "Plugins directory not found"
        fi
    } > "${OUTPUT_DIR}/plugins.txt" 2>&1
}

collect_network_info() {
    log "Collecting network diagnostics..."
    {
        echo "=== Jenkins Connectivity ==="
        curl -sf -o /dev/null -w "HTTP Status: %{http_code}\nTime: %{time_total}s\n" \
            "${JENKINS_URL}/login" 2>/dev/null || echo "Cannot connect to Jenkins"
        echo ""

        echo "=== DNS Resolution ==="
        host "$(echo "${JENKINS_URL}" | sed 's|https\?://||;s|/.*||')" 2>/dev/null || \
        nslookup "$(echo "${JENKINS_URL}" | sed 's|https\?://||;s|/.*||')" 2>/dev/null || \
        echo "DNS lookup failed"
        echo ""

        echo "=== External Connectivity ==="
        curl -sf -o /dev/null -w "Google: %{http_code}\n" https://www.google.com 2>/dev/null || echo "Cannot reach Google"
        curl -sf -o /dev/null -w "GitHub: %{http_code}\n" https://github.com 2>/dev/null || echo "Cannot reach GitHub"
    } > "${OUTPUT_DIR}/network_info.txt" 2>&1
}

collect_full_diagnostics() {
    if [[ "${FULL_DIAGNOSTICS}" != true ]]; then
        return
    fi

    log "Collecting full diagnostics (this may take a while)..."

    {
        echo "=== Jenkins System Info ==="
        curl -sf "${JENKINS_URL}/systemInfo" 2>/dev/null | \
            sed 's/<[^>]*>//g' || echo "Cannot fetch system info"
    } > "${OUTPUT_DIR}/jenkins_system_info.txt" 2>&1

    {
        echo "=== Build Queue ==="
        curl -sf "${JENKINS_URL}/queue/api/json" 2>/dev/null || echo "Cannot fetch queue"
    } > "${OUTPUT_DIR}/jenkins_queue.json" 2>&1

    {
        echo "=== Nodes ==="
        curl -sf "${JENKINS_URL}/computer/api/json" 2>/dev/null || echo "Cannot fetch nodes"
    } > "${OUTPUT_DIR}/jenkins_nodes.json" 2>&1
}

create_report() {
    log "Creating summary report..."
    {
        echo "============================================"
        echo "  Jenkins Diagnostic Report"
        echo "============================================"
        echo "  Generated: $(date)"
        echo "  Jenkins URL: ${JENKINS_URL}"
        echo "  Jenkins Home: ${JENKINS_HOME}"
        echo ""
        echo "  Files collected:"
        ls -1 "${OUTPUT_DIR}/"
        echo ""
        echo "  Disk usage: $(du -sh "${OUTPUT_DIR}" | cut -f1)"
        echo "============================================"
    } > "${OUTPUT_DIR}/REPORT.txt"

    # Create archive
    local archive="/tmp/jenkins-diagnostics-$(date +%Y%m%d_%H%M%S).tar.gz"
    tar czf "${archive}" -C "$(dirname "${OUTPUT_DIR}")" "$(basename "${OUTPUT_DIR}")"
    rm -rf "${OUTPUT_DIR}"

    echo ""
    echo "============================================"
    echo "  Diagnostics Complete!"
    echo "============================================"
    echo "  Archive: ${archive}"
    echo "  Size: $(du -h "${archive}" | cut -f1)"
    echo ""
    echo "  Share this file for troubleshooting."
    echo "============================================"
}

main() {
    log "Starting Jenkins diagnostics..."
    collect_system_info
    collect_jenkins_info
    collect_java_info
    collect_logs
    collect_plugin_info
    collect_network_info
    collect_full_diagnostics
    create_report
}

main
