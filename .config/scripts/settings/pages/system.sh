SERVICES=(NetworkManager bluetooth tailscaled cups power-profiles-daemon)
svc_state() { echo "$(systemctl is-active "$1" 2>/dev/null) · $(systemctl is-enabled "$1" 2>/dev/null)"; }

failed_units() { systemctl --failed --plain --no-legend; systemctl --user --failed --plain --no-legend; }

system_status() {
    local off=0 s; for s in "${SERVICES[@]}"; do systemctl is-active -q "$s" || off=$((off+1)); done
    echo "$(( ${#SERVICES[@]} - off ))/${#SERVICES[@]} services running · updates: $("$S/updates.sh" status)"
}

system_rows() {
    local s; for s in "${SERVICES[@]}"; do row "svc:$s" 󰒋 "$s" "$(svc_state "$s")"; done
    row update 󰚰 "Update packages" "$("$S/updates.sh" status)"
    row failed 󰀦 "Failed services" "$(failed_units | wc -l)"
    row errors 󰌱 "Errors since boot"
    row time 󰥔 "Date & time" "$(date '+%a %d %b %H:%M') · NTP $(timedatectl show -p NTP --value)"
    row tasks 󰍛 "Task manager" "btop"
    row about 󰣇 "About this system" "fastfetch"
}

system_do() {
    local v
    case $1 in
      svc:*)  local s=${1#svc:}
              v=$(pick "$s · $(svc_state "$s")" "" start stop restart enable disable) || return 0
              confirm "sudo systemctl $v $s?" && term_run "$s" "sudo systemctl $v $s" ;;
      update) v=$(pick "Updates · $("$S/updates.sh" status)" "" "Install updates" "Snapshot first, then install" "Show the list" "Check now") || return 0
              case $v in Install*) "$S/updates.sh" run; exit 0 ;;
                         Snapshot*) "$S/updates.sh" run snapshot; exit 0 ;;
                         Show*)    term_run "Updates" "'$S/updates.sh' list" ;;
                         Check*)   notify "Updates" "Checking…" -t 1500
                                   "$S/updates.sh" refresh && notify "Updates" "$("$S/updates.sh" status)" || notify -u critical "Updates" "Could not check" ;; esac ;;
      failed) term_run "Failed services" "systemctl --failed --no-pager; systemctl --user --failed --no-pager" ;;
      errors) term_run "Errors since boot" "journalctl -b -p 3 --no-pager -o short | tail -n 40" ;;
      time)   v=$(pick "Date & time" "" "Change time zone" "Toggle automatic time (NTP)" "Show timedatectl") || return 0
              case $v in Change*) v=$(timedatectl list-timezones | menu "Time zone") || return 0; term_run "Time zone" "sudo timedatectl set-timezone $v" ;;
                         Toggle*) [[ $(timedatectl show -p NTP --value) == yes ]] && v=false || v=true
                                  term_run "Time" "sudo timedatectl set-ntp $v" ;;
                         Show*)   term_run "Time" "timedatectl" ;; esac ;;
      tasks)  kitty --class settings-term --title btop btop & disown; exit 0 ;;
      about)  term_run "About" "fastfetch" ;;
    esac
    return 0
}
