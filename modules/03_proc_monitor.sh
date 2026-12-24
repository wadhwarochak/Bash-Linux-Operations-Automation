#!/usr/bin/env bash

# ==========================================================
# Module 03 - Process Monitoring
# ==========================================================

set -Eeuo pipefail

# Load shared library
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"

# Initialize configuration
ops_load_config

# ----------------------------------------------------------
# Validate Required Commands
# ----------------------------------------------------------

for command in ps awk sort head wc flock; do
    ops_require_command "$command"
done

# Enable centralized error handling
ops_enable_error_trap

# ----------------------------------------------------------
# Prevent Multiple Instances
# ----------------------------------------------------------

ops_acquire_lock "process_monitor" || exit 1
ops_enable_cleanup_trap

# ----------------------------------------------------------
# Process Count
# ----------------------------------------------------------

check_process_count() {

    local process_count

    process_count="$(ps -e --no-headers | wc -l)"

    echo "Running Processes: $process_count"

    ops_log_info "Running process count: $process_count"
}

# ----------------------------------------------------------
# Top CPU-Consuming Processes
# ----------------------------------------------------------

check_top_cpu_processes() {

    local top_cpu

    ops_log_info "Top CPU-consuming processes:"

    ps -eo pid,comm,%cpu --sort=-%cpu | head -n "$((PROCESS_TOP_COUNT + 1))"

    top_cpu="$(ps -eo %cpu --no-headers | sort -nr | head -n 1)"
    top_cpu="${top_cpu:-0}"

    echo "Highest CPU Utilization: ${top_cpu}%"

    if awk -v usage="$top_cpu" -v threshold="$PROCESS_CPU_THRESHOLD" \
        'BEGIN { exit !(usage >= threshold) }'; then
        ops_log_warn "High CPU-consuming process detected: ${top_cpu}%"
    else
        ops_log_info "Highest process CPU usage is normal: ${top_cpu}%"
    fi
}


# ----------------------------------------------------------
# Top Memory-Consuming Processes
# ----------------------------------------------------------

check_top_memory_processes() {

    local top_memory

    ops_log_info "Top memory-consuming processes:"

    ps -eo pid,comm,%mem --sort=-%mem | head -n "$((PROCESS_TOP_COUNT + 1))"

    top_memory="$(ps -eo %mem --no-headers | sort -nr | head -n 1)"
    top_memory="${top_memory:-0}"

    echo "Highest Memory Utilization: ${top_memory}%"

    if awk -v usage="$top_memory" -v threshold="$PROCESS_MEMORY_THRESHOLD" \
        'BEGIN { exit !(usage >= threshold) }'; then
        ops_log_warn "High memory-consuming process detected: ${top_memory}%"
    else
        ops_log_info "Highest process memory usage is normal: ${top_memory}%"
    fi
}


# ----------------------------------------------------------
# Configured Process Availability
# ----------------------------------------------------------

check_process_availability() {

    if [[ -z "$PROCESS_NAMES" ]]; then
        ops_log_info "No specific process names configured; skipping availability checks"
        return 0
    fi

    local process_name
    local found

    IFS=',' read -ra process_list <<< "$PROCESS_NAMES"

    for process_name in "${process_list[@]}"; do

        process_name="${process_name//[[:space:]]/}"

        [[ -z "$process_name" ]] && continue

        if ps -eo comm= | awk -v name="$process_name" '$0 == name {found=1} END {exit !found}'; then
            ops_log_info "Process is running: $process_name"
        else
            ops_log_warn "Process is not running: $process_name"
        fi

    done
}

# ----------------------------------------------------------
# Main Execution
# ----------------------------------------------------------

if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then
    ops_log_info "[DRY-RUN] Would count running processes"
    ops_log_info "[DRY-RUN] Would identify top CPU-consuming processes"
    ops_log_info "[DRY-RUN] Would identify top memory-consuming processes"
    ops_log_info "[DRY-RUN] Would check configured process availability"
    exit 0
fi

ops_log_info "Starting process monitoring"

check_process_count
check_top_cpu_processes
check_top_memory_processes
check_process_availability

ops_log_info "Process monitoring completed"
