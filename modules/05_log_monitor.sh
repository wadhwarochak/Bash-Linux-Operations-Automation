#!/usr/bin/env bash
# Module 05 - Log Monitoring and Error Detection

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"
ops_load_config

for command in find grep awk flock; do
    ops_require_command "$command"
done

: "${LOG_SCAN_DIR:?LOG_SCAN_DIR must be configured}"
: "${LOG_ERROR_KEYWORDS:?LOG_ERROR_KEYWORDS must be configured}"

[[ -d "$LOG_SCAN_DIR" ]] || ops_die "Log scan directory does not exist: $LOG_SCAN_DIR"
[[ -r "$LOG_SCAN_DIR" ]] || ops_die "Log scan directory is not readable: $LOG_SCAN_DIR"
[[ -n "$LOG_ERROR_KEYWORDS" ]] || ops_die "Log error keywords cannot be empty"

ops_enable_error_trap
ops_acquire_lock "log_monitor" || exit 1
ops_enable_cleanup_trap

scan_logs() {
    local file
    local matches
    local files_scanned=0
    local files_with_errors=0
    local total_matches=0

    ops_log_info "Scanning log directory: $LOG_SCAN_DIR"
    ops_log_info "Error keywords: $LOG_ERROR_KEYWORDS"

    while IFS= read -r -d '' file; do
        ((files_scanned += 1))

        matches="$(grep -I -E -c -- "$LOG_ERROR_KEYWORDS" "$file" 2>/dev/null || true)"
        matches="${matches:-0}"

        if [[ "$matches" =~ ^[0-9]+$ ]] && (( matches > 0 )); then
            ((files_with_errors += 1))
            ((total_matches += matches))

            echo "Matches: $matches | File: $file"
            ops_log_warn "Log errors detected: $matches matches in $file"
        fi
    done < <(find "$LOG_SCAN_DIR" -type f -readable -print0 2>/dev/null)

    echo "----------------------------------------"
    echo "Files scanned: $files_scanned"
    echo "Files containing matches: $files_with_errors"
    echo "Total matching lines: $total_matches"

    ops_log_info "Log scan completed: $files_scanned files scanned, $files_with_errors files with matches, $total_matches matching lines"
}

if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then
    ops_log_info "[DRY-RUN] Would scan readable files under $LOG_SCAN_DIR"
    ops_log_info "[DRY-RUN] Would search for keywords: $LOG_ERROR_KEYWORDS"
    ops_log_info "[DRY-RUN] Would generate a log scan summary"
    exit 0
fi

ops_log_info "Starting log monitoring"
scan_logs
ops_log_info "Log monitoring completed"
