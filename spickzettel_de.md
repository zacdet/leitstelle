# Spickzettel: Arbeiten mit Claude (Matt-Pocock-Ablauf)

Für dich. Was du wann tippst. Die Regeln für den Agenten stehen in `arbeitsweise_de.md`.

## Session starten

- Immer an der **Repo-Wurzel** starten, nie im Ordner darüber.
- Kurz prüfen: `/superpowers` tippen, es darf nichts kommen.

## Groß oder klein?

- **Klein:** passt in eine Session, ein PR. → `/grill-with-docs`, dann direkt `/implement`.
- **Groß:** mehrere PRs oder Tage. → Grillen, Spec, Tickets, dann je Ticket `/implement`.

Im Zweifel mit `/grill-with-docs` anfangen. Claude sagt am Ende, welcher Weg passt.

## Großer Ablauf

| # | Du tippst | Was du dabei tust |
| --- | --- | --- |
| 1 | `/grill-with-docs <Idee in 1–2 Sätzen>` | Fragen beantworten. „Empfehlung ok“ reicht. |
| 2 | `/to-spec` | Testpunkte bestätigen. Claude legt die Spec im Tracker an. |
| 3 | `/to-tickets` | Aufteilung prüfen, dann „ok“. |
| 4 | `/clear` | – |
| 5 | `/implement <TICKET>` | Nichts, bis der PR da ist. |
| 6 | PR lesen und mergen | Dann in Claude: „gemergt“. Claude räumt auf. |
| 7 | `/clear`, dann `/implement` fürs nächste Ticket | Bis alle Tickets durch sind. |
| 8 | `/retro` | Sagen, welche Vorschläge umgesetzt werden. |

Schritte 1–3 in **einer** Session. Claude nennt nach jedem Schritt den nächsten Befehl.

### Alternative für große Sachen

Ab etwa 5 Tickets: statt 5–7 einmal `/mattpocock-skills:implement-spec <Spec-TICKET>`. Claude baut alle
freien Tickets parallel in Worktrees und führt sie auf einem Sammel-Branch zusammen; du prüfst nur
den Sammel-PR.

## Kleiner Ablauf

| # | Du tippst | Was du dabei tust |
| --- | --- | --- |
| 1 | `/grill-with-docs <Idee>` | Fragen beantworten. |
| 2 | `/implement` | Claude legt das Ticket an und baut. |
| 3 | PR mergen, dann „gemergt“ | – |

## Parallel arbeiten

- Verschiedene Repos: je Repo eine Session.
- Dasselbe Repo: jede Aufgabe mit eingeschaltetem Worktree (App) bzw. eigenem Worktree.
- Planen nacheinander, `/implement` parallel. 2–3 Sessions gleichzeitig sind realistisch.

## Wenn etwas hakt

- Claude hat etwas falsch verstanden: `/wait-what`.
- Etwas ist kaputt, Ursache unklar: `/diagnosing-bugs`.
- Unklar, welcher Befehl passt: `/ask-matt <Situation>`.
- Session sehr lang: an einer Schrittgrenze `/compact`.

## Neues Repo

In `lokal.md` eine Zeile in die Tabelle „Projekt je Repo“ eintragen. Sonst nichts.
