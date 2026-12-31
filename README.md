# clean

A niri 26.12 desktop on Arch Linux with Waybar, Rofi, SwayNC, SwayOSD and hyprlock. Colours follow the wallpaper through matugen. Scripts are Bash and awk.

## What is in it

- A bar with a centre notch that shows the player title and an audio visualizer while sound plays
- A settings center in Rofi (`Mod+I`): network, Bluetooth, audio, display, power, input, apps, storage
- A searchable shortcut panel (`Mod+/`) built from the niri bind files
- A workstation picker (`Mod+O`): choose a folder and the tools to open with it
- A special workspace on `Mod+Space`, out of reach of swipe gestures
- `Mod+Y` switches the workspace between scrolling, dwindle, master and stacking, without animations. niri cannot nest splits, so dwindle is two balanced columns and needs four windows
- Screen modes, gaming mode, zen mode, focus timer, clipboard history, OCR, screen recording
- An optional niri patch that keeps the empty space on the left of the first column closed

## Requirements

```sh
sudo pacman -S --needed niri waybar rofi hyprlock swaync swayosd awww matugen cava playerctl jq gawk fd \
    cliphist wl-clipboard swayidle brightnessctl power-profiles-daemon upower libnotify imagemagick \
    grim slurp swappy hyprpicker libqalculate polkit-gnome pacman-contrib kitty nautilus firefox \
    ttf-jetbrains-mono-nerd adwaita-fonts papirus-icon-theme \
    networkmanager bluez bluez-utils wireplumber libpulse
```

Optional: `wlsunset` (night colour), `wf-recorder` (recording), `tesseract tesseract-data-eng` (OCR), `wl-mirror` (duplicate display), `timeshift` (snapshots), `ufw` (firewall page), `paru` (AUR updates), `pavucontrol`, `blueman`, `nwg-look`, `alacritty` (`Mod+Alt+Return`), `vscodium-bin` from the AUR (notes and the workstation picker).

## Install

```sh
git clone https://github.com/Rakhulsr/clean.git
cd clean
./install.sh
```

Existing files are copied to `~/.local/share/rice-backup/` first.

## Adjust for your machine

- The laptop panel is `eDP-1` and the external output is `HDMI-A-1`: `~/.config/niri/settings.env`, then `settings.kdl`, `config.d/20-layout-and-overview.kdl` the `output` lines in `waybar/config.jsonc`, `config.d/30-window-rules.kdl`, `scripts/mirror.sh` and `scripts/settings/pages/display.sh`
- The battery is `BAT1`: `waybar/modules.json`, `hypr/hyprlock.conf`, `scripts/settings/pages/power.sh`
- The keyboard layout is `us`: Settings > Input

## Optional: close the left gap

niri can rest the first column away from the left edge after a swipe. The patch in `~/.local/lib/niri-leftfit/` prevents that and adds a separate login session, so the packaged niri stays untouched.

```sh
git clone --branch v26.12 https://github.com/YaLTeR/niri.git
cd niri
git apply ~/.local/lib/niri-leftfit/leftfit-26.12.patch
NIRI_BUILD_COMMIT=leftfit cargo build --release --locked --bin niri
install -m755 target/release/niri ~/.local/lib/niri-leftfit/niri
sudo install -m644 ~/.local/lib/niri-leftfit/niri-leftfit.desktop /usr/share/wayland-sessions/
```

Rebuild it after a niri update.

## Licence

MIT. The niri patch is GPL-3.0-or-later, like niri.
