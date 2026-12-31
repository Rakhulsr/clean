#!/usr/bin/env bash
dir="$HOME/Videos/Recordings"
bar() { pkill -RTMIN+10 waybar 2>/dev/null || true; }

if pgrep -x wf-recorder >/dev/null; then
    pkill -INT -x wf-recorder
    exit 0
fi
command -v wf-recorder >/dev/null || {
    notify-send -a Record "wf-recorder is not installed" "Run: sudo pacman -S wf-recorder"; exit 1; }

choice=$(printf '%s\n' "󰆞  Area" "󰍹  Full screen" "󰆞  Area + desktop audio" "󰍹  Full screen + desktop audio" |
    rofi -dmenu -i -p "Record" -theme "$HOME/.config/rofi/settings.rasi" \
         -theme-str 'window { width: 440px; } listview { lines: 4; }') || exit 0

args=()
case $choice in
  *Area*)   geom=$(slurp -d) || exit 0; args+=(-g "$geom") ;;
  *)        args+=(-o "$(niri msg -j focused-output | jq -r .name)") ;;
esac
[[ $choice == *audio* ]] && args+=("--audio=$(pactl get-default-sink).monitor")

mkdir -p "$dir"
file="$dir/rec-$(date +%Y%m%d-%H%M%S).mp4"
(
    wf-recorder "${args[@]}" -x yuv420p -f "$file" >/dev/null 2>&1
    bar
    if [[ -s $file ]]; then
        act=$(notify-send -a Record -i video-x-generic -A open="Open folder" -A play="Play" \
              "Recording saved" "${file/#$HOME/\~}")
        case $act in open) xdg-open "$dir" ;; play) xdg-open "$file" ;; esac
    else
        notify-send -a Record -u critical "Recording failed" "Nothing was written to ${file/#$HOME/\~}"
    fi
) &
sleep 0.4; bar
