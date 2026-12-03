# arch-hypr-snapshot

A portable, Git-based snapshot of an Arch Linux + Hyprland desktop environment.

This project captures the parts of your desktop that are useful for rebuilding it — package inventories, system and hardware information, and selected configuration directories — into a timestamped snapshot you can commit to Git and restore from later.

It is a **desktop-environment backup**, not a full disk image and not a one-click system installer. Hardware-specific settings are recorded so you can review them, rather than blindly replay them onto a different machine.

## How it works

The workflow has two sides:

1. **Capture** — `scripts/collect.sh` records your current setup into `snapshots/<timestamp>/` plus a compressed `.tar.gz` archive.
2. **Restore** — `scripts/restore.sh` cautiously merges selected configuration from a snapshot back onto a (new) installation.

Package installation is intentionally kept separate from configuration restoration. You review and install packages yourself; the restore helper only touches allowlisted user configuration and never uses `sudo`.

## Documentation

| Guide | Purpose |
|---|---|
| [MAKE-A-CLONE.md](MAKE-A-CLONE.md) | Capture your current desktop into a snapshot and commit it to Git. |
| [USE-THIS-CLONE.md](USE-THIS-CLONE.md) | Manually rebuild a desktop from a snapshot on a fresh Arch install. |
| [CONSUME-BACKUP.md](CONSUME-BACKUP.md) | Use `scripts/restore.sh` to safely restore selected configuration from a snapshot. |

## Repository layout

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
    └── YYYYMMDD-HHMMSS/
        ├── applications/
        ├── configs/
        ├── packages/
        ├── system/
        └── collection.log
```

## Quick start

Capture your current desktop:

```bash
chmod +x scripts/collect.sh
./scripts/collect.sh
```

Inspect what was collected (always do this before committing):

```bash
cat snapshots/<timestamp>/collection.log
```

Preview a restore from a snapshot (dry run by default — nothing changes):

```bash
chmod +x scripts/restore.sh
./scripts/restore.sh --list
./scripts/restore.sh --snapshot snapshots/YYYYMMDD-HHMMSS --restore hyprland,noctalia
```

Read [CONSUME-BACKUP.md](CONSUME-BACKUP.md) before running the same command with `--apply`.

## What gets captured

- Installed package inventories: explicit, native, foreign/AUR, and dependency lists, plus Flatpak and AUR-helper (`paru`/`yay`) lists when those tools are present.
- Operating-system, kernel, CPU, GPU, storage, and desktop-session information.
- Enabled system and user services, and Hyprland keybindings.
- Application versions.
- Selected configuration directories, such as Hyprland, Noctalia, Kitty, Fastfetch, Thunar, GTK/Qt settings, Kvantum, autostart entries, Fish, local scripts, fonts, themes, icons, and wallpapers.

The exact contents depend on what is installed and which configuration paths exist on the machine.

## What is intentionally not captured

- Your complete home directory.
- Browser profiles, saved passwords, cookies, or browsing history.
- SSH/GPG private keys, authentication tokens, password stores, keyrings, or Wi-Fi credentials.
- The boot partition, the full `/etc`, or the root filesystem.
- An automatically restorable hardware/driver setup.

Keep sensitive data out of the repository and review every snapshot before committing or sharing it.

## Requirements

- Arch Linux with Bash and standard utilities (`pacman`, `tar`, `cp`, `find`, `date`).
- Optional tools collected when present and skipped gracefully when not: `inxi`, `brightnessctl`, `nvidia-smi`, `flatpak`, `paru`, `yay`.
- A normal user account. `collect.sh` reads system information without `sudo`; `restore.sh` never uses `sudo`.

## Safety notes

- `collect.sh` only reads your system and copies selected configuration; it does not install or remove anything.
- `restore.sh` is a **dry run by default**. Nothing changes unless you pass `--apply` and type `RESTORE`.
- Before copying, the restore helper saves existing destination directories to `~/.local/state/arch-hyprland-restore-backups/` and never deletes files that exist only on the target.
- Never bulk-install packages or overwrite `/etc` from an unreviewed snapshot, and never restore private keys or credentials from one.

**Principle:** collect → inspect → preview → back up → restore one area → test.
