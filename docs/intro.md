---
sidebar_position: 0
title: start here
slug: /
---

# selfhost guide

here's how i set up my vps. starts with a fresh oracle server, gets pangolin and dockhand running, then everything after that is done from the phone with Pangodroid and Dockdroid.

you still need the terminal for the start. no way around that yet, but it's one script and then you're done with it.

the order is:

1. get a vps
2. install pangolin
3. install dockhand
4. use Pangodroid to finish pangolin setup and add resources
5. use Dockdroid to add stacks, templates, backups and logs

## guides

- [vps guide](./vps-guide.md) - oracle cloud free vps, ssh, firewall, docker
- [apps guide](./apps-guide.md) - pangolin, dockhand and the two phone apps

## installer

the script runs the official pangolin installer for you, waits until it's healthy, waits for the first-run setup, then installs dockhand on the `pangolin_frontend` network.

[install-script/pangolin-dockhand-install-script.sh](https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh)

## apps

- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) - pangolin setup, resources, rules, request logs
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) - stacks, templates, backups, logs

both are open source.
