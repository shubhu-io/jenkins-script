#!/bin/bash
# ============================================
# Jenkins Execute Shell: Lambda Deploy
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

FUNCTION_NAME="${LAMBDA_FUNCTION:-my-jenkins-function}"
RUNTIME="${RUNTIME:-python3.11}"
HANDLER="${HANDLER:-index.handler}"
MEMORY="${MEMORY:-128}"
TIMEOUT="${TIMEOUT:-30}"
REGION="${AWS_REGION:-us-east-1}"
ZIP_FILE="${ZIP_FILE:-deployment-package.zip}"

echo "============================================"
echo "  Lambda Deployment"
echo "============================================"
echo "  Function: ${FUNCTION_NAME}"
echo "  Runtime:  ${RUNTIME}"
echo "  Handler:  ${HANDLER}"
echo "============================================"

# Check if function exists
if aws lambda get-function \
    --function-name "$FUNCTION_NAME" \
    --region "$REGION" > /dev/null 2>&1; then
    echo "Function exists - updating code..."
    aws lambda update-function-code \
        --function-name "$FUNCTION_NAME" \
        --zip-file "fileb://${ZIP_FILE}" \
        --region "$REGION" \
        --query '{CodeSize:CodeSize,LastModified:LastModified}' \
        --output table
else
    echo "Function not found - creating new function..."
    aws lambda create-function \
        --function-name "$FUNCTION_NAME" \
        --runtime "$RUNTIME" \
        --role "arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):role/lambda-execution-role" \
        --handler "$HANDLER" \
        --memory-size "$MEMORY" \
        --timeout "$TIMEOUT" \
        --zip-file "fileb://${ZIP_FILE}" \
        --region "$REGION" \
        --query '{FunctionArn:FunctionArn,State:State}' \
        --output table
fi

# Wait for function to be active
echo ""
echo "Waiting for function to be ready..."
aws lambda wait function-updated-v2 \
    --function-name "$FUNCTION_NAME" \
    --region "$REGION" 2>/dev/null || sleep 5

# Update environment variables if provided
if [ -n "${ENV_VARS:-}" ]; then
    echo ""
    echo "Updating environment variables..."
    aws lambda update-function-configuration \
        --function-name "$FUNCTION_NAME" \
        --region "$REGION" \
        --environment "Variables=${ENV_VARS}" > /dev/null
    echo "Environment variables updated"
fi

# Test the function
echo ""
echo "Testing function..."
aws lambda invoke \
    --function-name "$FUNCTION_NAME" \
    --region "$REGION" \
    --payload '{"test": true}' \
    --cli-binary-format raw-in-base64-out \
    /tmp/lambda-response.json

echo "Response:"
cat /tmp/lambda-response.json | python3 -m json.tool 2>/dev/null || cat /tmp/lambda-response.json

# Show function details
echo ""
echo "Function Details:"
aws lambda get-function \
    --function-name "$FUNCTION_NAME" \
    --region "$REGION" \
    --query 'Configuration.{Name:FunctionName,Runtime:Runtime,Handler:Handler,Memory:MemorySize,Timeout:Timeout,LastModified:LastModified,State:State}' \
    --output table

echo ""
echo "============================================"
echo "  Lambda deployment complete!"
echo "============================================"
