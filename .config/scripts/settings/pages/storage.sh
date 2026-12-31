size_of() { du -sh "$@" 2>/dev/null | tail -n1 | cut -f1; }
TRASH="$HOME/.local/share/Trash"
SHOTS="$HOME/Pictures/Screenshots"

storage_status() { df -h --output=avail,pcent / | awk 'NR==2 {print $1 " free · " $2 " used"}'; }

storage_rows() {
    row disk 󰋊 "Disk" "$(storage_status)"
    row big 󰉋 "Largest folders in home"
    row trash 󰩹 "Empty trash" "$(size_of "$TRASH")"
    row pkg 󰏗 "Clean package caches" "$(size_of /var/cache/pacman/pkg)"
    row orphans 󰏖 "Packages nothing needs" "$(pacman -Qtdq | wc -l)"
    row snaps 󰁯 "System snapshots" "$(snapshots_status)"
    row shots 󰄀 "Screenshots folder" "$(size_of "$SHOTS")"
}

storage_do() {
    case $1 in
      disk)    term_run "Disk" "df -h -x tmpfs -x devtmpfs -x efivarfs" ;;
      big)     term_run "Largest folders" "du -xh --max-depth=3 ~ 2>/dev/null | sort -rh | head -20" ;;
      trash)   confirm "Empty the trash for good?" && gio trash --empty && notify "Storage" "Trash emptied" ;;
      pkg)     term_run "Clean caches" 'du -sh /var/cache/pacman/pkg ~/.cache/paru ~/.cargo/registry ~/.cargo/git 2>/dev/null; echo; paru -Sc; echo; read -rp "Remove cargo caches too? [y/N] " a; [[ $a == [yY] ]] && rm -rf ~/.cargo/registry/cache ~/.cargo/registry/src ~/.cargo/git/checkouts && echo "cargo caches removed"' ;;
      orphans) term_run "Packages nothing needs" 'list=$(pacman -Qtdq); [[ -n $list ]] && sudo pacman -Rns $list || echo "None"' ;;
      snaps)   page snapshots "System snapshots" ;;
      shots)   xdg-open "$SHOTS" & disown; exit 0 ;;
    esac
    return 0
}
