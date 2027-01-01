---
sidebar_position: 2
title: apps guide
slug: /apps-guide
---

# Apps Guide

Alright, so you've got a VPS and you're ready to actually put some apps on it.

The normal way to do this is to SSH in, paste a compose file, fix the environment variables, run it, find out you forgot a volume, fix it again, and repeat for every single app. This guide takes a different route. We install Pangolin and Dockhand once, then most of your apps, backups, rules and updates can be handled from your phone using **Pangodroid** and **Dockdroid**.

Before we start, here's what each piece actually does, because it makes the rest way less confusing:

- **Pangolin** is the front door. It handles HTTPS, the login screen and routing `something.yourdomain.com` to the right container.
- **Dockhand** is the Docker manager. It runs stacks, shows containers, handles updates and backups, and gives the apps an API to talk to.
- **Pangodroid** talks to Pangolin. You can use it to finish Pangolin's first-time setup, create resources, add targets, manage rules and look through request logs.
- **Dockdroid** talks to Dockhand. It's where you browse templates, create stacks, edit files, check logs and set up backups.

## What you need

- A VPS. If you don't have one yet, the [VPS guide](./vps-guide.md) goes through the free Oracle Cloud one from start to finish.
- A domain. A cheap one is fine. You just need to be able to edit its DNS records.
- `pangolin.yourdomain.com` pointing at your VPS IP, and ideally a wildcard `*` record pointing at the same IP so that `dockhand.yourdomain.com` and any other subdomain works without adding records every time.
- Ports `80` and `443` open in both your VPS provider's firewall and UFW.
- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) and [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) installed on your phone.

You don't need to install Docker first. If it's missing, the script will ask if you want it installed.

:::tip DNS records
If you're using Cloudflare, leave the proxy **off** (grey cloud) for these records. Pangolin handles its own HTTPS and certificates, and Cloudflare's proxy gets in the way of that.
:::

## 1. Run the installer

SSH into your VPS and run these two commands:

```bash
curl -fsSL https://raw.githubusercontent.com/Biblolab/selfhost-guide/main/install-script/pangolin-dockhand-install-script.sh -o /tmp/pangolin-dockhand-install-script.sh
sudo bash /tmp/pangolin-dockhand-install-script.sh
```

Don't pipe this one into `sudo bash` directly. The script asks you questions and piping it breaks the input, so download it first and then run the file.

The script will check a few things before touching anything. It looks at your OS, checks whether ports 80 and 443 are free, makes sure Docker and the Compose plugin are installed, and offers to install Docker if they aren't. If it finds a running stack in `/opt/docker`, it asks whether you want to stop it first. It won't stop anything without asking.

After that it downloads and runs the **official Pangolin installer**. Use `/opt/pangolin` when it asks where to install. If you pick a different directory that's fine too, the script will ask you where it went once the installer finishes.

A few answers for the Pangolin installer, in case you're not sure:

- **Enterprise:** yes. It's free for personal use and you'll want it later.
- **PostgreSQL:** no. The default database is fine for this.
- **Domain:** your actual domain. Double check it, because a typo here is annoying to fix later.
- **Pangolin subdomain:** just press Enter. The default `pangolin.yourdomain.com` is what we want.
- **Email:** a real email you can access. It's used for Let's Encrypt.
- **Gerbil:** yes.
- **SMTP:** no.
- **IPv6:** no, unless you actually know you have IPv6 set up.
- **Geo-block:** yes.
- **Docker:** yes.

When the installer finishes, it prints a setup token. Save that for the next step. If you lose it, you can get it again with:

```bash
docker compose -f /opt/pangolin/docker-compose.yml logs pangolin
```

Once the installer exits, our script waits until Pangolin is actually up and the `pangolin_frontend` Docker network exists. Then it **stops on purpose** and waits for you.

## 2. Finish Pangolin's first-run setup

Don't skip this part, the script is waiting for you to do it.

You can do this either in your browser or with **Pangodroid**. Both work fine. The browser way is what most people will use first, but Pangodroid is handy if you want to do it from your phone.

If you use the browser:

1. Open `https://pangolin.yourdomain.com`
2. Paste the setup token from the installer
3. Create your admin account and log in
4. Create an organization. The name doesn't matter, just pick something you'll recognize
5. When it asks for a site, choose **Local**, name it `VPS`, and create it

