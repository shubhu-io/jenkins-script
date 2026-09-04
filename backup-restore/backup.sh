#!/usr/bin/env bash
set -euo pipefail

# Jenkins Backup Script
# Usage: ./backup.sh [options]
# Options:
#   --full          Full backup including plugins (default: incremental)
#   --s3            Upload to S3 bucket
#   --encrypt       Encrypt backup with GPG

JENKINS_HOME="${JENKINS_HOME:-/var/lib/jenkins}"
BACKUP_DIR="${BACKUP_DIR:-/opt/jenkins/backups}"
S3_BUCKET="${S3_BUCKET:-}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="jenkins_backup_${TIMESTAMP}"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_NAME}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
FULL_BACKUP=false
S3_UPLOAD=false
ENCRYPT=false

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

check_prerequisites() {
    if [[ ! -d "${JENKINS_HOME}" ]]; then
        error "Jenkins home directory not found: ${JENKINS_HOME}"
    fi

    mkdir -p "${BACKUP_DIR}" || error "Cannot create backup directory: ${BACKUP_DIR}"

    if [[ "${S3_UPLOAD}" == true ]] && ! command -v aws &>/dev/null; then
        error "AWS CLI is not installed. Install: yum install awscli"
    fi

    if [[ "${ENCRYPT}" == true ]] && ! command -v gpg &>/dev/null; then
        error "GPG is not installed. Install: yum install gnupg2"
    fi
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

backup_config_files() {
    log "Backing up configuration files..."
    mkdir -p "${BACKUP_PATH}/config"

    # Core config files
    for f in config.xml credentials.xml hudson.utiludson.xml jenkins.CLI.xml \
             nodeMonitors.xml queue.xml secret.key secret.key.not-so-secret \
             secret.key-*; do
        [[ -f "${JENKINS_HOME}/${f}" ]] && cp "${JENKINS_HOME}/${f}" "${BACKUP_PATH}/config/"
    done
}

backup_jobs() {
    log "Backing up jobs..."
    mkdir -p "${BACKUP_PATH}/jobs"
    rsync -a --include='config.xml' --include='*/' --exclude='*' \
        "${JENKINS_HOME}/jobs/" "${BACKUP_PATH}/jobs/" 2>/dev/null || \
    cp -r "${JENKINS_HOME}/jobs/" "${BACKUP_PATH}/jobs/" 2>/dev/null || \
    warn "Could not backup jobs directory"
}

backup_users() {
    log "Backing up user data..."
    [[ -d "${JENKINS_HOME}/users" ]] && \
        cp -r "${JENKINS_HOME}/users" "${BACKUP_PATH}/users"
}

backup_secrets() {
    log "Backing up secrets..."
    mkdir -p "${BACKUP_PATH}/secrets"
    [[ -d "${JENKINS_HOME}/secrets" ]] && \
        cp -r "${JENKINS_HOME}/secrets/"* "${BACKUP_PATH}/secrets/"
}

backup_plugins() {
    if [[ "${FULL_BACKUP}" == true ]]; then
        log "Backing up plugins..."
        [[ -d "${JENKINS_HOME}/plugins" ]] && \
            cp -r "${JENKINS_HOME}/plugins" "${BACKUP_PATH}/plugins"
    else
        log "Skipping plugins (use --full to include)"
        # Only save plugin list
        mkdir -p "${BACKUP_PATH}/plugins"
        ls "${JENKINS_HOME}/plugins/"*.jpi 2>/dev/null | \
            xargs -I{} basename {} .jpi > "${BACKUP_PATH}/plugins/installed_plugins.txt" 2>/dev/null || true
    fi
}

backup_nodes() {
    log "Backing up node configurations..."
    [[ -d "${JENKINS_HOME}/nodes" ]] && \
        cp -r "${JENKINS_HOME}/nodes" "${BACKUP_PATH}/nodes"
}

create_archive() {
    log "Creating backup archive..."
    cd "${BACKUP_DIR}"
    tar czf "${BACKUP_NAME}.tar.gz" "${BACKUP_NAME}"
    rm -rf "${BACKUP_PATH}"

    BACKUP_FILE="${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"
    BACKUP_SIZE=$(du -sh "${BACKUP_FILE}" | cut -f1)
    log "Backup created: ${BACKUP_FILE} (${BACKUP_SIZE})"
}

encrypt_backup() {
    if [[ "${ENCRYPT}" == true ]]; then
        log "Encrypting backup..."
        gpg --symmetric --cipher-algo AES256 \
            --output "${BACKUP_FILE}.gpg" "${BACKUP_FILE}"
        rm -f "${BACKUP_FILE}"
        BACKUP_FILE="${BACKUP_FILE}.gpg"
        log "Encrypted backup: ${BACKUP_FILE}"
    fi
}

upload_to_s3() {
    if [[ "${S3_UPLOAD}" == true ]] && [[ -n "${S3_BUCKET}" ]]; then
        log "Uploading to S3: ${S3_BUCKET}/${BACKUP_NAME}..."
        aws s3 cp "${BACKUP_FILE}" "${S3_BUCKET}/${BACKUP_NAME}$( [[ ${ENCRYPT} == true ]] && echo '.gpg' || echo '.tar.gz' )"
        log "Upload complete!"
    fi
}

cleanup_old_backups() {
    log "Cleaning up backups older than ${RETENTION_DAYS} days..."
    find "${BACKUP_DIR}" -name "jenkins_backup_*.tar.gz" -mtime +"${RETENTION_DAYS}" -delete 2>/dev/null || true
    find "${BACKUP_DIR}" -name "jenkins_backup_*.gpg" -mtime +"${RETENTION_DAYS}" -delete 2>/dev/null || true
    log "Cleanup complete"
}

main() {
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --full) FULL_BACKUP=true ;;
            --s3) S3_UPLOAD=true ;;
            --encrypt) ENCRYPT=true ;;
            *) error "Unknown option: $1" ;;
        esac
        shift
    done

    log "Starting Jenkins backup..."
    log "Jenkins Home: ${JENKINS_HOME}"
    log "Backup Dir: ${BACKUP_DIR}"

    check_prerequisites
    stop_jenkins

    backup_config_files
    backup_jobs
    backup_users
    backup_secrets
    backup_plugins
    backup_nodes

    create_archive
    encrypt_backup
    upload_to_s3
    cleanup_old_backups

    start_jenkins

    echo ""
    echo "============================================"
    echo "  Backup Complete!"
    echo "============================================"
    echo "  File: ${BACKUP_FILE}"
    echo "  Size: ${BACKUP_SIZE}"
    echo "============================================"
}

trap 'start_jenkins' ERR
main "$@"
