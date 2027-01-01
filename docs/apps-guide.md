---
sidebar_position: 2
title: apps guide
slug: /apps-guide
---

# apps guide

Install Pangolin and Dockhand once. After that, use **Pangodroid** for Pangolin and **Dockdroid** for Docker.

## what each piece does

- **Pangolin** - HTTPS, login, routes each subdomain to the right container
- **Dockhand** - runs stacks and containers, handles updates and backups
- **Pangodroid** - Pangolin setup, resources, targets, rules, request logs
- **Dockdroid** - stacks, templates, backups, logs, container actions

## requirements

- A VPS, see the [vps guide](./vps-guide.md)
- A domain
- `pangolin.yourdomain.com` pointing at the VPS IP
- A wildcard `*` record pointing at the VPS IP, so `dockhand.yourdomain.com` and other subdomains work without new records
- Ports `80` and `443` open in both the provider firewall and UFW
- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) and [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) on your phone

Cloudflare: leave the proxy off (grey cloud). Pangolin handles its own HTTPS and certificates.

Docker does not need to be installed first. The script offers to install it if it's missing.

## 1. run the installer

```bash
curl -fsSL https://raw.githubusercontent.com/Biblolab/selfhost-guide/main/install-script/pangolin-dockhand-install-script.sh -o /tmp/pangolin-dockhand-install-script.sh
sudo bash /tmp/pangolin-dockhand-install-script.sh
```

Download and run it from the file. Piping it into `sudo bash` breaks the prompts.

The script:

- checks the OS, ports `80`/`443` and Docker, and offers to install Docker if needed
- asks before stopping a running stack in `/opt/docker`
- runs the official Pangolin installer
- waits for Pangolin to be healthy and `pangolin_frontend` to exist
- waits for Pangolin first-run setup
- writes `/opt/dockhand/docker-compose.yml` and starts Dockhand and `socket-proxy`

Use `/opt/pangolin` when the Pangolin installer asks for a directory. If you use another directory, the script asks where it went.

Pangolin installer answers if needed:

- Enterprise: yes, free for personal use
- PostgreSQL: no
- Domain: your domain
- Pangolin subdomain: Enter, so it uses `pangolin.yourdomain.com`
- Email: a real email for Let's Encrypt
- Gerbil: yes
- SMTP: no
- IPv6: no, unless you have it
- Geo-block: yes
- Docker: yes

The installer prints a setup token at the end. If you lose it:

```bash
docker compose -f /opt/pangolin/docker-compose.yml logs pangolin
```

## 2. finish Pangolin first-run setup

The script waits here until you press Enter.

Browser:

1. Open `https://pangolin.yourdomain.com`
2. Paste the setup token
3. Create the admin account and log in
4. Create an organization
5. Add a site, choose **Local**, name it `VPS`

Pangodroid:

1. Open setup
2. Enter `https://pangolin.yourdomain.com`
3. Paste the setup token
4. Enter the admin email and password, organization name and site name `VPS`
5. The app creates the organization, local site and its own API key

If the page does not load, check DNS, the domain entered in the installer, and ports `80`/`443`. Certificates can take a minute or two on the first run.

Go back to the terminal and press Enter. The script now installs Dockhand.

## 3. expose Dockhand

In Pangolin, go to **Resources → Public → Add**:

- Name: `Dockhand`
- Subdomain: `dockhand`
- Domain: your domain
- Target host: `dockhand`
- Target port: `3000`
- Auth: on

Or in **Pangodroid**: **Resources → add**, with the same values, site `VPS`.

Open `https://dockhand.yourdomain.com`.

## 4. finish Dockhand

Open the app, dismiss the intro, then go to **Settings → Environments → Add**:

- Name: `VPS`
- Connection type: **Direct Connection**
- Host: `socket-proxy`
- Port: `2375`
- Enable **Scheduled update check** and **Automatic image pruning**
- Set your timezone
- Click **Test Connection**, then save

`socket-proxy` only exposes the Docker API actions Dockhand needs, instead of giving it the raw `/var/run/docker.sock`. Both containers share a private network.

**Containers** should now show what's running.

Optional but recommended: enable Dockhand's own login under **Settings → Authentication**.

## 5. get a Dockhand API token

Profile/avatar → **API tokens** → **Generate token**. Name it `Dockdroid` and copy the `dh_...` value. It is only shown once.

## 6. connect Dockdroid

- Server: `https://dockhand.yourdomain.com`
- Token: your `dh_...` token

Use **Stacks → Templates** to deploy from Dockhand's template catalogs, or **Create Stack → Import from GitHub** to import a public repo's compose file and `.env` example.

## 7. after that

- Add stacks in Dockhand or Dockdroid
- Add a Pangolin resource for each app, in Pangolin or Pangodroid
- Point the target at the container name and port
- If a request is blocked, check **Requests** in Pangodroid and add a rule if needed
- Backups and schedules are in **Dockdroid → Automations**

## if something breaks

Pangolin:

```bash
docker compose -f /opt/pangolin/docker-compose.yml ps
docker compose -f /opt/pangolin/docker-compose.yml logs --tail 50
```

Dockhand:

```bash
docker compose -f /opt/dockhand/docker-compose.yml ps
docker compose -f /opt/dockhand/docker-compose.yml logs --tail 50
```

If Dockhand says `pangolin_frontend` is missing, Pangolin is not running or did not finish installing.

The script can be run again. It skips an existing Pangolin install and does not overwrite `/opt/dockhand/docker-compose.yml`.
