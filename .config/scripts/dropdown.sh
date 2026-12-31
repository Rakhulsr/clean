#!/usr/bin/env bash
set -u
APP=dropdown-term

die() { notify-send -a dropdown "Dropdown terminal" "$1" 2>/dev/null; exit 1; }

RUN=${XDG_RUNTIME_DIR:-/tmp}
exec 9>"$RUN/dropdown-term.lock"
flock -w 2 9 || exit 0
MARK=$RUN/dropdown-term.spawned

win=$(niri msg -j windows | jq -r --arg a "$APP" \
  'first(.[] | select(.app_id == $a)) | "\(.id) \(.is_focused) \(.workspace_id)"') || die "niri IPC failed"

if [[ -z $win ]]; then
  if [[ -e $MARK ]] && (( $(date +%s) - $(stat -c %Y "$MARK") < 3 )); then
    exit 0
  fi
  touch "$MARK"
  setsid -f kitty --class "$APP" >/dev/null 2>&1 9>&-
  exit 0
fi
rm -f "$MARK"
read -r id focused ws_id <<<"$win"

wss=$(niri msg -j workspaces) || die "niri IPC failed"

if [[ $focused == true ]]; then
  out=$(jq -r --argjson w "$ws_id" '.[] | select(.id == $w) | .output' <<<"$wss")
  last=$(jq -r --arg o "$out" '[.[] | select(.output == $o)] | max_by(.idx) | .idx' <<<"$wss")
  exec niri msg action move-window-to-workspace --window-id "$id" --focus false "$last"
fi

read -r cur_out cur_idx < <(jq -r '.[] | select(.is_focused) | "\(.output) \(.idx)"' <<<"$wss")
win_out=$(jq -r --argjson w "$ws_id" '.[] | select(.id == $w) | .output' <<<"$wss")
if [[ -n $cur_out && $win_out != "$cur_out" ]]; then
  niri msg action move-window-to-monitor --id "$id" "$cur_out" || die "could not move it to $cur_out"
fi
niri msg action move-window-to-workspace --window-id "$id" --focus false "$cur_idx" || die "could not move it here"
exec niri msg action focus-window --id "$id"
