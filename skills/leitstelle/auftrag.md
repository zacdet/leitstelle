# Aufträge an Untersessions

Jede Untersession startet mit `mcp__ccd_session__start_session`:

| Feld | Wert |
| --- | --- |
| `initiation` | `user_asked` im Zug des Menschen und in Weckzügen danach, solange kein Nachrichten- oder Ereignis-Zug dazwischen lag (`SKILL.md`, Starten). Sonst, oder wenn die App den Start verweigert: `own_initiative` |
| `context` | `fresh` |
| `use_worktree` | `true` |
| `wake_when_done` | `true`; bei `own_initiative` weglassen |
| `title` | Trupp und Erkundung: `<TICKET> <Kurztitel>`, daran findet die Nachbesprechung die Session. Idee ohne Ticket: `Erkundung <Kurztitel>`. Nachbesprechung: `Nachbesprechung <Spec-TICKET>`, damit sie nicht wie die Spec selbst aussieht |
| `name` | Ticket-Kennung kleingeschrieben |
| `branch_name` | `<ticket>-<kurz>`; `umsetzen` benennt den Branch nach der Repo-Regel um |
| `permission_mode` | weglassen (erbt von der Leitstelle) |
| `model` | der Wert „Modell der Untersessions“ aus `lokal.md`; fehlt er, weglassen (erbt von der Leitstelle) |
| `effort` | weglassen (erbt von der Leitstelle) |

Der Auftrag bleibt dünn: Er zeigt auf Ticket und Skill und wiederholt deren Inhalt nicht.

## Erkundung

- **prompt:** „Rufe den Skill `erkundung` mit `<TICKET oder Idee>` auf. Lädt er nicht, lies
  `~/.claude/leitstelle/skills/erkundung/SKILL.md` und folge ihm.“ `<TICKET oder Idee>` ist die
  Kennung bzw. der Wortlaut des Alarms; die Lösung findet die Erkundung mit dem Menschen, also
  steht keine Richtung, Vorauswahl oder Vermutung der Leitstelle im Auftrag.
- **background:** „Du bist eine Erkundung unter einer Leitstelle. Der Mensch beantwortet deine
  Fragen im Chat der Leitstelle; sie gibt seine Antwort wörtlich an dich weiter. Regeln, Meldung und
  Vorbehalte des Menschen:
  `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md`.“

## Trupp

- **prompt:** „Rufe den Skill `umsetzen` mit `<TICKET>` auf. Lädt er nicht, lies
  `~/.claude/leitstelle/skills/umsetzen/SKILL.md` und folge ihm.“ Ein Folgeauftrag ohne laufende
  Session des Tickets nimmt statt `<TICKET>` `nacharbeit <TICKET>`, `nachweis <TICKET>` bzw.
  `vorschau <TICKET>`.
- **background:** „Du bist ein Trupp unter einer Leitstelle und arbeitest bis zum offenen, grünen
  PR; Menschenfragen nur nach „Angenommen“ in den Regeln. Spec: `<Spec-TICKET>`. Du endest beim PR
  und arbeitest danach nur auf Nachricht der Leitstelle weiter (Nachziehen, Nacharbeit, Nachweis,
  Vorschau):
  kein Merge, kein Datenbank-Push, keine schreibenden Datenbank-Aufrufe, auch nicht per MCP;
  Tracker-Schreibzugriffe deines Skills machst du selbst. Regeln, Meldung und Vorbehalte
  des Menschen: `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md`.“

## Nachbesprechung

- **prompt:** „Rufe den Skill `nachbesprechung` mit `<Spec-TICKET>` und diesen Session-IDs auf:
  `<id> <id> …`. Lädt er nicht, lies `~/.claude/leitstelle/skills/nachbesprechung/SKILL.md` und
  folge ihm.“
- **background:** „Du bist die Nachbesprechung einer abgeschlossenen Spec unter einer Leitstelle.
  Der Mensch wählt in dieser Session aus deinen Vorschlägen. Regeln und Meldung:
  `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md`.“
