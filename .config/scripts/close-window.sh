#!/usr/bin/env bash
set -u

plain() { exec niri msg action close-window; }

cur=$(niri msg -j focused-window 2>/dev/null) || plain
id=$(jq -r '.id // empty' <<<"$cur" 2>/dev/null)
ws=$(jq -r '.workspace_id // empty' <<<"$cur" 2>/dev/null)
[[ -n "$id" && -n "$ws" ]] || plain

prev=$(niri msg -j windows 2>/dev/null | jq -r --argjson id "$id" --argjson ws "$ws" '
  [ .[] | select(.workspace_id == $ws and .id != $id and .focus_timestamp != null) ]
  | max_by(.focus_timestamp.secs * 1000000000 + .focus_timestamp.nanos) | .id // empty' 2>/dev/null) || prev=

[[ -n "$prev" ]] && niri msg action focus-window --id "$prev" >/dev/null 2>&1
exec niri msg action close-window --id "$id"
