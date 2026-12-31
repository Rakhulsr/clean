#!/usr/bin/env bash
cd "$HOME" || exit 1
if [[ -n ${1:-} ]]; then
    setsid -f xdg-open "$HOME/$1" >/dev/null 2>&1
    exit 0
fi
printf '\0prompt\x1fFiles\n\0no-custom\x1ftrue\n'
if command -v fd >/dev/null; then
    fd --type f -E node_modules . 2>/dev/null
else
    find . -maxdepth 5 \( -name '.?*' -o -name node_modules \) -prune \
         -o -type f -print 2>/dev/null | sed 's|^\./||' | head -2000
fi
