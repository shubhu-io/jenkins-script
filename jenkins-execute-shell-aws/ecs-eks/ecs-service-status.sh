#!/bin/bash
# ============================================
# Jenkins Execute Shell: ECS Service Status
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

CLUSTER="${ECS_CLUSTER:-my-cluster}"
SERVICE="${ECS_SERVICE:-my-service}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  ECS Service Status"
echo "============================================"

# Service overview
echo ""
echo "Service Overview:"
aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$SERVICE" \
    --region "$REGION" \
    --query 'services[0].{Name:serviceName,Status:status,Desired:desiredCount,Running:runningCount,LaunchType:launchType,TaskDefinition:taskDefinition}' \
    --output table

# Active deployments
echo ""
echo "Active Deployments:"
aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$SERVICE" \
    --region "$REGION" \
    --query 'services[0].deployments[*].[status,desiredCount,runningCount,taskDefinition,rolloutState]' \
    --output table

# Running tasks
echo ""
echo "Running Tasks:"
TASKS=$(aws ecs list-tasks \
    --cluster "$CLUSTER" \
    --service-name "$SERVICE" \
    --region "$REGION" \
    --query 'taskArns' \
    --output text)

if [ -n "$TASKS" ]; then
    aws ecs describe-tasks \
        --cluster "$CLUSTER" \
        --tasks $TASKS \
        --region "$REGION" \
        --query 'tasks[*].[taskArn,desiredStatus,lastStatus,healthStatus,containers[*].{Name:name,Status:lastStatus,Health:healthStatus}]' \
        --output table
else
    echo "No running tasks"
fi

# Health check
echo ""
echo "Health Status:"
HEALTH=$(aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$SERVICE" \
    --region "$REGION" \
    --query 'services[0].{Desired:desiredCount,Running:runningCount}' \
    --output json)

DESIRED=$(echo "$HEALTH" | jq -r '.Desired')
RUNNING=$(echo "$HEALTH" | jq -r '.Running')

if [ "$DESIRED" = "$RUNNING" ]; then
    echo "  Status: HEALTHY (${RUNNING}/${DESIRED} tasks)"
else
    echo "  Status: UNHEALTHY (${RUNNING}/${DESIRED} tasks)"
fi

echo ""
echo "============================================"
echo "  Status check complete!"
echo "============================================"
