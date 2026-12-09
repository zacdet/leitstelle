#!/usr/bin/env bash
# test-jev.sh: prüft jev.sh ohne Netz und ohne echten Schlüssel. Geprüft wird alles bis zum Senden:
# Aufruf und Eingabe, UTF-8 der Eingabe, Sperrliste (Kommentare, Groß/Klein, BOM, NBSP, unsichtbare
# Zeichen), Größe, Adresse, Trockenlauf, fehlender Schlüssel und die Tore von merge (mit Attrappen
# für gh und abnahme.sh neben einer Kopie von jev.sh). Antworten von Jev (Exit 0 mit Antwort, 4, 6,
# 8) brauchen eine Naht im Skript und werden hier nicht geprüft.
# Jeder Lauf hat HOME, Schlüsseldatei und Sperrliste im Temp-Ordner und eine Adresse, die nichts
# erreicht; die echten Dateien unter ~/.config werden nie gelesen.
# Aufruf: bash test-jev.sh   Exit 0, wenn alle Fälle stimmen, sonst 1.
set -uo pipefail

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
jev=$hier/jev.sh
fehler=0
bash_bin=$(command -v bash)

for werkzeug in jq curl python3; do
  command -v "$werkzeug" >/dev/null || { echo "FEHL $werkzeug fehlt, jev.sh braucht es"; exit 1; }
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home" "$tmp/tmpdir"
liste=$tmp/sperrliste
schluessel=$tmp/jev.env # gibt es nur in den Fällen, die sie anlegen
pfad=$PATH

# Ein Lauf: $1 erwarteter Exit, $2 Datei für stdin, Rest Argumente für jev.sh. Umgebung über
# die Variablen trocken, max, url, pfad, skript; Ausgaben in $tmp/aus und $tmp/err.
trocken=1 max=32000 url=https://127.0.0.1:1 skript=$jev
lauf() {
  local soll=$1 ein=$2 rc=0
  shift 2
  env -u TYPESAFE_API_KEY -u JEV_MODELL HOME="$tmp/home" TMPDIR="$tmp/tmpdir" PATH="$pfad" \
    JEV_ENV="$schluessel" JEV_SPERRLISTE="$liste" JEV_TROCKEN="$trocken" JEV_MAX_BYTES="$max" \
    TYPESAFE_BASE_URL="$url" "$bash_bin" "$skript" "$@" <"$ein" >"$tmp/aus" 2>"$tmp/err" || rc=$?
  echo "$rc"
}

# $1 Name, $2 erwarteter Exit, $3 Text, der in stderr stehen muss (leer: egal), $4 stdin, Rest Argumente
fall() {
  local name=$1 soll=$2 muster=$3 ein=$4 ist
  shift 4
  ist=$(lauf "$soll" "$ein" "$@")
  if [[ $ist != "$soll" ]]; then
    echo "FEHL $name → Exit $ist (erwartet $soll): $(head -c 200 "$tmp/err")"
    fehler=1
  elif [[ -n $muster ]] && ! grep -qF -- "$muster" "$tmp/err"; then
    echo "FEHL $name → Exit $ist, aber stderr ohne „$muster“: $(head -c 200 "$tmp/err")"
    fehler=1
  else
    echo "ok   $name → Exit $ist"
  fi
}

# $1 Name, $2 jq-Ausdruck, der für $tmp/aus true ergeben muss
json() {
  if jq -e "$2" "$tmp/aus" >/dev/null 2>&1; then
    echo "ok   $1"
  else
    echo "FEHL $1: $(head -c 300 "$tmp/aus")"
    fehler=1
  fi
}

# Sperrliste schreiben: printf-Format, Oktal-Escapes für besondere Bytes (bash 3.2 kennt kein \u).
sperrliste() { printf "$1" >"$liste"; }
# Eingabe für frage: $1 Datei, $2 printf-Format des ganzen Textes.
eingabe() { printf "$2" >"$1"; }

leer=$tmp/leer
: >"$leer"
sauber=$tmp/sauber
eingabe "$sauber" 'Frage: Soll die Liste nach Datum sortiert werden?\n---\nDie Liste zeigt offene Aufgaben.\nZweite Zeile.\n'

