# niri bind file -> "S<TAB>section" and "B<TAB>chord<TAB>title" lines for sheet.luau.
# A section is the comment line between two "═══" banner rules.
/═══/ { rule = 1; next }
/^[ \t]*\/\// {
  if (rule) { sub(/^[ \t]*\/\/[ \t]*/, ""); if ($0 != "") print "S\t" $0; rule = 0 }
  next
}
{ rule = 0 }
match($0, /hotkey-overlay-title="[^"]*"/) {
  print "B\t" $1 "\t" substr($0, RSTART + 22, RLENGTH - 23)
}
