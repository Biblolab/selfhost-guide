---
sidebar_position: 0
title: start here
slug: /
---

# selfhost guide

so this is the guide for my setup. fresh vps -> pangolin -> dockhand -> the apps for the rest. you still do the first bit in a terminal, but after that you're not pasting compose files in all day.

the idea:

- get a vps
- install pangolin
- install dockhand
- use Pangodroid to finish pangolin setup and add resources
- use Dockdroid for stacks, templates, backups, whatever

## guides

- [vps guide](./vps-guide.md) - oracle cloud free vps, ssh, firewall, docker
- [apps guide](./apps-guide.md) - pangolin + dockhand and the two phone apps

## installer

i made a script so you don't have to copy the pangolin and dockhand compose files by hand. it runs the official pangolin installer, waits for it, then sets up dockhand.

[install-script/pangolin-dockhand-install-script.sh](https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh)

## apps

- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) - pangolin setup, resources, rules, logs
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) - dockhand stacks, templates, backups, logs

they're both open source.
