#!/usr/bin/env bash
: > "$HOME/.config/niri/zen.kdl"
: > "$HOME/.config/niri/layout.kdl"
niri msg action do-screen-transition --delay-ms 4000
for _ in $(seq 60); do
    niri msg -j layers | grep -q '"waybar"' && awww query 2>/dev/null | grep -q 'image:' && break
    sleep 0.05
done
sleep 0.2
niri msg action do-screen-transition --delay-ms 0
