#!/usr/bin/env bash
# pruefe.sh: mechanische Prüfungen des Repos, bevor ein Mensch oder Prüfer-Agent liest.
# Aufruf an der Repo-Wurzel: bash pruefe.sh
# Exit 0 = grün, 1 = Befund. Je Befund eine Zeile „FEHL <datei>:<zeile> <was>“, am Ende die Summe.
#
# Prüft:
#   a) Syntax: bash -n auf jede *.sh.
#   b) Bash 3.2 und BSD (macOS): keine Bash-4-Konstrukte, keine GNU-only-Aufrufe in *.sh. Kommentare,
#      Inhalte in einfachen Anführungszeichen (awk, jq) und Heredocs zählen nicht. Ausnahme je Zeile
#      mit „# pruefe:frei <grund>“.
#   c) Tests: jede skills/*/test-*.sh muss mit 0 enden.
#   d) Verweise in skills/**/*.md, arbeitsweise*.md, spickzettel*.md, README.md: „Abschnitt **X**“,
#      „`datei`, **X**“, „**X** (`datei`)“, „`datei`, Abschnitt „X““ und „Schritt <n>“ gegen die
#      Überschriften der Zieldatei (`lokal.md` steht für lokal.beispiel.md).
#   e) Feste Wörter: jede Form aus argument-hint der Skills, die der Mensch aufruft (leitstelle,
#      leitstelle-einrichten; nach „oder:“), als Code in beiden Spickzetteln; <…> steht für einen
#      Platzhalter oder einen eingesetzten Wert. Die Wörter von erkundung und umsetzen tippt die
#      Leitstelle, nicht der Mensch.
#   f) Zwillinge: gleiche Überschriften-Ebenen in arbeitsweise.md/_en und spickzettel.md/_en.
#   g) Privates: Muster aus pruefe-privat.txt (neben diesem Skript, nicht im Repo) oder PRUEFE_PRIVAT;
#      git grep über verfolgte und neue Dateien. Ausgegeben werden nur Datei und Zeile.
#
# PRUEFE_LAUT=1 listet zu d) jeden geprüften Verweis auf stderr (zum Nachsehen, was erkannt wird).
#
# Läuft unter /bin/bash 3.2 und mit BSD-Werkzeugen (awk, sed, grep, find).
set -u
alte_locale=${LC_ALL:-}
LC_ALL=C
export LC_ALL

