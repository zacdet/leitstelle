#!/usr/bin/env bash
# paket.sh: Paket eines Pfads und gemeinsame Pakete nach der Merge-Regel der Leitstelle
# (Merge-Bedingung 2 in SKILL.md, Basis-Signal in abnahme.sh). Nur lesend, kein fetch.
#
# Aufruf: paket.sh <Quelle> < Pfade                  je Zeile ein Pfad rein, je Pfad ein Paket raus
#         paket.sh <Quelle> --gemeinsam <Datei> < Pfade
#           <Datei>: Pfade des PRs, stdin: seit der Basis auf dem Ziel geänderte Pfade (je Zeile
#           einer); raus: die gemeinsamen Pakete, je Zeile eines, sortiert
#         paket.sh - --dateien <Datei> < Pfade
#           wie --gemeinsam, aber auf Dateiebene (belebtes Repo); raus: die überschneidenden Pfade
#           des PRs, je Zeile einer, sortiert, dazu „(unvollständig)“ bei gekürzter Liste des Ziels
#   <Quelle>: Repo-Ordner (oberste Ebene eines Git-Arbeitsbaums): Workspace-Angaben aus
#     origin/<Default-Branch> (git show; ohne origin/HEAD aus HEAD). Anderer Ordner: aus den Dateien
#     darin. Kein Ordner: Ref im Git-Repo des aktuellen Ordners (z. B. origin/main). „-“: ohne
#     Workspace-Angaben.
# Als Bibliothek: source paket.sh, dann paket_globs_laden <Quelle> [<Repo-Ordner für einen Ref>] oder
#   paket_globs_aus_text "<pnpm-workspace.yaml>" "<package.json>", danach paket <Pfad> bzw.
#   paket_gemeinsam "<Pfade des PRs>" "<Pfade des Ziels>"; dazu paket_ueberschneidung (gleiche
#   Argumente, ohne Globs) und paket_ziel_pfade (unten).
#
# Paket eines Pfads, erste passende Regel gilt:
#   1. der längste passende Workspace-Glob aus pnpm-workspace.yaml (packages, als Block- oder
#      Flow-Liste) oder package.json (workspaces, als Liste oder unter packages); Paket ist der
#      Ordner, auf den er passt (plugins/* → plugins/<x>); eine Klammer {a,b} je Glob wird
#      ausgeschrieben; Einträge mit „!“ zählen nicht,
#   2. apps/<x> bzw. packages/<x>,
#   3. supabase/functions/<x> je Funktion (supabase/functions/_shared ist ein eigenes Paket);
#      alles unter supabase/migrations/ ist das Paket „migrations“,
#   4. der oberste Ordner; Dateien an der Wurzel bilden zusammen „(Wurzel)“.
#
# Gemeinsam ist ein Paket des PRs, das auch ein Pfad des Ziels hat. Dazu die supabase-Regel:
# supabase-weit sind Pfade unter supabase/functions/_shared/ und supabase/migrations/, Dateien direkt
# in supabase/functions/ (etwa deno.json, import_map.json) und supabase/config.toml. Ein
# supabase-weiter Pfad auf einer Seite berührt jeden Pfad unter supabase/functions/ und jeden
# supabase-weiten Pfad der anderen Seite; gemeinsam ist dann das Paket des PR-Pfads. Steht
# „(unvollständig)“ in den Pfaden des Ziels (gekürzte Liste), ist jedes Paket des PRs gemeinsam.
#
# Überschneidung auf Dateiebene (belebtes Repo): ein Pfad des PRs überschneidet sich, wenn er auch
# in den Pfaden des Ziels steht, wenn die supabase-Regel ihn mit einem Pfad des Ziels berührt, oder
# wenn er eine Migration ist und das Ziel auch eine hat. Migration ist ein Pfad mit einem Ordner
# migration/ oder migrations/ (wie in abnahme.sh), alembic/versions/ oder db/migrate/ (Rails): zwei
# Migrationen in verschiedenen Dateien
# hängen über das Schema zusammen, also läuft die CI nach dem Nachziehen noch einmal.
# Exit (CLI): 0, 2 bei falschem Aufruf oder unlesbarem Ref. Test: bash test-paket.sh

PAKET_GLOBS=()

