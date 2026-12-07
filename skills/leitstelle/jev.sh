#!/usr/bin/env bash
# jev.sh: fragt Jev (TypeSafe System One) als Gegenstimme. Jev sieht nur, was dieses Skript sendet,
# und kennt kein Repo. Wann seine Zahl etwas bewirkt, regeln die Skills, nicht dieses Skript.
#
# Aufruf:
#   jev.sh frage noul "<Frage>" < zustand.txt
#   jev.sh frage choice "<Frage>" <name>=<Beschreibung> <name>=<Beschreibung> ... < zustand.txt
#   jev.sh merge <owner/repo> <PR> <ab>      (ab: Mindestwert 0–1, z. B. 0.9)
#
# merge: erst `abnahme.sh --offen`; nur bei Stufe auto geht eine Frage an Jev. Gesendet werden nur
# PR-Titel, die Dateiliste mit Zeilenzahlen und der Abschnitt „Angenommen“ des PR-Texts, nie Ticket-
# oder Spec-Text.
#
# Vor jedem Senden (fail-closed): Sperrliste vorhanden und nicht leer, kein Eintrag im Text, Größe
# unter JEV_MAX_BYTES. Der Schlüssel erscheint nie in Argumenten oder Ausgaben.
#
# Umgebung:
#   JEV_ENV         Datei mit TYPESAFE_API_KEY=… (Standard ~/.config/leitstelle/jev.env);
#                   eine gesetzte Variable TYPESAFE_API_KEY geht vor
#   JEV_SPERRLISTE  ein Wort oder Name je Zeile, # für Kommentare (Standard ~/.config/leitstelle/sperrliste)
#   JEV_MODELL      Standard jev-latest
#   JEV_MAX_BYTES   Standard 32000 (eigene Obergrenze, keine des Dienstes)
#   TYPESAFE_BASE_URL  Standard https://api.typesafe.ai
#   JEV_TROCKEN=1   zeigt, was gesendet würde, und sendet nichts (kein Schlüssel nötig)
#
# Ausgabe: JSON der Antworten auf stdout (bei merge danach eine Zeile „noul=<p> ab=<ab> ja|nein“).
# Exit: 0 Antwort (merge: noul ≥ ab), 2 Aufruf, 3 nicht gesendet (Grund auf stderr),
#       4 Jev nicht erreicht, 5 merge: Tor zu (Stufe nicht auto), 6 merge: noul unter ab.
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
  sed -n '5,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,3\}//' >&2
  exit 2
}
nicht_gesendet() { echo "Jev: nicht gesendet ($1)" >&2; exit 3; }

for werkzeug in jq curl; do
  command -v "$werkzeug" >/dev/null || { echo "$werkzeug fehlt" >&2; exit 2; }
done

senden() { # $1 Datei mit dem Anfrage-JSON; schreibt die Antworten nach stdout
  local anfrage=$1 muster=$tmp/muster schluessel antwort code
  # Sperrliste: ohne Liste oder mit leerer Liste geht nichts raus.
  [[ -r $sperrliste ]] || nicht_gesendet "Sperrliste fehlt: $sperrliste"
  grep -vE '^[[:space:]]*(#|$)' "$sperrliste" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g' >"$muster" || true
  [[ -s $muster ]] || nicht_gesendet "Sperrliste leer: $sperrliste"
  if grep -qiFf "$muster" "$anfrage"; then
    nicht_gesendet "Eintrag der Sperrliste im Text"
  fi
  local groesse
  groesse=$(wc -c <"$anfrage")
  [[ $groesse -le $max_bytes ]] || nicht_gesendet "$groesse Bytes, Grenze $max_bytes"

  if [[ ${JEV_TROCKEN:-} == 1 ]]; then
    jq . "$anfrage"
    return 0
  fi

  schluessel=${TYPESAFE_API_KEY:-}
  if [[ -z $schluessel && -r $schluessel_datei ]]; then
    schluessel=$(sed -nE "s/^[[:space:]]*(export[[:space:]]+)?TYPESAFE_API_KEY=[\"']?([^\"'[:space:]]+)[\"']?.*$/\2/p" "$schluessel_datei" | tail -n 1)
  fi
  [[ -n $schluessel ]] || nicht_gesendet "kein TYPESAFE_API_KEY (Umgebung oder $schluessel_datei)"

  code=$(curl -sS -m 30 -o "$tmp/antwort" -w '%{http_code}' \
    -H @<(printf 'Authorization: Bearer %s\n' "$schluessel") \
    -H 'Content-Type: application/json' \
    --data-binary @"$anfrage" "$basis_url/v1/systemone" 2>"$tmp/curl_fehler") || {
    echo "Jev: nicht erreicht ($(head -c 200 "$tmp/curl_fehler"))" >&2
    exit 4
  }
  if [[ $code != 200 ]] || ! jq -e '.answers | type == "object"' "$tmp/antwort" >/dev/null 2>&1; then
    echo "Jev: nicht erreicht (HTTP $code: $(head -c 200 "$tmp/antwort"))" >&2
    exit 4
  fi
  jq -c '{model, answers}' "$tmp/antwort"
}

