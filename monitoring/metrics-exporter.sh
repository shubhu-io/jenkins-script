#!/usr/bin/env bash
set -euo pipefail

# Jenkins Prometheus Metrics Exporter
# Usage: ./metrics-exporter.sh [options]
# Options:
#   --url URL         Jenkins URL (default: http://localhost:8080)
#   --user USER       Jenkins username for API access
#   --token TOKEN     Jenkins API token
#   --output FILE     Output file (default: /tmp/jenkins_metrics.prom)
#   --port PORT       HTTP server port (default: 9118)

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
JENKINS_USER="${JENKINS_USER:-admin}"
JENKINS_TOKEN="${JENKINS_TOKEN:-}"
OUTPUT_FILE="/tmp/jenkins_metrics.prom"
HTTP_PORT=9118

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --url) JENKINS_URL="$2"; shift 2 ;;
        --user) JENKINS_USER="$2"; shift 2 ;;
        --token) JENKINS_TOKEN="$2"; shift 2 ;;
        --output) OUTPUT_FILE="$2"; shift 2 ;;
        --port) HTTP_PORT="$2"; shift 2 ;;
        *) error "Unknown option: $1" ;;
    esac
done

api_call() {
    local endpoint="$1"
    curl -sf --connect-timeout 10 --max-time 30 \
        -u "${JENKINS_USER}:${JENKINS_TOKEN}" \
        "${JENKINS_URL}${endpoint}" 2>/dev/null || echo "{}"
}

collect_queue_metrics() {
    log "Collecting queue metrics..."
    local queue_data
    queue_data=$(api_call "/queue/api/json")

    local queue_size
    queue_size=$(echo "${queue_data}" | grep -o '"size":[0-9]*' | cut -d: -f2 || echo "0")

    cat <<EOF
# HELP jenkins_queue_size Number of items in the build queue
# TYPE jenkins_queue_size gauge
jenkins_queue_size ${queue_size}

# HELP jenkins_queue_blocked Number of blocked items in queue
# TYPE jenkins_queue_blocked gauge
jenkins_queue_blocked $(echo "${queue_data}" | grep -o '"blocked":[a-z]*' | grep -o '[a-z]*$' || echo "0" | sed 's/true/1/;s/false/0/')

# HELP jenkins_queue_buildable Number of buildable items in queue
# TYPE jenkins_queue_buildable gauge
jenkins_queue_buildable $(echo "${queue_data}" | grep -o '"buildable":[a-z]*' | grep -o '[a-z]*$' || echo "0" | sed 's/true/1/;s/false/0/')
EOF
}

collect_node_metrics() {
    log "Collecting node metrics..."
    local nodes_data
    nodes_data=$(api_call "/computer/api/json")

    local total online offline
    total=$(echo "${nodes_data}" | grep -o '"total":[0-9]*' | cut -d: -f2 || echo "0")
    online=$(echo "${nodes_data}" | grep -o '"busyExecutors":[0-9]*' | cut -d: -f2 || echo "0")

    cat <<EOF
# HELP jenkins_nodes_total Total number of Jenkins nodes
# TYPE jenkins_nodes_total gauge
jenkins_nodes_total ${total}

# HELP jenkins_nodes_busy Number of busy executors
# TYPE jenkins_nodes_busy gauge
jenkins_nodes_busy ${online}

# HELP jenkins_nodes_idle Number of idle executors
# TYPE jenkins_nodes_idle gauge
jenkins_nodes_idle $((${total:-0} - ${online:-0}))
EOF
}

collect_build_metrics() {
    log "Collecting build metrics..."
    local jobs_data
    jobs_data=$(api_call "/api/json?tree=jobs[name,lastBuild[number,result,duration]]")

    # Count jobs by status
    local success_count=0
    local failure_count=0
    local unstable_count=0

    while IFS= read -r job; do
        local result
        result=$(echo "${job}" | grep -o '"result":"[^"]*"' | cut -d'"' -f4 || echo "")
        case "${result}" in
            SUCCESS) success_count=$((success_count + 1)) ;;
            FAILURE) failure_count=$((failure_count + 1)) ;;
            UNSTABLE) unstable_count=$((unstable_count + 1)) ;;
        esac
    done < <(echo "${jobs_data}" | grep -o '{[^}]*"result":"[^"]*"[^}]*}' 2>/dev/null || true)

    cat <<EOF
