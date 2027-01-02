---
sidebar_position: 3
title: phone guide (beta)
slug: /phone-guide
---

# phone guide (beta)

**beta / work in progress.** Vmdroid v0.2.x is still being tested, and the one-step stack setup is not finished yet.

No VPS, no computer, no root. Vmdroid runs an Ubuntu 24.04 VM on an Android phone. Docker runs your stacks inside the VM, with Dockhand on `http://127.0.0.1:3000` from the phone and Dockdroid managing it. Add Tailscale inside the VM only if you want to reach it from other devices.

No public IP, no port forwarding, no Cloudflare Tunnel.

## what you need

- Android phone (arm64, Android 8+), ideally a spare one you can leave plugged in
- [Vmdroid](https://github.com/Biblolab/Vmdroid/releases/latest)
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest)
- free storage: ~167 MB download, 6 GB VM disk, plus Docker images
- optional: a Tailscale account for other devices

## 1. install Vmdroid

Install the Vmdroid APK and open it.

## 2. grant the VM permissions

1. **Grant over Wireless debugging** -> **Developer options** -> enable **Wireless debugging**.
2. Tap **Pair device with pairing code**. Enter the popup's `IP:Port` and pairing code in Vmdroid, then **Pair & grant**.
3. If auto-discovery fails, enter the `IP:Port` from the main Wireless debugging screen in the fallback field and **Connect & grant**.
4. Tap **Recheck AVF** until both permissions show granted.

No PC needed. After an app update, Recheck AVF reconnects with the saved key.

## 3. start the VM

1. **VM assets** -> **Download all** -> wait for all four green checks.
2. Tap **Start**. First boot under software emulation takes a few minutes.
3. Open **Terminal**. When `vmdroid login:` appears:
   - type `root` -> **Send**
   - type `vmdroid` -> **Send** (password stays hidden)
4. You should see `root@vmdroid:~#`.

## 4. install Docker + Dockhand (temporary beta step)

The current VM image is plain Ubuntu. Until the one-step setup lands, run these in the Vmdroid Terminal — one line at a time, paste and tap **Send**.

Install Docker:

```bash
curl -fsSL https://get.docker.com | sh
```

Create the private network and start `socket-proxy` and Dockhand:

```bash
docker network create dockhand
```

```bash
docker run -d --name socket-proxy --restart unless-stopped --network dockhand -v /var/run/docker.sock:/var/run/docker.sock:ro -e CONTAINERS=1 -e IMAGES=1 -e NETWORKS=1 -e VOLUMES=1 -e EVENTS=1 -e POST=1 -e DELETE=1 -e INFO=1 -e SYSTEM=1 -e ALLOW_START=1 -e ALLOW_STOP=1 -e ALLOW_RESTARTS=1 -e EXEC=1 tecnativa/docker-socket-proxy
```

```bash
docker run -d --name dockhand --restart unless-stopped --network dockhand -p 3000:3000 -v /opt/dockhand/data:/opt/dockhand/data -e DOCKER_HOST=tcp://socket-proxy:2375 -e DATA_DIR=/opt/dockhand/data -e TZ=UTC fnsys/dockhand:latest
```

Open `http://127.0.0.1:3000` on the phone. In Dockhand:

- **Settings -> Environments -> Add**: Direct Connection, host `socket-proxy`, port `2375`, test and save.
- Turn on Dockhand authentication under **Settings -> Authentication**.
- Profile/avatar -> **API tokens** -> generate a token named `Dockdroid`, copy the `dh_...` token.

## 5. connect Dockdroid

In Dockdroid:

- Server: `http://127.0.0.1:3000`
- Token: the `dh_...` token

That's it for on-phone use. It works with Wi-Fi and mobile data off — Dockdroid talks straight to Dockhand on the phone's loopback.

## adding a new service

Deploy the stack in Dockhand or Dockdroid. Bind the service to a loopback port inside the VM with `ports:`:

```yaml
services:
  aiostreams:
    image: ghcr.io/viren070/aiostreams:latest
    container_name: aiostreams
    restart: unless-stopped
    ports:
      - "3001:3000"
    env_file:
      - .env
    volumes:
      - /opt/dockhand/data/aiostreams:/app/data
```

AIOStreams env values:

- `BASE_URL=http://127.0.0.1:3001` — change to the URL you actually use
- `AIOSTREAMS_AUTH=user:pass` — pick your own login
- `SECRET_KEY=` 64 hex chars — generate with `openssl rand -hex 32`

Open `http://127.0.0.1:3001` on the phone via Vmdroid's forwarded port.

Vmdroid 0.2.1 only forwards phone ports `2222`, `3000`, `8080`, and `8443`; other ports need `tailscale serve` for now or future configurable forwarding.

AIOMetadata: map `3232:3232`, local `http://127.0.0.1:3232`; keep its Redis container internal. Env values:

- `ADMIN_KEY=` your dashboard admin password
- `ADDON_PASSWORD=` password for addon config
- `REDIS_URL=redis://aiometadata_redis:6379`
- `HOST_NAME=127.0.0.1:3232` — or your Tailscale hostname, no `https://`
- `DATABASE_URI=sqlite://addon/data/db.sqlite`

Same dashboard settings as the VPS track: `/dashboard` -> **Settings -> Comprehensive Warming** (Comprehensive, paste UUID), and **Settings -> Image cache** (enable Built-In Image Cache, set max size, Restart now). Image cache uses phone storage.

No Pangolin access rules on this path; AIOStreams uses its own `AIOSTREAMS_AUTH`.

For other devices, give each service its own HTTPS port so services that expect `/` don't break on subpaths:

```bash
tailscale serve --bg --https=8443 http://127.0.0.1:3001
```

That gives `https://<machine>.<tailnet>.ts.net:8443`; set `BASE_URL` to that. Tailscale Serve accepts HTTPS ports `443`, `8443`, and `10000`. Example for AIOMetadata: `tailscale serve --bg --https=10000 http://127.0.0.1:3232`.

## optional: reach it from other devices

Do this only if you want your laptop or another phone to reach Dockhand.

Inside the Vmdroid Terminal:

```bash
curl -fsSL https://tailscale.com/install.sh | sh
```

```bash
tailscale up
```

Open the printed login link in the phone browser and sign in. Then expose Dockhand inside your tailnet:

```bash
tailscale serve --bg 3000
```

It prints an `https://<machine>.<tailnet>.ts.net` URL. Install Tailscale on the other device, sign into the same tailnet, and open that URL. If Dockdroid refuses `http://127.0.0.1:3000`, use this HTTPS URL as the server instead.

This is private access, not public hosting: other devices need Tailscale. No custom domain, no Funnel/public sharing, no Cloudflare Tunnel on this path.

## gotchas

- **beta:** commands and onboarding will change during v0.2.x testing. If something breaks, **Diagnostics -> Copy logs** in Vmdroid.
- **battery and heat:** set Vmdroid's battery to **Unrestricted** (Settings -> Apps -> Vmdroid -> Battery). A spare phone left plugged in is recommended for 24/7. Expect it to run warm.
- **storage:** the VM image is 6 GB plus Docker images. Keep plenty of free space; **Download all** replaces old Alpine assets with the Ubuntu ones.
- **offline:** local use needs no internet. Pulling images and the Tailscale login need a connection.
- **no public IP:** the VM is not reachable from the internet by itself. Use Tailscale for your own devices.
- **no Pangolin/Traefik/Caddy here:** those are the VPS path. On the phone path Dockhand is on `127.0.0.1:3000` and Tailscale Serve handles HTTPS for remote access.
