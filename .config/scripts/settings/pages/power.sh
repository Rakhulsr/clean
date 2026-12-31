IDLE_CONF="$S/idle.conf"
bat() { local b=/sys/class/power_supply/BAT1; [[ -r $b/capacity ]] || { echo "no battery"; return; }; echo "$(cat $b/capacity)% · $(tr 'A-Z' 'a-z' < $b/status)"; }
profile() { powerprofilesctl get 2>/dev/null; }
idle_get() { sed -n "s/^$1=//p" "$IDLE_CONF"; }
mins() { (( $1 == 0 )) && echo never || echo "$(( $1 / 60 )) min"; }

BAT_UP=$(upower -e 2>/dev/null | grep -m1 BAT)
limit_on() { grep -q '\[Long_Life\]' /sys/class/power_supply/BAT1/charge_types; }
health() { local b=/sys/class/power_supply/BAT1; echo "$(( 100 * $(<$b/energy_full) / $(<$b/energy_full_design) ))% · $(<$b/cycle_count) cycles"; }

LID_CONF=/etc/systemd/logind.conf.d/50-settings-lid.conf
lid_action() {
    [[ $(busctl get-property org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager HandleLidSwitch) == *suspend* ]] && { echo suspend; return; }
    [[ $(get_conf LID) == lock ]] && echo lock || echo nothing
}
set_lid() {
    local v cmd; v=$(pick "When the lid closes" "$(lid_action)" suspend lock nothing) || return 0
    set_conf LID "$v" || return 0
    [[ $(lid_action) == "$v" ]] && return 0
    if [[ $v == suspend ]]; then cmd="sudo rm -f $LID_CONF"
    else cmd="printf '[Login]\\nHandleLidSwitch=ignore\\nHandleLidSwitchExternalPower=ignore\\n' | sudo install -Dm644 /dev/stdin $LID_CONF"; fi
    term_run "Lid" "$cmd && sudo systemctl reload systemd-logind && echo 'Lid: $v'"
}

power_key() { case $(get_conf POWER_KEY) in poweroff) echo "power off" ;; menu) echo menu ;; *) echo suspend ;; esac; }

power_status() { echo "$(bat) · $(cat /sys/firmware/acpi/platform_profile 2>/dev/null)"; }

power_rows() {
    row profile 󰓅 "Power profile" "$(profile)"
    row battery 󰁹 "Battery" "$(bat)"
    row limit 󱈑 "Optimised charging (stop near 80%)" "$(limit_on && echo on || echo off)"
    row health 󰛨 "Battery health" "$(health)"
    row dim 󰃞 "Dim screen after" "$(mins "$(idle_get DIM)")"
    row lock 󰌾 "Lock after" "$(mins "$(idle_get LOCK)")"
    row off 󰶐 "Screen off after" "$(mins "$(idle_get OFF)")"
    row auto 󰂄 "Power saver on battery" "$( [[ $(idle_get AUTO_PROFILE) == 1 ]] && echo on || echo off)"
    row lid 󰌢 "When the lid closes" "$(lid_action)"
    row key 󰐥 "Power button" "$(power_key)"
    row awake 󰅶 "Stay awake" "$("$S/stay-awake.sh" status)"
    row gaming 󰊴 "Gaming mode" "$("$S/gaming.sh" status)"
}

set_idle() {
    local v; v=$(pick "$2" "$(mins "$(idle_get "$1")")" "2 min" "5 min" "10 min" "15 min" "30 min" never) || return 0
    [[ $v == never ]] && v=0 || v=$(( ${v% min} * 60 ))
    sed -i "s/^$1=.*/$1=$v/" "$IDLE_CONF"
    pkill -x swayidle; niri msg action spawn -- "$S/idle.sh" >/dev/null
}

power_do() {
    case $1 in
      profile) local v; v=$(pick "Power profile" "$(profile)" power-saver balanced performance) || return 0
               powerprofilesctl set "$v" && notify "Power profile" "$v" ;;
      battery) notify "Battery" "$(upower -i "$BAT_UP" | grep -E 'state|percentage|time to|energy-rate' | sed 's/^ *//')" -t 6000 ;;
      limit)   busctl call org.freedesktop.UPower "$BAT_UP" org.freedesktop.UPower.Device EnableChargeThreshold b \
                   "$(limit_on && echo false || echo true)" >/dev/null || notify -u critical "Battery" "Could not change the charge limit"
               sleep 0.5 ;;
      health)  notify "Battery health" "$(upower -i "$BAT_UP" | grep -E 'model|energy-full|charge-cycles|capacity' | sed 's/^ *//; s/  */ /g')" -t 8000 ;;
      dim)     set_idle DIM "Dim screen after" ;;
      lock)    set_idle LOCK "Lock after" ;;
      off)     set_idle OFF "Screen off after" ;;
      auto)    sed -i "s/^AUTO_PROFILE=.*/AUTO_PROFILE=$( [[ $(idle_get AUTO_PROFILE) == 1 ]] && echo 0 || echo 1)/" "$IDLE_CONF" ;;
      lid)     set_lid ;;
      key)
        local v; v=$(pick "Power button" "$(power_key)" suspend menu "power off") || return 0
        set_conf POWER_KEY "${v// /}" || return 0
        if [[ $v == suspend ]] && ! systemd-inhibit --list --no-pager | grep -q '^niri.*handle-power-key'; then
            notify -u critical "Power button" "Log out and in to finish the change"
        fi ;;
      awake)   "$S/stay-awake.sh" toggle ;;
      gaming)  "$S/gaming.sh" toggle ;;
    esac
    return 0
}
