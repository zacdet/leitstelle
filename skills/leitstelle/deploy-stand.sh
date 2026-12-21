#!/usr/bin/env bash
# deploy-stand.sh: belegt über GitHub, ob ein Merge-Commit live ist (gemeinsam.md, Deploy-Stand).
# Nur lesend (gh, jq), kein lokales Repo nötig. Läuft unter macOS /bin/bash 3.2 mit BSD-Werkzeugen.
#
# Aufruf: deploy-stand.sh <owner/repo> <merge-sha> <mergedAt-ISO> [<deploy-workflow-datei>…]
#                         [--umgebung <name>]… [--kontext <regex>] [--job <regex>]
#   <merge-sha>        volle 40 Zeichen, <mergedAt> in UTC (z. B. 2026-12-07T10:00:00Z); beides aus
#                      gh pr view <n> --json mergeCommit,mergedAt
#   Workflow-Datei     Deploy-Workflow laut Repo-Regeln oder vom Aufrufer gelesen (gemeinsam.md),
#                      z. B. deploy.yml, mehrere möglich
#   --umgebung         Umgebung laut Repo-Regeln, mehrfach möglich; ohne: Deployments jeder Umgebung
#   --kontext          Commit-Status-Kontexte eines Deploys; ohne: „deploy“
#   --job              Deploy-Jobs laut Repo-Regeln; ohne: alle Jobs des Laufs
#   Regexe nach jq, ohne Unterschied der Groß- und Kleinschreibung.
#
# Ausgabe: genau eine Zeile auf stdout, eine von
#   live <beleg>[; <beleg>…]   läuft <beleg>[; Ziele: …]   rot <link> (<was>)[; Ziele: …]
#   nicht prüfbar <grund>
# Ein Beleg nennt Art, Kennung und Link (Lauf <id> für gh run watch, Deployment <id>, Status <context>).
# live nennt je Ziel einen Beleg; läuft und rot nennen das erste Ziel mit diesem Urteil (Läufe vor
# Deployments vor Status; bei läuft ein laufender Lauf zuerst, damit die Zeile mit „Lauf <id>“
# beginnt, wenn es einen gibt) und bei mehr als einem Ziel jedes Ziel mit seinem Urteil.
# Exit 0 bei jedem dieser Ergebnisse, 2 bei falschem Aufruf oder fehlendem gh/jq. Gescheiterte
# gh-Aufrufe melden sich auf stderr und stehen kurz in der Zeile („nicht abgefragt: …“). Wäre ohne
# sie alles live, heißt das Ergebnis „nicht prüfbar“, denn ein nicht abgefragtes Ziel kann rot sein.
#
# Warten ist Sache des Aufrufers: das Skript fragt einmal ab.
#
# Zweite Form, für den Versions- oder Commit-Endpunkt der App (Repo-Doku), vor dem Warten:
#   deploy-stand.sh --endpunkt <url> <owner/repo> <merge-sha> [--kopf-datei <datei>]
#   --kopf-datei   Datei mit Kopfzeilen für curl (-H @datei), etwa der Anmeldung; nie auf der Zeile
# Ausgabe: genau eine Zeile, eine von
#   live Endpunkt <url>: Commit <sha>          der Commit enthält den Merge
#   läuft Endpunkt <url>: Commit <sha> ohne den Merge   (alter Bau läuft noch)
#   keine Route <url> (<grund>)                kein Server antwortet: Name nicht auflösbar, Verbindung
#                                              abgelehnt, Zeitüberschreitung, oder HTTP 503 mit „no
#                                              available server“ (Proxy ohne Ziel). Warten hilft nicht.
#   braucht Anmeldung <url> (HTTP <code>)      401, 403 oder Weiterleitung (3xx): Route steht
#   nicht prüfbar Endpunkt <url> (<grund>)     anderer Code, kein Commit in der Antwort, compare scheitert
# Der Commit kommt aus .commit einer JSON-Antwort (7–40 Hex-Zeichen); ist die Antwort kein JSON,
# aus dem ersten freistehenden Wort aus genau 40 Hex-Zeichen (kein Datum, keine Epoch-Zeit).
#
# Auslegung:
# - Ziele: jede Workflow-Datei (ohne Workflow-Datei: jeder Workflow mit „deploy“ im Namen), jede
#   Umgebung mit Deployment (ohne --umgebung: jede gefundene) und jeder Status-Kontext nach --kontext
#   ist ein eigenes Ziel. Ein Actions-Job mit environment: zählt damit als Lauf und als Deployment.
# - Ein Commit enthält den Merge, wenn er der Merge-Commit ist oder compare <merge>...<sha> den
#   status identical oder ahead hat.
# - Läufe: je Workflow-Datei die Läufe auf dem Default-Branch ab mergedAt − 2 min, deren Commit den
#   Merge enthält, jüngster zuerst, jeder mit seinem Urteil. Ein Lauf mit conclusion cancelled zählt
#   nicht, ebenso einer, dessen Deploy-Jobs kein Signal geben und der nicht rot endet (Deploy-Jobs
#   unten).
# - Ohne Workflow-Datei zählen nur Läufe, deren Workflow-Name „deploy“ enthält (grüne CI ist nie ein
#   Beleg); die Zehn-Minuten-Regel gilt dann nicht, denn sie gilt nur für übergebene Workflow-Dateien.
# - Deploy-Jobs: rot, wenn einer mit failure, timed_out, startup_failure, cancelled oder
#   action_required endet; läuft, wenn einer nicht fertig ist; live, wenn einer success ist.
#   Übersprungene Deploy-Jobs sind nie live: ist dann ein anderer Job des Laufs rot, ist das Ergebnis
#   rot (Deploy verhindert), sonst kein Signal. Ein Lauf, der noch nicht fertig ist, ist nie live,
#   sondern läuft (ein Deploy-Job kann noch nicht gelistet sein). Endet ein Lauf ohne Signal seiner
#   Jobs mit failure, timed_out, startup_failure oder action_required: rot.
# - Zehn Minuten: Ist zu einer Workflow-Datei kein Lauf gelistet (oder nur abgebrochene), heißt das
#   bis mergedAt + 10 min läuft, danach kein Signal.
# - Deployments und Commit-Status: am Merge-Commit und an den ersten 10 späteren Commits des
#   Default-Branchs, die den Merge enthalten (ältester zuerst, jeder per compare geprüft; gelistet
#   werden bis zu 100 Commits ab mergedAt − 2 min), immer an allen, denn ein Ziel kann erst an einem
#   späteren Commit auftauchen.
#   Deployment: jedes am Commit mit seinem jüngsten Status; success live, queued,
#   pending, in_progress, waiting läuft, failure, error rot, inactive (abgelöst) kein Signal. Ein
#   Deployment ohne Status heißt bis mergedAt + 10 min läuft, danach kein Signal. Ebenso eine Umgebung
#   nach --umgebung ohne Deployment an einem dieser Commits (Name ohne Unterschied der Schreibung).
#   Commit-Status: kombinierter Status (je context der jüngste), nur Kontexte nach --kontext;
#   success live, pending läuft, failure, error rot; total_count 0 ist kein Signal.
# - Urteil je Ziel: live, wenn ein Deploy eines Commits mit dem Merge grün ist; ein anderer roter
#   oder laufender Deploy desselben Ziels ändert daran nichts. Sonst läuft vor rot.
# - Urteil über alle Ziele: live, wenn jedes Ziel mit Signal live ist; sonst läuft vor rot. Ziele ohne
#   Signal zählen nicht; hat keines ein Signal: nicht prüfbar.
#
# Umgebung (für Tests): DEPLOY_STAND_GH (Standard gh), DEPLOY_STAND_CURL (Standard curl),
# DEPLOY_STAND_JETZT (Epoch-Sekunden).
set -euo pipefail

