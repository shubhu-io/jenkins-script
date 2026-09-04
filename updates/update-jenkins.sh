#!/usr/bin/env bash
set -euo pipefail

# Jenkins Core Update Script
# Usage: ./update-jenkins.sh [options]
# Options:
#   --url URL        Jenkins URL (default: http://localhost:8080)
#   --dry-run        Show what would be updated without making changes
#   --skip-backup    Skip the backup step (NOT RECOMMENDED)

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
JENKINS_HOME="${JENKINS_HOME:-/var/lib/jenkins}"
BACKUP_SCRIPT="$(dirname "$0")/../backup-restore/backup.sh"
DRY_RUN=false
SKIP_BACKUP=false

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --url) JENKINS_URL="$2"; shift 2 ;;
        --dry-run) DRY_RUN=true; shift ;;
        --skip-backup) SKIP_BACKUP=true; shift ;;
        *) error "Unknown option: $1" ;;
    esac
done

get_current_version() {
    log "Checking current Jenkins version..."
    CURRENT_VERSION=$(curl -sf "${JENKINS_URL}/api/json" 2>/dev/null | \
        grep -o '"version":"[^"]*"' | cut -d'"' -f4 || echo "unknown")
    log "Current version: ${CURRENT_VERSION}"
}

get_available_version() {
    log "Checking latest LTS version..."
    AVAILABLE_VERSION=$(curl -sf "https://updates.jenkins.io/stable/latestCore.txt" 2>/dev/null || echo "unknown")
    log "Latest LTS version: ${AVAILABLE_VERSION}"
}

compare_versions() {
    if [[ "${CURRENT_VERSION}" == "${AVAILABLE_VERSION}" ]]; then
        log "Already running the latest version (${CURRENT_VERSION})"
        exit 0
    fi

    log "Update available: ${CURRENT_VERSION} -> ${AVAILABLE_VERSION}"
}

create_backup() {
    if [[ "${SKIP_BACKUP}" == true ]]; then
        warn "Skipping backup (NOT RECOMMENDED)"
        return
    fi

    log "Creating pre-update backup..."
    if [[ -f "${BACKUP_SCRIPT}" ]]; then
        BACKUP_DIR=/opt/jenkins/backups "${BACKUP_SCRIPT}"
    else
        warn "Backup script not found at ${BACKUP_SCRIPT}"
        warn "Creating manual backup..."
        local timestamp=$(date +%Y%m%d_%H%M%S)
        tar czf "/opt/jenkins/backups/jenkins_pre_update_${timestamp}.tar.gz" \
            -C "$(dirname "${JENKINS_HOME}")" "$(basename "${JENKINS_HOME}")" 2>/dev/null || \
        warn "Could not create backup"
    fi
}

check_disk_space() {
    log "Checking available disk space..."
    local free_space
    free_space=$(df -BM "${JENKINS_HOME}" | awk 'NR==2 {print $4}' | tr -d 'M')

    if [[ "${free_space}" -lt 2048 ]]; then
        error "Insufficient disk space: ${free_space}MB free. Need at least 2GB."
    fi
    log "Disk space OK: ${free_space}MB free"
}

update_jenkins() {
    if [[ "${DRY_RUN}" == true ]]; then
        log "[DRY-RUN] Would update Jenkins from ${CURRENT_VERSION} to ${AVAILABLE_VERSION}"
        return
    fi

    log "Updating Jenkins to ${AVAILABLE_VERSION}..."

    # Download the new war file
    local war_dir="${JENKINS_HOME}/war"
    mkdir -p "${war_dir}"

    # Use package manager for system installations
    if command -v yum &>/dev/null; then
        log "Updating via yum..."
        yum update -y jenkins
    elif command -v apt-get &>/dev/null; then
        log "Updating via apt..."
        apt-get update && apt-get install -y jenkins
    else
        error "No supported package manager found (yum/apt-get)"
    fi
}

restart_jenkins() {
    if [[ "${DRY_RUN}" == true ]]; then
        log "[DRY-RUN] Would restart Jenkins"
        return
    fi

    log "Restarting Jenkins..."
    systemctl restart jenkins

    log "Waiting for Jenkins to come back online..."
    RETRIES=60
    while [[ $RETRIES -gt 0 ]]; do
        if curl -sf "${JENKINS_URL}/login" >/dev/null 2>&1; then
            log "Jenkins is back online!"
            break
        fi
        RETRIES=$((RETRIES - 1))
        sleep 5
    done

    if [[ $RETRIES -eq 0 ]]; then
        warn "Jenkins may still be starting. Check: systemctl status jenkins"
    fi
}

verify_update() {
    log "Verifying update..."
    local new_version
    new_version=$(curl -sf "${JENKINS_URL}/api/json" 2>/dev/null | \
        grep -o '"version":"[^"]*"' | cut -d'"' -f4 || echo "unknown")

    if [[ "${new_version}" == "${AVAILABLE_VERSION}" ]]; then
        log "Update verified! Now running version ${new_version}"
    else
        warn "Expected version ${AVAILABLE_VERSION} but found ${new_version}"
    fi
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  Jenkins Update Complete!"
    echo "============================================"
    echo "  Previous: ${CURRENT_VERSION}"
    echo "  Current:  ${AVAILABLE_VERSION}"
    echo "  URL:      ${JENKINS_URL}"
    echo ""
    echo "  Post-update checklist:"
    echo "    1. Verify all plugins are compatible"
    echo "    2. Test critical pipelines"
    echo "    3. Check system logs for errors"
    echo "    4. Monitor for 24 hours"
    echo "============================================"
}

main() {
    log "Starting Jenkins core update..."
    check_disk_space
    get_current_version
    get_available_version
    compare_versions
    create_backup
    update_jenkins
    restart_jenkins
    verify_update
    print_summary
}

main
