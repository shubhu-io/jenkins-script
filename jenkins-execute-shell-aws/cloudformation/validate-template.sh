#!/bin/bash
# ============================================
# Jenkins Execute Shell: Validate Template
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

TEMPLATE_FILE="${TEMPLATE_FILE:-template.yaml}"
REGION="${AWS_REGION:-us-east-1}"

echo "============================================"
echo "  CloudFormation Template Validator"
echo "============================================"
echo "  Template: ${TEMPLATE_FILE}"
echo "============================================"

# Validate template
echo ""
echo "Validating template..."
if aws cloudformation validate-template \
    --template-body "file://${TEMPLATE_FILE}" \
    --region "$REGION" \
    --query '{Valid:true,Parameters:Parameters[*].ParameterKey,Description:Description}' \
    --output table; then
    echo "Template is VALID"
else
    echo "Template validation FAILED"
    exit 1
fi

# Lint if cfn-lint is available
if command -v cfn-lint &> /dev/null; then
    echo ""
    echo "Running cfn-lint..."
    cfn-lint "${TEMPLATE_FILE}" || echo "WARNING: Linting found issues"
fi

echo ""
echo "============================================"
echo "  Validation complete!"
echo "============================================"
