AV="$HOME/.local/share/avatar"
AV_THUMBS="$HOME/.cache/thumbnails/avatar"

profile_status() { echo "$USER"; }
profile_rows() {
    row pictures 󰋩 "Choose a profile picture" "from Pictures and Downloads"
    row file 󰉋 "Choose a file…"
    row adjust 󰆞 "Position and zoom"
    [[ -f $AV/face.old ]] && row undo 󰕌 "Back to the previous picture"
    row password 󰌾 "Change password"
}
profile_do() {
    local img
    case $1 in
      pictures) img=$(avatar_browse) && avatar_crop "$img" ;;
      file)     img=$("$S/lib/pick-image.sh" "Choose a profile picture") && avatar_crop "$img" ;;
      adjust)   img="$AV/original"; [[ -f $img ]] || img="$HOME/.face"
                [[ -f $img ]] && avatar_crop "$img" || notify "Profile" "Choose a picture first" ;;
      undo)     mv "$HOME/.face" "$AV/face.tmp"; mv "$AV/face.old" "$HOME/.face"; mv "$AV/face.tmp" "$AV/face.old"
                [[ -f $AV/original.old ]] && { mv "$AV/original" "$AV/original.tmp"; mv "$AV/original.old" "$AV/original"; mv "$AV/original.tmp" "$AV/original.old"; }
                notify -i "$HOME/.face" "Profile" "Previous picture is back" ;;
      password) term_run "Change password" "passwd" ;;
    esac
    return 0
}

avatar_grid() { rofi -dmenu -i -p "$1" -markup-rows -no-custom -show-icons -format i -theme "$HOME/.config/rofi/avatar.rasi"; }

avatar_thumb() { magick "$1[0]" -auto-orient -thumbnail 264x264^ -gravity center -extent 264x264 -quality 88 "$2" 2>/dev/null; }
avatar_browse() {
    local imgs k f idx
    mkdir -p "$AV_THUMBS"
    mapfile -t imgs < <(find -H "$HOME/Pictures" "$HOME/Downloads" -maxdepth 4 -path "$HOME/Pictures/Screenshots" -prune -o -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' \) -size +4k -printf '%T@\t%p\n' \
        | sort -rn | head -n 60 | cut -f2-)
    (( ${#imgs[@]} )) || { notify "Profile" "No pictures in Pictures or Downloads"; return 1; }
    local thumbs=()
    for f in "${imgs[@]}"; do thumbs+=("$AV_THUMBS/$(stat -c '%n%Y' "$f" | md5sum | cut -c1-16).jpg"); done
    export -f avatar_thumb
    for k in "${!imgs[@]}"; do [[ -f ${thumbs[k]} ]] || printf '%s\0%s\0' "${imgs[k]}" "${thumbs[k]}"; done \
        | xargs -0 -r -n2 -P "$(nproc)" bash -c 'avatar_thumb "$1" "$2"' _
    idx=$(for k in "${!imgs[@]}"; do f=${imgs[k]##*/}; printf '%s\0icon\037%s\n' "$(esc "${f:0:22}")" "${thumbs[k]}"; done \
          | avatar_grid "Profile picture") || return 1
    echo "${imgs[idx]}"
}

avatar_crop() {
    local src=$1 dir w h s side x y n=0 idx names=() label
    dir=$(mktemp -d); trap 'rm -rf "$dir"; trap - RETURN' RETURN
    magick "$src[0]" -auto-orient -resize '1600x1600>' "$dir/base.png" 2>/dev/null || { notify -u critical "Profile" "This file is not a picture"; return 0; }
    read -r w h < <(magick identify -format '%w %h' "$dir/base.png")
    s=$(( w < h ? w : h ))
    variant() {
        side=$(( s * 100 / $2 )); x=$(( (w - side) * $3 / 100 )); y=$(( (h - side) * $4 / 100 ))
        names+=("$1"); magick "$dir/base.png" -crop "${side}x${side}+$x+$y" +repage -resize 512x512 -quality 92 "$dir/$n.jpg" & (( n++ ))
    }
    if   (( w > h * 11 / 10 )); then variant Left 100 0 50; variant Centre 100 50 50; variant Right 100 100 50
    elif (( h > w * 11 / 10 )); then variant Top 100 50 0; variant Centre 100 50 50; variant Bottom 100 50 100
    else variant "Whole picture" 100 50 50; fi
    variant "Zoom top left" 150 0 0;    variant "Zoom top" 150 50 0;     variant "Zoom top right" 150 100 0
    variant "Zoom left" 150 0 50;       variant "Zoom centre" 150 50 50; variant "Zoom right" 150 100 50
    variant "Zoom bottom left" 150 0 100; variant "Zoom bottom" 150 50 100; variant "Zoom bottom right" 150 100 100
    variant "Close top" 220 50 15;      variant "Close centre" 220 50 50
    wait
    idx=$(for label in "${!names[@]}"; do printf '%s\0icon\037%s\n' "${names[label]}" "$dir/$label.jpg"; done | avatar_grid "Position and zoom") || return 0
    mkdir -p "$AV"
    [[ -f $HOME/.face ]] && cp "$HOME/.face" "$AV/face.old"
    cp "$AV/original" "$AV/original.old" 2>/dev/null || cp "$HOME/.face" "$AV/original.old" 2>/dev/null
    [[ $src == "$AV/original" ]] || cp -- "$src" "$AV/original"
    cp "$dir/$idx.jpg" "$HOME/.face"
    notify -i "$HOME/.face" "Profile" "Picture updated. It shows on the lock screen."
}
