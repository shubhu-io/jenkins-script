#!/usr/bin/env bash
set -euo pipefail

# Terraform Drift Detection Script
# Usage: ./drift-detection.sh [options]
# Options:
#   --dir DIR          Terraform directory (default: .)
#   --workspace NAME   Workspace (default: default)
#   --slack-webhook URL Slack webhook for alerts
#   --email EMAIL       Email for alerts

TF_DIR="."
TF_WORKSPACE="default"
SLACK_WEBHOOK=""
ALERT_EMAIL=""

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dir) TF_DIR="$2"; shift 2 ;;
        --workspace) TF_WORKSPACE="$2"; shift 2 ;;
        --slack-webhook) SLACK_WEBHOOK="$2"; shift 2 ;;
        --email) ALERT_EMAIL="$2"; shift 2 ;;
        *) shift ;;
    esac
done

cd "${TF_DIR}"

log "Terraform Drift Detection"
log "Workspace: ${TF_WORKSPACE}"

# Init and select workspace
terraform init -input=false -quiet
terraform workspace select "${TF_WORKSPACE}" 2>/dev/null || { warn "Workspace not found"; exit 1; }

# Check for drift
log "Checking for configuration drift..."
DRIFT_OUTPUT=$(terraform plan -detailed-exitcode -input=false 2>&1) || EXIT_CODE=$?
EXIT_CODE=${EXIT_CODE:-0}

case ${EXIT_CODE} in
    0)
        log "No drift detected - infrastructure matches configuration"
        echo "DRIFT_STATUS=clean" > /tmp/tf-drift-status.txt
        ;;
    1)
        warn "Error occurred during drift detection"
        echo "DRIFT_STATUS=error" > /tmp/tf-drift-status.txt
        ;;
    2)
        warn "DRIFT DETECTED! Infrastructure has changed outside of Terraform"
        echo "DRIFT_STATUS=drifted" > /tmp/tf-drift-status.txt

        # Save detailed output
        echo "${DRIFT_OUTPUT}" > /tmp/tf-drift-report.txt

        log "Drift details saved to /tmp/tf-drift-report.txt"
        log "Run 'terraform plan' to see what changed"

        # Send Slack alert
        if [[ -n "${SLACK_WEBHOOK}" ]]; then
            curl -sf -X POST -H 'Content-type: application/json' \
                --data "{\"text\":\":warning: *Terraform Drift Detected*\nWorkspace: ${TF_WORKSPACE}\nDirectory: $(pwd)\nPlease review and take action.\"}" \
                "${SLACK_WEBHOOK}" >/dev/null 2>&1 || true
        fi

        # Send email alert
        if [[ -n "${ALERT_EMAIL}" ]] && command -v mail &>/dev/null; then
            echo "${DRIFT_OUTPUT}" | mail -s "Terraform Drift Detected: ${TF_WORKSPACE}" "${ALERT_EMAIL}" 2>/dev/null || true
        fi
        ;;
esac

log "Drift detection complete"