echo "# Aufruf (Exit 2)"
sperrliste 'beispielkunde\n'
fall "ohne Argumente" 2 "" "$leer"
fall "unbekannter Befehl" 2 "" "$leer" fragen noul
fall "frage ohne Art" 2 "" "$leer" frage
fall "frage mit falscher Art" 2 "" "$leer" frage ja
fall "frage mit Argument zu viel" 2 "" "$sauber" frage noul extra
eingabe "$tmp/e" 'Frage: Gut?\nZustand ohne Trennzeile\n'
fall "Eingabe ohne Trennzeile" 2 "ohne Trennzeile" "$tmp/e" frage noul
eingabe "$tmp/e" 'Gut?\n---\nZustand\n'
fall "Eingabe ohne Zeile Frage:" 2 "Frage:" "$tmp/e" frage noul
eingabe "$tmp/e" 'Frage: Gut?\n---\n  \n\t\n'
fall "Zustand nur Leerraum" 2 "Zustand nach --- fehlt" "$tmp/e" frage noul
eingabe "$tmp/e" 'Frage: Welche?\nOption eins: die erste\n---\nZustand\n'
fall "choice mit einer Option" 2 "mindestens zwei" "$tmp/e" frage choice
fall "merge mit drei Argumenten" 2 "" "$leer" merge eigentuemer/repo 7
fall "merge mit fünf Argumenten" 2 "" "$leer" merge eigentuemer/repo 7 0.9 x
fall "merge ab 1.5" 2 "zwischen 0 und 1" "$leer" merge eigentuemer/repo 7 1.5
fall "merge ab mit Komma" 2 "zwischen 0 und 1" "$leer" merge eigentuemer/repo 7 0,9
fall "merge ab negativ" 2 "zwischen 0 und 1" "$leer" merge eigentuemer/repo 7 -0.1
fall "merge ab Text" 2 "zwischen 0 und 1" "$leer" merge eigentuemer/repo 7 hoch
fall "merge ab leer" 2 "zwischen 0 und 1" "$leer" merge eigentuemer/repo 7 ""

echo "# Fehlende Werkzeuge (Exit 2)"
# PATH nur mit dem, was jev.sh braucht, je einmal ohne jq und ohne gh.
werkzeuge="bash env dirname mktemp rm sed awk grep tr cat head tail wc jq curl python3"
for ohne in jq gh; do
  mkdir -p "$tmp/bin-ohne-$ohne"
  for w in $werkzeuge; do
    [[ $w == "$ohne" ]] && continue
    ln -s "$(command -v "$w")" "$tmp/bin-ohne-$ohne/$w"
  done
done
pfad=$tmp/bin-ohne-jq
fall "ohne jq" 2 "jq fehlt" "$sauber" frage noul
pfad=$tmp/bin-ohne-gh
fall "merge ohne gh" 2 "gh fehlt" "$leer" merge eigentuemer/repo 7 0.9
pfad=$PATH

echo "# Trockenlauf (Exit 0, sendet nichts)"
sperrliste '# Kommentarzeile\n\n   \nbeispielkunde\n'
fall "noul sauber" 0 "" "$sauber" frage noul
json "noul: Modell, Zustand, Frage" '.model == "jev-latest"
  and .state == "Die Liste zeigt offene Aufgaben.\nZweite Zeile.\n"
  and .questions.antwort.type == "noul"
  and .questions.antwort.instructions == "Soll die Liste nach Datum sortiert werden?"
  and (keys | sort) == ["model", "questions", "state"]'
eingabe "$tmp/e" 'Frage: Welche Reihenfolge?\nOption datum: nach Datum\nOption name: nach Name, dann Datum\n---\nZustand\n--- \nauch das gehört zum Zustand\n'
fall "choice sauber" 0 "" "$tmp/e" frage choice
json "choice: zwei Kriterien, Zustand ab der ersten Trennzeile" '.questions.antwort.type == "choice"
  and .questions.antwort.criteria == {"datum": "nach Datum", "name": "nach Name, dann Datum"}
  and .state == "Zustand\n--- \nauch das gehört zum Zustand\n"'
eingabe "$tmp/e" 'Frage: Welche Reihenfolge?\nOption a: nach Datum\nOption b: nach Name\nOption c: nach Größe\nOption d: unsortiert\n---\nZustand\n'
fall "choice mit vier Optionen a bis d" 0 "" "$tmp/e" frage choice
json "choice: vier Kriterien unter ihren Buchstaben" '.questions.antwort.criteria
  == {"a": "nach Datum", "b": "nach Name", "c": "nach Größe", "d": "unsortiert"}'
printf 'TYPESAFE_API_KEY=test-geheim-123\n' >"$schluessel"
fall "Trockenlauf mit Schlüsseldatei" 0 "" "$sauber" frage noul
if grep -qF test-geheim-123 "$tmp/aus" "$tmp/err"; then
  echo "FEHL Schlüssel steht in der Ausgabe"
  fehler=1
