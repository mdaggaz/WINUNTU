#!/usr/bin/env bash
# WINUNTU v1.0.0 — Safe GRUB theme uninstaller
#
# Disables WINUNTU in /etc/default/grub (only if GRUB_THEME points to WINUNTU),
# removes /boot/grub/themes/WINUNTU, creates a timestamped safety backup first,
# and regenerates /boot/grub/grub.cfg via update-grub.
# Never runs grub-install, modifies EFI partitions, or edits /etc/grub.d/.
#
# Usage:
#   sudo bash ./uninstall.sh [--dry-run] [--keep-theme-files] [--purge-backups] [--help]

set -Eeuo pipefail
umask 077

readonly VERSION="1.0.0"
readonly THEME_NAME="WINUNTU"

THEME_ROOT="/boot/grub/themes"
BACKUP_ROOT="/var/backups/winuntu"
GRUB_DEFAULT_FILE="/etc/default/grub"
GRUB_CFG="/boot/grub/grub.cfg"
UPDATE_GRUB_CMD="update-grub"
GRUB_SCRIPT_CHECK_CMD="grub-script-check"
SKIP_ROOT_CHECK=0

if [[ "${WINUNTU_TEST_MODE:-0}" == "1" ]]; then
    THEME_ROOT="${WINUNTU_THEME_ROOT:-$THEME_ROOT}"
    BACKUP_ROOT="${WINUNTU_BACKUP_ROOT:-$BACKUP_ROOT}"
    GRUB_DEFAULT_FILE="${WINUNTU_GRUB_DEFAULT_FILE:-$GRUB_DEFAULT_FILE}"
    GRUB_CFG="${WINUNTU_GRUB_CFG:-$GRUB_CFG}"
    UPDATE_GRUB_CMD="${WINUNTU_UPDATE_GRUB_CMD:-$UPDATE_GRUB_CMD}"
    GRUB_SCRIPT_CHECK_CMD="${WINUNTU_GRUB_SCRIPT_CHECK_CMD:-$GRUB_SCRIPT_CHECK_CMD}"
    SKIP_ROOT_CHECK=1
fi

THEME_DIR="${THEME_ROOT}/${THEME_NAME}"
DRY_RUN=0
KEEP_THEME_FILES=0
PURGE_BACKUPS=0
BACKUP_DIR=""

usage() {
    cat <<EOF
WINUNTU GRUB Theme Uninstaller (v${VERSION})

Usage:
  sudo bash ./uninstall.sh [OPTIONS]

Options:
  -n, --dry-run            Preview uninstall actions without modifying files.
      --keep-theme-files   Disable WINUNTU in GRUB but keep ${THEME_DIR}.
      --purge-backups      Also remove ${BACKUP_ROOT} after uninstall succeeds.
  -v, --version            Show script version and exit.
  -h, --help               Show this help message and exit.

Note:
  uninstall.sh removes only GRUB_THEME when it points to WINUNTU, preserving
  your other GRUB settings. To revert GRUB_DEFAULT, GRUB_TIMEOUT, and
  GRUB_GFXMODE to their exact pre-install values, run: sudo bash ./restore.sh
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
        --keep-theme-files)
            KEEP_THEME_FILES=1
            shift
            ;;
        --purge-backups)
            PURGE_BACKUPS=1
            shift
            ;;
        -v|--version)
            printf 'WINUNTU uninstaller v%s\n' "$VERSION"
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

if ((SKIP_ROOT_CHECK == 0 && DRY_RUN == 0 && EUID != 0)); then
    fail "Root privileges are required. Run: sudo bash ./uninstall.sh"
fi

for cmd in python3 "$UPDATE_GRUB_CMD" "$GRUB_SCRIPT_CHECK_CMD"; do
    command -v "$cmd" >/dev/null 2>&1 || fail "Required command not found: ${cmd}"
done

[[ -f "$GRUB_DEFAULT_FILE" ]] || fail "GRUB defaults file not found: ${GRUB_DEFAULT_FILE}"
[[ -f "$GRUB_CFG" ]] || fail "Generated GRUB config not found: ${GRUB_CFG}"

if [[ -L "$THEME_DIR" ]]; then
    fail "Refusing to operate on symlinked theme path: ${THEME_DIR}"
fi
if [[ -e "$THEME_DIR" && ! -d "$THEME_DIR" ]]; then
    fail "Existing theme path is not a regular directory: ${THEME_DIR}"
fi

plan_grub_theme_removal() {
    local target_file="$1"
    local mode="$2" # "preview" or "apply"
    local theme_txt_path="${THEME_DIR}/theme.txt"

    python3 - "$target_file" "$mode" "$theme_txt_path" <<'PYUNINSTALL'
import difflib
import os
import stat
import sys
import tempfile
from pathlib import Path

grub_file = Path(sys.argv[1])
mode = sys.argv[2]
theme_txt_path = sys.argv[3]

original_text = grub_file.read_text(encoding="utf-8")
lines = original_text.splitlines(keepends=True)
new_lines = []
changed = False

for line in lines:
    stripped = line.strip()
    if stripped.startswith("GRUB_THEME="):
        rhs = stripped.split("=", 1)[1].strip().strip('"').strip("'")
        if rhs == theme_txt_path:
            changed = True
            continue
    new_lines.append(line)

new_text = "".join(new_lines)

if mode == "preview":
    if changed:
        diff = list(difflib.unified_diff(
            original_text.splitlines(keepends=True),
            new_text.splitlines(keepends=True),
            fromfile=f"{grub_file} (current)",
            tofile=f"{grub_file} (planned)",
        ))
        sys.stdout.writelines(diff)
    else:
        print(f"(GRUB_THEME is not currently set to {theme_txt_path}; {grub_file} will not be modified.)")
elif mode == "apply":
    if changed:
        st_mode = stat.S_IMODE(grub_file.stat().st_mode)
        fd, tmp_path = tempfile.mkstemp(prefix=".winuntu-uninstall-", dir=str(grub_file.parent))
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as handle:
                handle.write(new_text)
            os.chmod(tmp_path, st_mode)
            os.replace(tmp_path, grub_file)
        finally:
            if os.path.exists(tmp_path):
                os.unlink(tmp_path)
else:
    sys.exit(f"Invalid mode: {mode}")
PYUNINSTALL
}

