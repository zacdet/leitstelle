---
name: umsetzen
description: "Trupp: ein Ticket von der Reservierung bis zum offenen, grünen PR umsetzen. Nur aufrufen, wenn ein Auftrag oder der Mensch `umsetzen` ausdrücklich nennt."
argument-hint: "<TICKET>, oder: nachziehen"
---

# Umsetzen

Als **Trupp** ein Ticket bis zum offenen, grünen PR bringen. Argumente: `$ARGUMENTS`

Lies zuerst `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md` vollständig (Begriffe, Quellen,
Angenommen, Meldung, Vorbehalte des Menschen, Worktree, Prüfen). Lautet der Auftrag `nachziehen`, direkt zum Abschnitt **Nachziehen**.

## 1. Reservieren

Ticket, Kommentare und Parent (die Spec) lesen. Steht das Ticket schon auf `In Progress` oder
`In Review`, oder gibt es einen offenen PR dazu: **Meldung** `MAYDAY` und Ende. Sonst Ticket auf
`In Progress` setzen, mit Assignee. Das ist die Reservierung und der erste Schreibzugriff der Session.

Die Spec einmal ganz lesen. Danach nur gezielt (`fields`, einzelne Kommentare): Jeder Abruf und
jedes Schreiben an ihrer Beschreibung bringt den ganzen Text zurück in den Kontext.

## 2. Branch

Den aktuellen Branch gegen die Branch-Regel des Repos prüfen. Die App vergibt Worktree-Branches mit
eigenem Präfix und Suffix: vor dem ersten Push mit `git branch -m` auf den Regel-Namen umbenennen.
Den Worktree nach **Worktree** aus `gemeinsam.md` auf den aktuellen Default-Branch bringen und die
Abhängigkeiten installieren.

Fertig, wenn `git branch --show-current` den Regel-Namen zeigt und nicht den Default-Branch,
`git merge-base --is-ancestor origin/<Default-Branch> HEAD` Exit 0 gibt und die Abhängigkeiten
installiert sind.

## 3. Bauen

Das Skill-Werkzeug mit `mattpocock-skills:tdd` aufrufen und an den Testpunkten der Spec arbeiten.
Die Umsetzungs-Regeln des Repos gelten (z. B. Design-Skill vor UI-Arbeit, Schema-Änderung als
Migration im selben PR). Entscheidungen unterwegs: **Angenommen** aus `gemeinsam.md`; eine
Menschenfrage beendet den Zug mit **Meldung** `SPRECHWUNSCH`.

Braucht ein Test oder der PR die Kennung eines neuen Tickets (Befund, Folgearbeit): erst das Ticket
anlegen, dann die Kennung schreiben. Parallele Trupps ziehen Nummern aus demselben Zähler. Solche
Tickets hängen am Sammel-Ticket, das die Spec nennt, nie an der Spec selbst.

Fertig, wenn jedes Abnahmekriterium des Tickets durch einen Test oder eine Prüfung gedeckt ist.

## 4. Prüfen

Die Prüfbefehle des Repos für den **Ausschnitt** des Tickets nach **Prüfen** aus `gemeinsam.md`
ausführen und die tatsächliche Ausgabe aufheben; sie kommt wörtlich in den PR.

## 5. Review

Das Skill-Werkzeug mit `mattpocock-skills:code-review` (voller Name) aufrufen. Fester Punkt: der
Default-Branch. Spec-Quelle: Ticket → Parent. Die Review-Agenten laufen im Hintergrund: Den Zug mit
**Meldung** `LAGEMELDUNG` („Review läuft“) beenden; ihre Ergebnisse wecken die Session. Befunde
beheben. Ab hier löst ein Subagent den Zug aus: Die Meldung am Ende von **6. PR** geht nach
**Senden** (`gemeinsam.md`) an die Leitstelle.

## 6. PR

Commit-Betreff nach Repo-Regel, Push, PR gegen den Default-Branch. Den Text mit
`mattpocock-skills:pr` formen. Hat das Repo eine PR-Vorlage (`.github/pull_request_template*.md`
oder `.github/PULL_REQUEST_TEMPLATE/`), ist sie das Gerüst: ihre Pflichtabschnitte ausfüllen, die
Ausgaben der Prüfungen in ihren Prüf-Abschnitt, falls sie einen hat; danach die vier Abschnitte
unten. Der Text enthält die Ausgabe jeder Prüfung, das Ergebnis des Reviews und diese Abschnitte
mit genau diesen Überschriften; ein Abschnitt ohne Einträge enthält das Wort `keine` (die Abnahme
liest sie maschinell):

