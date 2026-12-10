<h1 align=center>clean</h1>

<p align=center>Noctalia v5 on niri: a notch bar, a dashboard that drops from the top edge, ink-black glass and one lavender accent.</p>

<div align=center>

![GitHub last commit](https://img.shields.io/github/last-commit/Rakhulsr/clean?style=for-the-badge&labelColor=121216&color=cfc2ff)
![GitHub Repo stars](https://img.shields.io/github/stars/Rakhulsr/clean?style=for-the-badge&labelColor=121216&color=f2bcd9)
![GitHub repo size](https://img.shields.io/github/repo-size/Rakhulsr/clean?style=for-the-badge&labelColor=121216&color=c8c6d4)
![License](https://img.shields.io/github/license/Rakhulsr/clean?style=for-the-badge&labelColor=121216&color=ff9fb0)

</div>

![Lock screen: one centred frame with weather, a noctaliafetch card with the CachyOS logo and media on the left, clock, profile picture and password field in the centre, four ring gauges and a calendar on the right](docs/screenshots/lockscreen.webp)

## Components

- Shell: [`Noctalia`](https://github.com/noctalia-dev/noctalia) v5, with four plugins of its own (hover dashboard, shortcut sheet, wallpaper picker, lock screen cards)
- Compositor: [`niri`](https://github.com/YaLTeR/niri)
- Terminal: [`kitty`](https://sw.kovidgoyal.net/kitty/) with [`fish`](https://fishshell.com), plus a deck of `fastfetch`, `cava` and `btop`

> [!NOTE]
> Tested on CachyOS (Arch) with Noctalia **5.6.0**, niri **26.04** and kitty **0.51** on a 1920x1080 laptop screen. The shell config uses Noctalia v5's TOML format and will not load in the older Quickshell-based Noctalia.

## Contents

- [Gallery](#gallery)
- [What's in the repo](#whats-in-the-repo)
- [Requirements](#requirements)
- [Install](#install)
- [Updating](#updating)
- [Adjust for your machine](#adjust-for-your-machine)
- [Using it](#using-it)
- [Customising](#customising)
- [Troubleshooting](#troubleshooting)
- [Uninstall](#uninstall)
- [Contributing](#contributing)
- [Credits](#credits)

## Gallery

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/desktop.webp" alt="Empty desktop with the notch bar"><br><b>Desktop.</b> Nothing on the wallpaper; the bar takes the middle 84% of the top edge.</td>
    <td width="50%"><img src="docs/screenshots/dashboard.webp" alt="Control center hanging from the bar"><br><b>Dashboard.</b> Opens on hover and sits flush against the bar.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/deck.webp" alt="Terminal deck: fastfetch, cava and btop on one workspace"><br><b>Terminal deck</b> (<code>Mod+Alt+T</code>). fastfetch over cava, btop beside them.</td>
    <td><img src="docs/screenshots/overview.webp" alt="niri overview zoomed out over the wallpaper"><br><b>Overview</b> (<code>Mod+Tab</code>). The wallpaper stays sharp behind the workspaces.</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/keys.webp" alt="Keyboard shortcut sheet with section cards and keycaps"><br><b>Shortcut sheet</b> (<code>Mod+/</code>). Every bind, searchable, read from the niri config each time it opens.</td>
    <td><img src="docs/screenshots/walls.webp" alt="Wallpaper picker: one row of thumbnails along the bottom edge"><br><b>Wallpaper picker</b> (<code>Ctrl+Alt+T</code>). One looping row of thumbnails along the bottom edge.</td>
  </tr>
</table>

**Bar.** On the left: workspaces and the system monitor group. In the middle: the clock and audio visualiser. On the right: background apps (a drawer, hidden while empty), the network tray, the sound and display tray, battery and power.

![The notch bar, full width](docs/screenshots/bar.webp)

The lock screen at the top is the widget editor's preview; when locked, the desktop behind it is blurred.

## What's in the repo

The tree mirrors `$HOME`, so every file goes to the same path under your home directory.

| Path | What it does |
|---|---|
| `.config/noctalia/config.toml` | The whole shell: bar, trays, panels, OSD, lock screen, theme, plugins |
| `.config/noctalia/palettes/Sumi.json` | The colour palette, dark and light |
| `.local/share/noctalia/plugins/frame/` | `evee/frame` plugin: opens the dashboard on hover at the top edge and closes it when the pointer leaves; it can also draw an optional screen frame |
| `.local/share/noctalia/plugins/keys/` | `evee/keys` plugin: the shortcut sheet panel |
| `.local/share/noctalia/plugins/lock/` | `evee/lock` plugin: the lock screen cards, fetch card, ring gauges and round profile picture |
| `.local/share/noctalia/plugins/walls/` | `evee/walls` plugin: the wallpaper picker panel |
| `.config/niri/config.kdl`, `config.d/*.kdl` | niri config, split by topic: input, layout, window rules, environment, startup, animations, keybinds, layer rules |
| `.config/systemd/user/noctalia.service` | Starts Noctalia together with niri |
| `.config/kitty/kitty.conf` | Translucent kitty; colours come from Noctalia's kitty template |
| `.config/fastfetch/config.jsonc` | fastfetch with ruled System / Desktop / Uptime sections |
| `.config/btop/btop.conf` | btop with a transparent background |
| `.config/gtk-3.0/translucent.css`, `.config/gtk-4.0/translucent.css` | Translucent windows for every GTK app |
| `.config/darklyrc` | Translucent menus, toolbars and Dolphin views for every Qt app (Darkly style) |
| `.local/bin/cli-deck` | Opens the terminal deck (`Mod+Alt+T`) |
| `install.sh` | Copies everything into `$HOME` and backs up what it replaces |

## Requirements

Required:

```sh
sudo pacman -S niri kitty fish fastfetch cava btop jq imagemagick ttf-jetbrains-mono-nerd
```

You also need **Noctalia v5**. Install it the way its [README](https://github.com/noctalia-dev/noctalia) describes for your distro. Check the version with `noctalia --version`.

Optional. Each package is referenced somewhere in the config; leave out the ones you don't use and change the matching line instead.

| Package | Used by | Where to change it |
|---|---|---|
| `ghostty` | `Mod+T`, `Mod+Return` | `70-binds.kdl` |
| `nautilus` | `Super+E` | `70-binds.kdl` |
| `firefox` | `Super+W` | `70-binds.kdl` |
| `capitaine-cursors` | cursor theme | `10-input-and-cursor.kdl` |
| `darkly-bin` (AUR) | Qt widget style | `QT_STYLE_OVERRIDE` in `40-environment.kdl` |
| `swash` | receives screenshots | `[shell.screenshot]` in `config.toml`, see [Troubleshooting](#troubleshooting) |

kitty starts `fish` (`shell fish` in `kitty.conf`). If you use another shell, change or delete that line.

## Install

> [!WARNING]
> `install.sh` replaces your existing niri, Noctalia, kitty, fastfetch and btop configs. Every replaced file is moved to `~/.dotfiles-backup/<timestamp>/` first, so you can restore it. Read the script before running it: it is about 40 lines long.

```sh
git clone https://github.com/Rakhulsr/clean.git
cd clean
./install.sh
```

The script does four things:

1. Copies every file under `.config/` and `.local/` to the same path in `$HOME`.
2. Moves each file it would overwrite into the backup folder first.
3. Writes your home path and user name into `config.toml` (wallpaper folder, profile picture, lock screen), because Noctalia does not expand `~` there.
4. Runs `niri validate` and `noctalia config validate`, and prints the result.

Then enable the shell and log in to niri again:

```sh
systemctl --user daemon-reload
systemctl --user enable noctalia.service
```

Put your wallpapers in `~/Pictures/Wallpapers` and pick one with `Ctrl+Alt+T`.

## Updating

```sh
cd clean
git pull
./install.sh
```

`install.sh` moves your current files to a new `~/.dotfiles-backup/<timestamp>/` folder before it copies the new ones, so local edits are not lost. Copy back what you want to keep from there. Changes made in Noctalia's Settings window live in `~/.local/state/noctalia/settings.toml`, which the script never touches.

## Adjust for your machine

Fix these before your first login if your hardware differs:

- **Monitor.** `config.kdl` sets `output "eDP-1"` to `1920x1080@144`. Run `niri msg outputs` to see your output names and modes, then change or delete that block.
- **Keyboard and touchpad.** Edit `config.d/10-input-and-cursor.kdl`. The keyboard layout is `us`.
- **Not on CachyOS.** The lock screen's fetch card shows `/usr/share/icons/cachyos.svg`. On plain Arch, set `logo = "/usr/share/pixmaps/archlinux-logo.svg"` under `[lockscreen_widgets.widget.lock_fetch.settings]` in `config.toml`; any SVG works.
- **Screen size.** The plugin's `dashboard_width` and `dashboard_height` (740 x 590) match the dashboard at 1080p with `ui_scale = 1.05`. If the dashboard closes while the pointer is still on it, see [Troubleshooting](#troubleshooting).

## Using it

### The dashboard

Rest the pointer on the very top edge of the screen, in the middle, for about 150 ms. The control center drops from the bar. Move the pointer off it and it closes again.

How it works: the `evee/frame` plugin places an invisible 420 px strip on the top edge. When the pointer stays on it, the plugin runs `noctalia msg panel-open control-center`. It then shows three invisible strips around the open dashboard. When the pointer enters one of them, the plugin closes the panel. Clicking the bar or pressing `Super+G` still works as usual.

Plugin settings live in `[plugin_settings."evee/frame"]` in `config.toml`:

| Key | Value here | Meaning |
|---|---|---|
| `trigger_width` | `420` | Width of the hover strip in px; `0` turns hover-to-open off |
| `trigger_delay_ms` | `150` | How long the pointer must rest before the dashboard opens |
| `dashboard_width`, `dashboard_height` | `740`, `590` | Size of the dashboard, used to place the leave strips |
| `leave_margin` | `24` | Extra space around the dashboard that still counts as "on it" |
| `show_frame` | `false` | `true` draws a thin border around the screen edges |
| `thickness`, `radius`, `color` | `10`, `22`, `surface` | Shape of that border |

### The trays

The two groups on the right of the bar fold to one icon each:

- **Network tray:** shows Wi-Fi when folded, which turns into a shield while a VPN is up. Hover over it to show Bluetooth.
- **Sound and display tray:** shows volume when folded. Hover over it to show the microphone, brightness, night light and caffeine.

The `‹` arrow before each tray opens its full page (Network or Audio) in the control center.

The privacy dot to their left only appears while an app uses the microphone, camera or screen.

### The shortcut sheet

`Mod+/` opens a panel that lists every niri bind with a `hotkey-overlay-title`, grouped by the `═══` section banners in `70-binds.kdl`. Start typing to filter by description or key. `Esc` closes it. niri's own overlay is still on `Mod+Shift+/`.

The sheet re-reads the bind file each time it opens, so new binds show up without a reload. To list a bind, give it a `hotkey-overlay-title`. To read a different file, set `binds_file` in `[plugin_settings."evee/keys"]`.

### The lock screen

`Mod+Alt+L` locks. One faint frame in the middle of the screen holds three columns: cards on both sides and nothing behind the centre column.

| Left | Centre | Right |
|---|---|---|
| Weather | Clock and date | CPU usage and temperature gauges |
| `noctaliafetch.sh` card: the OS logo in the theme colour, WM, user, shell, terminal, theme and palette dots | Profile picture and user name | RAM and GPU usage gauges |
| Now playing | Password field | Calendar |

Unlocking plays a short `fade` or `disc` transition (`[lockscreen] transition`; the same list is used when locking).

The layout is in `[lockscreen_widgets]` in `config.toml`. The frame, the cards, the fetch card, the gauges and the profile picture are `evee/lock` plugin widgets; the weather, media player, clock and calendar are built-in widgets placed on top of their card. A card's `width` and `height` settings must equal its `box_width` and `box_height`. Coordinates are widget centres for a 1920x1080 output named `eDP-1`; on another screen change `output`, `cx` and `cy`. The fetch card's logo is `/usr/share/icons/cachyos.svg`, recoloured with the palette's primary colour; set `logo` in its settings for another image, and `lines` for the info rows.

The profile picture is your account picture (the one Noctalia shows in the dashboard, `/var/lib/AccountsService/icons/<user>`), drawn round with a ring in the primary colour. Noctalia caches images by path for the whole session, so a changed picture shows up after the next login.

To move things around without locking, run `noctalia msg lockscreen-widgets-edit`. The editor saves its result to `settings.toml`, which then overrides `config.toml` (see [Troubleshooting](#troubleshooting)).

### The wallpaper picker

`Ctrl+Alt+T` opens one row of thumbnails from the wallpaper folder (`~/Pictures/Wallpapers`) along the bottom of the screen. The Left and Right keys move through it; past either end it loops around. There are no arrow buttons, and the mouse wheel does nothing: Noctalia panels don't report scroll direction. Click a thumbnail or press Enter to apply it. The applied wallpaper has a solid outline and a check mark.

Type in the search field to filter by file name. The shuffle button picks a random wallpaper, and the folder button opens the folder in your file manager.

Thumbnails are made once by `thumbs.sh` with ImageMagick (or ffmpeg) and cached in the plugin's data folder. Without either tool the full images are loaded, which is slower. Set `columns` in `[plugin_settings."evee/walls"]` to change how many thumbnails show at once (4 by default).

### Translucent apps

Apps use the same translucent, blurred look as the terminals by default, including apps you install later:

| Toolkit | How | Examples |
|---|---|---|
| GTK 4 / libadwaita | `gtk-4.0/translucent.css`, imported last from `gtk.css` | Nautilus, GNOME apps |
| GTK 3 | `gtk-3.0/translucent.css`, same way | Thunar, pavucontrol |
| Qt | Darkly opacity settings in `darklyrc` | Dolphin (whole window); other Qt apps get translucent menus, toolbars and tab bars |

The window background keeps 78% of the theme colour; menus and popovers keep 92% so they stay readable. Change the `alpha(..., 0.78)` values in the CSS files, or the `*Opacity` values in `darklyrc`.

Exceptions:

- Firefox, Electron apps (VS Code, Discord) and apps that draw their own background stay opaque. Firefox is left on its own theme on purpose: a see-through page area breaks the colours of sites that assume a white background.
- Flatpak apps only follow `gtk.css` if they are allowed to read `~/.config/gtk-3.0` and `~/.config/gtk-4.0`.
- Darkly itself keeps some apps opaque on purpose (its `ForceOpaque` list).

### The terminal deck

`Mod+Alt+T` runs `cli-deck`. It moves to the empty workspace at the end and opens three kitty windows: fastfetch stacked over cava on the left, and btop on the right. Close them with `Mod+Q` like any other window.

### Keybinds

`Mod` is the Super key. `Mod+/` shows the full, searchable list on screen; the source is `.config/niri/config.d/70-binds.kdl`.

| Keys | Action |
|---|---|
| `Mod+Space` | App launcher |
| `Super+G` | Control center |
| `Mod+Shift+D` | Media panel |
| `Mod+N` | Notifications |
| `Mod+V` | Clipboard history |
| `Ctrl+Alt+T` | Wallpaper picker |
| `Mod+Comma` | Noctalia settings |
| `Mod+Shift+Q` | Session and power menu |
| `Mod+Alt+L` | Lock the screen |
| `Mod+/` | Shortcut sheet (`Mod+Shift+/` for niri's overlay) |
| `Mod+T`, `Mod+Return` | Terminal (ghostty) |
| `Mod+Alt+T` | Terminal deck |
| `Mod+Tab` | niri overview |
| `Mod+Shift+S` | Screenshot an area |
| `Mod+Q` | Close the window |

## Customising

- **Colours from the wallpaper.** In `[theme]`, change `source = "custom"` to `source = "wallpaper"`. The palette in use is `Sumi`, because this wallpaper is almost black and white and Material You picks a generic blue from it.
- **Change the palette.** Edit `.config/noctalia/palettes/Sumi.json`. Noctalia also writes it into GTK, Qt, kitty, btop and niri's focus ring through the templates listed in `[theme.templates]`.
- **Bar and dashboard opacity.** Change `background_opacity` in `[bar.main]` (0.3 here). The dashboard is attached to the bar, so it uses the same value.
- **Tray contents.** Edit `members` in the `net` and `av` `[[bar.main.capsule_group]]` entries. The first member is the icon shown when the group is folded.
- **Animation speed.** `slowdown 1.5` in `config.d/60-animations.kdl` scales every niri animation. Lower it for snappier motion.
- **Desktop widgets.** A clock, date and weather layout is already in `[desktop_widgets]`. Set `enabled = true` to show it.

## Troubleshooting

**A change in `config.toml` has no effect.** Anything you change in Noctalia's Settings window is saved to `~/.local/state/noctalia/settings.toml`, and that file always overrides `config.toml`. Remove the key from there, or make the change in Settings.

**Hovering the top edge does nothing.** Check that `[plugins] enabled` contains `"evee/frame"` and that `noctalia config validate` reports no errors. The strip is only 3 px tall when a bar is on top, so push the pointer all the way to the edge.

**The dashboard closes while the pointer is on it, or stays open after you leave it.** The leave strips are placed from `dashboard_width` and `dashboard_height`. Set them to the size the dashboard has on your screen, in logical pixels, or increase `leave_margin`.

**Screenshots disappear.** `[shell.screenshot]` pipes each capture to `swash` and doesn't save a file. Without `swash`, set `pipe_to_command = false` and `save_to_file = true`.

**A GTK app is still opaque.** Some apps ship their own CSS with more specific selectors, as Thunar does with `thunar.css`. Add an override for that app at the end of `translucent.css`; the Thunar block there is an example.

**kitty starts without colours.** Noctalia writes `~/.config/kitty/themes/noctalia.conf` when it applies the theme. Open Settings once, or switch the wallpaper, and the file appears.

## Uninstall

1. Delete the files `install.sh` copied. The paths are the ones in this repo.
2. Copy the contents of `~/.dotfiles-backup/<timestamp>/` back into `$HOME`.
3. If you had no Noctalia service before, run `systemctl --user disable noctalia.service`.

## Contributing

Pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for how to open one, and [SECURITY.md](SECURITY.md) to report a security problem privately.

## Credits

- [Noctalia](https://github.com/noctalia-dev/noctalia), the Wayland shell.
- [niri](https://github.com/YaLTeR/niri), the scrollable-tiling compositor.
- [Caelestia](https://github.com/caelestia-dots/shell), the inspiration for the hover dashboard, the vertical OSD and the animation curves.

## Star history

<a href="https://star-history.com/#Rakhulsr/clean&Date">
  <img alt="Star history chart" src="https://api.star-history.com/svg?repos=Rakhulsr/clean&type=Date">
</a>
