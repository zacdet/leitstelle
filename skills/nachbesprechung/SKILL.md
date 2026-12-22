---
name: nachbesprechung
description: "Nachbesprechung: Rückblick über alle Sessions einer abgeschlossenen Spec, mit Vorschlägen, wie die Umgebung des Agenten besser wird. Nur aufrufen, wenn ein Auftrag oder der Mensch `nachbesprechung` ausdrücklich nennt."
argument-hint: "<Spec-TICKET> <Session-ID> …"
---

# Nachbesprechung

Aus den Sessions einer Spec Vorschläge ableiten, die die **Umgebung** des Agenten verbessern:
Regeln, Prüfungen, Skills, Zugänge. Argumente: `$ARGUMENTS`

Lies zuerst `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md` vollständig.

## 1. Schreibregeln

Das Skill-Werkzeug mit `mattpocock-skills:writing-for-agents` aufrufen.

## 2. Quellen lesen

Je genannter Session das Protokoll lesen, per Subagent, damit nur die Befunde hier landen. Dazu das
Protokoll der Leitstelle (die Session, die dich gestartet hat): Der Mensch tippt fast nur dort, und
Freigabe-Dialoge und Wartezeiten sieht man nur dort.

- Die Logs liegen unter `~/.claude/projects/`; Worktree-Sessions in einem eigenen Projektordner,
  nicht in dem des Repos, die Leitstelle in dem des Repos. `get_session` nennt den Ordner.
- Vor dem Lesen verdichten: `bash ~/.claude/leitstelle/skills/nachbesprechung/verdichte.sh
  <Ziel-Ordner> <protokoll.jsonl>…` (Ausgabe im Kopf des Skripts), Protokolle der Leitstelle und
  der Ursprungs-Sessions zuerst, dann die Dichtfassungen an die Subagents geben. Eingaben des
  Menschen stehen dort als `USER:` und `USER (mitten im Zug):`; beide zählen in Schritt 3.

Dazu die Spec mit Untertickets, die PRs und ihre Review-Befunde, die CI-Läufe (`gh run list`,
Versuche größer 1). Fehlen Session-IDs: Sessions suchen, deren Titel eine Ticket-Kennung der Spec
enthält.

Fertig, wenn jede genannte Session und die Leitstelle gelesen sind oder als unlesbar genannt werden.

## 3. Kandidaten suchen

- **Eingaben des Menschen:** Maßstab: Jede Eingabe ist eine Entscheidung. Erwartet sind der Alarm,
  die Antwort auf den Einsatzauftrag, die Abnahme, die Antwort auf einen `SPRECHWUNSCH` oder
  `MAYDAY`, die Auswahl hier und das Wort zu einem Vorbehalt des Menschen (`gemeinsam.md`, etwa
  `merge`). Vorbehalte werden gezählt, nie als Mangel vorgeschlagen. Jede andere Eingabe (`weiter`,
  Klick ohne Entscheidung, Bote spielen zwischen Sessions) einzeln aufführen (Session, Wortlaut) und
  dazu, welche Regel oder welcher Skill sie überflüssig gemacht hätte. Das ist die Mängelliste.
- **Angenommen:** Einträge, denen der Mensch widersprochen hat, und Menschenfragen, die er nur
  durchgewinkt hat. Beides verschiebt die Trennlinie zwischen Menschenfrage und umkehrbar-technisch
  (`gemeinsam.md`, Abschnitt **Angenommen**).
- **Navigation:** Wo hat eine Session lange nach einer Information gesucht? Hilft ein Zeiger?
- **Automatische Prüfungen:** Welchen Fehler hätte Lint, Typen, Test oder CI gefangen? Erst die
  vorhandenen Prüfbefehle und die CI lesen: Eine Prüfung, die es gibt, aber nicht läuft, ist der Befund.
- **Standards:** Was hat das Review übersehen? Mechanisches wird eine Prüfung, nur echte
  Ermessensfragen werden eine Regel fürs Review.
- **Steuerdateien:** Zeilen in `CLAUDE.md` und den Skills, die nichts am Verhalten ändern, und
  Regeln, die besser eine Prüfung wären.
- **Werkzeuge:** teure Aufrufe, die sich straffen lassen.
- **Zugang:** Informationen, die einer Session gefehlt haben.
- **Nachziehen und Konflikte:** Tickets, die sich in die Quere kamen. Das ist ein Befund für die
  Schnittregeln in `~/.claude/leitstelle/skills/erkundung/vorlagen.md`.

Fertig, wenn jede Kategorie einen Befund oder ein ausdrückliches „nichts“ hat.

## 4. Vorlegen

Die Kandidaten nach Schwere geordnet zeigen, in der Form aus **Nachrichten an den Menschen**
(`gemeinsam.md`): je einer eine Frage mit dem vorgeschlagenen Eingriff als Titel, ➡️ die Empfehlung
(umsetzen oder zurückstellen), darunter der Beleg (Session, Stelle). Über der ersten Frage steht
➡️ `ja` (setzt die empfohlenen um) oder die Nummern, etwa `1–3 umsetzen`. Der Mensch wählt hier
oder in der Leitstelle; von dort kommt seine Wahl wörtlich als „Antwort des Menschen auf deine
Frage …“ und gilt wie hier getippt, ebenso sein Ja zum Diff (Schritt 5). Ist nicht eindeutig,
welche Nummern gemeint sind, einmal zurückfragen, mit der Liste: **Meldung** `SPRECHWUNSCH`.

## 5. Umsetzen

Nur die gewählten Vorschläge umsetzen, nach den Regeln des jeweiligen Ortes:

- **Im Repo:** je Vorschlag ein Ticket anlegen (mit Abnahmekriterien, `ready-for-agent`), dann das
  Skill-Werkzeug mit `umsetzen` und der Ticket-Kennung aufrufen. So laufen Prüfen, Review und PR wie
  bei jedem Ticket. Gemergt wird in der Leitstelle.
- **In `~/.claude/`:** in einem eigenen Worktree auf einem Branch vorbereiten (die Skills sind live,
  sobald die Datei im Hauptordner sich ändert), dem Menschen den Diff zeigen und erst nach seinem Ja
  nach den Veröffentlichungs-Regeln in `~/.claude/CLAUDE.md` veröffentlichen (Vorbehalt 6).

Fertig, wenn jeder gewählte Vorschlag umgesetzt oder mit Grund zurückgestellt ist. **Meldung**
`FEUER AUS` mit der Liste.
