# WINUNTU Installation Guide

This guide walks through verifying prerequisites, checking your GRUB boot entry
order, installing WINUNTU safely, and reverting if needed.

## 1. Verify GRUB `1920x1080` Video Mode

Your operating system's desktop resolution does **not** guarantee that your
UEFI/BIOS GOP driver exposes `1920x1080` to GRUB.

1. Reboot your computer and wait for the GRUB menu.
2. Press `c` to open the GRUB command line.
3. Run:
   ```text
   videoinfo
   ```
4. Look for an entry listing `1920x1080` (for example `1920x1080x32`).
5. Press `Esc` to return to the menu and boot Ubuntu normally.

If `1920x1080` is not listed, **do not install WINUNTU v1.0.0**.

## 2. Check Dependencies

Make sure `python3`, GRUB utilities, and `os-prober` are installed:

```bash
sudo apt update
sudo apt install -y python3 grub2-common os-prober
```

Confirm GRUB's default Unifont file exists:

```bash
ls -l /boot/grub/fonts/unicode.pf2 /usr/share/grub/unicode.pf2
```

At least one of those files should exist so `"Unifont Regular 16"` renders text
and countdown labels cleanly.

## 3. Boot Entry Order Requirements

WINUNTU v1.0.0 requires the first two **top-level** `menuentry` lines in
`/boot/grub/grub.cfg` to be:

1. **Entry `0`**: Windows Boot Manager containing `--class windows`
2. **Entry `1`**: Ubuntu / GNU/Linux containing `--class ubuntu` or `--class gnu-linux`

Inspect your current top-level entries safely (read-only):

```bash
sudo grep -E '^menuentry[[:space:]]+' /boot/grub/grub.cfg | nl -v 0
```

### If Windows Is Missing from GRUB

1. Edit `/etc/default/grub` and make sure `GRUB_DISABLE_OS_PROBER=false` is
   uncommented.
2. Run `sudo update-grub`.
3. Re-check the output of the `grep` command above.

### If Ubuntu Appears Before Windows (Default Ubuntu Layout)

By default on Ubuntu, `/etc/grub.d/10_linux` runs before
`/etc/grub.d/30_os-prober`, so Ubuntu is Entry `0` and Windows is Entry `2` or
higher.

WINUNTU's installer intentionally **does not** modify `/etc/grub.d/`
automatically. If you want Windows as Entry `0` and Ubuntu as Entry `1`, an
experienced user can manually adjust script ordering (for example, copying or
moving `30_os-prober` to run before `10_linux` such as `09_os-prober`, then
running `sudo update-grub` and verifying with `grep -E '^menuentry[[:space:]]+' /boot/grub/grub.cfg`).

> **Caution:** Manually modifying `/etc/grub.d/` affects system package files
> and may prompt `dpkg` configuration notices during future GRUB upgrades.
> Always back up `/etc/grub.d/` and keep an Ubuntu live USB available before
> making manual changes.

## 4. Check `/etc/default/grub.d/` Overrides

Files under `/etc/default/grub.d/*.cfg` are sourced *after* `/etc/default/grub`
and can override `GRUB_THEME`, `GRUB_GFXMODE`, `GRUB_DEFAULT`, or
`GRUB_TIMEOUT`.

`install.sh` automatically checks `/etc/default/grub.d/*.cfg` and warns if any
conflicting overrides are present.

## 5. Run Dry-Run Validation

From inside the WINUNTU directory:

```bash
sudo bash ./install.sh --dry-run
```

This checks dependencies, validates every PNG asset and `theme.txt`, verifies
your boot entry order, and prints the exact unified diff planned for
`/etc/default/grub` without modifying any file.

## 6. Install WINUNTU

```bash
sudo bash ./install.sh
```

To customize the auto-boot countdown (default is 10 seconds):

```bash
sudo bash ./install.sh --timeout 15
```

Review the summary and type `YES` when prompted.

What `install.sh` changes:

1. Creates a root-only backup under `/var/backups/winuntu/backup-<timestamp>/`.
2. Installs theme files into `/boot/grub/themes/WINUNTU/`.
3. Updates `GRUB_DEFAULT`, `GRUB_TIMEOUT_STYLE`, `GRUB_TIMEOUT`, `GRUB_THEME`,
   and `GRUB_GFXMODE` in `/etc/default/grub` while preserving all other lines.
4. Runs `update-grub`, checks syntax with `grub-script-check`, and re-verifies
   that top-level Windows and Ubuntu entries remained intact.

If any step fails, `install.sh` automatically rolls back `/etc/default/grub`,
`/boot/grub/grub.cfg`, and `/boot/grub/themes/WINUNTU/`.

## 7. Reinstallation, Restoration, and Uninstallation

- **Safe reinstallation**: Re-running `sudo bash ./install.sh` cleanly backs up
  the existing theme and reinstalls fresh assets while preserving
  `first-original-backup`.
- **Restore previous config**: `sudo bash ./restore.sh` (or `--original` to jump
  all the way back to your pre-WINUNTU GRUB config).
- **Uninstall completely**: `sudo bash ./uninstall.sh` (add `--dry-run` first to
  preview).
