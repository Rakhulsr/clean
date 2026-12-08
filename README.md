# clean

Dotfiles **Noctalia v5 + niri** yang ringkas: bar notch tembus pandang dengan blur, tray yang terlipat, dashboard yang turun saat kursor menyentuh tepi atas layar (seperti notch Caelestia), palet tinta-lavender **Sumi**, dan satu workspace "terminal deck".

Diuji di CachyOS (Arch) dengan **Noctalia v5.6.0**, **niri 26.04**, dan kitty.

---

## Isi

| Path | Isi |
|---|---|
| `.config/noctalia/config.toml` | Seluruh desain shell: bar, tray, panel, OSD, lockscreen, tema, plugin |
| `.config/noctalia/palettes/Sumi.json` | Palet warna kustom (varian gelap dan terang) |
| `.local/share/noctalia/plugins/frame/` | Plugin `evee/frame`: hover tepi atas untuk membuka dashboard, tutup otomatis saat kursor keluar, dan frame layar opsional |
| `.config/niri/` | Config niri dipecah per bagian di `config.d/` (input, layout, window rules, environment, startup, animasi, keybind, layer rules) |
| `.config/systemd/user/noctalia.service` | Menjalankan Noctalia bersama niri |
| `.config/kitty/kitty.conf` | Kitty tembus pandang (warna dari template Noctalia) |
| `.config/fastfetch/config.jsonc` | Fastfetch dengan bagian System / Desktop / Uptime bergaris |
| `.config/btop/btop.conf` | btop dengan latar transparan dan tema Noctalia |
| `.local/bin/cli-deck` | Membuka terminal deck (fastfetch, cava, btop) di workspace kosong |
| `install.sh` | Menyalin semua file ke `$HOME`, dengan backup otomatis |

---

## Fitur

### Bar (notch)
- Menempel di tepi atas dengan sudut cekung, lebar 84% layar, opacity 0.3 dengan blur compositor.
- **Kiri:** pil workspace + judul jendela aktif, lalu grup monitor (gauge CPU; RAM dan suhu GPU terbuka saat di-hover).
- **Tengah:** media, jam, visualizer audio.
- **Kanan:**
  - indikator privasi (hanya muncul saat mic, kamera, atau layar sedang dipakai)
  - `‹ wifi`: hover untuk bluetooth; wifi menampilkan perisai saat VPN aktif
  - `‹ volume`: hover untuk mikrofon, brightness, night light, caffeine
  - baterai, notifikasi, tombol power
- Klik panah `‹` untuk membuka halaman lengkapnya (Network atau Audio) di control center.

### Dashboard ala Caelestia
- Arahkan kursor ke **tepi paling atas layar, bagian tengah**, dan tunggu sekitar 150 ms. Dashboard (control center) turun dari notch dan menempel rata dengan bar.
- Dashboard menutup sendiri begitu kursor keluar darinya.
- Dijalankan oleh plugin `evee/frame`. Pengaturannya ada di `[plugin_settings."evee/frame"]`:

| Key | Default | Fungsi |
|---|---|---|
| `trigger_width` | `420` | Lebar area hover di tepi atas (px). `0` mematikan |
| `trigger_delay_ms` | `150` | Lama kursor harus diam sebelum dashboard terbuka |
| `dashboard_width` / `dashboard_height` | `740` / `590` | Ukuran dashboard, dipakai untuk mendeteksi kursor keluar |
| `leave_margin` | `24` | Jarak di sekitar dashboard sebelum dianggap keluar |
| `show_frame` | `false` | `true` menggambar frame layar tipis ala Caelestia |
| `thickness` / `radius` / `color` | `10` / `22` / `surface` | Bentuk frame (jika `show_frame = true`) |

### Tampilan
- Palet **Sumi**: hitam tinta dengan satu aksen lavender. Dipakai juga oleh GTK, Qt/KDE, kitty, foot, btop, dan border niri lewat template Noctalia.
- Panel bermode `glass`, blur niri dengan saturasi 1.35 supaya warna wallpaper tetap terlihat.
- Animasi niri dari setup Caelestia: spring kaku tanpa pantulan (`damping-ratio=1.0`) yang diperlambat `slowdown 1.5`, jadi pindah workspace, overview, dan gerak jendela terasa meluncur halus.
- Overview (`Mod+Tab` / swipe 4 jari) menampilkan wallpaper tajam tanpa blur di belakang workspace, zoom 0.75.
- OSD volume dan brightness berupa pil vertikal di tepi kanan.

### Terminal deck (`Mod+Alt+T`)
Membuka workspace kosong berisi fastfetch di atas cava (kiri) dan btop (kanan). Semua jendela kitty tembus pandang dengan blur.