case ${1:-} in
frage)
  [[ $# -ge 3 ]] || aufruf
  art=$2 frage=$3
  shift 3
  zustand=$(cat)
  [[ -n $zustand ]] || { echo "Zustand fehlt (stdin)" >&2; exit 2; }
  case $art in
  noul)
    [[ $# -eq 0 ]] || aufruf
    jq -n --arg m "$modell" --arg s "$zustand" --arg f "$frage" \
      '{model: $m, state: $s, questions: {antwort: {type: "noul", instructions: $f}}}' >"$tmp/anfrage"
    ;;
  choice)
    [[ $# -ge 2 ]] || { echo "choice braucht mindestens zwei Optionen name=Beschreibung" >&2; exit 2; }
    kriterien='{}'
    for option in "$@"; do
      name=${option%%=*}
      beschreibung=""
      [[ $option == *=* ]] && beschreibung=${option#*=}
      [[ -n $name ]] || aufruf
      kriterien=$(jq -c --arg n "$name" --arg b "$beschreibung" '. + {($n): $b}' <<<"$kriterien")
    done
    jq -n --arg m "$modell" --arg s "$zustand" --arg f "$frage" --argjson k "$kriterien" \
      '{model: $m, state: $s, questions: {antwort: {type: "choice", instructions: $f, criteria: $k}}}' >"$tmp/anfrage"
    ;;
  *) aufruf ;;
  esac
  senden "$tmp/anfrage"
  ;;
merge)
  [[ $# -eq 4 ]] || aufruf
  repo=$2 pr=$3 ab=$4
  [[ $ab =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || { echo "ab muss zwischen 0 und 1 liegen (Punkt als Dezimalzeichen)" >&2; exit 2; }
  command -v gh >/dev/null || { echo "gh fehlt" >&2; exit 2; }

  tor=$(bash "$hier/abnahme.sh" --offen "$repo" "$pr")
  stufe=$(sed -nE 's/^## Stufe: ([a-z]+).*/\1/p' <<<"$tor")
  if [[ $stufe != auto ]]; then
    echo "Jev: nicht gefragt, Tor zu (Stufe ${stufe:-unbekannt})" >&2
    exit 5
  fi

  daten=$(gh pr view "$pr" -R "$repo" --json title,body,files)
  angenommen=$(awk -v kopf="Angenommen" -f "$hier/abschnitt.awk" <<<"$(jq -r '.body // ""' <<<"$daten")")
  [[ $angenommen == "__FEHLT__" ]] && angenommen="(kein Abschnitt)"
  jq -n --arg m "$modell" --arg a "$angenommen" --argjson d "$daten" '{
    model: $m,
    state: {
      pr_titel: $d.title,
      dateien: [$d.files[] | "\(.path) +\(.additions) -\(.deletions)"],
      angenommen: $a
    },
    questions: {im_rahmen: {
      type: "noul",
      instructions: "Does this pull request stay within what its title says, with nothing in its file list or its assumptions that a human should look at before it is merged?"
    }}
  }' >"$tmp/anfrage"
  antwort=$(senden "$tmp/anfrage")
  echo "$antwort"
  [[ ${JEV_TROCKEN:-} == 1 ]] && exit 0
  wert=$(jq -r '.answers.im_rahmen.noul // empty' <<<"$antwort")
  [[ -n $wert ]] || { echo "Jev: nicht erreicht (Antwort ohne noul)" >&2; exit 4; }
  if awk -v w="$wert" -v a="$ab" 'BEGIN { exit !(w >= a) }'; then
    echo "noul=$wert ab=$ab ja"
  else
    echo "noul=$wert ab=$ab nein"
    exit 6
  fi
  ;;
*) aufruf ;;
esac
