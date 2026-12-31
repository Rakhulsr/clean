#!/usr/bin/env bash
set -u
run="${XDG_RUNTIME_DIR:-/tmp}/niri-layout"
still="$HOME/.config/niri/layout.kdl"
mkdir -p "$run"
exec 9> "$run/lock"
flock -w 2 9 || exit 0

act() { niri msg action "$@" >/dev/null; }
ws=$(niri msg -j workspaces | jq -r '.[] | select(.is_focused) | .id')

tiles() {
    niri msg -j windows | jq -r --argjson ws "$ws" '
        [.[] | select(.workspace_id == $ws and (.is_floating | not) and .layout.pos_in_scrolling_layout != null)]
        | sort_by(.layout.pos_in_scrolling_layout)[]
        | "\(.id) \(.layout.pos_in_scrolling_layout[0]) \(.layout.pos_in_scrolling_layout[1])"'
}

read -r mode floated < <(cat "$run/$ws" 2>/dev/null)
focused=$(niri msg -j windows | jq -r '.[] | select(.is_focused) | .id')

stacked=()
if [[ ${mode:-} == stacking ]]; then
    mapfile -t stacked < <(niri msg -j windows | jq -r --argjson ws "$ws" --arg ids "${floated:-}" '
        ($ids | split(" ") | map(tonumber)) as $mine
        | .[] | select(.workspace_id == $ws and .is_floating and (.id | IN($mine[]))) | .id')
fi

mapfile -t rows < <(tiles)
(( ${#stacked[@]} > 0 || ${#rows[@]} > 1 )) || exit 0

thaw() {
    sleep 0.25
    : > "$still"
    act load-config-file
}
trap thaw EXIT
echo 'animations { off; }' > "$still"
act load-config-file
sleep 0.1

if (( ${#stacked[@]} > 0 )); then
    for id in "${stacked[@]}"; do
        act focus-window --id "$id"
        act move-window-to-tiling --id "$id"
    done
    mapfile -t rows < <(tiles)
fi

ids=()
for row in "${rows[@]}"; do ids+=("${row%% *}"); done
count=${#ids[@]}

flatten() {
    local id
    for _ in "${ids[@]}"; do
        id=$(tiles | awk '$3 > 1 && ($2 > col || ($2 == col && $3 > tile)) { col = $2; tile = $3; id = $1 } END { print id }')
        [[ -n $id ]] || break
        act consume-or-expel-window-right --id "$id"
    done
    for id in "${ids[@]}"; do act reset-window-height --id "$id"; done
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
        act focus-window --id "${ids[i]}"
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
    dwindle)
        columns $(( count / 2 )) 50 $(( count - count / 2 )) 50
        label="Dwindle" ;;
    master)
        (( count < 2 )) || columns 1 55 $(( count - 1 )) 45
        label="Master" ;;
    stacking)
        stacking
        label="Stacking" ;;
    scrolling)
        for id in "${ids[@]}"; do act set-window-width --id "$id" 50%; done
        label="Scrolling" ;;
esac

if [[ $next == stacking ]]; then
    echo "stacking ${ids[*]}" > "$run/$ws"
else
    (( count == 0 )) || act focus-window --id "${ids[0]}"
    act focus-column-first
    echo "$next" > "$run/$ws"
fi
[[ -z $focused ]] || act focus-window --id "$focused"
notify-send -a Layout -t 1200 -h string:x-canonical-private-synchronous:layout "Layout" "$label"
