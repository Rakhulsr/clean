#!/usr/bin/env bash
set -uo pipefail

self="$HOME/.config/scripts/bgselector.sh"
WALL_DIR="$HOME/Pictures/Wallpapers"
ONLINE_DIR="$WALL_DIR/Online"
CACHE_DIR="$HOME/.cache/thumbnails/bgselector-169"
CURRENT_FILE="$HOME/.cache/current-wallpaper"
THEME="$HOME/.config/rofi/bgselector/style.rasi"
THUMB="480x270"
run="${XDG_RUNTIME_DIR:-/tmp}/wallpaper-picker"
say() { notify-send -a Wallpaper -t 2500 -h string:x-canonical-private-synchronous:wallpaper "Wallpaper" "$@"; }

if [[ ${1:-} == preview ]]; then
    echo $$ > "$run/latest"; sleep 0.25
    [[ $(cat "$run/latest" 2>/dev/null) == $$ ]] || exit 0
    img=$(awk -F'\t' -v l="${*:2}" '$1 == l { print $2; exit }' "$run/map")
    [[ -f $img ]] && exec awww img "$img" --transition-type fade --transition-duration 0.4 --transition-fps 60
    exit 0
fi

mkdir -p "$CACHE_DIR" "$run"
current=$(cat "$CURRENT_FILE" 2>/dev/null || true)
list_walls() {
    mapfile -t walls < <(find "$WALL_DIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
        -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.bmp' -o -iname '*.avif' \) | sort)
}

apply() {
    local img=$1
    awww img "$img" --transition-type grow --transition-pos 0.5,0.5 \
        --transition-duration 1.1 --transition-fps 144 --transition-bezier .25,.1,.25,1 &
    "$HOME/.config/scripts/theme-sync.sh" "$img" &
    wait
}

random_wall() {
    local pick
    while :; do
        pick=${walls[RANDOM % ${#walls[@]}]}
        [[ $pick != "$current" || ${#walls[@]} -eq 1 ]] && break
    done
    echo "$pick"
}

carousel() { rofi -dmenu -i -no-custom -show-icons -format i -p "${1:-Wallpaper}" -theme "$THEME" "${@:2}"; }

tile() {
    local out="$CACHE_DIR/.tile-$1.png"
    [[ -f $out ]] || magick -size "$THUMB" gradient:'#3a3346'-'#1b1822' -font "$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font')" \
        -pointsize 110 -fill '#d9cfe8' -gravity center -annotate 0 "$2" "$out" 2>/dev/null
    echo "$out"
}

online() {
    local q page=1 json n idx dir="$HOME/.cache/thumbnails/wallhaven" url file args
    q=$(printf '%s\n' "Popular this month" Anime Nature Minimal Space City Dark "Pixel art" \
        | rofi -dmenu -i -p "Online" -theme "$HOME/.config/rofi/settings.rasi" \
               -theme-str 'entry { placeholder: "Type anything, e.g. rainy tokyo"; }') || return 0
    [[ -n $q ]] || return 0
    mkdir -p "$dir" "$ONLINE_DIR"
    find "$dir" -type f -mtime +7 -delete 2>/dev/null
    json=$(mktemp); trap 'rm -f "$json"' RETURN
    while :; do
        args=(--data-urlencode "q=$q" -d sorting=relevance)
        [[ $q == "Popular this month" ]] && args=(-d sorting=toplist -d topRange=1M)
        say "Searching…"
        curl -fsS -m 20 -G https://wallhaven.cc/api/v1/search "${args[@]}" -d categories=110 -d purity=100 \
            -d atleast=1920x1080 -d ratios=16x9,16x10 -d "page=$page" -o "$json" || { say "Could not reach wallhaven.cc"; return 1; }
        n=$(jq '.data | length' "$json")
        (( n )) || { say "Nothing found for “$q”"; return 0; }
        jq -r --arg d "$dir" '.data[] | .thumbs.large as $u | "\($u)\n\($d)/\(.id).jpg"' "$json" \
            | while read -r url && read -r file; do [[ -s $file ]] || printf '%s\0%s\0' "$url" "$file"; done \
            | xargs -0 -r -n2 -P 8 sh -c 'curl -fsS -m 15 "$0" -o "$1" || rm -f "$1"'
        idx=$({ jq -r --arg d "$dir" '.data[] | "\(.resolution)  ·  \(.file_size / 1048576 * 10 | round / 10) MB\u0000icon\u001f\($d)/\(.id).jpg"' "$json"
                if (( page < $(jq .meta.last_page "$json") )); then printf '󰁔  More\0icon\037%s\n' "$(tile more 󰁔)"; fi
              } | carousel "$q · $page" -theme-str 'entry { placeholder: "←/→ to browse, Enter downloads and applies"; }') || return 0
        (( idx < n )) && break
        (( page++ ))
    done
    url=$(jq -r ".data[$idx].path" "$json"); file="$ONLINE_DIR/${url##*/}"
    if [[ ! -s $file ]]; then
        say "Downloading…"
        curl -fsS -m 120 "$url" -o "$file.part" && magick identify "$file.part[0]" >/dev/null 2>&1 && mv "$file.part" "$file" \
            || { rm -f "$file.part"; say "Download failed"; return 1; }
    fi
    apply "$file"
}

thumb_of() {
    local rel=${1#"$WALL_DIR/"}
    rel=${rel//\//_}
    echo "$CACHE_DIR/$rel.jpg"
}
make_thumb() {
    magick "$1[0]" -define jpeg:size=960x540 -filter Triangle -strip \
        -thumbnail "$3^" -gravity center -extent "$3" -quality 88 +repage "$2" 2>/dev/null
}
export -f make_thumb
make_thumbs() {
    local w t todo=()
    for w in "${walls[@]}"; do t=$(thumb_of "$w"); [[ -f $t ]] || todo+=("$w" "$t"); done
    (( ${#todo[@]} )) || return 0
    (( ${#todo[@]} > 8 )) && say "Generating thumbnails…"
    printf '%s\0%s\0' "${todo[@]}" | xargs -0 -n2 -P "$(nproc)" bash -c 'make_thumb "$1" "$2" '"$THUMB" _
}

home_ws=""
focused_ws() { niri msg -j workspaces | jq -r '.[] | select(.is_focused) | "\(.id) \(.idx)"'; }
show_desktop() {
    local idx last
    read -r home_ws idx < <(focused_ws)
    printf '%s\n' 'layer-rule { match namespace="^rofi$"; background-effect { blur false; }; }' > "$HOME/.config/niri/picker.kdl"
    last=$(niri msg -j workspaces | jq '(.[] | select(.is_focused) | .output) as $o | [.[] | select(.output == $o) | .idx] | max')
    [[ $last == "$idx" ]] || niri msg action focus-workspace "$last"
}
leave_desktop() {
    [[ -n $home_ws ]] || return 0
    local id idx
    : > "$HOME/.config/niri/picker.kdl"
    read -r id idx < <(focused_ws)
    if [[ $id != "$home_ws" ]]; then
        idx=$(niri msg -j workspaces | jq --argjson i "$home_ws" '.[] | select(.id == $i) | .idx')
        [[ -n $idx ]] && { : > "${XDG_RUNTIME_DIR:-/tmp}/niri-special-pass"; niri msg action focus-workspace "$idx"; }
    fi
    home_ws=""
}

keep_copy() {
    local to="$WALL_DIR/${1##*/}"
    [[ ! -e $to ]] || cmp -s -- "$1" "$to" || to="$WALL_DIR/$(date +%s)-${1##*/}"
    [[ -e $to ]] || cp -- "$1" "$to" || return 1
    echo "$to"
}

picker() {
    local w name label sel idx rc i rows img
    rows=$(mktemp); trap 'rm -f "$rows"' RETURN
    show_desktop; trap leave_desktop EXIT; trap 'exit 1' TERM INT
    while :; do
        list_walls; make_thumbs
        { printf '󰒝  Random\0icon\037%s\n' "$(tile random 󰒝)"
          printf '󰖟  Search online\0icon\037%s\n' "$(tile online 󰖟)"
          printf '󰉋  From a file\0icon\037%s\n' "$(tile file 󰉋)"; } > "$rows"
        : > "$run/map"; sel=0; i=3
        for w in "${walls[@]}"; do
            name=$(basename "${w%.*}")
            name=$(tr -d "\"'\\\\" <<<"$name" | xargs); label=$name
            [[ $w == "$current" ]] && { label="● $name"; sel=$i; }
            printf '%s\0icon\037%s\n' "$label" "$(thumb_of "$w")" >> "$rows"
            printf '%s\t%s\n' "$label" "$w" >> "$run/map"
            (( i++ ))
        done
        idx=$(carousel "Wallpaper" -selected-row "$sel" -kb-custom-1 "Alt+Delete" \
              -on-selection-changed "$self preview {entry}" < "$rows"); rc=$?
        echo done > "$run/latest"
        if (( rc == 10 && idx >= 3 )); then
            w=${walls[idx - 3]}
            [[ $w == "$current" ]] && { say "This one is in use"; continue; }
            gio trash "$w" && rm -f "$(thumb_of "$w")" && say "Moved to the trash"
            continue
        fi
        break
    done
    leave_desktop
    case $rc:$idx in
      0:0) (( ${#walls[@]} )) && apply "$(random_wall)" ;;
      0:1) restore; online ;;
      0:2) restore; img=$("$HOME/.config/scripts/lib/pick-image.sh" "Choose a wallpaper") || return 0
           [[ $img == "$WALL_DIR"/* ]] || img=$(keep_copy "$img") || return 0
           apply "$img" ;;
      0:*) apply "${walls[idx - 3]}" ;;
      *)   restore ;;
    esac
}
restore() {
    sleep 0.1
    [[ -f $current ]] && ! awww query | grep -qF "image: $current" \
        && awww img "$current" --transition-type fade --transition-duration 0.4 --transition-fps 60
    return 0
}

if [[ ${1:-} == random ]]; then
    list_walls; (( ${#walls[@]} )) && apply "$(random_wall)"
    exit 0
fi
pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
mkdir -p "$WALL_DIR"
[[ ${1:-} == online ]] && { online; exit; }
picker
