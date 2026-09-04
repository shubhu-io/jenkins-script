#!/bin/bash
# ============================================
# Jenkins Execute Shell: S3 Upload/Download
# ============================================
# Paste this into Jenkins Execute Shell build step
# ============================================

set -e

BUCKET="${S3_BUCKET:-my-jenkins-artifacts}"
LOCAL_DIR="${LOCAL_DIR:-.}"
S3_PREFIX="${S3_PREFIX:-builds/${BUILD_NUMBER}}"
ACTION="${ACTION:-upload}"  # upload, download, list

echo "============================================"
echo "  S3 Upload/Download"
echo "============================================"
echo "  Action: ${ACTION}"
echo "  Bucket: ${BUCKET}"
echo "  S3 Path: s3://${BUCKET}/${S3_PREFIX}"
echo "============================================"

case "$ACTION" in
    upload)
        echo ""
        echo "Uploading files to S3..."

        # Upload build artifacts
        aws s3 cp "${LOCAL_DIR}" "s3://${BUCKET}/${S3_PREFIX}/" \
            --recursive \
            --exclude "*.log" \
            --exclude ".git/*"

        # Show uploaded files
        echo ""
        echo "Uploaded files:"
        aws s3 ls "s3://${BUCKET}/${S3_PREFIX}/" --recursive --human-readable

        # Upload build info
        echo "Build #${BUILD_NUMBER} - $(date)" > /tmp/build-info.txt
        echo "Branch: ${GIT_BRANCH:-unknown}" >> /tmp/build-info.txt
        echo "Commit: ${GIT_COMMIT:-unknown}" >> /tmp/build-info.txt
        aws s3 cp /tmp/build-info.txt "s3://${BUCKET}/${S3_PREFIX}/build-info.txt"
        echo "Build info uploaded"
        ;;

    download)
        echo ""
        echo "Downloading from S3..."
        mkdir -p "${LOCAL_DIR}"
        aws s3 cp "s3://${BUCKET}/${S3_PREFIX}/" "${LOCAL_DIR}/" --recursive
        echo "Downloaded files:"
        ls -la "${LOCAL_DIR}/"
        ;;

    list)
        echo ""
        echo "Files in s3://${BUCKET}/${S3_PREFIX}/:"
        aws s3 ls "s3://${BUCKET}/${S3_PREFIX}/" --recursive --human-readable
        ;;

    *)
        echo "Unknown action: $ACTION"
        exit 1
        ;;
esac

echo ""
echo "============================================"
echo "  S3 operation complete!"
echo "============================================"
