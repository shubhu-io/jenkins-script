#!/usr/bin/env bash
set -euo pipefail

# Jenkins Job Management Script
# Usage: ./manage-jobs.sh <command> [options]
# Commands:
#   export [--folder DIR] [--output DIR]    Export all job configs
#   import --input DIR                      Import job configs from directory
#   copy --source JOB --dest JOB            Copy a job
#   delete --pattern PATTERN                Delete jobs matching pattern
#   list [--folder DIR]                     List all jobs
#   rename --source JOB --dest NAME         Rename a job

JENKINS_URL="${JENKINS_URL:-http://localhost:8080}"
JENKINS_USER="${JENKINS_USER:-admin}"
JENKINS_TOKEN="${JENKINS_TOKEN:-}"
COMMAND=""
FOLDER=""
OUTPUT_DIR="./exported-jobs"
INPUT_DIR=""
SOURCE_JOB=""
DEST_JOB=""
PATTERN=""
RENAME_NAME=""

log() { echo -e "\033[1;32m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
warn() { echo -e "\033[1;33m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1"; }
error() { echo -e "\033[1;31m[$(date '+%Y-%m-%d %H:%M:%S')]\033[0m $1" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        export|import|copy|delete|list|rename)
            COMMAND="$1"; shift ;;
        --folder) FOLDER="$2"; shift 2 ;;
        --output) OUTPUT_DIR="$2"; shift 2 ;;
        --input) INPUT_DIR="$2"; shift 2 ;;
        --source) SOURCE_JOB="$2"; shift 2 ;;
        --dest) DEST_JOB="$2"; shift 2 ;;
        --pattern) PATTERN="$2"; shift 2 ;;
        --url) JENKINS_URL="$2"; shift 2 ;;
        --user) JENKINS_USER="$2"; shift 2 ;;
        --token) JENKINS_TOKEN="$2"; shift 2 ;;
        --name) RENAME_NAME="$2"; shift 2 ;;
        *) error "Unknown option: $1" ;;
    esac
done

cli() {
    java -jar /tmp/jenkins-cli.jar -s "${JENKINS_URL}" -auth "${JENKINS_USER}:${JENKINS_TOKEN}" "$@"
}

download_cli() {
    if [[ ! -f /tmp/jenkins-cli.jar ]]; then
        curl -sf "${JENKINS_URL}/jnlpJars/jenkins-cli.jar" -o /tmp/jenkins-cli.jar
    fi
}

get_full_path() {
    local job="$1"
    if [[ -n "${FOLDER}" ]]; then
        echo "${FOLDER}/${job}"
    else
        echo "${job}"
    fi
}

cmd_export() {
    mkdir -p "${OUTPUT_DIR}"

    local jobs
    if [[ -n "${FOLDER}" ]]; then
        jobs=$(cli list-jobs "${FOLDER}" 2>/dev/null || echo "")
    else
        jobs=$(cli list-jobs 2>/dev/null || echo "")
    fi

    if [[ -z "${jobs}" ]]; then
        warn "No jobs found"
        return
    fi

    local count=0
    while IFS= read -r job; do
        [[ -z "${job}" ]] && continue
        local full_path
        full_path=$(get_full_path "${job}")

        log "Exporting: ${full_path}"
        cli get-job "${full_path}" > "${OUTPUT_DIR}/${full_path//\//_}.xml"
        count=$((count + 1))
    done <<< "${jobs}"

    log "Exported ${count} jobs to ${OUTPUT_DIR}"
}

