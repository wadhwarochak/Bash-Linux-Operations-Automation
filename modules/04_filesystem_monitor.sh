#!/usr/bin/env bash
# Module 04 - Filesystem and Inode Monitoring

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"
ops_load_config

for command in df awk findmnt flock; do
    ops_require_command "$command"
done

: "${INODE_WARNING_THRESHOLD:?INODE_WARNING_THRESHOLD must be configured}"
: "${INODE_CRITICAL_THRESHOLD:?INODE_CRITICAL_THRESHOLD must be configured}"
for threshold in "$INODE_WARNING_THRESHOLD" "$INODE_CRITICAL_THRESHOLD"; do
    [[ "$threshold" =~ ^[0-9]+$ ]] || ops_die "Inode thresholds must be numeric"
    (( threshold <= 100 )) || ops_die "Inode thresholds must not exceed 100"
done
(( INODE_WARNING_THRESHOLD <= INODE_CRITICAL_THRESHOLD )) || ops_die "Inode warning threshold must not exceed critical threshold"

ops_enable_error_trap
ops_acquire_lock "filesystem_monitor" || exit 1
ops_enable_cleanup_trap

check_inode_usage() {
    ops_log_info "Checking inode utilization"

    df -Pi -x tmpfs -x devtmpfs | awk 'NR > 1 {
        usage=$5
        gsub(/%/, "", usage)
        if (usage ~ /^[0-9]+$/) {
            printf "%-25s %-10s %-10s\n", $6, usage "%", $1
        }
    }' | while read -r mount usage filesystem; do
        echo "Mount: $mount | Inode Usage: $usage | Filesystem: $filesystem"

        value="${usage%\%}"

        if (( value >= INODE_CRITICAL_THRESHOLD )); then
            ops_log_error "CRITICAL inode usage on $mount: $usage"
        elif (( value >= INODE_WARNING_THRESHOLD )); then
            ops_log_warn "WARNING inode usage on $mount: $usage"
        else
            ops_log_info "Inode usage normal on $mount: $usage"
        fi
    done
}

check_mount_availability() {
    ops_log_info "Checking mounted filesystems"

    findmnt -rn -o TARGET,FSTYPE,OPTIONS | while read -r mount filesystem options; do
        echo "Mount: $mount | Type: $filesystem"

        if [[ ",$options," == *,ro,* ]]; then
            ops_log_warn "Read-only filesystem detected: $mount"
        else
            ops_log_info "Filesystem is read-write: $mount"
        fi
    done
}

if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then
    ops_log_info "[DRY-RUN] Would check inode utilization"
    ops_log_info "[DRY-RUN] Would inspect mounted filesystems"
    ops_log_info "[DRY-RUN] Would identify read-only mounts"
    exit 0
fi

ops_log_info "Starting filesystem and inode monitoring"

check_inode_usage
check_mount_availability

ops_log_info "Filesystem and inode monitoring completed"
