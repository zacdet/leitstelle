# Arbeitsweise: Matt-Pocock-Skills statt superpowers

Persönliche Regeln, gelten in jedem Repo und auf jedem Rechner. Sie stehen nicht in den Repos und
betreffen niemanden sonst. Die Regeln eines Repos (`CLAUDE.md`, `docs/agents/`) gehen vor, mit einer
Ausnahme: superpowers (siehe unten).

Was nur für diesen Benutzer gilt (Tracker, Projekte, Ticket-Kennung, Assignee), steht in `lokal.md`.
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

`/grill-with-docs` → `/to-spec` → `/to-tickets` → je Ticket `/implement` → `/retro`.

`<TICKET>` steht unten für die Ticket-Kennung aus `lokal.md` (z. B. `ABC-123`), `<ticket>` für dieselbe
Kennung kleingeschrieben.

- Die Schritte, die der Mensch startet, kann der Agent nicht selbst aufrufen. Deshalb endet jeder
  Schritt mit einer Zeile **Nächster Schritt:** mit dem genauen Befehl, einschließlich `/clear` und
  Ticketnummer (z. B. `/clear`, dann `/implement <TICKET>`).
- Grillen, Spec und Tickets laufen in einem Kontext. Danach `/clear`; jedes `/implement` startet frisch.
- Kleine Änderung, die in eine Session passt: nach dem Grillen direkt `/implement` empfehlen.
- Alternative für große Specs, nur wenn der Mensch sie aufruft: `/mattpocock-skills:implement-spec`.
  Der Integrations-Branch ist ein eigener `feat/<ticket>-<kurz>`-Branch, nie der Default-Branch.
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

- Der Mensch merged oder sagt ausdrücklich „merge es“. Dann `gh pr merge <n> --squash --delete-branch`.
- Fertig ist ein Ticket, wenn die Prüfungen mit Ausgabe im PR stehen, der PR gemergt ist, das Ticket auf
  `Done` steht (mit Abschluss-Kommentar und PR-Link) und der Branch remote und lokal gelöscht ist.
  Verlangt das Repo mehr (z. B. Deploy und Live-Prüfung vor `Done`), gilt das Repo.
- Nach dem letzten Ticket einer Spec: Spec-Ticket ebenso schließen, dann `/retro`.

## superpowers

Abgeschaltet. Verlangt ein Repo superpowers-Skills, gilt die Absicht der Regel mit diesen Befehlen:

| Repo verlangt | Stattdessen |
| --- | --- |
| `brainstorming` | `/grill-with-docs` |
| `writing-plans` | `/to-spec`, dann `/to-tickets` |
| `subagent-driven-development`, `executing-plans` | `/implement` je Ticket oder `/mattpocock-skills:implement-spec` |
| `test-driven-development` | `/tdd` |
| `systematic-debugging` | `/diagnosing-bugs` |
| `verification-before-completion`, `requesting-code-review` | Prüfung mit Ausgabe, `mattpocock-skills:code-review` |

Taucht trotzdem ein `superpowers:`-Skill auf: nicht nutzen und dem Menschen melden.