cmd_import() {
    if [[ -z "${INPUT_DIR}" ]]; then
        error "--input directory is required for import"
    fi

    if [[ ! -d "${INPUT_DIR}" ]]; then
        error "Input directory not found: ${INPUT_DIR}"
    fi

    local count=0
    local failed=0

    for xml_file in "${INPUT_DIR}"/*.xml; do
        [[ ! -f "${xml_file}" ]] && continue
        local job_name
        job_name=$(basename "${xml_file}" .xml)

        log "Importing: ${job_name}"
        if cli create-job "${job_name}" < "${xml_file}" 2>/dev/null; then
            count=$((count + 1))
        else
            warn "Failed to import ${job_name} (may already exist, trying update...)"
            if cli update-job "${job_name}" < "${xml_file}" 2>/dev/null; then
                count=$((count + 1))
                log "Updated: ${job_name}"
            else
                failed=$((failed + 1))
                warn "Failed to import/update: ${job_name}"
            fi
        fi
    done

    log "Import complete: ${count} succeeded, ${failed} failed"
}

cmd_copy() {
    [[ -z "${SOURCE_JOB}" ]] && error "--source job is required"
    [[ -z "${DEST_JOB}" ]] && error "--dest job is required"

    local source_full
    source_full=$(get_full_path "${SOURCE_JOB}")

    log "Copying: ${source_full} -> ${DEST_JOB}"
    cli copy-job "${source_full}" "${DEST_JOB}"
    log "Job copied successfully"
}

cmd_delete() {
    if [[ -n "${PATTERN}" ]]; then
        log "Finding jobs matching pattern: ${PATTERN}"
        local jobs
        jobs=$(cli list-jobs 2>/dev/null | grep -E "${PATTERN}" || echo "")

        if [[ -z "${jobs}" ]]; then
            warn "No jobs match pattern: ${PATTERN}"
            return
        fi

        local count=0
        while IFS= read -r job; do
            [[ -z "${job}" ]] && continue
            log "Deleting: ${job}"
            cli delete-job "${job}" 2>/dev/null && count=$((count + 1))
        done <<< "${jobs}"

        log "Deleted ${count} jobs"
    elif [[ -n "${SOURCE_JOB}" ]]; then
        log "Deleting: ${SOURCE_JOB}"
        cli delete-job "${SOURCE_JOB}"
        log "Job deleted"
    else
        error "Provide --pattern or --source to specify jobs to delete"
    fi
}

cmd_list() {
    local jobs
    if [[ -n "${FOLDER}" ]]; then
        jobs=$(cli list-jobs "${FOLDER}" 2>/dev/null || echo "")
    else
        jobs=$(cli list-jobs 2>/dev/null || echo "")
    fi

    if [[ -z "${jobs}" ]]; then
        log "No jobs found"
    else
        echo ""
        echo "Jobs:"
        echo "-----"
        while IFS= read -r job; do
            [[ -z "${job}" ]] && continue
            echo "  - ${job}"
        done <<< "${jobs}"
        echo ""
        echo "Total: $(echo "${jobs}" | grep -c . || echo 0)"
    fi
}

cmd_rename() {
    [[ -z "${SOURCE_JOB}" ]] && error "--source job is required"
    [[ -z "${RENAME_NAME}" ]] && error "--name (new name) is required"

    local source_full
    source_full=$(get_full_path "${SOURCE_JOB}")

    # Export, create with new name, delete old
    log "Renaming: ${source_full} -> ${RENAME_NAME}"
    cli get-job "${source_full}" > "/tmp/jenkins_rename_temp.xml"
    cli create-job "${RENAME_NAME}" < "/tmp/jenkins_rename_temp.xml"
    cli delete-job "${source_full}"
    rm -f "/tmp/jenkins_rename_temp.xml"
    log "Job renamed successfully"
}

main() {
    [[ -z "${COMMAND}" ]] && error "Command required: export|import|copy|delete|list|rename"
    [[ -z "${JENKINS_TOKEN}" ]] && error "API token required. Use --token or set JENKINS_TOKEN."

    download_cli

    case "${COMMAND}" in
        export) cmd_export ;;
        import) cmd_import ;;
        copy) cmd_copy ;;
        delete) cmd_delete ;;
        list) cmd_list ;;
        rename) cmd_rename ;;
    esac
}

main
