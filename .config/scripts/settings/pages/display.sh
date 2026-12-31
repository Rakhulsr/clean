bright() { brightnessctl -m 2>/dev/null | cut -d, -f4; }

display_status() { echo "$(bright) · $(get_conf REFRESH | cut -d. -f1) Hz · $("$S/screen-mode.sh" status)"; }

night_temp() { sed -n "s/^NIGHT_TEMP=//p" "$S/idle.conf"; }

display_rows() {
    row brightness 󰃟 "Brightness" "$(bright)"
    row mode 󰖔 "Screen mode" "$("$S/screen-mode.sh" status)"
    row night 󰔎 "Night mode warmth" "$(night_temp)K"
    row refresh 󰍹 "Refresh rate" "$(get_conf REFRESH | cut -d. -f1) Hz"
    row scale 󰍉 "Scale" "$(get_conf SCALE)"
    row vrr 󰾆 "Variable refresh (VRR)" "$(get_conf VRR)"
    row monitors 󰍺 "Monitors" "$(monitors_status)"
    row ext_refresh 󰍹 "External refresh rate" "$(get_conf EXT_REFRESH | cut -d. -f1) Hz"
}

monitors_status() {
    local ext; ext=$(get_conf EXT_OUTPUT)
    if pgrep -x wl-mirror >/dev/null; then echo "duplicate"; return; fi
    if ! niri msg -j outputs | jq -e --arg o "$ext" 'has($o)' >/dev/null; then echo "laptop only (none connected)"
    elif ! niri msg -j outputs | jq -e '.["eDP-1"].logical' >/dev/null; then echo "external only"
    elif ! niri msg -j outputs | jq -e --arg o "$ext" '.[$o].logical' >/dev/null; then echo "laptop only"
    else echo "extend $(get_conf EXT_POS)"; fi
}

display_do() {
    local v
    case $1 in
      brightness) v=$(pick "Brightness" "" 100% 75% 50% 30% 10%) || return 0; brightnessctl -q set "$v" ;;
      mode)       v=$(pick "Screen mode" "$("$S/screen-mode.sh" status)" normal night reading focus) || return 0; "$S/screen-mode.sh" "$v" ;;
      night)      v=$(pick "Night mode warmth (lower is warmer)" "$(night_temp)K" 5500K 5000K 4500K 4000K 3500K 3000K) || return 0
                  sed -i "s/^NIGHT_TEMP=.*/NIGHT_TEMP=${v%K}/" "$S/idle.conf"
                  [[ $("$S/screen-mode.sh" status) != night ]] || "$S/screen-mode.sh" night ;;
      refresh)    v=$(pick "Refresh rate" "$(get_conf REFRESH | cut -d. -f1)" 144 60) || return 0
                  v=$(niri msg -j outputs | jq -r --arg o "$(get_conf OUTPUT)" --arg r "$v" \
                      '.[] | select(.name==$o) | .modes[] | select((.refresh_rate/1000|floor|tostring)==$r) | .refresh_rate/1000' | head -1)
                  [[ -n $v ]] && set_conf REFRESH "$v" ;;
      scale)      v=$(pick "Scale" "$(get_conf SCALE)" 1 1.25 1.5) || return 0; set_conf SCALE "$v" ;;
      vrr)        v=$(pick "Variable refresh" "$(get_conf VRR)" on-demand on off) || return 0; set_conf VRR "$v" ;;
      monitors)   local ext; ext=$(get_conf EXT_OUTPUT)
                  v=$(pick "Monitors" "$(monitors_status)" "extend right" "extend left" "extend above" "extend below" "duplicate" "external only" "laptop only") || return 0
                  [[ -n $v ]] || return 0
                  [[ $v == duplicate ]] || "$S/mirror.sh" off
                  case $v in
                    "extend "*)    niri msg output eDP-1 on; niri msg output "$ext" on; set_conf EXT_POS "${v#extend }" ;;
                    duplicate)     "$S/mirror.sh" on ;;
                    "external only") niri msg -j outputs | jq -e --arg o "$ext" 'has($o)' >/dev/null \
                                         || { notify "Monitors" "$ext is not connected"; return 0; }
                                     niri msg output "$ext" on; niri msg output eDP-1 off ;;
                    "laptop only")   niri msg output eDP-1 on; niri msg output "$ext" off ;;
                  esac ;;
      ext_refresh) local ext; ext=$(get_conf EXT_OUTPUT)
                  mapfile -t rates < <(niri msg -j outputs | jq -r --arg o "$ext" --arg m "$(get_conf EXT_MODE)" \
                      '.[$o].modes[]? | select("\(.width)x\(.height)"==$m) | .refresh_rate/1000|floor' | sort -rnu)
                  (( ${#rates[@]} )) || { notify-send "Monitor" "$ext not connected"; return 0; }
                  v=$(pick "External refresh" "$(get_conf EXT_REFRESH | cut -d. -f1)" "${rates[@]}") || return 0
                  v=$(niri msg -j outputs | jq -r --arg o "$ext" --arg r "$v" --arg m "$(get_conf EXT_MODE)" \
                      '.[$o].modes[] | select("\(.width)x\(.height)"==$m and (.refresh_rate/1000|floor|tostring)==$r) | .refresh_rate/1000' | head -1)
                  [[ -n $v ]] && set_conf EXT_REFRESH "$(printf '%.3f' "$v")" ;;
    esac
    return 0
}
