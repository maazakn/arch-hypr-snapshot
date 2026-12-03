# Making Your Arch Linux + Hyprland Clone

This guide explains how to capture your current Arch Linux desktop environment into a portable Git repository.

The goal is to reproduce your **desktop environment**, not to create a full disk image. The clone can be used after reinstalling Arch Linux or as a starting point on another computer.

This is the capture half of the project. To rebuild a desktop from a snapshot, see [USE-THIS-CLONE.md](USE-THIS-CLONE.md) for the manual workflow and [CONSUME-BACKUP.md](CONSUME-BACKUP.md) for the assisted restore helper. See [README.md](README.md) for an overview.

## 1. What this project captures

The collector script records the parts of your setup that are useful for rebuilding it:

- Installed package inventories, including explicitly installed packages and foreign/AUR packages.
- Basic operating-system, kernel, CPU, GPU, storage, and desktop-session information.
- Enabled system and user services.
- Hyprland keybindings.
- Application version information.
- Selected desktop configuration directories, such as Hyprland, Noctalia, Kitty, Fish, GTK/Qt settings, Thunar, fonts, themes, icons, wallpapers, and local scripts.

The exact contents depend on what is installed and which configuration paths exist on the machine.

## 2. What it does not capture

This is not a complete system backup. It intentionally does not copy:

- Your complete home directory.
- Browser profiles, saved passwords, cookies, or browsing history.
- SSH private keys, GPG private keys, or authentication tokens.
- Password stores, keyrings, or Wi-Fi passwords.
- Every file under `/etc`, the boot partition, or the root filesystem.
- Hardware-specific drivers and kernel configuration as an automatically restorable setup.

Keep sensitive data out of the repository. Review every snapshot before committing it to Git or sharing it.

## 3. Prepare the repository

Create a project directory and place the collector script inside it:

```bash
mkdir -p ~/arch-hypr-snapshot/scripts
cd ~/arch-hypr-snapshot
```

The expected project layout is:

```text
arch-hypr-snapshot/
├── README.md
├── MAKE-A-CLONE.md
├── USE-THIS-CLONE.md
├── CONSUME-BACKUP.md
├── scripts/
│   ├── collect.sh
│   └── restore.sh
└── snapshots/
    └── ...
```

Copy the supplied `collect.sh` into `scripts/collect.sh`, then make it executable:

```bash
chmod +x scripts/collect.sh
```

## 4. Collect your current setup

Run the collector from the project directory:

```bash
./scripts/collect.sh
```

The script creates a timestamped folder under `snapshots/` and a compressed `.tar.gz` archive beside it.

For example:

```text
snapshots/
├── 20261203-203000/
│   ├── applications/
│   ├── configs/
│   ├── packages/
│   ├── system/
│   └── collection.log
└── arch-hyprland-20261203-203000.tar.gz
```

The timestamp and exact files will differ.

## 5. Check the collection

Do not assume a successful archive means every command and file was collected. Inspect the log:

```bash
cat snapshots/<timestamp>/collection.log
```

Replace `<timestamp>` with the folder name created by your run.

Review the captured package lists:

```bash
less snapshots/<timestamp>/packages/explicit-packages.txt
less snapshots/<timestamp>/packages/explicit-foreign.txt
```

Review the configuration backup:

```bash
find snapshots/<timestamp>/configs -maxdepth 4 -type f
```

Check the hardware and system information:

```bash
find snapshots/<timestamp>/system -maxdepth 3 -type f
```

Open important configuration files and confirm that they are the versions you expect. In particular, inspect Hyprland and Noctalia configuration, wallpapers, fonts, scripts, and any plugin-related files.

## 6. Keep snapshots organized

Each collection run creates a new timestamped snapshot. This is useful because you can compare changes over time.

Before making major desktop changes, run the collector again. Avoid deleting older snapshots until you have verified that a newer snapshot is complete and usable.

You may choose to keep only selected snapshots in Git to avoid making the repository unnecessarily large. Wallpapers, fonts, and other binary assets can increase its size quickly.

## 7. Update the clone after configuration changes

Whenever you make meaningful changes to your desktop:

1. Run `./scripts/collect.sh` again.
2. Inspect the new `collection.log`.
3. Review the changed configuration and package inventories.
4. Remove sensitive or machine-specific data that should not be shared.
5. Commit the reviewed changes.

Example:

```bash
git status
git add scripts/ snapshots/
git diff --cached --stat
git commit -m "Update desktop configuration snapshot"
git push
```

## 8. Important limitations

- The package inventory is a record of what is installed; it is not a guarantee that every package will install on another computer.
- AUR packages may need to be rebuilt and may no longer be available.
- NVIDIA, kernel, bootloader, audio, network, and display configuration can differ between machines.
- Do not blindly overwrite a new machine's configuration with the snapshot.
- The collector does not install packages or restore your desktop. Follow `USE-THIS-CLONE.md` for the cautious rebuild workflow.

**Recommended rule:** collect, inspect, document, and only then commit. Treat the snapshot as a reference and backup of selected configuration—not as a universal one-click installer.
