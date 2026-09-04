#!/bin/bash
# ============================================
# Jenkins Execute Shell: Create EC2 Instance
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

# Configuration
INSTANCE_TYPE="${INSTANCE_TYPE:-t3.micro}"
AMI_ID="${AMI_ID:-ami-0c55b159cbfafe1f0}"   # Amazon Linux 2 (us-east-1)
KEY_NAME="${KEY_NAME:-my-keypair}"
SECURITY_GROUP="${SECURITY_GROUP:-sg-xxxxxxxx}"
SUBNET_ID="${SUBNET_ID:-subnet-xxxxxxxx}"
INSTANCE_NAME="${INSTANCE_NAME:-jenkins-ec2-${BUILD_NUMBER}}"
TAG_VALUE="${TAG_VALUE:-staging}"

echo "============================================"
echo "  Creating EC2 Instance"
echo "============================================"
echo "  Name:           ${INSTANCE_NAME}"
echo "  Instance Type:  ${INSTANCE_TYPE}"
echo "  AMI:            ${AMI_ID}"
echo "  Key Pair:       ${KEY_NAME}"
echo "  Subnet:         ${SUBNET_ID}"
echo "============================================"

# Launch instance
INSTANCE_ID=$(aws ec2 run-instances \
    --image-id "$AMI_ID" \
    --instance-type "$INSTANCE_TYPE" \
    --key-name "$KEY_NAME" \
    --security-group-ids "$SECURITY_GROUP" \
    --subnet-id "$SUBNET_ID" \
    --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=${INSTANCE_NAME}},{Key=Environment,Value=${TAG_VALUE}},{Key=CreatedBy,Value=jenkins}]" \
    --query 'Instances[0].InstanceId' \
    --output text)

echo ""
echo "Instance created: ${INSTANCE_ID}"

# Wait for instance to be running
echo "Waiting for instance to be running..."
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID"

# Get instance details
echo ""
echo "Instance Details:"
aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].[InstanceId,State.Name,InstanceType,PrivateIpAddress,PublicIpAddress,LaunchTime]' \
    --output table

echo ""
echo "============================================"
echo "  Instance ${INSTANCE_NAME} created!"
echo "  SSH: ssh -i ${KEY_NAME}.pem ec2-user@$(aws ec2 describe-instances --instance-ids $INSTANCE_ID --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)"
echo "============================================"
