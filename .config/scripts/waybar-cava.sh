#!/usr/bin/env bash
set -u
conf="$HOME/.config/cava/config_waybar"
bars="▁▂▃▄▅▆▇█"
hide_frames=$(sed -n 's/^framerate *= *//p' "$conf")
LOOP_PID="" FOLLOW_PID=""
stop_loop() {
    [[ -n $LOOP_PID ]] || return 0
    pkill -P "$LOOP_PID" 2>/dev/null
    kill "$LOOP_PID" 2>/dev/null
    wait "$LOOP_PID" 2>/dev/null
    LOOP_PID=""
}
cleanup() { stop_loop; [[ -n $FOLLOW_PID ]] && kill "$FOLLOW_PID" 2>/dev/null; exit 0; }
trap cleanup EXIT INT TERM

echo ""

run_cava() {
    trap - EXIT INT TERM
    coproc CAVA { exec cava -p "$conf"; }
    trap 'kill ${CAVA_PID:-} 2>/dev/null' EXIT TERM
    local silent=$hide_frames line out i
    while IFS= read -r line <&"${CAVA[0]}"; do
        line=${line//;/}
        if [[ $line =~ ^0+$ ]]; then
            (( silent++ ))
            if (( silent == hide_frames + 1 )); then echo ""
            elif (( silent == 1 )); then echo "${line//0/▁}"; fi
        else
            silent=0; out=""
            for (( i=0; i<${#line}; i++ )); do out+=${bars:${line:i:1}:1}; done
            echo "$out"
        fi
    done
}

coproc PLAYER { exec playerctl --follow status 2>/dev/null; }
FOLLOW_PID=$PLAYER_PID; exec 3<&"${PLAYER[0]}"
while IFS= read -r status <&3; do
    if [[ $status == Playing ]]; then
        if [[ -z $LOOP_PID ]] || ! kill -0 "$LOOP_PID" 2>/dev/null; then
            run_cava & LOOP_PID=$!
        fi
    else
        stop_loop
        echo ""
    fi
done
