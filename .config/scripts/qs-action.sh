#!/usr/bin/env bash
S="$HOME/.config/scripts"
swaync-client -cp >/dev/null 2>&1
case $1 in
  settings) exec "$S/settings/settings.sh" ;;
  wallpaper) exec "$S/bgselector.sh" ;;
  screen)   exec "$S/screen-mode.sh" "$2" ;;
  lock)     sleep 0.3; exec "$S/lock.sh" ;;
  suspend)  "$S/lock.sh"; exec systemctl suspend ;;
  logout)   exec niri msg action quit --skip-confirmation ;;
  reboot)   exec systemctl reboot ;;
  poweroff) exec systemctl poweroff ;;
esac
