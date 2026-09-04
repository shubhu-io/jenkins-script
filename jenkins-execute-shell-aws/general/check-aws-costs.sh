#!/bin/bash
# ============================================
# Jenkins Execute Shell: AWS Cost Estimate
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

REGION="${AWS_REGION:-us-east-1}"
DAYS="${DAYS:-7}"

echo "============================================"
echo "  AWS Cost Estimate"
echo "============================================"
echo "  Region: ${REGION}"
echo "  Period: Last ${DAYS} days"
echo "============================================"

# Current month costs
echo ""
echo "Current Month Costs by Service:"
START=$(date -d "$(date +%Y-%m-01)" +%Y-%m-%d 2>/dev/null || date -v1d +%Y-%m-%d)
END=$(date +%Y-%m-%d)

aws ce get-cost-and-usage \
    --time-period Start=$START,End=$END \
    --granularity MONTHLY \
    --metrics "UnblendedCost" \
    --group-by Type=DIMENSION,Key=SERVICE \
    --region "$REGION" \
    --query 'ResultsByTime[0].Groups[*].[Keys[0],Metrics.UnblendedCost.Amount]' \
    --output table 2>/dev/null || echo "Cost Explorer not available"

# Total
echo ""
echo "Total Cost This Month:"
aws ce get-cost-and-usage \
    --time-period Start=$START,End=$END \
    --granularity MONTHLY \
    --metrics "UnblendedCost" \
    --region "$REGION" \
    --query 'ResultsByTime[0].Total.UnblendedCost' \
    --output table 2>/dev/null || echo "N/A"

# Free tier warning
echo ""
echo "Free Tier Reminders:"
echo "  - EC2 t2.micro: 750 hours/month"
echo "  - RDS db.t2.micro: 750 hours/month"
echo "  - S3: 5GB standard storage"
echo "  - Lambda: 1M requests/month"
echo "  - CloudWatch: 10 custom metrics"

echo ""
echo "============================================"
echo "  Cost check complete!"
echo "============================================"
