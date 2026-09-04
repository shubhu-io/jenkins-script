#!/bin/bash
# ============================================
# Jenkins Execute Shell: Create Alarm
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

ALARM_NAME="${ALARM_NAME:-my-jenkins-alarm}"
SERVICE="${SERVICE:-ec2}"
INSTANCE_ID="${INSTANCE_ID:-}"
METRIC="${METRIC:-CPUUtilization}"
THRESHOLD="${THRESHOLD:-80}"
REGION="${AWS_REGION:-us-east-1}"
SNS_TOPIC="${SNS_TOPIC:-arn:aws:sns:${AWS_REGION:-us-east-1}:ACCOUNT:my-alerts}"

echo "============================================"
echo "  CloudWatch Alarm Creator"
echo "============================================"
echo "  Alarm:     ${ALARM_NAME}"
echo "  Metric:    ${METRIC}"
echo "  Threshold: ${THRESHOLD}"
echo "============================================"

# Build dimensions based on service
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

# Create the alarm
echo ""
echo "Creating CloudWatch alarm..."
aws cloudwatch put-metric-alarm \
    --alarm-name "$ALARM_NAME" \
    --namespace "$NAMESPACE" \
    --metric-name "$METRIC" \
    --dimensions "$DIMENSIONS" \
    --statistic Average \
    --period 300 \
    --evaluation-periods 3 \
    --threshold "$THRESHOLD" \
    --comparison-operator GreaterThanThreshold \
    --alarm-actions "$SNS_TOPIC" \
    --ok-actions "$SNS_TOPIC" \
    --region "$REGION"

echo "Alarm created successfully!"

# Show alarm details
echo ""
echo "Alarm Details:"
aws cloudwatch describe-alarms \
    --alarm-names "$ALARM_NAME" \
    --region "$REGION" \
    --query 'MetricAlarms[0].{Name:AlarmName,State:StateValue,Metric:MetricName,Threshold:Threshold,StatusReason:StateReason}' \
    --output table

echo ""
echo "============================================"
echo "  Alarm ${ALARM_NAME} created!"
echo "============================================"
