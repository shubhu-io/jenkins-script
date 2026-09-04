#!/usr/bin/env bash
set -euo pipefail

# Terraform Apply Wrapper Script
# Usage: ./terraform-apply.sh [options]
# Options:
#   --dir DIR          Terraform directory (default: .)
#   --workspace NAME   Workspace (default: default)
#   --auto-approve     Skip confirmation prompt
#   --target RESOURCE  Target specific resource

TF_DIR="."
TF_WORKSPACE="default"
AUTO_APPROVE=false
TARGET=""

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dir) TF_DIR="$2"; shift 2 ;;
        --workspace) TF_WORKSPACE="$2"; shift 2 ;;
        --auto-approve) AUTO_APPROVE=true; shift ;;
        --target) TARGET="$2"; shift 2 ;;
        *) error "Unknown option: $1" ;;
    esac
done

cd "${TF_DIR}"

log "Terraform Apply"
log "Directory: ${TF_WORKSPACE}"
log "Workspace: ${TF_WORKSPACE}"

# Init
log "Running terraform init..."
terraform init -input=false

# Select workspace
terraform workspace select "${TF_WORKSPACE}" 2>/dev/null || terraform workspace new "${TF_WORKSPACE}"

# Validate
log "Validating configuration..."
terraform validate || error "Validation failed"

# Plan
log "Creating plan..."
PLAN_ARGS="-input=false -out=tfplan"
[[ -n "${TARGET}" ]] && PLAN_ARGS="${PLAN_ARGS} -target=${TARGET}"
terraform plan ${PLAN_ARGS} || error "Plan failed"

# Show plan
log "Plan output:"
terraform show -no-color tfplan

# Confirm
if [[ "${AUTO_APPROVE}" != true ]]; then
    echo ""
    read -p "Apply this plan? (yes/no): " CONFIRM
    [[ "${CONFIRM}" != "yes" ]] && { warn "Aborted by user"; exit 0; }
fi

# Apply
log "Applying..."
terraform apply -input=false tfplan || error "Apply failed"

# Output
log "Apply complete!"
terraform output
