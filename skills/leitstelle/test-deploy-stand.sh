#!/usr/bin/env bash
# test-deploy-stand.sh: prüft deploy-stand.sh ohne Netz. gh ist eine Attrappe, die feste
# JSON-Antworten nach ihren Argumenten liefert (DEPLOY_STAND_GH), „jetzt“ ist fest (DEPLOY_STAND_JETZT).
# Aufruf: bash test-deploy-stand.sh   Exit 0, wenn alle Fälle stimmen, sonst 1.
# DEPLOY_STAND_SKRIPT=<pfad> prüft eine andere Fassung (Gegenprobe: eine Fassung ohne die Korrektur
# muss Fälle rot machen).
set -uo pipefail

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
skript=${DEPLOY_STAND_SKRIPT:-$hier/deploy-stand.sh}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fehler=0

# Attrappe: je Zeile in $MOCK_ANTWORTEN „<Glob über alle Argumente><TAB><JSON>“, die erste passende
# Zeile gilt. Keine passende Zeile: Fehler wie ein 404. Jeder Aufruf landet in $MOCK_PROTOKOLL.
cat >"$tmp/gh" <<'EOF'
#!/usr/bin/env bash
args="$*"
echo "$args" >>"$MOCK_PROTOKOLL"
while IFS=$'\t' read -r muster json; do
  [[ -n $muster ]] || continue
  # shellcheck disable=SC2053
  if [[ $args == $muster ]]; then
    printf '%s\n' "$json"
    exit 0
  fi
done <"$MOCK_ANTWORTEN"
echo "gh-Attrappe: keine Antwort für: $args" >&2
exit 1
EOF
chmod +x "$tmp/gh"
export DEPLOY_STAND_GH="$tmp/gh" MOCK_ANTWORTEN="$tmp/antworten" MOCK_PROTOKOLL="$tmp/protokoll"

R=beispiel/app
M=1111111111111111111111111111111111111111 # Merge-Commit
S2=2222222222222222222222222222222222222222 # späterer Commit, enthält den Merge
X=3333333333333333333333333333333333333333  # Commit, der den Merge nicht enthält
MERGED=2026-12-07T10:00:00Z
T0=$(jq -rn --arg t "$MERGED" '$t | fromdateiso8601')

# Bausteine für Antworten (einzeilig)
lauf() { # id sha status conclusion createdAt [workflowName, Standard Deploy]
  printf '{"databaseId":%s,"headSha":"%s","status":"%s","conclusion":"%s","createdAt":"%s","url":"https://github.com/%s/actions/runs/%s","workflowName":"%s"}' \
    "$1" "$2" "$3" "$4" "$5" "$R" "$1" "${6:-Deploy}"
}
job() { # name status conclusion
  printf '{"name":"%s","status":"%s","conclusion":"%s","url":"https://github.com/%s/actions/runs/1/job/%s"}' "$1" "$2" "$3" "$R" "$1"
}
zeile() { printf '%s\t%s\n' "$1" "$2"; }

# Ohne Signal: Repo, keine Läufe, keine Deployments, kein Status, keine späteren Commits.
basis() {
  zeile "api repos/$R" '{"default_branch":"main"}'
  zeile "run list *" '[]'
  zeile "api repos/$R/deployments?sha=*" '[]'
  zeile "api repos/$R/commits/*/status?per_page=100" '{"state":"pending","total_count":0,"statuses":[]}'
  zeile "api repos/$R/commits?sha=main&since=*" '[]'
}

fall() { # $1 Name, $2 erwarteter Anfang der Zeile, $3 Sekunden nach mergedAt, Rest: Argumente nach R M MERGED; Antworten auf stdin
  local name=$1 erwartet=$2 nach=$3 aus code zeilen
  shift 3
  { cat; basis; } >"$MOCK_ANTWORTEN"
  : >"$MOCK_PROTOKOLL"
  aus=$(DEPLOY_STAND_JETZT=$((T0 + nach)) bash "$skript" "$R" "$M" "$MERGED" "$@" 2>"$tmp/stderr")
  code=$?
  zeilen=$(printf '%s' "$aus" | awk 'END { print NR }')
  if [[ $code -eq 0 && $zeilen -eq 1 && $aus == "$erwartet"* ]]; then
    echo "ok   $name → $aus"
  else
    echo "FEHL $name → Exit $code, $zeilen Zeilen: $aus (erwartet: $erwartet…)"
    sed 's/^/       stderr: /' "$tmp/stderr"
    fehler=1
  fi
}

