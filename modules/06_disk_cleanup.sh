#!/usr/bin/env bash
# Module 06 - Disk Cleanup

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"
ops_load_config

for command in df awk sudo dnf flock; do
    ops_require_command "$command"
done

: "${CLEANUP_WARNING_THRESHOLD:?CLEANUP_WARNING_THRESHOLD must be configured}"
: "${CLEANUP_TARGET_THRESHOLD:?CLEANUP_TARGET_THRESHOLD must be configured}"

if ! [[ "$CLEANUP_WARNING_THRESHOLD" =~ ^[0-9]+$ ]] ||
   ! [[ "$CLEANUP_TARGET_THRESHOLD" =~ ^[0-9]+$ ]]; then
    ops_die "Cleanup thresholds must be numeric"
fi

if (( CLEANUP_WARNING_THRESHOLD > 100 ||
      CLEANUP_TARGET_THRESHOLD > 100 ||
      CLEANUP_TARGET_THRESHOLD >= CLEANUP_WARNING_THRESHOLD )); then
    ops_die "Invalid cleanup thresholds"
fi

ops_enable_error_trap
ops_acquire_lock "disk_cleanup" || exit 1
ops_enable_cleanup_trap

get_disk_usage() {
    df -P / | awk 'NR==2 {gsub(/%/, "", $5); print $5}'
}

CURRENT_USAGE="$(get_disk_usage)"

if ! [[ "$CURRENT_USAGE" =~ ^[0-9]+$ ]]; then
    ops_die "Unable to determine root filesystem usage"
fi

echo "Root filesystem usage: ${CURRENT_USAGE}%"
ops_log_info "Current root filesystem usage: ${CURRENT_USAGE}%"

if (( CURRENT_USAGE < CLEANUP_WARNING_THRESHOLD )); then
    ops_log_info "Disk usage is below warning threshold (${CLEANUP_WARNING_THRESHOLD}%). No cleanup required."
    echo "No cleanup required."
    exit 0
fi

ops_log_warn "Disk usage reached warning threshold: ${CURRENT_USAGE}%"

if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then
    ops_log_info "[DRY-RUN] Would execute: sudo dnf clean all"
    ops_log_info "[DRY-RUN] Would recheck disk usage after cleanup"
    echo "Dry-run completed. No files were deleted."
    exit 0
fi

ops_log_info "Starting DNF cache cleanup"

sudo dnf clean all

ops_log_info "DNF cache cleanup command completed"

NEW_USAGE="$(get_disk_usage)"

if ! [[ "$NEW_USAGE" =~ ^[0-9]+$ ]]; then
    ops_die "Unable to determine disk usage after cleanup"
fi

echo "Disk usage before cleanup: ${CURRENT_USAGE}%"
echo "Disk usage after cleanup:  ${NEW_USAGE}%"

ops_log_info "Disk usage after cleanup: ${NEW_USAGE}%"

if (( NEW_USAGE <= CLEANUP_TARGET_THRESHOLD )); then
    ops_log_info "Cleanup target achieved: ${NEW_USAGE}%"
else
    ops_log_warn "Cleanup target not achieved. Current usage: ${NEW_USAGE}%, target: ${CLEANUP_TARGET_THRESHOLD}%"
fi

echo "Disk cleanup completed."
