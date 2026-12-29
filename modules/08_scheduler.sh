#!/usr/bin/env bash

# ==========================================================
# Module 08 - Automation Scheduler
# ==========================================================

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"
ops_load_config

ops_require_command crontab
ops_require_command awk
ops_require_command flock

ops_enable_error_trap
ops_acquire_lock "automation_scheduler" || exit 1
ops_enable_cleanup_trap

CRON_START="# BEGIN EC2 OPERATIONS AUTOMATION"
CRON_END="# END EC2 OPERATIONS AUTOMATION"
CRON_LOG="$LOG_DIR/scheduler.log"

usage() {
    echo "Usage: $0 {install|status|remove}"
}

validate_schedule() {
    local name="$1"
    local schedule="$2"

    if [[ -z "$schedule" ||
          ! "$schedule" =~ ^[0-9*/,-]+\ [0-9*/,-]+\ [0-9*/,-]+\ [0-9*/,-]+\ [0-9*/,-]+$ ]]; then
        ops_die "Invalid cron schedule: $name"
    fi
}

get_current_crontab() {
    crontab -l 2>/dev/null || true
}

remove_managed_entries() {
    awk -v start="$CRON_START" -v end="$CRON_END" '
        $0 == start { skip=1; next }
        $0 == end { skip=0; next }
        !skip { print }
    '
}

install_schedule() {

    validate_schedule SCHEDULE_HEALTH "$SCHEDULE_HEALTH"
    validate_schedule SCHEDULE_PROCESS "$SCHEDULE_PROCESS"
    validate_schedule SCHEDULE_FILESYSTEM "$SCHEDULE_FILESYSTEM"
    validate_schedule SCHEDULE_LOG "$SCHEDULE_LOG"
    validate_schedule SCHEDULE_DISK_CLEANUP "$SCHEDULE_DISK_CLEANUP"
    validate_schedule SCHEDULE_BACKUP "$SCHEDULE_BACKUP"

    local temp_file
    temp_file="$(mktemp)"

    trap 'rm -f "$temp_file"' RETURN

    get_current_crontab | remove_managed_entries > "$temp_file"

    {
        echo "$CRON_START"
        echo "SHELL=/bin/bash"
        echo "PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

        printf '%s OPS_CONFIG_FILE=%q /bin/bash %q >> %q 2>&1\n' \
            "$SCHEDULE_HEALTH" "$OPS_CONFIG_FILE" "$PROJECT_ROOT/modules/01_health.sh" "$CRON_LOG"

        printf '%s OPS_CONFIG_FILE=%q /bin/bash %q >> %q 2>&1\n' \
            "$SCHEDULE_PROCESS" "$OPS_CONFIG_FILE" "$PROJECT_ROOT/modules/03_proc_monitor.sh" "$CRON_LOG"

        printf '%s OPS_CONFIG_FILE=%q /bin/bash %q >> %q 2>&1\n' \
            "$SCHEDULE_FILESYSTEM" "$OPS_CONFIG_FILE" "$PROJECT_ROOT/modules/04_filesystem_monitor.sh" "$CRON_LOG"

        printf '%s OPS_CONFIG_FILE=%q /bin/bash %q >> %q 2>&1\n' \
            "$SCHEDULE_LOG" "$OPS_CONFIG_FILE" "$PROJECT_ROOT/modules/05_log_monitor.sh" "$CRON_LOG"

        printf '%s OPS_CONFIG_FILE=%q /bin/bash %q >> %q 2>&1\n' \
            "$SCHEDULE_DISK_CLEANUP" "$OPS_CONFIG_FILE" "$PROJECT_ROOT/modules/06_disk_cleanup.sh" "$CRON_LOG"

        printf '%s OPS_CONFIG_FILE=%q /bin/bash %q >> %q 2>&1\n' \
            "$SCHEDULE_BACKUP" "$OPS_CONFIG_FILE" "$PROJECT_ROOT/modules/07_backup_automation.sh" "$CRON_LOG"

        echo "$CRON_END"
    } >> "$temp_file"

    crontab "$temp_file"
    rm -f "$temp_file"
    trap - RETURN

    ops_log_info "Automation cron schedule installed successfully"
}

show_status() {
    if get_current_crontab | grep -Fq "$CRON_START"; then
        get_current_crontab | awk -v start="$CRON_START" -v end="$CRON_END" '
            $0 == start { show=1 }
            show { print }
            $0 == end { show=0 }
        '
    else
        echo "No EC2 Operations Automation schedule is installed."
    fi
}

remove_schedule() {
    local temp_file
    temp_file="$(mktemp)"

    get_current_crontab | remove_managed_entries > "$temp_file"
    crontab "$temp_file"
    rm -f "$temp_file"

    ops_log_info "Automation cron schedule removed"
}

case "${1:-}" in
    install)
        install_schedule
        ;;
    status)
        show_status
        ;;
    remove)
        remove_schedule
        ;;
    *)
        usage
        exit 1
        ;;
esac
