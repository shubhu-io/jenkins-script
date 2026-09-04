#!/bin/bash
# ============================================
# Jenkins Execute Shell: S3 Versioning
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

BUCKET="${S3_BUCKET:-my-jenkins-bucket}"
ACTION="${ACTION:-status}"  # status, enable, disable, list-versions, rollback

echo "============================================"
echo "  S3 Versioning Manager"
echo "============================================"

case "$ACTION" in
    status)
        echo "Versioning status for ${BUCKET}:"
        aws s3api get-bucket-versioning --bucket "$BUCKET" --output table
        ;;

    enable)
        echo "Enabling versioning on ${BUCKET}..."
        aws s3api put-bucket-versioning \
            --bucket "$BUCKET" \
            --versioning-configuration Status=Enabled
        echo "Versioning enabled"
        ;;

    disable)
        echo "Suspending versioning on ${BUCKET}..."
        aws s3api put-bucket-versioning \
            --bucket "$BUCKET" \
            --versioning-configuration Status=Suspended
        echo "Versioning suspended"
        ;;

    list-versions)
        echo "Listing versions for s3://${BUCKET}/:"
        aws s3api list-object-versions --bucket "$BUCKET" --output json | \
            python3 -c "
import json, sys
data = json.load(sys.stdin)
versions = data.get('Versions', [])
deletes = data.get('DeleteMarkers', [])
print(f'Total versions: {len(versions)}')
print(f'Delete markers: {len(deletes)}')
print()
for v in versions[:10]:
    print(f'{v[\"Key\"]} | {v[\"VersionId\"][:12]}... | {v[\"LastModified\"]}')
if len(versions) > 10:
    print(f'... and {len(versions) - 10} more')
"
        ;;

    rollback)
        echo "Rolling back last version..."
        KEY_TO_ROLLBACK="${KEY:-}"
        if [ -z "$KEY_TO_ROLLBACK" ]; then
            echo "ERROR: KEY environment variable is required"
            exit 1
        fi

        # Get the previous version
        PREV_VERSION=$(aws s3api list-object-versions --bucket "$BUCKET" --prefix "$KEY_TO_ROLLBACK" \
            --query 'Versions[1].VersionId' --output text)

        if [ "$PREV_VERSION" = "None" ]; then
            echo "No previous version found for ${KEY_TO_ROLLBACK}"
            exit 1
        fi

        echo "Restoring ${KEY_TO_ROLLBACK} to version ${PREV_VERSION}"
        aws s3api get-object \
            --bucket "$BUCKET" \
            --key "$KEY_TO_ROLLBACK" \
            --version-id "$PREV_VERSION" \
            "/tmp/rollback-${KEY_TO_ROLLBACK}"

        aws s3 cp "/tmp/rollback-${KEY_TO_ROLLBACK}" "s3://${BUCKET}/${KEY_TO_ROLLBACK}"
        echo "Rollback complete"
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
