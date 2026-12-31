#!/usr/bin/env bash
cd "$HOME" || exit 1
file=$(fd --type f --ignore-case --max-results 5000 -e jpg -e jpeg -e png -e webp -e avif -e gif -e bmp -E node_modules . 2>/dev/null |
    sort | rofi -dmenu -i -no-custom -p "${1:-Choose a picture}" -theme "$HOME/.config/rofi/settings.rasi") || exit 1
[[ -n $file ]] && printf '%s\n' "$HOME/${file#./}"
