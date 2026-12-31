zen_on() { [[ -s $HOME/.config/niri/zen.kdl ]]; }
wallpaper() { basename "$(cat "$HOME/.cache/current-wallpaper" 2>/dev/null)"; }

text_scale() { awk '{printf "%d%%", $1*100+0.5}' <<<"$(gsettings get org.gnome.desktop.interface text-scaling-factor)"; }

appearance_status() { echo "gaps $(get_conf GAPS) · radius $(get_conf RADIUS)$(zen_on && echo ' · zen')"; }

appearance_rows() {
    row wall 󰸉 "Wallpaper & colours" "$(wallpaper)"
    row online 󰖟 "Wallpapers from the internet" "wallhaven.cc"
    row random 󰒝 "Random wallpaper"
    row gaps 󰕰 "Window gaps" "$(get_conf GAPS) px"
    row radius 󰢡 "Window corners" "$(get_conf RADIUS) px"
    row ring 󰝘 "Focus border" "$(get_conf RING) px"
    row anim 󰗘 "Animations" "$(get_conf ANIM)"
    row text 󰛖 "Text size" "$(text_scale)"
    row zen 󰚀 "Zen mode (hide bar, no gaps)" "$(zen_on && echo on || echo off)"
    row gtk 󰏘 "GTK theme, icons, cursor, fonts" "nwg-look"
    row qt 󰙯 "Qt theme" "qt6ct"
    row kvantum 󰉼 "Kvantum theme" "kvantummanager"
}

appearance_do() {
    local v
    case $1 in
      wall)     exec "$S/bgselector.sh" ;;
      online)   exec "$S/bgselector.sh" online ;;
      random)   "$S/bgselector.sh" random ;;
      gaps)     v=$(pick "Window gaps" "$(get_conf GAPS)" 0 4 6 10 14) || return 0; set_conf GAPS "$v" ;;
      radius)   v=$(pick "Window corners" "$(get_conf RADIUS)" 0 8 12 16 20) || return 0; set_conf RADIUS "$v" ;;
      ring)     v=$(pick "Focus border" "$(get_conf RING)" 0 1 2 3 4) || return 0; set_conf RING "$v" ;;
      anim)     v=$(pick "Animations" "$(get_conf ANIM)" off fast normal slow) || return 0; set_conf ANIM "$v" ;;
      text)     v=$(pick "Text size (GTK apps, Firefox)" "$(text_scale)" 90% 100% 110% 125% 150%) || return 0
                gsettings set org.gnome.desktop.interface text-scaling-factor "$(awk '{print $1/100}' <<<"${v%\%}")" ;;
      zen)      "$S/zen.sh" ;;
      gtk)      nwg-look & disown; exit 0 ;;
      qt)       qt6ct & disown; exit 0 ;;
      kvantum)  kvantummanager & disown; exit 0 ;;
    esac
}
