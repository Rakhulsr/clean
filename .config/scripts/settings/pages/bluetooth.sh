bt_on() { bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; }

bluetooth_status() {
    bt_on || { echo off; return; }
    local d; d=$(bluetoothctl devices Connected 2>/dev/null | cut -d' ' -f3- | head -n1)
    echo "on${d:+ · $d}"
}

bluetooth_rows() {
    if ! bt_on; then row power 󰂲 "Bluetooth" "off"; row manager 󰒓 "Bluetooth manager"; return; fi
    row power 󰂯 "Bluetooth" "on"
    local mac name info st bat
    while read -r _ mac name; do
        info=$(bluetoothctl info "$mac" 2>/dev/null)
        st="paired"; grep -q 'Connected: yes' <<<"$info" && st="connected"
        bat=$(sed -n 's/.*Battery Percentage: .*(\([0-9]*\))/\1/p' <<<"$info")
        printf 'dev:%s\t%s  %s   %s\n' "$mac" "$([[ $st == connected ]] && echo 󰂱 || echo 󰂯)" "$(esc "$name")" "$(dim "$st${bat:+ · $bat%}")"
    done < <(bluetoothctl devices Paired 2>/dev/null)
    row forget 󰆴 "Remove a paired device"
    row visible 󰈈 "Visible to other devices" "$(bluetoothctl show | grep -q 'Discoverable: yes' && echo on || echo off)"
    row pair 󰐕 "Pair a new device" "scans 8 s"
    row manager 󰒓 "Bluetooth manager"
}

bluetooth_do() {
    case $1 in
      power)   if bt_on; then bluetoothctl power off >/dev/null; else rfkill unblock bluetooth; bluetoothctl power on >/dev/null; fi ;;
      dev:*)   local mac=${1#dev:}
               if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
                   timeout 10 bluetoothctl disconnect "$mac" >/dev/null && notify "Bluetooth" "Disconnected"
               else
                   notify "Bluetooth" "Connecting…" -t 1500
                   timeout 15 bluetoothctl connect "$mac" >/dev/null && notify "Bluetooth" "Connected" || notify -u critical "Bluetooth" "Could not connect"
               fi ;;
      pair)    notify "Bluetooth" "Scanning for 8 seconds…" -t 3000
               timeout 9 bluetoothctl --timeout 8 scan on >/dev/null 2>&1
               local paired found pickd mac i
               paired=$(bluetoothctl devices Paired | cut -d' ' -f2)
               mapfile -t found < <(bluetoothctl devices | grep -vFf <(printf '%s\n' ${paired:-none}) | grep -vE '([0-9A-F]{2}-){2}' | cut -d' ' -f2-)
               (( ${#found[@]} )) || { notify "Bluetooth" "No new devices found"; return 0; }
               i=$(for pickd in "${found[@]}"; do esc "${pickd#* }"; done | menu "Pair" -format i) || return 0
               pickd=${found[i]} mac=${found[i]%% *}
               notify "Bluetooth" "Pairing…" -t 2000
               { timeout 20 bluetoothctl pair "$mac" && bluetoothctl trust "$mac" && timeout 15 bluetoothctl connect "$mac"; } >/dev/null 2>&1 \
                   && notify "Bluetooth" "Paired ${pickd#* }" || notify -u critical "Bluetooth" "Pairing failed" ;;
      forget)  local d i known; mapfile -t known < <(bluetoothctl devices Paired | cut -d' ' -f2-)
               i=$(for d in "${known[@]}"; do esc "${d#* }"; done | menu "Remove device" -format i) || return 0
               d=${known[i]}
               confirm "Remove ${d#* }?" && bluetoothctl remove "${d%% *}" >/dev/null && notify "Bluetooth" "Removed ${d#* }" ;;
      visible) bluetoothctl show | grep -q 'Discoverable: yes' && bluetoothctl discoverable off >/dev/null || bluetoothctl discoverable on >/dev/null ;;
      manager) blueman-manager & disown; exit 0 ;;
    esac
    return 0
}
