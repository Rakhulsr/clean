#!/usr/bin/env bash
set -u
act() { niri msg action "$@" >/dev/null; }
wss=$(niri msg -j workspaces) || exit 1
read -r cur_idx cur_out cur_name < <(jq -r '.[] | select(.is_focused) | "\(.idx) \(.output) \(.name)"' <<<"$wss")
read -r last before 2>/dev/null <"${XDG_RUNTIME_DIR:-/tmp}/niri-workspace-history" || { last=0; before=0; }

locate() {
  read -r idx out < <(jq -r --arg i "$1" --arg o "$cur_out" '
    [.[] | select(.name != "special" and .name != "wall")]
    | (first(.[] | select((.id | tostring) == $i)) // first(sort_by(.idx)[] | select(.output == $o)))
    | "\(.idx) \(.output)"' <<<"$wss")
}
go() {
  locate "$1"
  [[ $out == "$cur_out" ]] || act focus-monitor "$out"
  act focus-workspace "$idx"
}
nth() {
  jq -r --arg o "$cur_out" --argjson n "$1" '
    [.[] | select(.output == $o and .name != "special" and .name != "wall") | .idx] | sort
    | .[$n - 1] // (last + 1)' <<<"$wss"
}
previous() { if [[ $cur_name == special ]]; then go "$last"; else go "$before"; fi; }

case ${1:-} in
  focus)  target=$(nth "$2"); if (( target == cur_idx )); then previous; else act focus-workspace "$target"; fi ;;
  window) act move-window-to-workspace "$(nth "$2")" ;;
  column) act move-column-to-workspace "$(nth "$2")" ;;
  previous) previous ;;
  special) if [[ $cur_name == special ]]; then go "$last"; else : >"${XDG_RUNTIME_DIR:-/tmp}/niri-special-pass"; act focus-workspace special; fi ;;
  send) [[ $cur_name == special ]] || act move-window-to-workspace --focus false special ;;
  back)
    [[ $cur_name == special ]] || exit 0
    locate "$last"
    [[ $out == "$cur_out" ]] || act move-window-to-monitor "$out"
    act move-window-to-workspace "$idx"
    ;;
esac
