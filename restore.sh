#!/usr/bin/env bash
# WINUNTU v1.0.0 — Safe GRUB configuration restoration script
#
# Restores /etc/default/grub from a WINUNTU timestamped backup and regenerates
# /boot/grub/grub.cfg with current kernels via update-grub.
# Never runs grub-install, modifies EFI partitions, or edits /etc/grub.d/.
#
# Usage:
#   sudo bash ./restore.sh [--dry-run] [--list] [--original] [--backup PATH] [--help]

set -Eeuo pipefail
umask 077

readonly VERSION="1.0.0"

BACKUP_ROOT="/var/backups/winuntu"
GRUB_DEFAULT_FILE="/etc/default/grub"
GRUB_CFG="/boot/grub/grub.cfg"
UPDATE_GRUB_CMD="update-grub"
GRUB_SCRIPT_CHECK_CMD="grub-script-check"
SKIP_ROOT_CHECK=0

if [[ "${WINUNTU_TEST_MODE:-0}" == "1" ]]; then
    BACKUP_ROOT="${WINUNTU_BACKUP_ROOT:-$BACKUP_ROOT}"
    GRUB_DEFAULT_FILE="${WINUNTU_GRUB_DEFAULT_FILE:-$GRUB_DEFAULT_FILE}"
    GRUB_CFG="${WINUNTU_GRUB_CFG:-$GRUB_CFG}"
    UPDATE_GRUB_CMD="${WINUNTU_UPDATE_GRUB_CMD:-$UPDATE_GRUB_CMD}"
    GRUB_SCRIPT_CHECK_CMD="${WINUNTU_GRUB_SCRIPT_CHECK_CMD:-$GRUB_SCRIPT_CHECK_CMD}"
    SKIP_ROOT_CHECK=1
fi

DRY_RUN=0
LIST_ONLY=0
USE_ORIGINAL=0
EXPLICIT_BACKUP=""

usage() {
    cat <<EOF
WINUNTU GRUB Configuration Restore Script (v${VERSION})

Usage:
  sudo bash ./restore.sh [OPTIONS]

Options:
  -n, --dry-run          Validate backup and preview diff without modifying files.
  -l, --list             List available WINUNTU backups and exit.
      --original         Restore the first pre-WINUNTU backup instead of the latest.
  -b, --backup PATH      Restore from a specific backup directory under ${BACKUP_ROOT}.
  -v, --version          Show script version and exit.
  -h, --help             Show this help message and exit.
EOF
}

info() { printf '[INFO] %s\n' "$*"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
fail() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

while (($# > 0)); do
    case "$1" in
        -n|--dry-run)
            DRY_RUN=1
            shift
            ;;
        -l|--list)
            LIST_ONLY=1
            shift
            ;;
        --original)
            USE_ORIGINAL=1
            shift
            ;;
        -b|--backup)
            (($# >= 2)) || fail "Option $1 requires a backup directory path."
            EXPLICIT_BACKUP="$2"
            shift 2
            ;;
        --backup=*)
            EXPLICIT_BACKUP="${1#*=}"
            shift
            ;;
        -v|--version)
            printf 'WINUNTU restore v%s\n' "$VERSION"
            exit 0
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            fail "Unknown option: $1 (use --help for usage)"
            ;;
    esac
done

if ((SKIP_ROOT_CHECK == 0 && DRY_RUN == 0 && LIST_ONLY == 0 && EUID != 0)); then
    fail "Root privileges are required. Run: sudo bash ./restore.sh"
fi

if ((LIST_ONLY == 1)); then
    if [[ ! -d "$BACKUP_ROOT" ]]; then
        info "No backup directory found at ${BACKUP_ROOT}."
        exit 0
    fi
    printf 'Available backups in %s:\n' "$BACKUP_ROOT"
    shopt -s nullglob
    found=0
    for d in "${BACKUP_ROOT}"/backup-*; do
        if [[ -d "$d" && ! -L "$d" ]]; then
            printf '  - %s\n' "$d"
            found=1
        fi
    done
    shopt -u nullglob
    ((found == 1)) || printf '  (none)\n'
    if [[ -f "${BACKUP_ROOT}/first-original-backup" ]]; then
        printf 'First original backup : %s\n' "$(<"${BACKUP_ROOT}/first-original-backup")"
    fi
    if [[ -f "${BACKUP_ROOT}/last-successful-backup" ]]; then
        printf 'Last install backup   : %s\n' "$(<"${BACKUP_ROOT}/last-successful-backup")"
    fi
    exit 0
fi

for cmd in "$UPDATE_GRUB_CMD"; do
    command -v "$cmd" >/dev/null 2>&1 || fail "Required command not found: ${cmd}"
done

