---
sidebar_position: 2
title: apps guide
slug: /apps-guide
---

# apps guide

ok so this is the new way. instead of pasting compose files into the terminal for every app, you install pangolin and dockhand once, then do the rest from your phone with **Pangodroid** and **Dockdroid**.

what you end up with:

- **Pangolin** as the front door with https and login
- **Dockhand** managing docker
- **Pangodroid** for pangolin setup, resources, targets, rules and logs
- **Dockdroid** for stacks, templates, backups, logs and updates

## what you need

- a vps. the [vps guide](./vps-guide.md) walks through the oracle free one
- a domain
- `pangolin.yourdomain.com` pointing to the vps ip in dns
- ports `80` and `443` open in oracle and in ufw
- your phone with the two apps installed:
  - [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest)
  - [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest)

you don't need docker installed before starting, the script offers to install it if it's missing.

## 1. run the installer

on the vps:

```bash
curl -fsSL https://raw.githubusercontent.com/Biblolab/selfhost-guide/main/install-script/pangolin-dockhand-install-script.sh -o /tmp/pangolin-dockhand-install-script.sh
sudo bash /tmp/pangolin-dockhand-install-script.sh
```

don't pipe it with `curl ... | sudo bash`, it asks questions and that breaks stdin. download it and run it from the file.

what the script does:

- checks the os, ports and docker. offers to install docker if it's missing
- if `/opt/docker` is running it asks if you want to stop it first, it won't touch it on its own
- starts the **official pangolin installer** for you
- waits until pangolin is actually up and `pangolin_frontend` exists
- **stops and waits** while you finish pangolin's first-run setup
- then writes `/opt/dockhand/docker-compose.yml` and starts dockhand + socket-proxy
- prints the last few steps for you

when the official pangolin installer asks for the directory, use `/opt/pangolin`. if you pick somewhere else the script will ask where it went afterwards.

## 2. finish pangolin first-run setup

the script pauses here on purpose.

you can do this in the browser or with **Pangodroid**. either way you need the setup token from the pangolin installer output (if you missed it, run `docker compose -f /opt/pangolin/docker-compose.yml logs pangolin`).

if you use the browser:

1. open `https://pangolin.yourdomain.com`
2. paste the setup token
3. make the admin account
4. create an organization
5. add a site, choose **Local**, name it `VPS`

if you use **Pangodroid**:

1. open the app and choose setup
2. enter `https://pangolin.yourdomain.com`
3. paste the setup token
4. enter your admin email + password, org name and site name `VPS`
5. the app creates the org, local site and its own api key

when you're done, go back to the terminal and press enter. the script installs dockhand next.

## 3. expose dockhand in pangolin

dockhand is running but it's not public yet. make a resource for it.

in the browser: **Pangolin -> Resources -> Public -> Add**:

- name: `Dockhand`
- subdomain: `dockhand`
- domain: your domain
- target host: `dockhand`
- target port: `3000`
- auth: on

or in **Pangodroid**: **Resources -> +** and use the same values. domain should be the one you added in pangolin, site is `VPS`, target host is `dockhand` and port is `3000`.

then open `https://dockhand.yourdomain.com`.

## 4. finish dockhand

first time you open it, go through the intro and configure the environment:

**Settings -> Environments -> Add**

- name: `VPS`
- connection type: **Direct Connection**
- host: `socket-proxy`
- port: `2375`
- tick scheduled update check and automatic image pruning
- timezone: yours
- save / test connection

dockhand should now show your containers and stacks.

if you want dockhand's own login on as well (not a bad idea): **Settings -> Authentication**, make your user, then log in.

## 5. get your dockhand api token

in dockhand click your profile/avatar -> **API tokens** -> **Generate token**. copy the `dh_...` value, it's only shown once.

## 6. connect Dockdroid

open **Dockdroid**:

- server: `https://dockhand.yourdomain.com`
- token: the `dh_...` token

done. now you can use **Stacks -> Templates** to add apps from dockhand's catalogs, or **Create Stack -> Import from GitHub** to paste a public repo link and let it find the compose file and `.env` example.

## 7. then what

- add a stack with dockhand/dockdroid
- make another pangolin resource for it in pangodroid (or pangolin)
- point the resource target at the container name and port
- check requests in pangodroid if something gets blocked
- backups and schedules are under **Dockdroid -> Automations**

## if something breaks

pangolin:

```bash
docker compose -f /opt/pangolin/docker-compose.yml ps
docker compose -f /opt/pangolin/docker-compose.yml logs --tail 50
```

dockhand:

```bash
docker compose -f /opt/dockhand/docker-compose.yml ps
docker compose -f /opt/dockhand/docker-compose.yml logs --tail 50
```

if dockhand says the network is missing, pangolin isn't finished or isn't running. the network it needs is `pangolin_frontend`.

you can run the installer script again too. it skips pangolin if it's already installed and doesn't overwrite an existing `/opt/dockhand/docker-compose.yml`.
