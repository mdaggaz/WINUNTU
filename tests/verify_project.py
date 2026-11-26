#!/usr/bin/env python3
"""WINUNTU non-destructive static validation & privacy checks.

Validates:
- Repository structure and required files
- theme/theme.txt directives, layout geometry, and relative asset references
- PNG signatures, dimensions, and chunk CRCs for all theme images
- Preview JPEG presence and integrity
- Documentation consistency and relative Markdown links
- Absence of hardcoded personal usernames, private paths, UUIDs, or secrets

Passing this script confirms internal consistency only; it does NOT boot GRUB.
"""

from __future__ import annotations

import re
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
THEME_DIR = ROOT / "theme"
ICONS_DIR = THEME_DIR / "icons"

REQUIRED_FILES = [
    "README.md",
    "LICENSE",
    "NOTICE.md",
    "CHANGELOG.md",
    "CONTRIBUTING.md",
    "SECURITY.md",
    ".gitignore",
    "install.sh",
    "uninstall.sh",
    "restore.sh",
    "theme/theme.txt",
    "theme/background.png",
    "theme/icons/windows.png",
    "theme/icons/ubuntu.png",
    "theme/icons/gnu-linux.png",
    "docs/installation.md",
    "docs/troubleshooting.md",
    "docs/RELEASE_NOTES_v1.0.0.md",
    "docs/screenshots/windows-selected.jpg",
    "docs/screenshots/ubuntu-selected.jpg",
    "docs/screenshots/background-preview.jpg",
    "tests/verify_project.py",
    "tests/test_scripts_isolated.sh",
    ".github/workflows/verify.yml",
    ".github/ISSUE_TEMPLATE/bug_report.md",
    ".github/ISSUE_TEMPLATE/resolution_request.md",
]

FULLSCREEN_IMAGES = [
    "background.png",
    "icons/windows.png",
    "icons/ubuntu.png",
    "icons/gnu-linux.png",
]

PLACEHOLDER_ICONS = [
    "efi.png",
    "firmware.png",
    "gnu-linux-adv.png",
    "gnu.png",
    "linux.png",
    "memtest.png",
    "memtest86.png",
    "os.png",
    "recovery.png",
    "restart.png",
    "shutdown.png",
    "uefi.png",
]

REQUIRED_THEME_DIRECTIVES = [
    'desktop-image: "background.png"',
    'left = "40%"',
    'top = "94%-76"',
    'width = "55%"',
    "height = 26",
    "icon_width = 1",
    "icon_height = 1",
    "item_height = 26",
    "item_padding = 0",
    "item_spacing = -26",
    'id = "__timeout__"',
    'text = "Booting in %d seconds"',
    'left = "0%"',
    'top = "94%"',
    'width = "100%"',
    'height = "4%"',
    'align = "center"',
    "width = 1920",
    "height = 1080",
    "icon_width = 1920",
    "icon_height = 1080",
    "item_icon_space = -1",
    "item_height = 1080",
    "item_spacing = 0",
]

