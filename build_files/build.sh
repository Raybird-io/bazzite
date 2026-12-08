#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

# Empty mount point for Nix (the Nix store itself lives in /var/home/nix).
# Delete this line if you no longer use Nix at all.
mkdir -p /nix

### Dux Modular Shell (DMS) + companion apps, from Dux Labs' own COPRs
# niri is only here to draw the DMS login screen (the greeter can't run on Umbriel yet).
# After first boot on this image, run once:  dms-greeter install --yes && dms greeter sync
# dux-repo provides quickshell; dms provides the shell itself.
dnf5 -y copr enable duxlabs/dux-repo
dnf5 -y copr enable duxlabs/dms

dnf5 -y install \
    dms \
    dux-greeter \
    niri \
    dux-files \
    dux-search \
    dux-calendar \
    dux-gop \
    matugen \
    cliphist \
    wl-clipboard \
    qt6-qtmultimedia

# Disable the COPRs so they don't stay enabled on the final image
dnf5 -y copr disable duxlabs/dms
dnf5 -y copr disable duxlabs/dux-repo

### From Terra (already configured in Bazzite)
# umbriel-nightly: the compositor. Only nightly builds exist. Also pulls in its
#   screen-sharing portal (xdg-desktop-portal-umbriel-nightly) and xwayland-satellite.
# lact: AMD GPU overclocking, undervolting and fan curves.
dnf5 -y --enablerepo=terra install \
umbriel-nightly \
lact

### Penguin Mail (GTK 4 mail client), from its own signed dnf repo
# Native RPM rather than Flatpak: only the native package can launch Claude Code
# and MCP servers installed on the host (the Flatpak sandbox blocks that).
# The repo is removed afterwards; updates arrive with the daily image rebuild.
curl -fsSL https://c9dev.github.io/penguin-mail/rpm/penguin-mail.repo \
    -o /etc/yum.repos.d/penguin-mail.repo
dnf5 -y install \
penguin-mail
rm -f /etc/yum.repos.d/penguin-mail.repo

### Enable the services that are needed for Umbriel + DMS to work properly
systemctl --global enable umbriel-monitors.service umbriel-resize-on-move.service # Enables my two helper scripts for monitor hotplugging and window resizing
systemctl --global add-wants umbriel-session.target dms.service # Enables DMS itself
systemctl --global add-wants umbriel-session.target oo7-daemon.service # Keyring secrets services for passwords
#### Example for enabling a System Unit File
systemctl enable podman.socket
# LACT's background service, which applies my GPU settings at boot
systemctl enable lactd.service 