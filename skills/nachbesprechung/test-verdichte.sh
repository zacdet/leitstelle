#!/usr/bin/env bash
# test-verdichte.sh: prüft verdichte.sh mit erfundenen Protokollen (keine echten Sessions).
# Aufruf: bash test-verdichte.sh   Exit 0, wenn alle Fälle stimmen, sonst 1.
set -uo pipefail

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
skript=$hier/verdichte.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fehler=0

hat() { # $1 Name, $2 Datei, $3 fester Text, der vorkommen muss
  if grep -q -F -e "$3" "$2"; then echo "ok   $1"; else echo "FEHL $1: „$3“ fehlt in $2"; sed 's/^/       | /' "$2"; fehler=1; fi
}
hat_nicht() { # $1 Name, $2 Datei, $3 fester Text, der nicht vorkommen darf
  if grep -q -F -e "$3" "$2"; then echo "FEHL $1: „$3“ steht in $2"; fehler=1; else echo "ok   $1"; fi
}

mkdir -p "$tmp/p"
cd "$tmp/p" || exit 1
# Ursprung: Eingabe am Zuganfang, Antwort mit Werkzeug, Fehler, Eingabe mitten im Zug, Peer, Meta
cat >ursprung.jsonl <<'EOF'
{"type":"derived-from","v":1,"sessionId":"s1","sessions":[]}
{"type":"user","uuid":"u1","timestamp":"2026-12-14T09:00:00Z","message":{"role":"user","content":"Alarm: Liste sortieren"}}
{"type":"assistant","uuid":"u2","timestamp":"2026-12-14T09:01:00Z","message":{"content":[{"type":"text","text":"Ich lese das Ticket."},{"type":"tool_use","name":"Bash","input":{"command":"git status"}}]}}
{"type":"user","uuid":"u3","timestamp":"2026-12-14T09:02:00Z","message":{"content":[{"type":"tool_result","is_error":true,"content":"fatal: kein Repo"}]}}
{"type":"attachment","uuid":"u4","timestamp":"2026-12-14T09:03:00Z","attachment":{"type":"queued_command","commandMode":"prompt","origin":{"kind":"human"},"prompt":"weiter bitte"}}
{"type":"attachment","uuid":"u5","timestamp":"2026-12-14T09:04:00Z","attachment":{"type":"queued_command","commandMode":"prompt","isMeta":true,"origin":{"kind":"peer"},"prompt":"FEUER AUS ABC-1: PR grün"}}
{"type":"attachment","uuid":"u6","timestamp":"2026-12-14T09:05:00Z","attachment":{"type":"queued_command","commandMode":"task-notification","origin":{"kind":"task-notification"},"prompt":"Hintergrund fertig"}}
{"type":"user","uuid":"u7","isMeta":true,"timestamp":"2026-12-14T09:06:00Z","message":{"content":"Erinnerung des Systems"}}
EOF
# Abgeleitete Kopie mit Namen, der mit „-“ beginnt: gleicher Präfix u1–u3, dann eigener Teil
{
  printf '%s\n' '{"type":"derived-from","v":1,"sessionId":"s2","sessions":[{"type":"claude_code_session","id":"s1","via":"launch"}]}'
  sed -n 2,4p ursprung.jsonl
  printf '%s\n' '{"type":"user","uuid":"v1","timestamp":"2026-12-14T10:00:00Z","message":{"content":"eigene Frage der Kopie"}}'
} >-kopie.jsonl

aus=$(bash "$skript" dicht ursprung.jsonl -kopie.jsonl 2>"$tmp/err")
code=$?
if [[ $code == 0 ]]; then echo "ok   Exit 0"; else echo "FEHL Exit $code: $(cat "$tmp/err")"; fehler=1; fi
hat "Zeile je Protokoll" <(printf '%s\n' "$aus") "dicht/ursprung.txt 6 Zeilen"
hat "Kopie meldet übersprungene Einträge" <(printf '%s\n' "$aus") "dicht/-kopie.txt 1 Zeilen, 3 Einträge aus früheren Protokollen übersprungen"

d=dicht/ursprung.txt
hat "Eingabe am Zuganfang" "$d" "[12-14T09:00] USER: Alarm: Liste sortieren"
hat "Antwort" "$d" "[12-14T09:01] A: Ich lese das Ticket."
hat "Werkzeugaufruf" "$d" '[12-14T09:01] CALL Bash: {"command":"git status"}'
hat "Fehler" "$d" "[12-14T09:02] TOOL-ERR: fatal: kein Repo"
hat "Eingabe mitten im Zug" "$d" "[12-14T09:03] USER (mitten im Zug): weiter bitte"
hat "Nachricht einer Session" "$d" "[12-14T09:04] PEER: FEUER AUS ABC-1: PR grün"
hat_nicht "task-notification fällt weg" "$d" "Hintergrund fertig"
hat_nicht "Meta-Eintrag fällt weg" "$d" "Erinnerung des Systems"

k=dicht/-kopie.txt
hat "Kopie: eigener Teil" "$k" "USER: eigene Frage der Kopie"
hat_nicht "Kopie: Präfix übersprungen" "$k" "Alarm: Liste sortieren"

lang=$(printf 'x%.0s' $(seq 1 1600))
printf '{"type":"user","uuid":"w1","timestamp":"2026-12-14T11:00:00Z","message":{"content":"%s"}}\n' "$lang" >lang.jsonl
bash "$skript" dicht lang.jsonl >/dev/null
laenge=$(awk '{ print length($0) }' dicht/lang.txt)
if [[ $laenge -lt 1600 ]]; then echo "ok   lange Eingabe gekürzt ($laenge Zeichen)"; else echo "FEHL lange Eingabe nicht gekürzt ($laenge)"; fehler=1; fi

bash "$skript" dicht >/dev/null 2>&1
if [[ $? == 2 ]]; then echo "ok   ohne Protokoll: Exit 2"; else echo "FEHL ohne Protokoll: kein Exit 2"; fehler=1; fi
bash "$skript" dicht fehlt.jsonl >/dev/null 2>&1
if [[ $? == 2 ]]; then echo "ok   unlesbares Protokoll: Exit 2"; else echo "FEHL unlesbares Protokoll: kein Exit 2"; fehler=1; fi

exit "$fehler"
