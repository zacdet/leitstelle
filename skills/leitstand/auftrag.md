# Aufträge an Untersessions

Jede Untersession startet mit `mcp__ccd_session__start_session`:

| Feld | Wert |
| --- | --- |
| `initiation` | `user_asked` (der Mensch hat das Vorhaben übergeben) |
| `context` | `fresh` |
| `use_worktree` | `true` |
| `wake_when_done` | `true` |
| `title` | Umsetzung und Planung: `<TICKET> <Kurztitel>`, daran findet der Rückblick die Session. Idee ohne Ticket: `Planung <Kurztitel>`. Rückblick: `Rückblick <Spec-TICKET>`, damit er nicht wie die Spec selbst aussieht |
| `name` | Ticket-Kennung kleingeschrieben |
| `branch_name` | `<ticket>-<kurz>`; `umsetzen` benennt den Branch nach der Repo-Regel um |
| `permission_mode`, `model` | weglassen (erbt vom Leitstand) |

Der Auftrag bleibt dünn: Er zeigt auf Ticket und Skill und wiederholt deren Inhalt nicht.

## Planung

- **prompt:** „Rufe den Skill `planen` mit `<TICKET oder Idee>` auf. Lädt er nicht, lies
  `~/.claude/skills/planen/SKILL.md` und folge ihm.“
- **background:** „Du bist eine Planungs-Session unter einem Leitstand. Der Mensch beantwortet
  deine Fragen in dieser Session. Regeln, Meldung und Grenzen: `~/.claude/skills/leitstand/gemeinsam.md`.
  Schwere Befehle nur über `schwer`.“

## Umsetzung

- **prompt:** „Rufe den Skill `umsetzen` mit `<TICKET>` auf. Lädt er nicht, lies
  `~/.claude/skills/umsetzen/SKILL.md` und folge ihm.“
- **background:** „Du bist eine Umsetzungs-Session unter einem Leitstand und arbeitest ohne
  Rückfragen bis zum offenen, grünen PR. Spec: `<Spec-TICKET>`. Du endest beim PR: kein Merge, kein
  Datenbank-Push, keine schreibenden MCP-Aufrufe. Regeln und Meldung:
  `~/.claude/skills/leitstand/gemeinsam.md`. Schwere Befehle nur über `schwer`.“

## Rückblick

- **prompt:** „Rufe den Skill `rueckblick` mit `<Spec-TICKET>` und diesen Session-IDs auf:
  `<id> <id> …`. Lädt er nicht, lies `~/.claude/skills/rueckblick/SKILL.md` und folge ihm.“
- **background:** „Du bist die Rückblick-Session einer abgeschlossenen Spec unter einem Leitstand.
  Der Mensch wählt in dieser Session aus deinen Vorschlägen. Regeln und Meldung:
  `~/.claude/skills/leitstand/gemeinsam.md`. Schwere Befehle nur über `schwer`.“
