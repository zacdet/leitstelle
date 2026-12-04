#!/usr/bin/env bash
# abnahme.sh: mechanische Signale gemergter PRs für die Abnahme eines Einsatzes.
# Nur lesend (gh, jq). Aufruf: abnahme.sh <owner/repo> <PR-Nummer> [<PR-Nummer> ...]
# Ausgabe: Markdown auf stdout. Exit 0 nach vollem Lauf, 2 bei falschem Aufruf, sonst Fehler von gh.
# Grenzen der Schattenstufe per Umgebung: ABNAHME_ZEILEN_AUTO (Standard 150).
set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Aufruf: $0 <owner/repo> <PR-Nummer> [<PR-Nummer> ...]" >&2
  exit 2
fi
for werkzeug in gh jq; do
  command -v "$werkzeug" >/dev/null || { echo "$werkzeug fehlt" >&2; exit 2; }
done

repo=$1
shift
zeilen_auto=${ABNAHME_ZEILEN_AUTO:-150}

# Dateien, deren Löschung ein Test-Signal ist.
re_test='(^|/)(__tests__|tests?|e2e|spec)/|\.(test|spec)\.[cm]?[jt]sx?$|_test\.(go|py)$|(^|/)test_[^/]*\.py$'
# Neue Zeilen, die eine Prüfung abschalten.
re_ausnahme='eslint-disable|@ts-ignore|@ts-expect-error|@ts-nocheck|#[[:space:]]*noqa|#[[:space:]]*type:[[:space:]]*ignore'
re_abschalten='(^|[^[:alnum:]_])(it|test|describe)\.(skip|only|todo)\(|(^|[^[:alnum:]_])x(it|describe)\('
# Lockfiles und Manifeste.
re_lock='(^|/)(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?|poetry\.lock|Pipfile\.lock|go\.sum|Cargo\.lock|Gemfile\.lock|composer\.lock)$'
re_manifest='(^|/)(package\.json|requirements[^/]*\.txt|pyproject\.toml|Pipfile|go\.mod|Cargo\.toml|Gemfile|composer\.json)$'
re_version_zeile='^\+[[:space:]]*"[^"]+"[[:space:]]*:[[:space:]]*"(\^|~|>|<|=|[0-9]|workspace:|npm:|file:|link:|git)'
# Pfade, die nie ohne volle Abnahme durchgehen (Schattenstufe "voll").
re_voll='(^|/)(\.github|\.claude|supabase|migrations?|docs/adr)/|\.sql$|(^|/)(CLAUDE|AGENTS)\.md$|(^|/)(eslint\.config\.[^/]+|\.eslintrc[^/]*|tsconfig[^/]*\.json|vitest\.config\.[^/]+|jest\.config\.[^/]+|playwright\.config\.[^/]+|Dockerfile|docker-compose[^/]*\.ya?ml)$'
# Feste PR-Abschnitte, die die Abnahme liest.
abschnitte=("Abweichungen" "Zur Abnahme" "Nicht geprüft")

signale=()
voll_gruende=()
kurz_gruende=()
zeilen_gesamt=0
tabelle=""
abschnitt_text=""

kuerzen() { cut -c1-120; }

abschnitt_aus() { # $1 Text, $2 Überschrift: Inhalt bis zur nächsten Überschrift
  awk -v kopf="$2" '
    BEGIN { kopf = tolower(kopf) }
    /^#{2,3}[[:space:]]/ {
      h = tolower($0); sub(/^#+[[:space:]]+/, "", h); sub(/[[:space:]]+$/, "", h)
      if (drin) exit
      if (h == kopf) { drin = 1; gefunden = 1; next }
    }
    drin { print }
    END { if (!gefunden) print "__FEHLT__" }
  ' <<<"$1"
}

