# Arbeitsweise: Leitstelle

Persönliche Regeln, gelten in jedem Repo und auf jedem Rechner. Sie stehen nicht in den Repos und
betreffen niemanden sonst. Die Regeln eines Repos (`CLAUDE.md`, `docs/agents/`) gehen vor, mit einer
Ausnahme: superpowers (siehe unten).

Die Bausteine sind Matt Pococks Skills (`mattpocock-skills`). Wer den nächsten Schritt startet,
regeln die eigenen Skills `leitstelle`, `erkundung`, `umsetzen` und `nachbesprechung`.

Was nur für diesen Benutzer gilt (Tracker, Projekte, Ticket-Kennung, Assignee, Startwerte der
Leitstelle), steht in `lokal.md`.
Fehlt dort eine Angabe, die ein Schritt braucht: fragen, nicht raten.

## Agent skills

### Issue tracker

Siehe `lokal.md`. Allgemein:

- Vor dem Anlegen nach Dubletten suchen.
- Unterticket über die Parent-Relation, Blocker als native Relation, nicht als Text.
- Labels einzeln hinzufügen oder entfernen, nie die ganze Liste ersetzen.
- Tickets mit anderem Assignee: Status nicht ändern, nur kommentieren.

### Triage labels

Die fünf Standard-Labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`.

### Domain docs

Single-context: ein `GLOSSARY.md` und `docs/adr/` an der Repo-Wurzel. Beides entsteht erst beim Grillen.

## Ablauf

Erkundung mit Einsatzauftrag → je Ticket ein Trupp → Abnahme → Nachbesprechung.

`<TICKET>` steht unten für die Ticket-Kennung aus `lokal.md` (z. B. `ABC-123`), `<ticket>` für dieselbe
Kennung kleingeschrieben.

- **Mit Leitstelle (Desktop-App):** Der Mensch tippt `/leitstelle <Spec, Tickets oder Idee>`. Die
  Leitstelle startet je Einsatz eine Erkundung, je Ticket einen Trupp und am Ende die
  Nachbesprechung, führt das Lagebild, legt Einsatzauftrag und Abnahme vor und merged auf
  `merge <TICKET>`.
- **Ohne Leitstelle (Terminal, einzelne Session):** `erkundung <TICKET oder Idee>`, danach je Ticket
  in frischem Kontext `umsetzen <TICKET>`, nach dem letzten Ticket eines Einsatzes (Spec, oder das
  eine Ticket eines kleinen Einsatzes) die Abnahme nach
  `~/.claude/leitstelle/skills/leitstelle/abnahme.md` (der Mensch schreibt „Abnahme <TICKET>“),
  bei einer Spec danach `nachbesprechung <Spec-TICKET>`. Nach einem Nacharbeits-Ticket („Nacharbeit
  zu <TICKET>“) gilt die Abnahme dem dort genannten Ticket. Jeder Schritt endet mit einer Zeile **Nächster Schritt:**
  mit dem genauen Befehl, einschließlich `/clear` und Ticketnummer (z. B. `/clear`, dann
  `umsetzen <TICKET>`).
- Kleiner Einsatz, der in eine Session passt: Die Erkundung setzt ihn selbst um.
- Matts Schritt-Befehle (`/grill-with-docs`, `/to-spec`, `/to-tickets`, `/implement`, `/retro`,
  `/mattpocock-skills:implement-spec`) gelten weiter, wenn der Mensch sie selbst aufruft. Bei
  `implement-spec` ist der Integrations-Branch ein eigener `feat/<ticket>-<kurz>`-Branch, nie der
  Default-Branch.
- Schreibt der Mensch nach einem PR „gemergt“: **Abschluss** (unten), dann der nächste Schritt.

## Umsetzung

1. Ticket auf `In Progress`. Kleine Änderung ohne Ticket: erst eins anlegen.
2. Branch `feat/<ticket>-<kurz>` (bzw. `fix/`, `docs/`) vom Default-Branch des Repos
   (`git symbolic-ref --short refs/remotes/origin/HEAD`). Nie auf den Default-Branch committen.
3. `/tdd` an den in der Spec vereinbarten Stellen.
4. Prüfbefehle aus der Repo-Doku bzw. `package.json`. Die tatsächliche Ausgabe kommt in den PR.
5. Commit-Betreff endet auf `(<TICKET>)`.
6. Push, PR gegen den Default-Branch, Ticket auf `In Review`.

## Review

- Immer `mattpocock-skills:code-review` mit vollem Namen; der kurze Name trifft das eingebaute Review.
- Fester Punkt: der Default-Branch. Spec-Quelle: `(<TICKET>)` im Commit → Ticket → dessen Parent.

## Merge und Abschluss

- Der Mensch merged oder sagt ausdrücklich „merge es“ (in der Leitstelle: `merge <TICKET>`). Dann
  `gh pr merge <n> --squash --delete-branch`. Einzige Ausnahme: „Merge mit Jev“ in `lokal.md`, nur in
  der Leitstelle und nur, wo die Regeln des Repos den Merge nicht an das Wort des Menschen binden.
- Fertig ist ein Ticket, wenn die Prüfungen mit Ausgabe im PR stehen, der PR gemergt ist, das Ticket auf
  `Done` steht (mit Abschluss-Kommentar und PR-Link) und der Branch remote und lokal gelöscht ist.
  Verlangt das Repo mehr (z. B. Deploy und Live-Prüfung vor `Done`), gilt das Repo; diesen Nachweis
  macht `umsetzen nachweis <TICKET>`. Er kommt auch ohne solche Regel vor `Done`, wenn der Merge
  des PRs deployt und der Deploy-Stand prüfbar ist (GitHub-Signal oder Versions-Endpunkt laut
  Repo-Doku).
- Nach dem letzten Ticket eines Einsatzes: bei einer Spec das Spec-Ticket ebenso schließen, dann die
  Abnahme (`~/.claude/leitstelle/skills/leitstelle/abnahme.md`), bei einer Spec danach die
  Nachbesprechung.

## Leitplanken ändern

Gilt für Änderungen an Skills, Regeln, Hooks und Skripten dieses Ablaufs und der eigenen Mods.

- Lässt der Mensch den Umfang offen („vielleicht“, „könnte auch“), ist das zuerst eine Frage zum
  Umfang, mit Empfehlung. Gebaut wird erst nach seiner Antwort.
- Je Neuerung ein Commit und eine eigene Prüfrunde. Eine Nachbesserung prüft nur die Korrektur und
  die Stellen, auf die sie wirkt; die nächste Neuerung beginnt erst danach.
- Mechanik (Zustände, API-Abfragen, Fallunterscheidungen) gehört in ein Skript mit Test, Ermessen
  und Gründe in den Text. Was ein Skript entscheidet, steht nicht zusätzlich als Prosa da.
- Vor jedem Commit die Prüfung des Repos: hier `bash pruefe.sh` an der Wurzel, bei einem Mod
  `schwer claude plugin test <Mod-Ordner>`. Rot wird nicht committet.

## superpowers

Abgeschaltet. Verlangt ein Repo superpowers-Skills, gilt die Absicht der Regel mit diesen Befehlen:

| Repo verlangt | Stattdessen |
| --- | --- |
| `brainstorming`, `writing-plans` | `erkundung` |
| `subagent-driven-development`, `executing-plans` | `umsetzen` je Ticket, über die Leitstelle oder von Hand: frische Session je Ticket; das zweiachsige `mattpocock-skills:code-review` erfüllt das Zwei-Stufen-Review |
| `test-driven-development` | `/tdd` |
| `systematic-debugging` | `/diagnosing-bugs` |
| `verification-before-completion`, `requesting-code-review` | Prüfung mit Ausgabe, `mattpocock-skills:code-review` |
| `finishing-a-development-branch` | Abschluss: **Merge und Abschluss** (oben) bzw. Einsatzende der Leitstelle |

Taucht trotzdem ein `superpowers:`-Skill auf: nicht nutzen und dem Menschen melden.