nie_gefragt() { # $1 Name, $2 Glob eines gh-Aufrufs, der nicht vorkommen darf
  if grep -q -e "$2" "$MOCK_PROTOKOLL"; then
    echo "FEHL $1: Aufruf „$2“ kam vor"
    fehler=1
  else
    echo "ok   $1"
  fi
}

aufruf_fehler() { # $1 Name, Rest: Argumente
  local name=$1 code
  shift
  basis >"$MOCK_ANTWORTEN"
  bash "$skript" "$@" >/dev/null 2>&1
  code=$?
  if [[ $code -eq 2 ]]; then
    echo "ok   $name → Exit 2"
  else
    echo "FEHL $name → Exit $code (erwartet 2)"
    fehler=1
  fi
}

echo "# Läufe"
fall "live über einen Deploy-Job" "live Lauf 101 (deploy.yml: Job deploy success)" 600 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed success)]}")
EOF

gesamt_rot=$(
  zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed failure 2026-12-07T10:00:20Z)]"
  zeile "run view 101 *" "{\"jobs\":[$(job test completed failure),$(job deploy completed success)]}"
)
fall "Gesamtlauf rot, Deploy-Job grün → live" "live Lauf 101 (deploy.yml: Job deploy success)" 600 deploy.yml --job '^deploy$' <<<"$gesamt_rot"
fall "Gesamtlauf rot ohne --job: alle Jobs zählen → rot" "rot https://github.com/$R/actions/runs/1/job/test (Lauf 101" 600 deploy.yml <<<"$gesamt_rot"

fall "Deploy-Job übersprungen, Vorbedingung rot → rot" "rot https://github.com/$R/actions/runs/1/job/test (Lauf 101 deploy.yml: Deploy-Job übersprungen" 600 deploy.yml --job deploy <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed failure 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job test completed failure),$(job deploy completed skipped)]}")
EOF

fall "cancelled → nächster Lauf zählt" "live Lauf 102 (deploy.yml: Job deploy success)" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 102 $S2 completed success 2026-12-07T10:05:00Z),$(lauf 101 $M completed cancelled 2026-12-07T10:00:20Z)]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "run view 102 *" "{\"jobs\":[$(job deploy completed success)]}")
EOF
nie_gefragt "cancelled: Jobs des abgebrochenen Laufs nicht abgefragt" "run view 101"

fall "früher rot, späterer Lauf mit dem Merge grün → live" "live Lauf 102 (deploy.yml: Job deploy success)" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed failure 2026-12-07T10:00:20Z),$(lauf 102 $S2 completed success 2026-12-07T10:05:00Z)]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed failure)]}")
$(zeile "run view 102 *" "{\"jobs\":[$(job deploy completed success)]}")
EOF

fall "früher grün, späterer Lauf mit dem Merge läuft → live" "live Lauf 101" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z),$(lauf 102 $S2 in_progress '' 2026-12-07T10:05:00Z)]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed success)]}")
$(zeile "run view 102 *" "{\"jobs\":[$(job deploy in_progress '')]}")
EOF

fall "früher grün, späterer Lauf mit dem Merge rot → live" "live Lauf 101" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z),$(lauf 102 $S2 completed failure 2026-12-07T10:05:00Z)]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed success)]}")
$(zeile "run view 102 *" "{\"jobs\":[$(job deploy completed failure)]}")
EOF

fall "Deployment am Merge rot, späteres success → live" "live Deployment 8 (production) success" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/7"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},{\"sha\":\"$M\"}]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "api repos/$R/deployments?sha=$S2&per_page=100" '[{"id":8,"environment":"production","created_at":"2026-12-07T10:04:00Z"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
EOF

