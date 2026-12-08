#!/usr/bin/env bash
# Prepare a fresh Ubuntu server: Nginx, firewall, updates and daily backups.
# Usage: sudo ./scripts/setup.sh lab.example.com
set -euo pipefail

domain="${1:-}"
if [[ ! "$domain" =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$ ]]; then
  echo "Usage: sudo $0 lab.example.com (lowercase domain, without https://)" >&2
  exit 1
fi
if [[ $EUID -ne 0 ]]; then
  echo "Run this script with sudo." >&2
  exit 1
fi

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
site_dir="/var/www/$domain"
nginx_conf="/etc/nginx/sites-available/$domain"

echo "==> Installing packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y nginx ufw certbot python3-certbot-nginx unattended-upgrades rsync curl

echo "==> Enabling automatic security updates"
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'CONF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
CONF

echo "==> Configuring the firewall"
# Allow SSH before enabling UFW, including custom ports, to avoid a lockout.
ssh_ports="$(sshd -T 2>/dev/null | awk '$1 == "port" {print $2}' || true)"
for port in ${ssh_ports:-22}; do
  ufw allow "$port/tcp"
done
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "==> Installing backups"
install -m 755 "$repo/scripts/backup.sh" /usr/local/sbin/site-backup
install -m 755 "$repo/scripts/restore.sh" /usr/local/sbin/site-restore
cat > /etc/site-backup.conf <<CONF
SITE_DIR="$site_dir"
NGINX_CONF="$nginx_conf"
BACKUP_DIR="/var/backups/site"
KEEP=7
CONF
install -m 644 "$repo/systemd/site-backup.service" "$repo/systemd/site-backup.timer" /etc/systemd/system/

echo "==> Configuring Nginx"
# Keep an existing file: Certbot stores the HTTPS settings in it.
if [[ ! -e "$nginx_conf" ]]; then
  sed "s/__DOMAIN__/$domain/g" "$repo/nginx/site.conf" > "$nginx_conf"
fi
ln -sfn "$nginx_conf" "/etc/nginx/sites-enabled/$domain"
rm -f /etc/nginx/sites-enabled/default

"$repo/scripts/deploy.sh"
nginx -t
systemctl enable nginx
systemctl reload-or-restart nginx
systemctl daemon-reload
systemctl enable --now site-backup.timer

echo
echo "Server ready: http://$domain"
echo "When DNS points to this server, enable HTTPS with:"
echo "  sudo certbot --nginx -d $domain --redirect"
