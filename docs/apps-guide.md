---
sidebar_position: 2
title: apps guide
slug: /apps-guide
---

# apps guide

You set up Pangolin and Dockhand once on the VPS. After that, you mostly live in **Pangodroid** and **Dockdroid** on your phone.

## what's what

- **Pangolin** - handles HTTPS, login, and routing subdomains to the right container
- **Dockhand** - runs your Docker stacks, updates, and backups
- **Pangodroid** - phone app for Pangolin (resources, targets, rules, request logs)
- **Dockdroid** - phone app for Dockhand (stacks, templates, backups, logs, container actions)

## what you need first

- A VPS ([vps guide](./vps-guide.md))
- A domain
- `pangolin.yourdomain.com` pointed at the VPS IP
- A wildcard `*` record pointed at the VPS IP, so `dockhand.yourdomain.com` and future apps just work without adding new DNS records every time
- Ports `80` and `443` open in both your VPS provider firewall and UFW
- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) and [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) installed

Using Cloudflare? Leave the proxy off (grey cloud). Pangolin handles its own HTTPS and certs.

You don't need Docker installed beforehand. The script will offer to install it if it's missing.

## 1. run the installer

```bash
curl -fsSL https://raw.githubusercontent.com/Biblolab/selfhost-guide/main/install-script/pangolin-dockhand-install-script.sh -o /tmp/pangolin-dockhand-install-script.sh
sudo bash /tmp/pangolin-dockhand-install-script.sh
```

Save it to a file and run it like above. Piping curl straight into `sudo bash` breaks the interactive prompts.

What the script handles:

- checks the OS, ports `80`/`443`, and Docker (offers to install Docker if missing)
- asks before touching anything already running in `/opt/docker`
- runs the official Pangolin installer
- waits for Pangolin to come up healthy and create `pangolin_frontend`
- pauses while you finish Pangolin's first-run setup
- writes `/opt/dockhand/docker-compose.yml` and starts Dockhand + `socket-proxy`

When Pangolin asks where to install, use `/opt/pangolin`. If you pick somewhere else, the script will ask you for the path.

Answers to use during the Pangolin installer:

