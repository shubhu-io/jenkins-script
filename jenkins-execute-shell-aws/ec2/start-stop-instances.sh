#!/bin/bash
# ============================================
# Jenkins Execute Shell: Start/Stop EC2 Instances
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

# Configuration - set these as Jenkins environment variables or edit here
ACTION="${ACTION:-start}"           # start or stop
TAG_NAME="${TAG_NAME:-Environment}" # Tag key to filter by
TAG_VALUE="${TAG_VALUE:-staging}"   # Tag value to filter by

echo "============================================"
echo "  EC2 Instance ${ACTION^} Operation"
echo "============================================"
echo "  Action:  ${ACTION}"
echo "  Tag:     ${TAG_NAME}=${TAG_VALUE}"
echo "============================================"

# Find instances by tag
INSTANCE_IDS=$(aws ec2 describe-instances \
    --filters "Name=tag:${TAG_NAME},Values=${TAG_VALUE}" \
               "Name=instance-state-name,Values=$([ "$ACTION" = "start" ] && echo "stopped" || echo "running")" \
    --query 'Reservations[*].Instances[*].InstanceId' \
    --output text)

if [ -z "$INSTANCE_IDS" ]; then
    echo "No instances found matching criteria."
    exit 0
fi

echo ""
echo "Instances to ${ACTION}:"
echo "$INSTANCE_IDS" | tr '\t' '\n'

# Perform action
if [ "$ACTION" = "start" ]; then
    echo ""
    echo "Starting instances..."
    aws ec2 start-instances --instance-ids $INSTANCE_IDS --output table

    echo ""
    echo "Waiting for instances to be running..."
    aws ec2 wait instance-running --instance-ids $INSTANCE_IDS
    echo "All instances are now running!"

elif [ "$ACTION" = "stop" ]; then
    echo ""
    echo "Stopping instances..."
    aws ec2 stop-instances --instance-ids $INSTANCE_IDS --output table

    echo ""
    echo "Waiting for instances to stop..."
    aws ec2 wait instance-stopped --instance-ids $INSTANCE_IDS
    echo "All instances are now stopped!"
fi

# Show final status
echo ""
echo "Final Status:"
aws ec2 describe-instances \
    --instance-ids $INSTANCE_IDS \
    --query 'Reservations[*].Instances[*].[InstanceId,State.Name,InstanceType]' \
    --output table

echo ""
echo "============================================"
echo "  Operation complete!"
echo "============================================"
