# Notices, Attribution, and Asset Rights

## 1. License Scope

The **MIT License** in [`LICENSE`](LICENSE) covers only the original WINUNTU
source files:

- Shell scripts (`install.sh`, `uninstall.sh`, `restore.sh`)
- Theme configuration (`theme/theme.txt`)
- Automated verification scripts and workflows (`tests/`, `.github/`)
- Documentation (`README.md`, `docs/*.md`, `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`)

**Graphical assets are explicitly excluded from the MIT License.**

## 2. Theme Artwork, Provenance, and Preview Images

The raster images under `theme/background.png`, `theme/icons/*.png`, and
`docs/screenshots/*.jpg` are included for local theme operation and visual
preview. **Their underlying authorship, origin, and public redistribution
rights have not yet been independently established.**

- The project maintainer makes **no claim of copyright ownership** over
  unverified visual elements within these images and grants **no open-source
  redistribution or derivative-work license** for them.
- Technical provenance findings: the PNG assets contain no embedded license or
  author metadata chunks (`tEXt`/`iTXt`/`zTXt`), and the JPEG previews contain
  only standard resolution/orientation headers.
- If you fork or redistribute WINUNTU, do **not** assume you may redistribute
  these graphical assets; obtain independent clearance or replace them with
  your own verified, properly licensed artwork.
- **Public publication requirement**: Do not publish this repository publicly
  with these raster assets until artwork provenance and third-party
  trademark/copyright clearance have been resolved, or until the assets are
  replaced with verified open-licensed artwork.

## 3. Third-Party Trademarks, Copyrighted Imagery, and Official Policies

The supplied artwork visually depicts operating system names, logos, and
community symbols for descriptive identification of dual-boot targets. Official
brand policies govern public redistribution of these marks:

- **Microsoft / Windows**: Microsoft, Windows, the Windows logo, and default
  Windows wallpaper imagery (including the Windows 11-style bloom artwork
  visible on the left monitor) are proprietary trademarks and copyrighted works
  of Microsoft Corporation. Microsoft's policies prohibit unauthorized
  modification or public redistribution of Microsoft logos or copyrighted
  wallpapers without written permission.
  - [Microsoft Trademark and Brand Guidelines](https://www.microsoft.com/en-us/legal/intellectualproperty/trademarks)
  - [Use of Microsoft Copyrighted Content](https://www.microsoft.com/en-us/legal/copyright)
- **Canonical / Ubuntu**: Ubuntu and the Ubuntu Circle of Friends logo are
  registered trademarks of Canonical Ltd. Canonical's Intellectual Property
  Rights Policy separates trademark rights from open-source software licenses
  and restricts redistribution that could imply endorsement or alter official
  brand marks without permission.
  - [Ubuntu Intellectual Property Rights Policy](https://ubuntu.com/legal/intellectual-property-policy)
  - [Canonical Trademarks Overview](https://ubuntu.com/legal/trademarks)
- **OffSec / Kali Linux**: Visual motifs resembling the Kali Linux dragon
  emblem (visible on the hoodie and laptop screen in the scene) correspond to
  trademarks owned by OffSec Services Limited. OffSec's Trademark Policy
  prohibits unauthorized modification or misleading redistribution of the Kali
  dragon mark.
  - [Kali Linux Trademark Policy](https://www.kali.org/docs/policy/trademark/)
- **Tux (Linux Penguin)**: Tux (visible on the right monitor) was created by
  **Larry Ewing** using **The GIMP** (1996) and is freely usable and modifiable
  provided Larry Ewing and The GIMP are acknowledged if asked. The word
  "Linux" is a registered trademark of Linus Torvalds, managed by The Linux
  Foundation.

WINUNTU is an independent community project and is **not** affiliated with,
endorsed by, or sponsored by Microsoft Corporation, Canonical Ltd., OffSec
Services Limited, The Linux Foundation, or the GNU GRUB project.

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
