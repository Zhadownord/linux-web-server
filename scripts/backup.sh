#!/usr/bin/env bash
# Save the site and its Nginx configuration, and keep the newest copies.
# Installed as /usr/local/sbin/site-backup. TLS private keys are not included.
set -euo pipefail
umask 077

config="${SITE_BACKUP_CONFIG:-/etc/site-backup.conf}"
# shellcheck source=/dev/null
source "$config"

if [[ ! "$KEEP" =~ ^[1-9][0-9]*$ ]]; then
  echo "KEEP must be a number greater than zero." >&2
  exit 1
fi

mkdir -p "$BACKUP_DIR"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

name="site-$(date +%Y%m%d-%H%M%S)-$$.tar.gz"
mkdir "$work/data"
cp -Rp "$SITE_DIR" "$work/data/site"
cp -p "$NGINX_CONF" "$work/data/nginx.conf"
tar -czf "$work/$name" -C "$work/data" site nginx.conf
(cd "$work" && sha256sum "$name" > "$name.sha256")
# Move the archive last, so an unfinished backup never looks complete.
mv "$work/$name.sha256" "$BACKUP_DIR/"
mv "$work/$name" "$BACKUP_DIR/"

# Delete by count, not age: old copies survive if new backups stop working.
count=0
while IFS= read -r old; do
  count=$((count + 1))
  if (( count > KEEP )); then
    rm -f "$old" "$old.sha256"
  fi
done < <(find "$BACKUP_DIR" -maxdepth 1 -name 'site-*.tar.gz' | sort -r)

echo "Backup saved: $BACKUP_DIR/$name"
