#!/usr/bin/env bash
# abnahme.sh: mechanische Signale gemergter PRs für die Abnahme eines Einsatzes.
# Nur lesend (gh, jq). Aufruf: abnahme.sh [--offen] <owner/repo> <PR-Nummer> [<PR-Nummer> ...]
# --offen: offene PRs vor dem Merge (Tor für „Merge mit Jev“); ohne: gemergte PRs nach dem Merge.
# Ausgabe: Markdown auf stdout. Exit 0 nach vollem Lauf, 2 bei falschem Aufruf, sonst Fehler von gh.
# Grenzen der Schattenstufe per Umgebung: ABNAHME_ZEILEN_AUTO (Standard 150).
# CI am PR-Kopf: je Prüfung zählt nur der jüngste Lauf. Ein roter Check, der nicht aus einem
# Actions-Workflow kommt (externe App) und nicht required ist, ist nur ein Hinweis (Stufe kurz).
# Required: aus gh pr checks --required (geht mit Leserecht), sonst aus Branch-Schutz und Rulesets.
# Merge-Arten: Merge-Commit, Squash und Rebase. Rebase gilt nur, wenn der Merge-Commit die Kopfzeile
# des letzten PR-Commits trägt, kein „(#n)“ enthält und der PR mehr als einen Commit hat.
# Rückstand beim Merge ist nur dann ein Signal, wenn seither gemergte Dateien ein Paket des PRs
# berühren (gemeinsame Pakete nach paket.sh, wie die Merge-Regel der Leitstelle). Liegt ein lokaler
# Klon des Repos vor (ABNAHME_KLON, sonst der aktuelle Ordner, wenn dessen origin auf <owner/repo>
# zeigt), kommen die Workspace-Angaben aus origin/<Ziel-Branch> des PRs (sonst nach paket.sh) und die
# seither gemergten Dateien aus git (ohne fetch; fehlt ein Commit lokal, aus der API), sonst beides
# aus der GitHub-API.
# Die Zeilen „Nur in der CI: …“ und „Externer Check rot: <Name> <Link>“ nach dem letzten Abschnitt
# (umsetzen, Schritt 6) landen im Text von „Nicht geprüft“, zählen dort aber nicht als Eintrag; jede
# andere Zeile dort zählt.
set -euo pipefail

offen=false
if [[ ${1:-} == --offen ]]; then
  offen=true
  shift
