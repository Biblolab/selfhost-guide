---
sidebar_position: 0
title: start here
slug: /
---

# Selfhost Guide

First of all, welcome. If you're reading this you probably want to run a few apps on your own VPS without spending the rest of the night copying compose files into a terminal. That's exactly what this is for.

The plan is pretty simple. We start with a blank VPS, install Pangolin and Dockhand once, and after that most of the day-to-day stuff happens from your phone with Pangodroid and Dockdroid. You will still need the terminal for the first part, unfortunately. There's no way around that yet, so I've kept it as short as possible.

Here's the rough path:

1. Get a VPS
2. Install Pangolin
3. Install Dockhand
4. Use Pangodroid to finish Pangolin setup and add your resources
5. Use Dockdroid to add stacks, templates, backups and everything else

If you've never touched Docker before, don't worry. You don't need to understand everything in here to get a working setup. The installer does the boring parts, and the apps handle most of the rest.

## The guides

- [VPS guide](./vps-guide.md) - getting the free Oracle VPS, SSH, firewall and Docker
- [Apps guide](./apps-guide.md) - setting up Pangolin and Dockhand and connecting the two phone apps

## The installer

I wrote a script for the Pangolin and Dockhand part so you don't have to copy compose files by hand. It runs the official Pangolin installer, waits until Pangolin is actually healthy, waits for you to finish the initial setup, and then installs Dockhand on the `pangolin_frontend` network.

[install-script/pangolin-dockhand-install-script.sh](https://github.com/Biblolab/selfhost-guide/blob/main/install-script/pangolin-dockhand-install-script.sh)

## The apps

- [Pangodroid](https://github.com/Biblolab/Pangodroid/releases/latest) - setting up Pangolin, adding resources and rules, checking request logs
- [Dockdroid](https://github.com/Biblolab/Dockdroid/releases/latest) - stacking apps, templates, backups, logs and updates

Both are open source.
