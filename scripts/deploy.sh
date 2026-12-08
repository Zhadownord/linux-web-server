#!/usr/bin/env bash
# Publish the files in site/. An existing version is backed up first.
# Usage: sudo ./scripts/deploy.sh
set -euo pipefail

config="${SITE_BACKUP_CONFIG:-/etc/site-backup.conf}"
if [[ ! -r "$config" ]]; then
  echo "Missing $config. Run setup.sh first." >&2
  exit 1
fi
# shellcheck source=/dev/null
source "$config"

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -d "$SITE_DIR" ]]; then
  "$repo/scripts/backup.sh"
fi
mkdir -p "$SITE_DIR"
rsync -rt --delete "$repo/site/" "$SITE_DIR/"
# Nginx only needs to read these files.
find "$SITE_DIR" -type d -exec chmod 755 {} +
find "$SITE_DIR" -type f -exec chmod 644 {} +
echo "Published to $SITE_DIR"
