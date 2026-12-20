#!/bin/bash

# Process Monitoring Automation

set -euo pipefail

# Locate project directory
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Load configuration
CONFIG_FILE="$PROJECT_DIR/config/process_monitoring.conf"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Configuration file not found: $CONFIG_FILE"
    exit 1
fi

source "$CONFIG_FILE"

# Validate configuration
for variable in PROCESS_CPU_WARNING PROCESS_CPU_CRITICAL PROCESS_MEMORY_WARNING PROCESS_MEMORY_CRITICAL TOP_PROCESSES; do
    if [[ ! -v $variable ]]; then
        echo "ERROR: Missing configuration variable: $variable"
        exit 1
    fi
done

# Create report directory
mkdir -p "$PROJECT_DIR/reports" "$PROJECT_DIR/logs"

TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
REPORT_FILE="$PROJECT_DIR/reports/process_monitor_$TIMESTAMP.txt"
LOG_FILE="$PROJECT_DIR/logs/process_monitor.log"

# Function to evaluate process usage
evaluate_processes() {
    local sort_field="$1"
    local resource="$2"
    local warning="$3"
    local critical="$4"

    ps -eo pid,user,pcpu,pmem,stat,comm --sort="-$sort_field" |
    awk -v resource="$resource" \
        -v warning="$warning" \
        -v critical="$critical" \
        -v limit="$TOP_PROCESSES" '
        NR == 1 {
            print
            next
        }
        NR <= limit + 1 {
            usage = (resource == "CPU") ? $3 : $4

            status = "HEALTHY"

            if (usage >= critical)
                status = "CRITICAL"
            else if (usage >= warning)
                status = "WARNING"

            printf "%-7s %-12s %-7s %-7s %-7s %-20s %s\n", \
                $1, $2, $3, $4, $5, $6, status
        }'
}

# Generate monitoring report
{
    echo "=========================================="
    echo "       LINUX PROCESS MONITORING REPORT"
    echo "=========================================="
    echo
    echo "HOST INFORMATION"
    echo "------------------------------------------"
    echo "Hostname : $(hostname)"
    echo "Date     : $(date)"
    echo
    echo "PROCESS SUMMARY"
    echo "------------------------------------------"
    echo "Total Processes : $(ps -e --no-headers | wc -l)"
    echo "Running Processes : $(ps -e -o stat= | grep -c '^R' || true)"
    echo
    echo "TOP $TOP_PROCESSES CPU-CONSUMING PROCESSES"
    echo "------------------------------------------"

    evaluate_processes pcpu CPU \
        "$PROCESS_CPU_WARNING" "$PROCESS_CPU_CRITICAL"

    echo
    echo "TOP $TOP_PROCESSES MEMORY-CONSUMING PROCESSES"
    echo "------------------------------------------"

    evaluate_processes pmem MEMORY \
        "$PROCESS_MEMORY_WARNING" "$PROCESS_MEMORY_CRITICAL"

    echo
    echo "=========================================="
    echo "       PROCESS MONITORING COMPLETED"
    echo "=========================================="

} | tee "$REPORT_FILE"

echo "$(date '+%Y-%m-%d %H:%M:%S') | Process monitoring completed | Report: $REPORT_FILE" >> "$LOG_FILE"

echo
echo "Report saved: $REPORT_FILE"
echo "Log updated : $LOG_FILE"
