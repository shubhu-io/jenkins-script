#!/bin/bash
# ============================================
# Jenkins Execute Shell: Lambda Invoke
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

FUNCTION_NAME="${LAMBDA_FUNCTION:-my-jenkins-function}"
PAYLOAD="${PAYLOAD:-{}}"
REGION="${AWS_REGION:-us-east-1}"
INVOCATION_TYPE="${INVOCATION_TYPE:-RequestResponse}"  # RequestResponse, Event, DryRun
LOG_TYPE="${LOG_TYPE:-Tail}"  # Tail, None

echo "============================================"
echo "  Lambda Invoke"
echo "============================================"
echo "  Function: ${FUNCTION_NAME}"
echo "  Type:     ${INVOCATION_TYPE}"
echo "============================================"

# Invoke the function
echo ""
echo "Invoking function..."
aws lambda invoke \
    --function-name "$FUNCTION_NAME" \
    --invocation-type "$INVOCATION_TYPE" \
    --log-type "$LOG_TYPE" \
    --payload "$PAYLOAD" \
    --cli-binary-format raw-in-base64-out \
    --region "$REGION" \
    /tmp/lambda-response.json

# Show response
echo ""
echo "Response:"
cat /tmp/lambda-response.json | python3 -m json.tool 2>/dev/null || cat /tmp/lambda-response.json

# Show logs if available
if [ "$LOG_TYPE" = "Tail" ]; then
    LOG_RESULT=$(cat /tmp/lambda-response.json)
    echo ""
    echo "Function Logs:"
    echo "$LOG_RESULT" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    if 'body' in data:
        body = data['body']
        if isinstance(body, str):
            print(body[:2000])
        else:
            print(json.dumps(body, indent=2)[:2000])
except:
    pass
" 2>/dev/null
fi

echo ""
echo "============================================"
echo "  Lambda invocation complete!"
echo "============================================"
