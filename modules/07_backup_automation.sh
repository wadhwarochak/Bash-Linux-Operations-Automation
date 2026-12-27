#!/usr/bin/env bash
# Module 07 - Backup Automation

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

source "$PROJECT_ROOT/lib/common.sh"
ops_load_config

for command in tar gzip find sha256sum flock date; do
    ops_require_command "$command"
done

: "${BACKUP_DIR:?BACKUP_DIR must be configured}"
: "${BACKUP_RETENTION_DAYS:?BACKUP_RETENTION_DAYS must be configured}"

if ! [[ "$BACKUP_RETENTION_DAYS" =~ ^[0-9]+$ ]] ||
   (( BACKUP_RETENTION_DAYS < 1 )); then
    ops_die "BACKUP_RETENTION_DAYS must be a positive integer"
fi

if [[ "$BACKUP_DIR" != /* ]]; then
    BACKUP_DIR="$PROJECT_ROOT/$BACKUP_DIR"
fi

if [[ "$BACKUP_DIR" == "$PROJECT_ROOT" ||
      "$BACKUP_DIR" == "$PROJECT_ROOT/"* ]]; then
    ops_die "Backup directory must be outside the project directory"
fi

ops_enable_error_trap
ops_acquire_lock "backup_automation" || exit 1
ops_enable_cleanup_trap

TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
BACKUP_NAME="project_backup_${TIMESTAMP}"
ARCHIVE_PATH="$BACKUP_DIR/${BACKUP_NAME}.tar.gz"
CHECKSUM_PATH="${ARCHIVE_PATH}.sha256"

if [[ "${OPS_DRY_RUN:-false}" == "true" ]]; then
    ops_log_info "[DRY-RUN] Would create backup directory: $BACKUP_DIR"
    ops_log_info "[DRY-RUN] Would create archive: $ARCHIVE_PATH"
    ops_log_info "[DRY-RUN] Would exclude Git history, local configuration, logs, state, and Python cache"
    ops_log_info "[DRY-RUN] Would verify archive and SHA-256 checksum"
    ops_log_info "[DRY-RUN] Would apply retention policy: $BACKUP_RETENTION_DAYS days"
    echo "Backup dry-run completed. No files were created or deleted."
    exit 0
fi

mkdir -p "$BACKUP_DIR"

if [[ -e "$ARCHIVE_PATH" || -e "$CHECKSUM_PATH" ]]; then
    ops_die "Backup destination already exists: $BACKUP_NAME"
fi

ops_log_info "Starting project backup"

tar -czf "$ARCHIVE_PATH" \
    --exclude='config/ops.conf' \
    --exclude='logs' \
    --exclude='state' \
    --exclude='.git' \
    --exclude='*/__pycache__' \
    --exclude='*.pyc' \
    --exclude='*.pyo' \
    -C "$PROJECT_ROOT" \
    config lib modules tests .gitignore

ops_log_info "Backup archive created: $ARCHIVE_PATH"

tar -tzf "$ARCHIVE_PATH" >/dev/null
ops_log_info "Archive integrity verification passed"

(
    cd "$BACKUP_DIR"
    sha256sum "${BACKUP_NAME}.tar.gz" > "${BACKUP_NAME}.tar.gz.sha256"
    sha256sum -c "${BACKUP_NAME}.tar.gz.sha256"
)

ops_log_info "SHA-256 verification passed"

echo "Backup created: $ARCHIVE_PATH"
echo "Checksum file: $CHECKSUM_PATH"

ops_log_info "Applying backup retention policy: $BACKUP_RETENTION_DAYS days"

while IFS= read -r -d '' old_archive; do
    old_checksum="${old_archive}.sha256"
    ops_log_info "Removing expired backup: $old_archive"
    rm -f -- "$old_archive" "$old_checksum"
done < <(
    find "$BACKUP_DIR" -maxdepth 1 -type f \
        -name 'project_backup_*.tar.gz' \
        -mtime "+$BACKUP_RETENTION_DAYS" \
        -print0
)

ops_log_info "Backup automation completed"
echo "Backup automation completed successfully."
