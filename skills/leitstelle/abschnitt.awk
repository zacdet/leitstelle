# abschnitt.awk: Inhalt eines Abschnitts aus einem PR-Text (Markdown), für abnahme.sh und jev.sh.
# Aufruf: awk -v kopf="<Überschrift>" -f abschnitt.awk <<<"$text"
# Gibt die Zeilen unter der Überschrift (Ebene 2 oder 3, Groß-/Kleinschreibung egal) bis zur
# nächsten Überschrift gleicher oder höherer Ebene (auch Ebene 1) aus. Zeilen in Code-Blöcken zählen
# nie als Überschrift: ein Block öffnet mit ``` oder ~~~ (mindestens drei) und schließt nur mit
# demselben Zeichen, mindestens so oft, ohne Text danach. Außerhalb von Code-Blöcken endet der
# Abschnitt auch an der Fußzeile von Claude Code („🤖 Generated with [Claude Code]…“) und an einer
# Zeile „Co-Authored-By:“ (Groß-/Kleinschreibung egal); eine Trennlinie („---“) beendet ihn nicht.
# Fehlt der Abschnitt: genau die Zeile __FEHLT__.
# Test: bash test-abschnitt.sh
BEGIN { kopf = tolower(kopf) }
/^[[:space:]]*(```|~~~)/ {
  z = $0; sub(/^[[:space:]]+/, "", z)
  zeichen = substr(z, 1, 1); n = 0
  while (substr(z, n + 1, 1) == zeichen) n++
  if (!zaun) { zaun = 1; zaun_zeichen = zeichen; zaun_laenge = n }
  else if (zeichen == zaun_zeichen && n >= zaun_laenge && substr(z, n + 1) ~ /^[[:space:]]*$/) zaun = 0
}
!zaun && drin && /^[[:space:]]*(🤖[[:space:]]*)?Generated with \[?Claude Code/ { exit }
!zaun && drin && tolower($0) ~ /^co-authored-by:/ { exit }
!zaun && /^#+[[:space:]]/ {
  match($0, /^#+/); ebene_jetzt = RLENGTH
  h = tolower($0); sub(/^#+[[:space:]]+/, "", h); sub(/[[:space:]]+$/, "", h)
  if (drin && ebene_jetzt <= ebene) exit
  if (!drin && (ebene_jetzt == 2 || ebene_jetzt == 3) && h == kopf) {
    drin = 1; ebene = ebene_jetzt; gefunden = 1; next
  }
}
drin { print }
END { if (!gefunden) print "__FEHLT__" }
