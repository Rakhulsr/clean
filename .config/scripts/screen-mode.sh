#!/usr/bin/env bash
set -u
state="$HOME/.cache/screen-mode"
. "$HOME/.config/scripts/idle.conf"
modes=(normal night reading focus)
current() { cat "$state" 2>/dev/null || echo normal; }

stop() {
    pkill -x wlsunset 2>/dev/null
    for _ in $(seq 20); do pgrep -x wlsunset >/dev/null || return 0; sleep 0.05; done
}
temp() {
    stop
    [[ -z ${1:-} ]] || command -v wlsunset >/dev/null || { notify-send -a "Screen mode" -u critical "wlsunset is not installed" "Colour temperature is unchanged: sudo pacman -S wlsunset"; return 0; }
    [[ -n ${1:-} ]] && niri msg action spawn -- wlsunset -t "$1" -T "$(( $1 + 1 ))" >/dev/null
}

apply() {
    local mode=$1 quiet=${2:-}
    case $mode in
      normal)  temp "" ;;
      night)   temp "$NIGHT_TEMP" ;;
      reading) temp 3400 ;;
      focus)   temp 5000 ;;
      *) echo "unknown mode: $mode" >&2; return 1 ;;
    esac
    if [[ $mode == focus ]]; then
        swaync-client -dn >/dev/null; "$HOME/.config/scripts/stay-awake.sh" on
    elif [[ $(current) == focus ]]; then
        swaync-client -df >/dev/null; "$HOME/.config/scripts/stay-awake.sh" off
    fi
    pkill -RTMIN+8 waybar 2>/dev/null
    echo "$mode" > "$state"
    [[ -n $quiet ]] || notify-send -a "Screen mode" -t 1500 -h string:x-canonical-private-synchronous:screenmode "Screen mode" "${mode^}"
}

label() {
    case $1 in
      normal)  echo "󰖨  Normal" ;;
      night)   echo "󰖔  Night (${NIGHT_TEMP}K)" ;;
      reading) echo "󰂺  Reading (3400K)" ;;
      focus)   echo "󰽥  Focus (5000K + DND + stay awake)" ;;
    esac
}

case "${1:-pick}" in
  normal|night|reading|focus) apply "$1" ;;
  next)
    cur=$(current); i=0
    for k in "${!modes[@]}"; do [[ ${modes[k]} == "$cur" ]] && i=$k; done
    apply "${modes[$(( (i + 1) % ${#modes[@]} ))]}" ;;
  restore) m=$(current); [[ $m == normal ]] || apply "$m" quiet ;;
  status) current ;;
  pick)
    cur=$(current); list=""; sel=0
    for k in "${!modes[@]}"; do list+="$(label "${modes[k]}")"$'\n'; [[ ${modes[k]} == "$cur" ]] && sel=$k; done
    choice=$(printf '%s' "$list" | rofi -dmenu -i -p "Screen" -selected-row "$sel" \
        -theme "$HOME/.config/rofi/settings.rasi" -theme-str 'window { width: 480px; } listview { lines: 4; }') || exit 0
    for m in "${modes[@]}"; do [[ $(label "$m") == "$choice" ]] && apply "$m"; done ;;
esac
