#!/bin/bash

# Linux Service Monitoring

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config/monitored_processes.conf"

mkdir -p "$PROJECT_DIR/reports" "$PROJECT_DIR/logs"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "ERROR: Configuration file not found"
    exit 1
fi

TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
REPORT_FILE="$PROJECT_DIR/reports/service_monitor_$TIMESTAMP.txt"
LOG_FILE="$PROJECT_DIR/logs/service_monitor.log"

{
    echo "=========================================="
    echo "       LINUX SERVICE MONITORING REPORT"
    echo "=========================================="
    echo "Hostname : $(hostname)"
    echo "Date     : $(date)"
    echo
    echo "SERVICE STATUS"
    echo "------------------------------------------"

    while IFS= read -r service || [[ -n "$service" ]]; do

        service="${service%%#*}"
        service="${service//[[:space:]]/}"

        [[ -z "$service" ]] && continue

        if systemctl is-active --quiet "$service"; then
            echo "$service : RUNNING"
        else
            echo "$service : NOT RUNNING"
        fi

    done < "$CONFIG_FILE"

    echo
    echo "=========================================="
    echo "       SERVICE MONITORING COMPLETED"
    echo "=========================================="

} | tee "$REPORT_FILE"

echo "$(date '+%Y-%m-%d %H:%M:%S') | Service monitoring completed | Report: $REPORT_FILE" >> "$LOG_FILE"

echo
echo "Report saved: $REPORT_FILE"
echo "Log updated : $LOG_FILE"
