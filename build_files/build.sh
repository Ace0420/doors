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

### Security hardening
# See "Security" in README.md for what these do and how to loosen them.

## Firewall: block connections that other computers start.
# The Doors zone lives in system_files/usr/lib/firewalld/zones/doors.xml.
# It only lets in network setup (DHCPv6) and printer/device discovery (mDNS).
if ! command -v firewall-offline-cmd >/dev/null; then
    echo "firewalld is missing from the base image, so Doors would have no firewall" >&2
    exit 1
fi
base_zone="$(firewall-offline-cmd --get-default-zone)"
echo "Base image default firewall zone: ${base_zone}"
firewall-offline-cmd --zone="${base_zone}" --list-all || true
firewall-offline-cmd --set-default-zone=doors
test "$(firewall-offline-cmd --get-default-zone)" = "doors"
firewall-offline-cmd --zone=doors --list-all
systemctl enable firewalld.service

## Printers: no automatic adding of printers found on the network.
# cups-browsed is the part of the print system that had the serious 2024 flaw
# (CVE-2024-47176). Normal printing and printers you add yourself still work.
if [ -e /usr/lib/systemd/system/cups-browsed.service ]; then
    echo "Base image cups-browsed state: $(systemctl is-enabled cups-browsed.service || true)"
    systemctl disable cups-browsed.service
else
    echo "Base image has no cups-browsed, nothing to turn off"
fi

# The print service itself must only listen on this computer, never the network.
if [ -f /etc/cups/cupsd.conf ]; then
    listen_lines="$(grep -E '^[[:space:]]*(Listen|Port)[[:space:]]' /etc/cups/cupsd.conf || true)"
    echo "Print service listen settings:"
    echo "${listen_lines}"
    network_lines="$(echo "${listen_lines}" |
        grep -vE '^[[:space:]]*Listen[[:space:]]+((localhost|127\.0\.0\.1|\[::1\])(:[0-9]+)?|/[^[:space:]]*)[[:space:]]*$' || true)"
    if [ -n "${network_lines}" ]; then
        echo "The print service is set to listen on the network; Doors expects this computer only:" >&2
        echo "${network_lines}" >&2
        exit 1
    fi
fi

## Signed updates: only accept Doors images signed with the Doors key.
# This switches on by itself once the public key is added at
# system_files/etc/pki/containers/doors.pub (see "Image signing" in README.md).
# Until then, nothing changes.
if [ -f /etc/pki/containers/doors.pub ]; then
    mkdir -p /etc/containers/registries.d
    cat >/etc/containers/registries.d/doors.yaml <<'EOF'
docker:
  ghcr.io/ace0420/doors:
    use-sigstore-attachments: true
EOF
    python3 - <<'EOF'
import json, os

path = "/etc/containers/policy.json"
if os.path.exists(path):
    with open(path) as f:
        policy = json.load(f)
else:
    policy = {"default": [{"type": "insecureAcceptAnything"}]}

docker = policy.setdefault("transports", {}).setdefault("docker", {})
docker["ghcr.io/ace0420/doors"] = [
    {
        "type": "sigstoreSigned",
        "keyPath": "/etc/pki/containers/doors.pub",
        "signedIdentity": {"type": "matchRepository"},
    }
]

with open(path, "w") as f:
    json.dump(policy, f, indent=4)
    f.write("\n")
EOF
    cat /etc/containers/policy.json
else
    echo "No Doors signing key yet, so update signature checks stay off"
fi