else
  echo "ok   Schlüssel steht nicht in der Ausgabe"
fi
rm -f "$schluessel"
if [[ -z $(ls -A "$tmp/tmpdir") ]]; then
  echo "ok   Temp-Ordner von jev.sh aufgeräumt"
else
  echo "FEHL Temp-Ordner von jev.sh bleibt liegen: $(ls -A "$tmp/tmpdir" | head -n 3)"
  fehler=1
fi

echo "# Sperrliste: fehlt, leer, kaputt (Exit 3, auch im Trockenlauf)"
rm -f "$liste"
fall "Sperrliste fehlt" 3 "Sperrliste fehlt" "$sauber" frage noul
sperrliste ''
fall "Sperrliste leere Datei" 3 "Sperrliste leer" "$sauber" frage noul
sperrliste '# nur Kommentar\n\n  # eingerückt\n\t\n'
fall "Sperrliste nur Kommentare und Leerzeilen" 3 "Sperrliste leer" "$sauber" frage noul
sperrliste '\357\273\277# BOM, dann nur Kommentar\n'
fall "Sperrliste nur BOM und Kommentar" 3 "Sperrliste leer" "$sauber" frage noul
sperrliste 'beispielkunde\nkaputt\377\n'
fall "Sperrliste kein UTF-8" 3 "kein gültiges UTF-8" "$sauber" frage noul

echo "# Eingabe kein gültiges UTF-8 (Exit 3, auch im Trockenlauf, nichts gezeigt)"
# jq ersetzte ungültige Bytes still durch U+FFFD; ein Byte mitten im Eintrag kam so an der
# Sperrliste vorbei. Geprüft wird jetzt die rohe Eingabe, bevor jq, sed oder awk sie lesen.
sperrliste 'beispielkunde\n'
kaputt() { # $1 Name, $2 printf-Format der Eingabe, $3 Art (Standard noul)
  eingabe "$tmp/e" "$2"
  fall "$1" 3 "Eingabe kein gültiges UTF-8" "$tmp/e" frage "${3:-noul}"
  if [[ -s $tmp/aus ]]; then
    echo "FEHL $1: Ausgabe nicht leer: $(head -c 200 "$tmp/aus")"
    fehler=1
  fi
}
kaputt "Eintrag mit ungültigem Byte im Wort" 'Frage: Gut?\n---\nBeispiel\377kunde\n'
kaputt "ungültiges Byte im Zustand" 'Frage: Gut?\n---\nkaputt \377 hier\n'
kaputt "ungültiges Byte in der Frage" 'Frage: Gut\377?\n---\nZustand\n'
kaputt "ungültiges Byte im Optionsnamen" 'Frage: Welche?\nOption ei\377ns: erste\nOption zwei: zweite\n---\nZustand\n' choice
kaputt "ungültiges Byte in der Optionsbeschreibung" 'Frage: Welche?\nOption eins: er\377ste\nOption zwei: zweite\n---\nZustand\n' choice
kaputt "überlange Kodierung" 'Frage: Gut?\n---\nBeispiel\300\257kunde\n'
kaputt "kodierte Surrogate" 'Frage: Gut?\n---\nBeispiel\355\240\200kunde\n'
kaputt "abgeschnittene Folge am Ende" 'Frage: Gut?\n---\nZustand \303'
trocken=0
kaputt "ungültiges Byte ohne Trockenlauf, vor dem Schlüssel" 'Frage: Gut?\n---\nBeispiel\377kunde\n'
trocken=1

