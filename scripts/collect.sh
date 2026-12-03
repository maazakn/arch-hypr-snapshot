#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
SNAPSHOT="$ROOT/snapshots/$TIMESTAMP"
LOG="$SNAPSHOT/collection.log"

mkdir -p "$SNAPSHOT"/{packages,system,configs,applications}

log() {
    printf '\n==> %s\n' "$1"
}

run() {
    local output="$1"
    shift

    if command -v "$1" >/dev/null 2>&1; then
        "$@" > "$SNAPSHOT/$output" 2>>"$LOG" || {
            echo "Command failed: $*" >> "$LOG"
        }
    else
        echo "Unavailable command: $1" >> "$LOG"
    fi
}

copy_config() {
    local source="$HOME/$1"
    local destination="$SNAPSHOT/configs/$1"

    if [[ -e "$source" ]]; then
        mkdir -p "$(dirname "$destination")"
        cp -a "$source" "$destination" 2>>"$LOG" || {
            echo "Could not copy: $source" >> "$LOG"
        }
    fi
}

exec 3>&1 2>>"$LOG"

log "Recording package inventories"

run packages/all-installed.txt pacman -Q
run packages/explicit-packages.txt pacman -Qqe
run packages/explicit-native.txt pacman -Qqen
run packages/explicit-foreign.txt pacman -Qqem
run packages/dependencies.txt pacman -Qqd

run packages/paru-packages.txt paru -Q
run packages/yay-packages.txt yay -Q
run packages/flatpak-apps.txt flatpak list --app

log "Recording system and hardware information"

{
    echo "Date: $(date -Is)"
    echo "Hostname:"

    if command -v hostname >/dev/null 2>&1; then
        hostname
    elif [[ -r /etc/hostname ]]; then
        cat /etc/hostname
    else
        echo "Unknown"
    fi

    echo "Kernel: $(uname -r 2>/dev/null || echo unknown)"
    echo "Architecture: $(uname -m 2>/dev/null || echo unknown)"
    echo "Desktop: ${XDG_CURRENT_DESKTOP:-unknown}"
    echo "Session: ${XDG_SESSION_TYPE:-unknown}"
    echo "Display: ${WAYLAND_DISPLAY:-unknown}"
} > "$SNAPSHOT/system/basic-info.txt"

run system/cpu.txt lscpu
run system/pci-devices.txt lspci
run system/block-devices.txt lsblk
run system/inxi.txt inxi -Fxxxz
run system/brightness-devices.txt brightnessctl -l
run system/nvidia-smi.txt nvidia-smi
run system/system-services.txt systemctl list-unit-files --state=enabled
run system/user-services.txt systemctl --user list-unit-files --state=enabled
run system/hyprland-bindings.json hyprctl binds -j

log "Recording application versions"

{
    for app in hyprland noctalia kitty fish firefox vivaldi thunar \
               waybar rofi wofi fuzzel paru yay; do
        if command -v "$app" >/dev/null 2>&1; then
            echo "===== $app ====="
            "$app" --version 2>&1 | head -n 3 || true
        fi
    done
} > "$SNAPSHOT/applications/versions.txt"

log "Backing up desktop configuration"

CONFIGS=(
    ".config/hypr"
    ".config/noctalia"
    ".config/kitty"
    ".config/fastfetch"
    ".config/Thunar"
    ".config/xfce4"
    ".config/gtk-3.0"
    ".config/gtk-4.0"
    ".config/qt5ct"
    ".config/qt6ct"
    ".config/Kvantum"
    ".config/autostart"
    ".config/fish"
    ".local/bin"
    ".local/share/noctalia"
    ".local/share/fonts"
    ".local/share/applications"
    ".themes"
    ".icons"
    ".fonts"
    "Wallpapers"
    "Pictures/Wallpapers"
)

for item in "${CONFIGS[@]}"; do
    copy_config "$item"
done

log "Recording additional useful system files"

mkdir -p "$SNAPSHOT/system/etc"

for file in /etc/hostname /etc/os-release /etc/locale.conf \
            /etc/vconsole.conf /etc/mkinitcpio.conf; do
    if [[ -f "$file" ]]; then
        cp "$file" "$SNAPSHOT/system/etc/" 2>>"$LOG" || true
    fi
done

log "Creating archive"

ARCHIVE="$ROOT/snapshots/arch-hyprland-$TIMESTAMP.tar.gz"

if tar -czf "$ARCHIVE" -C "$ROOT/snapshots" "$TIMESTAMP" 2>>"$LOG"; then
    echo
    echo "Backup completed."
    echo "Snapshot: $SNAPSHOT"
    echo "Archive:  $ARCHIVE"
else
    echo "Snapshot created, but archive creation failed. Check $LOG"
    exit 1
fi

echo
echo "Check collection.log for any skipped commands or errors."
