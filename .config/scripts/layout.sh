#!/usr/bin/env bash
set -u
run="${XDG_RUNTIME_DIR:-/tmp}/niri-layout/${NIRI_SOCKET##*/}"
mkdir -p "$run"
exec 9> "$run/lock"
flock -w 2 9 || exit 0

act() { niri msg action "$@" >/dev/null; }
ws=$(niri msg -j workspaces | jq -r '.[] | select(.is_focused) | .id')
[[ -n $ws ]] || exit 0

tiles() {
    jq -r --argjson ws "$ws" '
        [.[] | select(.workspace_id == $ws and (.is_floating | not) and .layout.pos_in_scrolling_layout != null)]
        | sort_by(.layout.pos_in_scrolling_layout)[]
        | "\(.id) \(.layout.pos_in_scrolling_layout[0]) \(.layout.pos_in_scrolling_layout[1])"'
}

read -r mode floated < <(cat "$run/$ws" 2>/dev/null)
windows=$(niri msg -j windows)
focused=$(jq -r '.[] | select(.is_focused) | .id' <<<"$windows")

stacked=()
if [[ ${mode:-} == stacking ]]; then
    mapfile -t stacked < <(jq -r --argjson ws "$ws" --arg ids "${floated:-}" '
        ($ids | split(" ") | map(tonumber)) as $mine
        | . as $all | $mine[] as $m | $all[] | select(.id == $m and .workspace_id == $ws and .is_floating) | .id' <<<"$windows")
fi

if (( ${#stacked[@]} > 0 )); then
    for id in "${stacked[@]}"; do
        act focus-window --id "$id"
        act move-window-to-tiling --id "$id"
    done
    windows=$(niri msg -j windows)
fi

mapfile -t rows < <(tiles <<<"$windows")
(( ${#stacked[@]} > 0 || ${#rows[@]} > 1 )) || exit 0

ids=() cols=() lows=()
for row in "${rows[@]}"; do
    read -r id col tile <<<"$row"
    ids+=("$id") cols+=("$col") lows+=("$tile")
done
count=${#ids[@]}

flatten() {
    local i
    for (( i = count - 1; i >= 0; i-- )); do
        (( lows[i] > 1 )) || continue
        act consume-or-expel-window-right --id "${ids[i]}"
        act reset-window-height --id "${ids[i]}"
    done
}

columns() {
    local start=0 size percent i
    while (( $# )); do
        size=$1 percent=$2
        shift 2
        for (( i = start + 1; i < start + size; i++ )); do
            act consume-or-expel-window-left --id "${ids[i]}"
        done
        act set-window-width --id "${ids[start]}" "$percent%"
        if (( size > 1 )); then
            act focus-window --id "${ids[start]}"
            act set-column-display normal
        fi
        start=$(( start + size ))
    done
}

stacking() {
    local screen_w screen_h x y i step=32
    read -r screen_w screen_h < <(niri msg -j focused-output | jq -r '"\(.logical.width) \(.logical.height)"')
    x=$(( (screen_w - screen_w * 60 / 100 - step * (count - 1)) / 2 ))
    y=$(( (screen_h - screen_h * 70 / 100 - step * (count - 1)) / 2 - 20 ))
    (( x > 0 )) || x=0
    (( y > 0 )) || y=0
    for (( i = 0; i < count; i++ )); do
        act move-window-to-floating --id "${ids[i]}"
        act set-window-width --id "${ids[i]}" 60%
        act set-window-height --id "${ids[i]}" 70%
        act move-floating-window --id "${ids[i]}" -x "$(( x + step * i ))" -y "$(( y + step * i ))"
    done
}

case ${mode:-} in
    dwindle)  next=master ;;
    master)   next=stacking ;;
    stacking) next=scrolling ;;
    *)        next=dwindle ;;
esac
(( count < 4 )) && [[ $next == dwindle ]] && next=master

flatten
case $next in
    dwindle) columns $(( count / 2 )) 50 $(( count - count / 2 )) 50 ;;
    master) (( count < 2 )) || columns 1 55 $(( count - 1 )) 45 ;;
    stacking) stacking ;;
    scrolling) for id in "${ids[@]}"; do act set-window-width --id "$id" 50%; done ;;
esac

if [[ $next == stacking ]]; then
    echo "stacking ${ids[*]}" > "$run/$ws"
else
    act focus-column-first
    echo "$next" > "$run/$ws"
fi
[[ -z $focused ]] || act focus-window --id "$focused"
