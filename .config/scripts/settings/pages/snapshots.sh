snapshots_status() { command -v timeshift >/dev/null && echo "keeps the newest 3" || echo "needs timeshift"; }

snapshots_rows() {
    row create 󰄄 "Take a snapshot now" "system files, not your home folder"
    row list 󰋽 "Show snapshots"
    row restore 󰑓 "Go back to a snapshot" "restarts the laptop"
    row delete 󰆴 "Delete a snapshot"
    row app 󰒓 "Open Timeshift"
}

snapshots_do() {
    command -v timeshift >/dev/null || { notify "Snapshots" "Install it first: sudo pacman -S timeshift"; return 0; }
    case $1 in
      create)  term_run "Snapshot" "'$S/snapshot.sh' create Manual" ;;
      restore) confirm "Go back to an older system state?" && term_run "Restore" "'$S/snapshot.sh' restore" ;;
      app)     timeshift-launcher >/dev/null 2>&1 & disown; exit 0 ;;
      *)       term_run "Snapshots" "'$S/snapshot.sh' $1" ;;
    esac
    return 0
}
