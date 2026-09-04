#!/usr/bin/env bash
set -euo pipefail

# Deploy Jenkins on Kubernetes using Helm
# Usage: ./deploy.sh [namespace] [release-name]

NAMESPACE="${1:-jenkins}"
RELEASE_NAME="${2:-jenkins}"
VALUES_FILE="$(dirname "$0")/values.yaml"
CHART_VERSION="4.8.3"

log() { echo -e "\033[1;32m[INFO]\033[0m $1"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $1"; }
error() { echo -e "\033[1;31m[ERROR]\033[0m $1" >&2; exit 1; }

check_prerequisites() {
    log "Checking prerequisites..."

    command -v kubectl >/dev/null 2>&1 || error "kubectl not found. Install: https://kubernetes.io/docs/tasks/tools/"
    command -v helm >/dev/null 2>&1 || error "helm not found. Install: https://helm.sh/docs/intro/install/"

    kubectl cluster-info >/dev/null 2>&1 || error "Cannot connect to Kubernetes cluster. Check your kubeconfig."

    kubectl get sc >/dev/null 2>&1 || warn "No StorageClass found. PVCs may fail to bind."

    log "Prerequisites OK"
}

setup_namespace() {
    log "Creating namespace: ${NAMESPACE}"
    kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -
}

add_helm_repo() {
    log "Adding Jenkins Helm repository..."
    helm repo add jenkins https://charts.jenkins.io 2>/dev/null || true
    helm repo update
}

deploy_jenkins() {
    log "Deploying Jenkins (release: ${RELEASE_NAME})..."

    if [[ -f "${VALUES_FILE}" ]]; then
        helm upgrade --install "${RELEASE_NAME}" jenkins/jenkins \
            --namespace "${NAMESPACE}" \
            --values "${VALUES_FILE}" \
            --version "${CHART_VERSION}" \
            --wait \
            --timeout 10m
    else
        helm upgrade --install "${RELEASE_NAME}" jenkins/jenkins \
            --namespace "${NAMESPACE}" \
            --version "${CHART_VERSION}" \
            --set controller.adminPassword=admin123 \
            --set controller.installPlugins[0]=kubernetes:latest \
            --set controller.installPlugins[1]=workflow-aggregator:latest \
            --set controller.installPlugins[2]=git:latest \
            --wait \
            --timeout 10m
    fi

    log "Jenkins deployed successfully!"
}

print_summary() {
    echo ""
    echo "============================================"
    echo "  Jenkins Kubernetes Deployment Complete!"
    echo "============================================"
    echo ""
    echo "  Namespace:  ${NAMESPACE}"
    echo "  Release:    ${RELEASE_NAME}"
    echo ""

    # Get the external URL
    EXTERNAL_IP=$(kubectl get svc -n "${NAMESPACE}" "${RELEASE_NAME}" -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")
    if [[ -z "${EXTERNAL_IP}" ]]; then
        EXTERNAL_IP=$(kubectl get svc -n "${NAMESPACE}" "${RELEASE_NAME}" -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
    fi

    if [[ -n "${EXTERNAL_IP}" ]]; then
        echo "  URL:        http://${EXTERNAL_IP}:8080"
    else
        echo "  URL:        (pending external IP)"
        echo "              Run: kubectl get svc -n ${NAMESPACE} ${RELEASE_NAME} -w"
    fi

    echo ""
    echo "  Admin Pass: $(kubectl get secret -n ${NAMESPACE} ${RELEASE_NAME} -o jsonpath='{.data.jenkins-admin-password}' | base64 -d 2>/dev/null || echo 'N/A')"
    echo ""
    echo "  Port Forward (if no LoadBalancer):"
    echo "    kubectl port-forward -n ${NAMESPACE} svc/${RELEASE_NAME} 8080:8080"
    echo ""
    echo "============================================"
}

cleanup() {
    log "Cleaning up failed deployment..."
    helm uninstall "${RELEASE_NAME}" -n "${NAMESPACE}" 2>/dev/null || true
}

main() {
    log "Starting Jenkins deployment on Kubernetes..."
    check_prerequisites
    setup_namespace
    add_helm_repo
    deploy_jenkins
    print_summary
}

trap cleanup ERR
main