If you use **Pangodroid**:

1. Open the app and choose the setup option
2. Enter `https://pangolin.yourdomain.com`
3. Paste the setup token
4. Enter the admin email and password you want, the organization name, and `VPS` as the site name
5. The app creates the organization, the local site and its own API key

If the Pangolin page doesn't load, don't panic. It usually comes down to one of three things: the DNS record still points somewhere else, ports 80/443 aren't actually open, or the domain was typed wrong during the installer. Certificates can also take a minute or two to issue on the first run.

Once you're done, go back to the terminal and press Enter. The script will now write `/opt/dockhand/docker-compose.yml` and start Dockhand and its socket proxy.

## 3. Expose Dockhand through Pangolin

Dockhand is running now, but it's not reachable from the outside yet. We need to make a Pangolin resource for it, just like you'll do for every other app later.

In the browser, go to **Pangolin → Resources → Public → Add** and fill it in like this:

- **Name:** `Dockhand`
- **Subdomain:** `dockhand`
- **Domain:** your domain
- **Target host:** `dockhand`
- **Target port:** `3000`
- **Auth:** on

Or do it from **Pangodroid**: go to **Resources**, tap the add button, and use the same values. Choose the `VPS` site, set the target host to `dockhand` and port to `3000`.

Now open `https://dockhand.yourdomain.com`. You should get the Dockhand welcome screen.

## 4. Finish Dockhand setup

The first time you open Dockhand it shows a quick intro. Dismiss it and head to **Settings → Environments → Add**:

- **Name:** `VPS` (or anything else you like)
- **Connection type:** **Direct Connection**
- **Host:** `socket-proxy`
- **Port:** `2375`
- Tick **Scheduled update check** and **Automatic image pruning**
- Set your timezone
- Click **Test Connection**, it should say Connected
- Save it

You might be wondering why the host is `socket-proxy` instead of the Docker socket. That's on purpose. The socket proxy sits in front of `/var/run/docker.sock` and only exposes the Docker API actions Dockhand actually needs, instead of giving it the raw socket. Both containers are on a private network, so Dockhand reaches the proxy at `socket-proxy:2375`.

Once the environment is saved, click **Containers** and you should see everything running.

While you're in settings, it's a good idea to turn on Dockhand's own login too. Go to **Settings → Authentication**, create a user and log in. Pangolin already protects the page, but having Dockhand's own login is nice if you ever reach it another way.

## 5. Create a Dockhand API token

Dockdroid talks to Dockhand through its API, so it needs a token.

Click your profile picture or avatar in Dockhand, go to **API tokens**, and hit **Generate token**. Give it a name like `Dockdroid` and copy the `dh_...` value it gives you.

Make sure you copy it right then, because Dockhand only shows it once.

## 6. Connect Dockdroid

Open **Dockdroid** and enter:

- **Server:** `https://dockhand.yourdomain.com`
- **Token:** the `dh_...` token you just copied

That's it. Once it connects, open **Stacks → Templates** to browse the templates from your enabled Dockhand sources and deploy one, or use **Create Stack → Import from GitHub** and paste a public repo link. The import finds the compose file and `.env` example and fills the stack for you.

## 7. What now?

From here it's up to you:

- Add a stack from Dockhand or Dockdroid
- Create a Pangolin resource for the new app in Pangolin or Pangodroid
- Point the resource target at the container name and port the app uses
- If something gets blocked, open **Requests** in Pangodroid. It shows you why the request was blocked and can suggest a bypass rule for you
- Set up backups and schedules in **Dockdroid → Automations**

If you made it this far, that's the annoying part done. You can close the terminal now.

## If something breaks

Check Pangolin first:

```bash
docker compose -f /opt/pangolin/docker-compose.yml ps
docker compose -f /opt/pangolin/docker-compose.yml logs --tail 50
```

Then Dockhand:

```bash
docker compose -f /opt/dockhand/docker-compose.yml ps
docker compose -f /opt/dockhand/docker-compose.yml logs --tail 50
```

If Dockhand complains that it can't find the `pangolin_frontend` network, Pangolin isn't finished yet or isn't running. Dockhand needs to join that network to be reachable by Pangolin.

You can also just run the installer script again. It skips Pangolin if it's already installed, and it won't overwrite an existing `/opt/dockhand/docker-compose.yml`.
