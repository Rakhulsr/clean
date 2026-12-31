fw_on() { grep -qs '^ENABLED=yes' /etc/ufw/ufw.conf && systemctl is-active -q ufw; }
firewall_status() { command -v ufw >/dev/null || { echo "needs ufw"; return; }; fw_on && echo on || echo off; }

firewall_rows() {
    row toggle 󰕥 "Firewall" "$(firewall_status)"
    row allow 󰐕 "Open a port" "e.g. a dev server for your phone"
    row remove 󰆴 "Close a port"
    row rules 󰋽 "Show rules"
}

firewall_do() {
    command -v ufw >/dev/null || { notify "Firewall" "Install it first: sudo pacman -S ufw"; return 0; }
    local p wifi
    case $1 in
      toggle)
        if fw_on; then confirm "Turn the firewall off?" && term_run "Firewall" "sudo ufw disable"; return 0; fi
        wifi=$(nmcli -t -f DEVICE,TYPE dev | sed -n 's/:wifi$//p' | head -n1)
        p="sudo ufw default deny incoming && sudo ufw default allow outgoing && sudo ufw default allow routed"
        [[ -n $wifi ]] && p+=" && sudo ufw allow in on $wifi to any port 67 proto udp comment Hotspot && sudo ufw allow in on $wifi to any port 53 comment Hotspot"
        term_run "Firewall" "$p && sudo systemctl enable --now ufw && sudo ufw --force enable && sudo ufw status verbose" ;;
      allow)
        p=$(ask "Port" "e.g. 3000, 5173/tcp or 5000:5010/tcp") || return 0
        [[ $p =~ ^[0-9]{1,5}(/(tcp|udp))?$ || $p =~ ^[0-9]{1,5}:[0-9]{1,5}/(tcp|udp)$ ]] || { notify -u critical "Firewall" "Not a valid port"; return 0; }
        term_run "Firewall" "sudo ufw allow $p comment Settings" ;;
      remove) term_run "Firewall" 'sudo ufw status numbered; read -rp "Number to remove (empty = cancel): " n; [[ $n =~ ^[0-9]+$ ]] && sudo ufw delete "$n"' ;;
      rules)  term_run "Firewall" "sudo ufw status verbose" ;;
    esac
    return 0
}
