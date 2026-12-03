# Using Your Arch Linux + Hyprland Clone

This guide explains how to use a snapshot from this repository to rebuild your desktop after reinstalling Arch Linux or set it up on another computer.

The process is deliberately cautious. It separates package installation from configuration restoration so that hardware-specific settings do not accidentally break a different machine.

This is the manual rebuild guide. To capture a snapshot, see [MAKE-A-CLONE.md](MAKE-A-CLONE.md). To restore configuration with the assisted helper instead of copying files by hand, see [CONSUME-BACKUP.md](CONSUME-BACKUP.md). See [README.md](README.md) for an overview.

## 1. Before you begin

You need:

- A working Arch Linux installation.
- A working network connection.
- A normal user account with `sudo` access.
- Git, if you are cloning the repository.
- Basic familiarity with the terminal.

This repository is a desktop-environment backup, not an Arch Linux installer or a full system image. Install and boot Arch Linux first.

## 2. Get the repository

If the repository is hosted remotely:

```bash
git clone <your-repository-url>
cd arch-hypr-snapshot
```

If you already have the repository locally, open its directory:

```bash
cd ~/arch-hypr-snapshot
```

Find the snapshot you want to use:

```bash
ls -lt snapshots/
```

Choose a timestamped snapshot folder. In the examples below, replace `<timestamp>` with that folder's actual name.

## 3. Read the snapshot before changing the system

Start by reviewing the captured system information:

```bash
cat snapshots/<timestamp>/system/basic-info.txt
```

Check the package inventories:

```bash
less snapshots/<timestamp>/packages/explicit-packages.txt
less snapshots/<timestamp>/packages/explicit-native.txt
less snapshots/<timestamp>/packages/explicit-foreign.txt
```

Understand the lists:

- `explicit-packages.txt`: explicitly installed packages.
- `explicit-native.txt`: explicitly installed packages from configured native repositories.
- `explicit-foreign.txt`: explicitly installed packages not classified as native repository packages, commonly AUR or locally installed packages.
- `all-installed.txt`: all installed packages, including dependencies.
- `dependencies.txt`: packages installed as dependencies.

Use the explicit package list as a review checklist, not as a command to install everything without inspection.

## 4. Prepare the new Arch installation

Update the package database and system:

```bash
sudo pacman -Syu
```

Install essential tools you need for the setup, for example:

```bash
sudo pacman -S --needed git base-devel
```

Install an AUR helper only if you need it and understand the packages you plan to build. AUR packages are community-maintained and are not officially supported by Arch Linux.

## 5. Install packages in stages

First, inspect the native package list:

```bash
less snapshots/<timestamp>/packages/explicit-native.txt
```

Do not blindly install the entire list. It may include packages that are irrelevant to the new computer, hardware-specific drivers, old applications, or packages that are no longer available.

Create a reviewed list containing the packages you actually want on the target machine. Then install those packages from official repositories:

```bash
sudo pacman -S --needed package1 package2 package3
```

Replace the example names with the reviewed package names.

### AUR and foreign packages

Review this list separately:

```bash
less snapshots/<timestamp>/packages/explicit-foreign.txt
```

Check each package's source, maintenance status, and compatibility before installing it. Rebuild AUR packages on the target machine using an AUR helper you trust. Do not assume every foreign package in the snapshot is an AUR package or that it is still available.

### Hardware-specific packages

Do not copy the old machine's driver list blindly. Identify the target computer's GPU, Wi-Fi adapter, audio hardware, and kernel first. Select the appropriate drivers for that hardware.

If the target machine has different hardware, omit packages and configuration that only apply to the original computer.

## 6. Back up the new machine before restoring configuration

Before replacing any configuration, make a backup of the target machine's existing files:

```bash
mkdir -p ~/pre-clone-backup
```

For each configuration directory you intend to replace, copy the existing directory into this backup first. Example:

```bash
cp -a ~/.config/hypr ~/pre-clone-backup/ 2>/dev/null || true
cp -a ~/.config/noctalia ~/pre-clone-backup/ 2>/dev/null || true
```

If a directory does not exist yet, that is fine. Keep this backup until the rebuilt desktop works correctly.

