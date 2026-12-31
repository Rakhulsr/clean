#!/usr/bin/env bash
set -u
dir="$HOME/Documents/Notes"
pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
. "$HOME/.config/scripts/settings/lib.sh"
file="$dir/$(date +%F).md"

recent=$(grep '^- ' "$file" 2>/dev/null | tail -n 5)
text=$(ask "Note" "$(esc "${recent:-No notes today yet}")"$'\n'"$(dim "Enter saves · empty opens today's file")") || exit 0
mkdir -p "$dir"
[[ -f $file ]] || printf '# %s\n\n' "$(date '+%A, %d %B %Y')" > "$file"
if [[ -z ${text// } ]]; then setsid -f codium "$file" >/dev/null 2>&1; exit 0; fi
printf -- '- %s %s\n' "$(date +%H:%M)" "$text" >> "$file"
notify "Note saved" "${file/#$HOME/\~}" -t 1500
