#!/usr/bin/env bash
# Restore the site files from a backup, after saving the current version.
# Installed as /usr/local/sbin/site-restore. The Nginx file stays untouched.
# Usage: sudo site-restore /var/backups/site/site-DATE.tar.gz
set -euo pipefail

config="${SITE_BACKUP_CONFIG:-/etc/site-backup.conf}"
# shellcheck source=/dev/null
source "$config"

archive="${1:-}"
if [[ ! -f "$archive" ]]; then
  echo "Usage: sudo $0 /path/to/site-DATE.tar.gz" >&2
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

(cd "$(dirname "$archive")" && sha256sum -c "$(basename "$archive").sha256")
# Extract before the safety backup, which may rotate this archive out.
tar -xpzf "$archive" -C "$work"
if [[ ! -f "$work/site/index.html" ]]; then
  echo "The backup has no site/index.html. Nothing was changed." >&2
  exit 1
fi

if [[ -d "$SITE_DIR" ]]; then
  "${BACKUP_CMD:-/usr/local/sbin/site-backup}"
fi
mkdir -p "$SITE_DIR"
# --checksum also catches changes that kept the same size and date.
rsync -a --checksum --delete "$work/site/" "$SITE_DIR/"
echo "Site restored from $archive"
