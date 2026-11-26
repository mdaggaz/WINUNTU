#!/usr/bin/env bash
# WINUNTU v1.0.0 — Guarded GRUB 2 theme installer (1920x1080)
#
# Safety guarantees:
# - Never runs grub-install, efibootmgr, or modifies EFI partitions / NVRAM.
# - Never renames, reorders, or edits scripts under /etc/grub.d/.
# - Never modifies partitions, kernels, or operating system files.
# - Validates theme assets, GRUB files, and top-level boot entry order first.
# - Creates a timestamped backup and rolls back automatically on failure.
#
# Usage:
#   sudo bash ./install.sh [--dry-run] [--timeout SECONDS] [--help]

set -Eeuo pipefail
umask 077

readonly VERSION="1.0.0"
readonly THEME_NAME="WINUNTU"
readonly REQUIRED_RESOLUTION="1920x1080"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
readonly SCRIPT_DIR

# Default system paths (environment overrides are honored ONLY in isolated test mode).
THEME_ROOT="/boot/grub/themes"
BACKUP_ROOT="/var/backups/winuntu"
GRUB_DEFAULT_FILE="/etc/default/grub"
GRUB_DEFAULT_D_DIR="/etc/default/grub.d"
GRUB_CFG="/boot/grub/grub.cfg"
GRUB_FONTS_DIR="/boot/grub/fonts"
SHARE_GRUB_DIR="/usr/share/grub"
UPDATE_GRUB_CMD="update-grub"
GRUB_SCRIPT_CHECK_CMD="grub-script-check"
SKIP_ROOT_CHECK=0

if [[ "${WINUNTU_TEST_MODE:-0}" == "1" ]]; then
    THEME_ROOT="${WINUNTU_THEME_ROOT:-$THEME_ROOT}"
    BACKUP_ROOT="${WINUNTU_BACKUP_ROOT:-$BACKUP_ROOT}"
    GRUB_DEFAULT_FILE="${WINUNTU_GRUB_DEFAULT_FILE:-$GRUB_DEFAULT_FILE}"
    GRUB_DEFAULT_D_DIR="${WINUNTU_GRUB_DEFAULT_D_DIR:-$GRUB_DEFAULT_D_DIR}"
    GRUB_CFG="${WINUNTU_GRUB_CFG:-$GRUB_CFG}"
    GRUB_FONTS_DIR="${WINUNTU_GRUB_FONTS_DIR:-$GRUB_FONTS_DIR}"
    SHARE_GRUB_DIR="${WINUNTU_SHARE_GRUB_DIR:-$SHARE_GRUB_DIR}"
    UPDATE_GRUB_CMD="${WINUNTU_UPDATE_GRUB_CMD:-$UPDATE_GRUB_CMD}"
    GRUB_SCRIPT_CHECK_CMD="${WINUNTU_GRUB_SCRIPT_CHECK_CMD:-$GRUB_SCRIPT_CHECK_CMD}"
    SKIP_ROOT_CHECK=1
fi

THEME_DIR="${THEME_ROOT}/${THEME_NAME}"
DRY_RUN=0
TIMEOUT_SECONDS=10
BACKUP_DIR=""

usage() {
    cat <<EOF
WINUNTU GRUB Theme Installer (v${VERSION})

Usage:
  sudo bash ./install.sh [OPTIONS]

Options:
  -n, --dry-run            Run all checks and show planned changes without modifying files.
  -t, --timeout SECONDS    Boot countdown in seconds (integer 1-300, default: 10).
  -v, --version            Show script version and exit.
  -h, --help               Show this help message and exit.

Requirements:
  - Ubuntu / Debian-based system using GRUB 2 with update-grub.
  - GRUB graphics mode ${REQUIRED_RESOLUTION} supported (verify via 'videoinfo' in GRUB).
  - Top-level GRUB entry 0: Windows Boot Manager (--class windows).
  - Top-level GRUB entry 1: Ubuntu / GNU/Linux (--class ubuntu or --class gnu-linux).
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
        -t|--timeout)
            (($# >= 2)) || fail "Option $1 requires an integer argument."
            TIMEOUT_SECONDS="$2"
            shift 2
            ;;
        --timeout=*)
            TIMEOUT_SECONDS="${1#*=}"
            shift
            ;;
        -v|--version)
            printf 'WINUNTU installer v%s\n' "$VERSION"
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

