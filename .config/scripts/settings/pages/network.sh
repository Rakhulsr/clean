wifi_on() { [[ $(nmcli radio wifi) == enabled ]]; }
active_ssid() { nmcli -t -e no -f NAME,TYPE connection show --active 2>/dev/null | sed -n 's/:802-11-wireless$//p' | grep -v '^Hotspot$' | head -n1; }
hotspot_on() { nmcli -t -e no -f NAME connection show --active 2>/dev/null | grep -qx Hotspot; }
ts_state() {
    systemctl is-active -q tailscaled || { echo "service off"; return; }
    tailscale status --json 2>/dev/null | jq -r '.BackendState // "unknown"'
}

airplane_on() { ! rfkill -rno TYPE,SOFT 2>/dev/null | grep -qE "^(wlan|bluetooth) unblocked"; }

DNS_FLAG="$HOME/.cache/dns-tailscale-off"
net_dev() { nmcli -t -f DEVICE,TYPE,STATE dev | sed -nE 's/^([^:]*):(wifi|ethernet):connected$/\1/p' | head -n1; }
net_con() { nmcli -g GENERAL.CON-UUID dev show "$1" 2>/dev/null; }
ts_dns() { [[ $(ts_state) == Running ]] && tailscale debug prefs 2>/dev/null | grep -q '"CorpDNS": true'; }
dns_name() {
    case $1 in "") echo Automatic ;; 1.1.1.1*) echo Cloudflare ;; 8.8.8.8*) echo Google ;; 9.9.9.9*) echo Quad9 ;; 94.140.14.14*) echo AdGuard ;; *) echo "$1" ;; esac
}
dns_status() {
    ts_dns && { echo "by Tailscale"; return; }
    local d; d=$(net_dev); [[ -n $d ]] || { echo "not connected"; return; }
    dns_name "$(nmcli -g ipv4.dns con show "$(net_con "$d")" 2>/dev/null)"
}
dns_choose() {
    local d c v v4="" v6="" ign=no
    d=$(net_dev); [[ -n $d ]] || { notify "DNS" "Not connected"; return 0; }
    c=$(net_con "$d")
    v=$(pick "DNS for this network" "$(dns_status)" Automatic Cloudflare Google Quad9 "AdGuard (blocks ads)") || return 0
    case $v in
      Cloudflare) v4="1.1.1.1 1.0.0.1";           v6="2606:4700:4700::1111 2606:4700:4700::1001" ;;
      Google)     v4="8.8.8.8 8.8.4.4";           v6="2001:4860:4860::8888 2001:4860:4860::8844" ;;
      Quad9)      v4="9.9.9.9 149.112.112.112";   v6="2620:fe::fe 2620:fe::9" ;;
      AdGuard*)   v4="94.140.14.14 94.140.15.15"; v6="2a10:50c0::ad1:ff 2a10:50c0::ad2:ff" ;;
    esac
    if [[ -n $v4 ]]; then
        ign=yes
        if ts_dns; then
            confirm "Tailscale handles DNS. Switch that off? (.ts.net names stop working)" || return 0
            tailscale set --accept-dns=false && touch "$DNS_FLAG" || { notify -u critical "DNS" "Tailscale refused"; return 0; }
        fi
    fi
    nmcli con mod "$c" ipv4.dns "$v4" ipv4.ignore-auto-dns $ign ipv6.dns "$v6" ipv6.ignore-auto-dns $ign \
        && nmcli dev reapply "$d" >/dev/null && notify "DNS" "$v" || notify -u critical "DNS" "Could not change DNS"
    [[ -z $v4 && -e $DNS_FLAG ]] && tailscale set --accept-dns=true && rm -f "$DNS_FLAG"
    return 0
}

