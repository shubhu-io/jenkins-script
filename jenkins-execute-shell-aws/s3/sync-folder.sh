#!/bin/bash
# ============================================
# Jenkins Execute Shell: Sync Folder to S3
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

BUCKET="${S3_BUCKET:-my-jenkins-deployments}"
LOCAL_DIR="${LOCAL_DIR:-dist}"
S3_PREFIX="${S3_PREFIX:-staging}"
DELETE_REMOTE="${DELETE_REMOTE:-true}"

echo "============================================"
echo "  S3 Folder Sync"
echo "============================================"
echo "  Local:  ${LOCAL_DIR}"
echo "  Remote: s3://${BUCKET}/${S3_PREFIX}"
echo "  Delete: ${DELETE_REMOTE}"
echo "============================================"

# Sync command
SYNC_ARGS=""
if [ "$DELETE_REMOTE" = "true" ]; then
    SYNC_ARGS="--delete"
fi

# Dry run first
echo ""
echo "Dry run (what would change):"
aws s3 sync "${LOCAL_DIR}" "s3://${BUCKET}/${S3_PREFIX}/" \
    ${SYNC_ARGS} \
    --dryrun \
    --exclude "*.log"

# Actual sync
echo ""
echo "Syncing..."
aws s3 sync "${LOCAL_DIR}" "s3://${BUCKET}/${S3_PREFIX}/" \
    ${SYNC_ARGS} \
    --exclude "*.log"

# Set cache headers for different file types
echo ""
echo "Setting cache headers..."

# HTML - no cache
aws s3 cp "s3://${BUCKET}/${S3_PREFIX}/" "s3://${BUCKET}/${S3_PREFIX}/" \
    --recursive \
    --exclude "*" --include "*.html" \
    --cache-control "no-cache, no-store, must-revalidate" \
    --metadata-directive REPLACE

# Static assets - long cache
aws s3 cp "s3://${BUCKET}/${S3_PREFIX}/" "s3://${BUCKET}/${S3_PREFIX}/" \
    --recursive \
    --exclude "*" --include "*.js" --include "*.css" --include "*.png" --include "*.jpg" \
    --cache-control "max-age=31536000, immutable" \
    --metadata-directive REPLACE

# Show final state
echo ""
echo "Files in S3:"
aws s3 ls "s3://${BUCKET}/${S3_PREFIX}/" --recursive --human-readable

echo ""
echo "============================================"
echo "  Sync complete!"
echo "============================================"
