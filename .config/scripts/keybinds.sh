#!/usr/bin/env bash
set -u
lib="$HOME/.config/scripts/lib/keybinds.sh"
pages="${XDG_RUNTIME_DIR:-/tmp}/keybinds"

if [[ ${1:-} == page ]]; then
    if [[ ${ROFI_RETV:-0} == 1 ]]; then
        setsid -f "$0" run "$ROFI_INFO" >/dev/null 2>&1
    else
        cat "$pages/$2"
    fi
    exit 0
fi

if [[ ${1:-} == run ]]; then
    sleep 0.15
    mapfile -d '' cmd < <("$lib" run "$2")
    exec "${cmd[@]}"
fi

pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
mkdir -p "$pages"
mapfile -t names < <("$lib" menu "$pages")
(( ${#names[@]} )) || { notify-send -a Keybinds "Keybinds" "Could not read the bind files"; exit 1; }

modi=""
for n in "${!names[@]}"; do modi+="${modi:+,}${names[n]}:$0 page $n"; done
exec rofi -show "${names[0]}" -modi "$modi" -theme "$HOME/.config/rofi/keybinds.rasi"
