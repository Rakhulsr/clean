#!/usr/bin/env bash
S="$HOME/.config/scripts"
name=$1 op=$2 want=${SWAYNC_TOGGLE_STATE:-false}
yes() { [[ $1 == 0 ]] && echo true || echo false; }

case $name:$op in
  wifi:get)  [[ $(nmcli radio wifi) == enabled ]]; yes $? ;;
  wifi:set)  [[ $want == true ]] && nmcli radio wifi on || nmcli radio wifi off ;;
  bt:get)    bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; yes $? ;;
  bt:set)    if [[ $want == true ]]; then rfkill unblock bluetooth; bluetoothctl power on; else bluetoothctl power off; fi >/dev/null ;;
  dnd:get)   [[ $(swaync-client -D) == true ]]; yes $? ;;
  dnd:set)   [[ $want == true ]] && swaync-client -dn >/dev/null || swaync-client -df >/dev/null ;;
  awake:get) [[ $("$S/stay-awake.sh" status) == on ]]; yes $? ;;
  awake:set) [[ $want == true ]] && "$S/stay-awake.sh" on || "$S/stay-awake.sh" off ;;
  *) echo "usage: $0 <wifi|bt|dnd|awake> <get|set>" >&2; exit 1 ;;
esac
