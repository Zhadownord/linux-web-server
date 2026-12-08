# Linux web server lab

Scripts and configuration to run a small website on Ubuntu 24.04, from a fresh server to a tested restore.

**Status:** ready to deploy. The live site is not online yet.

## What it does

| Area | Setup |
| --- | --- |
| Web server | Nginx, security headers, custom 404 page, hidden files blocked |
| Firewall | UFW with only SSH, HTTP and HTTPS open |
| HTTPS | Let's Encrypt certificate with automatic renewal through Certbot |
| Updates | Automatic security updates |
| Backups | Daily systemd timer, SHA-256 checksums, newest 7 copies kept |
| Recovery | Checks the backup and saves the current site before restoring |

## Quick start

You need an Ubuntu 24.04 server, SSH access and a domain pointing to the server.

```bash
git clone https://github.com/Zhadownord/linux-web-server.git
cd linux-web-server
sudo ./scripts/setup.sh lab.example.com
sudo certbot --nginx -d lab.example.com --redirect
```

Use a fresh server: the setup script enables the firewall and disables the default Nginx site.

## Daily use

```bash
sudo ./scripts/deploy.sh                 # publish changes from site/
sudo site-backup                         # back up now
sudo ls /var/backups/site                # list backups
sudo site-restore /var/backups/site/FILE # restore one
```

## Design decisions

- **SSH is allowed before the firewall starts**, including custom ports, to avoid a lockout.
- **Setup can run again safely.** It keeps the existing Nginx file, where Certbot stores the HTTPS settings.
- **Old backups are deleted by count, not age.** If backups stop working, the last good copies remain.
- **TLS private keys are not backed up.** A new certificate can be issued instead.

## Tests

[GitHub Actions](.github/workflows/test.yml) runs the setup twice on Ubuntu, checks the website, firewall and timer, then breaks the site and restores it. HTTPS needs a real domain, so it is checked by hand.

## Limits

Backups stay on the same server, so they do not protect against losing the whole machine. The next step is copying them to another location.

Spanish deployment guide: [docs/GUIA.md](docs/GUIA.md)
