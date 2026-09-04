#!/bin/bash
# ============================================
# Jenkins Execute Shell: EKS Deploy
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

CLUSTER="${EKS_CLUSTER:-my-eks-cluster}"
NAMESPACE="${K8S_NAMESPACE:-default}"
IMAGE="${ECR_IMAGE}:${BUILD_NUMBER}"
DEPLOYMENT="${K8S_DEPLOYMENT:-myapp}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  EKS Deployment"
echo "============================================"
echo "  Cluster:    ${CLUSTER}"
echo "  Namespace:  ${NAMESPACE}"
echo "  Deployment: ${DEPLOYMENT}"
echo "  Image:      ${IMAGE}"
echo "============================================"

# Configure kubectl
echo ""
echo "Configuring kubectl..."
aws eks update-kubeconfig \
    --name "$CLUSTER" \
    --region "$REGION"

# Verify connection
echo ""
echo "Verifying cluster connection..."
kubectl cluster-info
kubectl get nodes

# Update deployment image
echo ""
echo "Updating deployment image..."
kubectl set image deployment/"${DEPLOYMENT}" \
    "${DEPLOYMENT}=${IMAGE}" \
    --namespace="$NAMESPACE"

# Wait for rollout
echo ""
echo "Waiting for rollout to complete..."
kubectl rollout status deployment/"${DEPLOYMENT}" \
    --namespace="$NAMESPACE" \
    --timeout=300s

# Show status
echo ""
echo "Deployment Status:"
kubectl get deployment "${DEPLOYMENT}" -n "$NAMESPACE"

echo ""
echo "Pod Status:"
kubectl get pods -n "$NAMESPACE" -l "app=${DEPLOYMENT}" -o wide

echo ""
echo "============================================"
echo "  EKS deployment complete!"
echo "============================================"