aufruf() {
  echo "Aufruf: $0 <owner/repo> <merge-sha> <mergedAt-ISO> [<deploy-workflow-datei>…] [--umgebung <name>]… [--kontext <regex>] [--job <regex>]" >&2
  echo "        $0 --endpunkt <url> <owner/repo> <merge-sha> [--kopf-datei <datei>]" >&2
  exit 2
}

gh_aufruf() { "${DEPLOY_STAND_GH:-gh}" "$@" </dev/null; }

endpunkt=
kopf_datei=
if [[ ${1:-} == --endpunkt ]]; then
  [[ $# -ge 4 && -n $2 ]] || aufruf
  endpunkt=$2
  set -- "$3" "$4" "${@:5}"
fi

for werkzeug in "${DEPLOY_STAND_GH:-gh}" jq; do
  command -v "$werkzeug" >/dev/null || { echo "$werkzeug fehlt" >&2; exit 2; }
done
if [[ -n $endpunkt ]]; then
  command -v "${DEPLOY_STAND_CURL:-curl}" >/dev/null || { echo "${DEPLOY_STAND_CURL:-curl} fehlt" >&2; exit 2; }
fi

[[ $# -ge 2 ]] || aufruf
repo=$1
merge=$2
[[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "owner/repo ungültig: $repo" >&2; aufruf; }
[[ $merge =~ ^[0-9a-f]{40}$ ]] || { echo "merge-sha braucht 40 Hex-Zeichen: $merge" >&2; aufruf; }
if [[ -n $endpunkt ]]; then
  shift 2
  while [[ $# -gt 0 ]]; do
    case $1 in
      --kopf-datei)
        [[ $# -ge 2 && -f $2 ]] || aufruf
        kopf_datei=$2
        shift 2 ;;
      *) aufruf ;;
    esac
  done
  merged_epoch=0
else
  [[ $# -ge 3 ]] || aufruf
  merged_at=$3
  shift 3
  merged_epoch=$(jq -rn --arg t "$merged_at" '$t | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601' 2>/dev/null) ||
    { echo "mergedAt nicht lesbar (ISO 8601 in UTC, z. B. 2026-12-07T10:00:00Z): $merged_at" >&2; aufruf; }
  [[ $merged_epoch =~ ^[0-9]+$ ]] || aufruf
fi

workflows=()
n_workflows=0
umgebungen=()
n_umgebungen=0
kontext_re=deploy
job_re=
while [[ $# -gt 0 ]]; do
  case $1 in
    --umgebung)
      [[ $# -ge 2 && -n $2 ]] || aufruf
      umgebungen[n_umgebungen]=$2
      n_umgebungen=$((n_umgebungen + 1))
      shift 2 ;;
    --kontext)
      [[ $# -ge 2 && -n $2 ]] || aufruf
      kontext_re=$2
      shift 2 ;;
    --job)
      [[ $# -ge 2 && -n $2 ]] || aufruf
      job_re=$2
      shift 2 ;;
    -*) aufruf ;;
    *)
      workflows[n_workflows]=$1
      n_workflows=$((n_workflows + 1))
      shift ;;
  esac
done
for re in "$kontext_re" "$job_re"; do
  jq -n --arg re "$re" '"" | test($re; "i")' >/dev/null 2>&1 || { echo "Regex ungültig: $re" >&2; aufruf; }
done

jetzt=${DEPLOY_STAND_JETZT:-$(date +%s)}
frist=$((merged_epoch + 600))
ab_epoch=$((merged_epoch - 120))
frist_uhr=$(jq -rn --argjson t "$frist" '$t | strftime("%H:%M")')" UTC"

signale=           # je Signal eine Zeile „ziel<TAB>art<TAB>beleg“, art rot|laeuft|live
umg_gesehen='|'    # Umgebungen mit Deployment zum Merge, je von | umschlossen
fehler=
enthaelt_cache=" "

merke() { # $1 Ziel, $2 rot|laeuft|live, $3 Beleg
  signale="$signale$1"$'\t'"$2"$'\t'"$3"$'\n'
}

hole() { # $1 Zielvariable, Rest: gh-Argumente. Gültiges JSON in die Variable, sonst Rückgabe 1.
  local _ziel=$1 _aus
  shift
  if _aus=$(gh_aufruf "$@") && jq -e . >/dev/null 2>&1 <<<"$_aus"; then
    printf -v "$_ziel" '%s' "$_aus"
    return 0
  fi
  echo "deploy-stand: gh $* gescheitert" >&2
  case $fehler in
    *"$1 $2"*) ;;
    *) fehler="${fehler:+$fehler, }gh $1 $2" ;;
  esac
  printf -v "$_ziel" '%s' ""
  return 1
}

enthaelt() { # $1 SHA; Rückgabe 0, wenn der Commit den Merge enthält
  local sha=$1 antwort st=
  if [[ $sha == "$merge" ]]; then return 0; fi
  case $enthaelt_cache in
    *" $sha:ja "*) return 0 ;;
    *" $sha:nein "*) return 1 ;;
  esac
  if hole antwort api "repos/$repo/compare/$merge...$sha"; then
    st=$(jq -r '.status // ""' <<<"$antwort")
  fi
  if [[ $st == identical || $st == ahead ]]; then
    enthaelt_cache="$enthaelt_cache$sha:ja "
    return 0
  fi
  enthaelt_cache="$enthaelt_cache$sha:nein "
  return 1
}

# Urteil der Deploy-Jobs eines Laufs: eine Zeile „art<TAB>link<TAB>text“, art rot|laeuft|live|keins.
jobs_jq='
def istrot: (.conclusion // "") as $c
  | ($c == "failure" or $c == "timed_out" or $c == "startup_failure" or $c == "cancelled"
     or $c == "action_required");
(.jobs // []) as $alle
| (if $re == "" then $alle else [$alle[] | select((.name // "") | test($re; "i"))] end) as $d
| ([$d[] | select(istrot)] | .[0]) as $r
| ([$d[] | select(.status != "completed")] | .[0]) as $o
| ([$d[] | select(.conclusion == "success")] | map(.name)) as $g
| ([$alle[] | select(istrot)] | .[0]) as $a
| if $r != null then ["rot", ($r.url // "-"), "Job \($r.name) \($r.conclusion)"]
  elif $o != null then ["laeuft", "-", "Job \($o.name) \($o.status)"]
  elif $lauf != "completed" then ["laeuft", "-", "Lauf \($lauf), noch nicht fertig"]
  elif ($g | length) > 0 then ["live", "-", "Job \($g | join(", ")) success"]
  elif $a != null then ["rot", ($a.url // "-"), "Deploy-Job übersprungen, Job \($a.name) \($a.conclusion)"]
  elif ({conclusion: $fazit} | istrot) then ["rot", "-", "Lauf \($fazit)"]
  else ["keins", "-", "-"] end
| join("\t")'

werte_laeufe() { # $1 Läufe (JSON-Liste von gh run list), $2 Anzeigename, $3 1 = Zehn-Minuten-Regel
  local liste=$1 name=$2 regel=$3 gelistet=0 id sha st co url jobs art link text
  while IFS=$'\t' read -r id sha st co url; do
    enthaelt "$sha" || continue
    if [[ $st == completed && $co == cancelled ]]; then continue; fi
    gelistet=1
    hole jobs run view "$id" -R "$repo" --json jobs || continue
    IFS=$'\t' read -r art link text < <(jq -r --arg re "$job_re" --arg lauf "$st" --arg fazit "$co" "$jobs_jq" <<<"$jobs") || art=keins
    if [[ $link == - ]]; then link=$url; fi
    case $art in
      rot) merke "Workflow $name" rot "$link (Lauf $id $name: $text)" ;;
      laeuft) merke "Workflow $name" laeuft "Lauf $id ($name: $text) $url" ;;
      live) merke "Workflow $name" live "Lauf $id ($name: $text) $url"; return 0 ;;
    esac
  done < <(jq -r --argjson ab "$ab_epoch" '
    [.[] | select((.createdAt // "" | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601? // 0) >= $ab)]
    | sort_by(.createdAt) | reverse | .[]
    | [(.databaseId | tostring), (.headSha // "-"), (.status // "-"), (.conclusion // "" | if . == "" then "-" else . end), (.url // "-")]
    | join("\t")' <<<"$liste")
  if [[ $regel == 1 && $gelistet == 0 && $jetzt -lt $frist ]]; then
    merke "Workflow $name" laeuft "Lauf von $name noch nicht gelistet, Frist bis $frist_uhr"
  fi
  return 0
}

laeufe_pruefen() {
  local felder=databaseId,headSha,status,conclusion,createdAt,url,workflowName liste i wf namen n
  if [[ $n_workflows -gt 0 ]]; then
    i=0
    while [[ $i -lt $n_workflows ]]; do
      wf=${workflows[i]}
      i=$((i + 1))
      hole liste run list -R "$repo" --workflow "$wf" --branch "$default_branch" --limit 30 --json "$felder" || continue
      werte_laeufe "$liste" "$wf" 1
    done
    return 0
  fi
  hole liste run list -R "$repo" --branch "$default_branch" --limit 50 --json "$felder" || return 0
  while IFS= read -r n; do
    [[ -n $n ]] || continue
    werte_laeufe "$(jq --arg n "$n" '[.[] | select(.workflowName == $n)]' <<<"$liste")" "$n" 0
  done < <(jq -r '[.[] | .workflowName // "" | select(test("deploy"; "i"))] | unique | .[]' <<<"$liste")
}

deployments_am() { # $1 SHA
  local sha=$1 n_pfade=0 i liste id umg st zeile state link
  local -a pfade
  if [[ $n_umgebungen -gt 0 ]]; then
    i=0
    while [[ $i -lt $n_umgebungen ]]; do
      pfade[n_pfade]="repos/$repo/deployments?sha=$sha&environment=$(jq -rn --arg e "${umgebungen[i]}" '$e | @uri')&per_page=100"
      n_pfade=$((n_pfade + 1))
      i=$((i + 1))
    done
  else
    pfade[0]="repos/$repo/deployments?sha=$sha&per_page=100"
    n_pfade=1
  fi
  i=0
  while [[ $i -lt $n_pfade ]]; do
    hole liste api "${pfade[i]}" || { i=$((i + 1)); continue; }
    i=$((i + 1))
    while IFS=$'\t' read -r id umg; do
      [[ -n $id ]] || continue
      umg_gesehen="$umg_gesehen$(klein "$umg")|"
      hole st api "repos/$repo/deployments/$id/statuses?per_page=1" || continue
      zeile=$(jq -r '.[0] // {} | [(.state // "-"),
        ([.log_url, .target_url, .environment_url] | map(select(. != null and . != "")) | .[0] // "-")]
        | join("\t")' <<<"$st")
      IFS=$'\t' read -r state link <<<"$zeile"
      if [[ $link == - ]]; then link="https://github.com/$repo/deployments"; fi
      case $state in
        success) merke "Umgebung $umg" live "Deployment $id ($umg) success $link" ;;
        queued | pending | in_progress | waiting) merke "Umgebung $umg" laeuft "Deployment $id ($umg) $state $link" ;;
        failure | error) merke "Umgebung $umg" rot "$link (Deployment $id ($umg) $state)" ;;
        -) if [[ $jetzt -lt $frist ]]; then merke "Umgebung $umg" laeuft "Deployment $id ($umg) ohne Status $link"; fi ;;
      esac
    done < <(jq -r 'sort_by(.environment // "?", .created_at) | .[]
      | [(.id | tostring), (.environment // "?")] | join("\t")' <<<"$liste")
  done
  return 0
}

status_am() { # $1 SHA
  local sha=$1 kombi ctx state link
  hole kombi api "repos/$repo/commits/$sha/status?per_page=100" || return 0
  while IFS=$'\t' read -r ctx state link; do
    [[ -n $ctx ]] || continue
    if [[ $link == - ]]; then link="https://github.com/$repo/commit/$sha"; fi
    case $state in
      success) merke "Status $ctx" live "Status $ctx success $link" ;;
      pending) merke "Status $ctx" laeuft "Status $ctx pending $link" ;;
      failure | error) merke "Status $ctx" rot "$link (Status $ctx $state)" ;;
    esac
  done < <(jq -r --arg re "$kontext_re" '
    if (.total_count // 0) == 0 then empty else
      (.statuses // [])[] | select((.context // "") | test($re; "i"))
      | [.context, (.state // "-"), (.target_url // "" | if . == "" then "-" else . end)] | join("\t")
    end' <<<"$kombi")
  return 0
}

commits_pruefen() { # Deployments und Commit-Status: Merge-Commit, dann alle späteren Commits mit dem Merge
  local seit liste sha n=0
  deployments_am "$merge"
  status_am "$merge"
  seit=$(jq -rn --argjson t "$ab_epoch" '$t | todateiso8601')
  hole liste api "repos/$repo/commits?sha=$default_branch&since=$seit&per_page=100" || return 0
  while IFS= read -r sha; do
    [[ $n -lt 10 ]] || break
    [[ -n $sha && $sha != "$merge" ]] || continue
    enthaelt "$sha" || continue
    n=$((n + 1))
    deployments_am "$sha"
    status_am "$sha"
  done < <(jq -r 'reverse | .[] | .sha // empty' <<<"$liste")
  return 0
}

umgebungen_fristen() { # genannte Umgebung ohne Deployment zum Merge: bis zur Frist läuft
  local i=0 umg
  while [[ $i -lt $n_umgebungen ]]; do
    umg=${umgebungen[i]}
    i=$((i + 1))
    case $umg_gesehen in *"|$(klein "$umg")|"*) continue ;; esac
    if [[ $jetzt -lt $frist ]]; then
      merke "Umgebung $umg" laeuft "Umgebung $umg noch ohne Deployment zum Merge, Frist bis $frist_uhr"
    fi
  done
  return 0
}

klein() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# Urteil je Ziel, dann über alle Ziele: eine Zeile „art<TAB>text“, art live|laeuft|rot; leer ohne Signal.
urteil() {
  printf '%s' "$signale" | awk -F '\t' '
    NF >= 3 {
      if (!($1 in bekannt)) { bekannt[$1] = 1; ziel[++n] = $1 }
      if (!(($1, $2) in beleg)) beleg[$1, $2] = $3
    }
    END {
      if (n == 0) exit
      alle_live = 1; erst_laeuft = ""; lauf_laeuft = ""; erst_rot = ""; liste = ""
      for (i = 1; i <= n; i++) {
        z = ziel[i]
        if ((z, "live") in beleg) u = "live"
        else if ((z, "laeuft") in beleg) {
          u = "läuft"; alle_live = 0
          if (erst_laeuft == "") erst_laeuft = z
          if (lauf_laeuft == "" && beleg[z, "laeuft"] ~ /^Lauf [0-9]/) lauf_laeuft = z
        }
        else { u = "rot"; alle_live = 0; if (erst_rot == "") erst_rot = z }
        liste = liste (i > 1 ? ", " : "") z " " u
      }
      zusatz = (n > 1 ? "; Ziele: " liste : "")
      if (alle_live) {
        text = ""
        for (i = 1; i <= n; i++) text = text (i > 1 ? "; " : "") beleg[ziel[i], "live"]
        print "live\t" text
      } else if (lauf_laeuft != "") print "laeuft\t" beleg[lauf_laeuft, "laeuft"] zusatz
      else if (erst_laeuft != "") print "laeuft\t" beleg[erst_laeuft, "laeuft"] zusatz
      else print "rot\t" beleg[erst_rot, "rot"] zusatz
    }'
}

hinweis() { [[ -z $fehler ]] || printf '; nicht abgefragt: %s' "$fehler"; }

endpunkt_pruefen() {
  local koerper=$tmp_dir/koerper fehlertext=$tmp_dir/fehler code rc=0 sha grund
  local -a kopf
  kopf=()
  if [[ -n $kopf_datei ]]; then kopf=(-H "@$kopf_datei"); fi
  code=$("${DEPLOY_STAND_CURL:-curl}" -sS -o "$koerper" -w '%{http_code}' --max-time 15 \
    ${kopf[@]+"${kopf[@]}"} "$endpunkt" 2>"$fehlertext" </dev/null) || rc=$?
  if [[ $rc != 0 ]]; then
    grund="curl $rc: $(head -n 1 "$fehlertext" | tr -d '\r')"
    case $rc in
      6 | 7 | 28) echo "keine Route $endpunkt ($grund)" ;;
      *) echo "nicht prüfbar Endpunkt $endpunkt ($grund)" ;;
    esac
    return 0
  fi
  case $code in
    503)
      if grep -q -i 'no available server' "$koerper"; then
        echo "keine Route $endpunkt (HTTP 503 no available server)"
      else
        echo "nicht prüfbar Endpunkt $endpunkt (HTTP 503)"
      fi
      return 0 ;;
    401 | 403 | 3[0-9][0-9]) echo "braucht Anmeldung $endpunkt (HTTP $code)"; return 0 ;;
    200) ;;
    *) echo "nicht prüfbar Endpunkt $endpunkt (HTTP $code)"; return 0 ;;
  esac
  sha=$(jq -r '.commit // empty' "$koerper" 2>/dev/null | tr '[:upper:]' '[:lower:]') || sha=
  if [[ ! $sha =~ ^[0-9a-f]{7,40}$ ]] && ! jq -e . "$koerper" >/dev/null 2>&1; then
    sha=$(tr -c '0-9A-Fa-f' '\n' <"$koerper" | grep -i -E '^[0-9a-f]{40}$' | head -n 1 | tr '[:upper:]' '[:lower:]') || sha=
  fi
  if [[ ! $sha =~ ^[0-9a-f]{7,40}$ ]]; then
    echo "nicht prüfbar Endpunkt $endpunkt (HTTP 200, kein Commit in der Antwort)"
    return 0
  fi
  if [[ $merge == "$sha"* ]] || enthaelt "$sha"; then
    echo "live Endpunkt $endpunkt: Commit $sha"
  elif [[ -n $fehler ]]; then
    echo "nicht prüfbar Endpunkt $endpunkt (Commit $sha$(hinweis))"
  else
    echo "läuft Endpunkt $endpunkt: Commit $sha ohne den Merge"
  fi
}

if [[ -n $endpunkt ]]; then
  tmp_dir=$(mktemp -d)
  trap 'rm -rf "$tmp_dir"' EXIT
  endpunkt_pruefen
  exit 0
fi

if ! hole repo_json api "repos/$repo"; then
  echo "nicht prüfbar Repo $repo nicht lesbar (gh api repos/$repo gescheitert)"
  exit 0
fi
default_branch=$(jq -r '.default_branch // ""' <<<"$repo_json")
if [[ -z $default_branch ]]; then
  echo "nicht prüfbar Default-Branch von $repo unbekannt"
  exit 0
fi

laeufe_pruefen
commits_pruefen
umgebungen_fristen

ergebnis=$(urteil)
art=${ergebnis%%$'\t'*}
text=${ergebnis#*$'\t'}
case $art in
  live)
    if [[ -n $fehler ]]; then
      echo "nicht prüfbar Abfrage gescheitert, sonst live: $text$(hinweis)"
    else
      echo "live $text"
    fi ;;
  laeuft) echo "läuft $text$(hinweis)" ;;
  rot) echo "rot $text$(hinweis)" ;;
  *)
    if [[ $n_workflows -gt 0 ]]; then
      was="kein Deploy-Lauf (${workflows[*]})"
    else
      was="kein Deploy-Workflow genannt oder gefunden"
    fi
    echo "nicht prüfbar $was, kein Deployment, kein Deploy-Status zum Merge $merge$(hinweis)" ;;
esac
exit 0
