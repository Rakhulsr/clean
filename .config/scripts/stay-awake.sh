#!/usr/bin/env bash
flag="$HOME/.cache/stay-awake"
refresh() { pkill -RTMIN+9 waybar 2>/dev/null || true; }
restart_idle() {
    pkill -x swayidle 2>/dev/null
    for _ in $(seq 20); do pgrep -x swayidle >/dev/null || break; sleep 0.05; done
    niri msg action spawn -- "$HOME/.config/scripts/idle.sh"
}
on()  { touch "$flag"; restart_idle; refresh; }
off() { rm -f "$flag"; restart_idle; refresh; }
case "${1:-toggle}" in
  on) on ;;
  off) off ;;
  toggle) [[ -e $flag ]] && off || on ;;
  status) [[ -e $flag ]] && echo on || echo off ;;
  json)
    if [[ -e $flag ]]; then
      echo '{"text":"󰅶","class":"on","tooltip":"Stay awake: ON (no dim / lock)"}'
    else
      echo '{"text":"","class":"off"}'
    fi ;;
esac
