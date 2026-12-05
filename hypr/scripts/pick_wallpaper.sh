#!/usr/bin/env bash
WALL_DIR="$HOME/Pictures/Wallpapers"

if [[ "$1" == "--random" ]]; then
    SELECTED=$(find "$WALL_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | shuf -n 1)
else
    SELECTED=$(find "$WALL_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | sort | fuzzel --dmenu --prompt "Wallpaper: ")
fi

if [[ -n "$SELECTED" && -f "$SELECTED" ]]; then
    awww img "$SELECTED" --transition-type grow --transition-duration 1
    matugen image "$SELECTED" --source-color-index 0
fi
