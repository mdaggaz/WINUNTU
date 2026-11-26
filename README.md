# WINUNTU

[![Release](https://img.shields.io/badge/release-v1.0.0-00d4ff?style=flat-square)](CHANGELOG.md)
[![Resolution](https://img.shields.io/badge/resolution-1920x1080_only-ff6b00?style=flat-square)](#supported-resolution)
[![Bootloader](https://img.shields.io/badge/bootloader-GRUB_2-4c566a?style=flat-square)](#system-requirements)
[![Code License](https://img.shields.io/badge/code_license-MIT-2ea44f?style=flat-square)](LICENSE)
[![Artwork](https://img.shields.io/badge/artwork-excluded_from_MIT-d97706?style=flat-square)](NOTICE.md)

**WINUNTU** (**WIN**dows + Ub**UNTU**) is a cyberpunk-inspired fullscreen **GRUB 2** theme for Windows and Ubuntu dual-boot systems.

Windows glows in **blue neon on the left** and Ubuntu glows in **orange neon on the right**. Pressing the **Up** and **Down** arrow keys dynamically switches the highlighted operating system across the full 1920×1080 screen while displaying only the currently selected entry name and a centered countdown at the bottom—without replacing GRUB or installing any third-party boot manager.

---

## Previews (Artwork States)

> **Note:** The images below are **artwork state previews** generated directly from the theme's visual assets (`theme/icons/windows.png`, `theme/icons/ubuntu.png`, and `theme/background.png`). They illustrate the intended visual states and are **not** hardware photos guaranteeing compatibility on every display or UEFI firmware.

| Windows Selected (Default — Entry 0) | Ubuntu Selected (Entry 1) |
| :---: | :---: |
| ![WINUNTU artwork preview — Windows selected in blue neon](docs/screenshots/windows-selected.jpg) | ![WINUNTU artwork preview — Ubuntu selected in orange neon](docs/screenshots/ubuntu-selected.jpg) |

<details>
<summary>Static fallback background (both sides illuminated)</summary>

![WINUNTU artwork preview — static fallback background](docs/screenshots/background-preview.jpg)

</details>

---

## Features

- **Dynamic fullscreen neon selection**: Selecting Windows illuminates the blue neon Windows emblem and dims Ubuntu; selecting Ubuntu illuminates the orange neon Ubuntu emblem and dims Windows.
- **Minimalist single-line entry indicator**: Only the currently highlighted GRUB menu entry title appears near the bottom of the screen.
- **Centered automatic countdown**: Displays `Booting in N seconds` centered along the bottom edge (defaults to **10 seconds** booting Windows).
- **Pure GRUB 2 theme**: Requires no alternative boot manager (no rEFInd, no custom EFI binaries).
- **Conservative, guarded scripts**:
  - `install.sh` validates theme assets, PNG integrity, GRUB overrides, and boot entry order before modifying anything, creates timestamped backups, supports `--dry-run`, and rolls back automatically on failure.
  - `restore.sh` restores pre-install `/etc/default/grub` settings and regenerates `/boot/grub/grub.cfg` with current kernels.
  - `uninstall.sh` cleanly disables and removes WINUNTU while preserving unrelated GRUB configuration.
- **Zero firmware or partition risk**: None of the scripts run `grub-install`, modify EFI System Partitions, edit UEFI NVRAM (`efibootmgr`), or reorder `/etc/grub.d/`.

---

## Supported Resolution

- **v1.0.0 supports `1920x1080` only.**

The fullscreen icons and widget coordinates in [`theme/theme.txt`](theme/theme.txt) are calibrated specifically for 1920×1080. Other resolutions (1280×720, 2560×1440, 2560×1600, 3840×2160) are intentionally excluded from v1.0.0 until validated on real hardware.

---

## How the Fullscreen GRUB Technique Works

GRUB 2 themes normally render a vertical text list with small icons beside each entry. WINUNTU uses a two-`boot_menu` technique in [`theme/theme.txt`](theme/theme.txt) inspired by the WinTux project:

1. **Fullscreen `boot_menu` (`1920×1080`)**: Sets `icon_width = 1920`, `icon_height = 1080`, `item_height = 1080`, and `item_icon_space = -1`. When GRUB highlights an entry with `--class windows`, it draws `theme/icons/windows.png` across the full screen. When highlighting `--class ubuntu` or `--class gnu-linux`, it draws `theme/icons/ubuntu.png` / `theme/icons/gnu-linux.png`. Other entries (recovery, memtest, UEFI settings) use 1×1 transparent placeholder icons so the static `background.png` remains visible.
2. **Single-line bottom `boot_menu`**: A compact menu (`left = "40%"`, `top = "94%-76"`, `height = 26`, `item_height = 26`, `item_spacing = -26`) overlaps the bottom area so only the currently selected entry's text label is visible.
3. **Centered countdown `label`**: Uses GRUB's built-in `id = "__timeout__"` (`text = "Booting in %d seconds"`, `top = "94%"`, `align = "center"`) to render the live countdown until a key is pressed.

---

## System Requirements

- **Operating System**: Ubuntu (or Debian-based distribution using `update-grub`) with **GRUB 2**.
- **Dual-Boot Setup**: Working Windows + Ubuntu dual-boot entries already detected in `/boot/grub/grub.cfg`.
- **Boot Entry Order**:
  - Top-level entry `0`: Windows Boot Manager with GRUB class `--class windows`.
  - Top-level entry `1`: Ubuntu / GNU/Linux with GRUB class `--class ubuntu` or `--class gnu-linux`.
- **Firmware Video Mode**: GRUB `videoinfo` must explicitly support `1920x1080` on your display.
- **GRUB Font**: Standard GRUB Unifont (`/boot/grub/fonts/unicode.pf2` or `/usr/share/grub/unicode.pf2`, matching `"Unifont Regular 16"`).
- **Tools**: `bash`, `python3`, `update-grub`, `grub-script-check`, and `sudo` privileges.
- **Recovery Media (Recommended)**: Keep a working Ubuntu live USB handy whenever making bootloader changes.

---

## Compatibility & Testing Scope

To be completely transparent about what has and has not been verified:

| Verification Area | Status | Details |
| :--- | :--- | :--- |
| **Real-hardware GRUB rendering** | **Tested on 1 system** | Verified on the author's laptop running **Ubuntu 26.04.1 LTS**, **GRUB 2.14**, UEFI GOP `1920x1080`, `set default="0"`, `set timeout=10`, with Windows Boot Manager (`--class windows`) as entry `0` (`09_os-prober`) and GNU/Linux / Ubuntu (`--class gnu-linux`) as entry `1` (`10_linux`). |
| **Static asset & config checks** | **Automated** | Verified PNG signatures, CRCs, 1920×1080 dimensions, `theme.txt` directives, relative asset paths, and documentation consistency via [`tests/verify_project.py`](tests/verify_project.py). |
| **Installer / restore / uninstall scripts** | **Isolated tests only** | Verified syntax (`bash -n`), dry-run mode, installation, reinstallation, boot-order rejection, rollback, restoration, and uninstallation in isolated temporary directories via [`tests/test_scripts_isolated.sh`](tests/test_scripts_isolated.sh). **Not yet tested across diverse third-party hardware.** |
| **Other Ubuntu versions / distros / resolutions** | **Untested** | May require adjustments to `grub.cfg` generation, font paths, or `theme.txt` coordinates. |

---

## Prerequisites & Dependency Installation

1. **Verify GRUB supports `1920x1080` on your hardware**:
   - Reboot to your current GRUB menu.
   - Press `c` to open the GRUB command line.
   - Type `videoinfo` and press `Enter`.
   - Confirm `1920x1080` appears in the list of supported modes. Press `Esc` to return.
   - If `1920x1080` is not listed, **do not install v1.0.0**.

2. **Ensure required packages are installed on Ubuntu**:

   ```bash
   sudo apt update
   sudo apt install -y python3 grub2-common os-prober
   ```

---

## Installation

For detailed walkthroughs and manual boot-order guidance, see [`docs/installation.md`](docs/installation.md).

1. **Clone the repository** (or download and extract the release ZIP):

   ```bash
   git clone https://github.com/mdaggaz/WINUNTU.git
   cd WINUNTU
   ```

2. **Run a dry-run check first** (makes zero changes to your system):

   ```bash
   sudo bash ./install.sh --dry-run
   ```

   Review the detected top-level boot entries and the planned diff to `/etc/default/grub`.

3. **Install WINUNTU**:

   ```bash
   sudo bash ./install.sh
   ```

   When prompted, review the summary (theme path `/boot/grub/themes/WINUNTU`, `GRUB_DEFAULT=0`, `GRUB_TIMEOUT=10`, `GRUB_GFXMODE="1920x1080"`) and type `YES` to confirm.

4. **Reboot to see WINUNTU**:

   ```bash
   sudo reboot
   ```

> **If `install.sh` prints `[STOP]`**: No files were modified. Check the Boot Entry Order section below or [`docs/troubleshooting.md`](docs/troubleshooting.md).

---

## Boot Entry Order Requirements

WINUNTU v1.0.0 requires the first two **top-level** entries in `/boot/grub/grub.cfg` to be:

- **Entry `0`**: Windows Boot Manager (`--class windows`) — default entry
- **Entry `1`**: Ubuntu / GNU/Linux (`--class ubuntu` or `--class gnu-linux`)

On a stock Ubuntu dual-boot installation, `/etc/grub.d/10_linux` runs before `/etc/grub.d/30_os-prober`, placing Ubuntu at entry `0` and Windows further down. **WINUNTU's installer intentionally refuses to reorder `/etc/grub.d/` scripts automatically.**

### How to Manually Configure Windows as the First GRUB Entry

1. **Inspect your current top-level GRUB entries (read-only)**:

   ```bash
   sudo grep -E '^menuentry[[:space:]]+' /boot/grub/grub.cfg | nl -v 0
   ```

2. **If Windows is not listed at all**, make sure `os-prober` is enabled:
   - Edit `/etc/default/grub` and uncomment or add `GRUB_DISABLE_OS_PROBER=false`.
   - Run `sudo update-grub` and re-run the inspection command in Step 1.

3. **If Ubuntu is Entry `0` and Windows appears lower**, manually move the `os-prober` script ahead of `10_linux` (after backing up `/etc/grub.d/`):

   ```bash
   sudo cp -a /etc/grub.d /etc/grub.d.backup
   sudo mv /etc/grub.d/30_os-prober /etc/grub.d/09_os-prober
   sudo update-grub
   ```

4. **Verify the new order** before running `install.sh`:

   ```bash
   sudo grep -E '^menuentry[[:space:]]+' /boot/grub/grub.cfg | nl -v 0
   ```

   Confirm Entry `0` is Windows Boot Manager (`--class windows`) and Entry `1` is Ubuntu (`--class ubuntu` / `--class gnu-linux`).

> **Caution:** Renaming `/etc/grub.d/30_os-prober` modifies a package-managed script path and may trigger `dpkg` prompts during future GRUB upgrades (or recreate `30_os-prober`, which would cause duplicate Windows entries until cleaned up). Keep an Ubuntu live USB handy and see [`docs/installation.md`](docs/installation.md#3-boot-entry-order-requirements) for full details.

---

## Configuration Options

- **Custom countdown timeout during install**:

  ```bash
  sudo bash ./install.sh --timeout 15
  ```

- **Adjusting theme layout or text after install**:
  Edit `/boot/grub/themes/WINUNTU/theme.txt`. Changes to `theme.txt` take effect on the next reboot without re-running `update-grub`.
- **Changing `/etc/default/grub` settings**:
  Edit `/etc/default/grub` and then run `sudo update-grub`.

---

## Keyboard Controls

| Key | Action |
| :--- | :--- |
| `↑` / `↓` | Switch between Windows, Ubuntu, and any additional GRUB entries (cancels countdown) |
| `Enter` | Boot the currently selected operating system |
| `e` | Edit the selected GRUB boot entry parameters for this boot |
| `c` | Open the GRUB command-line console (useful for `videoinfo`) |
| `Esc` | Return from submenus, editor, or command-line console |

---

## Backup and Restoration

Every installation automatically saves a root-only (`0700`) timestamped backup of `/etc/default/grub`, `/boot/grub/grub.cfg`, and any previous WINUNTU theme directory under `/var/backups/winuntu/`.

- **List available backups**:

  ```bash
  sudo bash ./restore.sh --list
  ```

- **Preview restoration (no changes)**:

  ```bash
  sudo bash ./restore.sh --dry-run
  ```

- **Restore the latest pre-install backup**:

  ```bash
  sudo bash ./restore.sh
  ```

- **Restore the very first pre-WINUNTU backup** (useful after multiple reinstalls):

  ```bash
  sudo bash ./restore.sh --original
  ```

---

## Uninstallation

- **Preview uninstallation (no changes)**:

  ```bash
  sudo bash ./uninstall.sh --dry-run
  ```

- **Disable WINUNTU and remove `/boot/grub/themes/WINUNTU/`**:

  ```bash
  sudo bash ./uninstall.sh
  ```

Optional flags:

- `--keep-theme-files`: Removes `GRUB_THEME` from `/etc/default/grub` without deleting `/boot/grub/themes/WINUNTU/`.
- `--purge-backups`: Also removes `/var/backups/winuntu/` after a successful uninstall.

> **Tip:** `uninstall.sh` removes only the `GRUB_THEME` line pointing to WINUNTU so your other GRUB settings remain intact. If you also want to revert `GRUB_DEFAULT`, `GRUB_TIMEOUT`, and `GRUB_GFXMODE` to their exact pre-WINUNTU values, run `sudo bash ./restore.sh` first.

---

## Troubleshooting

Common issues—including missing `1920x1080` mode, Windows not detected by `os-prober`, `/etc/default/grub.d/` overrides, missing `unicode.pf2` font, and emergency recovery via live USB—are covered in [`docs/troubleshooting.md`](docs/troubleshooting.md).

---

## Known Issues

- **1920×1080 fixed layout**: Displays or firmwares that fall back to a lower GRUB resolution (e.g. `1024x768`) will crop or misalign the fullscreen artwork and bottom labels.
- **Nonstandard single-line menu layout**: Using `item_height = 26` and `item_spacing = -26` is a GRUB layout technique verified on GRUB 2.14; rendering may vary across older or heavily patched GRUB builds.
- **Additional entries visibility**: Advanced options, recovery modes, and UEFI Firmware Settings remain present and accessible via arrow keys, but only one entry label is shown at a time and non-Windows/Ubuntu entries display the static fallback background.
- **Countdown stops on keypress**: Pressing any arrow key cancels GRUB's auto-boot countdown and hides the `Booting in N seconds` label. This is standard GRUB 2 behavior.

---

## Frequently Asked Questions (FAQ)

**Can I use WINUNTU on 1280×720, 2560×1440, or 4K screens?**  
Not in v1.0.0. The fullscreen icons and widget coordinates are hardcoded for 1920×1080. Other resolutions are planned for future releases once tested on real hardware.

**Does WINUNTU modify my UEFI/BIOS boot order or Windows bootloader?**  
No. It only configures GRUB's theme and menu settings in `/etc/default/grub` and regenerates `/boot/grub/grub.cfg`.

**Can I delete the cloned WINUNTU folder after installing?**  
Yes, the theme files are copied into `/boot/grub/themes/WINUNTU/`. Keep a copy of `restore.sh` and `uninstall.sh` (or re-clone later) if you want automated restoration or removal.

**Will kernel updates or `apt upgrade` break WINUNTU?**  
Normal Ubuntu kernel updates run `update-grub`, which preserves `GRUB_THEME` from `/etc/default/grub`. However, major GRUB package upgrades could affect custom `/etc/grub.d/` ordering if you manually renamed `30_os-prober`.

**Does WINUNTU work on Fedora, Arch, or other Linux distributions?**  
Not directly out of the box—the scripts rely on Ubuntu/Debian's `update-grub` and `/boot/grub/` paths. Manual adaptation is possible for advanced users.

---

## Roadmap

- [ ] Validate and add scaled resolution variants (`1280x720`, `2560x1440`, `2560x1600`, `3840x2160`) with hardware test reports.
- [ ] Support Ubuntu-first (`GRUB_DEFAULT=0` Ubuntu) dual-boot layouts as an optional configuration.
- [ ] Add broader distribution support (`grub-mkconfig` / `grub2-mkconfig` detection).
- [ ] Explore clean, fully open-licensed / CC0 replacement artwork packs for unrestricted redistribution.

---

## Contributing

Contributions, hardware compatibility reports, and tested resolution variants are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`SECURITY.md`](SECURITY.md) before opening a pull request.

---

## License & Attribution

- **Source code, scripts, `theme.txt`, tests, and documentation**: Licensed under the **MIT License** — see [`LICENSE`](LICENSE).
- **Theme artwork (`theme/*.png`, `theme/icons/*.png`, `docs/screenshots/*.jpg`)**: **Excluded from the MIT License.** All three base illustrations were AI-generated by the project author using **OpenAI ChatGPT** specifically for **WINUNTU** in **October 2026** (reference: [OpenAI EU Terms of Use](https://openai.com/policies/eu-terms-of-use/)).
- **Third-party trademarks & non-affiliation**: Third-party trademark rights are strictly separate from the AI-generated artwork; **AI generation does not grant permission to use third-party trademarks or copyrighted imagery**. Windows and Microsoft logos are trademarks of Microsoft Corporation; Ubuntu and its logos are trademarks of Canonical Ltd.; Kali Linux and its dragon emblem are trademarks of OffSec Services Limited; Tux is credited to Larry Ewing and The GIMP. **WINUNTU is an independent, unofficial, non-commercial community project** with no affiliation with or endorsement by Microsoft, Canonical, OffSec, OpenAI, or GNU GRUB. Read [`NOTICE.md`](NOTICE.md) in full before redistributing any artwork.

### Credits

- Inspired by the fullscreen GRUB icon technique pioneered by [**WinTux Dualboot Fullscreen GRUB Theme**](https://github.com/AlexanderKh/wintux-dualboot-fullscreen-grub-theme) by AlexanderKh (MIT License for original code).
- Related community adaptation: [**wintux-dualboot-grub-theme-updated**](https://github.com/Harshil-Anuwadia/wintux-dualboot-grub-theme-updated) by Harshil Anuwadia (MIT License).
- GNU GRUB Theme File Format reference: [GNU GRUB Manual](https://www.gnu.org/software/grub/manual/grub/html_node/Theme-file-format.html).
