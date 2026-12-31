#!/usr/bin/env bash
set -u
D="$(dirname "$(readlink -f "$0")")"
pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
. "$D/lib.sh"
for f in "$D"/pages/*.sh; do . "$f"; done

CATEGORIES=(
    "profile|󰀄|Profile"
    "network|󰤨|Network & VPN"
    "bluetooth|󰂯|Bluetooth"
    "audio|󰕾|Audio"
    "display|󰍹|Display"
    "power|󰂄|Power & idle"
    "notifications|󰂚|Notifications"
    "appearance|󰏘|Appearance"
    "input|󰌌|Input"
    "apps|󰀻|Apps & startup"
    "storage|󰋊|Storage"
    "system|󰒋|System & services"
)

main_rows() {
    local c id icon title
    for c in "${CATEGORIES[@]}"; do
        IFS='|' read -r id icon title <<<"$c"
        row "$id" "$icon" "$title" "$("${id}_status")"
    done
}
main_do() {
    local c id icon title
    for c in "${CATEGORIES[@]}"; do
        IFS='|' read -r id icon title <<<"$c"
        [[ $id == "$1" ]] && page "$id" "$title"
    done
    return 0
}

if [[ -n ${1:-} ]]; then
    for c in "${CATEGORIES[@]}"; do
        IFS='|' read -r id icon title <<<"$c"
        [[ $id == "$1" ]] && { page "$id" "$title"; exit 0; }
    done
    echo "unknown category: $1" >&2; exit 1
fi
page main "Settings"
