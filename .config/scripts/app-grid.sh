#!/usr/bin/env bash
pgrep -x rofi >/dev/null && { pkill -x rofi; exit 0; }
exec rofi -show drun -theme "$HOME/.config/rofi/grid.rasi"
