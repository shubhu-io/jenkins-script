#!/bin/bash
# ============================================
# Jenkins Execute Shell: Lambda Version/Alias
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

FUNCTION_NAME="${LAMBDA_FUNCTION:-my-jenkins-function}"
ACTION="${ACTION:-publish}"  # publish, list, create-alias, update-alias, promote
ALIAS="${ALIAS:-staging}"
VERSION="${VERSION:-}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  Lambda Version Manager"
echo "============================================"

case "$ACTION" in
    publish)
        echo "Publishing new version of ${FUNCTION_NAME}..."
        NEW_VERSION=$(aws lambda publish-version \
            --function-name "$FUNCTION_NAME" \
            --region "$REGION" \
            --query 'Version' \
            --output text)
        echo "Published version: ${NEW_VERSION}"
        ;;

    list)
        echo "Listing versions of ${FUNCTION_NAME}:"
        aws lambda list-versions-by-function \
            --function-name "$FUNCTION_NAME" \
            --region "$REGION" \
            --query 'Versions[*].[Version,LastModified,CodeSize,MemorySize,Timeout]' \
            --output table
        ;;

    create-alias)
        if [ -z "$VERSION" ]; then
            VERSION=$(aws lambda publish-version \
                --function-name "$FUNCTION_NAME" \
                --region "$REGION" \
                --query 'Version' \
                --output text)
            echo "Published version: ${VERSION}"
        fi
        echo "Creating alias '${ALIAS}' -> version ${VERSION}..."
        aws lambda create-alias \
            --function-name "$FUNCTION_NAME" \
            --name "$ALIAS" \
            --function-version "$VERSION" \
            --region "$REGION" \
            --query '[Name,FunctionVersion,RevisionId]' \
            --output table
        ;;

    update-alias)
        if [ -z "$VERSION" ]; then
            VERSION=$(aws lambda publish-version \
                --function-name "$FUNCTION_NAME" \
                --region "$REGION" \
                --query 'Version' \
                --output text)
            echo "Published version: ${VERSION}"
        fi
        echo "Updating alias '${ALIAS}' -> version ${VERSION}..."
        aws lambda update-alias \
            --function-name "$FUNCTION_NAME" \
            --name "$ALIAS" \
            --function-version "$VERSION" \
            --region "$REGION" \
            --query '[Name,FunctionVersion,RevisionId]' \
            --output table
        ;;

    promote)
        echo "Promoting ${ALIAS} to production..."
        CURRENT_VERSION=$(aws lambda get-alias \
            --function-name "$FUNCTION_NAME" \
            --name "$ALIAS" \
            --region "$REGION" \
            --query 'FunctionVersion' \
            --output text)

        aws lambda update-alias \
            --function-name "$FUNCTION_NAME" \
            --name "production" \
            --function-version "$CURRENT_VERSION" \
            --region "$REGION" > /dev/null

        echo "Alias 'production' updated to version ${CURRENT_VERSION}"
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