for n in "$@"; do
  pr=$(gh pr view "$n" -R "$repo" --json number,title,state,body,mergeCommit,headRefOid,baseRefName,additions,deletions,statusCheckRollup)
  titel=$(jq -r .title <<<"$pr" | kuerzen)
  zustand=$(jq -r .state <<<"$pr")
  zeilen=$(jq -r '.additions + .deletions' <<<"$pr")
  zeilen_gesamt=$((zeilen_gesamt + zeilen))

  if [[ $zustand != MERGED ]]; then
    signale+=("#$n: nicht gemergt ($zustand)")
    tabelle+="| #$n | $titel | – | – | $zeilen |"$'\n'
    continue
  fi

  # Basis beim Merge: erster Elternteil des Merge-Commits = Stand des Ziel-Branches beim Merge
  # (Squash- und Merge-Commit). behind_by > 0 heißt: der PR-Kopf kannte diesen Stand nicht.
  merge_sha=$(jq -r .mergeCommit.oid <<<"$pr")
  kopf_sha=$(jq -r .headRefOid <<<"$pr")
  ziel=$(jq -r .baseRefName <<<"$pr")
  eltern=$(gh api "repos/$repo/commits/$merge_sha" --jq '.parents[0].sha')
  hinter=$(gh api "repos/$repo/compare/$eltern...$kopf_sha" --jq .behind_by)
  if [[ $hinter == 0 ]]; then
    basis="aktuell"
  else
    basis="**$hinter hinter $ziel**"
    signale+=("#$n: gemergt ohne aktuelle Basis ($hinter Commit(s) hinter $ziel beim Merge)")
  fi

  # CI am PR-Kopf.
  ci=$(jq -r '[.statusCheckRollup[]? | (.conclusion // .state // "UNBEKANNT")] | if length == 0 then "keine" else (group_by(.) | map("\(.[0]) \(length)") | join(", ")) end' <<<"$pr")
  ci_rot=$(jq -r '[.statusCheckRollup[]? | (.conclusion // .state // "UNBEKANNT") | select(. != "SUCCESS" and . != "SKIPPED" and . != "NEUTRAL")] | length' <<<"$pr")
  if [[ $ci == keine ]]; then
    signale+=("#$n: keine CI-Prüfung am PR-Kopf")
  elif [[ $ci_rot != 0 ]]; then
    signale+=("#$n: CI am PR-Kopf nicht grün ($ci)")
  fi
  tabelle+="| #$n | $titel | $basis | $ci | $zeilen |"$'\n'

  # Dateien und neue Zeilen.
  dateien=$(gh api --paginate "repos/$repo/pulls/$n/files?per_page=100" --jq '.[]' | jq -s '.')
  while IFS= read -r datei; do
    name=$(jq -r .filename <<<"$datei")
    status=$(jq -r .status <<<"$datei")
    if [[ $status == removed && $name =~ $re_test ]]; then
      signale+=("#$n: Testdatei gelöscht: $name")
    fi
    if [[ $name =~ $re_lock ]]; then
      signale+=("#$n: Lockfile geändert: $name")
    fi
    if [[ $name =~ $re_voll ]]; then
      voll_gruende+=("#$n $name")
    fi
    if ! jq -e 'has("patch")' <<<"$datei" >/dev/null; then
      if [[ $status != removed ]]; then
        voll_gruende+=("#$n $name: Diff nicht lesbar")
      fi
      continue
    fi
    neu=$(jq -r .patch <<<"$datei" | grep -E '^\+' | grep -vE '^\+\+\+' || true)
    [[ -z $neu ]] && continue
    while IFS= read -r zeile; do
      signale+=("#$n: neue Ausnahme in $name: $(sed -E 's/^\+[[:space:]]*//' <<<"$zeile" | kuerzen)")
    done < <(grep -E "$re_ausnahme" <<<"$neu" || true)
    while IFS= read -r zeile; do
      signale+=("#$n: Test abgeschaltet in $name: $(sed -E 's/^\+[[:space:]]*//' <<<"$zeile" | kuerzen)")
    done < <(grep -E "$re_abschalten" <<<"$neu" || true)
    if [[ $name =~ $re_manifest ]] && grep -qE "$re_version_zeile" <<<"$neu"; then
      signale+=("#$n: Abhängigkeit neu oder geändert in $name")
    fi
  done < <(jq -c '.[]' <<<"$dateien")

  # Feste Abschnitte aus dem PR-Text.
  rumpf=$(jq -r '.body // ""' <<<"$pr")
  for kopf in "${abschnitte[@]}"; do
    inhalt=$(abschnitt_aus "$rumpf" "$kopf")
    if [[ $inhalt == "__FEHLT__" ]]; then
      voll_gruende+=("#$n ohne Abschnitt „$kopf“")
      continue
    fi
    sauber=$(grep -vE '^[[:space:]]*$' <<<"$inhalt" || true)
    eintraege=$(grep -viE '^[[:space:]]*[-*]?[[:space:]]*(keine?|nichts|–|-)\.?[[:space:]]*$' <<<"$sauber" || true)
    if [[ -n $eintraege ]]; then
      kurz_gruende+=("#$n „$kopf“")
      abschnitt_text+="### #$n $kopf"$'\n'"$(head -n 12 <<<"$sauber")"$'\n\n'
    fi
  done
done

echo "# Abnahme-Signale: $repo, PR $*"
echo
echo "| PR | Titel | Basis beim Merge | CI am PR-Kopf | Zeilen |"
echo "| --- | --- | --- | --- | --- |"
printf '%s' "$tabelle"
echo
echo "## Signale (${#signale[@]})"
echo
if [[ ${#signale[@]} -eq 0 ]]; then
  echo "keine"
else
  printf -- '- %s\n' "${signale[@]}"
fi
echo
echo "## Abschnitte aus den PRs"
echo
if [[ -z $abschnitt_text ]]; then
  echo "keine Einträge unter ${abschnitte[*]}"
  echo
else
  printf '%s' "$abschnitt_text"
fi

if [[ ${#signale[@]} -gt 0 || ${#voll_gruende[@]} -gt 0 ]]; then
  stufe=voll
elif [[ ${#kurz_gruende[@]} -gt 0 || $zeilen_gesamt -gt $zeilen_auto ]]; then
  stufe=kurz
else
  stufe=auto
fi
echo "## Schattenstufe: $stufe (nur zur Messung, ändert nichts)"
echo
echo "- Zeilen gesamt: $zeilen_gesamt (auto bis $zeilen_auto)"
if [[ ${#voll_gruende[@]} -gt 0 ]]; then
  printf -- '- voll wegen: %s\n' "${voll_gruende[@]}"
fi
if [[ ${#kurz_gruende[@]} -gt 0 ]]; then
  printf -- '- kurz wegen: %s\n' "${kurz_gruende[@]}"
fi
