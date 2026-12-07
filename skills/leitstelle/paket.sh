#!/usr/bin/env bash
# paket.sh: Paket eines Pfads nach der Merge-Regel der Leitstelle (Merge-Bedingung 2 in SKILL.md,
# Basis-Signal in abnahme.sh). Nur lesend, kein fetch.
#
# Aufruf: paket.sh <Repo-Ordner oder Ref> < Pfade    je Zeile ein Pfad rein, je Pfad ein Paket raus
#   Repo-Ordner mit Git: Workspace-Angaben aus origin/<Default-Branch> (git show; ohne origin/HEAD
#     aus HEAD). Ordner ohne Git: aus den Dateien darin. Kein Ordner: Ref im Git-Repo des aktuellen
#     Ordners (z. B. origin/main). „-“: ohne Workspace-Angaben.
# Als Bibliothek: source paket.sh, dann paket_globs_laden <Ordner oder Ref> oder
#   paket_globs_aus_text "<pnpm-workspace.yaml>" "<package.json>", danach paket <Pfad>.
#
# Paket eines Pfads, erste passende Regel gilt:
#   1. der längste passende Workspace-Glob aus pnpm-workspace.yaml (packages) oder package.json
#      (workspaces, als Liste oder unter packages); Paket ist der Ordner, auf den er passt
#      (plugins/* → plugins/<x>); Einträge mit „!“ zählen nicht,
#   2. apps/<x> bzw. packages/<x>,
#   3. supabase/functions/<x> je Funktion (supabase/functions/_shared ist ein eigenes Paket);
#      alles unter supabase/migrations/ ist das Paket „migrations“,
#   4. der oberste Ordner; Dateien an der Wurzel bilden zusammen „(Wurzel)“.
# Exit (CLI): 0, 2 bei falschem Aufruf oder unlesbarem Ref.

PAKET_GLOBS=()

_paket_yaml_globs() { # stdin pnpm-workspace.yaml: Einträge unter packages, je Zeile einer
  awk '
    function eintrag(t) {
      sub(/[[:space:]]+#.*$/, "", t); gsub(/^[[:space:]]+|[[:space:]]+$/, "", t)
      gsub(/^["\047]|["\047]$/, "", t)
      if (t != "") print t
    }
    /^packages[[:space:]]*:/ {
      rest = $0; sub(/^packages[[:space:]]*:[[:space:]]*/, "", rest); sub(/[[:space:]]+#.*$/, "", rest)
      if (rest ~ /^\[/) {
        gsub(/^\[|\][[:space:]]*$/, "", rest); n = split(rest, teile, ",")
        for (i = 1; i <= n; i++) eintrag(teile[i])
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
  local g
  PAKET_GLOBS=()
  while IFS= read -r g; do
    [[ -z $g || $g == '!'* ]] && continue
    g=${g#./}
    while [[ $g == */ ]]; do g=${g%/}; done
    [[ -n $g ]] && PAKET_GLOBS+=("$g")
  done < <({ printf '%s\n' "${1:-}" | _paket_yaml_globs; printf '%s\n' "${2:-}" | _paket_json_globs; } | sort -u)
  return 0
}

paket_globs_laden() { # $1 Repo-Ordner, Ordner ohne Git, Ref oder „-“; Exit 2, wenn der Ref unlesbar ist
  local quelle=$1 ref pnpm="" pj=""
  if [[ $quelle == - ]]; then
    PAKET_GLOBS=()
    return 0
  fi
  if [[ -d $quelle ]]; then
    if git -C "$quelle" rev-parse --git-dir >/dev/null 2>&1; then
      ref=$(git -C "$quelle" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null) || ref=HEAD
      pnpm=$(git -C "$quelle" show "$ref:pnpm-workspace.yaml" 2>/dev/null) || pnpm=""
      pj=$(git -C "$quelle" show "$ref:package.json" 2>/dev/null) || pj=""
    else
      [[ -r $quelle/pnpm-workspace.yaml ]] && pnpm=$(<"$quelle/pnpm-workspace.yaml")
      [[ -r $quelle/package.json ]] && pj=$(<"$quelle/package.json")
    fi
  else
    git rev-parse --verify -q "$quelle^{commit}" >/dev/null 2>&1 || { echo "paket.sh: weder Ordner noch Ref: $quelle" >&2; return 2; }
    pnpm=$(git show "$quelle:pnpm-workspace.yaml" 2>/dev/null) || pnpm=""
    pj=$(git show "$quelle:package.json" 2>/dev/null) || pj=""
  fi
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

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
  set -euo pipefail
  if [[ $# -ne 1 ]]; then
    echo "Aufruf: $0 <Repo-Ordner oder Ref | -> < Pfade" >&2
    exit 2
  fi
  paket_globs_laden "$1" || exit 2
  while IFS= read -r zeile; do
    [[ -z $zeile ]] && continue
    paket "$zeile"
  done
fi
