#!/bin/bash
# ============================================
# Jenkins Execute Shell: ECS Fargate Deploy
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

CLUSTER="${ECS_CLUSTER:-my-cluster}"
SERVICE="${ECS_SERVICE:-my-service}"
IMAGE="${ECR_IMAGE}:${BUILD_NUMBER}"
REGION="${AWS_REGION:-us-east-1}"
TASK_FAMILY="${TASK_FAMILY:-myapp-task}"

echo "============================================"
echo "  ECS Fargate Deployment"
echo "============================================"
echo "  Cluster: ${CLUSTER}"
echo "  Service: ${SERVICE}"
echo "  Image:   ${IMAGE}"
echo "============================================"

# Get current task definition
CURRENT_TASK_DEF=$(aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$SERVICE" \
    --region "$REGION" \
    --query 'services[0].taskDefinition' \
    --output text)

echo "Current task definition: ${CURRENT_TASK_DEF}"

# Get task definition details
TASK_DEF_JSON=$(aws ecs describe-task-definition \
    --task-definition "$CURRENT_TASK_DEF" \
    --region "$REGION" \
    --query 'taskDefinition')

# Update image in task definition
NEW_TASK_DEF=$(echo "$TASK_DEF_JSON" | jq \
    --arg image "$IMAGE" \
    '.containerDefinitions[0].image = $image | del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities)' | \
    aws ecs register-task-definition \
        --family "$TASK_FAMILY" \
        --container-definitions - \
        --region "$REGION" \
        --query 'taskDefinition.taskArn' \
        --output text)

echo "New task definition: ${NEW_TASK_DEF}"

# Update ECS service
echo ""
echo "Updating ECS service..."
aws ecs update-service \
    --cluster "$CLUSTER" \
    --service "$SERVICE" \
    --task-definition "$NEW_TASK_DEF" \
    --force-new-deployment \
    --region "$REGION" \
    --query 'service.{status:status,desiredCount:desiredCount,runningCount:runningCount}' \
    --output table

# Wait for service to stabilize
echo ""
echo "Waiting for service to stabilize (timeout: 10 minutes)..."
if aws ecs wait services-stable \
    --cluster "$CLUSTER" \
    --services "$SERVICE" \
    --region "$REGION"; then
    echo "Deployment successful!"
else
    echo "WARNING: Service did not stabilize in time"
fi

# Show final status
echo ""
echo "Service Status:"
aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$SERVICE" \
    --region "$REGION" \
    --query 'services[0].{status:status,desired:desiredCount,running:runningCount,launchType:launchType}' \
    --output table

echo ""
echo "============================================"
echo "  ECS deployment complete!"
echo "============================================"