fall "nur rot und läuft → läuft" "läuft Lauf 102" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed failure 2026-12-07T10:00:20Z),$(lauf 102 $S2 in_progress '' 2026-12-07T10:05:00Z)]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed failure)]}")
$(zeile "run view 102 *" "{\"jobs\":[$(job deploy in_progress '')]}")
EOF

fall "Lauf in_progress → läuft" "läuft Lauf 101 (deploy.yml: Job deploy in_progress) https://github.com/$R/actions/runs/101" 120 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M in_progress '' 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job build completed success),$(job deploy in_progress '')]}")
EOF

fall "Lauf vor dem Merge zählt nicht" "nicht prüfbar" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 100 $X completed success 2026-12-07T09:30:00Z)]")
EOF

fall "kein Lauf, 5 min nach mergedAt → läuft" "läuft Lauf von deploy.yml noch nicht gelistet, Frist bis 10:10 UTC" 300 deploy.yml </dev/null
fall "kein Lauf, 15 min nach mergedAt → nicht prüfbar" "nicht prüfbar kein Deploy-Lauf (deploy.yml)" 900 deploy.yml </dev/null

fall "ohne Workflow-Datei: grüne CI ist kein Beleg" "nicht prüfbar" 300 <<EOF
$(zeile "run list -R $R --branch main *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z CI)]")
EOF
nie_gefragt "ohne Workflow-Datei: CI-Lauf nicht angesehen" "run view 101"

fall "ohne Workflow-Datei: Lauf eines Deploy-Workflows zählt" "live Lauf 102 (Deploy Produktion: Job ausrollen success)" 900 <<EOF
$(zeile "run list -R $R --branch main *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z CI),$(lauf 102 $M completed success 2026-12-07T10:00:30Z 'Deploy Produktion')]")
$(zeile "run view 102 *" "{\"jobs\":[$(job ausrollen completed success)]}")
EOF

echo "# Deployments"
fall "Deployment success → live" "live Deployment 7 (production) success https://app.example" 900 --umgebung production <<EOF
$(zeile "api repos/$R/deployments?sha=$M&environment=production&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
EOF

fall "Deployment in_progress → läuft" "läuft Deployment 7 (production) in_progress https://ci.example/log/7" 300 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"in_progress","log_url":"https://ci.example/log/7"}]')
EOF

fall "Deployment failure → rot" "rot https://ci.example/log/7 (Deployment 7 (production) failure)" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/7"}]')
EOF

fall "Deployment-Status mit leeren Links → Link auf die Deployments" "rot https://github.com/$R/deployments (Deployment 7 (production) failure)" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"failure","log_url":"","target_url":"","environment_url":""}]')
EOF

ohne_status=$(
  zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]'
  zeile "api repos/$R/deployments/7/statuses?per_page=1" '[]'
)
fall "Deployment ohne Status, 5 min danach → läuft" "läuft Deployment 7 (production) ohne Status" 300 <<<"$ohne_status"
fall "Deployment ohne Status, 15 min danach → nicht prüfbar" "nicht prüfbar" 900 <<<"$ohne_status"

echo "# Commit-Status"
fall "Commit-Status failure → rot" "rot https://ci.example/1 (Status deploy/produktion failure)" 900 <<EOF
$(zeile "api repos/$R/commits/$M/status?per_page=100" '{"state":"failure","total_count":2,"statuses":[{"context":"deploy/produktion","state":"failure","target_url":"https://ci.example/1"},{"context":"ci/test","state":"success","target_url":"https://ci.example/2"}]}')
EOF

fall "kombinierter Status pending ohne Einträge → kein Signal (5 min danach)" "nicht prüfbar" 300 </dev/null

fall "nur Nicht-Deploy-Status grün → kein Signal" "nicht prüfbar" 900 <<EOF
$(zeile "api repos/$R/commits/$M/status?per_page=100" '{"state":"success","total_count":1,"statuses":[{"context":"ci/test","state":"success","target_url":"https://ci.example/2"}]}')
EOF

