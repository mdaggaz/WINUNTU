# Security Policy

## Scope

WINUNTU installs static GRUB theme assets under `/boot/grub/themes/WINUNTU/` and
updates `/etc/default/grub` followed by `update-grub`. Because `install.sh`,
`restore.sh`, and `uninstall.sh` run with `root` privileges (`sudo`), security
issues in shell handling, path validation, or backup/rollback logic are treated
seriously.

## Supported Versions

| Version | Supported |
| ------- | --------- |
| 1.0.x   | Yes       |

## Security Design Principles

- **Least impact on boot infrastructure**: Scripts never run `grub-install`,
  never touch EFI partitions or UEFI NVRAM (`efibootmgr`), and never modify
  `/etc/grub.d/`.
- **Restricted backup permissions**: Backups under `/var/backups/winuntu/` are
  created with `umask 077` (root-only).
- **Symlink and path guards**: Scripts refuse symlinked target directories and
  validate backup paths strictly before reading or restoring.
- **No network calls or remote downloads**: Scripts operate strictly on local
  repository files and never download external binaries or scripts.
- **Dry-run inspection**: Every management script supports `--dry-run` so users
  can audit behavior before granting root write access.

## Reporting a Vulnerability

If you discover a security issue (such as unsafe path handling, command
injection, symlink vulnerability, or privilege escalation risk in the scripts):

1. **Do not** open a public issue with exploit details if the issue could affect
   active installations.
2. Report the issue privately via GitHub Security Advisories on this repository
   ("Security" tab -> "Report a vulnerability"), if enabled, or contact the
   maintainer directly through their GitHub profile.
3. Include a clear description of the issue, affected script and line numbers,
   reproduction steps (ideally in an isolated directory), and suggested fix.
