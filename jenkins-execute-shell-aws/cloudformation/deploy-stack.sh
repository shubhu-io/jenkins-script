#!/bin/bash
# ============================================
# Jenkins Execute Shell: CloudFormation Deploy
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

STACK_NAME="${STACK_NAME:-my-jenkins-stack}"
TEMPLATE_FILE="${TEMPLATE_FILE:-template.yaml}"
REGION="${AWS_REGION:-us-east-1}"
ACTION="${ACTION:-deploy}"  # deploy, status, delete, rollback
PARAMS_FILE="${PARAMS_FILE:-}"

echo "============================================"
echo "  CloudFormation Stack Manager"
echo "============================================"

case "$ACTION" in
    deploy)
        echo "Deploying stack: ${STACK_NAME}"

        # Build deploy command
        DEPLOY_CMD="aws cloudformation deploy \
            --template-file ${TEMPLATE_FILE} \
            --stack-name ${STACK_NAME} \
            --region ${REGION} \
            --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM \
            --tags Key=ManagedBy,Value=jenkins Key=Environment,Value=staging"

        # Add parameters if file provided
        if [ -n "$PARAMS_FILE" ] && [ -f "$PARAMS_FILE" ]; then
            DEPLOY_CMD="${DEPLOY_CMD} --parameter-overrides file://${PARAMS_FILE}"
        fi

        # Add build info tag
        DEPLOY_CMD="${DEPLOY_CMD} Key=BuildNumber,Value=${BUILD_NUMBER:-unknown}"

        # Execute deploy
        eval $DEPLOY_CMD

        echo "Stack deployed successfully!"
        ;;

    status)
        echo "Stack status:"
        aws cloudformation describe-stacks \
            --stack-name "$STACK_NAME" \
            --region "$REGION" \
            --query 'Stacks[0].{Name:StackName,Status:StackStatus,Created:CreationTime,Updated:LastUpdatedTime}' \
            --output table

        echo ""
        echo "Stack Outputs:"
        aws cloudformation describe-stacks \
            --stack-name "$STACK_NAME" \
            --region "$REGION" \
            --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
            --output table 2>/dev/null || echo "No outputs"

        echo ""
        echo "Stack Events (last 5):"
        aws cloudformation describe-stack-events \
            --stack-name "$STACK_NAME" \
            --region "$REGION" \
            --query 'StackEvents[:5].[*].[Timestamp,LogicalResourceId,ResourceStatus,ResourceStatusReason]' \
            --output table
        ;;

    delete)
        echo "WARNING: Deleting stack ${STACK_NAME}"
        aws cloudformation delete-stack \
            --stack-name "$STACK_NAME" \
            --region "$REGION"

        echo "Waiting for deletion..."
        if aws cloudformation wait stack-delete-complete \
            --stack-name "$STACK_NAME" \
            --region "$REGION"; then
            echo "Stack deleted successfully"
        else
            echo "WARNING: Stack deletion may have failed"
        fi
        ;;

    rollback)
        echo "Rolling back stack ${STACK_NAME}..."
        aws cloudformation cancel-update-stack \
            --stack-name "$STACK_NAME" \
            --region "$REGION" 2>/dev/null || echo "No update in progress"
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
