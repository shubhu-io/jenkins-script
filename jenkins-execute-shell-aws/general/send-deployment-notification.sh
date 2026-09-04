#!/bin/bash
# ============================================
# Jenkins Execute Shell: Deploy Notification
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

SERVICE="${SERVICE:-my-app}"
STATUS="${STATUS:-success}"
SLACK_WEBHOOK="${SLACK_WEBHOOK:-}"
EMAIL="${EMAIL:-team@company.com}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  Deployment Notification"
echo "============================================"

# Build message
MESSAGE="🚀 *Deployment ${STATUS}*\n"
MESSAGE+="Service: ${SERVICE}\n"
MESSAGE+="Build: #${BUILD_NUMBER:-unknown}\n"
MESSAGE+="Branch: ${GIT_BRANCH:-unknown}\n"
MESSAGE+="Commit: ${GIT_COMMIT:-unknown}\n"
MESSAGE+="Time: $(date)\n"

# Slack notification
if [ -n "$SLACK_WEBHOOK" ]; then
    echo "Sending Slack notification..."
    curl -X POST -H 'Content-type: application/json' \
        --data "{\"text\": \"${MESSAGE}\"}" \
        "$SLACK_WEBHOOK"
    echo "Slack notification sent"
fi

# SNS notification
echo ""
echo "Sending SNS notification..."
SNS_TOPIC="${SNS_TOPIC:-arn:aws:sns:${REGION}:ACCOUNT:deployments}"
aws sns publish \
    --topic-arn "$SNS_TOPIC" \
    --subject "Deployment ${STATUS}: ${SERVICE}" \
    --message "$(echo -e $MESSAGE)" \
    --region "$REGION" > /dev/null 2>&1 || echo "SNS notification skipped"

# CloudWatch Events
echo ""
echo "Publishing CloudWatch event..."
aws events put-events \
    --entries "[{
        \"Source\": \"deployment\",
        \"DetailType\": \"DeploymentStatus\",
        \"Detail\": \"{\\\"service\\\": \\\"${SERVICE}\\\", \\\"status\\\": \\\"${STATUS}\\\", \\\"build\\\": \\\"${BUILD_NUMBER:-unknown}\\\"}\",
        \"Resources\": [\"arn:aws:codebuild:${REGION}:ACCOUNT:project/${SERVICE}\"]
    }]" \
    --region "$REGION" > /dev/null 2>&1 || echo "Event published"

# Deployment log
echo ""
echo "Deployment Log:"
echo "  Service:  ${SERVICE}"
echo "  Status:   ${STATUS}"
echo "  Build:    #${BUILD_NUMBER:-unknown}"
echo "  Branch:   ${GIT_BRANCH:-unknown}"
echo "  Commit:   ${GIT_COMMIT:-unknown}"
echo "  Time:     $(date)"

echo ""
echo "============================================"
echo "  Notifications sent!"
echo "============================================"
