#!/usr/bin/env bash
set -u
pkill -f "jq --unbuffered -r select\(.ScreenshotCaptured\)" 2>/dev/null
niri msg -j event-stream | jq --unbuffered -r 'select(.ScreenshotCaptured) | .ScreenshotCaptured.path // empty' |
while IFS= read -r path; do
    [[ -n $path ]] || continue
    (
        act=$(notify-send -a Screenshot -i "$path" -t 6000 \
            -A default=Edit -A folder=Folder "Screenshot saved" "$(basename "$path") · copied to clipboard")
        case $act in
            default) swappy -f "$path" ;;
            folder)  xdg-open "$(dirname "$path")" ;;
        esac
    ) &
done
