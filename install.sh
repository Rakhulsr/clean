#!/usr/bin/env bash
# Copy these dotfiles into $HOME. Every file that would be overwritten is moved
# to ~/.dotfiles-backup/<timestamp>/ first, so the install can be undone.
set -euo pipefail

src="$(cd "$(dirname "$0")" && pwd)"
backup="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

cd "$src"
find .config .local -type f | while read -r f; do
  dest="$HOME/$f"
  if [ -e "$dest" ]; then
    mkdir -p "$backup/$(dirname "$f")"
    mv "$dest" "$backup/$f"
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$f" "$dest"
done

# Absolute paths the shell needs (Noctalia does not expand ~ in this key).
sed -i -e "s|@HOME@|$HOME|g" -e "s|@USER@|$USER|g" "$HOME/.config/noctalia/config.toml"
chmod +x "$HOME/.local/bin/cli-deck" "$HOME/.local/bin/lock-avatar"

# Round profile picture for the lock screen, from your account picture.
"$HOME/.local/bin/lock-avatar" >/dev/null || echo "Lock screen: no profile picture yet; run lock-avatar after setting one."

# Load the translucency layer last, after Noctalia's generated noctalia.css.
for v in 3.0 4.0; do
  css="$HOME/.config/gtk-$v/gtk.css"
  grep -qs 'translucent.css' "$css" || printf '\n@import url("translucent.css");\n' >> "$css"
done

[ -d "$backup" ] && echo "Old files moved to $backup"

command -v niri >/dev/null && niri validate -c "$HOME/.config/niri/config.kdl" >/dev/null && echo "niri config: OK"
command -v noctalia >/dev/null && noctalia config validate | tail -1

echo
echo "Next:"
echo "  systemctl --user daemon-reload"
echo "  systemctl --user enable noctalia.service   # starts with niri"
echo "  log out and back in to niri"
