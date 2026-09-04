#!/bin/bash
# ============================================
# Jenkins Execute Shell: S3 Bucket Policy
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

BUCKET="${S3_BUCKET:-my-jenkins-bucket}"
ACTION="${ACTION:-list}"  # list, allow-read, allow-write, deny-public, remove

echo "============================================"
echo "  S3 Bucket Policy Manager"
echo "============================================"

case "$ACTION" in
    list)
        echo "Current bucket policy:"
        aws s3api get-bucket-policy --bucket "$BUCKET" --output json 2>/dev/null | \
            python3 -m json.tool 2>/dev/null || echo "No policy set"
        echo ""
        echo "Bucket ACL:"
        aws s3api get-bucket-acl --bucket "$BUCKET" --output table
        ;;

    allow-read)
        echo "Adding read-only policy for Jenkins..."
        aws s3api put-bucket-policy --bucket "$BUCKET" --policy '{
            "Version": "2012-10-17",
            "Statement": [{
                "Sid": "JenkinsReadAccess",
                "Effect": "Allow",
                "Principal": {"AWS": "arn:aws:iam::ACCOUNT_ID:role/JenkinsRole"},
                "Action": ["s3:GetObject", "s3:ListBucket"],
                "Resource": ["arn:aws:s3:::'"${BUCKET}"'/*", "arn:aws:s3:::'"${BUCKET}"'"]
            }]
        }'
        echo "Read-only policy applied"
        ;;

    allow-write)
        echo "Adding write policy for Jenkins..."
        aws s3api put-bucket-policy --bucket "$BUCKET" --policy '{
            "Version": "2012-10-17",
            "Statement": [{
                "Sid": "JenkinsWriteAccess",
                "Effect": "Allow",
                "Principal": {"AWS": "arn:aws:iam::ACCOUNT_ID:role/JenkinsRole"},
                "Action": ["s3:PutObject", "s3:GetObject", "s3:DeleteObject", "s3:ListBucket"],
                "Resource": ["arn:aws:s3:::'"${BUCKET}"'/*", "arn:aws:s3:::'"${BUCKET}"'"]
            }]
        }'
        echo "Write policy applied"
        ;;

    deny-public)
        echo "Denying all public access..."
        aws s3api put-public-access-block --bucket "$BUCKET" \
            --public-access-block-configuration \
            "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
        echo "Public access blocked"
        ;;

    remove)
        echo "Removing bucket policy..."
        aws s3api delete-bucket-policy --bucket "$BUCKET"
        echo "Policy removed"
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
