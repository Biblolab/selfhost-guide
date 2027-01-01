---
sidebar_position: 0
title: start here
slug: /
---

# selfhost guide

- [vps guide](./vps-guide.md) - oracle cloud vps, ssh, firewall, docker
- [apps guide](./apps-guide.md) - pangolin, dockhand, Pangodroid, Dockdroid

## installer

Runs the official Pangolin installer, waits for Pangolin to be healthy, waits for first-run setup, then installs Dockhand on `pangolin_frontend`.

[install-script/pangolin-dockhand-install-script.sh](https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh)

## apps

- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) - Pangolin setup, resources, rules, request logs
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) - stacks, templates, backups, logs
