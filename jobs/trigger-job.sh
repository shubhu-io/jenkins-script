#!/usr/bin/env bash
set -euo pipefail

# Trigger a Jenkins job and optionally wait for result
# Usage: ./trigger-job.sh [options]
# Options:
#   --job NAME          Job name (required)
#   --url URL           Jenkins URL
#   --user USER         Admin username
#   --token TOKEN       Admin API token
#   --params KEY=VAL    Build parameters (repeatable)
#   --wait              Wait for build to complete
#   --timeout SECONDS   Timeout for waiting (default: 600)
#   --json              Output result as JSON

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
JENKINS_USER="${JENKINS_USER:-admin}"
JENKINS_TOKEN="${JENKINS_TOKEN:-}"
JOB_NAME=""
PARAMS=()
WAIT_FOR_BUILD=false
TIMEOUT=600
JSON_OUTPUT=false

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --job) JOB_NAME="$2"; shift 2 ;;
        --url) JENKINS_URL="$2"; shift 2 ;;
        --user) JENKINS_USER="$2"; shift 2 ;;
        --token) JENKINS_TOKEN="$2"; shift 2 ;;
        --params) PARAMS+=("$2"); shift 2 ;;
        --wait) WAIT_FOR_BUILD=true; shift ;;
        --timeout) TIMEOUT="$2"; shift 2 ;;
        --json) JSON_OUTPUT=true; shift ;;
        *) error "Unknown option: $1" ;;
    esac
done

[[ -z "${JOB_NAME}" ]] && error "--job is required"
[[ -z "${JENKINS_TOKEN}" ]] && error "API token required. Use --token or set JENKINS_TOKEN."

cli() {
    java -jar /tmp/jenkins-cli.jar -s "${JENKINS_URL}" -auth "${JENKINS_USER}:${JENKINS_TOKEN}" "$@"
}

download_cli() {
    if [[ ! -f /tmp/jenkins-cli.jar ]]; then
        curl -sf "${JENKINS_URL}/jnlpJars/jenkins-cli.jar" -o /tmp/jenkins-cli.jar
    fi
}

trigger_build() {
    local build_cmd=("build" "${JOB_NAME}")

    for param in "${PARAMS[@]}"; do
        build_cmd+=("-p" "${param}")
    done

    if [[ "${WAIT_FOR_BUILD}" == true ]]; then
        build_cmd+=("-s" "-v")
    else
        build_cmd+=("-a")
    fi

    log "Triggering build: ${JOB_NAME}"
    if [[ ${#PARAMS[@]} -gt 0 ]]; then
        log "Parameters: ${PARAMS[*]}"
    fi

    local output
    output=$(cli "${build_cmd[@]}" 2>&1) || error "Failed to trigger build: ${output}"

    local build_number
    build_number=$(echo "${output}" | grep -oP 'Started \K[0-9]+' || echo "")

    if [[ -n "${build_number}" ]]; then
        log "Build triggered: #${build_number}"
        log "URL: ${JENKINS_URL}/job/${JOB_NAME}/${build_number}/"

        if [[ "${JSON_OUTPUT}" == true ]]; then
            echo "{\"job\":\"${JOB_NAME}\",\"build\":${build_number},\"url\":\"${JENKINS_URL}/job/${JOB_NAME}/${build_number}/\"}"
        fi
    fi

    if [[ "${WAIT_FOR_BUILD}" == true ]]; then
        local result
        result=$(echo "${output}" | tail -1 || echo "UNKNOWN")

        case "${result}" in
            SUCCESS)
                log "Build succeeded!"
                exit 0
                ;;
            FAILURE)
                error "Build failed!"
                ;;
            UNSTABLE)
                log "Build is unstable"
                exit 1
                ;;
            *)
                log "Build result: ${result}"
                ;;
        esac
    fi
}

main() {
    download_cli
    trigger_build
}

main
