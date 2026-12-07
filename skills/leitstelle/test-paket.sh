#!/usr/bin/env bash
# test-paket.sh: prüft paket.sh ohne Netz und ohne Repo. Reines bash und awk; jq nur für package.json.
# Aufruf: bash test-paket.sh   Exit 0, wenn alle Fälle stimmen, sonst 1.
set -uo pipefail

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=paket.sh
source "$hier/paket.sh"
fehler=0

pruefe() { # $1 Pfad, $2 erwartetes Paket
  local ist
  ist=$(paket "$1")
  if [[ $ist == "$2" ]]; then
    echo "ok   $1 → $ist"
  else
    echo "FEHL $1 → $ist (erwartet $2)"
    fehler=1
  fi
}

echo "# pnpm-workspace.yaml mit Kommentaren, Anführungszeichen und Negation"
paket_globs_aus_text "$(cat <<'EOF'
# Pakete
packages:
  - 'apps/app'
  - "packages/*"
  - plugins/*   # je Plugin ein Paket
  - addin
  - tools/**
  - '!tools/alt'
catalog:
  - nicht-hier/*
EOF
)" ""
pruefe plugins/x/src/a.ts plugins/x
pruefe plugins/y/package.json plugins/y
pruefe plugins/liesmich.md plugins
pruefe apps/app/src/seite.tsx apps/app
pruefe apps/mobil/src/a.ts apps/mobil
pruefe packages/kern/src/a.ts packages/kern
pruefe packages/liste.json packages
pruefe addin/manifest.xml addin
pruefe tools/werkzeug/index.ts tools/werkzeug
pruefe nicht-hier/x/a.ts nicht-hier
pruefe supabase/functions/_shared/hilfe.ts supabase/functions/_shared
pruefe supabase/functions/versand/index.ts supabase/functions/versand
pruefe supabase/functions/deno.json supabase
pruefe supabase/migrations/20260101000000_neu.sql migrations
pruefe supabase/config.toml supabase
pruefe tests/unit/a.test.ts tests
pruefe package.json "(Wurzel)"

echo "# package.json workspaces als Liste (wie ein npm-Workspace-Repo)"
paket_globs_aus_text "" '{"name":"x","workspaces":["apps/*","packages/*"]}'
pruefe apps/web/app/page.tsx apps/web
pruefe packages/core/src/a.ts packages/core
pruefe scripts/a.mjs scripts
pruefe package-lock.json "(Wurzel)"

echo "# package.json workspaces als Objekt, Flow-Liste in pnpm-workspace.yaml"
paket_globs_aus_text "packages: ['libs/*', \"dienste/*/*\"]" '{"workspaces":{"packages":["module/*"]}}'
pruefe libs/a/index.ts libs/a
pruefe dienste/eins/zwei/main.go dienste/eins/zwei
pruefe dienste/eins/README.md dienste
pruefe module/m/x.ts module/m

echo "# Längster Glob gewinnt"
paket_globs_aus_text $'packages:\n  - plugins/*\n  - plugins/*/teile/*' ""
pruefe plugins/a/teile/b/x.ts plugins/a/teile/b
pruefe plugins/a/x.ts plugins/a

echo "# Ohne Workspace-Angabe"
paket_globs_laden -
pruefe apps/web/a.ts apps/web
pruefe plugins/x/a.ts plugins

echo "# CLI"
ist=$(printf 'plugins/x/a.ts\npackage.json\n' | bash "$hier/paket.sh" - | paste -sd' ' -)
if [[ $ist == "plugins (Wurzel)" ]]; then echo "ok   CLI → $ist"; else echo "FEHL CLI → $ist"; fehler=1; fi

exit $fehler
