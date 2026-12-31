#!/usr/bin/env bash
set -u
S="$HOME/.config/scripts"
cache="$HOME/.cache/updates.list"
max_age=$(( 6 * 3600 ))

stale() {
    [[ -f $cache ]] || return 0
    (( $(date +%s) - $(stat -c %Y "$cache") > max_age )) && return 0
    [[ /var/lib/pacman/local -nt $cache ]]
}

refresh() {
    command -v checkupdates >/dev/null || return 1
    exec 9> "${XDG_RUNTIME_DIR:-/tmp}/updates.lock"
    flock 9
    local tmp rc; tmp=$(mktemp)
    checkupdates --nocolor > "$tmp" 2>/dev/null; rc=$?
    if (( rc == 0 || rc == 2 )); then
        paru -Qua 2>/dev/null | grep -v '\[ignored\]' | sed 's/$/ (AUR)/' >> "$tmp"
        cat "$tmp" > "$cache"
    fi
    rm -f "$tmp"
    (( rc == 0 || rc == 2 ))
}

status() {
    command -v checkupdates >/dev/null || { echo "needs pacman-contrib"; return; }
    stale && setsid -f nice -n 19 "$0" refresh >/dev/null 2>&1
    [[ -f $cache ]] || { echo "checking"; return; }
    local n; n=$(wc -l < "$cache")
    (( n )) && echo "$n available" || echo "up to date"
}

case "${1:-status}" in
  status)  status ;;
  refresh) refresh ;;
  list)    cat "$cache" 2>/dev/null ;;
  run)     . "$S/settings/lib.sh"
           pre=""; [[ ${2:-} == snapshot ]] && pre="'$S/snapshot.sh' create 'Before update' && "
           term_run "Update" "${pre}paru -Syu; '$S/updates.sh' refresh" ;;
  *) echo "usage: $0 status|refresh|list|run" >&2; exit 1 ;;
esac