fall "--kontext wählt den Deploy-Status" "läuft Status Hosting – app pending https://hosting.example/1" 120 --kontext '^Hosting' <<EOF
$(zeile "api repos/$R/commits/$M/status?per_page=100" '{"state":"pending","total_count":1,"statuses":[{"context":"Hosting – app","state":"pending","target_url":"https://hosting.example/1"}]}')
EOF

echo "# Spätere Commits"
fall "späterer Commit enthält den Merge → zählt" "live Deployment 9 (production) success https://app.example" 900 <<EOF
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},{\"sha\":\"$X\"},{\"sha\":\"$M\"}]")
$(zeile "api repos/$R/compare/$M...$X" '{"status":"diverged"}')
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "api repos/$R/deployments?sha=$X&per_page=100" '[{"id":8,"environment":"production","created_at":"2026-12-07T10:02:00Z"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"failure"}]')
$(zeile "api repos/$R/deployments?sha=$S2&per_page=100" '[{"id":9,"environment":"production","created_at":"2026-12-07T10:04:00Z"}]')
$(zeile "api repos/$R/deployments/9/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
EOF
nie_gefragt "späterer Commit ohne den Merge: keine Deployments abgefragt" "deployments?sha=$X"

fall "Deployment am Merge inactive (abgelöst), späteres success → live" "live Deployment 9 (production) success" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"inactive"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},{\"sha\":\"$M\"}]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "api repos/$R/deployments?sha=$S2&per_page=100" '[{"id":9,"environment":"production","created_at":"2026-12-07T10:04:00Z"}]')
$(zeile "api repos/$R/deployments/9/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
EOF

echo "# Mehrere Ziele: live erst, wenn jedes Ziel mit Signal live ist, sonst läuft vor rot"
fall "Workflow grün, Status-Kontext rot → rot" "rot https://ci.example/1 (Status deploy error); Ziele: Workflow deploy.yml live, Status deploy rot" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed success)]}")
$(zeile "api repos/$R/commits/$M/status?per_page=100" '{"state":"failure","total_count":1,"statuses":[{"context":"deploy","state":"error","target_url":"https://ci.example/1"}]}')
EOF

zwei_wf() { # $1 Lauf 101 (deploy-a.yml): Fazit des Jobs, $2 Lauf 201 (deploy-b.yml): Status, $3 Fazit
  zeile "run list -R $R --workflow deploy-a.yml *" "[$(lauf 101 $M completed "$1" 2026-12-07T10:00:20Z)]"
  zeile "run list -R $R --workflow deploy-b.yml *" "[$(lauf 201 $M "$2" "$3" 2026-12-07T10:00:25Z)]"
  zeile "run view 101 *" "{\"jobs\":[$(job deploy completed "$1")]}"
  zeile "run view 201 *" "{\"jobs\":[$(job deploy "$2" "$3")]}"
}
fall "zwei Workflows, a grün, b rot → rot" "rot https://github.com/$R/actions/runs/1/job/deploy (Lauf 201 deploy-b.yml: Job deploy failure); Ziele: Workflow deploy-a.yml live, Workflow deploy-b.yml rot" 900 deploy-a.yml deploy-b.yml < <(zwei_wf success completed failure)
fall "zwei Workflows, a grün, b läuft → läuft mit Lauf b" "läuft Lauf 201 (deploy-b.yml: Job deploy in_progress) https://github.com/$R/actions/runs/201; Ziele: Workflow deploy-a.yml live, Workflow deploy-b.yml läuft" 300 deploy-a.yml deploy-b.yml < <(zwei_wf success in_progress '')
fall "zwei Workflows, beide grün → live mit beiden Belegen" "live Lauf 101 (deploy-a.yml: Job deploy success) https://github.com/$R/actions/runs/101; Lauf 201 (deploy-b.yml: Job deploy success) https://github.com/$R/actions/runs/201" 900 deploy-a.yml deploy-b.yml < <(zwei_wf success completed success)

