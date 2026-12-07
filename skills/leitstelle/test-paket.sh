#!/usr/bin/env bash
# test-paket.sh: prüft paket.sh ohne Netz. Reines bash und awk; jq nur für package.json, git nur in
# einem Temp-Repo.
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

echo "# Flow-Liste mit Klammer, mehrzeilige Flow-Liste mit Kommentaren, Klammer in Block-Liste und JSON"
paket_globs_aus_text "packages: ['libs/{a,b}/*', werk]" ""
pruefe libs/a/x/index.ts libs/a/x
pruefe libs/b/y/index.ts libs/b/y
pruefe libs/c/z/index.ts libs
pruefe werk/z.ts werk
paket_globs_aus_text "$(cat <<'EOF'
packages: [   # Pakete
  'apps/*',   # Apps
  # ganze Zeile Kommentar
  "dienste/*"
]
catalog: [nicht-hier/*]
EOF
)" ""
pruefe apps/web/a.ts apps/web
pruefe dienste/d/a.ts dienste/d
pruefe nicht-hier/x/a.ts nicht-hier
paket_globs_aus_text $'packages:\n  - "{module,erweiterungen}/*"' '{"workspaces":["bausteine/{eins,zwei}"]}'
pruefe module/m/a.ts module/m
pruefe erweiterungen/e/a.ts erweiterungen/e
pruefe bausteine/zwei/a.ts bausteine/zwei
pruefe bausteine/drei/a.ts bausteine

echo "# Gemeinsame Pakete"
paket_globs_laden -
gemeinsam() { # $1 Name, $2 Pfade des PRs, $3 Pfade des Ziels, $4 erwartet (mit Komma)
  local ist
  ist=$(paket_gemeinsam "$2" "$3" | paste -sd, -)
  if [[ $ist == "$4" ]]; then echo "ok   $1 → $ist"; else echo "FEHL $1 → $ist (erwartet $4)"; fehler=1; fi
}
gemeinsam "gleiches Paket" $'apps/web/a.ts\nREADME.md' $'apps/web/b.ts\npackages/x/a.ts' "apps/web"
gemeinsam "getrennt" "apps/web/a.ts" "apps/admin/a.ts" ""
gemeinsam "Ziel Migration → jede Funktion" $'supabase/functions/versand/index.ts\nsupabase/functions/_shared/a.ts' \
  "supabase/migrations/20260101000000_neu.sql" "supabase/functions/_shared,supabase/functions/versand"
gemeinsam "Ziel _shared → jede Funktion" "supabase/functions/versand/index.ts" "supabase/functions/_shared/hilfe.ts" \
  "supabase/functions/versand"
gemeinsam "Ziel andere Funktion" "supabase/functions/versand/index.ts" "supabase/functions/abruf/index.ts" ""
gemeinsam "PR Migration, Ziel Funktion" "supabase/migrations/20260101000000_neu.sql" \
  "supabase/functions/versand/index.ts" "migrations"
gemeinsam "PR _shared, Ziel Funktion" "supabase/functions/_shared/x.ts" "supabase/functions/f/i.ts" \
  "supabase/functions/_shared"
gemeinsam "PR Funktion, Ziel import_map.json" "supabase/functions/f/i.ts" "supabase/functions/import_map.json" \
  "supabase/functions/f"
gemeinsam "PR deno.json, Ziel Funktion" "supabase/functions/deno.json" "supabase/functions/f/i.ts" "supabase"
gemeinsam "PR Funktion, Ziel config.toml" "supabase/functions/f/i.ts" "supabase/config.toml" "supabase/functions/f"
gemeinsam "PR config.toml, Ziel Migration" "supabase/config.toml" "supabase/migrations/20260101000000_neu.sql" \
  "supabase"
gemeinsam "PR Seed, Ziel Funktion" "supabase/seed.sql" "supabase/functions/f/i.ts" ""
gemeinsam "unvollständig → alle des PRs" $'scripts/a.mjs\napps/web/a.ts\nliesmich.md' $'(unvollständig)\napps/admin/a.ts' \
  "(Wurzel),apps/web,scripts"

echo "# Überschneidung auf Dateiebene (belebtes Repo)"
dateien() { # $1 Name, $2 Pfade des PRs, $3 Pfade des Ziels, $4 erwartet (mit Komma)
  local ist
  ist=$(paket_ueberschneidung "$2" "$3" | paste -sd, -)
  if [[ $ist == "$4" ]]; then echo "ok   $1 → $ist"; else echo "FEHL $1 → $ist (erwartet $4)"; fehler=1; fi
}
dateien "gleiche Datei" $'apps/web/a.ts\napps/web/b.ts' $'apps/web/b.ts\napps/web/c.ts' "apps/web/b.ts"
dateien "gleiches Paket, andere Datei" "apps/web/a.ts" "apps/web/c.ts" ""
dateien "Migration gegen fremde Migration" "supabase/migrations/20260102000000_wir.sql" \
  "supabase/migrations/20260101000000_fremd.sql" "supabase/migrations/20260102000000_wir.sql"
dateien "Migration außerhalb supabase" "db/migrations/002_wir.sql" "prisma/migrations/001_fremd/migration.sql" \
  "db/migrations/002_wir.sql"
dateien "Ordner migration/" "server/migration/b.ts" "server/migration/a.ts" "server/migration/b.ts"
dateien "Alembic" "alembic/versions/b2_wir.py" "alembic/versions/c3_fremd.py" "alembic/versions/b2_wir.py"
dateien "Rails" "db/migrate/2_wir.rb" "db/migrate/1_fremd.rb" "db/migrate/2_wir.rb"
dateien "Migration gegen Code" "supabase/migrations/20260102000000_wir.sql" "apps/web/a.ts" ""
dateien "nur Name enthält migration" "docs/migrations.md" "supabase/migrations/1_x.sql" ""
dateien "Ziel Migration → Funktion" "supabase/functions/f/i.ts" "supabase/migrations/1_x.sql" \
  "supabase/functions/f/i.ts"
dateien "PR config.toml, Ziel Migration" "supabase/config.toml" "supabase/migrations/1_x.sql" "supabase/config.toml"
dateien "andere Funktion" "supabase/functions/f/i.ts" "supabase/functions/g/i.ts" ""
dateien "Sonderzeichen im Pfad" "apps/web/[id]/a*.ts" "apps/web/[id]/ab.ts" ""
dateien "unvollständig" "apps/web/a.ts" $'(unvollständig)\napps/admin/a.ts' "(unvollständig)"
ist=$(printf 'supabase/migrations/1_fremd.sql' | bash "$hier/paket.sh" - --dateien <(printf 'supabase/migrations/2_wir.sql\napps/web/a.ts\n'))
if [[ $ist == "supabase/migrations/2_wir.sql" ]]; then echo "ok   CLI --dateien → $ist"; else echo "FEHL CLI --dateien → $ist"; fehler=1; fi

echo "# Ohne Workspace-Angabe"
paket_globs_laden -
pruefe apps/web/a.ts apps/web
pruefe plugins/x/a.ts plugins

echo "# CLI"
ist=$(printf 'plugins/x/a.ts\npackage.json\n' | bash "$hier/paket.sh" - | paste -sd' ' -)
if [[ $ist == "plugins (Wurzel)" ]]; then echo "ok   CLI → $ist"; else echo "FEHL CLI → $ist"; fehler=1; fi
ist=$(printf 'plugins/x/a.ts\npackage.json' | bash "$hier/paket.sh" - | paste -sd' ' -)
if [[ $ist == "plugins (Wurzel)" ]]; then echo "ok   CLI ohne Zeilenende → $ist"; else echo "FEHL CLI ohne Zeilenende → $ist"; fehler=1; fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf 'supabase/functions/versand/index.ts\n' >"$tmp/pr.txt"
ist=$(printf 'supabase/migrations/x.sql' | bash "$hier/paket.sh" - --gemeinsam "$tmp/pr.txt")
if [[ $ist == "supabase/functions/versand" ]]; then echo "ok   CLI --gemeinsam → $ist"; else echo "FEHL CLI --gemeinsam → $ist"; fehler=1; fi

echo "# Git: oberste Ebene, Unterordner, Ref mit Ordner, Pfade seit der Basis"
g() { git -C "$tmp/repo" -c user.name=Test -c user.email=test@example.com "$@"; }
mkdir -p "$tmp/repo/unter"
g init -q
g checkout -q -b haupt
printf 'packages:\n  - werk/*\n' >"$tmp/repo/pnpm-workspace.yaml"
printf 'packages:\n  - innen/*\n' >"$tmp/repo/unter/pnpm-workspace.yaml"
g add -A && g commit -q -m basis
g checkout -q -b pr && printf 'x\n' >"$tmp/repo/pr.txt" && g add -A && g commit -q -m pr
g checkout -q haupt
mkdir -p "$tmp/repo/werk/büro" && printf 'x\n' >"$tmp/repo/werk/büro/ä.ts" && g add -A && g commit -q -m ziel
paket_globs_laden "$tmp/repo"
pruefe werk/w/a.ts werk/w
paket_globs_laden "$tmp/repo/unter"
pruefe innen/i/a.ts innen/i
pruefe werk/w/a.ts werk
paket_globs_laden haupt "$tmp/repo"
pruefe werk/w/a.ts werk/w
ist=$(paket_ziel_pfade "$tmp/repo" pr haupt)
if [[ $ist == "werk/büro/ä.ts" ]]; then echo "ok   Pfade seit der Basis → $ist"; else echo "FEHL Pfade seit der Basis → $ist"; fehler=1; fi
if paket_ziel_pfade "$tmp/repo" pr 0000000000000000000000000000000000000000 >/dev/null; then
  echo "FEHL fehlender Commit → Exit 0"; fehler=1
else
  echo "ok   fehlender Commit → Exit 1"
fi

exit $fehler
