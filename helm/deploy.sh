#!/usr/bin/env bash
set -euo pipefail

# Helm Deployment Script with Rollback Support
# Usage: ./deploy.sh <environment> [options]
# Options:
#   --dry-run        Show what would be deployed
#   --rollback       Rollback to previous version
#   --history        Show deployment history

ENVIRONMENT="${1:-}"
CHART_NAME="myapp"
CHART_DIR="$(dirname "$0")"
NAMESPACE="myapp-${ENVIRONMENT:-default}"
DRY_RUN=false
ROLLBACK=false
HISTORY=false

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run) DRY_RUN=true; shift ;;
        --rollback) ROLLBACK=true; shift ;;
        --history) HISTORY=true; shift ;;
        --namespace) NAMESPACE="$2"; shift 2 ;;
        *) shift ;;
    esac
done

[[ -z "${ENVIRONMENT}" ]] && { echo "Usage: $0 <environment> [--dry-run] [--rollback] [--history]"; exit 1; }

check_prerequisites() {
    command -v helm >/dev/null 2>&1 || error "Helm is not installed"
    command -v kubectl >/dev/null 2>&1 || error "kubectl is not installed"
    kubectl cluster-info >/dev/null 2>&1 || error "Cannot connect to Kubernetes cluster"
}

lint_chart() {
    log "Linting Helm chart..."
    helm lint "${CHART_DIR}/${CHART_NAME}" || error "Chart linting failed"
    log "Chart is valid"
}

template_chart() {
    log "Rendering templates..."
    helm template "${CHART_NAME}" "${CHART_DIR}/${CHART_NAME}" \
        -f "${CHART_DIR}/${CHART_NAME}/values.yaml" \
        -f "${CHART_DIR}/${CHART_NAME}/values-${ENVIRONMENT}.yaml" \
        > /dev/null
    log "Templates rendered successfully"
}

deploy() {
    log "Deploying ${CHART_NAME} to ${ENVIRONMENT}..."
    log "Namespace: ${NAMESPACE}"

    local VALUES_ARGS="-f ${CHART_DIR}/${CHART_NAME}/values.yaml -f ${CHART_DIR}/${CHART_NAME}/values-${ENVIRONMENT}.yaml"

    if [[ "${DRY_RUN}" == true ]]; then
        log "[DRY-RUN] Would deploy:"
        helm upgrade --install "${CHART_NAME}" "${CHART_DIR}/${CHART_NAME}" \
            --namespace "${NAMESPACE}" \
            --create-namespace \
            ${VALUES_ARGS} \
            --dry-run
        return
    fi

    # Save current revision for rollback
    local CURRENT_REVISION
    CURRENT_REVISION=$(helm history "${CHART_NAME}" -n "${NAMESPACE}" --max 1 -o json 2>/dev/null | grep -o '"revision":[0-9]*' | cut -d: -f2 || echo "0")

    helm upgrade --install "${CHART_NAME}" "${CHART_DIR}/${CHART_NAME}" \
        --namespace "${NAMESPACE}" \
        --create-namespace \
        ${VALUES_ARGS} \
        --wait \
        --timeout 5m

    log "Deployment complete!"

    # Verify
    log "Verifying deployment..."
    kubectl rollout status deployment/"${CHART_NAME}" -n "${NAMESPACE}" --timeout=300s

    echo ""
    echo "============================================"
    echo "  Deployment Summary"
    echo "============================================"
    echo "  Release:    ${CHART_NAME}"
    echo "  Namespace:  ${NAMESPACE}"
    echo "  Previous:   #${CURRENT_REVISION}"
    echo "  Current:    #$(helm history "${CHART_NAME}" -n "${NAMESPACE}" --max 1 -o json | grep -o '"revision":[0-9]*' | cut -d: -f2)"
    echo "============================================"
}

rollback_release() {
    log "Rolling back ${CHART_NAME}..."
    helm rollback "${CHART_NAME}" -n "${NAMESPACE}"
    log "Rollback complete!"
    kubectl rollout status deployment/"${CHART_NAME}" -n "${NAMESPACE}" --timeout=300s
}

show_history() {
    log "Deployment history for ${CHART_NAME}:"
    helm history "${CHART_NAME}" -n "${NAMESPACE}"
}

main() {
    check_prerequisites

    if [[ "${HISTORY}" == true ]]; then
        show_history
    elif [[ "${ROLLBACK}" == true ]]; then
        rollback_release
    else
        lint_chart
        template_chart
        deploy
    fi
}

main