network_status() {
    local s; s=$(active_ssid)
    if [[ -n $s ]]; then echo "$s"
    elif nmcli -t -f TYPE,STATE dev | grep -qx 'ethernet:connected'; then echo "Ethernet"
    elif wifi_on; then echo "not connected"
    else echo "Wi-Fi off"; fi
}
ts_label() { case $1 in Running) echo on ;; Stopped) echo off ;; NeedsLogin) echo "needs login" ;; *) echo "$1" ;; esac; }
net_ip() { ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p'; }

network_rows() {
    row wifi "$(wifi_on && echo 󰤨 || echo 󰤭)" "Wi-Fi" "$(wifi_on && network_status || echo off)  ›"
    row hotspot 󰀃 "Hotspot" "$(hotspot_on && echo on || echo off)"
    row airplane 󰀝 "Airplane mode" "$(airplane_on && echo on || echo off)"
    row tailscale 󰖂 "Tailscale VPN" "$(ts_label "$(ts_state)")"
    row dns 󰇖 "DNS" "$(dns_status)"
    row firewall 󰕥 "Firewall" "$(firewall_status)  ›"
    row details 󰋽 "Connection details" "$(net_ip)"
    row editor 󰒓 "Advanced connection editor"
}

network_do() {
    case $1 in
      wifi)     page wifi "Wi-Fi" ;;
      firewall) page firewall "Firewall" ;;
      dns)      dns_choose ;;
      details) local dev; dev=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p')
              [[ -n $dev ]] || { notify "Network" "Not connected"; return 0; }
              term_run "Connection" "nmcli -f GENERAL.DEVICE,GENERAL.CONNECTION,GENERAL.HWADDR,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS dev show $dev" ;;
      airplane) if airplane_on; then rfkill unblock wlan bluetooth; else rfkill block wlan bluetooth; fi; sleep 0.5 ;;
      hotspot)
              if hotspot_on; then nmcli connection down Hotspot >/dev/null; notify "Hotspot" "Off"; return 0; fi
              confirm "Start hotspot? Wi-Fi will disconnect" || return 0
              local pass; pass=$(ask "Hotspot password" "At least 8 characters") || return 0
              (( ${#pass} >= 8 )) || { notify -u critical "Hotspot" "Password too short"; return 0; }
              nmcli dev wifi hotspot ssid "$(hostname)-hotspot" password "$pass" >/dev/null 2>&1 \
                  && notify "Hotspot" "On: $(hostname)-hotspot" || notify -u critical "Hotspot" "Could not start" ;;
      tailscale)
              case $(ts_state) in
                Running)       tailscale down 2>/dev/null || term_run "Tailscale" "sudo tailscale down" ;;
                "service off") term_run "Tailscale" "sudo systemctl start tailscaled && sudo tailscale up" ;;
                *)             tailscale up 2>/dev/null || term_run "Tailscale" "sudo tailscale up" ;;
              esac ;;
      editor) nm-connection-editor & disown; exit 0 ;;
    esac
}

saved_wifi() { nmcli -t -e no -f NAME,TYPE connection show | sed -n 's/:802-11-wireless$//p' | grep -v '^Hotspot$'; }

