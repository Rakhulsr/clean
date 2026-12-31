shopt -u patsub_replacement 2>/dev/null
S="$HOME/.config/scripts"
NIRI_ENV="$HOME/.config/niri/settings.env"
NIRI_KDL="$HOME/.config/niri/settings.kdl"

menu() {
    local prompt=$1; shift
    rofi -dmenu -i -p "$prompt" -markup-rows -no-custom \
        -theme "$HOME/.config/rofi/settings.rasi" "$@"
}
ask() {
    rofi -dmenu -p "$1" -theme "$HOME/.config/rofi/settings.rasi" \
        -theme-str 'listview { enabled: false; } entry { placeholder: "Type here..."; }' -mesg "${2:-}" </dev/null
}
toggle_conf() { [[ $(get_conf "$1") == on ]] && set_conf "$1" off || set_conf "$1" on; }
confirm() { [[ $(printf '󰄬  Yes\n󰜺  No' | menu "$1") == *Yes ]]; }
esc() { local t=${1//&/&amp;}; t=${t//</&lt;}; echo "${t//>/&gt;}"; }
dim() { printf "<span alpha='55%%'>%s</span>" "$(esc "$*")"; }
notify() { notify-send -a "Settings" -t 2500 "$@"; }

term_run() {
    kitty --class settings-term --title "$1" bash -c "printf '\e[1m\$ %s\e[0m\n\n' \"\$1\"; eval \"\$1\"; printf '\n\e[2mDone. Press any key to close.\e[0m'; read -rsn1" _ "$2" &
    disown
    exit 0
}

get_conf() { sed -n "s/^$1=//p" "$NIRI_ENV"; }
set_conf() {
    local old; old=$(get_conf "$1")
    _put_conf "$1" "$2"
    render_niri || { _put_conf "$1" "$old"; return 1; }
}
_put_conf() {
    if grep -q "^$1=" "$NIRI_ENV"; then sed -i "s|^$1=.*|$1=$2|" "$NIRI_ENV"; else echo "$1=$2" >> "$NIRI_ENV"; fi
}
render_niri() {
    ( set -a; . "$NIRI_ENV"
      vrr=""; [[ $VRR == on-demand ]] && vrr="variable-refresh-rate on-demand=true"; [[ $VRR == on ]] && vrr="variable-refresh-rate"
      tap=""; [[ $TP_TAP == on ]] && tap="tap"
      nat=""; [[ $TP_NATURAL == on ]] && nat="natural-scroll"
      dwt=""; [[ ${TP_DWT:-on} == on ]] && dwt="dwt"
      ext_off=""; [[ ${TP_WITH_MOUSE:-on} == off ]] && ext_off="disabled-on-external-mouse"
      caps=""; case ${KB_CAPS:-normal} in escape) caps='options "caps:escape"' ;; ctrl) caps='options "ctrl:nocaps"' ;; esac
      numlock=""; [[ ${KB_NUMLOCK:-off} == on ]] && numlock="numlock"
      mnat=""; [[ ${MOUSE_NATURAL:-off} == on ]] && mnat="natural-scroll"
      ffm=""; [[ ${FOCUS_MOUSE:-on} == on ]] && ffm='focus-follows-mouse max-scroll-amount="0%"'
      warp=""; [[ ${WARP_MOUSE:-on} == on ]] && warp="warp-mouse-to-focus"
      corner=""; [[ ${HOT_CORNER:-on} == off ]] && corner="off"
      case ${ANIM:-normal} in off) anim="off" ;; fast) anim="slowdown 0.6" ;; slow) anim="slowdown 1.6" ;; *) anim="slowdown 1.0" ;; esac
      powerkey=""; powerbind=""
      [[ ${POWER_KEY:-suspend} == poweroff ]] && { powerkey="disable-power-key-handling"; powerbind='XF86PowerOff allow-when-locked=true { spawn "systemctl" "poweroff"; }'; }
      [[ $POWER_KEY == menu ]] && { powerkey="disable-power-key-handling"; powerbind='XF86PowerOff { spawn-sh "$HOME/.config/scripts/session.sh"; }'; }
      lid=""; [[ ${LID:-suspend} == lock ]] && lid='lid-close { spawn "bash" "-c" "exec $HOME/.config/scripts/lock.sh"; }'
      lw=$(awk -v m="${MODE%x*}" -v s="$SCALE" 'BEGIN{printf "%d", m/s}')
      lh=$(awk -v m="${MODE#*x}" -v s="$SCALE" 'BEGIN{printf "%d", m/s}')
      ew=${EXT_MODE%x*}; eh=${EXT_MODE#*x}
      case ${EXT_POS:-right} in
        left)  lpos="x=$ew y=0";  epos="x=0 y=0" ;;
        above) lpos="x=0 y=$eh";  epos="x=0 y=0" ;;
        below) lpos="x=0 y=0";    epos="x=0 y=$lh" ;;
        *)     lpos="x=0 y=0";    epos="x=$lw y=0" ;;
      esac
      cat > "$NIRI_KDL.tmp" <<KDL
