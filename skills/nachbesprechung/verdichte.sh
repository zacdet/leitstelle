#!/usr/bin/env bash
# verdichte.sh: macht aus Session-Protokollen (.jsonl unter ~/.claude/projects/) Dichtfassungen für
# die Subagents der Nachbesprechung (nachbesprechung, Schritt 2). Nur lesend. Braucht jq.
# Läuft unter macOS /bin/bash 3.2 mit BSD-Werkzeugen.
#
# Aufruf: verdichte.sh <Ziel-Ordner> <protokoll.jsonl>…
#   Je Protokoll eine Datei <Ziel-Ordner>/<Name ohne .jsonl>.txt und eine Zeile auf stdout:
#   „<Zieldatei> <n> Zeilen“, dazu „, <k> Einträge aus früheren Protokollen übersprungen“.
#   Exit 0; 2 bei falschem Aufruf, fehlendem jq oder unlesbarem Protokoll.
#
# Je Zeile der Dichtfassung ein Eintrag mit Zeit [MM-DDTHH:MM]:
#   USER: <Text>                 Eingabe des Menschen am Zuganfang
#   USER (mitten im Zug): <Text> Eingabe des Menschen während eines Zuges (attachment queued_command,
#                                origin.kind human); fehlt sonst leicht, weil sie kein user-Eintrag ist
#   PEER: <Text>                 Nachricht einer anderen Session (queued_command, peer/coordinator)
#   A: <Text>  CALL <Werkzeug>: <Eingabe>  result: <Ausgabe>  TOOL-ERR: <Fehler>
#   Texte gekürzt (USER 1500, A 1200, PEER 400, CALL 250, result 200, TOOL-ERR 600 Zeichen, dann „…“).
#   Meldungen fertiger Hintergrundaufgaben (task-notification) und Meta-Einträge fallen weg.
# Abgeleitete Kopien: Ein Protokoll kann mit den Einträgen eines anderen beginnen (Eintrag
# derived-from, gleicher Präfix). Jeder Eintrag zählt nur beim ersten Protokoll, in dem seine uuid
# vorkommt; deshalb das Ursprungsprotokoll zuerst nennen.
set -uo pipefail

aufruf() {
  echo "Aufruf: $0 <Ziel-Ordner> <protokoll.jsonl>…" >&2
  exit 2
}

command -v jq >/dev/null || { echo "jq fehlt" >&2; exit 2; }
[[ $# -ge 2 ]] || aufruf
ziel=$1
shift
mkdir -p -- "$ziel" || exit 2

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
gesehen=$tmp/gesehen
: >"$gesehen"

# shellcheck disable=SC2016
filter='
def clip(n): if (. | length) > n then .[0:n] + "…" else . end;
def zeit: (.timestamp // .attachment.timestamp // "" | tostring | .[5:16]);
def text(n): if type == "string" then clip(n) else tostring | clip(n) end;
(reduce ($seen | split("\n"))[] as $u ({}; if $u == "" then . else .[$u] = true end)) as $g
| inputs
| select((.uuid // "") as $u | ($u == "" or ($g[$u] | not)))
| zeit as $t
| if .type == "user" and (.isMeta // false | not) then
    (.message.content
     | if type == "string" then "[\($t)] USER: " + clip(1500)
       else (map(
         if .type == "text" then "[\($t)] USER: " + (.text | clip(1500))
         elif .type == "tool_result" then
           ((.content | if type == "array" then (map(.text? // "") | join(" ")) else tostring end) as $c
            | if .is_error == true then "[\($t)] TOOL-ERR: " + ($c | clip(600))
              else "[\($t)] result: " + ($c | clip(200)) end)
         else empty end) | join("\n")) end)
  elif .type == "assistant" then
    (.message.content
     | if type == "string" then "[\($t)] A: " + clip(1200)
       else (map(
         if .type == "text" then "[\($t)] A: " + (.text | clip(1200))
         elif .type == "tool_use" then "[\($t)] CALL \(.name): " + ((.input | tostring) | clip(250))
         else empty end) | join("\n")) end)
  elif .type == "attachment" and (.attachment.type? // "") == "queued_command" then
    (.attachment.origin.kind? // "") as $k
    | if $k == "human" then "[\($t)] USER (mitten im Zug): " + (.attachment.prompt | text(1500))
      elif ($k == "peer" or $k == "coordinator") then "[\($t)] PEER: " + (.attachment.prompt | text(400))
      else empty end
  else empty end
| select(. != "")
'

for f in "$@"; do
  case $f in
    /*) pfad=$f ;;
    *) pfad=./$f ;;
  esac
  [[ -r $pfad ]] || { echo "nicht lesbar: $f" >&2; exit 2; }
  name=$(basename -- "$f")
  name=${name%.jsonl}
  aus=$ziel/$name.txt
  if ! jq -n -r --rawfile seen "$gesehen" "$filter" "$pfad" >"$aus" 2>"$tmp/err"; then
    echo "jq scheiterte an $f: $(head -n 1 "$tmp/err")" >&2
    exit 2
  fi
  uebersprungen=$(jq -n -r --rawfile seen "$gesehen" '
    (reduce ($seen | split("\n"))[] as $u ({}; if $u == "" then . else .[$u] = true end)) as $g
    | [inputs | (.uuid // "") | select(. != "" and $g[.])] | length' "$pfad")
  jq -r '.uuid // empty' "$pfad" >>"$gesehen"
  n=$(awk 'END { print NR }' "$aus")
  if [[ $uebersprungen -gt 0 ]]; then
    echo "$aus $n Zeilen, $uebersprungen Einträge aus früheren Protokollen übersprungen"
  else
    echo "$aus $n Zeilen"
  fi
done
