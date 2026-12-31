#!/usr/bin/env bash
set -uo pipefail
say() { notify-send -a "Copy text" -t 4000 "$@"; }
command -v tesseract >/dev/null || {
    say "Tesseract is not installed" "Run: sudo pacman -S tesseract tesseract-data-eng tesseract-data-ind"; exit 1; }
pgrep -x slurp >/dev/null && exit 0

langs=$(tesseract --list-langs 2>/dev/null | grep -xE 'eng|ind' | paste -sd+)
[[ -n $langs ]] || { say "No language data" "Run: sudo pacman -S tesseract-data-eng tesseract-data-ind"; exit 1; }
geom=$(slurp -d) || exit 0
img=$(mktemp --suffix=.png); trap 'rm -f "$img"' EXIT
grim -g "$geom" - | magick - -colorspace Gray -resize 300% "$img" || { say "Could not read the screen"; exit 1; }
(( $(magick "$img" -format '%[fx:mean<0.5]' info:) )) && magick "$img" -negate "$img"
text=$(tesseract "$img" - -l "$langs" --psm 6 2>/dev/null | sed -e 's/[[:space:]]*$//' -e '/./,$!d')
[[ -n $text ]] || { say "No text found" "Try a tighter or larger area"; exit 0; }
printf '%s' "$text" | wl-copy
say "Text copied" "$(printf '%s' "${text:0:200}" | sed 's/&/\&amp;/g; s/</\&lt;/g')"
