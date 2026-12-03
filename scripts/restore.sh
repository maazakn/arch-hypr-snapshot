#!/usr/bin/env bash
#
# Safe consumer for an Arch + Hyprland desktop snapshot.
#
# Default behavior is PLAN ONLY. No files are changed unless --apply is supplied.
# This script never installs packages, enables services, changes /etc, or uses sudo.
#
set -Eeuo pipefail
IFS=$'\n\t'

PROGRAM="${0##*/}"
SNAPSHOT=""
APPLY=0
SELECTION=""
LIST_ONLY=0
PLAN_ONLY=0
BACKUP_ROOT="${HOME}/.local/state/arch-hyprland-restore-backups"

usage() {
    cat <<'USAGE'
Safe Arch + Hyprland snapshot consumer

Usage:
  restore.sh --snapshot PATH [options]

Options:
  --snapshot PATH       Timestamped snapshot directory to consume
  --list                List restorable components and exit
  --restore LIST        Comma-separated component names to restore
  --plan                Show actions only (the default)
  --apply               Perform the selected restore after confirmation
  --help                Show this help

Examples:
  ./scripts/restore.sh --list
  ./scripts/restore.sh --snapshot snapshots/20261203-203000 --restore hyprland,noctalia
  ./scripts/restore.sh --snapshot snapshots/20261203-203000 --restore hyprland,noctalia --apply

Restorable component names:
  hyprland, noctalia, kitty, fastfetch, thunar, xfce4,
  gtk3, gtk4, qt5ct, qt6ct, kvantum, autostart,
  local-bin, fonts, themes, icons, user-fonts,
  wallpapers, picture-wallpapers

Safety:
  - Dry-run is the default.
  - Existing target directories are copied to a timestamped backup first.
  - No package installation, service changes, /etc writes, or sudo.
  - Only the allowlisted components above can be restored.
USAGE
}

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

note() {
    printf '\n==> %s\n' "$*"
}

while (($#)); do
    case "$1" in
        --snapshot)
            (($# >= 2)) || die "--snapshot requires a path"
            SNAPSHOT="$2"; shift 2 ;;
        --restore)
            (($# >= 2)) || die "--restore requires a comma-separated list"
            SELECTION="$2"; shift 2 ;;
        --apply)
            APPLY=1; shift ;;
        --plan)
            PLAN_ONLY=1; shift ;;
        --list)
            LIST_ONLY=1; shift ;;
        --help|-h)
            usage; exit 0 ;;
        *)
            die "Unknown option: $1 (use --help)" ;;
    esac
done

list_components() {
    cat <<'LIST'
hyprland           .config/hypr
noctalia           .config/noctalia
kitty              .config/kitty
fastfetch          .config/fastfetch
thunar             .config/Thunar
xfce4              .config/xfce4
gtk3               .config/gtk-3.0
gtk4               .config/gtk-4.0
qt5ct              .config/qt5ct
qt6ct              .config/qt6ct
kvantum            .config/Kvantum
autostart          .config/autostart
local-bin          .local/bin
fonts              .local/share/fonts
themes             .themes
icons              .icons
user-fonts         .fonts
wallpapers         Wallpapers
picture-wallpapers Pictures/Wallpapers
LIST
}

if ((LIST_ONLY)); then
    list_components
    exit 0
fi

[[ -n "$SNAPSHOT" ]] || die "Specify --snapshot PATH. Use --help for examples."
[[ -d "$SNAPSHOT" ]] || die "Snapshot directory does not exist: $SNAPSHOT"

SNAPSHOT="$(cd "$SNAPSHOT" && pwd -P)"
CONFIG_ROOT="$SNAPSHOT/configs"
[[ -d "$CONFIG_ROOT" ]] || die "Snapshot has no configs/ directory: $CONFIG_ROOT"

