#!/bin/bash
# ============================================
# Jenkins Execute Shell: RDS Status
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

INSTANCE_ID="${RDS_INSTANCE:-my-jenkins-db}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  RDS Instance Status"
echo "============================================"

# Instance details
echo ""
echo "Instance Details:"
aws rds describe-db-instances \
    --db-instance-identifier "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'DBInstances[0].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,EngineVersion:EngineVersion,Class:DBInstanceClass,MultiAZ:MultiAZStorage,Storage:AllocatedStorage,Encrypted:StorageEncrypted}' \
    --output table

# Endpoint
echo ""
echo "Connection Info:"
aws rds describe-db-instances \
    --db-instance-identifier "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'DBInstances[0].{Endpoint:Endpoint.Address,Port:Endpoint.Port,Username:MasterUsername}' \
    --output table

# Recent snapshots
echo ""
echo "Recent Snapshots:"
aws rds describe-db-snapshots \
    --db-instance-identifier "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'sort_by(DBSnapshots,&SnapshotCreateTime)[-5:].[DBSnapshotIdentifier,Status,SnapshotCreateTime]' \
    --output table

# CPU and connections (CloudWatch)
echo ""
echo "Recent Metrics (last 1 hour):"
aws cloudwatch get-metric-statistics \
    --namespace AWS/RDS \
    --metric-name CPUUtilization \
    --dimensions Name=DBInstanceIdentifier,Value="$INSTANCE_ID" \
    --start-time "$(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S 2>/dev/null || date -u -v-1H +%Y-%m-%dT%H:%M:%S)" \
    --end-time "$(date -u +%Y-%m-%dT%H:%M:%S)" \
    --period 300 \
    --statistics Average Maximum \
    --region "$REGION" \
    --query 'Datapoints[*].[Timestamp,Average,Maximum]' \
    --output table 2>/dev/null || echo "Metrics unavailable"

echo ""
echo "============================================"
echo "  Status check complete!"
echo "============================================"