fall "staging success, production failure → rot" "rot https://ci.example/log/7 (Deployment 7 (production) failure); Ziele: Umgebung production rot, Umgebung staging live" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"},{"id":9,"environment":"staging","created_at":"2026-12-07T10:01:10Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/7"}]')
$(zeile "api repos/$R/deployments/9/statuses?per_page=1" '[{"state":"success","environment_url":"https://staging.example"}]')
EOF

fall "Workflow grün, Deployment läuft → läuft" "läuft Deployment 7 (production) in_progress https://ci.example/log/7; Ziele: Workflow deploy.yml live, Umgebung production läuft" 300 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed success)]}")
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"in_progress","log_url":"https://ci.example/log/7"}]')
EOF

fall "Workflow rot, Deployment läuft → läuft vor rot" "läuft Deployment 7 (production) in_progress https://ci.example/log/7; Ziele: Workflow deploy.yml rot, Umgebung production läuft" 300 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed failure 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed failure)]}")
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"in_progress","log_url":"https://ci.example/log/7"}]')
EOF

fall "je Ziel: production am Merge rot, später grün; staging grün → live" "live Deployment 8 (production) success https://app.example; Deployment 9 (staging) success https://staging.example" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"},{"id":9,"environment":"staging","created_at":"2026-12-07T10:01:10Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/7"}]')
$(zeile "api repos/$R/deployments/9/statuses?per_page=1" '[{"state":"success","environment_url":"https://staging.example"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},{\"sha\":\"$M\"}]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "api repos/$R/deployments?sha=$S2&per_page=100" '[{"id":8,"environment":"production","created_at":"2026-12-07T10:04:00Z"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
EOF

fall "Ziel erst an späterem Commit: production grün, staging dort rot → rot" "rot https://ci.example/log/8 (Deployment 8 (staging) failure); Ziele: Umgebung production live, Umgebung staging rot" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},{\"sha\":\"$M\"}]")
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "api repos/$R/deployments?sha=$S2&per_page=100" '[{"id":8,"environment":"staging","created_at":"2026-12-07T10:04:00Z"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/8"}]')
EOF

genannt_fehlt=$(
  zeile "api repos/$R/deployments?sha=$M&environment=production&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]'
  zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]'
)
fall "genannte Umgebung ohne Deployment, 5 min danach → läuft" "läuft Umgebung staging noch ohne Deployment zum Merge, Frist bis 10:10 UTC; Ziele: Umgebung production live, Umgebung staging läuft" 300 --umgebung production --umgebung staging <<<"$genannt_fehlt"
fall "genannte Umgebung ohne Deployment, 15 min danach → kein Signal, live" "live Deployment 7 (production) success https://app.example" 900 --umgebung production --umgebung staging <<<"$genannt_fehlt"


echo "# Nachbesserung nach der Prüfung"
fall "Lauf noch nicht fertig, nur Nicht-Deploy-Job grün gelistet → läuft" "läuft Lauf 101 (deploy.yml: Lauf in_progress, noch nicht fertig)" 120 deploy.yml --job deploy <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M in_progress '' 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job build completed success)]}")
EOF
fall "Lauf noch nicht fertig, ohne --job, ein Job grün → läuft" "läuft Lauf 101 (deploy.yml: Lauf in_progress, noch nicht fertig)" 120 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M in_progress '' 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" "{\"jobs\":[$(job build completed success)]}")
EOF

fall "Lauf startup_failure ohne Jobs → rot" "rot https://github.com/$R/actions/runs/101 (Lauf 101 deploy.yml: Lauf startup_failure)" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 101 $M completed startup_failure 2026-12-07T10:00:20Z)]")
$(zeile "run view 101 *" '{"jobs":[]}')
EOF

