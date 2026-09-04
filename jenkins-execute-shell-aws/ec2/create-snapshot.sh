#!/bin/bash
# ============================================
# Jenkins Execute Shell: Create EBS Snapshots
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

# Configuration
VOLUME_IDS="${VOLUME_IDS:-}"         # Comma-separated volume IDs, empty = all volumes
INSTANCE_ID="${INSTANCE_ID:-}"       # Filter by instance ID
RETENTION_DAYS="${RETENTION_DAYS:-7}"
DESCRIPTION="Jenkins Snapshot - Build #${BUILD_NUMBER}"

echo "============================================"
echo "  EBS Snapshot Creator"
echo "============================================"

# Get volumes to snapshot
if [ -n "$INSTANCE_ID" ]; then
    echo "Finding volumes for instance: ${INSTANCE_ID}"
    VOLUME_IDS=$(aws ec2 describe-volumes \
        --filters "Name=attachment.instance-id,Values=${INSTANCE_ID}" \
        --query 'Volumes[*].VolumeId' \
        --output text)
elif [ -z "$VOLUME_IDS" ]; then
    echo "Finding all attached volumes..."
    VOLUME_IDS=$(aws ec2 describe-volumes \
        --filters "Name=status,Values=in-use" \
        --query 'Volumes[*].VolumeId' \
        --output text)
fi

echo "Volumes to snapshot:"
echo "$VOLUME_IDS" | tr '\t' '\n'

# Create snapshots
SNAPSHOT_IDS=""
for VOL_ID in $VOLUME_IDS; do
    echo ""
    echo "Creating snapshot for volume: ${VOL_ID}"
    SNAP_ID=$(aws ec2 create-snapshot \
        --volume-id "$VOL_ID" \
        --description "${DESCRIPTION}" \
        --tag-specifications "ResourceType=snapshot,Tags=[{Key=CreatedBy,Value=jenkins},{Key=BuildNumber,Value=${BUILD_NUMBER}}]" \
        --query 'SnapshotId' \
        --output text)
    echo "  Snapshot: ${SNAP_ID}"
    SNAPSHOT_IDS="${SNAPSHOT_IDS} ${SNAP_ID}"
done

echo ""
echo "Waiting for snapshots to complete..."
for SNAP_ID in $SNAPSHOT_IDS; do
    aws ec2 wait snapshot-completed --snapshot-ids "$SNAP_ID"
    echo "  ${SNAP_ID} completed"
done

# Show snapshot details
echo ""
echo "Snapshots Created:"
aws ec2 describe-snapshots \
    --snapshot-ids $SNAPSHOT_IDS \
    --query 'Snapshots[*].[SnapshotId,VolumeId,State,StartTime,VolumeSize]' \
    --output table

# Clean old snapshots
echo ""
echo "Cleaning snapshots older than ${RETENTION_DAYS} days..."
CUTOFF_DATE=$(date -d "-${RETENTION_DAYS} days" +%Y-%m-%dT%H:%M:%S 2>/dev/null || \
              date -v-${RETENTION_DAYS}d +%Y-%m-%dT%H:%M:%S 2>/dev/null || \
              date +%Y-%m-%dT%H:%M:%S)

OLD_SNAPSHOTS=$(aws ec2 describe-snapshots \
    --filters "Name=tag:CreatedBy,Values=jenkins" \
    --query "Snapshots[?StartTime<'${CUTOFF_DATE}'].SnapshotId" \
    --output text)

if [ -n "$OLD_SNAPSHOTS" ]; then
    for OLD_SNAP in $OLD_SNAPSHOTS; do
        echo "  Deleting old snapshot: ${OLD_SNAP}"
        aws ec2 delete-snapshot --snapshot-id "$OLD_SNAP"
    done
    echo "Cleaned up old snapshots"
else
    echo "No old snapshots to clean"
fi

echo ""
echo "============================================"
echo "  Snapshot operation complete!"
echo "============================================"