echo "# Sperrliste: Treffer (Exit 3, auch im Trockenlauf)"
sperrliste '# Kunden\nBeispielkunde   # Kommentar nach Leerraum\nMuster Firma\nabc#def\n\nZett\n'
treffer() { # $1 Name, $2 printf-Format der Eingabe, $3 Art (Standard noul)
  eingabe "$tmp/e" "$2"
  fall "$1" 3 "Eintrag der Sperrliste im Text" "$tmp/e" frage "${3:-noul}"
}
sauber_fall() { # $1 Name, $2 printf-Format der Eingabe
  eingabe "$tmp/e" "$2"
  fall "$1" 0 "" "$tmp/e" frage noul
}
treffer "Eintrag im Zustand" 'Frage: Gut?\n---\nAuftrag von Beispielkunde\n'
treffer "Eintrag in der Frage" 'Frage: Passt das für Beispielkunde?\n---\nZustand\n'
treffer "Groß/Klein egal" 'Frage: Gut?\n---\nBEISPIELKUNDE und beispielKUNDE\n'
treffer "Eintrag als Wortteil" 'Frage: Gut?\n---\nDas Beispielkundenportal ist neu\n'
treffer "Leerraum: Zeilenumbruch im Eintrag" 'Frage: Gut?\n---\nMuster\nFirma\n'
treffer "Leerraum: Tab und mehrere Leerzeichen" 'Frage: Gut?\n---\nMuster\t  Firma\n'
treffer "Leerraum: NBSP im Eintrag" 'Frage: Gut?\n---\nMuster\302\240Firma\n'
treffer "unsichtbar: Nullbreite im Wort" 'Frage: Gut?\n---\nBeispiel\342\200\213kunde\n'
treffer "unsichtbar: weiches Trennzeichen im Wort" 'Frage: Gut?\n---\nBeispiel\302\255kunde\n'
treffer "unsichtbar: Wortverbinder im Wort" 'Frage: Gut?\n---\nBeispiel\342\201\240kunde\n'
treffer "unsichtbar: BOM im Text" 'Frage: Gut?\n---\n\357\273\277Beispielkunde\n'
treffer "Vollbreite Buchstaben (NFKC)" 'Frage: Gut?\n---\n\357\274\272\357\275\205\357\275\224\357\275\224\n'
treffer "# mitten im Wort ist kein Kommentar" 'Frage: Gut?\n---\nabc#def\n'
treffer "Eintrag als Optionsname (Schlüssel)" 'Frage: Welche?\nOption zett: erste\nOption andere: zweite\n---\nZustand\n' choice
treffer "Eintrag in der Optionsbeschreibung" 'Frage: Welche?\nOption eins: für Beispielkunde\nOption zwei: zweite\n---\nZustand\n' choice
sauber_fall "Kommentar nach Leerraum ist kein Eintrag" 'Frage: Gut?\n---\nNur ein Kommentar hier\n'
sauber_fall "abc allein trifft abc#def nicht" 'Frage: Gut?\n---\nabc und def\n'

sperrliste '\357\273\277Beispielkunde\n'
treffer "BOM am Anfang der Sperrliste" 'Frage: Gut?\n---\nbeispielkunde\n'
sperrliste 'Beispiel\342\200\213kunde\n'
treffer "unsichtbares Zeichen in der Sperrliste" 'Frage: Gut?\n---\nbeispielkunde\n'
sperrliste 'Muster\302\240\302\240Firma\n'
treffer "NBSP in der Sperrliste" 'Frage: Gut?\n---\nmuster firma\n'
# Heutiges Verhalten: NFKD trennt Umlaute in Grundbuchstabe und Kombinationszeichen, die Zeichen
# fallen weg. „Müller“ und „Muller“ sind also derselbe Eintrag (strenger, nicht lockerer).
sperrliste 'M\303\274ller\n'
treffer "Umlaut in der Liste trifft Grundbuchstaben (heutiges Verhalten)" 'Frage: Gut?\n---\nMuller\n'
sperrliste 'Muller\n'
treffer "Grundbuchstabe in der Liste trifft Umlaut (heutiges Verhalten)" 'Frage: Gut?\n---\nM\303\274ller\n'
sperrliste 'beispielkunde\n'
sauber_fall "anderer Text ohne Treffer" 'Frage: Gut?\n---\nBeispiel kunde getrennt\n'

echo "# Größe und Adresse (Exit 3, auch im Trockenlauf)"
max=50
fall "größer als JEV_MAX_BYTES" 3 "Grenze 50" "$sauber" frage noul
max=32000
url=http://127.0.0.1:1
fall "Adresse ohne https" 3 "ohne https" "$sauber" frage noul
url=https://127.0.0.1:1

echo "# Schlüssel (Exit 3 vor dem Senden)"
trocken=0
rm -f "$schluessel"
fall "kein Schlüssel, keine Datei" 3 "kein TYPESAFE_API_KEY" "$sauber" frage noul
printf '# nur ein Kommentar\nANDERER_KEY=x\n' >"$schluessel"
fall "Schlüsseldatei ohne TYPESAFE_API_KEY" 3 "kein TYPESAFE_API_KEY" "$sauber" frage noul
printf 'TYPESAFE_API_KEY=\n' >"$schluessel"
fall "Schlüsseldatei mit leerem Wert" 3 "kein TYPESAFE_API_KEY" "$sauber" frage noul
rm -f "$schluessel"
sperrliste 'beispielkunde\n'
treffer "Sperrliste vor dem Schlüssel geprüft" 'Frage: Gut?\n---\nbeispielkunde\n'
trocken=1

