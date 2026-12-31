SWAYNC_CONF="$HOME/.config/swaync/config.json"
nc_get() { sed -nE "s/^  \"$1\": \"?([^\",]*)\"?,?$/\1/p" "$SWAYNC_CONF"; }
nc_set() {
    local old; old=$(<"$SWAYNC_CONF")
    sed -i -E "s/^(  \"$1\": )[^,]*(,?)$/\1$2\2/" "$SWAYNC_CONF"
    jq empty "$SWAYNC_CONF" 2>/dev/null || { printf '%s\n' "$old" > "$SWAYNC_CONF"; notify -u critical "Notifications" "Change not saved"; return 1; }
    swaync-client -R >/dev/null 2>&1
}
dnd_on() { [[ $(swaync-client -D 2>/dev/null) == true ]]; }

notifications_status() { dnd_on && echo "do not disturb" || echo "$(swaync-client -c 2>/dev/null) waiting"; }

notifications_rows() {
    row dnd 󰂛 "Do not disturb" "$(dnd_on && echo on || echo off)"
    row time 󰔛 "Popup stays for" "$(nc_get timeout) s"
    row side 󰍹 "Popup position" "$(nc_get positionY) $(nc_get positionX)"
    row test 󰂞 "Send a test notification"
    row clear 󰎟 "Clear all notifications" "$(swaync-client -c 2>/dev/null)"
    row panel 󰒓 "Open the dashboard" "Mod+,"
}

notifications_do() {
    local v
    case $1 in
      dnd)   swaync-client -d >/dev/null ;;
      time)  v=$(pick "Popup stays for" "$(nc_get timeout) s" "3 s" "6 s" "10 s" "15 s") || return 0; nc_set timeout "${v% s}" ;;
      side)  v=$(pick "Popup position" "$(nc_get positionY) $(nc_get positionX)" "top right" "top center" "top left" "bottom right" "bottom center" "bottom left") || return 0
             nc_set positionY "\"${v% *}\"" && nc_set positionX "\"${v#* }\"" ;;
      test)  dnd_on && { pick "Do not disturb is on, so popups are hidden" "" OK >/dev/null; return 0; }
             notify "Test" "This is how a notification looks" ;;
      clear) swaync-client -C >/dev/null ;;
      panel) swaync-client -op >/dev/null; exit 0 ;;
    esac
}