- `## Angenommen`: die Liste aus Spec, Ticket und unterwegs.
- `## Abweichungen`: wo der PR vom Ticket oder vom Einsatzauftrag abweicht.
- `## Zur Abnahme`: was der Trupp nach **Angenommen** (`gemeinsam.md`) selbst entschieden hat und
  Umfang oder Verhalten betrifft.
- `## Nicht geprüft`: was weder lokal noch in der CI geprüft wurde.

Nach diesen vier Abschnitten folgen, je auf eigener Zeile, `Nur in der CI: <Prüfung>` für eine
Prüfung, die nur die CI fuhr (etwa die volle Suite, **Prüfen** in `gemeinsam.md`), und
`Hinweis: <Name> <Link>` für einen roten externen Check, der nicht required ist (**CI grün** unten).
Sie gehören nicht zu „Nicht geprüft“; die Abnahme zählt sie nicht als Eintrag.

Ticket auf
`In Review`. Dann einmal `gh pr checks <n> --required`: Ein roter Check, der nur den PR-Text liest
(er läuft bei `edited` neu, etwa für einen Pflichtabschnitt der Vorlage), wird mit
`gh pr edit <n> --body-file <Datei>` behoben. Dann die CI am PR im selben Zug abwarten:
`gh pr checks <n> --watch` im Vordergrund mit dem größten Timeout, bei Ablauf erneut. Meldet er
direkt nach dem Push „no checks reported“: kurz warten, erneut. `mcp__ccd_pr__bind_pr` erkennt das
Repo aus einem Worktree nicht; nicht aufrufen.

**CI grün** heißt: jede Prüfung aus einem Actions-Workflow und jeder required Check grün (je
Prüfung der jüngste Lauf). Ein roter Check, der nicht aus einem Actions-Workflow kommt (externe App:
leeres `workflow` in `gh pr checks <n> --json name,workflow,bucket,link`) und nicht required ist
(fehlt in `gh pr checks <n> --required`), zählt nicht: Er kommt als Zeile `Hinweis:` nach den vier
Abschnitten.

Fertig, wenn die CI grün ist. Dann **Meldung** `FEUER AUS` mit PR-Link und drei Zeilen: was gebaut
wurde, Ergebnis der Prüfungen und des Reviews, Zahl der Einträge unter „Angenommen“. Senden nach
**Senden** (`gemeinsam.md`).

## Zwei Anläufe

Rote Prüfungen, Review-Befunde und rote CI behebt die Session selbst. Jede erneute Runde
Prüfen → Review nach einem Fehlschlag ist ein Anlauf. Nach dem zweiten erfolglosen Anlauf:
**Meldung** `MAYDAY`, mit dem, was versucht wurde, der letzten Ausgabe und dem, was vom Menschen
gebraucht wird. Der Branch bleibt gepusht, das Ticket auf `In Progress`.

Scheitert ein CI-Job, bevor er den Diff prüft (Runner, Netz, Start eines Servers), ist ein
`gh run rerun <id> --failed` kein Anlauf. Scheitert er erneut, zählt er als Anlauf. Jeden solchen
Rerun im PR unter „Nicht geprüft“ nennen, mit Lauf-ID und Fehlerzeile.

Kein Anlauf sind auch: eine Korrektur am PR-Text für einen Check, der nur den Text liest
(`gh pr edit <n> --body-file <Datei>`), und ein roter externer Check, der nicht required ist
(**CI grün** in Schritt 6).

## Nachziehen

Auslöser: die Leitstelle meldet, dass der Default-Branch sich bewegt hat und dieser PR damit
kollidiert oder dasselbe Paket berührt.

1. `git fetch`, dann den Default-Branch in den Feature-Branch mergen (kein Rebase, kein Force-Push).
2. Konflikte nach Absicht lösen: für jede Seite nachlesen, was ihr Commit bzw. Ticket wollte. Ist
   unklar, welche Absicht gilt: **Meldung** `SPRECHWUNSCH`.
3. Betroffene Prüfungen nach **Prüfen** wiederholen, pushen.
4. Gibt es schon einen PR: dort kommentieren „Nachgezogen <Datum Uhrzeit UTC>“ mit einer
   Zusammenfassung, was sich am eigenen Diff geändert hat. Ohne PR entfällt der Kommentar.

Fertig, wenn der PR wieder grün ist. **Meldung** `FEUER AUS` mit dem Hinweis „nachgezogen“.
