#!/usr/bin/env bash
pkill -x rofi && exit 0
d="$HOME/.config/rofi"
row() { printf '%s\0icon\x1f%s/icons/%s.svg\n' "$1" "$d" "$2"; }
n=$( { row Lock lock; row 'Lock & Suspend' suspend; row 'Log Out' logout; row Reboot reboot; row 'Shut Down' shutdown; } |
    rofi -dmenu -show-icons -format i -u 4 -no-custom -theme "$d/session.rasi") || exit 0
case $n in
    0) exec "$HOME/.config/scripts/lock.sh" ;;
    1) "$HOME/.config/scripts/lock.sh"; exec systemctl suspend ;;
    2) exec niri msg action quit --skip-confirmation ;;
    3) exec systemctl reboot ;;
    4) exec systemctl poweroff ;;
esac
