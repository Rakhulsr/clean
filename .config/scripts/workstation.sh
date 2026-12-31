#!/usr/bin/env bash
set -u
ROOTS=("$HOME/Projects")
DEFAULT=(Terminal VSCodium)
WAIT=15

. "$HOME/.config/scripts/settings/lib.sh"
conf="$HOME/.config/scripts/workstation.conf"
saved="$HOME/.local/state/workstation"
live="${XDG_RUNTIME_DIR:-/tmp}/workstation"
mkdir -p "$saved" "$live"
slug() { local s=${1#"$HOME"/}; echo "${s//\//%}"; }

ws_json() { niri msg -j workspaces; }
open_ws() {
    local id; id=$(cat "$live/$(slug "$1")" 2>/dev/null) || return 1
    ws_json | jq -er --argjson i "${id:-0}" '.[] | select(.id == $i and .active_window_id != null) | .id'
}
focus_ws() {
    local out idx
    [[ $(ws_json | jq '.[] | select(.is_focused) | .id') == "$1" ]] && return
    read -r out idx < <(ws_json | jq -r --argjson i "$1" '.[] | select(.id == $i) | "\(.output) \(.idx)"')
    niri msg action focus-monitor "$out"; niri msg action focus-workspace "$idx"
}
windows_of() { niri msg -j windows | jq -r --arg a "$1" '.[] | select((.app_id // "" | ascii_downcase) == ($a | ascii_downcase)) | .id' | sort; }
focused_id() { niri msg -j focused-window | jq -r '.id // empty'; }

folder_row() {
    local d=$1 st="" b c icon=󰉋
    if b=$(git -C "$d" branch --show-current 2>/dev/null); then
        st="${b:-detached}"
        c=$(set -o pipefail; timeout 0.5 git -C "$d" --no-optional-locks status --porcelain 2>/dev/null | wc -l) \
            && (( c )) && st+=" · $c changed"
    fi
    open_ws "$d" >/dev/null && { icon=󰄬; st="open${st:+ · $st}"; }
    printf '%s  %s   %s\n' "$icon" "$(esc "${d##*/}")" "$(dim "$st")"
}
pick_folder() {
    local dirs d t k idx rows
    mapfile -t dirs < <({ for d in "${ROOTS[@]}"; do printf '%s\n' "$d"/*/; done; head -qn1 "$saved"/* 2>/dev/null; } | sed 's:/$::' | sort -u \
        | while read -r d; do
            [[ -d $d ]] || continue
            t=$(stat -c %Y "$saved/$(slug "$d")" "$d/.git/index" "$d" 2>/dev/null | sort -rn | head -n1); printf '%s\t%s\n' "$t" "$d"
          done | sort -rn | cut -f2-)
    rows=$(mktemp -d)
    for k in "${!dirs[@]}"; do folder_row "${dirs[k]}" > "$rows/$k" & done; wait
    idx=$({ for k in "${!dirs[@]}"; do cat "$rows/$k"; done; printf '󰝰  Another folder…\n'; } | menu "Folder" -format i); t=$?
    rm -rf "$rows"; (( t == 0 )) || return 1
    if (( idx < ${#dirs[@]} )); then dir=${dirs[idx]}; return 0; fi
    mapfile -t dirs < <(fd --type d --max-depth 4 -E node_modules . "$HOME" | sed 's:/$::')
    idx=$(for d in "${dirs[@]}"; do esc "${d#"$HOME"/}"; done | menu "Another folder" -format i) || return 1
    dir=${dirs[idx]}
}

declare -A T_ICON T_APP T_CMD; TOOLS=()
trim() { local s=$1; s=${s#"${s%%[![:space:]]*}"}; echo "${s%"${s##*[![:space:]]}"}"; }
load_tools() {
    local n i a c id name term exec known=" "
    while IFS='|' read -r n i a c; do
        n=$(trim "$n"); [[ -z $n || $n == \#* || -z $c ]] && continue
        TOOLS+=("$n"); T_ICON[$n]=$(trim "$i"); T_APP[$n]=$(trim "$a"); T_CMD[$n]=$(trim "$c"); known+="${T_APP[$n],,} "
    done < "$conf"
    while IFS=$'\x1f' read -r id name a term exec; do
        [[ $known == *" ${id,,} "* || -n ${T_CMD[$name]:-} ]] && continue
        TOOLS+=("$name"); T_ICON[$name]=󰏗; T_APP[$name]=${a:-$id}
        if [[ $term == true ]]; then T_APP[$name]=kitty; T_CMD[$name]="kitty -d \"\$dir\" $exec"; else T_CMD[$name]="gtk-launch '$id'"; fi
    done < <(awk '
        function out() { if (id != "" && !(id in seen)) { seen[id] = 1
            if (!hide && name != "") printf "%s\x1f%s\x1f%s\x1f%s\x1f%s\n", id, name, wm, term, ex } }
        FNR == 1 { out(); id = FILENAME; sub(/.*\//, "", id); sub(/\.desktop$/, "", id); name = wm = term = ex = ""; hide = 0; on = 0 }
        /^\[/ { on = ($0 == "[Desktop Entry]"); next }
        !on { next }
        /^Name=/ { name = substr($0, 6) }
        /^StartupWMClass=/ { wm = substr($0, 16) }
        /^Terminal=/ { term = substr($0, 10) }
        /^Exec=/ { ex = substr($0, 6); gsub(/ *%[a-zA-Z]/, "", ex) }
        /^(NoDisplay|Hidden)=true/ { hide = 1 }
        END { out() }' ~/.local/share/applications/*.desktop /usr/share/applications/*.desktop 2>/dev/null | sort -t $'\x1f' -f -k2)
}
tool_state() { [[ $1 == Tailscale ]] && tailscale status >/dev/null 2>&1 && echo "already on"; }
picked_at() { local k; for k in "${!picked[@]}"; do [[ ${picked[k]} == "$1" ]] && { echo "$k"; return 0; }; done; return 1; }

pick_tools() {
    local ws=$1 out key k t go list
    while :; do
        list=$(printf '%s, ' "${picked[@]}"); list=${list%, }
        if [[ -n $ws ]]; then go="Go to the workspace"; (( ${#picked[@]} )) && go="Open here too"; else go="Open"; fi
        out=$({ row go 󰐊 "$go" "${list:-no tools chosen}"
                for k in "${!picked[@]}"; do t=${picked[k]}; row "$t" 󰄬 "$t" "$((k + 1)) · Enter removes"; done
                for t in "${TOOLS[@]}"; do picked_at "$t" >/dev/null || row "$t" "${T_ICON[$t]}" "$t" "$(tool_state "$t")"; done
              } | menu "${dir##*/}" -display-columns 2 -display-column-separator $'\t' -selected-row 0) || return 1
        key=${out%%$'\t'*}
        if [[ $key == go ]]; then
            [[ -n $ws ]] || (( ${#picked[@]} )) && return 0
        elif k=$(picked_at "$key"); then unset "picked[k]"; picked=("${picked[@]}")
        else picked+=("$key"); fi
    done
}

open_tool() {
    local t=$1 ws=$2 app=${T_APP[$1]} before was win="" now where idx taken=""
    before=$(windows_of "$app"); was=$(focused_id)
    ( cd "$dir" && dir=$dir setsid -f bash -c "${T_CMD[$t]}" ) >/dev/null 2>&1
    [[ $app == - ]] && return 0
    for _ in $(seq $((WAIT * 5))); do
        sleep 0.2
        win=$(comm -13 <(echo "$before") <(windows_of "$app") | head -n1); [[ -n $win ]] && break
        now=$(focused_id); [[ $now != "$was" ]] && grep -qx -- "$now" <<<"$before" && { win=$now; taken=1; break; }
    done
    [[ -n $win ]] || return 0
    where=$(niri msg -j windows | jq -r --argjson w "$win" '.[] | select(.id == $w) | .workspace_id')
    if [[ $where != "$ws" ]]; then
        idx=$(ws_json | jq -r --argjson i "$ws" '.[] | select(.id == $i) | .idx')
        [[ -n $idx ]] && niri msg action move-window-to-workspace --window-id "$win" --focus false "$idx"
        [[ -n $taken ]] && niri msg action focus-window --id "$win"
    fi
}

main() {
    pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
    local s ws idx t
    load_tools
    pick_folder || exit 0
    s=$(slug "$dir"); ws=$(open_ws "$dir"); picked=()
    if [[ -z $ws ]]; then
        while read -r t; do [[ -n ${T_CMD[$t]:-} ]] && picked+=("$t"); done < <(tail -n +2 "$saved/$s" 2>/dev/null)
        (( ${#picked[@]} )) || picked=("${DEFAULT[@]}")
    fi
    pick_tools "$ws" || exit 0

    if [[ -n $ws ]]; then
        focus_ws "$ws"
        [[ -s $saved/$s ]] || printf '%s\n' "$dir" "${DEFAULT[@]}" > "$saved/$s"
        for t in "${picked[@]}"; do grep -qxF -- "$t" "$saved/$s" 2>/dev/null || echo "$t" >> "$saved/$s"; done
    else
        read -r ws idx < <(ws_json | jq -r '(.[] | select(.is_focused) | .output) as $o | [.[] | select(.output == $o)] | max_by(.idx) | "\(.id) \(.idx)"')
        niri msg action focus-workspace "$idx"
        echo "$ws" > "$live/$s"
        printf '%s\n' "$dir" "${picked[@]}" > "$saved/$s"
    fi
    for t in "${picked[@]}"; do open_tool "$t" "$ws"; done
}
[[ ${BASH_SOURCE[0]} == "$0" ]] && main
