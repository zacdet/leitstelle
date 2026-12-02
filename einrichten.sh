#!/usr/bin/env bash
# Richtet die Matt-Pocock-Arbeitsweise für diesen Benutzer ein. Mehrfach aufrufbar, ändert nur, was fehlt.
# Voraussetzung: dieser Ordner liegt unter ~/.claude/matt, `claude` und `jq` sind installiert.
# Nutzt nur offizielle Wege: `claude plugin`, `enabledPlugins` und `hooks` in ~/.claude/settings.json,
# @-Import in ~/.claude/CLAUDE.md.
set -euo pipefail

ordner="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ "$ordner" = "$HOME/.claude/matt" ] || { echo "Ordner muss unter ~/.claude/matt liegen (ist: $ordner)" >&2; exit 1; }
for werkzeug in claude jq; do
  command -v "$werkzeug" >/dev/null || { echo "fehlt: $werkzeug" >&2; exit 1; }
done

settings="$HOME/.claude/settings.json"
claudemd="$HOME/.claude/CLAUDE.md"
sync='git -C "$HOME/.claude/matt" pull --ff-only -q >/dev/null 2>&1 || true'

# 1. Offiziellen Marketplace sicherstellen, auf den neuesten Stand bringen und mattpocock-skills für den
#    Benutzer installieren bzw. aktualisieren. Ohne Update installiert ein veralteter Katalog eine alte Version.
if ! claude plugin marketplace list 2>/dev/null | grep -q 'claude-plugins-official'; then
  claude plugin marketplace add anthropics/claude-plugins-official
fi
claude plugin marketplace update claude-plugins-official
claude plugin install mattpocock-skills@claude-plugins-official --scope user
claude plugin update mattpocock-skills@claude-plugins-official --scope user

# 2. Schalter: mattpocock an, superpowers aus (auch wenn superpowers später installiert wird).
#    Dazu ein SessionStart-Hook, der diesen Ordner beim Start jeder Session still aktualisiert (nur wenn er ein Git-Klon ist).
[ -f "$settings" ] || echo '{}' >"$settings"
[ -f "$settings.vor-matt" ] || cp "$settings" "$settings.vor-matt"   # Sicherung nur beim ersten Lauf
jq --arg sync "$sync" '
  .enabledPlugins["mattpocock-skills@claude-plugins-official"] = true
  | .enabledPlugins["superpowers@claude-plugins-official"] = false
  | if ([.hooks.SessionStart[]?.hooks[]?.command] | index($sync)) then .
    else .hooks.SessionStart += [{hooks: [{type: "command", command: $sync, timeout: 15}]}] end
' "$settings" >"$settings.tmp"
mv "$settings.tmp" "$settings"

# 3. Lokale Angaben anlegen, falls es sie noch nicht gibt
[ -f "$ordner/lokal.md" ] || { cp "$ordner/lokal.beispiel.md" "$ordner/lokal.md"; echo "Neu: $ordner/lokal.md – bitte anpassen."; }

# 4. Regeln laden: Import-Zeilen in ~/.claude/CLAUDE.md
touch "$claudemd"
grep -qxF '## Arbeitsweise' "$claudemd" || printf '\n## Arbeitsweise\n' >>"$claudemd"
for datei in arbeitsweise lokal; do
  zeile="@~/.claude/matt/$datei.md"
  # Die englische Fassung (…_en.md) zählt als vorhanden, damit beide nicht doppelt geladen werden.
  grep -qxE "@~/\.claude/matt/${datei}(_en)?\.md" "$claudemd" || printf '\n%s\n' "$zeile" >>"$claudemd"
done

echo "Fertig. Gilt ab der nächsten Session."
echo "Desktop-App (einmal je Rechner, von Hand): \"+\" → Plugins → Manage plugins → superpowers ausschalten."
