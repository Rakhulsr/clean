#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

readonly WALLPAPER_CACHE_FILE="$HOME/.cache/current-wallpaper"

resolve_wallpaper_path() {
    local arg_path="${1:-}"
    if [[ -n "$arg_path" && -f "$arg_path" ]]; then
        echo "$arg_path"
        return 0
    fi

    sleep 0.5
    local queried
    queried=$(awww query 2>/dev/null | grep -oP '(?<=image: ).*' | head -n1 | tr -d '\n\r' || true)
    if [[ -n "$queried" && -f "$queried" ]]; then
        echo "$queried"
        return 0
    fi

    return 1
}

run_matugen() {
    matugen image "$1" -c "$HOME/.config/matugen/rice.toml" -t scheme-tonal-spot -m dark --source-color-index 0
}

update_lock_screen() {
    ln -sfn "$1" "$HOME/.cache/lock-wallpaper"
}

reload_apps() {
    if pgrep -x kitty >/dev/null 2>&1; then
        pkill -USR1 -x kitty 2>/dev/null || true
    fi

    if pgrep -x swaync >/dev/null 2>&1; then
        swaync-client -rs >/dev/null 2>&1 || true
    fi

    if pgrep -x btop >/dev/null 2>&1; then
        pkill -USR2 -x btop 2>/dev/null || true
    fi

    if pgrep -fx cava >/dev/null 2>&1; then
        pkill -USR2 -fx cava 2>/dev/null || true
    fi

    if pgrep -x waybar >/dev/null 2>&1; then
        pkill -SIGUSR2 -x waybar 2>/dev/null || true
        [[ -s $HOME/.config/niri/zen.kdl ]] && { sleep 1; pkill -SIGUSR1 -x waybar; }
    fi

    if command -v niri >/dev/null 2>&1; then
        niri msg action load-config-file >/dev/null 2>&1 || true
    fi
}

main() {
    validate_dependencies "matugen"

    local wallpaper_path
    if ! wallpaper_path=$(resolve_wallpaper_path "${1:-}"); then
        die "No valid wallpaper path found (pass path as argument or ensure awww-daemon is running)"
    fi

    mkdir -p "$(dirname "$WALLPAPER_CACHE_FILE")"
    printf '%s\n' "$wallpaper_path" > "$WALLPAPER_CACHE_FILE"

    run_matugen "$wallpaper_path" || die "matugen could not build a palette"
    update_lock_screen "$wallpaper_path"
    reload_apps

    log_success "Theme synced with $(basename "$wallpaper_path")"
    send_notification "Theme Manager" "Palette Updated" "$(basename "$wallpaper_path")" "low" "preferences-desktop-theme"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