---

## Kebutuhan

Wajib:

```sh
sudo pacman -S niri kitty fastfetch cava btop jq ttf-jetbrains-mono-nerd
```

Plus **Noctalia v5** (paket `noctalia`, lihat [dokumentasi Noctalia](https://github.com/noctalia-dev/noctalia) untuk cara instalasinya di distro kamu).

Opsional (dipakai oleh keybind atau environment di config ini):

| Paket | Dipakai untuk |
|---|---|
| `ghostty` | Terminal utama (`Mod+T`, `Mod+Return`) |
| `nautilus` | File manager (`Super+E`) |
| `firefox` | Browser (`Super+W`) |
| `darkly-bin` (AUR) | Gaya Qt (`QT_STYLE_OVERRIDE=Darkly` di `40-environment.kdl`) |
| `capitaine-cursors` | Tema kursor |

---

## Instalasi

```sh
git clone https://github.com/Rakhulsr/clean.git
cd clean
./install.sh
```

`install.sh` akan:
1. Menyalin semua file di `.config/` dan `.local/` ke `$HOME`.
2. Memindahkan file lama yang tertimpa ke `~/.dotfiles-backup/<waktu>/`.
3. Mengisi path wallpaper dengan `$HOME` kamu.
4. Memvalidasi config niri dan Noctalia.

Lalu aktifkan Noctalia dan login ulang ke niri:

```sh
systemctl --user daemon-reload
systemctl --user enable noctalia.service
```

Taruh wallpaper di `~/Pictures/Wallpapers`, lalu pilih lewat `Ctrl+Alt+T`.

### Sesuaikan dengan perangkatmu
- **Monitor:** `config.d/10-input-and-cursor.kdl` mengunci `eDP-1` ke `1920x1080@144`. Ganti atau hapus blok `output` itu (cek nama monitor dengan `niri msg outputs`).
- **Input:** touchpad dan keyboard ada di `10-input-and-cursor.kdl` dan `90-user-extra.kdl`.
- **Screenshot:** `[shell.screenshot]` mengirim hasil ke `swash` tanpa menyimpan file. Kalau `swash` tidak terpasang, set `pipe_to_command = false` dan `save_to_file = true`.

### Uninstall
Hapus file yang disalin, lalu kembalikan isi `~/.dotfiles-backup/<waktu>/` ke `$HOME`.

---

## Keybind utama

| Tombol | Aksi |
|---|---|
| `Mod+Space` | Launcher |
| `Super+G` | Control center |
| `Mod+Shift+D` | Dashboard: media |
| `Mod+N` | Notifikasi |
| `Mod+V` | Riwayat clipboard |
| `Ctrl+Alt+T` | Pemilih wallpaper |
| `Mod+Shift+Q` | Menu sesi dan power |
| `Mod+Alt+L` | Kunci layar |
| `Mod+Comma` | Pengaturan Noctalia |
| `Mod+T` / `Mod+Return` | Terminal |
| `Mod+Alt+T` | Terminal deck |
| `Mod+Tab` | Overview niri |
| `Mod+Shift+S` | Screenshot area |
| `Mod+Slash` | Daftar semua keybind |

`Mod` adalah tombol Super. Daftar lengkap ada di `.config/niri/config.d/70-binds.kdl`.

---

## Kustomisasi

- **Warna mengikuti wallpaper:** di `config.toml`, ganti `source = "custom"` menjadi `source = "wallpaper"` di bagian `[theme]`.
- **Ubah palet:** edit `palettes/Sumi.json`.
- **Opacity bar dan dashboard:** `background_opacity` di `[bar.main]`. Dashboard yang menempel ke bar ikut nilai ini.
- **Isi tray:** `members` di grup `net` dan `av` (`[[bar.main.capsule_group]]`). Anggota pertama adalah ikon yang tampil saat terlipat.
- **Widget desktop:** contoh jam, tanggal, dan cuaca sudah ada di `[desktop_widgets]`. Set `enabled = true` untuk menampilkannya.

> Perubahan dari jendela Settings Noctalia disimpan di `~/.local/state/noctalia/settings.toml` dan **selalu menang** atas `config.toml`. Kalau editan di `config.toml` tidak terlihat, cek file itu.

---

## Kredit

- [Noctalia](https://github.com/noctalia-dev/noctalia): shell Wayland
- [niri](https://github.com/YaLTeR/niri): compositor scrollable-tiling
- Perilaku dashboard terinspirasi dari [Caelestia](https://github.com/caelestia-dots/shell)
