#!/usr/bin/env bash
pgrep -x hyprlock >/dev/null && exit 0
command -v hyprlock >/dev/null || { notify-send -u critical "Lock screen" "hyprlock is not installed"; exit 1; }
conf="$HOME/.config/hypr/hyprlock.conf"
timeout 1 niri msg version 2>/dev/null | grep -q '(leftfit)' && conf="$HOME/.config/hypr/hyprlock-leftfit.conf"
setsid -f hyprlock -c "$conf" "$@" >/dev/null 2>&1
sleep 0.5
