#!/usr/bin/env bash
set -uo pipefail
pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }

if [[ ${1:-} == wipe ]]; then
    cliphist wipe && rm -rf "$HOME/.cache/cliphist-thumbs" && notify-send -a Clipboard -t 1500 "Clipboard" "History cleared"
    exit 0
fi

thumbs="$HOME/.cache/cliphist-thumbs"
mkdir -p "$thumbs"
mapfile -t lines < <(cliphist list)
(( ${#lines[@]} )) || { notify-send -a Clipboard -t 1500 "Clipboard" "History is empty"; exit 0; }

rows=$(mktemp)
trap 'rm -f "$rows"' EXIT
for line in "${lines[@]}"; do
    id=${line%%$'\t'*}
    text=${line#*$'\t'}
    if [[ $text =~ ^\[\[\ binary\ data\ .*(png|jpe?g|webp|bmp|gif) ]]; then
        img="$thumbs/$id.png"
        [[ -f $img ]] || printf '%s\n' "$line" | cliphist decode > "$img"
        info=${text#\[\[ binary data }
        printf '󰋩  Image · %s\0icon\037%s\n' "${info% \]\]}" "$img"
    else
        printf '%s\n' "${text//$'\n'/ }"
    fi
done > "$rows"
find "$thumbs" -name '*.png' -mtime +7 -delete 2>/dev/null

idx=$(rofi -dmenu -i -no-custom -p "Clipboard" -format i -show-icons \
    -mesg "Enter copies · Mod+Shift+V clears history" \
    -theme-str 'window { width: 700px; } listview { lines: 10; } element { padding: 8px 12px; } element-icon { size: 40px; } mode-switcher { enabled: false; }' < "$rows") || exit 0
printf '%s\n' "${lines[idx]}" | cliphist decode | wl-copy