output "$OUTPUT" {
    mode "${MODE}@${REFRESH}"
    scale $SCALE
    $vrr
    position $lpos
}

output "$EXT_OUTPUT" {
    mode "${EXT_MODE}@${EXT_REFRESH}"
    scale 1
    position $epos
}

input {
    keyboard {
        xkb {
            layout "$KB_LAYOUT"
            $caps
        }
        $numlock
        repeat-delay $KB_REPEAT_DELAY
        repeat-rate $KB_REPEAT_RATE
    }
    touchpad {
        $tap
        $dwt
        $ext_off
        tap-button-map "left-right-middle"
        $nat
        accel-speed $TP_ACCEL
        scroll-factor $TP_SCROLL
    }
    mouse {
        accel-profile "${MOUSE_PROFILE:-flat}"
        accel-speed ${MOUSE_SPEED:-0.0}
        $mnat
    }
    $ffm
    $warp
    $powerkey
}

switch-events {
    $lid
}

binds {
    $powerbind
}

gestures {
    hot-corners {
        $corner
    }
}

layout {
    gaps $GAPS
    focus-ring {
        width ${RING:-2}
    }
}

animations {
    $anim
}

window-rule {
    geometry-corner-radius $RADIUS
    clip-to-geometry true
}
KDL
    ) || { rm -f "$NIRI_KDL.tmp"; notify -u critical "Settings" "Could not write the niri settings"; return 1; }
    [[ -f $NIRI_KDL ]] && cp "$NIRI_KDL" "$NIRI_KDL.bak"
    mv "$NIRI_KDL.tmp" "$NIRI_KDL"
    if ! niri validate >/dev/null 2>&1; then
        [[ -f $NIRI_KDL.bak ]] && mv "$NIRI_KDL.bak" "$NIRI_KDL"
        notify -u critical "Settings" "niri rejected the change; previous value kept"
        return 1
    fi
    rm -f "$NIRI_KDL.bak"
}

row() {
    local pad=$(( 37 - ${#3} )); (( pad < 2 )) && pad=2
    printf "%s\t<span size='x-large' rise='-2pt'>%s</span>  %s%*s%s\n" "$1" "$2" "$(esc "$3")" "$pad" "" "$(dim "${4:-}")"
}
page() {
    local id=$1 title=$2 sel=0 out key
    while :; do
        out=$("${id}_rows" | menu "$title" -display-columns 2 -display-column-separator $'\t' \
              -format 'i s' -selected-row "$sel") || return 0
        sel=${out%% *}; out=${out#* }; key=${out%%$'\t'*}
        "${id}_do" "$key" || return 0
    done
}
pick() {
    local title=$1 cur=$2 o c; shift 2
    c=$(for o in "$@"; do
        [[ $o == "$cur" ]] && printf '󰄬  %s\n' "$o" || printf '   %s\n' "$o"
    done | menu "$title") || return 1
    sed -E 's/^(󰄬|  ) +//' <<<"$c"
}
