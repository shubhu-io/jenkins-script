#!/bin/bash
# ============================================
# Jenkins Execute Shell: Lambda Rollback
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

FUNCTION_NAME="${LAMBDA_FUNCTION:-my-jenkins-function}"
REGION="${AWS_REGION:-us-east-1}"
ROLLBACK_VERSION="${ROLLBACK_VERSION:-}"

echo "============================================"
echo "  Lambda Rollback"
echo "============================================"

# Get current version
CURRENT_VERSION=$(aws lambda get-alias \
    --function-name "$FUNCTION_NAME" \
    --name "staging" \
    --region "$REGION" \
    --query 'FunctionVersion' \
    --output text 2>/dev/null || echo "")

echo "Current version: ${CURRENT_VERSION:-unknown}"

# List recent versions
echo ""
echo "Recent versions:"
aws lambda list-versions-by-function \
    --function-name "$FUNCTION_NAME" \
    --region "$REGION" \
    --query 'Versions[-5:].[Version,LastModified,CodeSize]' \
    --output table

# Determine rollback target
if [ -z "$ROLLBACK_VERSION" ] && [ "$CURRENT_VERSION" != "" ]; then
    # Get previous version
    PREV_VERSION=$(aws lambda list-versions-by-function \
        --function-name "$FUNCTION_NAME" \
        --region "$REGION" \
        --query "Versions[?Version=='${CURRENT_VERSION}'] | [0].PreviousVersion" \
        --output text 2>/dev/null)

    if [ -z "$PREV_VERSION" ] || [ "$PREV_VERSION" = "None" ]; then
        # Fallback: get version before current
        ROLLBACK_VERSION=$(aws lambda list-versions-by-function \
            --function-name "$FUNCTION_NAME" \
            --region "$REGION" \
            --query "Versions[-2].Version" \
            --output text)
    else
        ROLLBACK_VERSION="$PREV_VERSION"
    fi
fi

if [ -z "$ROLLBACK_VERSION" ] || [ "$ROLLBACK_VERSION" = "None" ]; then
    echo "ERROR: Could not determine rollback version"
    exit 1
fi

echo ""
echo "Rolling back to version: ${ROLLBACK_VERSION}"

# Update alias
aws lambda update-alias \
    --function-name "$FUNCTION_NAME" \
    --name "staging" \
    --function-version "$ROLLBACK_VERSION" \
    --region "$REGION"

# Update production alias too if it exists
if aws lambda get-alias --function-name "$FUNCTION_NAME" --name "production" --region "$REGION" > /dev/null 2>&1; then
    aws lambda update-alias \
        --function-name "$FUNCTION_NAME" \
        --name "production" \
        --function-version "$ROLLBACK_VERSION" \
        --region "$REGION" > /dev/null
    echo "Production alias also updated"
fi

# Verify
echo ""
echo "Verifying rollback..."
NEW_VERSION=$(aws lambda get-alias \
    --function-name "$FUNCTION_NAME" \
    --name "staging" \
    --region "$REGION" \
    --query 'FunctionVersion' \
    --output text)

echo "Staging alias now points to version: ${NEW_VERSION}"

echo ""
echo "============================================"
echo "  Rollback complete!"
echo "============================================"