fall "Lauf nach dem Merge an einem Commit ohne den Merge zählt nicht" "nicht prüfbar kein Deploy-Lauf (deploy.yml)" 900 deploy.yml <<EOF
$(zeile "run list -R $R --workflow deploy.yml *" "[$(lauf 103 $X completed success 2026-12-07T10:03:00Z)]")
$(zeile "api repos/$R/compare/$M...$X" '{"status":"diverged"}')
EOF
nie_gefragt "Lauf ohne den Merge: Jobs nicht abgefragt" "run view 103"

fall "gescheiterte Abfrage, sonst live → nicht prüfbar" "nicht prüfbar Abfrage gescheitert, sonst live: Lauf 101 (deploy-a.yml: Job deploy success) https://github.com/$R/actions/runs/101; nicht abgefragt: gh run" 900 deploy-a.yml deploy-b.yml <<EOF
$(zeile "run list -R $R --workflow deploy-a.yml *" "[$(lauf 101 $M completed success 2026-12-07T10:00:20Z)]")
$(zeile "run list -R $R --workflow deploy-b.yml *" 'kein JSON')
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed success)]}")
EOF
fall "gescheiterte compare-Abfrage, sonst live → nicht prüfbar" "nicht prüfbar Abfrage gescheitert, sonst live: Deployment 7 (production) success https://app.example; nicht abgefragt: gh api" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},{\"sha\":\"$M\"}]")
$(zeile "api repos/$R/compare/$M...$S2" 'kein JSON')
EOF
fall "rot mit gescheiterter Abfrage nennt sie" "rot https://github.com/$R/actions/runs/1/job/deploy (Lauf 101 deploy-a.yml: Job deploy failure); nicht abgefragt: gh run" 900 deploy-a.yml deploy-b.yml <<EOF
$(zeile "run list -R $R --workflow deploy-a.yml *" "[$(lauf 101 $M completed failure 2026-12-07T10:00:20Z)]")
$(zeile "run list -R $R --workflow deploy-b.yml *" 'kein JSON')
$(zeile "run view 101 *" "{\"jobs\":[$(job deploy completed failure)]}")
EOF

fall "läuft beginnt mit dem laufenden Lauf, auch hinter einer Frist" "läuft Lauf 201 (deploy-b.yml: Job deploy in_progress) https://github.com/$R/actions/runs/201; Ziele: Workflow deploy-a.yml läuft, Workflow deploy-b.yml läuft" 120 deploy-a.yml deploy-b.yml <<EOF
$(zeile "run list -R $R --workflow deploy-b.yml *" "[$(lauf 201 $M in_progress '' 2026-12-07T10:00:25Z)]")
$(zeile "run view 201 *" "{\"jobs\":[$(job deploy in_progress '')]}")
EOF

fall "zwei Deployments einer Umgebung am Merge: success, dann failure → live" "live Deployment 7 (production) success https://app.example" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":8,"environment":"production","created_at":"2026-12-07T10:03:00Z"},{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/8"}]')
EOF

