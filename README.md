# Matt-Pocock-Arbeitsweise für Claude Code

Ein persönlicher Arbeitsablauf mit den [Matt-Pocock-Skills](https://github.com/mattpocock/skills)
statt superpowers. Er liegt nur beim eigenen Benutzer (`~/.claude`), nicht in den Repos. Wer im selben
Repo arbeitet, merkt davon nichts.

| Datei | Wofür |
| --- | --- |
| `arbeitsweise.md` | Regeln für den Agenten: Ablauf, Branches, Review, Abschluss, Ersatz für superpowers. |
| `lokal.beispiel.md` | Vorlage für `lokal.md`: dein Tracker und welches Repo zu welchem Projekt gehört. |
| `lokal.md` | Deine Angaben. Bleibt auf dem Rechner, steht in `.gitignore`. |
| `spickzettel.md` | Was du wann tippst. |
| `einrichten.sh` | Richtet einen Rechner ein. Mehrfach aufrufbar. |

## Einrichten

```bash
git clone <dieses-repo> ~/.claude/matt
bash ~/.claude/matt/einrichten.sh
```

Das Skript nutzt nur offizielle Wege von Claude Code:

- installiert `mattpocock-skills` auf Benutzer-Ebene,
- setzt in `~/.claude/settings.json` mattpocock an und superpowers aus (Sicherung: `settings.json.vor-matt`),
- trägt einen SessionStart-Hook ein, der `~/.claude/matt` beim Start jeder Session per `git pull --ff-only`
  aktualisiert (still, schlägt nie fehl),
- legt `lokal.md` aus der Vorlage an, falls es fehlt,
- hängt `@~/.claude/matt/arbeitsweise.md` und `@~/.claude/matt/lokal.md` an `~/.claude/CLAUDE.md` an.

Danach von Hand:

1. `lokal.md` anpassen (Tracker, Projekte).
2. Desktop-App: „+“ → Plugins → Manage plugins → superpowers ausschalten. Die App bringt eigene Plugins
   mit; die lassen sich nicht per Skript abschalten.
3. Prüfen: neue Session in einem Repo, `/superpowers` → nichts. Frage „Welcher Tracker und welches
   Projekt gelten hier?“ → Antwort aus `lokal.md`.

## Änderungen

In `~/.claude/matt` ändern, committen, pushen. Die anderen Rechner holen sie beim nächsten Session-Start.

## Rückgängig

Die `@`-Zeilen aus `~/.claude/CLAUDE.md` löschen und `~/.claude/settings.json.vor-matt` zurückkopieren.
