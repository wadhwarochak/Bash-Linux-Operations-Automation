#!/usr/bin/env bash

# ==========================================================
# Module 01 - System Health Monitoring
# ==========================================================

set -Eeuo pipefail

# Load shared library
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"

# Initialize common configuration and logging
ops_load_config

# ----------------------------------------------------------
# Validate Required Commands
# ----------------------------------------------------------

for command in awk free df uptime ps wc nproc flock sleep; do
    ops_require_command "$command"
done

# Verify Linux CPU statistics are available
if [[ ! -r /proc/stat ]]; then
    ops_die "Cannot read /proc/stat"
fi

# Enable centralized error handling
ops_enable_error_trap

# ----------------------------------------------------------
# Prevent Multiple Instances
# ----------------------------------------------------------

ops_acquire_lock "health_monitor" || exit 1

# Automatically release lock when script exits
ops_enable_cleanup_trap

# ----------------------------------------------------------
# CPU Utilization
# ----------------------------------------------------------

check_cpu() {

    local cpu_usage

    # First CPU reading
    read -r cpu user nice system idle iowait irq softirq steal _ \
        < /proc/stat

    local idle_before=$((idle + iowait))
    local total_before=$((user + nice + system + idle + iowait + irq + softirq + steal))

    # Wait one second before the next reading
    sleep 1

    # Second CPU reading
    read -r cpu user nice system idle iowait irq softirq steal _ \
        < /proc/stat

    local idle_after=$((idle + iowait))
    local total_after=$((user + nice + system + idle + iowait + irq + softirq + steal))

    local idle_delta=$((idle_after - idle_before))
    local total_delta=$((total_after - total_before))

    if (( total_delta <= 0 )); then
        ops_log_error "Unable to calculate CPU utilization"
        return 1
    fi

    cpu_usage=$(awk -v total="$total_delta" -v idle="$idle_delta" \
        'BEGIN { printf "%.1f", (total-idle)*100/total }')

    echo "CPU Utilization: ${cpu_usage}%"

    if awk -v usage="$cpu_usage" -v threshold="$CPU_WARNING_THRESHOLD" \
        'BEGIN { exit !(usage >= threshold) }'; then
        ops_log_warn "CPU utilization is high: ${cpu_usage}%"
    else
        ops_log_info "CPU utilization is normal: ${cpu_usage}%"
    fi
}

# ----------------------------------------------------------
# Memory Utilization
# ----------------------------------------------------------

check_memory() {

    local total_memory
    local available_memory
    local memory_usage

    read -r total_memory available_memory < <(
        free -b | awk '/^Mem:/ {print $2, $7}'
    )

    if (( total_memory <= 0 )); then
        ops_log_error "Unable to calculate memory utilization"
        return 1
    fi

    memory_usage=$(awk -v total="$total_memory" -v available="$available_memory" \
        'BEGIN { printf "%.1f", (total-available)*100/total }')

    echo "Memory Utilization: ${memory_usage}%"

    if awk -v usage="$memory_usage" -v threshold="$MEMORY_CRITICAL_THRESHOLD" \
        'BEGIN { exit !(usage >= threshold) }'; then
        ops_log_error "Memory utilization is critical: ${memory_usage}%"
    elif awk -v usage="$memory_usage" -v threshold="$MEMORY_WARNING_THRESHOLD" \
        'BEGIN { exit !(usage >= threshold) }'; then
        ops_log_warn "Memory utilization is high: ${memory_usage}%"
    else
        ops_log_info "Memory utilization is normal: ${memory_usage}%"
    fi
}


# ----------------------------------------------------------
# Disk Utilization
# ----------------------------------------------------------

check_disk() {

    local filesystem usage mount_point

    while read -r filesystem usage mount_point; do

        usage="${usage%\%}"

        [[ "$usage" =~ ^[0-9]+$ ]] || continue

        echo "Disk Utilization: ${mount_point} - ${usage}%"

        if (( usage >= DISK_CRITICAL_THRESHOLD )); then
            ops_log_error "Disk usage critical on ${mount_point}: ${usage}%"
        elif (( usage >= DISK_WARNING_THRESHOLD )); then
            ops_log_warn "Disk usage high on ${mount_point}: ${usage}%"
        else
            ops_log_info "Disk usage normal on ${mount_point}: ${usage}%"
        fi

    done < <(df -P -x tmpfs -x devtmpfs -x efivarfs | awk 'NR>1 {print $1, $5, $6}')
}


# ----------------------------------------------------------
# System Load Average
# ----------------------------------------------------------

check_system_load() {

    local load_1 load_5 load_15
    local cpu_cores

    read -r load_1 load_5 load_15 _ < /proc/loadavg
    cpu_cores="$(nproc)"

    echo "Load Average: 1m=$load_1, 5m=$load_5, 15m=$load_15"
    echo "CPU Cores: $cpu_cores"

    if awk -v avg="$load_1" -v cores="$cpu_cores" \
        'BEGIN { exit !(avg >= cores) }'; then
        ops_log_warn "System load is high: $load_1 across $cpu_cores CPU cores"
    else
        ops_log_info "System load is normal: $load_1 across $cpu_cores CPU cores"
    fi
}

# ----------------------------------------------------------
# System Uptime
# ----------------------------------------------------------

check_uptime() {

    local uptime_value

    uptime_value="$(uptime -p)"

    echo "System Uptime: $uptime_value"

    ops_log_info "System uptime: $uptime_value"
}

# ----------------------------------------------------------
# Running Process Count
# ----------------------------------------------------------

check_processes() {

    local process_count

    process_count="$(ps -e --no-headers | wc -l)"

    echo "Running Processes: $process_count"

    ops_log_info "Running process count: $process_count"
}

# ----------------------------------------------------------
# Main Execution
# ----------------------------------------------------------

# ----------------------------------------------------------
# Dry-Run Mode
# ----------------------------------------------------------

if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then

    ops_log_info "[DRY-RUN] System health monitoring preview"

    ops_log_info "[DRY-RUN] Would check CPU utilization"
    ops_log_info "[DRY-RUN] Would check memory utilization"
    ops_log_info "[DRY-RUN] Would check disk utilization"
    ops_log_info "[DRY-RUN] Would check system load"
    ops_log_info "[DRY-RUN] Would check system uptime"
    ops_log_info "[DRY-RUN] Would count running processes"

    ops_log_info "[DRY-RUN] No health metrics collected"

    exit 0
fi

ops_log_info "Starting system health monitoring"

check_cpu
check_memory
check_disk
check_system_load
check_uptime
check_processes

ops_log_info "System health monitoring completed"
