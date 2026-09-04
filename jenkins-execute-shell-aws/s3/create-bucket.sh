#!/bin/bash
# ============================================
# Jenkins Execute Shell: Create S3 Bucket
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

BUCKET_NAME="${BUCKET_NAME:-my-jenkins-bucket-${BUILD_NUMBER}}"
REGION="${AWS_REGION:-us-east-1}"
ENABLE_VERSIONING="${ENABLE_VERSIONING:-true}"
ENABLE_ENCRYPTION="${ENABLE_ENCRYPTION:-true}"

echo "============================================"
echo "  S3 Bucket Creator"
echo "============================================"
echo "  Bucket:  ${BUCKET_NAME}"
echo "  Region:  ${REGION}"
echo "============================================"

# Create bucket (us-east-1 doesn't need LocationConstraint)
if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$BUCKET_NAME" --region "$REGION"
else
    aws s3api create-bucket --bucket "$BUCKET_NAME" --region "$REGION" \
        --create-bucket-configuration LocationConstraint="$REGION"
fi
echo "Bucket created: ${BUCKET_NAME}"

# Enable versioning
if [ "$ENABLE_VERSIONING" = "true" ]; then
    aws s3api put-bucket-versioning \
        --bucket "$BUCKET_NAME" \
        --versioning-configuration Status=Enabled
    echo "Versioning enabled"
fi

# Enable encryption
if [ "$ENABLE_ENCRYPTION" = "true" ]; then
    aws s3api put-bucket-encryption \
        --bucket "$BUCKET_NAME" \
        --server-side-encryption-configuration '{
            "Rules": [{
                "ApplyServerSideEncryptionByDefault": {
                    "SSEAlgorithm": "AES256"
                },
                "BucketKeyEnabled": true
            }]
        }'
    echo "Encryption enabled"
fi

# Block public access
aws s3api put-public-access-block \
    --bucket "$BUCKET_NAME" \
    --public-access-block-configuration \
        "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
echo "Public access blocked"

# Add tags
aws s3api put-bucket-tagging \
    --bucket "$BUCKET_NAME" \
    --tagging 'TagSet=[{Key=CreatedBy,Value=jenkins},{Key=Environment,Value=staging}]'
echo "Tags added"

# Show bucket info
echo ""
echo "Bucket Details:"
aws s3api head-bucket --bucket "$BUCKET_NAME" 2>&1 && echo "  Status: Available"
aws s3api get-bucket-versioning --bucket "$BUCKET_NAME" --output table
aws s3api get-bucket-encryption --bucket "$BUCKET_NAME" --query 'ServerSideEncryptionConfiguration.Rules[0]' --output table

echo ""
echo "============================================"
echo "  Bucket ${BUCKET_NAME} created successfully!"
echo "============================================"
