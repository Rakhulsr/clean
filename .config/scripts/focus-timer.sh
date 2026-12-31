#!/usr/bin/env bash
set -u
self="$HOME/.config/scripts/focus-timer.sh"
state="${XDG_RUNTIME_DIR:-/tmp}/focus-timer"
unit=focus-timer
bar() { pkill -RTMIN+13 -x waybar 2>/dev/null; }
left() { echo $(( ($1 - $(date +%s) + 59) / 60 )); }
start() { systemd-run --user --quiet --collect --unit=$unit "$self" run "$1" "$2"; }
alert() {
    pw-play /usr/share/sounds/freedesktop/stereo/complete.oga >/dev/null 2>&1 &
    notify-send -a "Focus timer" -t 12000 -h boolean:SWAYNC_BYPASS_DND:true "$@"
}
wait_until() {
    skip=""
    while [[ -z $skip ]] && (( $(date +%s) < $1 )); do
        bar
        local s=$(( ($1 - $(date +%s) - 1) % 60 + 1 ))
        sleep "$s" & wait $!
    done
}

case ${1:-} in
  run)
    dnd=$(swaync-client -D)
    work_done() { [[ $dnd == false ]] && swaync-client -df >/dev/null; }
    trap 'rm -f "$state"; work_done; bar' EXIT
    trap 'exit 0' TERM INT
    trap 'skip=1' USR1
    end=$(( $(date +%s) + $2 * 60 )); echo "focus $end" > "$state"
    swaync-client -dn >/dev/null
    wait_until "$end"
    work_done
    alert "Time for a break" "$3 minutes. Stand up, look away from the screen."
    end=$(( $(date +%s) + $3 * 60 )); echo "break $end" > "$state"
    wait_until "$end"
    alert "Break is over" "Super+Shift+F starts the next round"
    wait ;;
  bar)
    read -r phase end 2>/dev/null < "$state" || { echo '{"text":""}'; exit 0; }
    icon=󰔛; [[ $phase == break ]] && icon=󰅶
    printf '{"text":"%s %sm","class":"%s","tooltip":"%s until %s · click: skip or stop"}\n' \
        "$icon" "$(left "$end")" "$phase" "${phase^}" "$(date -d "@$end" +%H:%M)" ;;
  "")
    pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
    . "$HOME/.config/scripts/settings/lib.sh"
    if systemctl --user is-active -q $unit; then
        read -r phase end < "$state"
        next="Start the break now"; [[ $phase == break ]] && next="End the break"
        c=$(printf '󰒭  %s\n󰓛  Stop the timer\n' "$next" | menu "${phase^}: $(left "$end") min left") || exit 0
        case $c in *Stop*) systemctl --user stop $unit ;; *) systemctl --user kill --kill-whom=main -s USR1 $unit ;; esac
        exit 0
    fi
    c=$(printf '󰔛  %s\n' "25 min work, 5 min break" "50 min work, 10 min break" "15 min work, 3 min break" | menu "Focus timer") || exit 0
    case $c in *" 25 "*) start 25 5 ;; *" 50 "*) start 50 10 ;; *) start 15 3 ;; esac ;;
esac
