#!/usr/bin/env bash
set -euo pipefail

# Terraform Destroy Wrapper Script (Safe)
# Usage: ./terraform-destroy.sh [options]
# Options:
#   --dir DIR          Terraform directory (default: .)
#   --workspace NAME   Workspace (default: default)
#   --target RESOURCE  Target specific resource
#   --force            Skip confirmation (NOT RECOMMENDED)

TF_DIR="."
TF_WORKSPACE="default"
TARGET=""
FORCE=false

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dir) TF_DIR="$2"; shift 2 ;;
        --workspace) TF_WORKSPACE="$2"; shift 2 ;;
        --target) TARGET="$2"; shift 2 ;;
        --force) FORCE=true; shift ;;
        *) error "Unknown option: $1" ;;
    esac
done

cd "${TF_DIR}"

log "Terraform Destroy"
log "Directory: ${TF_WORKSPACE}"
log "Workspace: ${TF_WORKSPACE}"

# Safety check for production
if [[ "${TF_WORKSPACE}" == "production" ]]; then
    warn "WARNING: You are about to DESTROY production infrastructure!"
    warn "This action is potentially catastrophic."
    echo ""
    read -p "Type 'destroy-production' to confirm: " CONFIRM
    [[ "${CONFIRM}" != "destroy-production" ]] && { warn "Aborted"; exit 0; }
fi

# Init
terraform init -input=false

# Select workspace
terraform workspace select "${TF_WORKSPACE}" 2>/dev/null || error "Workspace '${TF_WORKSPACE}' not found"

# Plan destroy
log "Planning destruction..."
DESTROY_ARGS="-destroy -input=false"
[[ -n "${TARGET}" ]] && DESTROY_ARGS="${DESTROY_ARGS} -target=${TARGET}"
terraform plan ${DESTROY_ARGS} -out=tfdestroy || error "Destroy plan failed"

# Show plan
log "Destruction plan:"
terraform show -no-color tfdestroy

# Confirm
if [[ "${FORCE}" != true ]]; then
    echo ""
    read -p "Destroy these resources? (yes/no): " CONFIRM
    [[ "${CONFIRM}" != "yes" ]] && { warn "Aborted by user"; exit 0; }
fi

# Destroy
log "Destroying resources..."
terraform apply -input=false tfdestroy || error "Destroy failed"

log "Destroy complete!"