_paket_yaml_globs() { # stdin pnpm-workspace.yaml: Einträge unter packages, je Zeile einer
  awk '
    function eintrag(t) {
      sub(/[[:space:]]+#.*$/, "", t); gsub(/^[[:space:]]+|[[:space:]]+$/, "", t)
      gsub(/^["\047]|["\047]$/, "", t)
      if (t != "") print t
    }
    function flow(text,   i, c, tiefe, q, teil) { # Flow-Liste ohne Klammern: an Kommas außerhalb
      teil = ""; tiefe = 0; q = ""                    # von {} und Anführungszeichen teilen
      for (i = 1; i <= length(text); i++) {
        c = substr(text, i, 1)
        if (q != "") { if (c == q) q = ""; teil = teil c; continue }
        if (c == "\"" || c == "\047") q = c
        else if (c == "{") tiefe++
        else if (c == "}") tiefe--
        else if (c == "," && tiefe == 0) { eintrag(teil); teil = ""; continue }
        teil = teil c
      }
      eintrag(teil)
    }
    liste { # mehrzeilige Flow-Liste bis „]“
      z = $0; sub(/(^|[[:space:]]+)#.*$/, "", z)
      if (z ~ /\][[:space:]]*$/) { sub(/\][[:space:]]*$/, "", z); flow(puffer " " z); liste = 0 }
      else puffer = puffer " " z
      next
    }
    /^packages[[:space:]]*:/ {
      rest = $0; sub(/^packages[[:space:]]*:[[:space:]]*/, "", rest); sub(/(^|[[:space:]]+)#.*$/, "", rest)
      if (rest ~ /^\[/) {
        sub(/^\[/, "", rest)
        if (rest ~ /\][[:space:]]*$/) { sub(/\][[:space:]]*$/, "", rest); flow(rest) }
        else { liste = 1; puffer = rest }
        next
      }
      drin = 1; next
    }
    drin && /^[^[:space:]#-]/ { drin = 0 }
    drin && /^[[:space:]]*-[[:space:]]*/ { t = $0; sub(/^[[:space:]]*-[[:space:]]*/, "", t); eintrag(t) }
  '
}

_paket_json_globs() { # stdin package.json: workspaces (Liste oder {packages: [...]}), je Zeile einer
  command -v jq >/dev/null || return 0
  jq -r '.workspaces? // empty | if type == "array" then .[] elif type == "object" then (.packages // [])[] else empty end
    | select(type == "string")' 2>/dev/null || true
}

paket_globs_aus_text() { # $1 Inhalt pnpm-workspace.yaml, $2 Inhalt package.json (je leer erlaubt)
  local g t re_klammer='^([^{}]*)\{([^{}]*)\}([^{}]*)$'
  local -a teile e
  PAKET_GLOBS=()
  while IFS= read -r g; do
    [[ -z $g || $g == '!'* ]] && continue
    teile=("$g")
    if [[ $g =~ $re_klammer ]]; then
      e=("${BASH_REMATCH[1]}" "${BASH_REMATCH[3]}")
      IFS=, read -r -a teile <<<"${BASH_REMATCH[2]}"
      for ((t = 0; t < ${#teile[@]}; t++)); do teile[t]=${e[0]}${teile[t]}${e[1]}; done
    fi
    for g in ${teile[@]+"${teile[@]}"}; do
      g=${g#./}
      while [[ $g == */ ]]; do g=${g%/}; done
      [[ -n $g ]] && PAKET_GLOBS+=("$g")
    done
  done < <({ printf '%s\n' "${1:-}" | _paket_yaml_globs; printf '%s\n' "${2:-}" | _paket_json_globs; } | sort -u)
  return 0
}

paket_globs_laden() { # $1 Quelle (siehe Aufruf), $2 bei einem Ref: Repo-Ordner (Standard: der
  # aktuelle); Exit 2, wenn der Ref unlesbar ist
  local quelle=$1 ordner=${2:-.} ref top pnpm="" pj=""
  if [[ $quelle == - ]]; then
    PAKET_GLOBS=()
    return 0
  fi
  if [[ -d $quelle ]]; then
    top=$(git -C "$quelle" rev-parse --show-toplevel 2>/dev/null) || top=""
    if [[ -z $top || ! $top -ef $quelle ]]; then
      [[ -r $quelle/pnpm-workspace.yaml ]] && pnpm=$(<"$quelle/pnpm-workspace.yaml")
      [[ -r $quelle/package.json ]] && pj=$(<"$quelle/package.json")
      paket_globs_aus_text "$pnpm" "$pj"
      return 0
    fi
    ordner=$quelle
    ref=$(git -C "$ordner" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null) || ref=HEAD
  else
    ref=$quelle
    git -C "$ordner" rev-parse --verify -q "$ref^{commit}" >/dev/null 2>&1 || { echo "paket.sh: weder Ordner noch Ref: $quelle" >&2; return 2; }
  fi
  pnpm=$(git -C "$ordner" show "$ref:pnpm-workspace.yaml" 2>/dev/null) || pnpm=""
  pj=$(git -C "$ordner" show "$ref:package.json" 2>/dev/null) || pj=""
  paket_globs_aus_text "$pnpm" "$pj"
}

paket() { # $1 Pfad: sein Paket, nach den Regeln im Kopf dieser Datei
  local pfad=$1 g bestes="" beste_n=0 beste_laenge=0 n i passt
  local -a ps gs
  IFS=/ read -r -a ps <<<"$pfad"
  for g in ${PAKET_GLOBS[@]+"${PAKET_GLOBS[@]}"}; do
    IFS=/ read -r -a gs <<<"$g"
    n=${#gs[@]}
    # Nur Dateien in dem Ordner, auf den der Glob passt: der Pfad hat mehr Teile als der Glob.
    [[ ${#ps[@]} -gt $n ]] || continue
    passt=true
    for ((i = 0; i < n; i++)); do
      [[ ${gs[i]} == '**' ]] && gs[i]='*'
      # Ohne Anführungszeichen ist die rechte Seite ein Muster; ein Teil enthält nie „/“.
      # shellcheck disable=SC2053
      if [[ ${ps[i]} != ${gs[i]} ]]; then passt=false; break; fi
    done
    $passt || continue
    if [[ $n -gt $beste_n || ($n -eq $beste_n && ${#g} -gt $beste_laenge) ]]; then
      beste_n=$n
      beste_laenge=${#g}
      bestes=$(IFS=/; echo "${ps[*]:0:n}")
    fi
  done
  if [[ -n $bestes ]]; then
    echo "$bestes"
  elif [[ $pfad =~ ^(apps|packages)/[^/]+/ ]]; then
    echo "${BASH_REMATCH[0]%/}"
  elif [[ $pfad =~ ^supabase/functions/[^/]+/ ]]; then
    echo "${BASH_REMATCH[0]%/}"
  elif [[ $pfad == supabase/migrations/* ]]; then
    echo "migrations"
  elif [[ $pfad == */* ]]; then
    echo "${pfad%%/*}"
  else
    echo "(Wurzel)"
  fi
}

_paket_supabase_weit() { # $1 Pfad: Exit 0, wenn er nach der supabase-Regel supabase-weit ist
  [[ $1 == supabase/functions/_shared/* || $1 == supabase/migrations/* || $1 == supabase/config.toml ||
    $1 =~ ^supabase/functions/[^/]+$ ]]
}

_paket_supabase() { # $1 Pfad: Exit 0, wenn die supabase-Regel ihn berührt (unter supabase/functions/
  # oder supabase-weit)
  [[ $1 == supabase/functions/* ]] || _paket_supabase_weit "$1"
}

paket_gemeinsam() { # $1 Pfade des PRs, $2 Pfade des Ziels (je Zeile einer): gemeinsame Pakete nach
  # der Regel im Kopf dieser Datei, je Zeile eines, sortiert
  local f pr="" ziel="" dazu="" pr_supa="" pr_weit="" ziel_supa=false ziel_weit=false unvollstaendig=false
  while IFS= read -r f; do
    [[ -z $f ]] && continue
    pr+=$(paket "$f")$'\n'
    if _paket_supabase "$f"; then pr_supa+=$(paket "$f")$'\n'; fi
    if _paket_supabase_weit "$f"; then pr_weit+=$(paket "$f")$'\n'; fi
  done <<<"$1"
  while IFS= read -r f; do
    if [[ -z $f ]]; then
      continue
    elif [[ $f == "(unvollständig)" ]]; then
      unvollstaendig=true
    else
      ziel+=$(paket "$f")$'\n'
      if _paket_supabase "$f"; then ziel_supa=true; fi
      if _paket_supabase_weit "$f"; then ziel_weit=true; fi
    fi
  done <<<"$2"
  if $unvollstaendig; then dazu+=$pr; fi
  if $ziel_weit; then dazu+=$pr_supa; fi
  if $ziel_supa; then dazu+=$pr_weit; fi
  pr=$(printf '%s' "$pr" | sort -u)
  { comm -12 <(printf '%s\n' "$pr") <(printf '%s' "$ziel" | sort -u); printf '%s' "$dazu"; } | grep -v '^$' | sort -u || true
}

_paket_migration() { # $1 Pfad: Exit 0, wenn er eine Migration ist (Kopf dieser Datei)
  [[ $1 =~ (^|/)(migrations?|alembic/versions|db/migrate)/ ]]
}

paket_ueberschneidung() { # $1 Pfade des PRs, $2 Pfade des Ziels (je Zeile einer): überschneidende
  # Pfade des PRs nach dem Kopf dieser Datei, je Zeile einer, sortiert; „(unvollständig)“ dazu,
  # wenn es in den Pfaden des Ziels steht
  local f ziel="" ziel_supa=false ziel_weit=false ziel_migration=false unvollstaendig=false
  while IFS= read -r f; do
    if [[ -z $f ]]; then
      continue
    elif [[ $f == "(unvollständig)" ]]; then
      unvollstaendig=true
    else
      ziel+=$f$'\n'
      if _paket_supabase "$f"; then ziel_supa=true; fi
      if _paket_supabase_weit "$f"; then ziel_weit=true; fi
      if _paket_migration "$f"; then ziel_migration=true; fi
    fi
  done <<<"$2"
  {
    while IFS= read -r f; do
      [[ -z $f ]] && continue
      if [[ $'\n'$ziel == *$'\n'"$f"$'\n'* ]] ||
        { $ziel_weit && _paket_supabase "$f"; } ||
        { $ziel_supa && _paket_supabase_weit "$f"; } ||
        { $ziel_migration && _paket_migration "$f"; }; then
        printf '%s\n' "$f"
      fi
    done <<<"$1"
    if $unvollstaendig; then echo "(unvollständig)"; fi
  } | sort -u
}

paket_ziel_pfade() { # $1 Repo-Ordner, $2 PR-Kopf, $3 Stand des Ziels: seit der gemeinsamen Basis auf
  # dem Ziel geänderte Pfade, je Zeile einer, Umbenennung mit beiden Pfaden, Umlaute unverändert;
  # Exit 1, wenn ein Commit lokal fehlt
  local basis
  git -C "$1" cat-file -e "$2^{commit}" 2>/dev/null || return 1
  git -C "$1" cat-file -e "$3^{commit}" 2>/dev/null || return 1
  basis=$(git -C "$1" merge-base "$2" "$3" 2>/dev/null) || return 1
  git -C "$1" -c core.quotePath=false diff --name-only --no-renames -z "$basis" "$3" | tr '\0' '\n'
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  set -euo pipefail
  if [[ $# -eq 1 ]]; then
    pr_datei=""
  elif [[ $# -eq 3 && $2 == --dateien && -r $3 ]]; then
    paket_ueberschneidung "$(<"$3")" "$(cat)"
    exit 0
  elif [[ $# -eq 3 && $2 == --gemeinsam && -r $3 ]]; then
    pr_datei=$3
  else
    echo "Aufruf: $0 <Repo-Ordner oder Ref | -> [--gemeinsam | --dateien <Datei mit den Pfaden des PRs>] < Pfade" >&2
    exit 2
  fi
  paket_globs_laden "$1" || exit 2
  if [[ -n $pr_datei ]]; then
    paket_gemeinsam "$(<"$pr_datei")" "$(cat)"
    exit 0
  fi
  while IFS= read -r zeile || [[ -n $zeile ]]; do
    [[ -z $zeile ]] && continue
    paket "$zeile"
  done
fi