- **Enterprise:** yes (it's free for personal use)
- **PostgreSQL:** no
- **Domain:** your domain
- **Pangolin subdomain:** hit Enter (defaults to `pangolin.yourdomain.com`)
- **Email:** a real one for Let's Encrypt
- **Gerbil:** yes
- **SMTP:** no
- **IPv6:** no, unless your VPS actually has it
- **Geo-block:** yes
- **Docker:** yes

It prints a setup token at the end. Lost it? Grab it again with:

```bash
docker compose -f /opt/pangolin/docker-compose.yml logs pangolin
```

## 2. finish Pangolin setup

The script pauses here until you hit Enter. Pick either browser or Pangodroid.

Browser:

1. Go to `https://pangolin.yourdomain.com`
2. Paste the setup token
3. Make your admin account and log in
4. Create an org
5. Add a site, pick **Local**, and name it `VPS`

Pangodroid:

1. Open setup
2. Enter `https://pangolin.yourdomain.com`
3. Paste the setup token
4. Fill in admin email, password, org name, and site name `VPS`
5. It sets up the org, local site, and its own API key for you

Page won't load? Give certs a minute or two on first run. If it's still dead, it's almost always DNS, a typo in the domain during install, or ports `80`/`443` still blocked.

Head back to the terminal and press Enter so it finishes installing Dockhand.

## free Enterprise license

The installer picked Enterprise because it is free for personal use. To actually activate it:

1. Get a free personal license key: [Pangolin Enterprise personal license](https://docs.pangolin.net/self-host/enterprise-edition#get-a-free-license-personal-use)
2. Pangolin dashboard -> **Server Admin** -> **Licenses** -> paste the key -> activate.
3. Wait a moment or refresh. No restart needed.

You need Enterprise to see **HTTP Request Logs** and Access Rules. Those are how you find and fix paths Pangolin blocks.

## 3. expose Dockhand

In Pangolin, go to **Resources -> Public -> Add**:

- **Name:** `Dockhand`
- **Subdomain:** `dockhand`
- **Domain:** your domain
- **Target host:** `dockhand`
- **Target port:** `3000`
- **Auth:** on

In Pangodroid, same values under **Resources -> add**, using site `VPS`.

Then open `https://dockhand.yourdomain.com`.

## 4. finish Dockhand setup

Skip the intro, then go to **Settings -> Environments -> Add**:

- **Name:** `VPS`
- **Connection type:** **Direct Connection**
- **Host:** `socket-proxy`
- **Port:** `2375`
- Turn on **Scheduled update check** and **Automatic image pruning**
- Set your timezone
- Hit **Test Connection**, then save

`socket-proxy` sits on a private network with Dockhand so it only gets the Docker API access it actually needs instead of raw `/var/run/docker.sock`.

Your running containers should show up under **Containers** now. Turning on Dockhand's own login under **Settings -> Authentication** is optional, but worth doing.

## 5. grab a Dockhand API token

Profile/avatar -> **API tokens** -> **Generate token**. Name it `Dockdroid` and copy the `dh_...` token right away. You only see it once.

## 6. hook up Dockdroid

- Server: `https://dockhand.yourdomain.com`
- Token: the `dh_...` token you just copied

From here you can deploy straight from **Stacks -> Templates**, or use **Create Stack -> Import from GitHub** to pull a public repo's compose file and `.env` example.

## 7. day-to-day

- Add stacks in Dockhand or Dockdroid
- Add a Pangolin resource for each service (in Pangolin or Pangodroid) pointing to the container name and port
- Something getting blocked? Check **Requests** in Pangodroid and add a rule
- Backups and schedules live under **Dockdroid -> Automations**

## adding a new service

Deploy the stack in Dockhand or Dockdroid. Attach it to `pangolin_frontend` and use `expose:` — not `ports:`.

Then add a **Public Resource** in Pangolin (or **Resources -> add** in Pangodroid):

- **Target host:** the service's `container_name`
- **Target port:** the port in `expose:`
- **Domain/subdomain:** whatever you set in the service's base URL env
- **Auth:** on if the service needs login

If a service won't load or gets blocked, check **Requests** in Pangodroid or **HTTP Request Logs** in Pangolin. Add an Access Rule on the resource for the blocked path. Don't allow random requests — allow only the paths you need.

### AIOStreams

Create the `aiostreams` network in **Dockhand -> Networks** first (only needed if you'll attach helper services later).

```yaml
services:
  aiostreams:
    image: ghcr.io/viren070/aiostreams:latest
    container_name: aiostreams
    restart: unless-stopped
    expose:
      - "3000"
    env_file:
      - .env
    volumes:
      - /opt/docker/data/aiostreams:/app/data
    networks:
      - pangolin_frontend
      - aiostreams

networks:
  pangolin_frontend:
    external: true
  aiostreams:
    external: true
```

Env values:

- `BASE_URL=https://aiostreams.yourdomain.com`
- `AIOSTREAMS_AUTH=user:pass` — pick your own login
- `SECRET_KEY=` 64 hex chars — generate with `openssl rand -hex 32` in Dockhand's Shell

Public Resource: host `aiostreams`, port `3000`. Access Rules, in order:

1. **Pass to Auth** — Path — `*/configure/*`
2. **Bypass Auth** — Path — `stremio/*`
3. **Bypass Auth** — Path — `api/v1/*`
4. **Bypass Auth** — Path — `logo.png`

`stremio/*` and `api/v1/*` have to be public or Stremio can't install/use the addon. Keep configure behind auth.

### AiOMetadata

Create the `aiometadata` network in **Dockhand -> Networks** first.

```yaml
services:
  aiometadata:
    image: ghcr.io/cedya77/aiometadata:latest
    container_name: aiometadata
    restart: unless-stopped
    expose:
      - "3232"
    env_file:
      - .env
    volumes:
      - /opt/docker/data/aiometadata/data:/app/addon/data
    networks:
      - pangolin_frontend
      - aiometadata
    depends_on:
      aiometadata_redis:
        condition: service_healthy
    tty: true
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:3232/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

  aiometadata_redis:
    image: redis:latest
    container_name: aiometadata_redis
    restart: unless-stopped
    expose:
      - "6379"
    volumes:
      - /opt/docker/data/aiometadata/cache:/data
    command: redis-server --appendonly yes --save 3600 1
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 10s
      timeout: 5s
      retries: 5
    networks:
      - aiometadata

networks:
  pangolin_frontend:
    external: true
  aiometadata:
    external: true
```

Env values:

- `ADMIN_KEY=` your dashboard admin password
- `ADDON_PASSWORD=` password for addon config
- `REDIS_URL=redis://aiometadata_redis:6379`
- `HOST_NAME=aiometadata.yourdomain.com` — no `https://`
- `DATABASE_URI=sqlite://addon/data/db.sqlite`

Public Resource: host `aiometadata`, port `3232`. Access Rules, in order:

1. **Pass to Auth** — Path — `*/configure/*`
2. **Bypass Auth** — Path — `stremio/*`
3. **Bypass Auth** — Path — `poster/*`
4. **Bypass Auth** — Path — `resize-image/*`
5. **Bypass Auth** — Path — `api/image/*`
6. **Bypass Auth** — Path — `logo.png`

If you enable the built-in image cache, add **Bypass Auth** — Path — `/poster-cache/*` too.

In `https://aiometadata.yourdomain.com/dashboard` (log in with `ADMIN_KEY`):

- **Settings -> Comprehensive Warming:** switch Warmup Mode to **Comprehensive**, paste the addon UUID, save. Run it once under **Ops**.
- **Settings -> Image cache:** enable **Built-In Image Cache**; set **Image cache max size**; optionally cache backgrounds, landscape posters, logos, episode thumbnails. Click **Restart now** when prompted. This stores images on your VPS and uses storage.
- **Cinemeta:** disable it via [cinebye](https://cinebye.elfhosted.com/) if you use Stremio, drag AIOMetadata above Cinemeta, then **Sync to Stremio** and restart the client.

## when something breaks

Check Pangolin:

```bash
docker compose -f /opt/pangolin/docker-compose.yml ps
docker compose -f /opt/pangolin/docker-compose.yml logs --tail 50
```

Check Dockhand:

```bash
docker compose -f /opt/dockhand/docker-compose.yml ps
docker compose -f /opt/dockhand/docker-compose.yml logs --tail 50
```

If Dockhand complains that `pangolin_frontend` doesn't exist, Pangolin isn't running or didn't finish setting up.

Safe to re-run the script too. It skips an existing Pangolin install in `/opt/pangolin` and won't overwrite `/opt/dockhand/docker-compose.yml`. Set `PANGOLIN_DIR` if Pangolin lives somewhere else.
