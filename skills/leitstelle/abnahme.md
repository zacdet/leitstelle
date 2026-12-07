# Abnahme

Der Mensch urteilt über einen fertigen Einsatz, gemessen am Einsatzauftrag. Die Abnahme ist kein
Freigabetor: Merge, Deploy und `Done` liefen vorher nach den Repo-Regeln. Sie ist der Punkt, an dem
der Mensch die Richtung prüft. `abgenommen` löst nie einen Merge aus und ändert keinen Status.

**Fällig**, sobald das Einsatz-Ticket (`gemeinsam.md`, Begriffe) `Done` ist, kein „Abgenommen …“
trägt und jedes Ticket aus dem letzten Kommentar „Nacharbeit statt Abnahme“ `Done` ist.
Nacharbeits-Tickets und Tickets einer Nachbesprechung haben keine eigene Abnahme. Die
Nachbesprechung startet davon unabhängig.

**Ohne Leitstelle** (der Mensch schreibt „Abnahme <TICKET>“): dieselben Schritte, die Seite geht
direkt an den Menschen. Nacharbeits-Tickets anlegen und mit **Nächster Schritt:**
`erkundung <TICKET>` enden; ist die Nacharbeit fertig, ist der nächste Schritt „Abnahme
<Einsatz-TICKET>“ für das Ticket, das ihre Beschreibung nennt. Nach „abgenommen“ bei einer Spec
**Nächster Schritt:** `nachbesprechung <Spec-TICKET>`.

## 1. Material

- **Maßstab:** der letzte Kommentar `Einsatzauftrag v<n>` am Einsatz-Ticket mit der Antwort darauf.
  Fehlt er, gelten Spec bzw. Ticket.
- **PRs:** je Ticket des Einsatzes der gemergte PR (`gh pr list --state merged --search "<TICKET>
  in:title"`), dazu die PRs der Tickets aus „Nacharbeit statt Abnahme“.
- **Signale:** `bash ~/.claude/leitstelle/skills/leitstelle/abnahme.sh <owner/repo> <PR> …`. Das
  Skript liest nur. Es meldet je PR die Basis beim Merge, die CI am PR-Kopf, gelöschte oder
  abgeschaltete Tests, neue Lint- und Typ-Ausnahmen, geänderte Abhängigkeiten, die PR-Abschnitte
  „Abweichungen“, „Zur Abnahme“, „Nicht geprüft“ und eine Schattenstufe. Unter „Hinweise“ stehen
  rote externe Checks, die nicht required sind; sie zählen auf der Seite unter 1.4 (Ausnahmen,
  Signale des Skripts).
- **Mit Jev gemergt:** die Kommentare „Mit Jev gemergt …“ und „Jev zu … ja“ an den Tickets des
  Einsatzes und an den Tickets aus „Nacharbeit statt Abnahme“.

## 2. Seite

Eine Seite unter „Wartet auf dich“, erste Zeile `Abnahme <TICKET>: <Zielbild in einem Satz>`.
Nacharbeit, die seit der letzten Seite fertig wurde, steht mit ihren PRs darin:

1. **Ausnahmen:** höchstens fünf, in dieser Folge, dazu die Gesamtzahl („5 von 9“):
   1. offene Vorbehalte des Menschen (Datenbank-Push, etwas an Kunden); ein Datenbank-Push, den
      schon der Merge auf `merge <TICKET>` auslöste (`SKILL.md`, **Merge**), ist nicht offen,
   2. Abweichungen vom Einsatzauftrag: Umfangserweiterungen, Einträge unter „Abweichungen“ und
      „Zur Abnahme“,
   3. was weder lokal noch in der CI geprüft wurde (Einträge unter „Nicht geprüft“; die Zeilen
      „Nur in der CI:“ und „Hinweis:“ danach zählen nicht, `umsetzen` Schritt 6),
   4. die Signale des Skripts und jeder mit Jev gemergte PR (mit seinem Wert),
   5. geändertes Verhalten; Stellen an Rechten, Mandanten oder Daten zuerst.

   Jede Zeile nennt ihre Quelle (PR, Kommentar, Skript). Grün gibt es nur mit Beleg aus CI oder `gh`.
2. **So probierst du es aus:** die Kriterien „erst nach dem Deploy prüfbar“ als höchstens drei
   Schritte mit Adresse. Ist der Deploy nicht belegt: „Deploy nicht geprüft“. Ist ein Browser
   verbunden (`gemeinsam.md`, **Umgebung und Jev**): jeden Schritt, der nur Ansehen verlangt, vor
   dem Vorlegen selbst öffnen und nennen, was zu sehen war („im Browser gesehen: …“). Ein Schritt,
   der Daten ändert oder eine Anmeldung braucht: „ändert Daten bzw. braucht Anmeldung, nicht
   angesehen“.
3. **Schattenstufe** aus dem Skript, mit dem Zusatz „nur zur Messung, ändert nichts“.
4. Schlusszeile: „Antwort hier im Chat, Linear nur zum Nachlesen: `abgenommen <TICKET>`,
   `abgenommen <TICKET>, offen: <Punkte>` oder Nacharbeit nennen.“

Andere Fragen an den Menschen (etwa ob die Nachbesprechung trotz Verbrauch startet) stehen nicht
auf dieser Seite, sondern als eigene Zeile unter „Wartet auf dich“.

Danach Kommentar am Einsatz-Ticket: „Abnahme vorgelegt (<Zeitpunkt>): Ausnahmen <n>, Schattenstufe
<Stufe>“. Er hält fest, dass die Seite gezeigt wurde, auch über einen Kontextverlust hinweg.

## 3. Antwort

- **`abgenommen <TICKET>`:** Kommentar am Einsatz-Ticket: „Abgenommen vom Menschen (<Zeitpunkt>):
  <Wortlaut>“. Die Zeit seit „Abnahme vorgelegt“ ist die Lesezeit.
- **`abgenommen <TICKET>, offen: <Punkte>`** (oder freie Worte mit dieser Absicht: abnehmen, einzelne
  Entscheidungen vertagen): wie `abgenommen`. Die offenen Punkte kommen als Abschnitt „Offen aus der
  Abnahme von <TICKET>“ in das Sammel-Ticket des Einsatzes; gibt es keins, ein Ticket mit
  `needs-triage`, Assignee, ohne Parent, als verwandt verknüpft. Sie gelten nicht als alarmiert.
- **Nacharbeit:** je Punkt ein Nacharbeits-Ticket: Beschreibung beginnt mit „Nacharbeit zu
  <TICKET>“, dann der Wortlaut des Menschen; `needs-triage`, Assignee, kein Parent (sonst sähe das
  Einsatz-Ticket wie eine Spec aus), als verwandt verknüpft, wo der Tracker das kann. Es gilt als
  alarmiert und bekommt eine Erkundung. Kommentar am Einsatz-Ticket: „Nacharbeit statt Abnahme
  (<Zeitpunkt>): <Tickets>“. Sind diese Tickets `Done`, ist die Abnahme erneut fällig.

Fertig, wenn am Einsatz-Ticket „Abgenommen …“ steht. Bis dahin steht die Abnahme im Lagebild, und
das Einrücken wartet.
