# Doors

Doors is a free, open source desktop OS that works like Windows but stays lean. It is built on Fedora Atomic and KDE Plasma, with Wine for Windows apps and Flathub for everything else. No subscriptions, no accounts, and you own it outright.

**Status:** milestone 1, getting a bootable image that runs in a virtual machine. Not ready for daily use.

## How it's built

Everything is built for free on GitHub Actions from the files in this repo:

- `Containerfile` picks the base system (Universal Blue's Fedora Kinoite image).
- `build_files/build.sh` adds and configures packages.
- `system_files/` holds files copied straight into the OS.
- The **Build container image** workflow publishes the OS image to `ghcr.io/ace0420/doors`.
- The **Build disk images** workflow (run it by hand from the Actions tab) makes an installer ISO and a VM disk.

## Try it on an existing Fedora Atomic system

```
sudo bootc switch ghcr.io/ace0420/doors:latest
```

## Security

Doors starts from Fedora's security defaults and tightens a few of them.

### Firewall

Doors blocks connections that other computers start, so it's safe on public Wi-Fi. Only two things are let in: network setup (DHCPv6) and local device discovery (mDNS, which helps find printers). Anything you start yourself, like browsing or downloads, works as normal.

Some apps need a way in. KDE Connect, which links your phone, is one. To let it in:

```
sudo firewall-cmd --permanent --zone=doors --add-service=kdeconnect
sudo firewall-cmd --reload
```

To go back to Fedora's usual desktop firewall instead:

```
sudo firewall-cmd --set-default-zone=FedoraWorkstation
```

### Printers

Printing works, and you can add any printer yourself in System Settings. What's turned off is cups-browsed, which adds printers it finds on the network by itself. It had a serious flaw in 2024 (CVE-2024-47176). If you want it back:

```
sudo systemctl enable --now cups-browsed
```

The print service only listens on your own computer. The build stops if that ever changes.

### Windows programs (Wine)

Wine runs Windows programs, but it doesn't wall them off. A Windows program can read, change and delete your files, just like it could on Windows. Only run Windows programs from sources you trust, and keep your antivirus habits from Windows: no cracked software, and no random download sites.

### Image signing

Signing proves each Doors update really came from this repo. Once it's set up, Doors computers refuse updates that aren't signed with the Doors key.

To set it up (owner only):

1. Make a key pair with an empty password: `COSIGN_PASSWORD= cosign generate-key-pair`. This makes `cosign.key` (private) and `cosign.pub` (public).
2. In the repo on GitHub, go to Settings, then Secrets and variables, then Actions, and add a secret named `SIGNING_SECRET` with the whole contents of `cosign.key`.
3. Save `cosign.pub` as `system_files/etc/pki/containers/doors.pub` and commit it. The next build signs the image and switches on signature checks.
4. Delete `cosign.key` from wherever you made it. Never commit it. If it leaks, anyone could sign fake Doors updates.

The build checks that the secret and `doors.pub` match, and it stops before publishing if the public key is there but the secret isn't.

On a computer already running Doors, switch to signed updates once with:

```
sudo bootc switch --enforce-container-sigpolicy ghcr.io/ace0420/doors:latest
```

## Credits

Based on [Universal Blue's image-template](https://github.com/ublue-os/image-template) (Apache-2.0).
