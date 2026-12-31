#!/usr/bin/env bash
list="$HOME/.config/scripts/rofi/emoji.txt"
if [[ -n ${1:-} ]]; then
    setsid -f wl-copy -- "${ROFI_INFO:-${1%% *}}" >/dev/null 2>&1
    exit 0
fi
printf '\0prompt\x1fEmoji\n\0no-custom\x1ftrue\n\0markup-rows\x1ftrue\n'
awk '{ e = $1; $1 = ""; printf "<span size=\"x-large\">%s</span>  %s\0info\x1f%s\n", e, substr($0, 2), e }' "$list"
