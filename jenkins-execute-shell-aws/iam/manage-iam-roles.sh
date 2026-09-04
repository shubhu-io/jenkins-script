#!/bin/bash
# ============================================
# Jenkins Execute Shell: IAM Role Manager
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

ROLE_NAME="${ROLE_NAME:-my-jenkins-role}"
ACTION="${ACTION:-create}"  # create, list, attach-policy, detach-policy, delete
SERVICE="${SERVICE:-lambda}"  # lambda, ec2, ecs
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  IAM Role Manager"
echo "============================================"

case "$ACTION" in
    create)
        echo "Creating IAM role: ${ROLE_NAME}"

        # Create trust policy
        cat > /tmp/trust-policy.json << EOF
{
    "Version": "2012-10-17",
    "Statement": [{
        "Effect": "Allow",
        "Principal": {"Service": "${SERVICE}.amazonaws.com"},
        "Action": "sts:AssumeRole"
    }]
}
EOF

        aws iam create-role \
            --role-name "$ROLE_NAME" \
            --assume-role-policy-document file:///tmp/trust-policy.json \
            --query 'Role.{Name:RoleName,Arn:Arn,CreateDate:CreateDate}' \
            --output table
        ;;

    list)
        echo "IAM Roles:"
        aws iam list-roles \
            --query 'Roles[*].[RoleName,CreateDate,Arn]' \
            --output table
        ;;

    attach-policy)
        POLICY_ARN="${POLICY_ARN:-}"
        if [ -z "$POLICY_ARN" ]; then
            echo "ERROR: POLICY_ARN is required"
            exit 1
        fi
        echo "Attaching policy to ${ROLE_NAME}..."
        aws iam attach-role-policy \
            --role-name "$ROLE_NAME" \
            --policy-arn "$POLICY_ARN"
        echo "Policy attached"
        ;;

    detach-policy)
        POLICY_ARN="${POLICY_ARN:-}"
        if [ -z "$POLICY_ARN" ]; then
            echo "ERROR: POLICY_ARN is required"
            exit 1
        fi
        echo "Detaching policy from ${ROLE_NAME}..."
        aws iam detach-role-policy \
            --role-name "$ROLE_NAME" \
            --policy-arn "$POLICY_ARN"
        echo "Policy detached"
        ;;

    delete)
        echo "WARNING: Deleting role ${ROLE_NAME}"
        aws iam delete-role --role-name "$ROLE_NAME"
        echo "Role deleted"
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
