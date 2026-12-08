#!/usr/bin/env bash
{ set +x; } 2>/dev/null # nie mit Trace laufen: der Schlüssel stünde sonst im Protokoll
# jev.sh: fragt Jev (TypeSafe System One) als Gegenstimme. Jev sieht nur, was dieses Skript sendet,
# und kennt kein Repo. Wann seine Zahl etwas bewirkt, regeln die Skills, nicht dieses Skript.
#
# Aufruf:
#   jev.sh frage noul|choice <<'EOF'      (Eingabe auf stdin, Heredoc mit Anführungszeichen)
#   Frage: <die Frage, eine Zeile>
#   Option <name>: <Beschreibung>         (nur choice, mindestens zwei Zeilen)
#   ---
#   <Zustand: worauf sich die Frage bezieht, beliebig viele Zeilen>
#   EOF
#   jev.sh merge <owner/repo> <PR> <ab>   (ab: Mindestwert 0–1, z. B. 0.9)
#
# merge: liest den Kopf-Commit des PRs, dann `abnahme.sh --offen`; nur bei Stufe auto und
# unverändertem Kopf geht eine Frage an Jev. Gesendet werden nur PR-Titel und Dateiliste mit
# Zeilenzahlen, nie PR-, Ticket- oder Spec-Text.
#
# Vor jedem Senden (fail-closed): bei frage die ganze Eingabe gültiges UTF-8 (geprüft, bevor jq,
# sed oder awk sie lesen; jq ersetzte ungültige Bytes still durch U+FFFD, und ein Eintrag mit einem
# solchen Byte darin käme an der Sperrliste vorbei), Sperrliste vorhanden, gültiges UTF-8 und nicht
# leer, kein Eintrag im Text (nach Unicode-Normalisierung NFKC, ohne Unterschied der Groß- und
# Kleinschreibung, auch als Wortteil, jeder Leerraum gleich), Größe unter JEV_MAX_BYTES, Adresse
# https. Braucht python3. Der Schlüssel erscheint nie in Argumenten oder Ausgaben.
#
# Umgebung (nur für Tests nötig; die Pfade sind fest):
#   JEV_ENV         Datei mit TYPESAFE_API_KEY=… (Standard ~/.config/leitstelle/jev.env);
#                   eine gesetzte Variable TYPESAFE_API_KEY geht vor
#   JEV_SPERRLISTE  ein Eintrag je Zeile, # beginnt einen Kommentar (Standard ~/.config/leitstelle/sperrliste)
#   JEV_MODELL      Standard jev-latest
#   JEV_MAX_BYTES   Standard 32000 (eigene Obergrenze, keine des Dienstes)
#   TYPESAFE_BASE_URL  Standard https://api.typesafe.ai
#   JEV_TROCKEN=1   zeigt, was gesendet würde, und sendet nichts (kein Schlüssel nötig)
#
# Ausgabe: JSON der Antworten auf stdout; bei merge danach die Zeile
#   „noul=<p> ab=<ab> ja|nein kopf=<sha>“.
# Exit: 0 Antwort (merge: Zeile „… ja …“ ausgegeben), 2 Aufruf, 3 nicht gesendet (Grund auf stderr),
#       4 Jev nicht erreicht (Netz, HTTP 429 oder 5xx; später erneut), 5 merge: Tor zu (Stufe nicht
#       auto, Kopf geändert, Dateiliste unvollständig), 6 merge: noul unter ab, 7 merge: Trockenlauf
#       (nichts gefragt, nie Zustimmung), 8 Antwort unbrauchbar (andere HTTP-Antwort oder kein
#       brauchbarer Wert; nicht wiederholen).
set -euo pipefail
umask 077

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
modell=${JEV_MODELL:-jev-latest}
max_bytes=${JEV_MAX_BYTES:-32000}
basis_url=${TYPESAFE_BASE_URL:-https://api.typesafe.ai}
sperrliste=${JEV_SPERRLISTE:-$HOME/.config/leitstelle/sperrliste}
schluessel_datei=${JEV_ENV:-$HOME/.config/leitstelle/jev.env}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

aufruf() {
  sed -n '6,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,3\}//' >&2
  exit 2
}
nicht_gesendet() { echo "Jev: nicht gesendet ($1)" >&2; exit 3; }

for werkzeug in jq curl; do
  command -v "$werkzeug" >/dev/null || { echo "$werkzeug fehlt" >&2; exit 2; }
done

utf8_pruefen() { # $1 Datei mit der rohen Eingabe: strikt gültiges UTF-8, sonst Ende mit 3
  command -v python3 >/dev/null || nicht_gesendet "python3 fehlt für die UTF-8-Prüfung der Eingabe"
  python3 -I -c 'import sys; open(sys.argv[1], "rb").read().decode("utf-8", "strict")' "$1" 2>/dev/null ||
    nicht_gesendet "Eingabe kein gültiges UTF-8"
}

pruefen() { # $1 Datei mit dem Anfrage-JSON: Sperrliste und Größe, sonst Ende mit 3
  local anfrage=$1 text=$tmp/text rc groesse
  command -v python3 >/dev/null || nicht_gesendet "python3 fehlt für den Abgleich mit der Sperrliste"
  [[ -r $sperrliste ]] || nicht_gesendet "Sperrliste fehlt: $sperrliste"
  # Geprüft wird der Klartext aller Werte und Schlüssel.
  jq -r '.. | (strings), (objects | keys[])' "$anfrage" >"$text"
  rc=0
  python3 -I - "$sperrliste" "$text" <<'PY' || rc=$?
import re, sys, unicodedata
# Exit: 0 Treffer, 10 sauber, 3 kein UTF-8, 4 Liste leer; jeder andere Ausgang (auch ein Absturz
# mit 1) gilt als Fehler und sendet nichts.
def unsichtbar(c):
    o = ord(c)
    return (unicodedata.category(c) in ("Cf", "Mn", "Me") or 0xFE00 <= o <= 0xFE0F
            or 0xE0100 <= o <= 0xE01EF or o == 0x034F)
def norm(t):
    t = unicodedata.normalize("NFKD", t)
    t = "".join(c for c in t if not unsichtbar(c))
    t = unicodedata.normalize("NFKC", t)
    return re.sub(r"\s+", " ", t).casefold().strip()
try:
    liste = open(sys.argv[1], encoding="utf-8", errors="strict").read()
    text = open(sys.argv[2], encoding="utf-8", errors="strict").read()
except (OSError, UnicodeDecodeError):
    sys.exit(3)
eintraege = []
for zeile in liste.splitlines():
    zeile = re.sub(r"(^|\s)#.*$", "", zeile.replace("\ufeff", ""))
    zeile = norm(zeile)
    if zeile:
        eintraege.append(zeile)
if not eintraege:
    sys.exit(4)
text = norm(text)
sys.exit(0 if any(e in text for e in eintraege) else 10)
PY
  case $rc in
  0) nicht_gesendet "Eintrag der Sperrliste im Text" ;;
  10) ;;
  3) nicht_gesendet "Sperrliste oder Text kein gültiges UTF-8: $sperrliste" ;;
  4) nicht_gesendet "Sperrliste leer: $sperrliste" ;;
  *) nicht_gesendet "Abgleich mit der Sperrliste gescheitert ($rc)" ;;
  esac
  groesse=$(wc -c <"$anfrage")
  [[ $groesse -le $max_bytes ]] || nicht_gesendet "$groesse Bytes, Grenze $max_bytes"
  [[ $basis_url == https://* ]] || nicht_gesendet "Adresse ohne https: $basis_url"
}

senden() { # $1 Datei mit dem geprüften Anfrage-JSON; schreibt {model, answers} nach stdout
  local anfrage=$1 schluessel code
  schluessel=${TYPESAFE_API_KEY:-}
  if [[ -z $schluessel && -r $schluessel_datei ]]; then
    schluessel=$(sed -nE "s/^[[:space:]]*(export[[:space:]]+)?TYPESAFE_API_KEY=[\"']?([^\"'[:space:]]+)[\"']?.*$/\2/p" "$schluessel_datei" | tail -n 1)
  fi
  [[ -n $schluessel ]] || nicht_gesendet "kein TYPESAFE_API_KEY (Umgebung oder $schluessel_datei)"

  code=$(curl -q -sS -m 30 -o "$tmp/antwort" -w '%{http_code}' \
    -H @<(printf 'Authorization: Bearer %s\n' "$schluessel") \
    -H 'Content-Type: application/json' \
    --data-binary @"$anfrage" "$basis_url/v1/systemone" 2>"$tmp/curl_fehler") || {
    echo "Jev: nicht erreicht ($(head -c 200 "$tmp/curl_fehler"))" >&2
    exit 4
  }
  if [[ $code == 429 || $code == 5* || $code == 000 ]]; then
    echo "Jev: nicht erreicht (HTTP $code: $(head -c 200 "$tmp/antwort"))" >&2
    exit 4
  fi
  if [[ $code != 200 ]] || ! jq -e '.answers | type == "object"' "$tmp/antwort" >/dev/null 2>&1; then
    echo "Jev: Antwort unbrauchbar (HTTP $code: $(head -c 200 "$tmp/antwort"))" >&2
    exit 8
  fi
  jq -c '{model, answers}' "$tmp/antwort"
}

case ${1:-} in
frage)
  [[ $# -eq 2 ]] || aufruf
  art=$2
  [[ $art == noul || $art == choice ]] || aufruf
  cat >"$tmp/eingabe"
  utf8_pruefen "$tmp/eingabe" # vor awk, sed, tr und jq: BSD-sed/tr brechen sonst ab, jq ersetzt still
  # Kopf bis zur ersten Zeile „---“, danach der Zustand.
  awk '/^---[[:space:]]*$/ { exit } { print }' "$tmp/eingabe" >"$tmp/kopf"
  awk 'f { print } /^---[[:space:]]*$/ && !f { f = 1 }' "$tmp/eingabe" >"$tmp/zustand"
  grep -qE '^---[[:space:]]*$' "$tmp/eingabe" || { echo "Eingabe ohne Trennzeile ---" >&2; exit 2; }
  frage=$(sed -nE 's/^Frage:[[:space:]]*//p' "$tmp/kopf" | head -n 1)
  [[ -n $frage ]] || { echo "Eingabe ohne Zeile „Frage: …“" >&2; exit 2; }
  [[ -n $(tr -d '[:space:]' <"$tmp/zustand") ]] || { echo "Zustand nach --- fehlt" >&2; exit 2; }
  if [[ $art == noul ]]; then
    jq -n --arg m "$modell" --rawfile s "$tmp/zustand" --arg f "$frage" \
      '{model: $m, state: $s, questions: {antwort: {type: "noul", instructions: $f}}}' >"$tmp/anfrage"
  else
    kriterien=$(sed -nE 's/^Option[[:space:]]+([^:[:space:]]+):[[:space:]]*(.*)$/\1\t\2/p' "$tmp/kopf" |
      jq -R -s -c 'split("\n") | map(select(length > 0) | split("\t") | {(.[0]): (.[1:] | join("\t"))}) | add // {}')
    [[ $(jq 'length' <<<"$kriterien") -ge 2 ]] || { echo "choice braucht mindestens zwei Zeilen „Option <name>: …“" >&2; exit 2; }
    jq -n --arg m "$modell" --rawfile s "$tmp/zustand" --arg f "$frage" --argjson k "$kriterien" \
      '{model: $m, state: $s, questions: {antwort: {type: "choice", instructions: $f, criteria: $k}}}' >"$tmp/anfrage"
  fi
  pruefen "$tmp/anfrage"
  if [[ ${JEV_TROCKEN:-} == 1 ]]; then
    jq . "$tmp/anfrage"
    exit 0
  fi
  senden "$tmp/anfrage"
  ;;
merge)
  [[ $# -eq 4 ]] || aufruf
  repo=$2 pr=$3 ab=$4
  [[ $ab =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || { echo "ab muss zwischen 0 und 1 liegen (Punkt als Dezimalzeichen)" >&2; exit 2; }
  command -v gh >/dev/null || { echo "gh fehlt" >&2; exit 2; }

  kopf=$(gh pr view "$pr" -R "$repo" --json headRefOid --jq .headRefOid)
  tor=$(bash "$hier/abnahme.sh" --offen "$repo" "$pr")
  stufe=$(sed -nE 's/^## Stufe: ([a-z]+).*/\1/p' <<<"$tor")
  tor_kopf=$(sed -nE "s/^- Kopf #$pr: ([0-9a-f]+)$/\1/p" <<<"$tor")
  if [[ $stufe != auto ]]; then
    echo "Jev: nicht gefragt, Tor zu (Stufe ${stufe:-unbekannt})" >&2
    exit 5
  fi
  daten=$(gh pr view "$pr" -R "$repo" --json title,headRefOid,changedFiles)
  if [[ -z $kopf || $tor_kopf != "$kopf" || $(jq -r .headRefOid <<<"$daten") != "$kopf" ]]; then
    echo "Jev: nicht gefragt, Tor zu (Kopf des PRs hat sich während der Prüfung geändert)" >&2
    exit 5
  fi
  # Volle Dateiliste über REST (gh pr view kürzt auf 100), gegen die Gesamtzahl geprüft.
  gh api --paginate "repos/$repo/pulls/$pr/files?per_page=100" --jq '.[]' | jq -s '.' >"$tmp/dateien"
  if [[ $(jq length "$tmp/dateien") != $(jq -r .changedFiles <<<"$daten") ]]; then
    echo "Jev: nicht gefragt, Tor zu (Dateiliste unvollständig)" >&2
    exit 5
  fi
  jq -n --arg m "$modell" --argjson d "$daten" --slurpfile f "$tmp/dateien" '{
    model: $m,
    state: {
      pr_titel: $d.title,
      dateien: [$f[0][] | "\(.filename) +\(.additions) -\(.deletions)"]
    },
    questions: {im_rahmen: {
      type: "noul",
      instructions: "Does this pull request stay within what its title says, with nothing in its file list that a human should look at before it is merged?"
    }}
  }' >"$tmp/anfrage"
  pruefen "$tmp/anfrage"
  if [[ ${JEV_TROCKEN:-} == 1 ]]; then
    jq . "$tmp/anfrage"
    echo "Jev: Trockenlauf, nichts gefragt (kopf=$kopf)" >&2
    exit 7
  fi
  antwort=$(senden "$tmp/anfrage")
  echo "$antwort"
  wert=$(jq -r '.answers.im_rahmen.noul | numbers | select(. >= 0 and . <= 1)' <<<"$antwort" 2>/dev/null || true)
  [[ -n $wert ]] || { echo "Jev: Antwort unbrauchbar (noul fehlt oder keine Zahl zwischen 0 und 1) kopf=$kopf" >&2; exit 8; }
  if jq -e -n --argjson w "$wert" --argjson a "$ab" '$w >= $a' >/dev/null; then
    echo "noul=$wert ab=$ab ja kopf=$kopf"
  else
    echo "noul=$wert ab=$ab nein kopf=$kopf"
    exit 6
  fi
  ;;
*) aufruf ;;
esac
