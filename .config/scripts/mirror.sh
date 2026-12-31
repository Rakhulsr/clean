#!/usr/bin/env bash
ext=$(sed -n 's/^EXT_OUTPUT=//p' "$HOME/.config/niri/settings.env"); ext=${ext:-HDMI-A-1}
src=eDP-1
running() { pgrep -x wl-mirror >/dev/null; }
on() {
    command -v wl-mirror >/dev/null || { notify-send -a Monitor "Duplicate" "wl-mirror is not installed: sudo pacman -S wl-mirror"; exit 1; }
    niri msg -j outputs | jq -e --arg o "$ext" 'has($o)' >/dev/null || { notify-send -a Monitor "Duplicate" "$ext is not connected"; exit 1; }
    running && return
    niri msg output "$src" on; niri msg output "$ext" on
    setsid -f wl-mirror --fullscreen-output "$ext" --scaling fit "$src" >/dev/null 2>&1
    notify-send -a Monitor "Duplicate on" "The laptop screen is shown on $ext"
}
off() { running || return 0; pkill -x wl-mirror && notify-send -a Monitor "Duplicate off" "Back to extended mode"; }
case ${1:-toggle} in
    on) on ;; off) off ;;
    status) running && echo on || echo off ;;
    *) running && off || on ;;
esac
