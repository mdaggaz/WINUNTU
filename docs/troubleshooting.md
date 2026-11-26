# WINUNTU Troubleshooting Guide

## Installer Stops with `[STOP] Incompatible top-level GRUB boot entry order`

`install.sh` refuses to modify your system unless:

- Entry `0` is Windows (`--class windows`)
- Entry `1` is Ubuntu / GNU/Linux (`--class ubuntu` or `--class gnu-linux`)

Inspect your current top-level menu entries:

```bash
sudo grep -E '^menuentry[[:space:]]+' /boot/grub/grub.cfg | nl -v 0
```

- If Windows is not listed at all, enable `os-prober` by setting
  `GRUB_DISABLE_OS_PROBER=false` in `/etc/default/grub` and running
  `sudo update-grub`.
- If Ubuntu is Entry `0` and Windows is lower in the list, see
  [`docs/installation.md`](installation.md#boot-entry-order-requirements).

## Theme Does Not Appear on Reboot

1. Confirm `/etc/default/grub` contains:
   ```text
   GRUB_THEME="/boot/grub/themes/WINUNTU/theme.txt"
   GRUB_GFXMODE="1920x1080"
   GRUB_TIMEOUT_STYLE=menu
   ```
2. Check `/etc/default/grub.d/*.cfg` for any file overriding `GRUB_THEME`,
   `GRUB_GFXMODE`, `GRUB_TIMEOUT`, or `GRUB_TIMEOUT_STYLE`.
3. Confirm `GRUB_TERMINAL=console` is **not** uncommented in `/etc/default/grub`
   (graphical themes require `gfxterm`, not `console`).
4. Run `sudo update-grub` and check for warnings.

## Screen Is Cropped, Zoomed, or Misaligned

Your firmware likely did not activate `1920x1080` in GRUB.

1. At the GRUB menu, press `c`, run `videoinfo`, and check whether `1920x1080`
   is supported.
2. If `1920x1080` is unavailable, boot into Ubuntu and revert immediately:
   ```bash
   sudo bash ./restore.sh
   ```

## Background Shows Both Sides Lit Instead of Switching Neon Highlights

The fullscreen swap relies on GRUB matching each menu entry's `--class` flag to
a PNG filename in `/boot/grub/themes/WINUNTU/icons/`:

- `--class windows` -> `icons/windows.png`
- `--class ubuntu` -> `icons/ubuntu.png`
- `--class gnu-linux` -> `icons/gnu-linux.png`

Check the exact classes generated in `/boot/grub/grub.cfg`:

```bash
sudo grep -E '^menuentry[[:space:]]+' /boot/grub/grub.cfg
```

If your Windows or Linux entry uses a different `--class` name (for example on a
custom spin or non-Ubuntu distro), GRUB will fall back to `background.png`.

## Text or Countdown Label Is Missing or Garbled

`theme/theme.txt` uses `"Unifont Regular 16"`, provided by GRUB's default
`unicode.pf2` font.

1. Verify `/boot/grub/fonts/unicode.pf2` exists.
2. If missing, copy it from `/usr/share/grub/unicode.pf2` (or reinstall
   `grub-common`) and run `sudo update-grub`.
3. Note that pressing any key in GRUB stops the auto-boot timer and hides the
   `Booting in N seconds` label—that is normal GRUB behavior.

## Emergency Recovery If GRUB Is Unreadable

Because WINUNTU never alters UEFI firmware boot entries or disk partitions:

1. **Firmware Boot Menu**: Reboot and press your laptop/motherboard's one-time
   boot key (commonly `F12`, `F11`, `F8`, `F2`, or `Esc`) to select **Ubuntu**
   or **Windows Boot Manager** directly.
2. **Blind Boot in GRUB**: Press `Enter` immediately to boot Entry `0`
   (Windows), or press `Down` once then `Enter` to boot Entry `1` (Ubuntu).
3. **Ubuntu Live USB**:
   - Boot an Ubuntu live USB, mount your Ubuntu root partition (and `/boot` if
     separate), and inspect `/var/backups/winuntu/`.
   - Copy the backed-up `grub-default` back to `/etc/default/grub` (and
     optionally `grub.cfg` to `/boot/grub/grub.cfg`), or `chroot` and run
     `update-grub`.