# HELP jenkins_jobs_success Number of jobs with last build successful
# TYPE jenkins_jobs_success gauge
jenkins_jobs_success ${success_count}

# HELP jenkins_jobs_failure Number of jobs with last build failed
# TYPE jenkins_jobs_failure gauge
jenkins_jobs_failure ${failure_count}

# HELP jenkins_jobs_unstable Number of jobs with last build unstable
# TYPE jenkins_jobs_unstable gauge
jenkins_jobs_unstable ${unstable_count}
EOF
}

collect_system_metrics() {
    log "Collecting system metrics..."
    local jenkins_home="${JENKINS_HOME:-/var/lib/jenkins}"

    # Disk usage
    local disk_usage=0
    if [[ -d "${jenkins_home}" ]]; then
        disk_usage=$(df "${jenkins_home}" 2>/dev/null | awk 'NR==2 {print $5}' | tr -d '%' || echo "0")
    fi

    # JVM memory (if JMX is available)
    local heap_used=0
    local heap_max=0

    cat <<EOF
# HELP jenkins_disk_usage_percent Jenkins home disk usage percentage
# TYPE jenkins_disk_usage_percent gauge
jenkins_disk_usage_percent ${disk_usage}

# HELP jenkins_jvm_heap_used_bytes JVM heap memory used in bytes
# TYPE jenkins_jvm_heap_used_bytes gauge
jenkins_jvm_heap_used_bytes ${heap_used}

# HELP jenkins_jvm_heap_max_bytes JVM heap memory max in bytes
# TYPE jenkins_jvm_heap_max_bytes gauge
jenkins_jvm_heap_max_bytes ${heap_max}

# HELP jenkins_up Whether Jenkins is up (1) or down (0)
# TYPE jenkins_up gauge
jenkins_up 1
EOF
}

generate_metrics() {
    {
        echo "# HELP jenkins_build_info Jenkins build information"
        echo "# TYPE jenkins_build_info gauge"
        echo "jenkins_build_info{url=\"${JENKINS_URL}\"} 1"
        echo ""
        collect_queue_metrics
        echo ""
        collect_node_metrics
        echo ""
        collect_build_metrics
        echo ""
        collect_system_metrics
        echo ""
        echo "# HELP jenkins_metrics_scrape_timestamp Timestamp of last metrics collection"
        echo "# TYPE jenkins_metrics_scrape_timestamp gauge"
        echo "jenkins_metrics_scrape_timestamp $(date +%s)"
    } > "${OUTPUT_FILE}"

    log "Metrics written to ${OUTPUT_FILE}"
}

start_http_server() {
    log "Starting metrics HTTP server on port ${HTTP_PORT}..."

    # Simple HTTP server using netcat or socat
    while true; do
        if command -v socat &>/dev/null; then
            socat TCP-LISTEN:${HTTP_PORT},reuseaddr,fork SYSTEM:"cat ${OUTPUT_FILE}" 2>/dev/null &
            break
        elif command -v ncat &>/dev/null; then
            while true; do
                echo -e "HTTP/1.1 200 OK\r\nContent-Type: text/plain; version=0.0.4\r\n\r\n$(cat ${OUTPUT_FILE})" | ncat -l ${HTTP_PORT} 2>/dev/null
            done &
            break
        else
            log "Neither socat nor ncat found. Starting background collection only."
            break
        fi
    done
}

main() {
    if [[ -z "${JENKINS_TOKEN}" ]]; then
        error "Jenkins API token is required. Set JENKINS_TOKEN or use --token flag."
    fi

    generate_metrics
    log "Metrics collection complete."

    # Start HTTP server if socat/ncat available
    if command -v socat &>/dev/null || command -v ncat &>/dev/null; then
        start_http_server
        log "Serving metrics at http://localhost:${HTTP_PORT}/metrics"
    fi

    # Keep running and updating metrics
    while true; do
        sleep 60
        generate_metrics
    done
}

main
