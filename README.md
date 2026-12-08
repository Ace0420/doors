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

## Credits

Based on [Universal Blue's image-template](https://github.com/ublue-os/image-template) (Apache-2.0).