FORBIDDEN_PATTERNS = [
    (re.compile(r"/home/[A-Za-z0-9._-]+"), "Hardcoded /home/<user> path"),
    (re.compile(r"\bMD95\b", re.IGNORECASE), "Personal handle 'MD95'"),
    (re.compile(r"\bmd95\b"), "Local username 'md95'"),
    (re.compile(r"github_pat_[A-Za-z0-9_]+"), "GitHub personal access token"),
    (re.compile(r"ghp_[A-Za-z0-9]+"), "GitHub classic token"),
    (re.compile(r"-----BEGIN [A-Z ]+ PRIVATE KEY-----"), "Private key material"),
    (
        re.compile(r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b"),
        "Machine-specific UUID",
    ),
    (
        re.compile(r"\b(192\.168\.\d{1,3}\.\d{1,3}|10\.\d{1,3}\.\d{1,3}\.\d{1,3})\b"),
        "Private IPv4 address",
    ),
    (
        re.compile(r"[A-Za-z0-9._%+-]+@(?!users\.noreply\.github\.com\b)[A-Za-z0-9.-]+\.[A-Za-z]{2,}"),
        "Personal email address",
    ),
]

TEXT_EXTENSIONS = {".md", ".txt", ".sh", ".py", ".yml", ".yaml", ".gitignore", ""}


def verify_png(path: Path) -> tuple[int, int]:
    data = path.read_bytes()
    assert len(data) >= 33, f"PNG too small: {path}"
    assert data[:8] == b"\x89PNG\r\n\x1a\n", f"Invalid PNG signature: {path}"
    assert data[12:16] == b"IHDR", f"Missing IHDR chunk: {path}"
    width, height = struct.unpack(">II", data[16:24])

    pos = 8
    seen_iend = False
    while pos + 12 <= len(data):
        length, ctype = struct.unpack(">I4s", data[pos : pos + 8])
        end = pos + 8 + length
        assert end + 4 <= len(data), f"Truncated PNG chunk {ctype!r}: {path}"
        chunk = data[pos + 8 : end]
        stored_crc = struct.unpack(">I", data[end : end + 4])[0]
        calc_crc = zlib.crc32(ctype + chunk) & 0xFFFFFFFF
        assert stored_crc == calc_crc, f"CRC mismatch in {ctype!r} of {path}"
        if ctype == b"IEND":
            seen_iend = True
            break
        pos = end + 4
    assert seen_iend, f"Missing IEND chunk: {path}"
    return width, height


def verify_jpeg(path: Path) -> None:
    data = path.read_bytes()
    assert len(data) >= 4, f"JPEG too small: {path}"
    assert data[:2] == b"\xff\xd8", f"Invalid JPEG SOI header: {path}"
    assert data[-2:] == b"\xff\xd9", f"Invalid JPEG EOI trailer: {path}"


def check_structure() -> None:
    for rel in REQUIRED_FILES:
        p = ROOT / rel
        assert p.is_file(), f"Missing required file: {rel}"
    for script in ("install.sh", "uninstall.sh", "restore.sh", "tests/test_scripts_isolated.sh"):
        p = ROOT / script
        mode = p.stat().st_mode
        assert mode & 0o111, f"Script is not executable: {script}"


def check_theme() -> None:
    theme_txt = (THEME_DIR / "theme.txt").read_text(encoding="utf-8")
    for directive in REQUIRED_THEME_DIRECTIVES:
        assert directive in theme_txt, f"Missing theme.txt directive: {directive}"
    assert theme_txt.count("+ boot_menu {") == 2, "theme.txt must define exactly 2 boot_menu blocks"
    assert theme_txt.count("+ label {") == 1, "theme.txt must define 1 countdown label block"

    # Verify relative asset paths referenced in theme.txt exist inside theme/
    for match in re.finditer(r'desktop-image:\s*"([^"]+)"', theme_txt):
        rel = match.group(1)
        assert not rel.startswith("/"), f"Absolute asset path not allowed in theme.txt: {rel}"
        assert (THEME_DIR / rel).is_file(), f"Referenced asset missing: theme/{rel}"

    for rel in FULLSCREEN_IMAGES:
        dims = verify_png(THEME_DIR / rel)
        assert dims == (1920, 1080), f"Expected 1920x1080 for theme/{rel}, got {dims}"

    for icon in PLACEHOLDER_ICONS:
        dims = verify_png(ICONS_DIR / icon)
        assert dims == (1, 1), f"Expected 1x1 placeholder for theme/icons/{icon}, got {dims}"

    for jpg in sorted((ROOT / "docs" / "screenshots").glob("*.jpg")):
        verify_jpeg(jpg)


def check_markdown_links() -> None:
    link_re = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
    md_files = list(ROOT.glob("*.md")) + list((ROOT / "docs").glob("*.md"))
    for md in md_files:
        text = md.read_text(encoding="utf-8")
        for target in link_re.findall(text):
            if target.startswith(("http://", "https://", "mailto:", "#")):
                continue
            file_part = target.split("#", 1)[0]
            if not file_part:
                continue
            resolved = (md.parent / file_part).resolve()
            assert resolved.exists(), f"Broken relative link in {md.relative_to(ROOT)}: {target}"


def check_privacy_and_secrets() -> None:
    self_path = Path(__file__).resolve()
    for p in ROOT.rglob("*"):
        if ".git" in p.parts or not p.is_file():
            continue
        if p.resolve() == self_path:
            continue
        if p.suffix.lower() not in TEXT_EXTENSIONS:
            continue
        try:
            content = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for regex, label in FORBIDDEN_PATTERNS:
            m = regex.search(content)
            assert m is None, f"{label} detected in {p.relative_to(ROOT)}: {m.group(0)!r}"


def main() -> int:
    check_structure()
    check_theme()
    check_markdown_links()
    check_privacy_and_secrets()
    print("[PASS] WINUNTU static validation, PNG integrity, link, and privacy checks passed.")
    print("       (Static checks only — NOT a real GRUB hardware boot test.)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
