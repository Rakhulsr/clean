#!/bin/sh
# Usage: thumbs.sh <wallpaper dir> <thumbnail dir>
# Prints "CUR<TAB>current wallpaper", then "IMG<TAB>image<TAB>thumbnail" for each
# image in the folder, sorted by name. Missing or stale thumbnails are made with
# ImageMagick, or ffmpeg; without either the full image is used.
dir=$1
cache=$2
mkdir -p "$cache"
printf 'CUR\t%s\n' "$(noctalia msg wallpaper-get 2>/dev/null)"
find "$dir" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort |
while IFS= read -r img; do
  thumb="$cache/$(printf '%s' "$img" | md5sum | cut -c1-16).webp"
  if [ ! -s "$thumb" ] || [ "$img" -nt "$thumb" ]; then
    if command -v magick >/dev/null 2>&1; then
      magick "$img[0]" -thumbnail '540x304^' -gravity center -extent 540x304 -quality 82 "$thumb" 2>/dev/null
    elif command -v ffmpeg >/dev/null 2>&1; then
      ffmpeg -loglevel error -y -i "$img" -vf 'scale=540:304:force_original_aspect_ratio=increase,crop=540:304' "$thumb"
    fi
  fi
  [ -s "$thumb" ] || thumb=$img
  printf 'IMG\t%s\t%s\n' "$img" "$thumb"
done
