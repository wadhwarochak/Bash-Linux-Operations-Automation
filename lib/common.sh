#!/usr/bin/env bash

# ==========================================================
# EC2 Operations Suite - Common Library
# ==========================================================

# Resolve project root directory
OPS_LIB_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
OPS_ROOT_DIR="$(cd -- "$OPS_LIB_DIR/.." && pwd)"

# Configuration file
OPS_CONFIG_FILE="${OPS_CONFIG_FILE:-$OPS_ROOT_DIR/config/ops.conf}"

# ----------------------------------------------------------
# Load Configuration
# ----------------------------------------------------------

ops_load_config() {

    if [[ ! -f "$OPS_CONFIG_FILE" ]]; then
        echo "ERROR: Configuration file not found: $OPS_CONFIG_FILE" >&2
        return 1
    fi

    # Load configuration variables
    source "$OPS_CONFIG_FILE"

    # Resolve log directory
    if [[ "$LOG_DIR" != /* ]]; then
        LOG_DIR="$OPS_ROOT_DIR/$LOG_DIR"
    fi

    # Resolve state directory
    if [[ "$STATE_DIR" != /* ]]; then
        STATE_DIR="$OPS_ROOT_DIR/$STATE_DIR"
    fi

    # Create log directory if required
    mkdir -p "$LOG_DIR"

    # Set log file
    OPS_LOG_FILE="${OPS_LOG_FILE:-$LOG_DIR/ops_$(date +%Y%m%d).log}"
}

# ----------------------------------------------------------
# Logging
# ----------------------------------------------------------

ops_log() {

    local level="$1"
    shift

    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"

    local message="[$timestamp] [$level] $*"

    echo "$message"

    if [[ -n "${OPS_LOG_FILE:-}" ]]; then
        echo "$message" >> "$OPS_LOG_FILE"
    fi
}

ops_log_info() {
    ops_log "INFO" "$@"
}

ops_log_warn() {
    ops_log "WARN" "$@"
}

ops_log_error() {
    ops_log "ERROR" "$@"
}


# ----------------------------------------------------------
# Error Handling
# ----------------------------------------------------------

ops_die() {

    ops_log_error "FATAL: $*"
    exit 1
}

# Check whether a required command is installed
ops_require_command() {

    local command_name="$1"

    if ! command -v "$command_name" >/dev/null 2>&1; then
        ops_die "Required command not found: $command_name"
    fi
}

# Handle unexpected command failures
ops_error_trap() {

    local exit_code="$1"
    local line_number="$2"
    local failed_command="$3"

    ops_log_error "Command failed with exit code $exit_code"
    ops_log_error "Location: line $line_number"
    ops_log_error "Command: $failed_command"
}

# Enable automatic error logging
ops_enable_error_trap() {

    trap 'ops_error_trap "$?" "$LINENO" "$BASH_COMMAND"' ERR
}


# ----------------------------------------------------------
# Execution Locking
# ----------------------------------------------------------

ops_acquire_lock() {

    local lock_name="$1"

    if [[ -z "$lock_name" ]]; then
        ops_log_error "Lock name is required"
        return 1
    fi

    if ! command -v flock >/dev/null 2>&1; then
        ops_log_error "Required command not found: flock"
        return 1
    fi

    mkdir -p "$STATE_DIR" || return 1

    OPS_LOCK_FILE="$STATE_DIR/${lock_name}.lock"

    # Open lock file using a dynamically allocated file descriptor
    exec {OPS_LOCK_FD}> "$OPS_LOCK_FILE" || return 1

    if ! flock -n "$OPS_LOCK_FD"; then
        ops_log_warn "Another instance is already running: $lock_name"
        exec {OPS_LOCK_FD}>&-
        unset OPS_LOCK_FD
        return 1
    fi

    ops_log_info "Execution lock acquired: $lock_name"
}

ops_release_lock() {

    if [[ -n "${OPS_LOCK_FD:-}" ]]; then
        flock -u "$OPS_LOCK_FD"
        exec {OPS_LOCK_FD}>&-
        unset OPS_LOCK_FD

        ops_log_info "Execution lock released"
    fi
}


# ----------------------------------------------------------
# Dry-Run and Command Execution
# ----------------------------------------------------------

ops_run() {

    if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then
        ops_log_info "[DRY-RUN] Would execute: $(printf '%q ' "$@")"
        return 0
    fi

    "$@"
}


# ----------------------------------------------------------
# Cleanup and Exit Handling
# ----------------------------------------------------------

ops_cleanup() {

    ops_log_info "Performing cleanup"

    ops_release_lock
}

ops_enable_cleanup_trap() {

    trap 'ops_cleanup' EXIT
}
