input_status() { echo "$(get_conf KB_LAYOUT) · touchpad $(get_conf TP_ACCEL)"; }

speed_name() { case $1 in 0.0) echo slow;; 0.2) echo normal;; 0.4) echo fast;; 0.6) echo faster;; *) echo "$1";; esac; }
repeat_name() { case "$1/$2" in 400/30) echo slow;; 250/50) echo normal;; 200/60) echo fast;; *) echo "$1 ms · $2/s";; esac; }

led_get() { brightnessctl -d "platform::$1" get 2>/dev/null; }
light_name() { case $1 in "") echo "not available";; 0) echo off;; 1) echo low;; *) echo high;; esac; }

input_rows() {
    row layout 󰌌 "Keyboard layout" "$(get_conf KB_LAYOUT)"
    row repeat 󰑖 "Key repeat" "$(repeat_name "$(get_conf KB_REPEAT_DELAY)" "$(get_conf KB_REPEAT_RATE)")"
    row caps 󰪛 "Caps Lock key" "$(get_conf KB_CAPS)"
    row numlock 󰎠 "Num Lock at login" "$(get_conf KB_NUMLOCK)"
    row light 󰌌 "Keyboard backlight" "$(light_name "$(led_get kbd_backlight)")"
    row fnlock 󰊕 "Fn lock" "$( [[ $(led_get fnlock) == 1 ]] && echo on || echo off)"
    row tap 󰍽 "Tap to click" "$(get_conf TP_TAP)"
    row natural 󰆽 "Touchpad natural scrolling" "$(get_conf TP_NATURAL)"
    row accel 󰓅 "Touchpad speed" "$(speed_name "$(get_conf TP_ACCEL)")"
    row scroll 󰡏 "Touchpad scroll speed" "$(get_conf TP_SCROLL)"
    row dwt 󰟸 "Pause touchpad while typing" "$(get_conf TP_DWT)"
    row withmouse 󰍾 "Touchpad with a mouse plugged in" "$(get_conf TP_WITH_MOUSE)"
    row mspeed 󰍽 "Mouse speed" "$(get_conf MOUSE_SPEED)"
    row mprofile 󰓅 "Mouse acceleration" "$( [[ $(get_conf MOUSE_PROFILE) == flat ]] && echo off || echo on)"
    row mnatural 󰆽 "Mouse natural scrolling" "$(get_conf MOUSE_NATURAL)"
    row ffm 󰇀 "Focus follows the mouse" "$(get_conf FOCUS_MOUSE)"
    row warp 󰆿 "Mouse jumps to the focused window" "$(get_conf WARP_MOUSE)"
    row corner 󰁛 "Top left corner opens the overview" "$(get_conf HOT_CORNER)"
    row keys 󰌆 "Keyboard shortcuts" "Mod+/"
}

input_do() {
    local v
    case $1 in
      layout)  v=$(pick "Keyboard layout" "$(get_conf KB_LAYOUT)" us "us,id" gb de fr jp "Other…") || return 0
               [[ $v == "Other…" ]] && { v=$(ask "xkb layout" "e.g. us,ru  (comma = several, switch with niri bind)") || return 0; }
               [[ -n $v ]] || return 0
               if [[ $v =~ ^[A-Za-z0-9_,-]+$ ]]; then set_conf KB_LAYOUT "$v"
               else notify -u critical "Keyboard layout" "Use layout names such as us,ru without spaces"; fi ;;
      repeat)  v=$(pick "Key repeat" "$(repeat_name "$(get_conf KB_REPEAT_DELAY)" "$(get_conf KB_REPEAT_RATE)")" slow normal fast) || return 0
               case $v in slow) set_conf KB_REPEAT_DELAY 400; set_conf KB_REPEAT_RATE 30 ;;
                          normal) set_conf KB_REPEAT_DELAY 250; set_conf KB_REPEAT_RATE 50 ;;
                          fast) set_conf KB_REPEAT_DELAY 200; set_conf KB_REPEAT_RATE 60 ;; esac ;;
      caps)    v=$(pick "Caps Lock key" "$(get_conf KB_CAPS)" normal escape ctrl) || return 0; set_conf KB_CAPS "$v" ;;
      numlock) toggle_conf KB_NUMLOCK ;;
      light)   v=$(pick "Keyboard backlight" "$(light_name "$(led_get kbd_backlight)")" off low high) || return 0
               case $v in off) v=0;; low) v=1;; high) v=2;; esac; brightnessctl -q -d platform::kbd_backlight set "$v" ;;
      fnlock)  [[ -n $(led_get fnlock) ]] || return 0; brightnessctl -q -d platform::fnlock set "$(( 1 - $(led_get fnlock) ))" ;;
      tap)     [[ $(get_conf TP_TAP) == on ]] && set_conf TP_TAP off || set_conf TP_TAP on ;;
      natural) [[ $(get_conf TP_NATURAL) == on ]] && set_conf TP_NATURAL off || set_conf TP_NATURAL on ;;
      accel)   v=$(pick "Touchpad speed" "$(speed_name "$(get_conf TP_ACCEL)")" slow normal fast faster) || return 0
               case $v in slow) v=0.0;; normal) v=0.2;; fast) v=0.4;; faster) v=0.6;; esac; set_conf TP_ACCEL "$v" ;;
      scroll)  v=$(pick "Scroll speed" "$(get_conf TP_SCROLL)" 0.5 0.8 1.0 1.3) || return 0; set_conf TP_SCROLL "$v" ;;
      dwt)       toggle_conf TP_DWT ;;
      withmouse) toggle_conf TP_WITH_MOUSE ;;
      mspeed)    v=$(pick "Mouse speed" "$(get_conf MOUSE_SPEED)" -0.6 -0.4 -0.2 0.0 0.2 0.4 0.6) || return 0; set_conf MOUSE_SPEED "$v" ;;
      mprofile)  [[ $(get_conf MOUSE_PROFILE) == flat ]] && set_conf MOUSE_PROFILE adaptive || set_conf MOUSE_PROFILE flat ;;
      mnatural)  toggle_conf MOUSE_NATURAL ;;
      ffm)       toggle_conf FOCUS_MOUSE ;;
      warp)      toggle_conf WARP_MOUSE ;;
      corner)    toggle_conf HOT_CORNER ;;
      keys)    exec "$S/keybinds.sh" ;;
    esac
    return 0
}
