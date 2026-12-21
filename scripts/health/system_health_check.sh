#!/bin/bash

# System Health Monitoring Script

# Load configuration
CONFIG_FILE="$(dirname "$0")/../../config/monitoring.conf"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Configuration file not found: $CONFIG_FILE"
    exit 1
fi

source "$CONFIG_FILE"

# Display system information
echo "========================================"
echo "       LINUX SYSTEM HEALTH REPORT"
echo "========================================"
echo "Hostname         : $(hostname)"
echo "Operating System : $(grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')"
echo "Date             : $(date)"
echo "========================================"

# Validate configuration thresholds
for threshold in "$CPU_THRESHOLD" "$MEMORY_THRESHOLD" "$DISK_THRESHOLD"; do
    if ! [[ "$threshold" =~ ^[0-9]+$ ]] || (( threshold > 100 )); then
        echo "ERROR: Invalid monitoring threshold: $threshold"
        exit 1
    fi
done

if [[ -z "$DISK_MOUNT" || ! -d "$DISK_MOUNT" ]]; then
    echo "ERROR: Invalid disk mount point: $DISK_MOUNT"
    exit 1
fi

# CPU Utilization Monitoring

# Capture first CPU reading
read -r _ user1 nice1 system1 idle1 iowait1 irq1 softirq1 steal1 _ _ \
    < <(grep '^cpu ' /proc/stat)

TOTAL1=$((user1 + nice1 + system1 + idle1 + iowait1 + irq1 + softirq1 + steal1))
IDLE1=$((idle1 + iowait1))

# Wait for one second
sleep 1

# Capture second CPU reading
read -r _ user2 nice2 system2 idle2 iowait2 irq2 softirq2 steal2 _ _ \
    < <(grep '^cpu ' /proc/stat)

TOTAL2=$((user2 + nice2 + system2 + idle2 + iowait2 + irq2 + softirq2 + steal2))
IDLE2=$((idle2 + iowait2))

# Calculate CPU utilization
TOTAL_DIFF=$((TOTAL2 - TOTAL1))
IDLE_DIFF=$((IDLE2 - IDLE1))

if (( TOTAL_DIFF > 0 )); then
    CPU_USAGE=$(awk -v total="$TOTAL_DIFF" -v idle="$IDLE_DIFF" \
        'BEGIN {printf "%.2f", ((total - idle) / total) * 100}')
else
    echo "ERROR: Unable to calculate CPU utilization."
    exit 1
fi

echo "CPU Usage        : ${CPU_USAGE}%"

# Memory Utilization Monitoring

# Extract total and available memory in KB
MEM_TOTAL=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
MEM_AVAILABLE=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)

# Validate memory values
if [[ ! "$MEM_TOTAL" =~ ^[0-9]+$ ]] || \
   [[ ! "$MEM_AVAILABLE" =~ ^[0-9]+$ ]] || \
   (( MEM_TOTAL <= 0 || MEM_AVAILABLE > MEM_TOTAL )); then
    echo "ERROR: Unable to retrieve valid memory statistics."
    exit 1
fi

# Calculate memory utilization
MEM_USED=$((MEM_TOTAL - MEM_AVAILABLE))

MEMORY_USAGE=$(awk -v used="$MEM_USED" -v total="$MEM_TOTAL" \
    'BEGIN {printf "%.2f", (used / total) * 100}')

echo "Memory Usage     : ${MEMORY_USAGE}%"

# Disk Utilization Monitoring

# Extract disk utilization percentage
DISK_USAGE=$(df -P "$DISK_MOUNT" | awk 'NR==2 {
    gsub("%", "", $5)
    print $5
}')

# Validate disk usage value
if [[ ! "$DISK_USAGE" =~ ^[0-9]+$ ]] || (( DISK_USAGE > 100 )); then
    echo "ERROR: Unable to retrieve valid disk utilization."
    exit 1
fi

echo "Disk Usage       : ${DISK_USAGE}%"

# Health Status Evaluation

# Initialize overall status
OVERALL_STATUS="HEALTHY"

# CPU status
if awk -v usage="$CPU_USAGE" -v threshold="$CPU_THRESHOLD" \
    'BEGIN {exit !(usage >= threshold)}'; then
    CPU_STATUS="WARNING"
    OVERALL_STATUS="WARNING"
else
    CPU_STATUS="NORMAL"
fi

# Memory status
if awk -v usage="$MEMORY_USAGE" -v threshold="$MEMORY_THRESHOLD" \
    'BEGIN {exit !(usage >= threshold)}'; then
    MEMORY_STATUS="WARNING"
    OVERALL_STATUS="WARNING"
else
    MEMORY_STATUS="NORMAL"
fi

# Disk status
if (( DISK_USAGE >= DISK_THRESHOLD )); then
    DISK_STATUS="WARNING"
    OVERALL_STATUS="WARNING"
else
    DISK_STATUS="NORMAL"
fi

# Display health status
echo "========================================"
echo "             HEALTH STATUS"
echo "========================================"
echo "CPU Status       : ${CPU_STATUS}"
echo "Memory Status    : ${MEMORY_STATUS}"
echo "Disk Status      : ${DISK_STATUS}"
echo "----------------------------------------"
echo "Overall Status   : ${OVERALL_STATUS}"
echo "========================================"
