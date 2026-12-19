# Jellyfin *arr Stack 

Complete media automation stack: **Seerr, Sonarr, Radarr, Prowlarr, Bazarr, qBittorrent**.

> **⚠️ Note**: This stack **does not include Jellyfin**. It connects to an existing Jellyfin instance (e.g., the one on TrueNAS or the standalone instance in `../jellyfin/`). Configure Jellyfin's IP in Seerr as `http://host.docker.internal:8096`.

## Quick Start

```bash
# 1. Configure environment variables (.env is local and is not included in Git)
test -f .env || cp .env.example .env
# Edit .env with your paths, LAN IP, and ports

# 2. Create directories and set permissions (first time only)
sudo mkdir -p appdata/jellyseerr appdata/sonarr appdata/radarr appdata/prowlarr appdata/bazarr appdata/qbittorrent
sudo chown -R 568:568 appdata/sonarr appdata/radarr appdata/prowlarr appdata/bazarr appdata/qbittorrent
sudo chown -R 1000:1000 appdata/jellyseerr
sudo mkdir -p /mnt/media/.downloads/complete /mnt/media/.downloads/incomplete
sudo chown -R 568:568 /mnt/media/.downloads

# 3. Validate configuration
docker compose config

# 4. Start
docker compose up -d
```

## Application access

| Application | Port | URL (LAN/Tailscale) |
|---|---|---|
| Seerr | 5055 | `http://<LAN_IP>:5055` |
| Sonarr | 8989 | `http://<LAN_IP>:8989` |
| Radarr | 7878 | `http://<LAN_IP>:7878` |
| Prowlarr | 9696 | `http://<LAN_IP>:9696` |
| Bazarr | 6767 | `http://<LAN_IP>:6767` |
| qBittorrent | 30097 | `http://<LAN_IP>:30097` |

> Ports bind to `${LAN_IP}` (the example uses the documentation-only address `192.0.2.10`). Set `LAN_IP` in `.env` to your TrueNAS LAN address.

## Configuration with .env

This project uses a `.env` file for sensitive, environment-specific configuration.
Compose reads `.env` automatically; it does not load `.env.example`. If Compose reports variables as unset, create `.env` in this directory using the template below, then replace its example LAN and media paths with the actual values for this host.

1. Copy the template:
   ```bash
   cp .env.example .env
   ```
2. Edit `.env` with your values.
3. Validate the configuration:
   ```bash
   docker compose config
   ```
4. Start:
   ```bash
   docker compose up -d
   ```

**Main variables:**

### Network
- `LAN_IP`: TrueNAS LAN IP (for port binding)
- `TZ`: Time zone

### UIDs/GIDs
- `PUID`, `PGID`, `UMASK`: For *arr apps (568 = jellyfin user on TrueNAS)
- `SEERR_PUID`, `SEERR_PGID`: For Seerr (1000 = image default user)

### Paths (host)
- `MEDIA_PATH`: Media library (e.g., `/mnt/media`)
- `DOWNLOADS_PATH`: Downloads (e.g., `/mnt/media/.downloads`)
- `*_CONFIG_PATH`: Configuration for each app (./appdata/...)

### Ports
- `SEERR_PORT`, `SONARR_PORT`, `RADARR_PORT`, `PROWLARR_PORT`, `BAZARR_PORT`, `QBITTORRENT_WEB_PORT`, `QBITTORRENT_TORRENT_PORT`

### qBittorrent
- `WEBUI_PORT`, `TORRENTING_PORT`: Internal ports (8080, 6881)

> **⚠️ Security**: The `.env` file is listed in `.gitignore` and **must not be committed to Git**. Use `.env.example` as a reference.
>
> **⚠️ Important**: `LAN_IP` must be the actual LAN IP of your TrueNAS system. If you use DHCP, configure a DHCP reservation or a static IP.

## Volumes

| App | Config (host) | Media | Downloads |
|---|---|---|---|
| Seerr | `${SEERR_CONFIG_PATH}` → `/app/config` | - | - |
| Sonarr | `${SONARR_CONFIG_PATH}` → `/config` | `${MEDIA_PATH}` → `/media` | `${DOWNLOADS_PATH}` → `/downloads` |
| Radarr | `${RADARR_CONFIG_PATH}` → `/config` | `${MEDIA_PATH}` → `/media` | `${DOWNLOADS_PATH}` → `/downloads` |
| Prowlarr | `${PROWLARR_CONFIG_PATH}` → `/config` | - | - |
| Bazarr | `${BAZARR_CONFIG_PATH}` → `/config` | `${MEDIA_PATH}` → `/media` | - |
| qBittorrent | `${QBITTORRENT_CONFIG_PATH}` → `/config` | - | `${DOWNLOADS_PATH}` → `/downloads` |

## Initial setup (after startup)

1. **qBittorrent**: Go to `http://<LAN_IP>:30097` → Find the temporary password in the logs (`docker compose logs qbittorrent`) and change it. Settings → Downloads: `/downloads/complete` and `/downloads/incomplete`.
2. **Sonarr**: Settings → Media Management → Root folder: `/media/SERIES`.
3. **Radarr**: Settings → Media Management → Root folder: `/media/PELICULAS`.
4. **Sonarr/Radarr** → Settings → Download Clients → Add qBittorrent: host `qbittorrent`, port `8080`, credentials. Categories: `sonarr` / `radarr`.
5. **Prowlarr**: Settings → Apps → Add Sonarr/Radarr (internal URLs `http://sonarr:8989`, `http://radarr:7878` + API keys). Add indexers.
6. **Bazarr**: Settings → Connect Sonarr/Radarr (internal URLs + API keys). Subtitles → Spanish + providers.
7. **Seerr**: Setup wizard. Jellyfin: `http://host.docker.internal:8096`. Sonarr/Radarr: internal URLs + API keys. Root folders: `/media/SERIES`, `/media/PELICULAS`.

## qBittorrent "Unauthorized"

If qBittorrent shows a Host Header validation error:
```bash
docker compose stop qbittorrent
# Edit appdata/qbittorrent/qBittorrent/qBittorrent.conf
# In [WebUI]: WebUI\HostHeaderValidation=false
docker compose start qbittorrent
```
> This setting disables Host Header validation. For security, the WebUI port binds only to `LAN_IP` (not 0.0.0.0). Do not forward port 30097 to the internet.

## Operations

```bash
docker compose logs -f                 # View all logs
docker compose logs -f seerr           # Seerr logs
docker compose logs -f qbittorrent     # qBittorrent logs
docker compose pull                    # Update images
docker compose up -d                   # Apply updates
docker compose stop                    # Stop the stack
docker compose start                   # Start the stack
docker compose down                    # Remove containers (keeps data)
```

Configuration is stored in `appdata/`. Downloads are stored in `${DOWNLOADS_PATH}`.
