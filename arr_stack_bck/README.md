<<<<<<< HEAD
# Jellyfin *arr Stack 
=======
# Jellyfin *arr Stack (arr_stack)
>>>>>>> 3f40340 (Align stack directory name with repository)

Complete media automation stack: **Seerr, Sonarr, Radarr, Prowlarr, Bazarr, qBittorrent**.

The repository directory is named `arr_stack`. Compose keeps the project name `jellyfin_backup` to preserve the existing Docker stack identity when the directory is renamed.

> **⚠️ Note**: This stack **does not include Jellyfin**. It connects to an existing Jellyfin instance (e.g., the one on TrueNAS or the standalone instance in `../jellyfin/`). Configure Jellyfin's IP in Seerr as `http://host.docker.internal:8096`.

## Quick Start

```bash
# 1. Configure environment variables
cp .env.example .env
# Edit .env with your paths, LAN IP, and ports

# 2. Create directories and set permissions (first time only)
sudo mkdir -p ./appdata/jellyseerr ./appdata/sonarr ./appdata/radarr ./appdata/prowlarr ./appdata/bazarr ./appdata/qbittorrent
sudo chown -R 568:568 ./appdata/sonarr ./appdata/radarr ./appdata/prowlarr ./appdata/bazarr ./appdata/qbittorrent
sudo chown -R 1000:1000 ./appdata/jellyseerr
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

### Shared application login

The local `.env` contains `APP_USERNAME` and `APP_PASSWORD` for reference when signing in. Use those credentials for the login pages of Sonarr, Radarr, Prowlarr, Bazarr, and qBittorrent. Seerr authenticates through the configured Jellyfin account; Jellyfin itself is managed outside this Compose project.

These two variables are not passed into the containers as environment variables: each application stores its own authentication settings in its persistent config directory. Changing the values in `.env` alone will not change existing application passwords. Update the applications' login settings as well if you rotate the shared password. Never commit `.env`; `.env.example` contains no credentials.

### Persistent configuration and redeploys

Each service bind-mounts its configuration from `./appdata/` (see the paths in `.env`). Compose recreates containers without deleting those directories, so settings and API keys survive ordinary redeploys:

```bash
docker compose config --quiet
docker compose up -d
```

Keep the config paths in `.env` unchanged when redeploying. A new/empty config directory triggers that application's first-run setup again.

## Volumes

| App | Config (host) | Media | Downloads |
|---|---|---|---|
| Seerr | `${SEERR_CONFIG_PATH}` → `/app/config` | - | - |
| Sonarr | `${SONARR_CONFIG_PATH}` → `/config` | `${MEDIA_PATH}` → `/media` | `${DOWNLOADS_PATH}` → `/downloads` |
| Radarr | `${RADARR_CONFIG_PATH}` → `/config` | `${MEDIA_PATH}` → `/media` | `${DOWNLOADS_PATH}` → `/downloads` |
| Prowlarr | `${PROWLARR_CONFIG_PATH}` → `/config` | - | - |
| Bazarr | `${BAZARR_CONFIG_PATH}` → `/config` | `${MEDIA_PATH}` → `/media` | - |
| qBittorrent | `${QBITTORRENT_CONFIG_PATH}` → `/config` | - | `${DOWNLOADS_PATH}` → `/downloads` |

## One-time setup (fresh config directories only)

Only follow these steps when starting with empty config directories; the current stack already has these links saved in its persistent app configs.

1. **qBittorrent**: Open `http://<LAN_IP>:30097`, set the WebUI login, and set download folders to `/downloads/complete` and `/downloads/incomplete`.
2. **Sonarr**: Set the root folder to `/media/SERIES` and add qBittorrent at `qbittorrent:8080` with category `tv-sonarr`.
3. **Radarr**: Set the root folder to `/media/PELICULAS` and add qBittorrent at `qbittorrent:8080` with category `radarr`.
4. **Prowlarr**: Add Sonarr and Radarr using `http://sonarr:8989` and `http://radarr:7878` with their API keys.
5. **Bazarr**: Enable Sonarr and Radarr using the same internal hostnames and API keys. Choose subtitle languages and providers.
6. **Seerr**: Complete its setup wizard once. Connect to Jellyfin at `http://host.docker.internal:8096`, then add Sonarr/Radarr using their internal URLs, API keys, and root folders `/media/SERIES` and `/media/PELICULAS`.

## qBittorrent "Unauthorized"

The mounted startup script `qbittorrent/10-host-header-validation.sh` sets `WebUI\HostHeaderValidation=false` each time qBittorrent starts, so this setting survives container recreation. If you must edit the config manually:
```bash
docker compose stop qbittorrent
# Edit ./appdata/qbittorrent/qBittorrent/qBittorrent.conf
# In [WebUI]: WebUI\HostHeaderValidation=false
docker compose start qbittorrent
```
> This setting disables Host Header validation. For security, the WebUI port binds only to `LAN_IP` (not 0.0.0.0). Do not forward port 30097 to the internet.

## Seerr `EACCES` on `/app/config`

The official Seerr image runs as UID/GID `1000:1000`. If its logs show `EACCES` while creating `/app/config/logs`, make sure the host directory configured by `SEERR_CONFIG_PATH` is writable by that user. Stop Seerr, correct ownership of only its config directory, then start it again:

```bash
docker compose stop seerr
sudo chown -R 1000:1000 <SEERR_CONFIG_PATH>
docker compose start seerr
docker compose logs --tail=50 seerr
```

Replace `<SEERR_CONFIG_PATH>` with the host path set in `.env`. Do not change ownership of the whole `appdata` directory; the other applications use UID/GID `568`.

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
