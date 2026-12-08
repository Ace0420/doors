#!/bin/bash
# Doors build script: runs inside the image build and customises the base system.

set -ouex pipefail

# Copy Doors' own files (configs, branding) from system_files/ into the image
cp -avf "/ctx/system_files"/. /

### Windows app support
# Wine runs Windows programs. It comes from the Fedora repos.
dnf5 install -y wine

### App store
# Make sure Flathub (the main free Linux app store) is set up for everyone.
mkdir -p /etc/flatpak/remotes.d
curl -fsSL https://dl.flathub.org/repo/flathub.flatpakrepo -o /etc/flatpak/remotes.d/flathub.flatpakrepo

### Handy extras
dnf5 install -y tmux

systemctl enable podman.socket
