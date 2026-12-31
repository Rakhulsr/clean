#!/usr/bin/env bash
set -u
conf=/etc/timeshift/timeshift.json

command -v timeshift >/dev/null || { echo "Timeshift is not installed. Run: sudo pacman -S timeshift"; exit 1; }

setup() {
    sudo test -f "$conf" && [[ -n $(sudo jq -r '.backup_device_uuid // ""' "$conf") ]] && return 0
    local json
    json=$(jq --arg u "$(findmnt -no UUID /)" '.backup_device_uuid=$u | .do_first_run="false" | .btrfs_mode="false"
              | .count_boot="3" | .exclude=["/var/lib/systemd/coredump/**"]' /etc/timeshift/default.json) || return 1
    sudo tee "$conf" >/dev/null <<<"$json"
}

case "${1:-}" in
  create)
    setup || { echo "Could not write $conf"; exit 1; }
    sudo timeshift --create --scripted --tags B --comments "${2:-Manual}" && sudo timeshift --check --scripted >/dev/null ;;
  list)    setup && sudo timeshift --list ;;
  restore) setup && sudo timeshift --restore --skip-grub ;;
  delete)  setup && sudo timeshift --delete ;;
  *) echo "usage: $0 create [comment]|list|restore|delete" >&2; exit 1 ;;
esac
