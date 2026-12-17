#!/bin/bash

# ==========================================
# Project: Bash Linux Operations Automation
# Module: System Health Monitoring
# Script: system_health_check.sh
# ==========================================

set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

CONFIG_FILE="$PROJECT_DIR/config/monitoring.conf"
LOG_DIR="$PROJECT_DIR/logs"
REPORT_DIR="$PROJECT_DIR/reports"

mkdir -p "$LOG_DIR" "$REPORT_DIR"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Configuration file not found: $CONFIG_FILE"
    exit 1
fi

source "$CONFIG_FILE"

for variable in CPU_WARNING CPU_CRITICAL MEMORY_WARNING MEMORY_CRITICAL DISK_WARNING DISK_CRITICAL; do
    if [[ ! "${!variable}" =~ ^[0-9]+$ ]]; then
        echo "ERROR: Invalid or missing configuration: $variable"
        exit 1
    fi
done

for pair in "CPU_WARNING CPU_CRITICAL" "MEMORY_WARNING MEMORY_CRITICAL" "DISK_WARNING DISK_CRITICAL"; do
    read -r warning critical <<< "$pair"
    if (( ${!warning} >= ${!critical} || ${!critical} > 100 )); then
        echo "ERROR: Invalid thresholds: $warning must be below $critical, and critical must not exceed 100."
        exit 1
    fi
done

# CPU utilization calculation
read -r cpu_user cpu_nice cpu_system cpu_idle cpu_iowait cpu_irq cpu_softirq cpu_steal _ < /proc/stat
cpu_idle_before=$((cpu_idle + cpu_iowait))
cpu_total_before=$((cpu_user + cpu_nice + cpu_system + cpu_idle + cpu_iowait + cpu_irq + cpu_softirq + cpu_steal))

sleep 1

read -r cpu_user cpu_nice cpu_system cpu_idle cpu_iowait cpu_irq cpu_softirq cpu_steal _ < /proc/stat
cpu_idle_after=$((cpu_idle + cpu_iowait))
cpu_total_after=$((cpu_user + cpu_nice + cpu_system + cpu_idle + cpu_iowait + cpu_irq + cpu_softirq + cpu_steal))

cpu_total_diff=$((cpu_total_after - cpu_total_before))
cpu_idle_diff=$((cpu_idle_after - cpu_idle_before))

if (( cpu_total_diff > 0 )); then
    CPU_USAGE=$(( (100 * (cpu_total_diff - cpu_idle_diff)) / cpu_total_diff ))
else
    CPU_USAGE=0
fi

# Memory utilization calculation
MEMORY_TOTAL=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
MEMORY_AVAILABLE=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)
MEMORY_USAGE=$(( (100 * (MEMORY_TOTAL - MEMORY_AVAILABLE)) / MEMORY_TOTAL ))

# Disk utilization calculation
DISK_USAGE=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

if [[ ! "$DISK_USAGE" =~ ^[0-9]+$ ]]; then
    echo "ERROR: Unable to calculate disk usage."
    exit 1
fi

get_status() {
    local usage=$1
    local warning=$2
    local critical=$3

    if (( usage >= critical )); then
        echo "CRITICAL"
    elif (( usage >= warning )); then
        echo "WARNING"
    else
        echo "HEALTHY"
    fi
}

CPU_STATUS=$(get_status "$CPU_USAGE" "$CPU_WARNING" "$CPU_CRITICAL")
MEMORY_STATUS=$(get_status "$MEMORY_USAGE" "$MEMORY_WARNING" "$MEMORY_CRITICAL")
DISK_STATUS=$(get_status "$DISK_USAGE" "$DISK_WARNING" "$DISK_CRITICAL")

OVERALL_STATUS="HEALTHY"

if [[ "$CPU_STATUS" == "CRITICAL" || "$MEMORY_STATUS" == "CRITICAL" || "$DISK_STATUS" == "CRITICAL" ]]; then
    OVERALL_STATUS="CRITICAL"
elif [[ "$CPU_STATUS" == "WARNING" || "$MEMORY_STATUS" == "WARNING" || "$DISK_STATUS" == "WARNING" ]]; then
    OVERALL_STATUS="WARNING"
fi

TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
REPORT_FILE="$REPORT_DIR/system_health_$TIMESTAMP.txt"
LOG_FILE="$LOG_DIR/system_health.log"

# Generate report and save it
{
    echo "=========================================="
    echo "       LINUX SYSTEM HEALTH REPORT"
    echo "=========================================="

    echo
    echo "HOST INFORMATION"
    echo "------------------------------------------"
    echo "Hostname        : $(hostname)"
    echo "Operating System: $(grep '^PRETTY_NAME=' /etc/os-release | cut -d '"' -f 2)"
    echo "Date            : $(date)"
    echo "Uptime          : $(uptime -p)"
    echo "CPU Cores       : $(nproc)"

    echo
    echo "RESOURCE UTILIZATION"
    echo "------------------------------------------"
    printf "CPU Usage       : %s%% [%s]\n" "$CPU_USAGE" "$CPU_STATUS"
    printf "Memory Usage    : %s%% [%s]\n" "$MEMORY_USAGE" "$MEMORY_STATUS"
    printf "Disk Usage      : %s%% [%s]\n" "$DISK_USAGE" "$DISK_STATUS"

    echo
    echo "MEMORY DETAILS"
    echo "------------------------------------------"
    free -h

    echo
    echo "DISK DETAILS"
    echo "------------------------------------------"
    df -h /

    echo
    echo "INODE DETAILS"
    echo "------------------------------------------"
    df -i /

    echo
    echo "PROCESS INFORMATION"
    echo "------------------------------------------"
    echo "Total Processes   : $(ps -e --no-headers | wc -l)"
    echo "Running Processes : $(ps -r --no-headers | wc -l)"

    echo
    echo "=========================================="
    echo "OVERALL SYSTEM STATUS: $OVERALL_STATUS"
    echo "=========================================="
} | tee "$REPORT_FILE"

# Append one-line summary to historical log
printf '%s | CPU=%s%% | MEMORY=%s%% | DISK=%s%% | STATUS=%s\n' \
    "$(date '+%Y-%m-%d %H:%M:%S')" \
    "$CPU_USAGE" "$MEMORY_USAGE" "$DISK_USAGE" "$OVERALL_STATUS" >> "$LOG_FILE"

echo
echo "Report saved: $REPORT_FILE"
echo "Log updated : $LOG_FILE"