resolve_backup_dir() {
    local candidate=""
    if [[ -n "$EXPLICIT_BACKUP" ]]; then
        candidate="$EXPLICIT_BACKUP"
    elif ((USE_ORIGINAL == 1)); then
        [[ -f "${BACKUP_ROOT}/first-original-backup" ]] || fail "No original backup index found at ${BACKUP_ROOT}/first-original-backup"
        candidate="$(<"${BACKUP_ROOT}/first-original-backup")"
    else
        [[ -f "${BACKUP_ROOT}/last-successful-backup" ]] || fail "No successful WINUNTU backup index found at ${BACKUP_ROOT}/last-successful-backup"
        candidate="$(<"${BACKUP_ROOT}/last-successful-backup")"
    fi

    [[ -n "$candidate" ]] || fail "Backup path is empty."
    [[ "$candidate" != *".."* ]] || fail "Unsafe backup path (contains '..'): ${candidate}"
    [[ "$candidate" == "${BACKUP_ROOT}/backup-"* ]] || fail "Backup path must be inside ${BACKUP_ROOT}/backup-*: ${candidate}"
    [[ -d "$candidate" && ! -L "$candidate" ]] || fail "Backup directory missing or symlinked: ${candidate}"
    [[ -f "${candidate}/grub-default" && ! -L "${candidate}/grub-default" ]] || fail "Backup is missing grub-default: ${candidate}"
    [[ -f "${candidate}/grub.cfg" && ! -L "${candidate}/grub.cfg" ]] || fail "Backup is missing grub.cfg: ${candidate}"

    printf '%s\n' "$candidate"
}

BACKUP_DIR="$(resolve_backup_dir)"

[[ -f "$GRUB_DEFAULT_FILE" ]] || fail "Current GRUB defaults file not found: ${GRUB_DEFAULT_FILE}"

printf '\n=== Planned Restoration Diff ===\n'
if command -v diff >/dev/null 2>&1; then
    diff -u "$GRUB_DEFAULT_FILE" "${BACKUP_DIR}/grub-default" || true
else
    info "diff command unavailable; skipping line-by-line preview."
fi
printf '================================\n\n'

cat <<SUMMARY
WINUNTU v${VERSION} — Restore Summary

  Backup source     : ${BACKUP_DIR}
  Target file       : ${GRUB_DEFAULT_FILE}
  Regenerate config : ${GRUB_CFG} (via ${UPDATE_GRUB_CMD})

WARNING: Any manual edits made to ${GRUB_DEFAULT_FILE} after this backup
was created will be overwritten. A pre-restore snapshot will be saved first.
Installed theme files under /boot/grub/themes/WINUNTU/ are left untouched
(use uninstall.sh to remove theme files).
SUMMARY

if ((DRY_RUN == 1)); then
    printf '\n[DRY-RUN] Backup verified. No files were modified.\n'
    exit 0
fi

printf '\n'
read -r -p "Type YES to restore GRUB configuration (anything else cancels): " reply
if [[ "$reply" != "YES" ]]; then
    info "Restore cancelled. No changes were made."
    exit 0
fi

# Save a pre-restore safety snapshot before changing anything.
pre_restore_ts="$(date +%Y%m%d-%H%M%S)"
PRE_RESTORE_DIR="$(mktemp -d "${BACKUP_ROOT}/pre-restore-${pre_restore_ts}-XXXXXXXX")"
cp -a -- "$GRUB_DEFAULT_FILE" "${PRE_RESTORE_DIR}/grub-default"
if [[ -f "$GRUB_CFG" ]]; then
    cp -a -- "$GRUB_CFG" "${PRE_RESTORE_DIR}/grub.cfg"
fi

cp -a -- "${BACKUP_DIR}/grub-default" "$GRUB_DEFAULT_FILE"

info "Running ${UPDATE_GRUB_CMD} to rebuild ${GRUB_CFG} with current kernels..."
if ! "$UPDATE_GRUB_CMD"; then
    warn "${UPDATE_GRUB_CMD} failed. Falling back to saved ${BACKUP_DIR}/grub.cfg..."
    cp -a -- "${BACKUP_DIR}/grub.cfg" "$GRUB_CFG"
    fail "Restored saved grub.cfg as fallback. Inspect ${GRUB_DEFAULT_FILE} and re-run update-grub manually."
fi

if command -v "$GRUB_SCRIPT_CHECK_CMD" >/dev/null 2>&1; then
    if ! "$GRUB_SCRIPT_CHECK_CMD" "$GRUB_CFG"; then
        warn "${GRUB_SCRIPT_CHECK_CMD} reported a syntax error in regenerated ${GRUB_CFG}. Restoring saved grub.cfg..."
        cp -a -- "${BACKUP_DIR}/grub.cfg" "$GRUB_CFG"
        fail "Fallback grub.cfg restored due to syntax verification failure."
    fi
fi

cat <<DONE

[OK] Previous GRUB configuration restored from: ${BACKUP_DIR}
  Pre-restore snapshot saved at: ${PRE_RESTORE_DIR}
  Theme assets (if present) were left untouched. Run uninstall.sh to delete them.
DONE