wifi_rows() {
    wifi_on || { row radio 󰤭 "Wi-Fi" "off"; return; }
    row radio 󰤨 "Wi-Fi" "on"
    local inuse signal sec ssid icon state saved
    saved=$(saved_wifi)
    while IFS=: read -r inuse signal sec ssid; do
        ssid=${ssid//\\:/:}; [[ -z $ssid ]] && continue
        icon=󰤟; (( signal > 30 )) && icon=󰤢; (( signal > 55 )) && icon=󰤥; (( signal > 75 )) && icon=󰤨
        if [[ $inuse == '*' ]]; then
            row "cur:$ssid" 󰄬 "$ssid" "connected · $signal%  ›"; continue
        fi
        state="$signal%"
        if grep -Fxq -- "$ssid" <<<"$saved"; then state+=" · saved"; elif [[ -z $sec || $sec == "--" ]]; then state+=" · open"; fi
        row "net:$ssid" "$icon" "$ssid" "$state"
    done < <(nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan no 2>/dev/null \
             | awk -F: '$1=="*"{print; next} {rest=rest $0 "\n"} END{printf "%s", rest}' \
             | awk -F: '$NF!="" && !seen[$NF]++' | head -8)
    row scan 󰑓 "Scan again"
    row saved 󰆓 "Saved networks" "$(grep -c . <<<"$saved")  ›"
}

wifi_do() {
    case $1 in
      radio) wifi_on && nmcli radio wifi off || { nmcli radio wifi on; sleep 2; } ;;
      scan)  notify "Wi-Fi" "Scanning…" -t 1500; nmcli dev wifi rescan 2>/dev/null; sleep 2.5; sel=0 ;;
      net:*) wifi_connect "${1#net:}"; sel=1 ;;
      cur:*) WIFI_CON=$(active_ssid); page wificon "$WIFI_CON" ;;
      saved) local n; n=$(saved_wifi | while read -r n; do esc "$n"; done | menu "Saved networks") || return 0
             n=${n//&lt;/<}; n=${n//&gt;/>}; WIFI_CON=${n//&amp;/&}; page wificon "$WIFI_CON" ;;
    esac
    return 0
}

wificon_active() { [[ $(active_ssid) == "$WIFI_CON" ]]; }
wificon_auto() { [[ $(nmcli -g connection.autoconnect connection show id "$WIFI_CON" 2>/dev/null) == yes ]]; }
wificon_rows() {
    if wificon_active; then
        row link 󰖪 "Disconnect"
        row share 󰐲 "Share" "QR code and password"
    else
        row link 󰖩 "Connect"
    fi
    row auto 󰑐 "Connect automatically" "$(wificon_auto && echo on || echo off)"
    row forget 󰆴 "Forget this network"
}
wificon_do() {
    case $1 in
      link)   if wificon_active; then nmcli connection down id "$WIFI_CON" >/dev/null && notify "Wi-Fi" "Disconnected"
              else wifi_connect "$WIFI_CON"; fi
              return 1 ;;
      share)  term_run "Share Wi-Fi" "nmcli dev wifi show-password" ;;
      auto)   nmcli connection modify id "$WIFI_CON" connection.autoconnect "$(wificon_auto && echo no || echo yes)" ;;
      forget) confirm "Forget this network?" || return 0
              nmcli connection delete id "$WIFI_CON" >/dev/null && notify "Wi-Fi" "Forgot $WIFI_CON"
              return 1 ;;
    esac
}

wifi_connect() {
    local ssid=$1
    if nmcli -t -e no -f NAME connection show | grep -Fxq -- "$ssid"; then
        nmcli connection up id "$ssid" >/dev/null 2>&1 && notify "Wi-Fi" "Connected to $ssid" || notify -u critical "Wi-Fi" "Could not connect to $ssid"
        return 0
    fi
    local sec pass=""
    sec=$(nmcli -t -e no -f SECURITY,SSID dev wifi list --rescan no |
        SSID="$ssid" awk '{ at = index($0, ":") } substr($0, at + 1) == ENVIRON["SSID"] { print substr($0, 1, at - 1); exit }')
    if [[ -n $sec && $sec != "--" ]]; then
        pass=$(rofi -dmenu -password -p "Password" -theme "$HOME/.config/rofi/settings.rasi" -theme-str 'listview { enabled: false; }' </dev/null) || return 0
    fi
    notify "Wi-Fi" "Connecting to $ssid…" -t 1500
    nmcli device wifi connect "$ssid" ${pass:+password "$pass"} >/dev/null 2>&1 \
        && { notify "Wi-Fi" "Connected to $ssid"; return 0; }
    nmcli connection delete id "$ssid" >/dev/null 2>&1
    notify -u critical "Wi-Fi" "Could not connect to $ssid. Check the password."
}
