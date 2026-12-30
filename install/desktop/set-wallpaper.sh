#!/bin/bash

# Rotate the desktop background from ~/Pictures/wallpapers on each boot.
NOS_ROOT="${NOS_PATH:-$HOME/.local/share/nos}"
AUTOSTART_DIR="$HOME/.config/autostart"
SCRIPT="$NOS_ROOT/bin/nos-set-wallpaper.sh"

chmod +x "$SCRIPT" 2>/dev/null || true

mkdir -p "$AUTOSTART_DIR"
cat >"$AUTOSTART_DIR/nos-wallpaper.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=NOS Wallpaper
Comment=Pick a different desktop wallpaper from Pictures/wallpapers on each boot
Exec=/bin/bash "$SCRIPT" --rotate
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF

# Apply one now so the desktop is not stuck on a single theme image until reboot.
/bin/bash "$SCRIPT" --rotate
