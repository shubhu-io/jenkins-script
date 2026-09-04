#!/bin/bash
# ============================================
# Jenkins Execute Shell: AWS Cleanup
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

REGION="${AWS_REGION:-us-east-1}"
DRY_RUN="${DRY_RUN:-true}"  # true, false

echo "============================================"
echo "  AWS Cleanup Tool"
echo "============================================"
echo "  Dry Run: ${DRY_RUN}"
echo "============================================"

# Stop unused EC2 instances
echo ""
echo "Checking for stopped EC2 instances..."
STOPPED=$(aws ec2 describe-instances \
    --region "$REGION" \
    --filters "Name=instance-state-name,Values=stopped" \
    --query 'Reservations[*].Instances[*].[InstanceId,LaunchTime,Tags[?Key==`Name`].Value|[0]]' \
    --output text)

if [ -n "$STOPPED" ]; then
    echo "Stopped instances (candidates for termination):"
    echo "$STOPPED" | while read id launch name; do
        AGE=$(( ($(date +%s) - $(date -d "$launch" +%s 2>/dev/null || echo $(date +%s))) / 86400 ))
        echo "  ${id} - ${name:-unnamed} - stopped for ${AGE} days"
        if [ "$DRY_RUN" = "false" ] && [ $AGE -gt 7 ]; then
            echo "    Terminating ${id}..."
            aws ec2 terminate-instances --instance-ids "$id" --region "$REGION" > /dev/null
        fi
    done
else
    echo "  No stopped instances found"
fi

# Check for unattached EBS volumes
echo ""
echo "Checking for unattached EBS volumes..."
UNATTACHED=$(aws ec2 describe-volumes \
    --region "$REGION" \
    --filters "Name=status,Values=available" \
    --query 'Volumes[*].[VolumeId,Size,CreateTime]' \
    --output text)

if [ -n "$UNATTACHED" ]; then
    echo "Unattached volumes:"
    echo "$UNATTACHED" | while read vol size create; do
        AGE=$(( ($(date +%s) - $(date -d "$create" +%s 2>/dev/null || echo $(date +%s))) / 86400 ))
        echo "  ${vol} - ${size}GB - ${AGE} days old"
        if [ "$DRY_RUN" = "false" ] && [ $AGE -gt 30 ]; then
            echo "    Deleting ${vol}..."
            aws ec2 delete-volume --volume-id "$vol" --region "$REGION" > /dev/null
        fi
    done
else
    echo "  No unattached volumes found"
fi

# Check for old snapshots
echo ""
echo "Checking for old snapshots (>30 days)..."
SNAPSHOTS=$(aws ec2 describe-snapshots \
    --region "$REGION" \
    --owner-ids self \
    --query 'Snapshots[*].[SnapshotId,StartTime,VolumeSize]' \
    --output text)

if [ -n "$SNAPSHOTS" ]; then
    echo "Snapshots:"
    echo "$SNAPSHOTS" | while read snap start size; do
        AGE=$(( ($(date +%s) - $(date -d "$start" +%s 2>/dev/null || echo $(date +%s))) / 86400 ))
        echo "  ${snap} - ${size}GB - ${AGE} days old"
    done
else
    echo "  No snapshots found"
fi

echo ""
echo "============================================"
echo "  Cleanup check complete!"
echo "============================================"
