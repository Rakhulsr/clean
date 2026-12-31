APP_KINDS=(
    "browser|󰖟|Web browser|x-scheme-handler/http x-scheme-handler/https text/html"
    "files|󰉋|File manager|inode/directory"
    "editor|󰷈|Text editor|text/plain text/markdown text/x-shellscript text/x-python application/json"
    "image|󰋩|Image viewer|image/png image/jpeg image/webp image/gif image/bmp"
    "video|󰕧|Video player|video/mp4 video/x-matroska video/webm video/quicktime"
    "music|󰎆|Music player|audio/mpeg audio/flac audio/ogg audio/x-wav"
    "pdf|󰈦|PDF reader|application/pdf"
)
desktop_file() {
    local d
    for d in "$HOME/.local/share/applications" /usr/local/share/applications /usr/share/applications; do
        [[ -f $d/$1 ]] && { echo "$d/$1"; return; }
    done
}
app_name() { local f; f=$(desktop_file "$1"); [[ -n $f ]] && sed -n 's/^Name=//p' "$f" | head -n1 || echo "${1%.desktop}"; }
default_app() { gio mime "$1" 2>/dev/null | sed -n 's/^Default application for.*: //p'; }

apps_status() { echo "$(app_name "$(default_app x-scheme-handler/http)") · $(app_name "$(default_app inode/directory)")"; }

apps_rows() {
    local k id icon title types d
    for k in "${APP_KINDS[@]}"; do
        IFS='|' read -r id icon title types <<<"$k"
        d=$(default_app "${types%% *}")
        row "kind:$id" "$icon" "$title" "$([[ -n $d ]] && app_name "$d" || echo "not set")"
    done
    row startup 󰐥 "Startup apps" "$(startup_list | grep -c $'\ton$') on"
}

apps_do() {
    case $1 in
      kind:*)  choose_app "${1#kind:}" ;;
      startup) page startup "Startup apps" ;;
    esac
}

choose_app() {
    local k id icon title types cur a c t
    for k in "${APP_KINDS[@]}"; do IFS='|' read -r id icon title types <<<"$k"; [[ $id == "$1" ]] && break; done
    cur=$(default_app "${types%% *}")
    c=$(gio mime "${types%% *}" 2>/dev/null | sed -n 's/^\t//p' | sort -u | while read -r a; do
            row "$a" "$([[ $a == "$cur" ]] && echo 󰄬 || echo ' ')" "$(app_name "$a")" "${a%.desktop}"
        done | menu "$title" -display-columns 2 -display-column-separator $'\t') || return 0
    c=${c%%$'\t'*}
    for t in $types; do
        [[ $t == "${types%% *}" ]] || grep -qE "^MimeType=.*$t(;|$)" "$(desktop_file "$c")" || continue
        xdg-mime default "$c" "$t"
    done
    notify "$title" "$(app_name "$c")"
}

startup_list() {
    local f b src
    while IFS= read -r f; do
        b="$HOME/.config/autostart/$f"; src="/etc/xdg/autostart/$f"
        [[ -f $src ]] || src=$b
        [[ -f $src ]] || continue
        grep -qE '^(OnlyShowIn|NoDisplay=true.*KDE)' "$src" && continue
        printf '%s\t%s\t%s\n' "$f" "$(sed -n 's/^Name=//p' "$src" | head -n1)" \
            "$([[ -f $b ]] && grep -q '^Hidden=true' "$b" && echo off || echo on)"
    done < <(printf '%s\n' /etc/xdg/autostart/*.desktop "$HOME"/.config/autostart/*.desktop | sed 's|.*/||' | sort -u)
}
startup_rows() {
    local f name state
    while IFS=$'\t' read -r f name state; do
        row "$f" "$([[ $state == on ]] && echo 󰄲 || echo 󰄱)" "${name:-${f%.desktop}}" "$state"
    done < <(startup_list)
    row add 󰐕 "Add an app"
}
startup_do() {
    local b="$HOME/.config/autostart/$1" c
    mkdir -p "$HOME/.config/autostart"
    if [[ $1 == add ]]; then
        c=$(for f in "$HOME"/.local/share/applications/*.desktop /usr/share/applications/*.desktop; do
                [[ -f $f ]] && ! grep -q '^NoDisplay=true' "$f" && printf '%s\t%s\n' "$f" "$(esc "$(sed -n 's/^Name=//p' "$f" | head -n1)")"
            done | sort -t$'\t' -k2 -f | menu "Start at login" -display-columns 2 -display-column-separator $'\t') || return 0
        c=${c%%$'\t'*}; cp "$c" "$HOME/.config/autostart/" && notify "Startup apps" "Added $(basename "$c" .desktop)"
    elif [[ -f $b ]] && grep -q '^Hidden=true' "$b"; then
        sed -i '/^Hidden=/d' "$b"
        [[ -f /etc/xdg/autostart/$1 ]] && ! grep -qvE '^(\[Desktop Entry\])?$' "$b" && rm "$b"
    elif [[ -f $b ]]; then
        sed -i '/^Hidden=/d; s/^\[Desktop Entry\]$/&\nHidden=true/' "$b"
    else
        printf '[Desktop Entry]\nHidden=true\n' > "$b"
    fi
    return 0
}
