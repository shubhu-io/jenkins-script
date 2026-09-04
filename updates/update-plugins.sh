#!/usr/bin/env bash
set -euo pipefail

# Jenkins Plugin Update Script
# Usage: ./update-plugins.sh [options]
# Options:
#   --url URL         Jenkins URL (default: http://localhost:8080)
#   --user USER       Admin username (default: admin)
#   --token TOKEN     Admin API token
#   --dry-run         Show what would be updated
#   --plugins FILE    File with list of plugins to update (default: all)
#   --skip-restart    Don't restart Jenkins after update

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
JENKINS_USER="${JENKINS_USER:-admin}"
JENKINS_TOKEN="${JENKINS_TOKEN:-}"
DRY_RUN=false
SKIP_RESTART=false
PLUGINS_FILE=""
UPDATED_COUNT=0
FAILED_COUNT=0

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --url) JENKINS_URL="$2"; shift 2 ;;
        --user) JENKINS_USER="$2"; shift 2 ;;
        --token) JENKINS_TOKEN="$2"; shift 2 ;;
        --dry-run) DRY_RUN=true; shift ;;
        --plugins) PLUGINS_FILE="$2"; shift 2 ;;
        --skip-restart) SKIP_RESTART=true; shift ;;
        *) error "Unknown option: $1" ;;
    esac
done

cli_cmd() {
    java -jar /tmp/jenkins-cli.jar -s "${JENKINS_URL}" -auth "${JENKINS_USER}:${JENKINS_TOKEN}" "$@"
}

download_cli() {
    if [[ ! -f /tmp/jenkins-cli.jar ]]; then
        log "Downloading Jenkins CLI..."
        curl -sf "${JENKINS_URL}/jnlpJars/jenkins-cli.jar" -o /tmp/jenkins-cli.jar
    fi
}

list_installed_plugins() {
    log "Listing installed plugins..."
    if [[ -n "${PLUGINS_FILE}" ]]; then
        cat "${PLUGINS_FILE}"
    else
        cli_cmd list-plugins 2>/dev/null || echo ""
    fi
}

check_available_updates() {
    log "Checking for plugin updates..."
    local updates
    updates=$(cli_cmd list-updates 2>/dev/null || echo "")

    if [[ -z "${updates}" ]]; then
        log "All plugins are up to date!"
        return 1
    fi

    echo "${updates}"
    return 0
}

update_plugin() {
    local plugin_name="$1"
    log "Updating plugin: ${plugin_name}"

    if [[ "${DRY_RUN}" == true ]]; then
        log "[DRY-RUN] Would update: ${plugin_name}"
        return 0
    fi

    if cli_cmd install-plugin "${plugin_name}" 2>/dev/null; then
        UPDATED_COUNT=$((UPDATED_COUNT + 1))
        log "Updated: ${plugin_name}"
    else
        FAILED_COUNT=$((FAILED_COUNT + 1))
        warn "Failed to update: ${plugin_name}"
    fi
}

update_all_plugins() {
    log "Updating all plugins with available updates..."

    local updates
    updates=$(check_available_updates) || {
        log "No updates available."
        return
    }

    while IFS= read -r line; do
        [[ -z "${line}" ]] && continue
        local plugin_name
        plugin_name=$(echo "${line}" | awk '{print $1}')
        update_plugin "${plugin_name}"
    done <<< "${updates}"
}

restart_jenkins() {
    if [[ "${SKIP_RESTART}" == true ]] || [[ "${DRY_RUN}" == true ]]; then
        return
    fi

    log "Restarting Jenkins to apply plugin updates..."
    cli_cmd safe-restart 2>/dev/null || systemctl restart jenkins

    log "Waiting for Jenkins..."
    RETRIES=60
    while [[ $RETRIES -gt 0 ]]; do
        if curl -sf "${JENKINS_URL}/login" >/dev/null 2>&1; then
            log "Jenkins is back online!"
            break
        fi
        RETRIES=$((RETRIES - 1))
        sleep 5
    done
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  Plugin Update Summary"
    echo "============================================"
    echo "  Updated: ${UPDATED_COUNT}"
    echo "  Failed:  ${FAILED_COUNT}"
    echo "  Mode:    $(if [[ ${DRY_RUN} == true ]]; then echo 'DRY RUN'; else echo 'LIVE'; fi)"
    echo ""
    if [[ ${FAILED_COUNT} -gt 0 ]]; then
        echo "  WARNING: Some plugins failed to update."
        echo "  Check Jenkins logs for details."
    fi
    echo "============================================"
}

main() {
    if [[ -z "${JENKINS_TOKEN}" ]]; then
        error "API token required. Set JENKINS_TOKEN or use --token flag."
    fi

    log "Starting Jenkins plugin updates..."
    download_cli
    update_all_plugins
    restart_jenkins
    print_summary
}

main
