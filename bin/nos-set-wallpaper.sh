#!/bin/bash

# Pick a desktop wallpaper from ~/Pictures/wallpapers.
# --rotate  choose a different photo when the machine has booted since last run
# --apply   keep the current photo (theme changes, first install fallback)
#
# Usage: nos-set-wallpaper.sh [--rotate|--apply]

set -euo pipefail

MODE="${1:---apply}"
PICTURES_DIR="${XDG_PICTURES_DIR:-}"
if [[ -z "$PICTURES_DIR" ]] && command -v xdg-user-dir >/dev/null 2>&1; then
  PICTURES_DIR="$(xdg-user-dir PICTURES 2>/dev/null || true)"
fi
PICTURES_DIR="${PICTURES_DIR:-$HOME/Pictures}"
WALLPAPER_DIR="$PICTURES_DIR/wallpapers"
STATE_DIR="$HOME/.config/nos"
STATE_FILE="$STATE_DIR/wallpaper"
BOOT_ID_FILE="/proc/sys/kernel/random/boot_id"

mkdir -p "$STATE_DIR"

current_boot_id() {
  if [[ -r "$BOOT_ID_FILE" ]]; then
    tr -d '[:space:]' <"$BOOT_ID_FILE"
  else
    echo "unknown"
  fi
}

read_state() {
  LAST_PATH=""
  LAST_BOOT_ID=""
  if [[ -f "$STATE_FILE" ]]; then
    LAST_PATH="$(sed -n 's/^path=//p' "$STATE_FILE" | head -n 1)"
    LAST_BOOT_ID="$(sed -n 's/^boot_id=//p' "$STATE_FILE" | head -n 1)"
  fi
}

write_state() {
  local path="$1"
  local boot_id="$2"
  cat >"$STATE_FILE" <<EOF
boot_id=${boot_id}
path=${path}
EOF
}

list_wallpapers() {
  if [[ ! -d "$WALLPAPER_DIR" ]]; then
    return 0
  fi
  find "$WALLPAPER_DIR" -maxdepth 1 -type f \( \
    -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \
  \) | sort
}

file_uri() {
  local path="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import pathlib, sys; print(pathlib.Path(sys.argv[1]).resolve().as_uri())' "$path"
  else
    printf 'file://%s\n' "$path"
  fi
}

apply_wallpaper() {
  local path="$1"
  local uri
  uri="$(file_uri "$path")"
  gsettings set org.gnome.desktop.background picture-uri "$uri"
  gsettings set org.gnome.desktop.background picture-uri-dark "$uri"
  gsettings set org.gnome.desktop.background picture-options 'zoom'
  gsettings set org.gnome.desktop.screensaver picture-uri "$uri" 2>/dev/null || true
}

pick_wallpaper() {
  local last="$1"
  shift
  local images=("$@")
  local count="${#images[@]}"
  local candidates=()
  local img

  if (( count == 1 )); then
    printf '%s\n' "${images[0]}"
    return 0
  fi

  for img in "${images[@]}"; do
    if [[ "$img" != "$last" ]]; then
      candidates+=("$img")
    fi
  done

  if (( ${#candidates[@]} == 0 )); then
    candidates=("${images[@]}")
  fi

  printf '%s\n' "${candidates[RANDOM % ${#candidates[@]}]}"
}

mapfile -t WALLPAPERS < <(list_wallpapers)

if (( ${#WALLPAPERS[@]} == 0 )); then
  echo "No wallpapers found in $WALLPAPER_DIR — leaving the current background."
  exit 0
fi

read_state
BOOT_ID="$(current_boot_id)"
CHOSEN=""

in_library=false
for img in "${WALLPAPERS[@]}"; do
  if [[ "$img" == "$LAST_PATH" ]]; then
    in_library=true
    break
  fi
done

if [[ "$MODE" == "--rotate" ]]; then
  if [[ "$in_library" == true && "$LAST_BOOT_ID" == "$BOOT_ID" ]]; then
    CHOSEN="$LAST_PATH"
  else
    CHOSEN="$(pick_wallpaper "$LAST_PATH" "${WALLPAPERS[@]}")"
  fi
else
  if [[ "$in_library" == true ]]; then
    CHOSEN="$LAST_PATH"
  else
    CHOSEN="$(pick_wallpaper "$LAST_PATH" "${WALLPAPERS[@]}")"
  fi
fi

apply_wallpaper "$CHOSEN"
write_state "$CHOSEN" "$BOOT_ID"

echo "Wallpaper set: $CHOSEN"
