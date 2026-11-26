# WINUNTU v1.0.0 Release Notes

**WINUNTU** (**WIN**dows + Ub**UNTU**) v1.0.0 is the initial public release of
the cyberpunk-inspired fullscreen GRUB 2 theme for Windows and Ubuntu dual-boot
systems.

## Highlights

- **1920×1080 Fullscreen Dual-Boot Theme**:
  - Blue neon Windows highlight on the left (`icons/windows.png`).
  - Orange neon Ubuntu highlight on the right (`icons/ubuntu.png`, `icons/gnu-linux.png`).
  - Static dual-lit cyberpunk fallback background (`background.png`).
  - Transparent 1×1 placeholder icons for auxiliary entries (UEFI firmware, recovery, memtest).
- **Minimalist Two-Menu GRUB Layout**:
  - Compact single-line bottom `boot_menu` displaying only the active entry title.
  - Centered `Booting in %d seconds` countdown label (`id = "__timeout__"`).
  - Fullscreen 1920×1080 `boot_menu` driving dynamic OS artwork switching.
- **Conservative Management Scripts**:
  - `install.sh` with `--dry-run`, `--timeout`, PNG integrity verification, `/etc/default/grub.d/` override warnings, strict boot-entry order validation, timestamped backups, safe reinstallation, and automatic rollback.
  - `restore.sh` with `--dry-run`, `--list`, `--backup`, and `--original`.
  - `uninstall.sh` with `--dry-run`, `--keep-theme-files`, and `--purge-backups`.
- **Automated Non-Destructive Testing & CI**:
  - `tests/verify_project.py` (PNG/CRC/resolution/theme/docs/privacy validation).
  - `tests/test_scripts_isolated.sh` (isolated end-to-end tests for install, reinstall, reject, rollback, restore, and uninstall).
  - GitHub Actions workflow (`.github/workflows/verify.yml`).

## Important Limitations & Testing Scope

- **1920×1080 only** in v1.0.0. Always verify `1920x1080` in GRUB `videoinfo` before installing.
- Requires Windows Boot Manager as top-level GRUB entry `0` (`--class windows`) and Ubuntu / GNU/Linux as entry `1` (`--class ubuntu` or `--class gnu-linux`).
- Hardware testing to date covers the author's Ubuntu 26.04.1 LTS / GRUB 2.14 laptop (verified live `grub.cfg`: `set default="0"`, `set timeout=10`, `set gfxmode=1920x1080`, Entry `0` Windows Boot Manager `--class windows`, Entry `1` GNU/Linux `--class gnu-linux`); management scripts have been verified via static checks, ShellCheck v0.11.0, and isolated temporary-directory tests.
- **Licensing & artwork note**: Code, scripts, `theme.txt`, and documentation are licensed under the **MIT License**. The three base raster illustrations were AI-generated using OpenAI ChatGPT for WINUNTU in October 2026 ([OpenAI EU Terms of Use](https://openai.com/policies/eu-terms-of-use/)) and are **excluded** from the MIT License. Third-party trademarks (Microsoft/Windows, Canonical/Ubuntu, OffSec/Kali) remain strictly separate from AI-generated artwork—AI generation does not grant permission to use third-party marks. WINUNTU is an independent, unofficial, non-commercial community project with no affiliation with or endorsement by Microsoft, Canonical, OffSec, or OpenAI; see `NOTICE.md`.
