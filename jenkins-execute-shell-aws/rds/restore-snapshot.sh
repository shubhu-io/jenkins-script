#!/bin/bash
# ============================================
# Jenkins Execute Shell: RDS Restore
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

SNAPSHOT_ID="${SNAPSHOT_ID:-manual-snapshot-123}"
NEW_INSTANCE_ID="${NEW_INSTANCE_ID:-restored-db-${BUILD_NUMBER}}"
INSTANCE_CLASS="${INSTANCE_CLASS:-db.t3.micro}"
SUBNET_GROUP="${SUBNET_GROUP:-default}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  RDS Restore from Snapshot"
echo "============================================"
echo "  Snapshot:  ${SNAPSHOT_ID}"
echo "  New DB:    ${NEW_INSTANCE_ID}"
echo "  Class:     ${INSTANCE_CLASS}"
echo "============================================"

# Restore from snapshot
echo ""
echo "Restoring database from snapshot..."
aws rds restore-db-instance-from-db-snapshot \
    --db-instance-identifier "$NEW_INSTANCE_ID" \
    --db-snapshot-identifier "$SNAPSHOT_ID" \
    --db-instance-class "$INSTANCE_CLASS" \
    --db-subnet-group-name "$SUBNET_GROUP" \
    --multi-az \
    --region "$REGION" \
    --query 'DBInstance.{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Class:DBInstanceClass}' \
    --output table

# Wait for restore to complete
echo ""
echo "Waiting for database to become available (this may take several minutes)..."
if aws rds wait db-instance-available \
    --db-instance-identifier "$NEW_INSTANCE_ID" \
    --region "$REGION"; then
    echo "Database is available!"
else
    echo "WARNING: Timeout waiting for database"
fi

# Show endpoint
echo ""
echo "Database Details:"
aws rds describe-db-instances \
    --db-instance-identifier "$NEW_INSTANCE_ID" \
    --region "$REGION" \
    --query 'DBInstances[0].{ID:DBInstanceIdentifier,Endpoint:Endpoint.Address,Port:Endpoint.Port,Status:DBInstanceStatus,Engine:Engine,EngineVersion:EngineVersion}' \
    --output table

# Copy snapshot to backup location
echo ""
echo "Backing up restored database..."
BACKUP_SNAPSHOT="backup-restored-$(date +%Y%m%d)"
aws rds create-db-snapshot \
    --db-instance-identifier "$NEW_INSTANCE_ID" \
    --db-snapshot-identifier "$BACKUP_SNAPSHOT" \
    --region "$REGION" > /dev/null
echo "Backup snapshot: ${BACKUP_SNAPSHOT}"

echo ""
echo "============================================"
echo "  Restore complete!"
echo "  Endpoint: ${NEW_INSTANCE_ID} (check above)"
echo "============================================"