## 7. Restore selected configuration

The snapshot stores configuration under:

```text
snapshots/<timestamp>/configs/
```

Inspect the contents first:

```bash
find snapshots/<timestamp>/configs -maxdepth 4 -type f
```

Restore only the directories you have reviewed and that are relevant to the target machine.

For example, to restore Hyprland configuration:

```bash
mkdir -p ~/.config
cp -a snapshots/<timestamp>/configs/.config/hypr ~/.config/
```

For Noctalia:

```bash
mkdir -p ~/.config
cp -a snapshots/<timestamp>/configs/.config/noctalia ~/.config/
```

These examples copy the saved directories into the target user's configuration. Do not run them until you have checked the contents and backed up any existing target configuration.

You may need to adjust monitor names, display resolution, GPU settings, device paths, keyboard layout, audio devices, network settings, and application paths for the new computer.

## 8. Restore fonts, themes, icons, and wallpapers

Review the corresponding directories in the snapshot before copying them.

Typical locations include:

- `configs/.local/share/fonts/`
- `configs/.themes/`
- `configs/.icons/`
- `configs/.fonts/`
- `configs/Wallpapers/`
- `configs/Pictures/Wallpapers/`

Copy only the assets you want. After installing fonts, refresh the font cache if needed:

```bash
fc-cache -f
```

Some themes and icon packs may have additional package or dependency requirements.

## 9. Check services and autostart entries

The snapshot records enabled services in the system information directory. Review them:

```bash
less snapshots/<timestamp>/system/system-services.txt
less snapshots/<timestamp>/system/user-services.txt
```

Do not enable every recorded service automatically. Some are hardware-specific or may not be installed on the new system.

Inspect autostart entries before restoring them:

```bash
find snapshots/<timestamp>/configs/.config/autostart -type f
```

Confirm that every command referenced by an autostart entry exists on the new machine.

## 10. Validate and test the desktop

After installing packages and restoring selected configuration:

1. Check that Hyprland starts.
2. Check that Noctalia starts and its panels/widgets load.
3. Test keyboard shortcuts and application launchers.
4. Check audio output, microphone, brightness, Wi-Fi, Bluetooth, and display settings.
5. Check wallpapers, fonts, icons, and themes.
6. Review terminal output and application logs for missing commands or configuration errors.

Useful checks include:

```bash
hyprctl version
hyprctl monitors
hyprctl binds
```

For Noctalia, use the commands supported by the installed version and inspect its configuration validation output before relying on the restored settings.

Do not remove the original target configuration backup until everything works.

## 11. Differences between the original and new computer

A clone can reproduce the look and behavior of a desktop, but it cannot make different hardware identical.

You may need separate configuration for:

- NVIDIA versus AMD or Intel graphics.
- Different monitor names, resolutions, refresh rates, and layouts.
- Laptop brightness and keyboard-backlight devices.
- Different audio devices and microphone names.
- Different Wi-Fi and Bluetooth hardware.
- Different keyboard layouts and input methods.
- Different power-management and suspend behavior.

Prefer portable settings where possible and keep hardware-specific overrides separate.

## 12. Troubleshooting

If an application or command is missing:

- Confirm that its package is installed.
- Check whether its executable name differs from its package name.
- Check the application's current configuration documentation.

If Hyprland or Noctalia fails to start:

- Restore the target machine's previous configuration from `~/pre-clone-backup/`.
- Check the configuration syntax and validation output.
- Temporarily move the restored configuration aside and start with a minimal configuration if necessary.

If a keybinding does not work:

- Confirm that the command it runs is installed.
- Check the binding syntax and key name.
- Check whether the target machine exposes the same input event or device.

## 13. Important safety notes

- Never run a bulk package installation from an unreviewed snapshot.
- Never overwrite all of `/etc` with files from another computer.
- Never copy private keys, password stores, browser profiles, or authentication tokens from a snapshot.
- Do not reuse NVIDIA or kernel settings on different hardware without checking compatibility.
- Keep a backup of the target machine's original configuration.
- Make changes in small stages and test after each stage.

**Recommended approach:** install Arch, review the snapshot, install a small set of required packages, restore one configuration area at a time, and test before proceeding.
