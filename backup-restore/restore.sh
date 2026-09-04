#!/usr/bin/env bash
set -euo pipefail

# Jenkins Restore Script
# Usage: ./restore.sh <backup_file> [jenkins_home]
# Example: ./restore.sh /opt/jenkins/backups/jenkins_backup_20240101_020000.tar.gz

JENKINS_HOME="${JENKINS_HOME:-/var/lib/jenkins}"
BACKUP_FILE="${1:-}"
RESTORE_JENKINS_HOME="${2:-${JENKINS_HOME}}"
TEMP_DIR=""
BACKUP_ENCRYPTED=false
BACKUP_DECRYPTED=""

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

cleanup() {
    [[ -n "${TEMP_DIR}" ]] && rm -rf "${TEMP_DIR}"
    [[ -n "${BACKUP_DECRYPTED}" ]] && rm -f "${BACKUP_DECRYPTED}"
}

check_prerequisites() {
    if [[ -z "${BACKUP_FILE}" ]]; then
        error "Usage: $0 <backup_file> [jenkins_home]"
    fi

    if [[ ! -f "${BACKUP_FILE}" ]]; then
        error "Backup file not found: ${BACKUP_FILE}"
    fi

    if [[ "${BACKUP_FILE}" == *.gpg ]]; then
        BACKUP_ENCRYPTED=true
        if ! command -v gpg &>/dev/null; then
            error "GPG is required to decrypt this backup. Install: yum install gnupg2"
        fi
    fi

    TEMP_DIR=$(mktemp -d)
}

stop_jenkins() {
    if systemctl is-active --quiet jenkins 2>/dev/null; then
        log "Stopping Jenkins..."
        systemctl stop jenkins
        JENKINS_WAS_RUNNING=true
    else
        JENKINS_WAS_RUNNING=false
    fi
}

start_jenkins() {
    if [[ "${JENKINS_WAS_RUNNING}" == true ]]; then
        log "Starting Jenkins..."
        systemctl start jenkins
    fi
}

decrypt_backup() {
    if [[ "${BACKUP_ENCRYPTED}" == true ]]; then
        log "Decrypting backup..."
        BACKUP_DECRYPTED="${TEMP_DIR}/decrypted_backup.tar.gz"
        gpg --decrypt --output "${BACKUP_DECRYPTED}" "${BACKUP_FILE}"
        BACKUP_FILE="${BACKUP_DECRYPTED}"
        log "Backup decrypted"
    fi
}

verify_backup() {
    log "Verifying backup integrity..."
    if ! tar tzf "${BACKUP_FILE}" >/dev/null 2>&1; then
        error "Backup file is corrupted or invalid: ${BACKUP_FILE}"
    fi
    log "Backup integrity verified"
}

create_current_backup() {
    if [[ -d "${RESTORE_JENKINS_HOME}" ]]; then
        log "Creating backup of current Jenkins home before restore..."
        CURRENT_BACKUP="${RESTORE_JENKINS_HOME}_pre_restore_$(date +%Y%m%d_%H%M%S).tar.gz"
        tar czf "${CURRENT_BACKUP}" -C "$(dirname "${RESTORE_JENKINS_HOME}")" "$(basename "${RESTORE_JENKINS_HOME}")" 2>/dev/null || true
        log "Current state backed up to: ${CURRENT_BACKUP}"
    fi
}

restore_backup() {
    log "Restoring Jenkins from backup..."

    # Extract to temp directory
    tar xzf "${BACKUP_FILE}" -C "${TEMP_DIR}"

    # Find the backup directory inside
    EXTRACTED_DIR=$(find "${TEMP_DIR}" -maxdepth 1 -name "jenkins_backup_*" -type d | head -1)
    if [[ -z "${EXTRACTED_DIR}" ]]; then
        error "Could not find backup directory in archive"
    fi

    # Create target directory
    mkdir -p "${RESTORE_JENKINS_HOME}"

    log "Restoring files to ${RESTORE_JENKINS_HOME}..."

    # Restore components
    if [[ -d "${EXTRACTED_DIR}/config" ]]; then
        log "Restoring configuration files..."
        cp -a "${EXTRACTED_DIR}/config/"* "${RESTORE_JENKINS_HOME}/" 2>/dev/null || true
    fi

    if [[ -d "${EXTRACTED_DIR}/jobs" ]]; then
        log "Restoring jobs..."
        mkdir -p "${RESTORE_JENKINS_HOME}/jobs"
        rsync -a "${EXTRACTED_DIR}/jobs/" "${RESTORE_JENKINS_HOME}/jobs/" 2>/dev/null || \
        cp -r "${EXTRACTED_DIR}/jobs/"* "${RESTORE_JENKINS_HOME}/jobs/" 2>/dev/null || true
    fi

    if [[ -d "${EXTRACTED_DIR}/users" ]]; then
        log "Restoring users..."
        mkdir -p "${RESTORE_JENKINS_HOME}/users"
        cp -r "${EXTRACTED_DIR}/users/"* "${RESTORE_JENKINS_HOME}/users/" 2>/dev/null || true
    fi

    if [[ -d "${EXTRACTED_DIR}/secrets" ]]; then
        log "Restoring secrets..."
        mkdir -p "${RESTORE_JENKINS_HOME}/secrets"
        cp -r "${EXTRACTED_DIR}/secrets/"* "${RESTORE_JENKINS_HOME}/secrets/" 2>/dev/null || true
    fi

    if [[ -d "${EXTRACTED_DIR}/plugins" ]]; then
        log "Restoring plugins..."
        mkdir -p "${RESTORE_JENKINS_HOME}/plugins"
        cp -r "${EXTRACTED_DIR}/plugins/"* "${RESTORE_JENKINS_HOME}/plugins/" 2>/dev/null || true
    fi

    if [[ -d "${EXTRACTED_DIR}/nodes" ]]; then
        log "Restoring nodes..."
        mkdir -p "${RESTORE_JENKINS_HOME}/nodes"
        cp -r "${EXTRACTED_DIR}/nodes/"* "${RESTORE_JENKINS_HOME}/nodes/" 2>/dev/null || true
    fi

    # Fix permissions
    if id -u jenkins &>/dev/null; then
        log "Fixing file ownership..."
        chown -R jenkins:jenkins "${RESTORE_JENKINS_HOME}" 2>/dev/null || true
    fi

    log "Restore complete!"
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  Jenkins Restore Complete!"
    echo "============================================"
    echo ""
    echo "  Restored to: ${RESTORE_JENKINS_HOME}"
    echo "  Backup file: ${BACKUP_FILE}"
    echo ""
    echo "  Next steps:"
    echo "    1. Start Jenkins: systemctl start jenkins"
    echo "    2. Verify in browser: http://localhost:8080"
    echo "    3. Check logs: journalctl -u jenkins -f"
    echo ""
    echo "  If something went wrong, the pre-restore backup is at:"
    echo "    ${CURRENT_BACKUP:-N/A}"
    echo ""
    echo "============================================"
}

main() {
    log "Starting Jenkins restore..."
    check_prerequisites
    stop_jenkins
    decrypt_backup
    verify_backup
    create_current_backup
    restore_backup
    start_jenkins
    print_summary
}

trap cleanup EXIT
trap 'start_jenkins' ERR
main