echo "# merge mit Attrappen für gh und abnahme.sh (Kopie von jev.sh)"
mkdir -p "$tmp/kopie" "$tmp/bin"
cp "$jev" "$tmp/kopie/jev.sh"
cat >"$tmp/kopie/abnahme.sh" <<'EOF'
#!/usr/bin/env bash
# Attrappe: gibt Stufe und Kopf aus den Variablen ATT_STUFE und ATT_KOPF_TOR aus.
[[ $1 == --offen ]] || { echo "Attrappe: --offen erwartet" >&2; exit 9; }
echo "# Merge-Signale (offen): $2, PR $3"
echo "## Stufe: $ATT_STUFE (Tor für „Merge mit Jev“: nur auto)"
echo "- Kopf #$3: $ATT_KOPF_TOR"
EOF
cat >"$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
# Attrappe für gh: Kopf, PR-Daten und Dateiliste aus Variablen ATT_*.
case "$1 $2" in
"pr view")
  case " $* " in
  *" --jq "*) echo "$ATT_KOPF" ;;
  *) jq -n -c --arg t "$ATT_TITEL" --arg k "$ATT_KOPF" --argjson n "$ATT_ANZAHL" \
       '{title: $t, headRefOid: $k, changedFiles: $n}' ;;
  esac
  ;;
"api "*) printf '%s\n' "$ATT_DATEIEN" ;;
*) echo "Attrappe gh: unerwartet $*" >&2; exit 9 ;;
esac
EOF
chmod +x "$tmp/kopie/abnahme.sh" "$tmp/bin/gh"
skript=$tmp/kopie/jev.sh
pfad=$tmp/bin:$PATH
kopf=1111111111111111111111111111111111111111
export ATT_STUFE=auto ATT_KOPF=$kopf ATT_KOPF_TOR=$kopf ATT_TITEL="Liste nach Datum sortieren" ATT_ANZAHL=2
export ATT_DATEIEN='{"filename":"apps/web/liste.ts","additions":3,"deletions":1}
{"filename":"apps/web/liste.test.ts","additions":10,"deletions":0}'

fall "merge Trockenlauf" 7 "Trockenlauf, nichts gefragt (kopf=$kopf)" "$leer" merge eigentuemer/repo 7 0.9
json "merge sendet nur Titel und Dateiliste" '.state == {"pr_titel": "Liste nach Datum sortieren",
    "dateien": ["apps/web/liste.ts +3 -1", "apps/web/liste.test.ts +10 -0"]}
  and (.questions | keys) == ["im_rahmen"] and .questions.im_rahmen.type == "noul"'
ATT_STUFE=kurz fall "merge Stufe kurz" 5 "Tor zu (Stufe kurz)" "$leer" merge eigentuemer/repo 7 0.9
ATT_STUFE=voll fall "merge Stufe voll" 5 "Tor zu (Stufe voll)" "$leer" merge eigentuemer/repo 7 1
ATT_STUFE="" fall "merge ohne Stufe" 5 "Stufe unbekannt" "$leer" merge eigentuemer/repo 7 0.9
ATT_KOPF_TOR=2222222222222222222222222222222222222222 \
  fall "merge Kopf des Tors anders" 5 "Kopf des PRs" "$leer" merge eigentuemer/repo 7 0.9
ATT_KOPF="" ATT_KOPF_TOR="" fall "merge ohne Kopf" 5 "Kopf des PRs" "$leer" merge eigentuemer/repo 7 0.9
ATT_ANZAHL=3 fall "merge Dateiliste unvollständig" 5 "Dateiliste unvollständig" "$leer" merge eigentuemer/repo 7 0.9
sperrliste 'beispielkunde\n'
ATT_TITEL="Export für Beispielkunde" \
  fall "merge Sperrliste im Titel" 3 "Eintrag der Sperrliste im Text" "$leer" merge eigentuemer/repo 7 0.9
ATT_DATEIEN='{"filename":"apps/web/beispielkunde/export.ts","additions":1,"deletions":0}
{"filename":"apps/web/liste.ts","additions":3,"deletions":1}' \
  fall "merge Sperrliste im Dateinamen" 3 "Eintrag der Sperrliste im Text" "$leer" merge eigentuemer/repo 7 0.9
trocken=0
fall "merge ohne Schlüssel" 3 "kein TYPESAFE_API_KEY" "$leer" merge eigentuemer/repo 7 0.9

exit $fehler
