#!/usr/bin/env bash
pgrep -x hyprpicker >/dev/null && exit 0
c=$(hyprpicker -a -f hex 2>/dev/null) || exit 0
[[ $c == \#* ]] || exit 0
swatch="${XDG_RUNTIME_DIR:-/tmp}/colorpick.png"
magick -size 64x64 "xc:$c" "$swatch" 2>/dev/null
notify-send -a "Color picker" -t 3000 -i "$swatch" "$c copied" "Paste it anywhere with Ctrl+V"
