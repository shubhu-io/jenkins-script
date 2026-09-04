#!/bin/bash
# ============================================
# Jenkins Execute Shell: CloudWatch Metrics
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

SERVICE="${SERVICE:-ec2}"
INSTANCE_ID="${INSTANCE_ID:-}"
METRIC="${METRIC:-CPUUtilization}"
REGION="${AWS_REGION:-us-east-1}"
HOURS="${HOURS:-1}"

echo "============================================"
echo "  CloudWatch Metrics"
echo "============================================"
echo "  Service: ${SERVICE}"
echo "  Metric:  ${METRIC}"
echo "  Period:  ${HOURS} hours"
echo "============================================"

# Build dimensions
case "$SERVICE" in
    ec2)
        DIMENSIONS="Name=InstanceId,Value=${INSTANCE_ID}"
        NAMESPACE="AWS/EC2"
        ;;
    rds)
        DIMENSIONS="Name=DBInstanceIdentifier,Value=${INSTANCE_ID}"
        NAMESPACE="AWS/RDS"
        ;;
    ecs)
        DIMENSIONS="Name=ClusterName,Value=${INSTANCE_ID}"
        NAMESPACE="AWS/ECS"
        ;;
    lambda)
        DIMENSIONS="Name=FunctionName,Value=${INSTANCE_ID}"
        NAMESPACE="AWS/Lambda"
        ;;
    *)
        echo "Unknown service: $SERVICE"
        exit 1
        ;;
esac

START_TIME=$(date -u -d "${HOURS} hours ago" +%Y-%m-%dT%H:%M:%S 2>/dev/null || \
             date -u -v-${HOURS}H +%Y-%m-%dT%H:%M:%S)
END_TIME=$(date -u +%Y-%m-%dT%H:%M:%S)

echo ""
echo "Metrics:"
aws cloudwatch get-metric-statistics \
    --namespace "$NAMESPACE" \
    --metric-name "$METRIC" \
    --dimensions "$DIMENSIONS" \
    --start-time "$START_TIME" \
    --end-time "$END_TIME" \
    --period 300 \
    --statistics Average Maximum Minimum \
    --region "$REGION" \
    --query 'sort_by(Datapoints,&Timestamp)[*].[Timestamp,Average,Maximum,Minimum]' \
    --output table

# Get all metrics for the resource
echo ""
echo "All available metrics for ${INSTANCE_ID}:"
aws cloudwatch list-metrics \
    --namespace "$NAMESPACE" \
    --region "$REGION" \
    --query "Metrics[?Dimensions[?Name=='$(echo $DIMENSIONS | cut -d= -f1)' && Value=='$(echo $DIMENSIONS | cut -d= -f2)']].MetricName" \
    --output text 2>/dev/null | tr '\t' '\n' | sort -u

echo ""
echo "============================================"
echo "  Metrics retrieved!"
echo "============================================"
