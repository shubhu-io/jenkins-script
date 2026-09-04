#!/bin/bash
# ============================================
# Jenkins Execute Shell: RDS Snapshot
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

INSTANCE_ID="${RDS_INSTANCE:-my-jenkins-db}"
SNAPSHOT_ID="${SNAPSHOT_ID:-manual-${BUILD_NUMBER}-$(date +%Y%m%d)}"
REGION="${AWS_REGION:-us-east-1}"
ACTION="${ACTION:-create}"  # create, list, delete

echo "============================================"
echo "  RDS Snapshot Manager"
echo "============================================"

case "$ACTION" in
    create)
        echo "Creating snapshot: ${SNAPSHOT_ID}"
        aws rds create-db-snapshot \
            --db-instance-identifier "$INSTANCE_ID" \
            --db-snapshot-identifier "$SNAPSHOT_ID" \
            --region "$REGION" \
            --query 'DBSnapshot.{ID:DBSnapshotIdentifier,Status:Status,Instance:DBInstanceIdentifier}' \
            --output table

        echo ""
        echo "Waiting for snapshot to complete..."
        aws rds wait db-snapshot-available \
            --db-snapshot-identifier "$SNAPSHOT_ID" \
            --region "$REGION"

        echo "Snapshot ready!"
        ;;

    list)
        echo "Snapshots for ${INSTANCE_ID}:"
        aws rds describe-db-snapshots \
            --db-instance-identifier "$INSTANCE_ID" \
            --region "$REGION" \
            --query 'DBSnapshots[*].[DBSnapshotIdentifier,Status,SnapshotCreateTime,AllocatedStorage]' \
            --output table
        ;;

    delete)
        echo "Deleting snapshot: ${SNAPSHOT_ID}"
        aws rds delete-db-snapshot \
            --db-snapshot-identifier "$SNAPSHOT_ID" \
            --region "$REGION" \
            --query 'DBSnapshot.{ID:DBSnapshotIdentifier,Status:Status}' \
            --output table
        echo "Snapshot deleted"
        ;;

    *)
        echo "Unknown action: $ACTION"
        exit 1
        ;;
esac

echo ""
echo "============================================"
echo "  Operation complete!"
echo "============================================"
