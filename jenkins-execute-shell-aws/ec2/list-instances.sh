#!/bin/bash
# ============================================
# Jenkins Execute Shell: List EC2 Instances
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

echo "============================================"
echo "  AWS EC2 Instance Listing"
echo "============================================"

# List all instances with key details
echo ""
echo "All EC2 Instances:"
echo "------------------"
aws ec2 describe-instances \
    --query 'Reservations[*].Instances[*].[InstanceId,State.Name,InstanceType,PrivateIpAddress,Tags[?Key==`Name`].Value|[0]]' \
    --output table

# Count instances by state
echo ""
echo "Instance Count by State:"
echo "------------------------"
aws ec2 describe-instances \
    --query 'Reservations[*].Instances[*].[State.Name]' \
    --output text | sort | uniq -c | sort -rn

# List only running instances
echo ""
echo "Running Instances:"
echo "------------------"
aws ec2 describe-instances \
    --filters "Name=instance-state-name,Values=running" \
    --query 'Reservations[*].Instances[*].[InstanceId,InstanceType,PrivateIpAddress,PublicIpAddress,LaunchTime]' \
    --output table

# List instances with their names
echo ""
echo "Instances with Names:"
echo "---------------------"
for instance_id in $(aws ec2 describe-instances \
    --filters "Name=instance-state-name,Values=running" \
    --query 'Reservations[*].Instances[*].InstanceId' \
    --output text); do

    NAME=$(aws ec2 describe-instances \
        --instance-ids "$instance_id" \
        --query 'Reservations[0].Instances[0].Tags[?Key==`Name`].Value|[0]' \
        --output text 2>/dev/null || echo "N/A")

    TYPE=$(aws ec2 describe-instances \
        --instance-ids "$instance_id" \
        --query 'Reservations[0].Instances[0].InstanceType' \
        --output text)

    echo "  $instance_id | $NAME | $TYPE"
done

echo ""
echo "============================================"
echo "  Total instances: $(aws ec2 describe-instances --query 'Reservations[*].Instances[*].InstanceId' --output text | wc -w)"
echo "============================================"
