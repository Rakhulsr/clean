#!/usr/bin/env bash
. "$HOME/.config/scripts/idle.conf"
args=(-w)
[[ -e $HOME/.cache/stay-awake ]] && DIM=0 LOCK=0 OFF=0
(( DIM > 0 ))  && args+=(timeout "$DIM" 'brightnessctl -q -s set 15%' resume 'brightnessctl -q -r')
(( LOCK > 0 )) && args+=(timeout "$LOCK" "$HOME/.config/scripts/lock.sh")
(( OFF > 0 ))  && args+=(timeout "$OFF" 'niri msg action power-off-monitors' resume 'niri msg action power-on-monitors')
args+=(before-sleep "$HOME/.config/scripts/lock.sh")
exec swayidle "${args[@]}"
