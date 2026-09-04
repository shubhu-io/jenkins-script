#!/bin/bash
# ============================================
# Jenkins Execute Shell: Trigger CodePipeline
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

PIPELINE_NAME="${PIPELINE_NAME:-my-pipeline}"
REGION="${AWS_REGION:-us-east-1}"
ACTION="${ACTION:-trigger}"  # trigger, status, list
VARIABLES="${VARIABLES:-{}}"

echo "============================================"
echo "  CodePipeline Manager"
echo "============================================"

case "$ACTION" in
    trigger)
        echo "Triggering pipeline: ${PIPELINE_NAME}"
        aws codepipeline start-pipeline-execution \
            --name "$PIPELINE_NAME" \
            --region "$REGION" \
            --variable-overrides "$VARIABLES" \
            --query 'pipelineExecutionId' \
            --output text

        echo ""
        echo "Pipeline triggered successfully!"
        ;;

    status)
        echo "Pipeline status:"
        EXECUTION_ID=$(aws codepipeline list-pipeline-executions \
            --pipeline-name "$PIPELINE_NAME" \
            --region "$REGION" \
            --query 'pipelineExecutionSummaries[0].pipelineExecutionId' \
            --output text)

        aws codepipeline get-pipeline-execution \
            --pipeline-name "$PIPELINE_NAME" \
            --pipeline-execution-id "$EXECUTION_ID" \
            --region "$REGION" \
            --query 'pipelineExecution.{Status:status,ExecutionId:pipelineExecutionId,Trigger:trigger}' \
            --output table

        echo ""
        echo "Stage Status:"
        aws codepipeline get-pipeline-execution \
            --pipeline-name "$PIPELINE_NAME" \
            --pipeline-execution-id "$EXECUTION_ID" \
            --region "$REGION" \
            --query 'pipelineExecution.stages[*].{Name:name,Status:stageExecution.status}' \
            --output table
        ;;

    list)
        echo "Recent pipeline executions:"
        aws codepipeline list-pipeline-executions \
            --pipeline-name "$PIPELINE_NAME" \
            --region "$REGION" \
            --query 'pipelineExecutionSummaries[:10].[*].[pipelineExecutionId,status,startTime]' \
            --output table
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