# Component -> source path under snapshot/configs -> target path under HOME.
declare -A SOURCE TARGET
SOURCE[hyprland]=".config/hypr";             TARGET[hyprland]=".config/hypr"
SOURCE[noctalia]=".config/noctalia";         TARGET[noctalia]=".config/noctalia"
SOURCE[kitty]=".config/kitty";               TARGET[kitty]=".config/kitty"
SOURCE[fastfetch]=".config/fastfetch";       TARGET[fastfetch]=".config/fastfetch"
SOURCE[thunar]=".config/Thunar";             TARGET[thunar]=".config/Thunar"
SOURCE[xfce4]=".config/xfce4";               TARGET[xfce4]=".config/xfce4"
SOURCE[gtk3]=".config/gtk-3.0";              TARGET[gtk3]=".config/gtk-3.0"
SOURCE[gtk4]=".config/gtk-4.0";              TARGET[gtk4]=".config/gtk-4.0"
SOURCE[qt5ct]=".config/qt5ct";              TARGET[qt5ct]=".config/qt5ct"
SOURCE[qt6ct]=".config/qt6ct";              TARGET[qt6ct]=".config/qt6ct"
SOURCE[kvantum]=".config/Kvantum";           TARGET[kvantum]=".config/Kvantum"
SOURCE[autostart]=".config/autostart";       TARGET[autostart]=".config/autostart"
SOURCE[local-bin]=".local/bin";              TARGET[local-bin]=".local/bin"
SOURCE[fonts]=".local/share/fonts";          TARGET[fonts]=".local/share/fonts"
SOURCE[themes]=".themes";                    TARGET[themes]=".themes"
SOURCE[icons]=".icons";                      TARGET[icons]=".icons"
SOURCE[user-fonts]=".fonts";                 TARGET[user-fonts]=".fonts"
SOURCE[wallpapers]="Wallpapers";             TARGET[wallpapers]="Wallpapers"
SOURCE[picture-wallpapers]="Pictures/Wallpapers"; TARGET[picture-wallpapers]="Pictures/Wallpapers"

[[ -n "$SELECTION" ]] || die "Specify --restore with one or more components. Use --list to see choices."

IFS=',' read -r -a COMPONENTS <<< "$SELECTION"
((${#COMPONENTS[@]} > 0)) || die "No components selected."

for component in "${COMPONENTS[@]}"; do
    [[ -n "${SOURCE[$component]+x}" ]] || die "Unknown component '$component'. Use --list."
    src="$CONFIG_ROOT/${SOURCE[$component]}"
    [[ -d "$src" ]] || die "Selected component '$component' is not present in this snapshot: $src"
done

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$STAMP"
PLAN_FILE=""

note "Snapshot: $SNAPSHOT"
note "Target home: $HOME"
note "Mode: $([[ "$APPLY" -eq 1 ]] && echo APPLY || echo PLAN ONLY)"

printf '\nSelected components:\n'
for component in "${COMPONENTS[@]}"; do
    src="$CONFIG_ROOT/${SOURCE[$component]}"
    dest="$HOME/${TARGET[$component]}"
    printf '  %-20s %s -> %s\n' "$component" "$src" "$dest"
done

if (( ! APPLY )); then
    cat <<'MSG'

PLAN ONLY: no files have been changed.
Review the selected paths. To execute this exact selection, rerun the command
with --apply added. The script will back up existing destinations first.
MSG
    exit 0
fi

cat <<'WARN'

IMPORTANT:
- This will copy the selected snapshot contents into your home directory.
- Existing destination directories will first be copied to a backup folder.
- Files with matching names in the destination may be overwritten.
- Files present only in the destination will NOT be deleted.
- No packages or system services will be changed.
WARN

read -r -p "Type RESTORE to continue: " confirmation
[[ "$confirmation" == "RESTORE" ]] || {
    echo "Cancelled. No files changed."
    exit 0
}

mkdir -p "$BACKUP_DIR"
BACKUP_COUNT=0

for component in "${COMPONENTS[@]}"; do
    relative="${TARGET[$component]}"
    src="$CONFIG_ROOT/${SOURCE[$component]}"
    dest="$HOME/$relative"

    # Ensure the destination remains inside the user's home directory.
    case "$dest" in
        "$HOME"/*) ;;
        *) die "Unsafe destination path: $dest" ;;
    esac

    note "Restoring $component"

    if [[ -e "$dest" || -L "$dest" ]]; then
        backup_dest="$BACKUP_DIR/$relative"
        mkdir -p "$(dirname "$backup_dest")"
        cp -a -- "$dest" "$backup_dest"
        ((BACKUP_COUNT+=1))
        printf 'Backed up existing destination: %s\n' "$backup_dest"
    fi

    mkdir -p "$dest"
    cp -a -- "$src/." "$dest/"
done

if command -v fc-cache >/dev/null 2>&1; then
    if [[ " ${COMPONENTS[*]} " == *" fonts "* || " ${COMPONENTS[*]} " == *" user-fonts "* ]]; then
        note "Refreshing user font cache"
        fc-cache -f "$HOME/.local/share/fonts" "$HOME/.fonts" >/dev/null 2>&1 || \
            echo "Font cache refresh returned an error; run fc-cache -f manually if needed."
    fi
fi

cat <<SUMMARY

Restore completed.

Existing destinations backed up: $BACKUP_COUNT
Backup location: $BACKUP_DIR

Review the restored configuration before logging out or restarting Hyprland.
If something is wrong, use the backup location to recover the previous files.
SUMMARY
