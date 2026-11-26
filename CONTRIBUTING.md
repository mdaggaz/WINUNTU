# Contributing to WINUNTU

Thank you for your interest in improving **WINUNTU**! Because GRUB themes touch
boot configuration, contributions prioritize **safety, clarity, and honest
hardware reporting**.

## How You Can Help

- **Hardware and GRUB compatibility reports**: Share your distribution version,
  `grub-install --version`, UEFI/BIOS mode, supported `videoinfo` modes, and
  whether the two-menu layout renders cleanly.
- **Additional resolutions**: Submit scaled 1280x720, 2560x1440, 2560x1600, or
  3840x2160 variants only after testing them on real hardware or a documented
  virtualized GRUB environment.
- **Documentation and troubleshooting**: Improve installation steps, boot-entry
  guidance, or edge-case recovery instructions.
- **Script reliability**: Improve safety checks, error messages, and isolated
  test coverage.

## Safety Rules for Contributions

Pull requests **must not**:

- Run `grub-install`, `efibootmgr`, or modify EFI System Partitions or firmware
  NVRAM.
- Automatically rename, reorder, or rewrite system scripts under `/etc/grub.d/`.
- Bypass explicit user confirmation when modifying `/etc/default/grub` or
  `/boot/grub/grub.cfg`.
- Hardcode personal usernames, home directories, disk paths, or partition UUIDs.
- Bundle third-party artwork, fonts, or code without verifying and documenting
  redistribution rights in `NOTICE.md`.

## Local Verification Before Opening a PR

Run the non-destructive test suite from the repository root:

```bash
bash -n install.sh uninstall.sh restore.sh tests/test_scripts_isolated.sh
python3 tests/verify_project.py
bash tests/test_scripts_isolated.sh
```

If `shellcheck` is installed:

```bash
shellcheck install.sh uninstall.sh restore.sh tests/test_scripts_isolated.sh
```

> **Note:** Passing static and isolated tests verifies script syntax, asset
> integrity, and isolated backup/restore logic. It does **not** prove
> compatibility with every UEFI/BIOS graphics implementation. Always state
> clearly in your PR what was tested on real hardware versus static/isolated
> checks only.

## Privacy Reminder

Before sharing logs, `grub.cfg` snippets, or screenshots in issues or pull
requests, remove any personal usernames, disk UUIDs, serial numbers, or local
hostnames.
