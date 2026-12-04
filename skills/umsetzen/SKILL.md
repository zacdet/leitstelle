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

Fertig, wenn jedes Abnahmekriterium des Tickets durch einen Test oder eine Prüfung gedeckt ist.

## 4. Prüfen

Die Prüfbefehle des Repos für den **Ausschnitt** des Tickets nach **Prüfen** aus `gemeinsam.md`
ausführen und die tatsächliche Ausgabe aufheben; sie kommt wörtlich in den PR.

## 5. Review

Das Skill-Werkzeug mit `mattpocock-skills:code-review` (voller Name) aufrufen. Fester Punkt: der
Default-Branch. Spec-Quelle: Ticket → Parent. Die Review-Agenten im selben Zug abwarten; endet der
Zug doch vorher: **Meldung** `LAGEMELDUNG`. Befunde beheben.

## 6. PR

Commit-Betreff nach Repo-Regel, Push, PR gegen den Default-Branch. Den Text mit
`mattpocock-skills:pr` formen. Er enthält die Ausgabe jeder Prüfung, das Ergebnis des Reviews und
diese Abschnitte mit genau diesen Überschriften; ein leerer Abschnitt enthält nur das Wort `keine`
(die Abnahme liest sie maschinell):

- `## Angenommen`: die Liste aus Spec, Ticket und unterwegs.
- `## Abweichungen`: wo der PR vom Ticket oder vom Einsatzauftrag abweicht.
- `## Zur Abnahme`: was der Trupp nach **Angenommen** (`gemeinsam.md`) selbst entschieden hat und
  Umfang oder Verhalten betrifft.
- `## Nicht geprüft`: was weder lokal noch in der CI geprüft wurde.

Ticket auf
`In Review`. Dann die CI am PR im selben Zug abwarten: `gh pr checks <n> --watch` im Vordergrund mit
dem größten Timeout, bei Ablauf erneut. So fällt die Meldung in den Zug, der die Leitstelle weckt.

Fertig, wenn die CI grün ist. Dann **Meldung** `FEUER AUS` mit PR-Link und drei Zeilen: was gebaut
wurde, Ergebnis der Prüfungen und des Reviews, Zahl der Einträge unter „Angenommen“.

## Zwei Anläufe

Rote Prüfungen, Review-Befunde und rote CI behebt die Session selbst. Jede erneute Runde
Prüfen → Review nach einem Fehlschlag ist ein Anlauf. Nach dem zweiten erfolglosen Anlauf:
**Meldung** `MAYDAY`, mit dem, was versucht wurde, der letzten Ausgabe und dem, was vom Menschen
gebraucht wird. Der Branch bleibt gepusht, das Ticket auf `In Progress`.

## Nachziehen

Auslöser: die Leitstelle meldet, dass der Default-Branch sich bewegt hat.

1. `git fetch`, dann den Default-Branch in den Feature-Branch mergen (kein Rebase, kein Force-Push).
2. Konflikte nach Absicht lösen: für jede Seite nachlesen, was ihr Commit bzw. Ticket wollte. Ist
   unklar, welche Absicht gilt: **Meldung** `SPRECHWUNSCH`.
3. Betroffene Prüfungen nach **Prüfen** wiederholen, pushen.
4. Im PR kommentieren: „Seit <Zeitpunkt> geändert“ mit einer Zusammenfassung des Unterschieds.

Fertig, wenn der PR wieder grün ist. **Meldung** `FEUER AUS` mit dem Hinweis „nachgezogen“.
