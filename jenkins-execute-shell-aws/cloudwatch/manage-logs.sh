#!/bin/bash
# ============================================
# Jenkins Execute Shell: CloudWatch Logs
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

LOG_GROUP="${LOG_GROUP:-/aws/lambda/my-function}"
REGION="${AWS_REGION:-us-east-1}"
ACTION="${ACTION:-tail}"  # tail, search, export
SEARCH_TERM="${SEARCH_TERM:-ERROR}"
MINUTES="${MINUTES:-60}"

echo "============================================"
echo "  CloudWatch Logs Manager"
echo "============================================"

case "$ACTION" in
    tail)
        echo "Recent logs from ${LOG_GROUP} (last ${MINUTES} minutes):"
        STREAMS=$(aws logs describe-log-streams \
            --log-group-name "$LOG_GROUP" \
            --region "$REGION" \
            --order-by LastEventTime \
            --descending \
            --limit 1 \
            --query 'logStreams[0].logStreamName' \
            --output text)

        if [ "$STREAMS" != "None" ] && [ -n "$STREAMS" ]; then
            aws logs get-log-events \
                --log-group-name "$LOG_GROUP" \
                --log-stream-name "$STREAMS" \
                --region "$REGION" \
                --start-time $(( $(date +%s) * 1000 - ${MINUTES} * 60 * 1000 )) \
                --query 'events[*].{Time:timestamp,Message:message}' \
                --output table 2>/dev/null | tail -50
        else
            echo "No log streams found"
        fi
        ;;

    search)
        echo "Searching for '${SEARCH_TERM}' in ${LOG_GROUP}:"
        aws logs filter-log-events \
            --log-group-name "$LOG_GROUP" \
            --region "$REGION" \
            --filter-pattern "$SEARCH_TERM" \
            --start-time $(( $(date +%s) * 1000 - ${MINUTES} * 60 * 1000 )) \
            --limit 20 \
            --query 'events[*].{Time:timestamp,Stream:logStreamName,Message:message}' \
            --output table
        ;;

    export)
        echo "Exporting logs to S3..."
        S3_BUCKET="${S3_BUCKET:-my-log-exports}"
        aws logs create-export-task \
            --log-group-name "$LOG_GROUP" \
            --from $(( $(date +%s) * 1000 - ${MINUTES} * 60 * 1000 )) \
            --to $(date +%s000) \
            --destination "$S3_BUCKET" \
            --region "$REGION" \
            --query 'taskId' \
            --output text
        echo "Export task started"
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
