# Safely Consume an Arch + Hyprland Desktop Backup

This folder contains a cautious restore helper for snapshots created by the project's `scripts/collect.sh`.

The aim is to restore selected user-level desktop configuration while protecting the new installation. It does **not** attempt to turn a backup into a one-click system installer.

This is the assisted-restore half of the project. To capture a snapshot, see [MAKE-A-CLONE.md](MAKE-A-CLONE.md). To rebuild a desktop manually without this helper, see [USE-THIS-CLONE.md](USE-THIS-CLONE.md). See [README.md](README.md) for an overview.

## Safety model

The restore script is intentionally conservative:

- It performs a **dry run by default**. Nothing is changed unless you pass `--apply`.
- It only restores explicitly selected, allowlisted user configuration and asset directories.
- Before copying over an existing destination, it copies that destination into a timestamped backup under `~/.local/state/arch-hyprland-restore-backups/`.
- It merges files into the destination. It does **not** delete files that exist only on the target machine.
- It never uses `sudo`.
- It does not install packages, enable services, edit `/etc`, change boot settings, configure drivers, or restore credentials.
- It refuses unknown component names and missing selected snapshot directories.

**Important:** a restored configuration can still contain machine-specific commands, monitor names, device paths, or plugin references. Review it before restarting your desktop.

## 1. Files and expected layout

Place `scripts/restore.sh` in the root of your clone repository:

```text
arch-hypr-snapshot/
├── MAKE-A-CLONE.md
├── USE-THIS-CLONE.md
├── README.md
├── scripts/
│   ├── collect.sh
│   └── restore.sh
└── snapshots/
    └── YYYYMMDD-HHMMSS/
        ├── configs/
        ├── packages/
        ├── system/
        └── applications/
```

Make the script executable:

```bash
chmod +x scripts/restore.sh
```

It requires Bash and standard Arch utilities such as `cp`, `mkdir`, `date`, and `find` is only needed for optional inspection. It does not need an AUR helper.

## 2. Choose a snapshot

List snapshots:

```bash
ls -lt snapshots/
```

Choose the timestamped directory you want to restore. Do not pass the `.tar.gz` archive file; pass the extracted snapshot directory.

If you only have the archive, extract it into the repository's `snapshots/` directory:

```bash
tar -xzf snapshots/arch-hyprland-YYYYMMDD-HHMMSS.tar.gz -C snapshots/
```

Replace the example archive name with the real one.

## 3. Inspect before restoring

Review the collection log:

```bash
cat snapshots/YYYYMMDD-HHMMSS/collection.log
```

Inspect the captured configuration paths:

```bash
find snapshots/YYYYMMDD-HHMMSS/configs -maxdepth 4 -type f
```

Review system and hardware information:

```bash
cat snapshots/YYYYMMDD-HHMMSS/system/basic-info.txt
```

Review package inventories separately. Package lists are reference material; this restore helper does not install them.

```bash
less snapshots/YYYYMMDD-HHMMSS/packages/explicit-native.txt
less snapshots/YYYYMMDD-HHMMSS/packages/explicit-foreign.txt
```

Replace `YYYYMMDD-HHMMSS` with the actual snapshot folder.

## 4. See available components

Run:

```bash
./scripts/restore.sh --list
```

Available component names:

| Component | Snapshot path |
|---|---|
| `hyprland` | `.config/hypr` |
| `noctalia` | `.config/noctalia` |
| `kitty` | `.config/kitty` |
| `fastfetch` | `.config/fastfetch` |
| `thunar` | `.config/Thunar` |
| `xfce4` | `.config/xfce4` |
| `gtk3` / `gtk4` | `.config/gtk-3.0` / `.config/gtk-4.0` |
| `qt5ct` / `qt6ct` | `.config/qt5ct` / `.config/qt6ct` |
| `kvantum` | `.config/Kvantum` |
| `autostart` | `.config/autostart` |
| `local-bin` | `.local/bin` |
| `fonts` | `.local/share/fonts` |
| `themes` / `icons` | `.themes` / `.icons` |
| `user-fonts` | `.fonts` |
| `wallpapers` | `Wallpapers` |
| `picture-wallpapers` | `Pictures/Wallpapers` |

