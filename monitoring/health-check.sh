#!/usr/bin/env bash
set -euo pipefail

# Jenkins Health Check Script
# Usage: ./health-check.sh [options]
# Options:
#   --url URL              Jenkins URL (default: http://localhost:8080)
#   --slack-webhook URL    Slack webhook for alerts
#   --email EMAIL          Email for alerts
#   --timeout SECONDS      Request timeout (default: 10)
#   --quiet                Only output on failure

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
SLACK_WEBHOOK=""
ALERT_EMAIL=""
TIMEOUT=10
QUIET=false
EXIT_CODE=0

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
success() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m ✓ $1"; }
fail() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m ✗ $1"; EXIT_CODE=1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --url) JENKINS_URL="$2"; shift 2 ;;
        --slack-webhook) SLACK_WEBHOOK="$2"; shift 2 ;;
        --email) ALERT_EMAIL="$2"; shift 2 ;;
        --timeout) TIMEOUT="$2"; shift 2 ;;
        --quiet) QUIET=true; shift ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

send_slack_alert() {
    local message="$1"
    if [[ -n "${SLACK_WEBHOOK}" ]]; then
        curl -sf -X POST -H 'Content-type: application/json' \
            --data "{\"text\":\":warning: *Jenkins Health Check*\n${message}\"}" \
            "${SLACK_WEBHOOK}" >/dev/null 2>&1 || true
    fi
}

send_email_alert() {
    local message="$1"
    if [[ -n "${ALERT_EMAIL}" ]] && command -v mail &>/dev/null; then
        echo "${message}" | mail -s "Jenkins Health Check Alert" "${ALERT_EMAIL}" 2>/dev/null || true
    fi
}

alert() {
    local message="$1"
    send_slack_alert "${message}"
    send_email_alert "${message}"
}

check_connectivity() {
    if [[ "${QUIET}" == false ]]; then
        log "Checking Jenkins connectivity..."
    fi

    local http_code
    http_code=$(curl -sf -o /dev/null -w "%{http_code}" \
        --connect-timeout "${TIMEOUT}" \
        --max-time "${TIMEOUT}" \
        "${JENKINS_URL}/login" 2>/dev/null || echo "000")

    if [[ "${http_code}" =~ ^(200|302|403)$ ]]; then
        success "Jenkins is reachable (HTTP ${http_code})"
        return 0
    else
        fail "Jenkins is NOT reachable (HTTP ${http_code})"
        alert "Jenkins is DOWN at ${JENKINS_URL} (HTTP ${http_code})"
        return 1
    fi
}

check_login_page() {
    if [[ "${QUIET}" == false ]]; then
        log "Checking login page..."
    fi

    local response
    response=$(curl -sf --connect-timeout "${TIMEOUT}" --max-time "${TIMEOUT}" \
        "${JENKINS_URL}/login" 2>/dev/null || echo "")

    if echo "${response}" | grep -qi "jenkins\|login"; then
        success "Login page is responding"
        return 0
    else
        fail "Login page is not responding correctly"
        return 1
    fi
}

check_health_endpoint() {
    if [[ "${QUIET}" == false ]]; then
        log "Checking health endpoint..."
    fi

    local health_response
    health_response=$(curl -sf --connect-timeout "${TIMEOUT}" --max-time "${TIMEOUT}" \
        "${JENKINS_URL}/healthcheck/" 2>/dev/null || echo "")

    if [[ -n "${health_response}" ]]; then
        local overall
        overall=$(echo "${health_response}" | grep -o '"overall"[[:space:]]*:[[:space:]]*"[^"]*"' | cut -d'"' -f4)
        if [[ "${overall}" == "ok" ]]; then
            success "Health check: all systems OK"
        elif [[ "${overall}" == "unstable" ]]; then
            warn "Health check: some systems unstable"
        else
            fail "Health check: systems unhealthy"
            alert "Jenkins health check reports unhealthy status"
        fi
    else
        if [[ "${QUIET}" == false ]]; then
            warn "Health endpoint not available (install healthcheck plugin)"
        fi
    fi
}

check_queue() {
    if [[ "${QUIET}" == false ]]; then
        log "Checking build queue..."
    fi

    # Check via Jenkins API
    local queue_info
    queue_info=$(curl -sf --connect-timeout "${TIMEOUT}" --max-time "${TIMEOUT}" \
        "${JENKINS_URL}/queue/api/json" 2>/dev/null || echo "")

    if [[ -n "${queue_info}" ]]; then
        local queue_size
        queue_size=$(echo "${queue_info}" | grep -o '"size":[0-9]*' | cut -d: -f2)
        queue_size=${queue_size:-0}

        if [[ "${queue_size}" -gt 20 ]]; then
            fail "Build queue is critically high: ${queue_size} items"
            alert "Jenkins build queue is critically high: ${queue_size} items"
        elif [[ "${queue_size}" -gt 10 ]]; then
            warn "Build queue is high: ${queue_size} items"
        else
            success "Build queue is normal: ${queue_size} items"
        fi
    fi
}

check_disk_space() {
    if [[ "${QUIET}" == false ]]; then
        log "Checking disk space..."
    fi

    local jenkins_home="${JENKINS_HOME:-/var/lib/jenkins}"
    if [[ -d "${jenkins_home}" ]]; then
        local usage
        usage=$(df "${jenkins_home}" | awk 'NR==2 {print $5}' | tr -d '%')

        if [[ "${usage}" -gt 90 ]]; then
            fail "Disk usage critical: ${usage}% used"
            alert "Jenkins disk usage is critical: ${usage}% used on ${jenkins_home}"
        elif [[ "${usage}" -gt 80 ]]; then
            warn "Disk usage high: ${usage}% used"
        else
            success "Disk usage OK: ${usage}% used"
        fi
    fi
}

check_jvm_memory() {
    if [[ "${QUIET}" == false ]]; then
        log "Checking JVM memory..."
    fi

    # This requires Jenkins API access with groovy script
    local mem_info
    mem_info=$(curl -sf --connect-timeout "${TIMEOUT}" --max-time "${TIMEOUT}" \
        "${JENKINS_URL}/manage/script" \
        --data-urlencode "script=println Runtime.runtime.freeMemory() / Runtime.runtime.maxMemory() * 100" \
        2>/dev/null || echo "")

    if [[ -n "${mem_info}" ]]; then
        local usage
        usage=$(echo "${mem_info}" | grep -o '[0-9]*\.' | head -1 | tr -d '.' || echo "0")

        if [[ "${usage:-0}" -gt 85 ]]; then
            fail "JVM memory usage high: ~${usage}%"
            alert "Jenkins JVM memory usage is high: ~${usage}%"
        else
            success "JVM memory usage OK"
        fi
    fi
}

print_summary() {
    echo ""
    echo "============================================"
    if [[ "${EXIT_CODE}" -eq 0 ]]; then
        echo "  Jenkins Health Check: ALL PASSED"
    else
        echo "  Jenkins Health Check: SOME FAILURES"
    fi
    echo "============================================"
}

main() {
    if [[ "${QUIET}" == false ]]; then
        echo ""
        log "Starting Jenkins health check: ${JENKINS_URL}"
        echo ""
    fi

    check_connectivity
    check_login_page
    check_health_endpoint
    check_queue
    check_disk_space
    check_jvm_memory

    print_summary
    exit "${EXIT_CODE}"
}

main