rollback() {
    local exit_code=$?
    trap - ERR INT TERM
    warn "Uninstall failed or was interrupted (exit code ${exit_code}). Rolling back..."
    if [[ -n "$BACKUP_DIR" && -d "$BACKUP_DIR" ]]; then
        if [[ -f "${BACKUP_DIR}/grub-default" ]]; then
            cp -a -- "${BACKUP_DIR}/grub-default" "$GRUB_DEFAULT_FILE" || true
        fi
        if [[ -f "${BACKUP_DIR}/grub.cfg" ]]; then
            cp -a -- "${BACKUP_DIR}/grub.cfg" "$GRUB_CFG" || true
        fi
        if [[ -d "${BACKUP_DIR}/removed-theme" && ! -d "$THEME_DIR" ]]; then
            cp -a -- "${BACKUP_DIR}/removed-theme" "$THEME_DIR" || true
        fi
        warn "Rollback complete. Snapshot kept at: ${BACKUP_DIR}"
    fi
    exit "$exit_code"
}

printf '\n=== Planned GRUB Configuration Diff ===\n'
plan_grub_theme_removal "$GRUB_DEFAULT_FILE" "preview"
printf '=======================================\n\n'

theme_status="not present"
if [[ -d "$THEME_DIR" ]]; then
    if ((KEEP_THEME_FILES == 1)); then
        theme_status="present (will be KEPT due to --keep-theme-files)"
    else
        theme_status="present (will be REMOVED)"
    fi
fi

backups_status="kept"
if ((PURGE_BACKUPS == 1)); then
    backups_status="will be REMOVED (${BACKUP_ROOT})"
fi

cat <<SUMMARY
WINUNTU v${VERSION} — Uninstall Summary

  GRUB defaults     : ${GRUB_DEFAULT_FILE} (removes GRUB_THEME only if set to WINUNTU)
  Theme directory   : ${THEME_DIR} -> ${theme_status}
  Backups           : ${backups_status}
  Regenerate config : ${GRUB_CFG} (via ${UPDATE_GRUB_CMD})

Not modified:
  - grub-install, EFI System Partition, UEFI NVRAM / boot order, /etc/grub.d/
  - Other GRUB settings (use restore.sh if you also want to revert timeout/default/gfxmode)
SUMMARY

if ((DRY_RUN == 1)); then
    printf '\n[DRY-RUN] Uninstall preview complete. No files were modified.\n'
    exit 0
fi

printf '\n'
read -r -p "Type YES to uninstall WINUNTU (anything else cancels): " reply
if [[ "$reply" != "YES" ]]; then
    info "Uninstall cancelled. No changes were made."
    exit 0
fi

mkdir -p "$BACKUP_ROOT"
chmod 0700 "$BACKUP_ROOT"
timestamp="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$(mktemp -d "${BACKUP_ROOT}/pre-uninstall-${timestamp}-XXXXXXXX")"
cp -a -- "$GRUB_DEFAULT_FILE" "${BACKUP_DIR}/grub-default"
cp -a -- "$GRUB_CFG" "${BACKUP_DIR}/grub.cfg"
if [[ -d "$THEME_DIR" ]]; then
    cp -a -- "$THEME_DIR" "${BACKUP_DIR}/removed-theme"
fi

trap rollback ERR
trap 'false' INT TERM

plan_grub_theme_removal "$GRUB_DEFAULT_FILE" "apply"

if ((KEEP_THEME_FILES == 0)) && [[ -d "$THEME_DIR" ]]; then
    rm -rf -- "$THEME_DIR"
    info "Removed theme directory: ${THEME_DIR}"
fi

info "Running ${UPDATE_GRUB_CMD}..."
"$UPDATE_GRUB_CMD"

info "Validating generated ${GRUB_CFG} with ${GRUB_SCRIPT_CHECK_CMD}..."
"$GRUB_SCRIPT_CHECK_CMD" "$GRUB_CFG"

trap - ERR INT TERM

if ((PURGE_BACKUPS == 1)) && [[ -d "$BACKUP_ROOT" && ! -L "$BACKUP_ROOT" ]]; then
    rm -rf -- "$BACKUP_ROOT"
    info "Purged backup directory: ${BACKUP_ROOT}"
fi

printf '\n[OK] WINUNTU uninstalled successfully.\n'
if ((PURGE_BACKUPS == 0)); then
    printf '  Pre-uninstall safety snapshot: %s\n' "$BACKUP_DIR"
fi
printf '  Tip: To restore exact pre-WINUNTU timeout/default/gfxmode, run: sudo bash ./restore.sh\n'
