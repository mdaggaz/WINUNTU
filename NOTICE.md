# Notices, Attribution, and Asset Rights

## 1. License Scope

The **MIT License** in [`LICENSE`](LICENSE) covers only the original WINUNTU
source files:

- Shell scripts (`install.sh`, `uninstall.sh`, `restore.sh`)
- Theme configuration (`theme/theme.txt`)
- Automated verification scripts and workflows (`tests/`, `.github/`)
- Documentation (`README.md`, `docs/*.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`)

**Graphical assets are explicitly excluded from the MIT License.**

## 2. Theme Artwork and Preview Images

The raster images under `theme/background.png`, `theme/icons/*.png`, and
`docs/screenshots/*.jpg` were provided by the WINUNTU project creator.

- No independent open-source redistribution or derivative-work license is
  granted for these image files by the repository `LICENSE`.
- If you fork or redistribute WINUNTU, verify that you hold appropriate rights
  for any graphical assets you publish, or replace them with your own licensed
  artwork.
- Before public publication, the repository owner must verify ownership and
  redistribution rights for all supplied artwork, including any embedded
  third-party visual elements, wallpapers, or brand imagery.

## 3. Third-Party Trademarks and Visual Marks

The supplied artwork visually depicts operating system names, logos, and
community symbols for descriptive identification of dual-boot targets:

- **Microsoft**, **Windows**, the Windows logo, and Windows wallpaper imagery
  are trademarks or copyrighted works of Microsoft Corporation.
- **Ubuntu** and the Ubuntu Circle of Friends logo are registered trademarks of
  Canonical Ltd.
- **Tux** (the Linux penguin) was originally created by Larry Ewing.
- Additional visual motifs depicted in the background scene (such as the dragon
  emblem) may correspond to third-party marks or artwork (for example, Kali
  Linux marks owned by OffSec Services Limited).

WINUNTU is an independent community project and is **not** affiliated with,
endorsed by, or sponsored by Microsoft Corporation, Canonical Ltd., OffSec
Services Limited, or the GNU GRUB project.

## 4. Upstream Technical Inspiration and Credits

WINUNTU's fullscreen GRUB icon technique (using fullscreen-sized entry icons to
swap background visuals per selected OS class) is inspired by:

- **WinTux Dualboot Fullscreen GRUB Theme** by AlexanderKh  
  <https://github.com/AlexanderKh/wintux-dualboot-fullscreen-grub-theme>  
  Original code licensed under the MIT License; third-party assets in that
  upstream repository (Cousine font, Terminus TTF font, and WinTux artwork by
  ABOhiccups) remain under their respective licenses.
- **WinTux Dualboot GRUB Theme (Updated)** by Harshil Anuwadia  
  <https://github.com/Harshil-Anuwadia/wintux-dualboot-grub-theme-updated>  
  Original code licensed under the MIT License.

**Bundled upstream code/assets:** None. WINUNTU does not copy or bundle any
artwork, fonts, build scripts, or installer scripts from either upstream WinTux
repository. WINUNTU relies on the system-installed GNU Unifont (`unicode.pf2`)
provided by GRUB and uses its own two-`boot_menu` layout and conservative shell
scripts.