if [[ ! "$TIMEOUT_SECONDS" =~ ^[0-9]+$ ]] || ((TIMEOUT_SECONDS < 1 || TIMEOUT_SECONDS > 300)); then
    fail "Invalid --timeout value '${TIMEOUT_SECONDS}'. Must be an integer between 1 and 300."
fi

if ((SKIP_ROOT_CHECK == 0 && DRY_RUN == 0 && EUID != 0)); then
    fail "Root privileges are required. Run: sudo bash ./install.sh"
fi

if ((SKIP_ROOT_CHECK == 0 && DRY_RUN == 1 && EUID != 0)); then
    warn "Running --dry-run without root. If ${GRUB_CFG} is mode 0600, run: sudo bash ./install.sh --dry-run"
fi

check_dependencies() {
    local cmd
    for cmd in python3 "$UPDATE_GRUB_CMD" "$GRUB_SCRIPT_CHECK_CMD"; do
        command -v "$cmd" >/dev/null 2>&1 || fail "Required command not found: ${cmd}"
    done
    info "Required commands verified: python3, ${UPDATE_GRUB_CMD}, ${GRUB_SCRIPT_CHECK_CMD}"
}

validate_assets() {
    local theme_src="${SCRIPT_DIR}/theme"
    [[ -d "$theme_src" ]] || fail "Theme directory not found: ${theme_src}"

    local rel
    for rel in "theme.txt" "background.png" "icons/windows.png" "icons/ubuntu.png" "icons/gnu-linux.png"; do
        [[ -s "${theme_src}/${rel}" ]] || fail "Missing or empty theme asset: ${theme_src}/${rel}"
    done

    python3 - "$theme_src" <<'PYVALIDATE'
import os
import struct
import sys
import zlib
from pathlib import Path

theme_src = Path(sys.argv[1])
theme_txt = (theme_src / "theme.txt").read_text(encoding="utf-8")

required_tokens = [
    'desktop-image: "background.png"',
    'id = "__timeout__"',
    'item_height = 26',
    'item_spacing = -26',
    'width = 1920',
    'height = 1080',
    'icon_width = 1920',
    'icon_height = 1080',
    'item_height = 1080',
]
for token in required_tokens:
    if token not in theme_txt:
        sys.exit(f"theme.txt is missing required directive: {token}")

if theme_txt.count("+ boot_menu {") != 2:
    sys.exit("theme.txt must define exactly 2 boot_menu components.")

def verify_png(path: Path, expected_dims=None):
    data = path.read_bytes()
    if len(data) < 33 or data[:8] != b"\x89PNG\r\n\x1a\n":
        sys.exit(f"Invalid PNG signature: {path}")
    if data[12:16] != b"IHDR":
        sys.exit(f"Missing PNG IHDR chunk: {path}")
    width, height = struct.unpack(">II", data[16:24])
    if expected_dims is not None and (width, height) != expected_dims:
        sys.exit(f"Unexpected dimensions for {path}: {width}x{height} (expected {expected_dims[0]}x{expected_dims[1]})")
    pos = 8
    seen_iend = False
    while pos + 12 <= len(data):
        length, ctype = struct.unpack(">I4s", data[pos:pos + 8])
        end = pos + 8 + length
        if end + 4 > len(data):
            sys.exit(f"Truncated PNG chunk in {path}")
        chunk = data[pos + 8:end]
        stored_crc = struct.unpack(">I", data[end:end + 4])[0]
        calc_crc = zlib.crc32(ctype + chunk) & 0xFFFFFFFF
        if stored_crc != calc_crc:
            sys.exit(f"CRC mismatch in PNG chunk {ctype!r}: {path}")
        if ctype == b"IEND":
            seen_iend = True
            break
        pos = end + 4
    if not seen_iend:
        sys.exit(f"Missing PNG IEND chunk: {path}")

for rel in ("background.png", "icons/windows.png", "icons/ubuntu.png", "icons/gnu-linux.png"):
    verify_png(theme_src / rel, expected_dims=(1920, 1080))

for icon in sorted((theme_src / "icons").glob("*.png")):
    if icon.name not in ("windows.png", "ubuntu.png", "gnu-linux.png"):
        verify_png(icon)
PYVALIDATE

    info "Theme assets and 1920x1080 PNG integrity verified."
}

