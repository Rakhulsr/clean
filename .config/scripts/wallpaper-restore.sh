#!/usr/bin/env bash
last="$HOME/.cache/current-wallpaper"
for _ in $(seq 50); do awww query >/dev/null 2>&1 && break; sleep 0.2; done

img=$(cat "$last" 2>/dev/null)
if [[ -f $img ]]; then
    exec awww img "$img" --transition-type none
fi
awww restore 2>/dev/null && exit 0
img=$(find "$HOME/Pictures/Wallpapers" -type f | sort | head -n1)
[[ -n $img ]] && exec awww img "$img" --transition-type none
