---
sidebar_position: 0
title: start here
slug: /
---

# selfhost guide

Setup for running self-hosted apps on an Oracle Cloud VPS and managing everything from your phone.

- [vps guide](./vps-guide.md) - get the free Oracle VPS up, SSH in, firewall, Docker
- [apps guide](./apps-guide.md) - install Pangolin and Dockhand, then hook up Pangodroid and Dockdroid

## install script

Runs the official Pangolin installer, waits until it's healthy and you finish first-run setup, then drops Dockhand onto `pangolin_frontend`.

[pangolin-dockhand-install-script.sh](https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh)

## phone apps

- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) - manage Pangolin resources, rules, and request logs
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) - manage Docker stacks, templates, backups, and logs