fi
if [[ $# -lt 2 ]]; then
  echo "Aufruf: $0 [--offen] <owner/repo> <PR-Nummer> [<PR-Nummer> ...]" >&2
  exit 2
fi
for werkzeug in gh jq; do
  command -v "$werkzeug" >/dev/null || { echo "$werkzeug fehlt" >&2; exit 2; }
done

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo=$1
shift
zeilen_auto=${ABNAHME_ZEILEN_AUTO:-150}

# Dateien, deren Löschung ein Test-Signal ist.
re_test='(^|/)(__tests__|tests?|e2e|spec)/|\.(test|spec)\.[cm]?[jt]sx?$|_test\.(go|py)$|(^|/)test_[^/]*\.py$'
# Neue Zeilen, die eine Prüfung abschalten.
re_ausnahme='eslint-disable|@ts-ignore|@ts-expect-error|@ts-nocheck|#[[:space:]]*noqa|#[[:space:]]*type:[[:space:]]*ignore'
re_abschalten='(^|[^[:alnum:]_])(it|test|describe)(\.(describe|concurrent|serial|parallel|each))?\.(skip|only|fixme|todo|skipIf|runIf)[.(]|(^|[^[:alnum:]_])[xf](it|test|describe)\('
# Lockfiles; in JSON-Manifesten Zeilen mit Versionsangabe (ohne die eigenen Felder version/engines).
# Andere Manifeste deckt die Lockfile-Erkennung ab.
re_lock='(^|/)(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?|deno\.lock|poetry\.lock|Pipfile\.lock|go\.sum|Cargo\.lock|Gemfile\.lock|composer\.lock)$'
re_manifest='(^|/)(package\.json|composer\.json|deno\.jsonc?|import_map\.json)$'
# Deno-Manifeste: dort sind auch jsr:- und https:-Adressen Versionsangaben.
re_deno_manifest='(^|/)(deno\.jsonc?|import_map\.json)$'
re_version_zeile='^\+[[:space:]]*"[^"]+"[[:space:]]*:[[:space:]]*"(\^|~|>|<|=|\*|[0-9]|workspace:|npm:|jsr:|file:|link:|git|catalog:|latest)'
re_version_zeile_deno='^\+[[:space:]]*"[^"]+"[[:space:]]*:[[:space:]]*"(npm:|jsr:|https?:)'
re_eigenes_feld='^\+[[:space:]]*"(version|node|npm|pnpm|yarn|bun|php|\$schema)"[[:space:]]*:'
# Pfade, die nie ohne volle Abnahme durchgehen (Schattenstufe "voll"): Daten, Leitplanken (auch
# docs/agent*/, Baselines und Ausnahmelisten der Scanner), Tore.
re_voll='(^|/)(\.github|\.claude|\.husky|\.lefthook|\.githooks|supabase|migrations?|docs/adr|docs/agent[^/]*)/|^(hooks|skills)/|\.sql$|(^|/)(CLAUDE|AGENTS)\.md$|(^|/)(eslint\.config\.[^/]+|\.eslintrc[^/]*|\.eslintignore|\.prettierrc[^/]*|prettier\.config\.[^/]+|biome\.jsonc?|turbo\.json|lefthook\.ya?ml|\.pre-commit-config\.ya?ml|tsconfig[^/]*\.json|vitest\.config\.[^/]+|jest\.config\.[^/]+|playwright\.config\.[^/]+|Dockerfile|docker-compose[^/]*\.ya?ml|[^/]*baseline[^/]*\.json|\.gitleaksignore|\.trivyignore[^/]*|\.?osv-scanner[^/]*\.(toml|ya?ml|json))$'
# Nur für --offen: was ohne Menschen gemergt werden darf (Quellcode), und was darin trotzdem voll ist.
re_quelle='^(apps/[^/]+/(src|app|components|lib|pages)|packages/[^/]+/src)/'
re_offen_voll='(^|/)\.|(^|/)scripts/|(^|/)[^/]*\.config\.[^/]+$|(^|/)[^/]*(setup|workspace|projects)[^/]*\.[cm]?[jt]sx?$'
# Zeilen in Manifesten, die einen Prüfbefehl ändern (hinzugefügt oder entfernt).
re_skript_zeile='^[+-][[:space:]]*"(lint|test|type-?check|typecheck|check|build|ci|e2e|verify|(pre|post)(install|test|build|lint|commit|push|pare|pack|publish))(:[^"]*)?"[[:space:]]*:'
# Feste PR-Abschnitte, die die Abnahme liest.
abschnitte=("Abweichungen" "Zur Abnahme" "Nicht geprüft")
# Zeilen nach den Abschnitten (umsetzen, Schritt 6), die unter „Nicht geprüft“ nicht zählen; der
# externe Check nur mit Link.
re_nach_abschnitten='^[[:space:]]*([-*][[:space:]]*)?(\*\*)?(Nur in der CI(\*\*)?:|Externer Check rot(\*\*)?:.*https?://)'

signale=()
koepfe=()
voll_gruende=()
kurz_gruende=()
hinweise=()
zeilen_gesamt=0
tabelle=""
abschnitt_text=""

kuerzen() { cut -c1-120; }

# paket_globs_laden, paket_globs_aus_text, paket_gemeinsam, paket_ziel_pfade
# shellcheck source=paket.sh
source "$hier/paket.sh"

klon=${ABNAHME_KLON:-}
if [[ -z $klon ]] && top=$(git rev-parse --show-toplevel 2>/dev/null); then
  url=$(git -C "$top" remote get-url origin 2>/dev/null || true)
  url=$(printf '%s' "${url%/}" | tr '[:upper:]' '[:lower:]'); url=${url%.git}
  [[ $url == *[/:]"$(printf '%s' "$repo" | tr '[:upper:]' '[:lower:]')" ]] && klon=$top
fi

roh() { # $1 Pfad, $2 Ref: Datei aus dem Repo über die API, leer wenn es sie nicht gibt
  local t
  t=$(gh api "repos/$repo/contents/$1?ref=$2" -H 'Accept: application/vnd.github.raw' 2>/dev/null) || t=""
  printf '%s' "$t"
}

globs_fuer=""     # Ziel-Branch, für den die Workspace-Angaben geladen sind
globs_laden() { # $1 Ziel-Branch: Workspace-Angaben für paket, einmal je Ziel-Branch; nicht in einer
  # Subshell aufrufen, sonst gehen die Angaben verloren
  [[ $globs_fuer == "$1" ]] && return 0
  globs_fuer=$1
  if [[ -n $klon ]]; then
    paket_globs_laden "origin/$1" "$klon" 2>/dev/null || paket_globs_laden "$klon" || paket_globs_aus_text "" ""
  else
    paket_globs_aus_text "$(roh pnpm-workspace.yaml "$1")" "$(roh package.json "$1")"
  fi
}

# Prüfungen am PR-Kopf aus statusCheckRollup: je (Workflow, Name bzw. Kontext) der zuletzt gestartete
# Lauf. Ergebnis: conclusion, sonst state (Commit-Status), sonst status (läuft noch: rot). Zeiten
# „0001-…“ (noch nicht gestartet) gelten als leer; ein Lauf ohne Startzeit und ohne Ergebnis
# (weder conclusion noch state) gilt als der jüngste.
jq_pruefungen='def ergebnis: if (.conclusion // "") != "" then .conclusion elif (.state // "") != "" then .state else (.status // "UNBEKANNT") end;
  def zeit: (. // "") | if startswith("0001-") then "" else . end;
  [.statusCheckRollup[]?]
  | group_by([(.workflowName // ""), (.name // .context // "")])
  | map(max_by([
          (if ((.startedAt | zeit) == "" and (.createdAt | zeit) == ""
               and (.conclusion // "") == "" and (.state // "") == "") then 1 else 0 end),
          ((.startedAt | zeit) as $s | if $s != "" then $s else (.createdAt | zeit) end),
          (.completedAt | zeit)])
        | {name: (.name // .context // ""), workflow: (.workflowName // ""), e: ergebnis}
        | .rot = (.e != "SUCCESS" and .e != "SKIPPED" and .e != "NEUTRAL"))'

alle_pflicht="(alle)"
pflicht_fuer=""    # Ziel-Branch, für den pflicht_wert gilt (ein Branch je Lauf genügt fast immer)
pflicht_wert=""
pflicht=""         # von pflicht_am_pr gesetzt
pflicht_am_pr() { # $1 PR-Nummer, $2 Ziel-Branch: setzt pflicht auf die Required Checks des PRs, eine
  # Zeile je Name, leer wenn keiner required ist, „(alle)“ wenn unbekannt. Ein JSON-Array von
  # gh pr checks --required ist die Antwort, gleich mit welchem Exit; „no required checks reported“
  # heißt keiner; alles andere fällt auf pflicht_kontexte zurück (einmal je Ziel-Branch). Nicht in
  # einer Subshell aufrufen, sonst geht der Rückfall-Wert verloren.
  local antwort
  antwort=$(gh pr checks "$1" -R "$repo" --required --json name 2>&1 || true)
  if jq -e 'type == "array"' <<<"$antwort" >/dev/null 2>&1; then
    pflicht=$(jq -r '.[].name' <<<"$antwort")
  elif grep -qF 'no required checks reported' <<<"$antwort"; then
    pflicht=""
  else
    if [[ $pflicht_fuer != "$2" ]]; then
      pflicht_wert=$(pflicht_kontexte "$2" || echo "$alle_pflicht")
      pflicht_fuer=$2
    fi
    pflicht=$pflicht_wert
  fi
}
pflicht_kontexte() { # $1 Ziel-Branch: Required Checks aus Branch-Schutz und Rulesets, eine Zeile je
  # Name, leer wenn keiner required ist. 404 „Branch not protected“ und eine leere Ruleset-Liste
  # heißen: nichts required. Exit 1 bei jedem anderen Fehler einer der beiden Abfragen (403, Branch
  # nicht gefunden, Netz); dann gelten alle Prüfungen als required.
  local antwort klassisch="" regeln=""
  # Bei einem Fehler schreibt gh den JSON-Text der Antwort auf stdout; deshalb jq erst nach Erfolg.
  if antwort=$(gh api "repos/$repo/branches/$1/protection/required_status_checks" 2>&1); then
    klassisch=$(jq -r '.contexts[]?' <<<"$antwort") || return 1
  elif ! grep -qF 'Branch not protected (HTTP 404)' <<<"$antwort"; then
    return 1
  fi
  antwort=$(gh api "repos/$repo/rules/branches/$1" 2>&1) || return 1
  regeln=$(jq -r '.[] | select(.type == "required_status_checks") | .parameters.required_status_checks[].context' <<<"$antwort") || return 1
  printf '%s\n%s\n' "$klassisch" "$regeln" | grep -v '^$' | sort -u || true
}

abschnitt_aus() { # $1 Text, $2 Überschrift: siehe abschnitt.awk
  awk -v kopf="$2" -f "$hier/abschnitt.awk" <<<"$1"
}

basis_beim_merge() { # $1 Merge-SHA, $2 PR-Nummer, $3 Zahl der PR-Commits, $4 Kopfzeile des letzten
  # PR-Commits: Stand des Ziels beim Merge
  local daten eltern_zahl kopfzeile sha i letzte=${4%…}  # gh kürzt lange Kopfzeilen mit „…“
  daten=$(gh api "repos/$repo/commits/$1" --jq '"\(.parents | length) \(.parents[0].sha)\t\(.commit.message | split("\n")[0])"')
  eltern_zahl=${daten%% *}
  sha=${daten#* }; kopfzeile=${sha#*$'\t'}; sha=${sha%%$'\t'*}
  # Merge-Commit (2 Eltern) oder Squash: erster Elternteil ist der Stand des Ziels. Rebase nur, wenn
  # der Merge-Commit die Kopfzeile des letzten PR-Commits trägt und kein „(#n)“.
  if [[ $eltern_zahl -ge 2 || $kopfzeile == *"(#$2)"* || $3 -le 1 || -z $letzte || $kopfzeile != "$letzte"* ]]; then
    echo "$sha"
    return
  fi
  # Rebase-Merge: die PR-Commits liegen einzeln auf dem Ziel; $3 Schritte zurück.
  sha=$1
  for ((i = 0; i < $3; i++)); do
    sha=$(gh api "repos/$repo/commits/$sha" --jq '.parents[0].sha')
  done
  echo "$sha"
}

for n in "$@"; do
  pr=$(gh pr view "$n" -R "$repo" --json number,title,state,body,mergeCommit,headRefOid,baseRefName,additions,deletions,statusCheckRollup,commits)
  titel=$(jq -r .title <<<"$pr" | kuerzen)
  zustand=$(jq -r .state <<<"$pr")
  zeilen=$(jq -r '.additions + .deletions' <<<"$pr")
  zeilen_gesamt=$((zeilen_gesamt + zeilen))

  soll=MERGED
  $offen && soll=OPEN
  if [[ $zustand != "$soll" ]]; then
    signale+=("#$n: Zustand $zustand statt $soll")
    tabelle+="| #$n | $titel | – | – | $zeilen |"$'\n'
    continue
  fi

  dateien=$(gh api --paginate "repos/$repo/pulls/$n/files?per_page=100" --jq '.[]' | jq -s '.')

  if $offen; then
    # Vor dem Merge prüft die Leitstelle die Basis selbst (Merge-Bedingung 2).
    basis="offen"
    koepfe+=("#$n: $(jq -r .headRefOid <<<"$pr")")
  else
    # Basis beim Merge: Stand des Ziel-Branches direkt vor dem Merge (basis_beim_merge).
    # behind_by > 0 heißt: der PR-Kopf kannte diesen Stand nicht.
    merge_sha=$(jq -r .mergeCommit.oid <<<"$pr")
    kopf_sha=$(jq -r .headRefOid <<<"$pr")
    ziel=$(jq -r .baseRefName <<<"$pr")
    eltern=$(basis_beim_merge "$merge_sha" "$n" "$(jq -r '.commits | length' <<<"$pr")" \
      "$(jq -r '.commits[-1].messageHeadline // ""' <<<"$pr")")
    hinter=$(gh api "repos/$repo/compare/$eltern...$kopf_sha" --jq .behind_by)
    if [[ $hinter == 0 ]]; then
      basis="aktuell"
    else
      # Was seit der gemeinsamen Basis auf dem Ziel dazukam, gegen die Pakete des PRs
      # (paket_gemeinsam). Umbenennungen zählen mit beiden Pfaden. Ohne lokalen Klon aus der API; ab
      # 300 Dateien kürzt GitHub die Liste: dann gilt jedes Paket des PRs als gemeinsam.
      globs_laden "$ziel"
      pr_pfade=$(jq -r '.[] | .filename, (.previous_filename // empty)' <<<"$dateien")
      if [[ -z $klon ]] || ! ziel_liste=$(paket_ziel_pfade "$klon" "$kopf_sha" "$eltern"); then
        ziel_liste=$(gh api "repos/$repo/compare/$kopf_sha...$eltern" \
          --jq '.files as $f | if ($f | length) >= 300 then "(unvollständig)" else ($f[] | .filename, (.previous_filename // empty)) end')
      fi
      gemeinsam=$(paket_gemeinsam "$pr_pfade" "$ziel_liste" | paste -sd, -)
      unvollstaendig=""
      if grep -qx '(unvollständig)' <<<"$ziel_liste"; then unvollstaendig=", Liste unvollständig"; fi
      if [[ -n $gemeinsam ]]; then
        basis="**$hinter hinter $ziel, gemeinsam: $gemeinsam$unvollstaendig**"
        signale+=("#$n: gemergt ohne aktuelle Basis ($hinter Commit(s) hinter $ziel), gemeinsames Paket: $gemeinsam$unvollstaendig")
      else
        basis="$hinter hinter $ziel, Pakete getrennt"
      fi
    fi
  fi

  # CI am PR-Kopf: je Prüfung (Workflow, Name) nur der jüngste Lauf; ein überholter CANCELLED zählt
  # nicht. Rot aus einem Actions-Workflow ist immer „CI nicht grün“. Rot von außerhalb (leerer
  # Workflow, etwa eine App) nur, wenn die Prüfung required ist; sonst ein Hinweis.
  pruefungen=$(jq -c "$jq_pruefungen" <<<"$pr")
  ci=$(jq -r 'if length == 0 then "keine" else ([.[].e] | group_by(.) | map("\(.[0]) \(length)") | join(", ")) end' <<<"$pruefungen")
  ci_rot=$(jq -r '[.[] | select(.rot and .workflow != "")] | length' <<<"$pruefungen")
  extern_rot=$(jq -r '.[] | select(.rot and .workflow == "") | .name' <<<"$pruefungen")
  extern_frei=()
  if [[ -n $extern_rot ]]; then
    pflicht_am_pr "$n" "$(jq -r .baseRefName <<<"$pr")"
    while IFS= read -r name; do
      if [[ $pflicht == "$alle_pflicht" ]] || grep -qxF -- "$name" <<<"$pflicht"; then
        ci_rot=$((ci_rot + 1))
      else
        extern_frei+=("$name")
      fi
    done <<<"$extern_rot"
  fi
  if [[ $ci == keine ]]; then
    signale+=("#$n: keine CI-Prüfung am PR-Kopf")
  elif [[ $ci_rot != 0 ]]; then
    signale+=("#$n: CI am PR-Kopf nicht grün ($ci)")
  fi
  if [[ ${#extern_frei[@]} -gt 0 ]]; then
    hinweise+=("#$n: externer Check rot, nicht required: $(printf '%s, ' "${extern_frei[@]}" | sed 's/, $//')")
    kurz_gruende+=("#$n externer Check rot")
  fi
  tabelle+="| #$n | $titel | $basis | $ci | $zeilen |"$'\n'

  # Dateien und neue Zeilen.
  while IFS= read -r datei; do
    name=$(jq -r .filename <<<"$datei")
    alt=$(jq -r '.previous_filename // empty' <<<"$datei")
    status=$(jq -r .status <<<"$datei")
    if [[ $status == removed && $name =~ $re_test ]]; then
      signale+=("#$n: Testdatei gelöscht: $name")
    fi
    if [[ $status == renamed && $alt =~ $re_test && ! $name =~ $re_test ]]; then
      signale+=("#$n: Testdatei umbenannt zu Nicht-Test: $alt → $name")
    fi
    if [[ $name =~ $re_lock ]]; then
      signale+=("#$n: Lockfile geändert: $name")
    fi
    for pfad in "$name" ${alt:+"$alt"}; do
      if [[ $pfad =~ $re_voll ]]; then
        voll_gruende+=("#$n $pfad")
      elif $offen && [[ ! $pfad =~ $re_quelle || $pfad =~ $re_offen_voll ]]; then
        # Vor einem Merge ohne Menschen nur Quellcode unter apps/<x>/ bzw. packages/<x>/, ohne
        # Punktdateien, Konfiguration und Skripte.
        voll_gruende+=("#$n $pfad (kein Quellcode unter apps/packages)")
      fi
    done
    if $offen && [[ $status == renamed ]]; then
      voll_gruende+=("#$n $alt → $name: umbenannt")
    fi
    if ! jq -e 'has("patch")' <<<"$datei" >/dev/null; then
      if [[ $status != removed ]]; then
        voll_gruende+=("#$n $name: Diff nicht lesbar")
      fi
      continue
    fi
    # grep -q liest aus einem Here-String, nicht aus einer Pipe: unter pipefail ließe sein früher
    # Ausstieg die Pipe scheitern (SIGPIPE beim Schreiber).
    patch=$(jq -r .patch <<<"$datei")
    if [[ $name =~ $re_manifest ]] && grep -qE "$re_skript_zeile" <<<"$patch"; then
      voll_gruende+=("#$n $name: Prüfbefehl unter scripts geändert")
    fi
    neu=$(grep -E '^\+' <<<"$patch" | grep -vE '^\+\+\+' || true)
    [[ -z $neu ]] && continue
    while IFS= read -r zeile; do
      signale+=("#$n: neue Ausnahme in $name: $(sed -E 's/^\+[[:space:]]*//' <<<"$zeile" | kuerzen)")
    done < <(grep -E "$re_ausnahme" <<<"$neu" || true)
    while IFS= read -r zeile; do
      signale+=("#$n: Test abgeschaltet in $name: $(sed -E 's/^\+[[:space:]]*//' <<<"$zeile" | kuerzen)")
    done < <(grep -E "$re_abschalten" <<<"$neu" || true)
    re_version=$re_version_zeile
    [[ $name =~ $re_deno_manifest ]] && re_version="$re_version_zeile|$re_version_zeile_deno"
    if [[ $name =~ $re_manifest ]] && grep -qE "$re_version" <<<"$(grep -vE "$re_eigenes_feld" <<<"$neu" || true)"; then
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
    eintraege=$(grep -viE '^[[:space:]]*[-*]?[[:space:]]*[„"`'"'"']?(keine?|nichts|–|-)[“"`'"'"']?\.?[[:space:]]*$' <<<"$sauber" || true)
    if [[ $kopf == "Nicht geprüft" ]]; then
      eintraege=$(grep -vE "$re_nach_abschnitten" <<<"$eintraege" || true)
    fi
    if [[ -n $eintraege ]]; then
      kurz_gruende+=("#$n „$kopf“")
      abschnitt_text+="### #$n $kopf"$'\n'"$(head -n 12 <<<"$sauber")"$'\n\n'
    fi
  done
done

if $offen; then
  echo "# Merge-Signale (offen): $repo, PR $*"
else
  echo "# Abnahme-Signale: $repo, PR $*"
fi
echo
echo "| PR | Titel | Basis beim Merge | CI am PR-Kopf | Zeilen |"
echo "| --- | --- | --- | --- | --- |"
printf '%s' "$tabelle"
echo
if [[ ${#koepfe[@]} -gt 0 ]]; then
  printf -- '- Kopf %s\n' "${koepfe[@]}"
  echo
fi
echo "## Signale (${#signale[@]})"
echo
if [[ ${#signale[@]} -eq 0 ]]; then
  echo "keine"
else
  printf -- '- %s\n' "${signale[@]}"
fi
echo
if [[ ${#hinweise[@]} -gt 0 ]]; then
  echo "## Hinweise (${#hinweise[@]})"
  echo
  printf -- '- %s\n' "${hinweise[@]}"
  echo
fi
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
if $offen; then
  echo "## Stufe: $stufe (Tor für „Merge mit Jev“: nur auto)"
else
  echo "## Schattenstufe: $stufe (nur zur Messung, ändert nichts)"
fi
echo
echo "- Zeilen gesamt: $zeilen_gesamt (auto bis $zeilen_auto)"
if [[ ${#voll_gruende[@]} -gt 0 ]]; then
  printf -- '- voll wegen: %s\n' "${voll_gruende[@]}"
fi
if [[ ${#kurz_gruende[@]} -gt 0 ]]; then
  printf -- '- kurz wegen: %s\n' "${kurz_gruende[@]}"
fi
