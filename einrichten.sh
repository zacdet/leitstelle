#!/usr/bin/env bash
# Richtet die Leitstelle für diesen Benutzer ein. Mehrfach aufrufbar, ändert nur, was fehlt.
# Voraussetzung: dieser Ordner liegt unter ~/.claude/leitstelle, `claude` und `jq` sind installiert.
# Zieht eine ältere Einrichtung um, die noch auf ~/.claude/matt zeigt (Hook, Import-Zeilen).
# Nutzt nur offizielle Wege: `claude plugin`, `enabledPlugins` und `hooks` in ~/.claude/settings.json,
# @-Import in ~/.claude/CLAUDE.md, verlinkte Skill-Ordner unter ~/.claude/skills.
set -euo pipefail

ordner="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ziel="$(cd "$HOME/.claude" && pwd -P)/leitstelle"
if [ "$ordner" != "$ziel" ]; then
  echo "Ordner muss unter ~/.claude/leitstelle liegen (ist: $ordner)" >&2
  echo "Liegt er noch am alten Ort: mv ~/.claude/matt ~/.claude/leitstelle" >&2
  exit 1
fi
for werkzeug in claude jq; do
  command -v "$werkzeug" >/dev/null || { echo "fehlt: $werkzeug" >&2; exit 1; }
done

settings="$HOME/.claude/settings.json"
claudemd="$HOME/.claude/CLAUDE.md"
sync='git -C "$HOME/.claude/leitstelle" pull --ff-only -q >/dev/null 2>&1 || true'
sync_alt='git -C "$HOME/.claude/matt" pull --ff-only -q >/dev/null 2>&1 || true'

# 1. Offiziellen Marketplace sicherstellen, auf den neuesten Stand bringen und mattpocock-skills für den
#    Benutzer installieren bzw. aktualisieren. Ohne Update installiert ein veralteter Katalog eine alte Version.
if ! claude plugin marketplace list 2>/dev/null | grep -q 'claude-plugins-official'; then
  claude plugin marketplace add anthropics/claude-plugins-official
fi
claude plugin marketplace update claude-plugins-official
claude plugin install mattpocock-skills@claude-plugins-official --scope user
claude plugin update mattpocock-skills@claude-plugins-official --scope user

# 2. Schalter: mattpocock an, superpowers aus (auch wenn superpowers später installiert wird).
#    Dazu ein SessionStart-Hook, der diesen Ordner beim Start jeder Session still aktualisiert.
#    Der Hook einer älteren Einrichtung (~/.claude/matt) wird ersetzt, sonst liefe er ins Leere.
[ -f "$settings" ] || echo '{}' >"$settings"
# Sicherung nur beim allerersten Lauf; `.vor-matt` stammt von einer älteren Einrichtung.
[ -f "$settings.vor-matt" ] || [ -f "$settings.vor-leitstelle" ] || cp "$settings" "$settings.vor-leitstelle"
jq --arg sync "$sync" --arg alt "$sync_alt" '
  .enabledPlugins["mattpocock-skills@claude-plugins-official"] = true
  | .enabledPlugins["superpowers@claude-plugins-official"] = false
  | if (.hooks.SessionStart | type) == "array" then
      .hooks.SessionStart |= [ .[] | (.hooks |= map(select(.command != $alt))) | select((.hooks | length) > 0) ]
    else . end
  | if ([.hooks.SessionStart[]?.hooks[]?.command] | index($sync)) then .
    else .hooks.SessionStart += [{hooks: [{type: "command", command: $sync, timeout: 15}]}] end
' "$settings" >"$settings.tmp"
if cmp -s "$settings.tmp" "$settings"; then rm "$settings.tmp"; else mv "$settings.tmp" "$settings"; fi

# 3. Lokale Angaben anlegen, falls es sie noch nicht gibt
[ -f "$ordner/lokal.md" ] || { cp "$ordner/lokal.beispiel.md" "$ordner/lokal.md"; echo "Neu: $ordner/lokal.md – bitte anpassen."; }

# 4. Regeln laden: Import-Zeilen in ~/.claude/CLAUDE.md. Zeilen einer älteren Einrichtung werden umgestellt.
touch "$claudemd"
if grep -qE '^@~/\.claude/matt/' "$claudemd"; then
  sed -E 's#^@~/\.claude/matt/#@~/.claude/leitstelle/#' "$claudemd" >"$claudemd.tmp" && mv "$claudemd.tmp" "$claudemd"
fi
grep -qxF '## Arbeitsweise' "$claudemd" || printf '\n## Arbeitsweise\n' >>"$claudemd"
for datei in arbeitsweise lokal; do
  zeile="@~/.claude/leitstelle/$datei.md"
  # Die englische Fassung (…_en.md) zählt als vorhanden, damit beide nicht doppelt geladen werden.
  grep -qxE "@~/\.claude/leitstelle/${datei}(_en)?\.md" "$claudemd" || printf '\n%s\n' "$zeile" >>"$claudemd"
done

# 5. Skills verlinken: je Ordner unter skills/ ein Link in ~/.claude/skills. So lädt Claude sie in jedem
#    Projekt, und ein `git pull` hier aktualisiert sie. Ein eigener Ordner gleichen Namens bleibt unberührt.
mkdir -p "$HOME/.claude/skills"
for link in "$HOME/.claude/skills"/*; do
  # Links auf Skills, die es hier nicht mehr gibt (umbenannt oder entfernt), aufräumen.
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in "$ordner"/skills/*) [ -e "$link" ] || rm "$link" ;; esac
done
for quelle in "$ordner"/skills/*/; do
  quelle="${quelle%/}"
  link="$HOME/.claude/skills/$(basename "$quelle")"
  if [ -L "$link" ] || [ ! -e "$link" ]; then
    [ "$(readlink "$link" 2>/dev/null || true)" = "$quelle" ] || ln -sfn "$quelle" "$link"
  else
    echo "Übersprungen: $link ist ein eigener Ordner. Umbenennen oder löschen, dann erneut ausführen." >&2
  fi
done

echo "Fertig. Gilt ab der nächsten Session."
echo "Desktop-App (einmal je Rechner, von Hand): \"+\" → Plugins → Manage plugins → superpowers ausschalten."