wurzel=$(cd "$(dirname "$0")" && pwd)
cd "$wurzel" || exit 2
command -v git >/dev/null || { echo "git fehlt" >&2; exit 2; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
befunde=$tmp/befunde
: >"$befunde"

# Dateien ohne .git; Namen ohne führendes ./
find . -name .git -prune -o -type f -name '*.sh' -print | sed 's|^\./||' | sort >"$tmp/sh"
find . -name .git -prune -o -type f -name '*.md' -print | sed 's|^\./||' | sort >"$tmp/md"

zaehle() { grep -c '^FEHL' "$befunde" 2>/dev/null || true; }
abschnitt() { # $1 Überschrift; meldet die Befunde seit dem letzten Aufruf
  local jetzt
  jetzt=$(zaehle)
  if [[ ${vorher:-0} == "$jetzt" ]]; then
    echo "ok   $1"
  else
    echo "--   $1: $((jetzt - ${vorher:-0})) Befund(e)"
  fi
  vorher=$jetzt
}

# a) Syntax ----------------------------------------------------------------------------------
while IFS= read -r f; do
  if ! bash -n "$f" 2>"$tmp/err"; then
    zeile=$(sed -n 's/^.*: line \([0-9][0-9]*\):.*$/\1/p' "$tmp/err" | head -n 1)
    echo "FEHL $f:${zeile:-1} Syntax: $(head -n 1 "$tmp/err" | sed 's/^.*: line [0-9]*: //')" >>"$befunde"
  fi
done <"$tmp/sh"
abschnitt "a) Syntax ($(wc -l <"$tmp/sh" | tr -d ' ') Skripte)"

# b) Bash 3.2 und BSD --------------------------------------------------------------------------
# Kleiner Lexer: trennt Code von Kommentaren, Inhalten in '…' und $'…' sowie Heredoc-Körpern.
# „code“ ist die Zeile ohne diese Inhalte (die Anführungszeichen bleiben), „voll“ mit den Inhalten
# in '…' (nur für printf %(…)T und sed -i, deren Argumente in '…' stehen).
# shellcheck disable=SC2016
awk_bash32='
function fehl(was) { printf "FEHL %s:%d %s\n", FILENAME, FNR, was }
function push(t) { tiefe++; typ[tiefe] = t; klammer[tiefe] = 0 }
function lex(s,    i, n, c, c2, t, j, w, q, k, rest) {
  code = ""; voll = ""; n = length(s); vor = " "
  for (i = 1; i <= n; i++) {
    c = substr(s, i, 1); c2 = substr(s, i + 1, 1); t = typ[tiefe]
    if (t == "S") {
      if (c == "\047") { tiefe--; code = code c }
      voll = voll c; vor = c; continue
    }
    if (t == "E") {
      if (c == "\\") { voll = voll c c2; i++; continue }
      if (c == "\047") { tiefe--; code = code c }
      voll = voll c; vor = c; continue
    }
    if (c == "\\") { code = code c c2; voll = voll c c2; i++; vor = "x"; continue }
    if (t == "D") {
      if (c == "$" && c2 == "(") { push("M"); code = code "$("; voll = voll "$("; i++; vor = "("; continue }
      if (c == "$" && c2 == "{") { push("B"); code = code "${"; voll = voll "${"; i++; vor = "{"; continue }
      if (c == "\"") { tiefe-- }
      code = code c; voll = voll c; vor = c; continue
    }
    # Code: C (oben), M $(…), A ((…)), B ${…}
    if (c == "#" && t != "B" && index(" \t;&|()", vor) > 0) break
    if (c == "\047") { push("S"); code = code c; voll = voll c; vor = c; continue }
    if (c == "$" && c2 == "\047") { push("E"); code = code "$\047"; voll = voll "$\047"; i++; vor = c2; continue }
    if (c == "\"") { push("D"); code = code c; voll = voll c; vor = c; continue }
    if (c == "$" && substr(s, i, 3) == "$((") { push("A"); code = code "$(("; voll = voll "$(("; i += 2; vor = "("; continue }
    if (c == "$" && c2 == "(") { push("M"); code = code "$("; voll = voll "$("; i++; vor = "("; continue }
    if (c == "$" && c2 == "{") { push("B"); code = code "${"; voll = voll "${"; i++; vor = "{"; continue }
    if (t != "A" && c == "(" && c2 == "(") { push("A"); code = code "(("; voll = voll "(("; i++; vor = "("; continue }
    if (t == "B" && c == "}") { tiefe--; code = code c; voll = voll c; vor = c; continue }
    if ((t == "M" || t == "A") && c == "(") { klammer[tiefe]++ }
    else if ((t == "M" || t == "A") && c == ")") {
      if (klammer[tiefe] > 0) klammer[tiefe]--
      else {
        tiefe--
        if (t == "A" && c2 == ")") { code = code c; voll = voll c; i++ }
      }
    }
    if (t != "A" && c == "<" && c2 == "<" && substr(s, i + 2, 1) != "<" && vor != "<") {
      # Heredoc: Begrenzer merken, Körper überspringen
      j = i + 2; tab = 0
      if (substr(s, j, 1) == "-") { tab = 1; j++ }
      while (substr(s, j, 1) == " " || substr(s, j, 1) == "\t") j++
      q = substr(s, j, 1); w = ""
      if (q == "\047" || q == "\"") {
        rest = substr(s, j + 1); k = index(rest, q)
        if (k > 0) { w = substr(rest, 1, k - 1); j = j + k + 1 }
      } else {
        if (q == "\\") j++
        rest = substr(s, j)
        if (match(rest, /^[A-Za-z0-9_]+/)) { w = substr(rest, 1, RLENGTH); j += RLENGTH }
      }
      if (w != "") {
        hd_wort[hd_n] = w; hd_tab[hd_n] = tab; hd_n++
        code = code substr(s, i, j - i); voll = voll substr(s, i, j - i)
        i = j - 1; vor = "x"; continue
      }
    }
    code = code c; voll = voll c; vor = c
  }
}
FNR == 1 { tiefe = 0; typ[0] = "C"; hd_n = 0; hd_i = 0; im_hd = 0 }
{
  roh = $0
  if (im_hd) {
    z = roh
    if (hd_tab[hd_i]) sub(/^\t+/, "", z)
    if (z == hd_wort[hd_i]) { hd_i++; if (hd_i >= hd_n) { im_hd = 0; hd_n = 0; hd_i = 0 } }
    next
  }
  lex(roh)
  if (hd_n > 0) { im_hd = 1; hd_i = 0 }
  if (roh ~ /#[ \t]*pruefe:frei/) {
    if (roh !~ /#[ \t]*pruefe:frei[ \t]+[^ \t]/) fehl("pruefe:frei ohne Grund")
    next
  }
  W = "(^|[^A-Za-z0-9_.-])"
  # Bash 4 und neuer (Liste der verbotenen Muster)
  if (code ~ W "(mapfile|readarray)([^A-Za-z0-9_-]|$)") fehl("mapfile/readarray (bash 4)") # pruefe:frei Musterliste
  if (code ~ W "coproc([^A-Za-z0-9_-]|$)") fehl("coproc (bash 4)") # pruefe:frei Musterliste
  if (code ~ W "(declare|local|typeset)([ \t]+-[A-Za-z]+)*[ \t]+-[A-Za-z]*A[A-Za-z]*([ \t]|$)") fehl("assoziatives Array declare/local/typeset -A (bash 4)") # pruefe:frei Musterliste
  if (code ~ W "(declare|local|typeset)([ \t]+-[A-Za-z]+)*[ \t]+-[A-Za-z]*n[A-Za-z]*([ \t]|$)") fehl("Namensreferenz declare/local -n (bash 4.3)") # pruefe:frei Musterliste
  if (code ~ /\$\{[#!]?[A-Za-z_][A-Za-z0-9_]*(\[[^]]*\])?(,|\^)/) fehl("Groß/Klein-Umwandlung ${x,,} ${x^^} ${x,} ${x^} (bash 4)") # pruefe:frei Musterliste
  if (code ~ /\|&/) fehl("|& (bash 4)") # pruefe:frei Musterliste
  if (code ~ /&>>/) fehl("&>> (bash 4)") # pruefe:frei Musterliste
  if (code ~ /;;?&([ \t]|$)/) fehl(";& oder ;;& in case (bash 4)") # pruefe:frei Musterliste
  if (code ~ /\$\{[A-Za-z_][A-Za-z0-9_]*\[[ \t]*-[0-9]/) fehl("negativer Array-Index ${a[-1]} (bash 4.3)") # pruefe:frei Musterliste
  if (code ~ /\$\{[A-Za-z_][A-Za-z0-9_]*\[[@*]\]:[ \t]*\(?[ \t]*-/) fehl("Array-Slice mit negativem Versatz ${a[@]: -1} (bash 4)") # pruefe:frei Musterliste
  if (code ~ /\$\{[A-Za-z_@*][A-Za-z0-9_]*(\[[^]]*\])?:[^:}]*:[ \t]*\(?[ \t]*-[0-9]/) fehl("negative Länge ${x:0:-1} (bash 4.2)") # pruefe:frei Musterliste
  if (code ~ W "wait[ \t]+-[A-Za-z]*n") fehl("wait -n (bash 4.3)") # pruefe:frei Musterliste
  if (code ~ /EPOCH(SECONDS|REALTIME)/) fehl("$EPOCHSECONDS/$EPOCHREALTIME (bash 5)") # pruefe:frei Musterliste
  if (voll ~ /printf.*%\([^)]*\)T/) fehl("printf %(…)T (bash 4.2)") # pruefe:frei Musterliste
  # Nur GNU
  if (code ~ W "date([ \t]+-[A-Za-z]+)*[ \t]+(-[A-Za-z]*d([ \t=]|$)|--date)") fehl("date -d (nur GNU)") # pruefe:frei Musterliste
  if (code ~ W "readlink([ \t]+-[A-Za-z]+)*[ \t]+-[A-Za-z]*f") fehl("readlink -f (nur GNU)") # pruefe:frei Musterliste
  if (code ~ W "grep([ \t]+-[A-Za-z]+)*[ \t]+(-[A-Za-z]*P|--perl-regexp)") fehl("grep -P (nur GNU)") # pruefe:frei Musterliste
  if (voll ~ W "sed([ \t]+-[A-Za-z]+)*[ \t]+--in-place") fehl("sed --in-place (nur GNU)") # pruefe:frei Musterliste
  if (match(voll, W "sed([ \t]+-[A-Za-z]+)*[ \t]+-[A-Za-z]*i([ \t]|$)")) { # pruefe:frei Musterliste
    rest = substr(voll, RSTART + RLENGTH); sub(/^[ \t]+/, "", rest)
    if (rest !~ /^(\047\047|"")/) fehl("sed -i ohne Suffix-Argument (BSD braucht -i \047\047 oder -i.bak)") # pruefe:frei Musterliste
  }
}
'
while IFS= read -r f; do
  awk "$awk_bash32" "$f" >>"$befunde"
done <"$tmp/sh"
abschnitt "b) Bash 3.2 und BSD"

# c) Tests -------------------------------------------------------------------------------------
anzahl_tests=0
for t in skills/*/test-*.sh; do
  [[ -f $t ]] || continue
  anzahl_tests=$((anzahl_tests + 1))
  rc=0
  # Tests mit der Locale des Aufrufers, nicht mit C
  if [[ -n $alte_locale ]]; then
    LC_ALL=$alte_locale bash "$t" >"$tmp/test" 2>&1 </dev/null || rc=$?
  else
    env -u LC_ALL bash "$t" >"$tmp/test" 2>&1 </dev/null || rc=$?
  fi
  if [[ $rc != 0 ]]; then
    echo "FEHL $t:1 Test rot (Exit $rc)" >>"$befunde"
    grep -E '^(FEHL|not ok)' "$tmp/test" | head -n 5 | sed 's/^/       | /' >>"$befunde"
  fi
done
abschnitt "c) Tests ($anzahl_tests Dateien)"

# d) Verweise ----------------------------------------------------------------------------------
grep -E '^(skills/.*|arbeitsweise[^/]*|spickzettel[^/]*|README)\.md$' "$tmp/md" >"$tmp/quellen"
# shellcheck disable=SC2016
awk_verweise='
function trim(s) { gsub(/[ \t]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s); return s }
function verz(f) { if (f ~ /\//) { sub(/\/[^\/]*$/, "", f); return f } return "." }
function basis(f) { sub(/^.*\//, "", f); return f }
function zielname(n) { n = trim(n); sub(/[:.,]$/, "", n); return n }
function ziel(x, cur,    d, k) {
  x = trim(x)
  if (x == "lokal.md" && ("lokal.beispiel.md" in gibt)) return "lokal.beispiel.md"
  if (x ~ /\.md$/) {
    d = verz(cur)
    if ((d "/" x) in gibt) return d "/" x
    if (d == "." && (x in gibt)) return x
    if (x in gibt) return x
    k = basis(x)
    if (basiszahl[k] == 1) return basisdatei[k]
    return ""
  }
  if (("skills/" x "/SKILL.md") in gibt) return "skills/" x "/SKILL.md"
  return ""
}
function kopf_merken(f, t,    u) {
  t = trim(t); kopf[f, t] = 1
  u = t; gsub(/`/, "", u); kopf[f, u] = 1
  if (match(t, /^[0-9]+[.)] /)) { u = substr(t, RLENGTH + 1); kopf[f, u] = 1; t = u }
  u = t; if (sub(/ \([^)]*\)$/, "", u)) kopf[f, u] = 1
}
function fehl(f, z, was) { printf "FEHL %s:%d %s\n", f, z, was }
# Phase 1: Überschriften, Nummern, fette Marken am Zeilenanfang, nummerierte Punkte je Abschnitt
phase == 1 && FNR == 1 { zaun = 0; sek = 0; gibt[FILENAME] = 1; k = basis(FILENAME); basiszahl[k]++; basisdatei[k] = FILENAME }
phase == 1 {
  if ($0 ~ /^[ \t]*```/) { zaun = !zaun; next }
  if (zaun) next
  if (match($0, /^#+[ \t]+/)) {
    sek++; t = substr($0, RLENGTH + 1); kopf_merken(FILENAME, t)
    if (match(t, /^[0-9]+[.)]/)) { nummer[FILENAME, substr(t, 1, RLENGTH - 1) + 0] = 1; hatnum[FILENAME] = 1 }
    next
  }
  if (match($0, /^[ \t]*([-*][ \t]+|[0-9]+\.[ \t]+)?\*\*[^*]+\*\*/)) {
    t = substr($0, RSTART, RLENGTH); sub(/^[^*]*\*\*/, "", t); sub(/\*\*$/, "", t)
    marke[FILENAME, zielname(t)] = 1
  }
  if (match($0, /^[ \t]*[0-9]+\.[ \t]/)) { t = substr($0, RSTART, RLENGTH); gsub(/[^0-9]/, "", t); punkt[FILENAME, sek, t + 0] = 1 }
  next
}
# Phase 2: Quellen zeilenweise; Fenster aus Vorzeile, Zeile und Folgezeile, damit umbrochene
# Verweise zählen. Ein Verweis gehört zur Zeile, in der sein Schlüsselwort steht.
function pruefe_zeile(f, z, s, vorz, folg, zsek,    W, a, b, p, m, txt, kw, x, y, T, rest, n, vorher, cur) {
  W = vorz " " s " " folg
  a = length(vorz) + 2; b = a + length(s) - 1
  if (s == "") return
  # 1. „`datei`, **X**“ und „Abschnitt **X**“ (mit Datei davor), samt Liste „, **Y** bzw. **Z**“
  p = 1
  while (match(substr(W, p), /(`[^`]+`(,|[ ]\()[ ]*)?(Abschnitt|section)[ ]+\*\*[^*]+\*\*/)) {
    m = p + RSTART - 1; txt = substr(W, m, RLENGTH); p = m + RLENGTH
    kw = m + match(txt, /(Abschnitt|section)/) - 1
    if (kw < a || kw > b) continue
    T = f
    if (substr(txt, 1, 1) == "`") { x = substr(txt, 2); x = substr(x, 1, index(x, "`") - 1); T = ziel(x, f); if (T == "") continue }
    y = txt; sub(/^.*(Abschnitt|section)[ ]+\*\*/, "", y); sub(/\*\*$/, "", y)
    pruefe_kopf(f, z, T, zielname(y), "Abschnitt")
    rest = substr(W, p)
    while (match(rest, /^(,|[ ]und|[ ]bzw\.|[ ]oder|[ ]and|[ ]or)[ ]+\*\*[^*]+\*\*/)) {
      y = substr(rest, 1, RLENGTH); sub(/^[^*]*\*\*/, "", y); sub(/\*\*$/, "", y)
      pruefe_kopf(f, z, T, zielname(y), "Abschnitt")
      p += RLENGTH; rest = substr(rest, RLENGTH + 1)
    }
  }
  # 2. „`datei`, **X**“ ohne das Wort Abschnitt
  p = 1
  while (match(substr(W, p), /`[^`]+`,[ ]+\*\*[^*]+\*\*/)) {
    m = p + RSTART - 1; txt = substr(W, m, RLENGTH); p = m + RLENGTH
    kw = m + index(txt, "**") - 1
    if (kw < a || kw > b) continue
    x = substr(txt, 2); x = substr(x, 1, index(x, "`") - 1); T = ziel(x, f); if (T == "") continue
    y = substr(txt, index(txt, "**") + 2); sub(/\*\*$/, "", y)
    pruefe_kopf(f, z, T, zielname(y), "")
  }
  # 3. „**X** (`datei`)“
  p = 1
  while (match(substr(W, p), /\*\*[^*]+\*\*[ ]\(`[^`]+`\)/)) {
    m = p + RSTART - 1; txt = substr(W, m, RLENGTH); p = m + RLENGTH
    if (m < a || m > b) continue
    x = substr(txt, index(txt, "(`") + 2); sub(/`\)$/, "", x); T = ziel(x, f); if (T == "") continue
    y = substr(txt, 3); y = substr(y, 1, index(y, "**") - 1)
    pruefe_kopf(f, z, T, zielname(y), "")
  }
  # 4. „`datei`, Abschnitt „X““ bzw. "X": nur mit Datei davor
  p = 1
  while (match(substr(W, p), /`[^`]+`(,|[ ]\()[ ]*(Abschnitt|section)[ ]+(„|")/)) {
    m = p + RSTART - 1; txt = substr(W, m, RLENGTH); p = m + RLENGTH
    kw = m + match(txt, /(Abschnitt|section)/) - 1
    if (kw < a || kw > b) continue
    x = substr(txt, 2); x = substr(x, 1, index(x, "`") - 1); T = ziel(x, f); if (T == "") continue
    rest = substr(W, p)
    n = (txt ~ /"$/) ? index(rest, "\"") : index(rest, "“")
    if (n < 2 || n > 80) continue
    pruefe_kopf(f, z, T, zielname(substr(rest, 1, n - 1)), "Abschnitt")
  }
  # 5. „Schritt <n>“ bzw. „Abschnitt <n>“, optional mit `datei` davor
  p = 1
  while (match(substr(W, p), /(`[^`]+`,?[ ]+)?(Schritt|step|Abschnitt|section)[ ]+[0-9]+/)) {
    m = p + RSTART - 1; txt = substr(W, m, RLENGTH); p = m + RLENGTH
    kw = m + match(txt, /(Schritt|step|Abschnitt|section)/) - 1
    if (kw < a || kw > b) continue
    vorher = substr(W, m - 1, 1)
    if (substr(txt, 1, 1) != "`" && vorher ~ /[A-Za-z]/) continue
    # „**X** Schritt 2“ und „**X** (`datei`) Schritt 2“: Punkt im benannten Abschnitt X (nicht
    # geprüft); eine Marke „**X:**“ davor ist dagegen kein Abschnittsname.
    if (substr(txt, 1, 1) != "`") {
      vorher = substr(W, 1, m - 1)
      if (vorher ~ /\*\*[^*]*[^*:]\*\*[ ]*$/ || vorher ~ /\(`[^`]+`\)[ ]*$/) continue
    }
    T = f
    if (substr(txt, 1, 1) == "`") { x = substr(txt, 2); x = substr(x, 1, index(x, "`") - 1); T = ziel(x, f); if (T == "") T = f }
    if (!(T in hatnum)) continue
    n = txt; sub(/^.*[ ]/, "", n); n = n + 0
    geprueft++
    if (laut) printf "VERWEIS %s:%d Schritt %d -> %s\n", f, z, n, T
    if ((T, n) in nummer) continue
    if (T == f && ((f, zsek, n) in punkt)) continue
    fehl(f, z, "Verweis „" substr(txt, kw - m + 1) "“: " T " hat keine Überschrift „" n ".“")
  }
}
function pruefe_kopf(f, z, T, y, nur_kopf) {
  geprueft++
  if (laut) printf "VERWEIS %s:%d %s -> %s\n", f, z, y, T
  if ((T, y) in kopf) return
  if (nur_kopf == "" && ((T, y) in marke)) return
  fehl(f, z, "Verweis auf „" y "“: keine Überschrift" (nur_kopf == "" ? " oder fette Marke" : "") " in " T)
}
phase == 2 && FNR == 1 {
  if (vf != "") pruefe_zeile(vf, vz, vs, vvor, "", vsek)
  vf = ""; vs = ""; zaun = 0; sek = 0
}
phase == 2 {
  s = $0
  if (s ~ /^[ \t]*```/) { zaun = !zaun; s = "" } else if (zaun) s = ""
  if (s ~ /^#+[ \t]/) sek++
  t = s; sub(/^[ \t]+/, "", t)
  if (vf != "") pruefe_zeile(vf, vz, vs, vvor, t, vsek)
  vvor = vs; vf = FILENAME; vz = FNR; vs = t; vsek = sek
}
END { if (vf != "") pruefe_zeile(vf, vz, vs, vvor, "", vsek); print "ANZAHL " (geprueft + 0) }
'
# shellcheck disable=SC2046
awk -v laut="${PRUEFE_LAUT:-0}" "$awk_verweise" phase=1 $(cat "$tmp/md") phase=2 $(cat "$tmp/quellen") >"$tmp/d"
grep '^FEHL' "$tmp/d" >>"$befunde"
[[ ${PRUEFE_LAUT:-0} == 1 ]] && grep '^VERWEIS' "$tmp/d" >&2
abschnitt "d) Verweise ($(wc -l <"$tmp/quellen" | tr -d ' ') Dateien, $(sed -n 's/^ANZAHL //p' "$tmp/d") Verweise)"

# e) Feste Wörter ------------------------------------------------------------------------------
# shellcheck disable=SC2016
awk_woerter='
function trim(s) { gsub(/[ \t]+/, " ", s); sub(/^ /, "", s); sub(/ $/, "", s); return s }
function esc(s,    i, c, o) {
  o = ""
  for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (index("\\^$.[]|()*+?{}", c)) o = o "\\"; o = o c }
  return o
}
function muster(a,    re) {
  re = ""
  while (match(a, /<[^>]*>/)) { re = re esc(substr(a, 1, RSTART - 1)) "(<[^>]*>|[^ ]+)"; a = substr(a, RSTART + RLENGTH) }
  return "^(/?[a-z-]+ )?" re esc(a)
}
FNR == 1 { frontmatter = 0 }
# Phase 1: Code-Spannen der Spickzettel
phase == 1 {
  s = $0
  while ((i = index(s, "`")) > 0) {
    s = substr(s, i + 1); j = index(s, "`"); if (j == 0) break
    span[FILENAME, ++spans[FILENAME]] = substr(s, 1, j - 1); s = substr(s, j + 1)
  }
  next
}
# Phase 2: argument-hint im Frontmatter der Skills
phase == 2 && FNR == 1 && $0 == "---" { frontmatter = 1; next }
phase == 2 && frontmatter && $0 == "---" { frontmatter = 0; next }
phase == 2 && frontmatter && /^argument-hint:/ {
  h = $0; sub(/^argument-hint:[ \t]*/, "", h); sub(/^"/, "", h); sub(/"[ \t]*$/, "", h)
  if ((k = index(h, "oder:")) > 0) h = substr(h, k + 5)
  else if (h ~ /^optional:/) sub(/^optional:/, "", h)
  gsub(/\([^)]*\)/, "", h)
  n = split(h, alt, "|")
  for (i = 1; i <= n; i++) {
    a = trim(alt[i])
    if (a == "" || substr(a, 1, 1) == "<" || a ~ /^…/) continue
    re = muster(a)
    for (d = 1; d <= nz; d++) {
      gefunden = 0
      for (j = 1; j <= spans[zettel[d]]; j++) {
        sp = trim(span[zettel[d], j])
        if (sp ~ (re "$") || sp ~ (re "[^A-Za-z0-9]")) { gefunden = 1; break }
      }
      if (!gefunden) printf "FEHL %s:%d festes Wort „%s“ fehlt in %s\n", FILENAME, FNR, a, zettel[d]
    }
  }
}
'
zettel=$(ls spickzettel*.md 2>/dev/null | tr '\n' ' ')
# shellcheck disable=SC2086
awk -v zettelliste="$zettel" "BEGIN { nz = split(zettelliste, zettel, \" \") } $awk_woerter" \
  phase=1 $zettel phase=2 skills/leitstelle/SKILL.md skills/leitstelle-einrichten/SKILL.md >>"$befunde"
abschnitt "e) Feste Wörter (argument-hint gegen ${zettel% })"

# f) Zwillinge ---------------------------------------------------------------------------------
# shellcheck disable=SC2016
awk_zwilling='
FNR == 1 { d++; zaun = 0; n[d] = 0 }
/^[ \t]*```/ { zaun = !zaun; next }
zaun { next }
/^#+[ \t]/ {
  match($0, /^#+/); k = ++n[d]
  ebene[d, k] = RLENGTH; zeile[d, k] = FNR; text[d, k] = $0; datei[d] = FILENAME
}
END {
  m = (n[1] > n[2]) ? n[1] : n[2]
  for (k = 1; k <= m; k++) {
    if (ebene[1, k] != ebene[2, k]) {
      z = (k <= n[2]) ? zeile[2, k] : 1
      a = (k <= n[1]) ? "„" text[1, k] "“ (Zeile " zeile[1, k] ")" : "nichts mehr"
      b = (k <= n[2]) ? "„" text[2, k] "“" : "nichts mehr"
      printf "FEHL %s:%d Gliederung weicht ab bei Überschrift %d: %s hat %s, %s hat %s (%d bzw. %d Überschriften)\n", datei[2], z, k, datei[1], a, datei[2], b, n[1], n[2]
      exit
    }
  }
}
'
for paar in arbeitsweise spickzettel; do
  if [[ -f $paar.md && -f ${paar}_en.md ]]; then
    awk "$awk_zwilling" "$paar.md" "${paar}_en.md" >>"$befunde"
  else
    echo "FEHL $paar.md:1 Zwilling fehlt (${paar}.md und ${paar}_en.md)" >>"$befunde"
  fi
done
abschnitt "f) Zwillinge (arbeitsweise, spickzettel)"

# g) Privates ----------------------------------------------------------------------------------
muster=${PRUEFE_PRIVAT:-}
if [[ -z $muster && -f $wurzel/pruefe-privat.txt ]]; then
  muster=$(grep -v -E '^[[:space:]]*(#|$)' "$wurzel/pruefe-privat.txt" | paste -s -d '|' -)
fi
if [[ -z $muster ]]; then
  echo "privat: übersprungen (kein Muster)"
else
  rc=0
  git grep --untracked -I -n -i -E -e "$muster" -- . ':(exclude)pruefe-privat.txt' >"$tmp/privat" 2>"$tmp/err" || rc=$?
  if [[ $rc -gt 1 ]]; then
    # Ohne die Meldung von git: sie kann das Muster enthalten.
    echo "FEHL pruefe.sh:1 git grep gescheitert (Muster ungültig oder kein Git-Repo)" >>"$befunde"
  fi
  # Nur Datei und Zeile ausgeben, nie den Treffer: die Ausgabe landet in Berichten.
  sed -n 's/^\([^:]*\):\([0-9][0-9]*\):.*$/FEHL \1:\2 privater Begriff (Muster aus pruefe-privat.txt bzw. PRUEFE_PRIVAT)/p' \
    "$tmp/privat" >>"$befunde"
  abschnitt "g) Privates"
fi

# Ausgabe --------------------------------------------------------------------------------------
cat "$befunde"
summe=$(zaehle)
if [[ $summe == 0 ]]; then
  if [[ -z $muster ]]; then
    echo "Summe: grün, keine Befunde (privat übersprungen)"
  else
    echo "Summe: grün, keine Befunde"
  fi
  exit 0
fi
echo "Summe: $summe Befund(e)"
exit 1
