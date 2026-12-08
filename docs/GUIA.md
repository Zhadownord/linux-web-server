# Guía de despliegue

Reemplaza `lab.tudominio.com` y `IP_DEL_SERVIDOR` por tus datos.

## 1. Crea el servidor

Contrata un VPS con **Ubuntu 24.04**; el plan más pequeño suele bastar para este sitio. Agrega tu llave SSH al crearlo. Si el proveedor tiene su propio firewall, abre los puertos 22, 80 y 443.

Si no tienes llave SSH, créala en tu computadora y copia al proveedor solo el archivo que termina en `.pub`:

```bash
ssh-keygen -t ed25519
```

## 2. Apunta el dominio

En el panel DNS de tu dominio, crea este registro:

| Tipo | Nombre | Valor |
| --- | --- | --- |
| A | `lab` | `IP_DEL_SERVIDOR` |

Un subdominio nuevo no afecta tu sitio principal. No agregues un registro AAAA si no vas a usar IPv6. Comprueba que responda con la IP correcta:

```bash
dig +short lab.tudominio.com
```

## 3. Instala

Entra al servidor. Según el proveedor, el usuario puede ser `root` o `ubuntu`:

```bash
ssh root@IP_DEL_SERVIDOR
```

Ya dentro:

```bash
sudo apt-get update && sudo apt-get install -y git
git clone https://github.com/Zhadownord/linux-web-server.git
cd linux-web-server
sudo ./scripts/setup.sh lab.tudominio.com
```

**No cierres esa sesión.** Abre otra terminal y confirma que aún puedes entrar por SSH.

## 4. Activa HTTPS

```bash
sudo certbot --nginx -d lab.tudominio.com --redirect
sudo certbot renew --dry-run
```

El segundo comando prueba la renovación automática.

## 5. Comprueba

```bash
curl -I https://lab.tudominio.com
sudo ufw status
systemctl list-timers site-backup.timer
```

## 6. Practica una recuperación

```bash
sudo site-backup
echo "roto" | sudo tee /var/www/lab.tudominio.com/index.html
sudo ls /var/backups/site
sudo site-restore /var/backups/site/ARCHIVO.tar.gz
```

Usa el archivo que creó el primer comando y confirma que la página volvió.

## Si algo falla

| Problema | Qué revisar |
| --- | --- |
| La página no abre | `sudo nginx -t` y `systemctl status nginx` |
| Certbot falla | Que el DNS muestre la IP correcta y el puerto 80 esté abierto |
| El respaldo falla | `journalctl -u site-backup.service` |

## Antes de mostrarlo a clientes

- [ ] El sitio abre con HTTPS.
- [ ] Hiciste la recuperación del paso 6.
- [ ] Puedes explicar con tus palabras qué hace cada script.
- [ ] Cambiaste "Status" en el README y agregaste el enlace al sitio.
- [ ] Agregaste una captura al portafolio de Upwork, sin mostrar IP, usuarios ni llaves.
