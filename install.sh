#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
backup="$HOME/.local/share/rice-backup/$(date +%Y%m%d-%H%M%S)"

missing=()
for cmd in niri waybar rofi hyprlock swaync swayosd-server awww matugen cava playerctl jq gawk fd cliphist wl-copy swayidle brightnessctl; do
    command -v "$cmd" >/dev/null || missing+=("$cmd")
done
(( ${#missing[@]} == 0 )) || echo "Not installed yet: ${missing[*]}"

read -rp "Install into $HOME? Existing files are backed up to $backup [y/N] " answer
[[ $answer == [yY] ]] || exit 0

while IFS= read -r -d '' file; do
    target="$HOME/${file#./}"
    if [[ -e $target || -L $target ]]; then
        mkdir -p "$(dirname "$backup/${file#./}")"
        cp -a "$target" "$backup/${file#./}"
    fi
    mkdir -p "$(dirname "$target")"
    cp -a --remove-destination "$here/${file#./}" "$target"
    if grep -qI '@HOME@' "$target"; then sed -i "s|@HOME@|$HOME|g" "$target"; fi
done < <(cd "$here" && find ./.config ./.local -type f -print0)

mkdir -p "$HOME/Pictures/Wallpapers"
if command -v niri >/dev/null; then niri validate -c "$HOME/.config/niri/config.kdl"; fi
echo "Done. Log out and pick the Niri session."
