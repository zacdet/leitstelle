# abschnitt.awk: Inhalt eines Abschnitts aus einem PR-Text (Markdown), für abnahme.sh und jev.sh.
# Aufruf: awk -v kopf="<Überschrift>" -f abschnitt.awk <<<"$text"
# Gibt die Zeilen unter der Überschrift (Ebene 2 oder 3, Groß-/Kleinschreibung egal) bis zur
# nächsten Überschrift gleicher oder höherer Ebene aus; Zeilen in Code-Blöcken zählen nie als
# Überschrift. Außerhalb von Code-Blöcken endet der Abschnitt auch an der Fußzeile von Claude Code
# („🤖 Generated with [Claude Code]…“) und an einer Zeile „Co-Authored-By:“; eine Trennlinie
# („---“) beendet ihn nicht. Fehlt der Abschnitt: genau die Zeile __FEHLT__.
# Test: bash test-abschnitt.sh
BEGIN { kopf = tolower(kopf) }
/^[[:space:]]*```/ { zaun = !zaun }
!zaun && drin && /^[[:space:]]*(🤖[[:space:]]*)?Generated with \[?Claude Code/ { exit }
!zaun && drin && /^Co-Authored-By:/ { exit }
!zaun && /^##+[[:space:]]/ {
  match($0, /^#+/); ebene_jetzt = RLENGTH
  h = tolower($0); sub(/^#+[[:space:]]+/, "", h); sub(/[[:space:]]+$/, "", h)
  if (drin && ebene_jetzt <= ebene) exit
  if (!drin && (ebene_jetzt == 2 || ebene_jetzt == 3) && h == kopf) {
    drin = 1; ebene = ebene_jetzt; gefunden = 1; next
  }
}
drin { print }
END { if (!gefunden) print "__FEHLT__" }
