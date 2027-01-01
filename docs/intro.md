---
sidebar_position: 0
title: start here
slug: /
---

# selfhost guide

Two ways to run self-hosted apps and manage them from your phone.

## option 1: vps or home server

Full setup with Pangolin, HTTPS, and Dockhand. Needs a server with a public IP and ports `80`/`443`.

- [vps guide](./vps-guide.md) - get the free Oracle VPS up, SSH in, firewall, Docker
- [apps guide](./apps-guide.md) - install Pangolin and Dockhand, then hook up Pangodroid and Dockdroid

## option 2: no vps or computer? use your phone (beta)

No server and no root. Vmdroid runs an Ubuntu 24.04 VM on an Android phone, with Docker, `socket-proxy`, and Dockhand on localhost. Optional Tailscale inside the VM gets you in from other devices.

- [phone guide (beta)](./phone-guide.md) - unrooted phone setup with Vmdroid and Dockdroid

## install script

Runs the official Pangolin installer, waits until it's healthy and you finish first-run setup, then drops Dockhand onto `pangolin_frontend`.

[pangolin-dockhand-install-script.sh](https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh)

## phone apps

- [Vmdroid](https://github.com/Biblolab/Vmdroid/releases/latest) - run Ubuntu 24.04, Docker, and Dockhand in a VM on an unrooted Android phone (beta)
- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) - manage Pangolin resources, rules, and request logs
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) - manage Docker stacks, templates, backups, and logs
