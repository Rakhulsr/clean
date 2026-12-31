#!/usr/bin/env bash
printf '\0prompt\x1fCalc\n\0no-custom\x1ffalse\n'
if [[ -z ${1:-} ]]; then
    printf '\0message\x1fType an expression, e.g. 2^10 + 5%%  ·  10 USD to IDR  ·  5 km to mi\n'
    exit 0
fi
if [[ ${ROFI_INFO:-} == result ]]; then
    setsid -f wl-copy -- "${1#= }" >/dev/null 2>&1
    exit 0
fi
res=$(timeout 3 qalc -t -- "$1" 2>&1 | tail -1)
printf '\0message\x1f%s\n' "$(printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g')"
printf '= %s\0info\x1fresult\n' "$res"
