#!/usr/bin/env bash
set -uo pipefail

S="$HOME/.config/scripts"
BAT_DIR=${BAT_DIR:-$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)}
INTERVAL=${INTERVAL:-30}
SAVED="$HOME/.cache/profile-on-ac"
[[ -d $BAT_DIR ]] || exit 0

warn() {
    (
        act=$(notify-send -a Battery -u "$2" -i battery-caution -A saver="Power saver" \
              "Battery $1%" "$3")
        [[ $act == saver ]] && powerprofilesctl set power-saver
    ) &
}

on_battery() {
    [[ ${AUTO_PROFILE:-1} == 1 ]] || return 0
    [[ -e $HOME/.cache/gaming-mode ]] && return 0
    local cur; cur=$(powerprofilesctl get 2>/dev/null) || return 0
    [[ $cur == power-saver ]] && return 0
    printf '%s\n' "$cur" > "$SAVED.tmp" && sync "$SAVED.tmp" && mv -f "$SAVED.tmp" "$SAVED"
    powerprofilesctl set power-saver
    notify-send -a Battery -t 3000 "On battery" "Power saver on (was $cur)"
}

on_ac() {
    [[ -f $SAVED ]] || return 0
    local prev; prev=$(<"$SAVED"); rm -f "$SAVED"
    [[ -n $prev ]] || return 0
    [[ ! -e $HOME/.cache/gaming-mode ]] || return 0
    powerprofilesctl set "$prev" && notify-send -a Battery -t 3000 "Charging" "Power profile back to $prev"
}

last_state="" warned=100
while true; do
    AUTO_PROFILE=1
    source "$S/idle.conf" 2>/dev/null
    state=$(<"$BAT_DIR/status") level=$(<"$BAT_DIR/capacity")

    if [[ $state == Discharging ]]; then
        [[ $last_state != Discharging ]] && on_battery
        if   (( level <= 5  && warned > 5  )); then warn "$level" critical "Plug in now: the system will shut down soon."; warned=5
        elif (( level <= 10 && warned > 10 )); then warn "$level" critical "Plug in the charger."; warned=10
        elif (( level <= 20 && warned > 20 )); then warn "$level" normal "Battery is getting low."; warned=20
        fi
    else
        [[ $last_state == Discharging || -z $last_state ]] && on_ac
        warned=100
    fi
    (( level > 20 )) && warned=100
    last_state=$state
    sleep "$INTERVAL"
done
