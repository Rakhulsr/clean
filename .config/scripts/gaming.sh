#!/usr/bin/env bash
S="$HOME/.config/scripts"
flag="$HOME/.cache/gaming-mode"
kdl="$HOME/.config/niri/gaming.kdl"
refresh() { pkill -RTMIN+11 waybar 2>/dev/null || true; }

on() {
    [[ -e $flag ]] && return
    {
        echo "profile=$(powerprofilesctl get 2>/dev/null)"
        echo "dnd=$("$S/qs-toggle.sh" dnd get)"
        echo "awake=$("$S/qs-toggle.sh" awake get)"
    } > "$flag"
    powerprofilesctl set performance 2>/dev/null
    printf 'animations { off; }\n' > "$kdl"
    SWAYNC_TOGGLE_STATE=true "$S/qs-toggle.sh" dnd set
    SWAYNC_TOGGLE_STATE=true "$S/qs-toggle.sh" awake set
    refresh
    notify-send -a Gaming -t 1500 -u critical "Gaming mode on" "Performance · no animations · DND"
}

off() {
    [[ -e $flag ]] || return
    local profile=balanced dnd=false awake=false
    source "$flag"
    rm -f "$flag" "$kdl"
    powerprofilesctl set "$profile" 2>/dev/null
    SWAYNC_TOGGLE_STATE=$dnd "$S/qs-toggle.sh" dnd set
    SWAYNC_TOGGLE_STATE=$awake "$S/qs-toggle.sh" awake set
    refresh
    notify-send -a Gaming -t 1500 "Gaming mode off" "Back to $profile"
}

case ${1:-toggle} in
  on) on ;;
  off) off ;;
  toggle) [[ -e $flag ]] && off || on ;;
  status) [[ -e $flag ]] && echo on || echo off ;;
  json) [[ -e $flag ]] && echo '{"text":"󰊴","class":"on","tooltip":"Gaming mode: ON (Super+Shift+G to stop)"}' \
                       || echo '{"text":"","class":"off"}' ;;
esac