Only restore components that are present in your chosen snapshot and that you have inspected.

## 5. Preview a restore (recommended)

Example: preview restoring Hyprland and Noctalia:

```bash
./scripts/restore.sh \
  --snapshot snapshots/YYYYMMDD-HHMMSS \
  --restore hyprland,noctalia
```

This is a plan only. It prints the source and destination paths and makes no changes.

You can select one component or several comma-separated components. For example:

```bash
./scripts/restore.sh --snapshot snapshots/YYYYMMDD-HHMMSS --restore kitty,fastfetch
```

## 6. Apply a restore

After reviewing the plan and the snapshot contents, run the same command with `--apply`:

```bash
./scripts/restore.sh \
  --snapshot snapshots/YYYYMMDD-HHMMSS \
  --restore hyprland,noctalia \
  --apply
```

The script asks you to type `RESTORE`. If you do not type that exact word, it cancels.

For each selected destination that already exists, the script saves a copy under:

```text
~/.local/state/arch-hyprland-restore-backups/YYYYMMDD-HHMMSS/
```

Then it copies the snapshot contents into the destination.

### Merge behavior

This is a merge, not a mirror:

- A same-named file from the snapshot can overwrite the target file.
- Files that exist only on the target are left in place.
- The existing destination directory is backed up before copying.

This avoids deleting target-only files, but it can leave obsolete files behind. If you need an exact clean replacement, do that manually only after making and verifying a separate backup.

## 7. Suggested restore order

For a fresh installation, restore in small groups and test between them:

1. `hyprland` — inspect monitor rules, input settings, GPU-specific settings, and startup commands first.
2. `noctalia` — check plugin references, shell commands, widgets, and monitor overrides.
3. `kitty`, `fastfetch`, and `thunar`.
4. `gtk3`, `gtk4`, `qt5ct`, `qt6ct`, and `kvantum`.
5. `fonts`, `user-fonts`, `themes`, and `icons`.
6. `wallpapers` and `picture-wallpapers`.
7. `autostart` and `local-bin` only after checking every command they launch.

Do not restore all components at once on a different computer.

## 8. What this script deliberately does not restore

The helper does not restore:

- Installed packages or AUR packages.
- System services or user services.
- `/etc` configuration, bootloader, kernel, initramfs, or partitions.
- NVIDIA or other hardware drivers.
- Wi-Fi credentials, passwords, browser profiles, SSH/GPG private keys, keyrings, or tokens.
- Fish shell configuration (review it manually because shell startup files can contain secrets or machine-specific commands).
- The entire home directory.

Install packages separately after reviewing the package inventory and confirming compatibility with the target hardware. In particular, do not bulk-install old GPU, kernel, or laptop-specific packages on a different computer.

## 9. After restoring

Before restarting the session:

- Check that referenced programs and commands are installed.
- Review Hyprland monitor and input configuration.
- Review Noctalia configuration and plugin compatibility.
- Check executable scripts under `~/.local/bin`.
- Check autostart `.desktop` files and their `Exec=` commands.
- Check wallpaper paths and font availability.

If you restored fonts, refresh the font cache:

```bash
fc-cache -f
```

Validate your Hyprland and Noctalia configuration using the validation tools supported by the versions installed on the target machine.

Log out and back in only after reviewing the configuration. Keep the restore backup until the desktop has been tested successfully.

## 10. Recover if the restored setup causes problems

The pre-restore copies are stored under:

```bash
~/.local/state/arch-hyprland-restore-backups/
```

Find the latest backup:

```bash
ls -lt ~/.local/state/arch-hyprland-restore-backups/
```

The backup preserves the original destination directory structure. To recover, copy the relevant saved directory back to its original location after moving the problematic restored directory aside.

Do not delete the backup until the desktop works as expected.

---

## Recommended principle

**Inspect → preview → back up → restore one area → test.**

A reliable desktop clone is built through controlled restoration, not by blindly replaying every package and configuration from another machine.
