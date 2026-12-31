#!/usr/bin/env bash
zen="$HOME/.config/niri/zen.kdl"
if [[ -s $zen ]]; then
    : > "$zen"
    pkill -SIGUSR2 -x waybar
    msg="off"
else
    cat > "$zen" <<'KDL'
layout {
    gaps 0
    focus-ring { width 1; }
}
KDL
    pkill -SIGUSR1 -x waybar
    msg="on"
fi
notify-send -a "Zen" -t 1000 -h string:x-canonical-private-synchronous:zen "Zen mode $msg"
