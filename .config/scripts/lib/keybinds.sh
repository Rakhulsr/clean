#!/usr/bin/env bash
here=$(dirname "$(readlink -f "$0")")
binds="$HOME/.config/niri/config.d"

program='
function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
function unbrace(s) { s = trim(s); sub(/;$/, "", s); return trim(s) }
function words(s, out,    n, i, c, q, w, have) {
    split("", out); n = 0; q = ""; w = ""; have = 0
    for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (q == "\047") { if (c == q) q = ""; else w = w c }
        else if (q == "\"") {
            if (c == q) q = ""
            else if (c == "\\" && substr(s, i + 1, 1) ~ /[\\"]/) w = w substr(s, ++i, 1)
            else w = w c
        }
        else if (c == "\"" || c == "\047") { q = c; have = 1 }
        else if (c == "\\") { w = w substr(s, ++i, 1); have = 1 }
        else if (c ~ /[ \t]/) { if (have || w != "") out[++n] = w; w = ""; have = 0 }
        else w = w c
    }
    if (have || w != "") out[++n] = w
    return n
}
function pretty(key,    n, p, i, out, name) {
    n = split(key, p, "+")
    for (i = 1; i <= n; i++) {
        name = p[i]
        if (name in keyname) name = keyname[name]
        else if (name ~ /^XF86/) { name = substr(name, 5); name = substr(name, 1, 1) gensub(/([A-Z])/, " \\1", "g", substr(name, 2)) }
        out = out (i > 1 ? " + " : "") name
    }
    return out
}
function describe(action,    a, n, i, cmd, text) {
    n = words(action, a)
    if (!n) return action
    if (a[1] == "spawn" || a[1] == "spawn-sh") {
        for (i = 2; i <= n; i++) cmd = cmd (i > 2 ? " " : "") a[i]
        cmd = literal(literal(cmd, ENVIRON["HOME"], "~"), "$HOME", "~")
        return "Run: " cmd
    }
    text = a[1]; gsub(/-/, " ", text)
    text = toupper(substr(text, 1, 1)) tolower(substr(text, 2))
    for (i = 2; i <= n; i++) text = text " " a[i]
    return text
}
function literal(s, old, new,    out, at) {
    while ((at = index(s, old))) { out = out substr(s, 1, at - 1) new; s = substr(s, at + length(old)) }
    return out s
}
function escape(s) {
    gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s)
    gsub(/"/, "\\&quot;", s); gsub(/\047/, "\\&#x27;", s)
    return s
}
function pad(s, width) { while (length(s) < width) s = s " "; return s }
function parse(file, section,    line, s, inside, key, rest, brace, attrs, tail, action, title, m, i) {
    inside = 0
    while ((getline line < file) > 0) {
        s = trim(line)
        if (index(s, "binds {") == 1) { inside = 1; continue }
        if (!inside) continue
        if (s == "}") break
        if (!match(s, /^[A-Za-z0-9_+]+[ \t]+/)) continue
        key = trim(substr(s, 1, RLENGTH)); rest = substr(s, RLENGTH + 1)
        brace = index(rest, "{")
        if (!brace || rest !~ /\}$/) continue
        attrs = substr(rest, 1, brace - 1)
        action = unbrace(substr(rest, brace + 1, length(rest) - brace - 1))
        if (match(action, /^(press|release)[ \t]*\{/) && action ~ /\}$/)
            action = unbrace(substr(action, RLENGTH + 1, length(action) - RLENGTH - 1))
        if (key in section_of) section = section_of[key]
        title = (key in title_of) ? title_of[key] : ""
        if (match(attrs, /hotkey-overlay-title=(null|"([^"\\]|\\.)*")/, m) && m[1] != "null")
            title = literal(substr(m[1], 2, length(m[1]) - 2), "\\\"", "\"")
        if (title != "")
            gsub(/[ \t]*<i>[^<]*<\/i>|[ \t]*\((also|Mod|this overlay)[^)]*\)|[ \t]*\([^)]*(Wheel|Arrows|Page_Up|Home\/End)[^)]*\)/, "", title)
        if (pretty(key) in seen) continue
        count++
        row_section[count] = section; row_key[count] = pretty(key); row_alias[count] = (title == "")
        row_title[count] = (title == "") ? describe(action) : title
        row_action[count] = action; sub(/;+$/, "", row_action[count])
    }
    close(file)
    for (i = 1; i <= count; i++) seen[row_key[i]] = 1
}
function join_keys(list,    k, n, i, at, mods, last, order, groups, lasts, out, text) {
    n = split(list, k, "\n"); order = 0
    for (i = 1; i <= n; i++) {
        mods = ""; last = k[i]
        if (match(k[i], /^.* \+ /)) { mods = substr(k[i], 1, RLENGTH - 3); last = substr(k[i], RLENGTH + 1) }
        if (!(mods in groups)) { order++; lasts[order] = mods; groups[mods] = last }
        else groups[mods] = groups[mods] " " last
    }
    for (i = 1; i <= order; i++) {
        mods = lasts[i]; text = groups[mods]
        if (text == "1 2 3 4 5 6 7 8 9") text = "1 – 9"
        out = out (i > 1 ? "  ·  " : "") (mods != "" ? mods " + " text : text)
    }
    return out
}
function page_row(e, with_section,    keys, prefix, room, title, text, meta, k) {
    keys = join_keys(entry_keys[e])
    prefix = with_section ? pad(substr(entry_section[e], 1, 16), 18) : ""
    room = 90 - length(prefix) - length(keys) - 2
    title = entry_title[e]
    if (length(title) > room) title = substr(title, 1, room - 1) "…"
    text = (prefix != "" ? "<span alpha=\04750%\047>" escape(prefix) "</span>" : "") escape(pad(title, room + 2)) "<b>" escape(keys) "</b>"
    meta = entry_keys[e]; gsub(/\n/, " ", meta)
    meta = meta " " entry_section[e] " " entry_title[e]
    return text "\000info\037" (entry_bind[e] - 1) "\037meta\037" meta "\n"
}
BEGIN {
    n = split("Mod=Super Ctrl=Ctrl Shift=Shift Alt=Alt Super=Super Grave=` Slash=/ Comma=, Period=. Minus=- Equal== BracketLeft=[ BracketRight=] Return=Enter Page_Up=PgUp Page_Down=PgDn WheelScrollDown=Wheel↓ WheelScrollUp=Wheel↑ WheelScrollLeft=Wheel← WheelScrollRight=Wheel→ TouchpadScrollDown=2-finger↓ TouchpadScrollUp=2-finger↑ XF86AudioRaiseVolume=Vol+ XF86AudioLowerVolume=Vol- XF86AudioMute=Mute XF86AudioMicMute=MicMute XF86MonBrightnessUp=Bright+ XF86MonBrightnessDown=Bright- XF86AudioPlay=Play XF86AudioPause=Pause XF86AudioNext=Next XF86AudioPrev=Prev Left=← Right=→ Up=↑ Down=↓ Space=Space", pairs, " ")
    for (i = 1; i <= n; i++) { at = index(pairs[i], "="); keyname[substr(pairs[i], 1, at - 1)] = substr(pairs[i], at + 1) }
    while ((getline line < labels) > 0) {
        split(line, f, "\t")
        if (f[1] == "section") section_of[f[2]] = f[3]; else if (f[1] == "title") title_of[f[2]] = f[3]
    }
    parse(dir "/75-workstation.kdl", "Workstation")
    parse(dir "/70-binds.kdl", "General")

    if (mode == "run") {
        if (!((which + 1) in row_action)) exit 1
        n = words(row_action[which + 1], a)
        printf "niri\000msg\000action\000"
        if (a[1] == "spawn" || a[1] == "spawn-sh") {
            printf "%s\000--", a[1]
            if (a[1] == "spawn") for (i = 2; i <= n; i++) printf "\000%s", a[i]
            else { for (i = 2; i <= n; i++) joined = joined (i > 2 ? " " : "") a[i]; printf "\000%s", joined }
        } else {
            printf "%s", a[1]
            for (i = 2; i <= n; i++) if (index(a[i], "=") == 0) { if (!dashed++) printf "\000--"; printf "\000%s", a[i] }
        }
        exit
    }

    for (i = 1; i <= count; i++) {
        if (row_alias[i] && entries && entry_section[entries] == row_section[i]) entry_keys[entries] = entry_keys[entries] "\n" row_key[i]
        else {
            entries++
            entry_section[entries] = row_section[i]; entry_title[entries] = row_title[i]
            entry_keys[entries] = row_key[i]; entry_bind[entries] = i
        }
    }
    total = 0
    for (e = 1; e <= entries; e++) if (!(entry_section[e] in known)) { known[entry_section[e]] = 1; names[++total] = entry_section[e] }
    for (s = 0; s <= total; s++) {
        file = out_dir "/" s
        printf "\000markup-rows\037true\n\000no-custom\037true\n" > file
        for (e = 1; e <= entries; e++) if (s == 0 || entry_section[e] == names[s]) printf "%s", page_row(e, s == 0) > file
        close(file)
    }
    print "All"
    for (s = 1; s <= total; s++) print names[s]
}'

run() { LC_ALL=C.UTF-8 gawk -v dir="$binds" -v labels="$here/keybinds.tsv" "$@" -f <(printf '%s' "$program"); }

case ${1:-} in
    menu) run -v mode=menu -v out_dir="$2" ;;
    run)  run -v mode=run -v which="$2" ;;
    *)    echo "usage: $0 menu DIR | run N" >&2; exit 1 ;;
esac