check_grub_environment() {
    [[ -f "$GRUB_DEFAULT_FILE" ]] || fail "GRUB defaults file not found: ${GRUB_DEFAULT_FILE}"
    [[ -r "$GRUB_DEFAULT_FILE" ]] || fail "Cannot read ${GRUB_DEFAULT_FILE}"
    [[ -f "$GRUB_CFG" ]] || fail "Generated GRUB config not found: ${GRUB_CFG}"
    [[ -r "$GRUB_CFG" ]] || fail "Cannot read ${GRUB_CFG} (run with sudo)."

    if [[ ! -f "${GRUB_FONTS_DIR}/unicode.pf2" && ! -f "${SHARE_GRUB_DIR}/unicode.pf2" ]]; then
        warn "GRUB Unifont (unicode.pf2) was not found in ${GRUB_FONTS_DIR} or ${SHARE_GRUB_DIR}."
        warn "Text labels rely on 'Unifont Regular 16'; verify GRUB fonts are installed."
    fi

    if [[ -d "$GRUB_DEFAULT_D_DIR" ]]; then
        local cfg conflicts
        conflicts=""
        shopt -s nullglob
        for cfg in "${GRUB_DEFAULT_D_DIR}"/*.cfg; do
            local matches
            matches="$(grep -nE '^[[:space:]]*(GRUB_THEME|GRUB_GFXMODE|GRUB_DEFAULT|GRUB_TIMEOUT|GRUB_TIMEOUT_STYLE)=' "$cfg" || true)"
            if [[ -n "$matches" ]]; then
                conflicts+="${cfg}:\n${matches}\n"
            fi
        done
        shopt -u nullglob
        if [[ -n "$conflicts" ]]; then
            warn "Conflicting override(s) found in ${GRUB_DEFAULT_D_DIR}:"
            printf '%b' "$conflicts" >&2
            warn "Files in ${GRUB_DEFAULT_D_DIR} override ${GRUB_DEFAULT_FILE}. Review them before rebooting."
        fi
    fi

    if [[ -L "$THEME_DIR" ]]; then
        fail "Refusing to install into symlinked path: ${THEME_DIR}"
    fi
    if [[ -e "$THEME_DIR" && ! -d "$THEME_DIR" ]]; then
        fail "Existing theme path is not a regular directory: ${THEME_DIR}"
    fi
    if [[ -d "$THEME_DIR" ]]; then
        info "Existing WINUNTU installation detected at ${THEME_DIR} (safe reinstallation mode)."
    fi
}

check_boot_entries() {
    local -a entries=()
    mapfile -t entries < <(grep -E '^menuentry[[:space:]]+' "$GRUB_CFG" || true)

    if ((${#entries[@]} < 2)); then
        printf '\n[STOP] Fewer than 2 top-level GRUB menu entries were detected in %s.\n' "$GRUB_CFG" >&2
        printf 'WINUNTU requires a working Windows + Ubuntu dual-boot GRUB menu.\n' >&2
        printf 'Detected entries (%d):\n' "${#entries[@]}" >&2
        printf '  %s\n' "${entries[@]}" >&2
        fail "Nothing was changed."
    fi

    local first="${entries[0]}"
    local second="${entries[1]}"
    local first_is_win=0
    local second_is_ubuntu=0

    if [[ "$first" == *'--class windows'* && "$first" =~ [Ww]indows ]]; then
        first_is_win=1
    fi
    if [[ ( "$second" == *'--class ubuntu'* || "$second" == *'--class gnu-linux'* ) && "$second" =~ ([Uu]buntu|GNU/Linux) ]]; then
        second_is_ubuntu=1
    fi

    if ((first_is_win == 1 && second_is_ubuntu == 1)); then
        info "Detected compatible top-level GRUB boot entry order:"
        info "  Entry 0 (Windows): $(printf '%s' "$first" | cut -c1-100)"
        info "  Entry 1 (Ubuntu):  $(printf '%s' "$second" | cut -c1-100)"
        return 0
    fi

    printf '\n[STOP] Incompatible top-level GRUB boot entry order or classes.\n' >&2
    printf 'Expected:\n' >&2
    printf '  Entry 0: Windows Boot Manager (containing --class windows)\n' >&2
    printf '  Entry 1: Ubuntu / GNU/Linux   (containing --class ubuntu or --class gnu-linux)\n\n' >&2
    printf 'Detected top-level entries:\n' >&2
    local idx
    for idx in "${!entries[@]}"; do
        printf '  [%d] %s\n' "$idx" "${entries[$idx]}" >&2
    done

    local has_windows=0
    local has_ubuntu=0
    for idx in "${!entries[@]}"; do
        [[ "${entries[$idx]}" == *'--class windows'* ]] && has_windows=1
        [[ "${entries[$idx]}" == *'--class ubuntu'* || "${entries[$idx]}" == *'--class gnu-linux'* ]] && has_ubuntu=1
    done

    if ((has_windows == 1 && has_ubuntu == 1)); then
        cat >&2 <<'GUIDANCE'

Hint: Both Windows and Ubuntu were found, but Ubuntu currently appears before Windows.
By default on Ubuntu, /etc/grub.d/10_linux runs before /etc/grub.d/30_os-prober.
WINUNTU intentionally does NOT reorder /etc/grub.d/ scripts automatically.

See docs/installation.md ("Boot Entry Order Requirements") for safe manual steps
to place Windows Boot Manager as Entry 0 before re-running this installer.
GUIDANCE
    else
        cat >&2 <<'GUIDANCE'

Hint: Ensure os-prober detects Windows (GRUB_DISABLE_OS_PROBER=false in /etc/default/grub
followed by sudo update-grub) and that both Windows and Ubuntu appear as top-level entries.
See docs/troubleshooting.md for details.
GUIDANCE
    fi

    fail "No system files were modified."
}

plan_grub_default_update() {
    local target_file="$1"
    local mode="$2" # "preview" or "apply"
    local theme_txt_path="${THEME_DIR}/theme.txt"

    python3 - "$target_file" "$mode" "$theme_txt_path" "$REQUIRED_RESOLUTION" "$TIMEOUT_SECONDS" <<'PYUPDATE'
import difflib
import os
import stat
import sys
import tempfile
from pathlib import Path

grub_file = Path(sys.argv[1])
mode = sys.argv[2]
theme_txt_path = sys.argv[3]
gfxmode = sys.argv[4]
timeout_sec = sys.argv[5]

updates = {
    "GRUB_DEFAULT": "0",
    "GRUB_TIMEOUT_STYLE": "menu",
    "GRUB_TIMEOUT": str(timeout_sec),
    "GRUB_THEME": f'"{theme_txt_path}"',
    "GRUB_GFXMODE": f'"{gfxmode}"',
}

original_text = grub_file.read_text(encoding="utf-8")
lines = original_text.splitlines(keepends=True)
if lines and not lines[-1].endswith("\n"):
    lines[-1] += "\n"

for key, val in updates.items():
    matches = [i for i, line in enumerate(lines) if line.startswith(key + "=")]
    if matches:
        lines[matches[0]] = f"{key}={val}\n"
        for i in reversed(matches[1:]):
            del lines[i]
    else:
        lines.append(f"{key}={val}\n")

new_text = "".join(lines)

if mode == "preview":
    diff = list(difflib.unified_diff(
        original_text.splitlines(keepends=True),
        new_text.splitlines(keepends=True),
        fromfile=f"{grub_file} (current)",
        tofile=f"{grub_file} (planned)",
    ))
    if diff:
        sys.stdout.writelines(diff)
    else:
        print("(No changes required in GRUB defaults; settings already match.)")
elif mode == "apply":
    st_mode = stat.S_IMODE(grub_file.stat().st_mode)
    fd, tmp_path = tempfile.mkstemp(prefix=".winuntu-grub-", dir=str(grub_file.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(new_text)
        os.chmod(tmp_path, st_mode)
        os.replace(tmp_path, grub_file)
    finally:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)
else:
    sys.exit(f"Invalid update mode: {mode}")
PYUPDATE
}

rollback() {
    local exit_code=$?
    trap - ERR INT TERM
    warn "Installation failed or was interrupted (exit code ${exit_code}). Rolling back..."
    if [[ -n "$BACKUP_DIR" && -d "$BACKUP_DIR" ]]; then
        if [[ -f "${BACKUP_DIR}/grub-default" ]]; then
            cp -a -- "${BACKUP_DIR}/grub-default" "$GRUB_DEFAULT_FILE" || warn "Failed to restore ${GRUB_DEFAULT_FILE}"
        fi
        if [[ -f "${BACKUP_DIR}/grub.cfg" ]]; then
            cp -a -- "${BACKUP_DIR}/grub.cfg" "$GRUB_CFG" || warn "Failed to restore ${GRUB_CFG}"
        fi
        if [[ -d "${BACKUP_DIR}/previous-theme" ]]; then
            rm -rf -- "$THEME_DIR"
            cp -a -- "${BACKUP_DIR}/previous-theme" "$THEME_DIR" || warn "Failed to restore previous theme"
        else
            rm -rf -- "$THEME_DIR"
        fi
        warn "Rollback complete. Backup preserved at: ${BACKUP_DIR}"
    fi
    exit "$exit_code"
}

check_dependencies
validate_assets
check_grub_environment
check_boot_entries

printf '\n=== Planned GRUB Configuration Diff ===\n'
plan_grub_default_update "$GRUB_DEFAULT_FILE" "preview"
printf '=======================================\n\n'

cat <<SUMMARY
WINUNTU v${VERSION} — Installation Summary (${REQUIRED_RESOLUTION} ONLY)

  Theme destination : ${THEME_DIR}
  GRUB defaults     : ${GRUB_DEFAULT_FILE}
  GRUB config       : ${GRUB_CFG}
  Backup directory  : ${BACKUP_ROOT}/backup-<timestamp>
  Default entry     : 0 (Windows Boot Manager)
  Timeout           : ${TIMEOUT_SECONDS} seconds (GRUB_TIMEOUT_STYLE=menu)
  Graphics mode     : ${REQUIRED_RESOLUTION}

Not modified:
  - grub-install, EFI System Partition, UEFI NVRAM / boot order, /etc/grub.d/

Before proceeding, verify GRUB supports ${REQUIRED_RESOLUTION} on your display:
  At the GRUB menu press 'c' -> run 'videoinfo' -> press 'Esc'.
SUMMARY

if ((DRY_RUN == 1)); then
    printf '\n[DRY-RUN] All validation checks passed. No files were modified.\n'
    exit 0
fi

printf '\n'
read -r -p "Type YES to apply these changes (anything else cancels): " reply
if [[ "$reply" != "YES" ]]; then
    info "Installation cancelled. No changes were made."
    exit 0
fi

mkdir -p "$BACKUP_ROOT" "$THEME_ROOT"
chmod 0700 "$BACKUP_ROOT"
timestamp="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$(mktemp -d "${BACKUP_ROOT}/backup-${timestamp}-XXXXXXXX")"

cp -a -- "$GRUB_DEFAULT_FILE" "${BACKUP_DIR}/grub-default"
cp -a -- "$GRUB_CFG" "${BACKUP_DIR}/grub.cfg"
cat > "${BACKUP_DIR}/metadata.txt" <<META
version=${VERSION}
timestamp=${timestamp}
theme_dir=${THEME_DIR}
grub_default=${GRUB_DEFAULT_FILE}
grub_cfg=${GRUB_CFG}
META

if [[ -d "$THEME_DIR" ]]; then
    cp -a -- "$THEME_DIR" "${BACKUP_DIR}/previous-theme"
fi

trap rollback ERR
trap 'false' INT TERM

# Cleanly stage and install theme assets (safe for reinstallation).
rm -rf -- "$THEME_DIR"
mkdir -p "${THEME_DIR}/icons"
chmod 0755 "$THEME_DIR" "${THEME_DIR}/icons"
cp -- "${SCRIPT_DIR}/theme/theme.txt" "${THEME_DIR}/theme.txt"
cp -- "${SCRIPT_DIR}/theme/background.png" "${THEME_DIR}/background.png"
cp -- "${SCRIPT_DIR}/theme/icons/"*.png "${THEME_DIR}/icons/"
chmod 0644 "${THEME_DIR}/theme.txt" "${THEME_DIR}/background.png" "${THEME_DIR}/icons/"*.png

plan_grub_default_update "$GRUB_DEFAULT_FILE" "apply"

info "Running ${UPDATE_GRUB_CMD}..."
"$UPDATE_GRUB_CMD"

info "Validating generated ${GRUB_CFG} with ${GRUB_SCRIPT_CHECK_CMD}..."
"$GRUB_SCRIPT_CHECK_CMD" "$GRUB_CFG"

info "Re-verifying top-level GRUB entries after regeneration..."
if ! check_boot_entries; then
    warn "Top-level boot entry order changed after ${UPDATE_GRUB_CMD}."
    false
fi

if [[ ! -f "${BACKUP_ROOT}/first-original-backup" ]]; then
    printf '%s\n' "$BACKUP_DIR" > "${BACKUP_ROOT}/first-original-backup"
fi
printf '%s\n' "$BACKUP_DIR" > "${BACKUP_ROOT}/last-successful-backup"

trap - ERR INT TERM

cat <<DONE

[OK] WINUNTU v${VERSION} installed successfully.
  Theme path : ${THEME_DIR}
  Backup     : ${BACKUP_DIR}

No grub-install, efibootmgr, or /etc/grub.d/ changes were performed.
Reboot when ready to test the theme. To revert, run: sudo bash ./restore.sh
DONE
