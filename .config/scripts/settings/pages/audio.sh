node_desc() { wpctl inspect "$1" 2>/dev/null | sed -n 's/.*node.description = "\(.*\)"/\1/p' | head -n1; }
vol_of() { local v; v=$(wpctl get-volume "$1" 2>/dev/null); [[ $v == *MUTED* ]] && { echo muted; return; }; awk '{printf "%d%%", $2*100+0.5}' <<<"$v"; }

audio_status() { echo "$(vol_of @DEFAULT_AUDIO_SINK@) · $(node_desc @DEFAULT_AUDIO_SINK@)"; }

audio_rows() {
    row output 󰓃 "Output" "$(node_desc @DEFAULT_AUDIO_SINK@)"
    row volume 󰕾 "Volume" "$(vol_of @DEFAULT_AUDIO_SINK@)"
    row input 󰍬 "Input" "$(node_desc @DEFAULT_AUDIO_SOURCE@)"
    row mic 󰍭 "Microphone" "$([[ $(vol_of @DEFAULT_AUDIO_SOURCE@) == muted ]] && echo muted || echo "on · $(vol_of @DEFAULT_AUDIO_SOURCE@)")"
    row micvol 󰍬 "Microphone volume" "$(vol_of @DEFAULT_AUDIO_SOURCE@)"
    row apps 󰀻 "App volumes" "$(pactl -f json list sink-inputs 2>/dev/null | jq length) playing"
    row card 󰋋 "Device profile" "codec, surround"
    row test 󰎈 "Play a test sound"
    row restart 󰑓 "Restart audio" "if sound stops working"
    row mixer 󰒓 "Mixer (pavucontrol)"
}

choose_node() {
    local kind=$1 def name desc list="" c
    def=$(pactl "get-default-${kind%s}" 2>/dev/null)
    while IFS=$'\t' read -r name desc; do
        list+="$name"$'\t'"$([[ $kind == sinks ]] && echo 󰓃 || echo 󰍬)  $(esc "$desc")   $([[ $name == "$def" ]] && dim "in use")"$'\n'
    done < <(pactl -f json list "$kind" 2>/dev/null | jq -r '.[] | select(.name | test("monitor$") | not)
             | select(.description | test("Easy Effects") | not) | "\(.name)\t\(.description)"')
    c=$(printf '%s' "$list" | menu "$2" -display-columns 2 -display-column-separator $'\t') || return 0
    pactl "set-default-${kind%s}" "${c%%$'\t'*}" && notify "Audio" "$2 changed"
}

set_vol() { wpctl set-mute "$1" 0; wpctl set-volume "$1" "$2"; }
app_volume() {
    local c v
    c=$(pactl -f json list sink-inputs 2>/dev/null | jq -r '.[] | "\(.index)\t\(.properties["application.name"] // "Unknown")\t\(.volume | to_entries[0].value.value_percent)"' \
        | while IFS=$'\t' read -r id name vol; do row "$id" 󰀻 "$name" "$vol"; done)
    [[ -n $c ]] || { notify "Audio" "No app is playing sound"; return 0; }
    c=$(menu "App volumes" -display-columns 2 -display-column-separator $'\t' <<<"$c") || return 0
    v=$(pick "App volume" "" mute 100% 75% 50% 25% 10%) || return 0
    if [[ $v == mute ]]; then pactl set-sink-input-mute "${c%%$'\t'*}" 1
    else pactl set-sink-input-mute "${c%%$'\t'*}" 0; pactl set-sink-input-volume "${c%%$'\t'*}" "$v"; fi
}
card_profile() {
    local card p
    card=$(pactl -f json list cards 2>/dev/null | jq -r '.[] | "\(.name)\t\(.properties["device.description"])\t\(.active_profile)"' \
        | while IFS=$'\t' read -r id name prof; do row "$id" 󰋋 "$name" "$prof"; done \
        | menu "Device" -display-columns 2 -display-column-separator $'\t') || return 0
    card=${card%%$'\t'*}
    p=$(pactl -f json list cards | jq -r --arg c "$card" '.[] | select(.name==$c) | .active_profile as $a | .profiles | to_entries[]
            | select(.value.available != false) | "\(.key)\t\(.value.description)\t\(if .key==$a then "in use" else "" end)"' \
        | while IFS=$'\t' read -r id name use; do row "$id" 󰋋 "$name" "$use"; done \
        | menu "Profile" -display-columns 2 -display-column-separator $'\t') || return 0
    pactl set-card-profile "$card" "${p%%$'\t'*}" && notify "Audio" "Profile changed"
}

audio_do() {
    case $1 in
      output) choose_node sinks "Output" ;;
      input)  choose_node sources "Input" ;;
      volume) local v; v=$(pick "Volume" "" "Mute / unmute" 100% 75% 50% 25% 10%) || return 0
              if [[ $v == Mute* ]]; then wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
              else wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ "$v"; fi ;;
      mic)    swayosd-client --input-volume mute-toggle >/dev/null 2>&1 || wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle ;;
      micvol) local v; v=$(pick "Microphone volume" "" 100% 80% 60% 40% 20%) || return 0; set_vol @DEFAULT_AUDIO_SOURCE@ "$v" ;;
      apps)   app_volume ;;
      card)   card_profile ;;
      test)   pw-play /usr/share/sounds/freedesktop/stereo/audio-test-signal.oga & disown ;;
      restart) systemctl --user restart wireplumber pipewire pipewire-pulse && notify "Audio" "Restarted" ;;
      mixer)  pavucontrol & disown; exit 0 ;;
    esac
}
