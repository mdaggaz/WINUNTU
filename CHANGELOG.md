# Changelog

All notable changes to **WINUNTU** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and
this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-11-26

### Added

- Standalone **1920x1080** cyberpunk fullscreen GRUB 2 theme (`theme/theme.txt`,
  `theme/background.png`, and class-mapped `theme/icons/*.png` assets).
- Tested two-`boot_menu` layout:
  - Single-line bottom selection menu (`item_height = 26`, `item_spacing = -26`)
    showing only the active GRUB entry title.
  - Centered bottom timeout countdown (`id = "__timeout__"`,
    `"Booting in %d seconds"`).
  - Fullscreen 1920x1080 OS icon switcher highlighting Windows (blue neon, left)
    or Ubuntu (orange neon, right).
- Conservative, guarded management scripts:
  - `install.sh` with `--dry-run`, asset integrity checks, `/etc/default/grub.d/`
    override checks, strict Windows-first / Ubuntu-second boot entry verification,
    explicit `YES` confirmation, timestamped backups, safe reinstallation, and
    automatic rollback on error.
  - `restore.sh` with `--dry-run`, `--list`, `--backup`, and `--original` modes
    to restore pre-install GRUB configuration safely.
  - `uninstall.sh` with `--dry-run`, `--keep-theme-files`, and `--purge-backups`
    options to disable and remove WINUNTU cleanly.
- Complete documentation (`README.md`, `docs/installation.md`,
  `docs/troubleshooting.md`, `NOTICE.md`, `CONTRIBUTING.md`, `SECURITY.md`).
- Automated non-destructive verification suite (`tests/verify_project.py`,
  `tests/test_scripts_isolated.sh`) and GitHub Actions CI workflow
  (`.github/workflows/verify.yml`).

### Limitations

- Supports **1920x1080 only** in v1.0.0.
- Real-hardware validation has been performed only on the author's Ubuntu
  dual-boot machine (Ubuntu 26.04.1 LTS, GRUB 2.14, 1920x1080 GOP mode, Windows
  Boot Manager as entry 0 and Ubuntu as entry 1).
