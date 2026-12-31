#!/usr/bin/env bash
run="${XDG_RUNTIME_DIR:-/tmp}"
history="$run/niri-workspace-history"
pass="$run/niri-special-pass"
escape_kdl="$HOME/.config/niri/special.kdl"
escape_bind=$'binds {\n    Escape hotkey-overlay-title=null { spawn-sh "$HOME/.config/scripts/workspace.sh special"; }\n}\n'
declare -A name idx output home
focused="" current="" previous="" before=""

request() { niri msg raw-request <<<"$1" >/dev/null 2>&1; }
focus() { request "{\"Action\":{\"FocusWorkspace\":{\"reference\":{\"Id\":$1}}}}"; }

write_file() {
    [[ -e $1 && $(<"$1") == "${2%$'\n'}" ]] && return
    printf '%s' "$2" > "$1"
}

allowed() {
    local stamp
    stamp=$(stat -c %.3Y "$pass" 2>/dev/null) || return 1
    rm -f "$pass" || return 1
    (( $(date +%s%3N) - ${stamp/[.,]/} < 2000 ))
}

bounce() {
    local id best="" out
    if [[ -n $before && ${name[$before]:-} == special ]]; then
        focus "$before"
        return
    fi
    out=${output[$focused]:-}
    for id in "${!idx[@]}"; do
        [[ ${output[$id]} == "$out" && ${name[$id]} != special && ${name[$id]} != wall ]] || continue
        if [[ -z $best ]] || (( ${idx[$id]} < ${idx[$best]} )); then best=$id; fi
    done
    [[ -z $best ]] || focus "$best"
}

special_escape() {
    local id text=""
    if [[ -n $focused && ${name[$focused]:-} == special ]]; then
        text=$escape_bind
        for id in "${!home[@]}"; do
            [[ ${home[$id]%:*} == "$focused" ]] && { text=""; break; }
        done
    fi
    write_file "$escape_kdl" "$text"
}

entered() {
    focused=$1
    local n=${name[$1]:-}
    if [[ $n == wall ]] || { [[ $n == special && -n $before && $before != "$1" ]] && ! allowed; }; then
        bounce
        return
    fi
    before=$1
    if [[ $n != special && $1 != "$current" ]]; then
        previous=$current current=$1
        write_file "$history" "$current ${previous:-0}"$'\n'
    fi
    special_escape
}

now=""
handle() {
    local kind=$1 a=${2:-} b=${3:-} c=${4:-} d=${5:-} e=${6:-}
    case $kind in
        ws-reset) name=() idx=() output=() now="" ;;
        ws)
            idx[$a]=$b output[$a]=$c name[$a]=$e
            [[ $d == true ]] && now=$a ;;
        ws-done) [[ -n $now && $now != "$focused" ]] && entered "$now" ;;
        activated) [[ $b == true ]] && entered "$a" ;;
        win-reset) home=() ;;
        win) home[$a]="$b:$c" ;;
        win-done) special_escape ;;
        open)
            if [[ ${name[$b]:-} == wall && -n $before && -n ${idx[$before]:-} ]]; then
                request "{\"Action\":{\"MoveWindowToWorkspace\":{\"window_id\":$a,\"reference\":{\"Id\":$before},\"focus\":true}}}"
            elif [[ ${home[$a]:-} != "$b:$c" ]]; then
                home[$a]="$b:$c"
                special_escape
            fi ;;
        closed)
            unset "home[$a]"
            special_escape ;;
    esac
    return 0
}

events() {
    niri msg -j event-stream | jq --unbuffered -r '
        if .WorkspacesChanged then
            "ws-reset",
            (.WorkspacesChanged.workspaces[] | "ws \(.id) \(.idx) \(.output // "-") \(.is_focused) \(.name // "-")"),
            "ws-done"
        elif .WorkspaceActivated then .WorkspaceActivated | "activated \(.id) \(.focused)"
        elif .WindowsChanged then
            "win-reset",
            (.WindowsChanged.windows[] | "win \(.id) \(.workspace_id) \(.is_floating)"),
            "win-done"
        elif .WindowOpenedOrChanged then .WindowOpenedOrChanged.window | "open \(.id) \(.workspace_id) \(.is_floating)"
        elif .WindowClosed then "closed \(.WindowClosed.id)"
        else empty end'
}

main() {
    exec 9> "$run/niri-keeper.lock"
    flock -n 9 || exit 0
    local kind a b c d e
    while read -r kind a b c d e; do
        handle "$kind" "$a" "$b" "$c" "$d" "$e"
    done < <(events 9>&-)
}

[[ ${BASH_SOURCE[0]} == "$0" ]] && main