fremde=$(for i in 1 2 3 4 5 6 7 8 9 10; do printf 'a%039d\n' "$i"; done)
fall "zehn Commits ohne den Merge verdrängen keinen späteren mit ihm" "rot https://ci.example/log/8 (Deployment 8 (staging) failure); Ziele: Umgebung production live, Umgebung staging rot" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[{\"sha\":\"$S2\"},$(for f in $fremde; do printf '{"sha":"%s"},' "$f"; done){\"sha\":\"$M\"}]")
$(for f in $fremde; do zeile "api repos/$R/compare/$M...$f" '{"status":"diverged"}'; done)
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
$(zeile "api repos/$R/deployments?sha=$S2&per_page=100" '[{"id":8,"environment":"staging","created_at":"2026-12-07T10:04:00Z"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/8"}]')
EOF

fall "genannte Umgebung in anderer Schreibung → kein zweites Ziel" "live Deployment 7 (production) success https://app.example" 300 --umgebung Production <<EOF
$(zeile "api repos/$R/deployments?sha=$M&environment=Production&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
EOF

spaetere=$(for i in 1 2 3 4 5 6 7 8 9 10 11; do printf 'b%039d\n' "$i"; done)
elfter=$(printf 'b%039d' 11)
fall "höchstens zehn spätere Commits mit dem Merge: der elfte zählt nicht" "live Deployment 7 (production) success https://app.example" 900 <<EOF
$(zeile "api repos/$R/deployments?sha=$M&per_page=100" '[{"id":7,"environment":"production","created_at":"2026-12-07T10:01:00Z"}]')
$(zeile "api repos/$R/deployments/7/statuses?per_page=1" '[{"state":"success","environment_url":"https://app.example"}]')
$(zeile "api repos/$R/commits?sha=main&since=*" "[$(for f in $(printf '%s\n' $spaetere | sort -r); do printf '{"sha":"%s"},' "$f"; done){\"sha\":\"$M\"}]")
$(for f in $spaetere; do zeile "api repos/$R/compare/$M...$f" '{"status":"ahead"}'; done)
$(zeile "api repos/$R/deployments?sha=$elfter&per_page=100" '[{"id":8,"environment":"staging","created_at":"2026-12-07T10:20:00Z"}]')
$(zeile "api repos/$R/deployments/8/statuses?per_page=1" '[{"state":"failure","log_url":"https://ci.example/log/8"}]')
EOF
nie_gefragt "elfter späterer Commit nicht abgefragt" "commits/$elfter/status"

echo "# Fehler"
fall "Repo nicht lesbar → nicht prüfbar" "nicht prüfbar Repo $R nicht lesbar" 900 <<EOF
$(zeile "api repos/$R" 'kein JSON')
EOF

echo "# Endpunkt (zweite Form)"
# curl-Attrappe: schreibt $MOCK_KOERPER nach -o, gibt $MOCK_CODE aus und endet mit $MOCK_RC.
cat >"$tmp/curl" <<'EOF'
#!/usr/bin/env bash
echo "$*" >>"$MOCK_PROTOKOLL"
aus=
while [[ $# -gt 0 ]]; do
  if [[ $1 == -o ]]; then aus=$2; shift; fi
  shift
done
if [[ ${MOCK_RC:-0} != 0 ]]; then
  echo "curl: ($MOCK_RC) ${MOCK_FEHLER:-Fehler}" >&2
  exit "$MOCK_RC"
fi
printf '%s' "${MOCK_KOERPER:-}" >"$aus"
printf '%s' "${MOCK_CODE:-200}"
EOF
chmod +x "$tmp/curl"
export DEPLOY_STAND_CURL="$tmp/curl"
U=https://app.example/api/version

endpunkt() { # $1 Name, $2 erwarteter Anfang, Rest: zusätzliche Argumente; Antworten für gh auf stdin
  local name=$1 erwartet=$2 aus code zeilen
  shift 2
  cat >"$MOCK_ANTWORTEN"
  : >"$MOCK_PROTOKOLL"
  aus=$(bash "$skript" --endpunkt "$U" "$R" "$M" "$@" 2>"$tmp/stderr")
  code=$?
  zeilen=$(printf '%s' "$aus" | awk 'END { print NR }')
  if [[ $code -eq 0 && $zeilen -eq 1 && $aus == "$erwartet"* ]]; then
    echo "ok   $name → $aus"
  else
    echo "FEHL $name → Exit $code, $zeilen Zeilen: $aus (erwartet: $erwartet…)"
    sed 's/^/       stderr: /' "$tmp/stderr"
    fehler=1
  fi
}

MOCK_RC=7 MOCK_FEHLER="Failed to connect to app.example port 443: Connection refused" \
  endpunkt "Verbindung abgelehnt → keine Route" "keine Route $U (curl 7: curl: (7) Failed to connect" </dev/null
MOCK_RC=6 endpunkt "Name nicht auflösbar → keine Route" "keine Route $U (curl 6:" </dev/null
MOCK_RC=28 endpunkt "Zeitüberschreitung → keine Route" "keine Route $U (curl 28:" </dev/null
MOCK_RC=35 endpunkt "anderer curl-Fehler → nicht prüfbar" "nicht prüfbar Endpunkt $U (curl 35:" </dev/null
MOCK_CODE=503 MOCK_KOERPER="no available server" endpunkt "503 no available server → keine Route" "keine Route $U (HTTP 503 no available server)" </dev/null
nie_gefragt "keine Route fragt GitHub nicht" "compare"
MOCK_CODE=503 MOCK_KOERPER="Service Unavailable" endpunkt "503 sonst → nicht prüfbar" "nicht prüfbar Endpunkt $U (HTTP 503)" </dev/null
MOCK_CODE=401 endpunkt "401 → braucht Anmeldung" "braucht Anmeldung $U (HTTP 401)" </dev/null
MOCK_CODE=302 endpunkt "Weiterleitung → braucht Anmeldung" "braucht Anmeldung $U (HTTP 302)" </dev/null
MOCK_KOERPER="{\"commit\":\"$M\"}" endpunkt "Commit ist der Merge → live" "live Endpunkt $U: Commit $M" </dev/null
MOCK_KOERPER="{\"commit\":\"$S2\"}" endpunkt "späterer Commit mit dem Merge → live" "live Endpunkt $U: Commit $S2" <<EOF
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"ahead"}')
EOF
MOCK_KOERPER="{\"commit\":\"$X\"}" endpunkt "Commit ohne den Merge → läuft" "läuft Endpunkt $U: Commit $X ohne den Merge" <<EOF
$(zeile "api repos/$R/compare/$M...$X" '{"status":"behind"}')
EOF
MOCK_KOERPER="Version 1.2, Bau $S2" endpunkt "Commit im Text statt JSON" "live Endpunkt $U: Commit $S2" <<EOF
$(zeile "api repos/$R/compare/$M...$S2" '{"status":"identical"}')
EOF
MOCK_KOERPER="{\"commit\":\"$X\"}" endpunkt "compare scheitert → nicht prüfbar" "nicht prüfbar Endpunkt $U (Commit $X; nicht abgefragt: gh api" </dev/null
MOCK_KOERPER="Bau 2026-12-07 10:00, Zeit 1765101600, ${S2}ab" endpunkt "Datum, Epoch-Zeit und angeklebte Hex-Folge zählen nicht" "nicht prüfbar Endpunkt $U (HTTP 200, kein Commit in der Antwort)" </dev/null
MOCK_KOERPER="{\"version\":\"$S2\"}" endpunkt "JSON ohne commit: kein Ersatzweg" "nicht prüfbar Endpunkt $U (HTTP 200, kein Commit in der Antwort)" </dev/null
MOCK_KOERPER='{"commit":null}' endpunkt "kein Commit in der Antwort → nicht prüfbar" "nicht prüfbar Endpunkt $U (HTTP 200, kein Commit in der Antwort)" </dev/null
printf 'Cookie: sitzung=x\n' >"$tmp/kopf"
MOCK_KOERPER="{\"commit\":\"$M\"}" endpunkt "Kopf-Datei geht als -H @datei an curl" "live Endpunkt $U: Commit $M" --kopf-datei "$tmp/kopf" </dev/null
if grep -q -e "-H @$tmp/kopf" "$MOCK_PROTOKOLL"; then
  echo "ok   Kopf-Datei im curl-Aufruf"
else
  echo "FEHL Kopf-Datei fehlt im curl-Aufruf"
  fehler=1
fi

aufruf_fehler "ohne Argumente"
aufruf_fehler "SHA zu kurz" "$R" 1111111 "$MERGED"
aufruf_fehler "mergedAt nicht lesbar" "$R" "$M" "gestern"
aufruf_fehler "unbekannte Option" "$R" "$M" "$MERGED" --sonst x
aufruf_fehler "--umgebung ohne Wert" "$R" "$M" "$MERGED" --umgebung
aufruf_fehler "--endpunkt ohne SHA" --endpunkt "$U" "$R"
aufruf_fehler "--endpunkt mit fehlender Kopf-Datei" --endpunkt "$U" "$R" "$M" --kopf-datei "$tmp/fehlt"

exit "$fehler"
