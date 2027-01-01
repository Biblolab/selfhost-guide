---
sidebar_position: 2
title: apps guide
slug: /apps-guide
---

# apps guide

ok so normally adding an app means ssh, paste compose, edit .env, repeat. this is the other way. set up pangolin and dockhand once, then do most of it from your phone.

what's doing what:

- **pangolin** is the front door with https and login
- **dockhand** is the docker manager
- **Pangodroid** is for setting up pangolin and adding resources + rules
- **Dockdroid** is for stacks, templates, backups and logs

## stuff you need

- a vps, the [vps guide](./vps-guide.md) covers the oracle free one
- a domain
- `pangolin.yourdomain.com` pointing at the vps ip
- ports `80` and `443` open in oracle and ufw
- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) and [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) on your phone

you don't need docker first, the script asks if you want it installed.

## 1. run the script

on the vps:

```bash
curl -fsSL https://raw.githubusercontent.com/Biblolab/selfhost-guide/main/install-script/pangolin-dockhand-install-script.sh -o /tmp/pangolin-dockhand-install-script.sh
sudo bash /tmp/pangolin-dockhand-install-script.sh
```

don't do `curl ... | sudo bash` with this one. it asks questions and piping it breaks that. download it and run the file.

it checks the os, ports and docker, then starts the **official pangolin installer**. use `/opt/pangolin` when it asks where to install. if you pick another folder it's fine, the script will ask where it went afterwards.

when the official installer finishes, the script waits until pangolin is actually up and `pangolin_frontend` exists. then it **stops and waits for you**.

## 2. finish pangolin first-run setup

it's waiting here on purpose.

you need the setup token from the pangolin installer output. if you missed it:

```bash
docker compose -f /opt/pangolin/docker-compose.yml logs pangolin
```

you can do the setup in the browser or in **Pangodroid**.

browser: open `https://pangolin.yourdomain.com`, paste the setup token, make the admin account, create an org, then add a site, pick **Local** and call it `VPS`.

Pangodroid: open the app, choose setup, enter `https://pangolin.yourdomain.com` and the setup token, then your admin email/password, org name and site name `VPS`. the app creates the org, the local site and its own api key.

when you're done, go back to the terminal and press enter. it installs dockhand next.

## 3. expose dockhand

dockhand is running now but it's not public yet. make a resource for it.

in pangolin: **Resources -> Public -> Add**

- name: `Dockhand`
- subdomain: `dockhand`
- domain: your domain
- target host: `dockhand`
- target port: `3000`
- auth: on

or in **Pangodroid**: **Resources -> +** and use the same values. site is `VPS`, target host is `dockhand`, port `3000`.

then open `https://dockhand.yourdomain.com`.

## 4. finish dockhand

first time you open it, do the intro thing then add the environment:

**Settings -> Environments -> Add**

- name: `VPS`
- connection type: **Direct Connection**
- host: `socket-proxy`
- port: `2375`
- tick scheduled update check and automatic image pruning
- timezone: yours
- save / test connection

dockhand should show your containers and stacks after that.

if you want dockhand's own login too, **Settings -> Authentication**, make a user, then log in. probably worth doing.

## 5. get the dockhand api token

click your profile/avatar in dockhand -> **API tokens** -> **Generate token**. copy the `dh_...` value, it's only shown once.

## 6. connect Dockdroid

open **Dockdroid**:

- server: `https://dockhand.yourdomain.com`
- token: the `dh_...` token

that's it. from here you can use **Stacks -> Templates** for dockhand's app templates, or **Create Stack -> Import from GitHub** and paste a public repo link. it finds the compose file and `.env` example and fills the stack for you.

## 7. then what

- add stacks from dockhand or dockdroid
- add another pangolin resource for the new app, either in pangolin or Pangodroid
- point the target at the container name and port
- if something gets blocked check requests in Pangodroid
- backups and schedules are in **Dockdroid -> Automations**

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

if dockhand complains about the network, pangolin isn't done or isn't running. it needs `pangolin_frontend`.

you can run the script again too. it skips pangolin if it's already there and won't overwrite an existing `/opt/dockhand/docker-compose.yml`.
