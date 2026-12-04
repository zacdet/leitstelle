# Abnahme

Der Mensch urteilt über einen fertigen Einsatz, gemessen am Einsatzauftrag. Die Abnahme ist kein
Freigabetor: Merge, Deploy und `Done` liefen vorher nach den Repo-Regeln. Sie ist der Punkt, an dem
der Mensch die Richtung prüft. `abgenommen` löst nie einen Merge aus und ändert keinen Status.

**Fällig**, sobald das Einsatz-Ticket `Done` ist: die Spec (groß) bzw. das Ticket (klein, oder ohne
Spec alarmiert). Die Nachbesprechung startet davon unabhängig.

## 1. Material

- **Maßstab:** der letzte Kommentar `Einsatzauftrag v<n>` am Einsatz-Ticket mit der Antwort darauf.
  Fehlt er, gelten Spec bzw. Ticket.
- **PRs:** je Ticket des Einsatzes der gemergte PR (`gh pr list --state merged --search "<TICKET>
  in:title"`).
- **Signale:** `bash ~/.claude/leitstelle/skills/leitstelle/abnahme.sh <owner/repo> <PR> …`. Das
  Skript liest nur. Es meldet je PR die Basis beim Merge, die CI am PR-Kopf, gelöschte oder
  abgeschaltete Tests, neue Lint- und Typ-Ausnahmen, geänderte Abhängigkeiten, die PR-Abschnitte
  „Abweichungen“, „Zur Abnahme“, „Nicht geprüft“ und eine Schattenstufe.

## 2. Seite

Eine Seite unter „Wartet auf dich“, erste Zeile `Abnahme <TICKET>: <Zielbild in einem Satz>`:

1. **Ausnahmen:** höchstens fünf, in dieser Folge, dazu die Gesamtzahl („5 von 9“):
   1. offene Vorbehalte des Menschen (Datenbank-Push, etwas an Kunden),
   2. Abweichungen vom Einsatzauftrag: Umfangserweiterungen, Einträge unter „Abweichungen“ und
      „Zur Abnahme“,
   3. was weder lokal noch in der CI geprüft wurde („Nicht geprüft“),
   4. die Signale des Skripts,
   5. geändertes Verhalten; Stellen an Rechten, Mandanten oder Daten zuerst.

   Jede Zeile nennt ihre Quelle (PR, Kommentar, Skript). Grün gibt es nur mit Beleg aus CI oder `gh`.
2. **So probierst du es aus:** die Kriterien „erst nach dem Deploy prüfbar“ als höchstens drei
   Schritte mit Adresse. Ist der Deploy nicht belegt: „Deploy nicht geprüft“.
3. **Schattenstufe** aus dem Skript, mit dem Zusatz „nur zur Messung, ändert nichts“.
4. Schlusszeile: „`abgenommen <TICKET>` oder Nacharbeit nennen.“

Den Zeitpunkt merken, zu dem die Seite erschien.

## 3. Antwort

- **`abgenommen <TICKET>`:** Kommentar am Einsatz-Ticket: „Abgenommen vom Menschen (<Zeitpunkt>):
  <Wortlaut>. Seite gezeigt <Zeitpunkt>, Ausnahmen <n>, Schattenstufe <Stufe>.“
- **Nacharbeit:** je Punkt ein Ticket mit dem Wortlaut des Menschen, `needs-triage`, Assignee,
  Parent ist das Einsatz-Ticket. Es gilt als alarmiert und bekommt eine Erkundung. Kommentar am
  Einsatz-Ticket: „Nacharbeit statt Abnahme (<Zeitpunkt>): <Tickets>“. Sind alle Nacharbeits-Tickets
  `Done`, ist die Abnahme erneut fällig.

Fertig, wenn am Einsatz-Ticket „Abgenommen …“ steht. Bis dahin steht die Abnahme in jedem Lagebild
unter „Wartet auf dich“, und das Einrücken wartet.
