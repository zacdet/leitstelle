# Cheat sheet: working with the Leitstelle

For you. What to type when. The rules for the agent are in `arbeitsweise_en.md`. The commands and status
words are German because the skills are.

## Starting a session

- Always start at the **repo root**, never in the folder above it.
- Quick check: type `/superpowers`. Nothing should come up.

## With the Leitstelle (desktop app)

One session per repo is the Leitstelle (dispatch). It starts all other sessions itself.

| # | You type | Where | What happens |
| --- | --- | --- | --- |
| 1 | `/leitstelle <spec TICKET, tickets or idea>` | Leitstelle | It starts an Erkundung (planning), or one Trupp (implementation session) per unblocked ticket. |
| 2 | Answer the grilling questions. "Recommendation ok" is enough. | Erkundung | Only questions about scope, customer, data and cost reach you. |
| 3 | Confirm the plan ("ok") | Erkundung | Spec and tickets are created in the tracker. Small jobs need no ok. |
| 4 | Read the PR, then `merge <TICKET>` | Leitstelle | Or `merge alle <spec TICKET>` once for all PRs of the spec. `stopp` ends that. |
| 5 | Pick suggestions ("do 1–3") | Nachbesprechung (retro) | It starts by itself when the spec is done. |
| 6 | "Yes" to archiving | Leitstelle | Sessions are archived, branches deleted. |

The Leitstelle's **Lagebild** (status board) tells you where you are needed: waiting for you, running, done.

- `weiter`: repeat the reconcile pass when something seems stuck.
- When the Leitstelle shows a card for a start: click it. The app allows starts only on your word.
- `Grenze 7`, `Schwelle 90 %`: more or fewer Trupps at once, stop earlier or later.

### Status words of the sessions

| Word | Means |
| --- | --- |
| `LAGEMELDUNG` | Interim status. The session keeps working. |
| `SPRECHWUNSCH` | You have to answer there. |
| `MAYDAY` | The session is stuck and says what it needs. |
| `FEUER AUS` | The result is there: tickets, a PR or suggestions. |

## Without the Leitstelle (terminal or a single session)

| # | You type | What you do |
| --- | --- | --- |
| 1 | `erkundung <TICKET or idea in 1–2 sentences>` | Answer the questions, confirm the plan. |
| 2 | `/clear`, then `umsetzen <TICKET>` | Nothing, until the PR is there. |
| 3 | Read and merge the PR | Then tell Claude: "merged". Claude cleans up. |
| 4 | Steps 2–3 per ticket | Until all tickets are done. |
| 5 | `nachbesprechung <spec TICKET>` | Say which suggestions to adopt. |

After each step, Claude names the next command. A small job is already at the PR after step 1.

## When something is stuck

- Claude misunderstood something: `/wait-what`.
- Something is broken and the cause is unclear: `/diagnosing-bugs`.
- Not sure which command fits: `/ask-matt <situation>`.
- Session very long: `/compact` at a step boundary.

## New repo

Type `/leitstelle-einrichten`, or add a line to the "project per repo" table in `lokal.md`. Nothing else.
