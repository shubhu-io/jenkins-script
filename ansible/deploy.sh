#!/usr/bin/env bash
set -euo pipefail

# Ansible Deployment Wrapper Script
# Usage: ./deploy.sh <environment> <action> [options]
# Environments: staging, production
# Actions: provision, deploy, both

ENVIRONMENT="${1:-}"
ACTION="${2:-deploy}"
INVENTORY="inventory.ini"
EXTRA_ARGS=""

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

usage() {
    echo "Usage: $0 <environment> <action>"
    echo ""
    echo "Environments: staging, production"
    echo "Actions:      provision, deploy, both"
    echo ""
    echo "Options:"
    echo "  --dry-run       Check mode (no changes)"
    echo "  --limit HOST    Limit to specific host"
    echo "  --tags TAGS     Run specific tags"
    echo "  --verbose       Verbose output"
    exit 1
}

[[ -z "${ENVIRONMENT}" ]] && usage
[[ -z "${ACTION}" ]] && usage

shift 2

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) EXTRA_ARGS="${EXTRA_ARGS} --check --diff"; shift ;;
        --limit) EXTRA_ARGS="${EXTRA_ARGS} --limit ${2}"; shift 2 ;;
        --tags) EXTRA_ARGS="${EXTRA_ARGS} --tags ${2}"; shift 2 ;;
        --verbose) EXTRA_ARGS="${EXTRA_ARGS} -vvv"; shift ;;
        *) EXTRA_ARGS="${EXTRA_ARGS} $1"; shift ;;
    esac
done

check_prerequisites() {
    log "Checking prerequisites..."
    command -v ansible >/dev/null 2>&1 || {
        log "Installing Ansible..."
        pip3 install ansible ansible-lint
    }
    ansible --version | head -1
}

run_provision() {
    log "Provisioning Jenkins agents for ${ENVIRONMENT}..."
    ansible-playbook -i "${INVENTORY}" \
        roles/jenkins-agent/tasks/main.yml \
        -e "env=${ENVIRONMENT}" \
        ${EXTRA_ARGS}
}

run_deploy() {
    log "Deploying application to ${ENVIRONMENT}..."
    ansible-playbook -i "${INVENTORY}" \
        playbook.yml \
        -e "env=${ENVIRONMENT}" \
        ${EXTRA_ARGS}
}

verify_deployment() {
    log "Verifying deployment..."
    ansible -i "${INVENTORY}" web -m shell \
        -a "systemctl status myapp --no-pager" \
        ${EXTRA_ARGS} || true
}

main() {
    log "Starting Ansible deployment"
    log "Environment: ${ENVIRONMENT}"
    log "Action: ${ACTION}"

    check_prerequisites

    case "${ACTION}" in
        provision)
            run_provision
            ;;
        deploy)
            run_deploy
            verify_deployment
            ;;
        both)
            run_provision
            run_deploy
            verify_deployment
            ;;
        *)
            error "Unknown action: ${ACTION}"
            ;;
    esac

    log "Deployment complete!"
}

main
