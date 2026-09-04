#!/usr/bin/env bash
set -euo pipefail

# Jenkins Log Rotation Script
# Usage: ./log-rotation.sh [options]
# Options:
#   --jenkins-home DIR    Jenkins home directory
#   --max-age DAYS        Max age for logs (default: 30)
#   --max-size SIZE       Max total log size (e.g., "5G", "500M")
#   --archive             Archive old logs before deleting
#   --dry-run             Show what would be done

JENKINS_HOME="${JENKINS_HOME:-/var/lib/jenkins}"
MAX_AGE_DAYS=30
MAX_SIZE=""
ARCHIVE=false
DRY_RUN=false
ARCHIVE_DIR="/var/log/jenkins/archived"
LOG_FILE="/var/log/jenkins/jenkins.log"
DELETED_COUNT=0
FREED_BYTES=0

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
info() { if [[ "${DRY_RUN}" == true ]]; then echo -e "\033[1;34m[DRY-RUN]\033[0m $1"; fi }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --jenkins-home) JENKINS_HOME="$2"; shift 2 ;;
        --max-age) MAX_AGE_DAYS="$2"; shift 2 ;;
        --max-size) MAX_SIZE="$2"; shift 2 ;;
        --archive) ARCHIVE=true; shift ;;
        --dry-run) DRY_RUN=true; shift ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

human_to_bytes() {
    local size="$1"
    local num="${size%[^0-9]*}"
    local unit="${size##*[0-9]}"
    case "${unit}" in
        G|GB) echo $((num * 1024 * 1024 * 1024)) ;;
        M|MB) echo $((num * 1024 * 1024)) ;;
        K|KB) echo $((num * 1024)) ;;
        *) echo "${num}" ;;
    esac
}

bytes_to_human() {
    local bytes=$1
    if [[ ${bytes} -ge 1073741824 ]]; then
        echo "$(echo "scale=2; ${bytes}/1073741824" | bc)G"
    elif [[ ${bytes} -ge 1048576 ]]; then
        echo "$(echo "scale=2; ${bytes}/1048576" | bc)M"
    elif [[ ${bytes} -ge 1024 ]]; then
        echo "$(echo "scale=2; ${bytes}/1024" | bc)K"
    else
        echo "${bytes}B"
    fi
}

rotate_jenkins_log() {
    log "Rotating Jenkins system log..."
    if [[ -f "${LOG_FILE}" ]]; then
        local size
        size=$(stat -c%s "${LOG_FILE}" 2>/dev/null || stat -f%z "${LOG_FILE}" 2>/dev/null || echo 0)

        if [[ "${size}" -gt 104857600 ]]; then  # 100MB
            if [[ "${ARCHIVE}" == true ]]; then
                local archive_name="${ARCHIVE_DIR}/jenkins_$(date +%Y%m%d_%H%M%S).log.gz"
                if [[ "${DRY_RUN}" == true ]]; then
                    info "Would archive ${LOG_FILE} to ${archive_name}"
                else
                    mkdir -p "${ARCHIVE_DIR}"
                    gzip -c "${LOG_FILE}" > "${archive_name}"
                    truncate -s 0 "${LOG_FILE}"
                    log "Archived and rotated: ${archive_name}"
                fi
            else
                if [[ "${DRY_RUN}" == true ]]; then
                    info "Would truncate ${LOG_FILE}"
                else
                    truncate -s 0 "${LOG_FILE}"
                    log "Truncated: ${LOG_FILE}"
                fi
            fi
        fi
    fi
}

cleanup_build_logs() {
    log "Cleaning up old build console logs..."
    local count=0

    while IFS= read -r log_file; do
        local file_age
        file_age=$(( ($(date +%s) - $(stat -c%Y "${log_file}" 2>/dev/null || stat -f%m "${log_file}" 2>/dev/null || echo 0)) / 86400 ))

        if [[ ${file_age} -gt ${MAX_AGE_DAYS} ]]; then
            local file_size
            file_size=$(stat -c%s "${log_file}" 2>/dev/null || stat -f%z "${log_file}" 2>/dev/null || echo 0)
            FREED_BYTES=$((FREED_BYTES + file_size))

            if [[ "${DRY_RUN}" == true ]]; then
                info "Would delete: ${log_file} (${file_age} days old, $(bytes_to_human ${file_size}))"
            else
                rm -f "${log_file}"
            fi
            count=$((count + 1))
        fi
    done < <(find "${JENKINS_HOME}/jobs" -name "log" -type f 2>/dev/null || true)

    DELETED_COUNT=$((DELETED_COUNT + count))
    log "Cleaned ${count} old build logs"
}

cleanup_old_archives() {
    log "Cleaning up archived logs older than ${MAX_AGE_DAYS} days..."
    if [[ -d "${ARCHIVE_DIR}" ]]; then
        while IFS= read -r file; do
            local file_size
            file_size=$(stat -c%s "${file}" 2>/dev/null || stat -f%z "${file}" 2>/dev/null || echo 0)
            FREED_BYTES=$((FREED_BYTES + file_size))

            if [[ "${DRY_RUN}" == true ]]; then
                info "Would delete: ${file}"
            else
                rm -f "${file}"
            fi
        done < <(find "${ARCHIVE_DIR}" -name "*.log.gz" -mtime +"${MAX_AGE_DAYS}" -type f 2>/dev/null || true)
    fi
}

cleanup_temp_files() {
    log "Cleaning up temporary workspace files..."
    local count=0

    while IFS= read -r dir; do
        local dir_size
        dir_size=$(du -sb "${dir}" 2>/dev/null | cut -f1 || echo 0)
        FREED_BYTES=$((FREED_BYTES + dir_size))

        if [[ "${DRY_RUN}" == true ]]; then
            info "Would delete: ${dir} ($(bytes_to_human ${dir_size}))"
        else
            rm -rf "${dir}"
        fi
        count=$((count + 1))
    done < <(find "${JENKINS_HOME}/workspace" -maxdepth 1 -name "@tmp" -type d 2>/dev/null || true)

    log "Cleaned ${count} temp workspace directories"
}

cleanup_war_cache() {
    log "Cleaning up Jenkins war cache..."
    local war_dir="${JENKINS_HOME}/war"
    if [[ -d "${war_dir}" ]]; then
        local size
        size=$(du -sb "${war_dir}" 2>/dev/null | cut -f1 || echo 0)
        FREED_BYTES=$((FREED_BYTES + size))

        if [[ "${DRY_RUN}" == true ]]; then
            info "Would delete war cache: ${war_dir} ($(bytes_to_human ${size}))"
        else
            rm -rf "${war_dir}"
            log "War cache cleaned"
        fi
    fi
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  Jenkins Log Rotation Complete"
    echo "============================================"
    echo "  Files cleaned: ${DELETED_COUNT}"
    echo "  Space freed:   $(bytes_to_human ${FREED_BYTES})"
    echo "  Jenkins home:  ${JENKINS_HOME}"
    echo "  Max age:       ${MAX_AGE_DAYS} days"
    if [[ "${DRY_RUN}" == true ]]; then
        echo "  Mode:          DRY RUN (no changes made)"
    fi
    echo "============================================"
}

main() {
    log "Starting Jenkins log rotation..."
    cleanup_build_logs
    cleanup_old_archives
    cleanup_temp_files
    cleanup_war_cache
    rotate_jenkins_log
    print_summary
}

main
