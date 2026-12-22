# Cheat sheet: working with the Leitstelle

For you. What to type when. The rules for the agent are in `arbeitsweise_en.md`. The commands and status
words are German because the skills are.

## Starting a session

- Always start at the **repo root**, never in the folder above it.
- Quick check: type `/superpowers`. Nothing should come up.

## With the Leitstelle (desktop app)

One session per repo is the Leitstelle (dispatch). It starts all other sessions itself. Before the
alarm, check the picker: the model from `lokal.md` (e.g. Opus 5.5), effort high.

| # | You type | Where | What happens |
| --- | --- | --- | --- |
| 1 | `/leitstelle <spec TICKET, tickets or idea>` | Leitstelle | It starts an Erkundung (planning), or one Trupp (implementation session) per unblocked ticket. With a topic in front (`/leitstelle Unify number formats: ABC-1, ABC-2`), raw tickets become one job with one job brief and one acceptance. |
| 2 | Answer the Einsatzauftrag (job brief): `ja <TICKET>` or `<TICKET>:` with answers to the numbers (`ABC-69: 1 ja, 2 b` accepts the recommendation for question 1 and picks option b for question 2; a is always the recommendation, `2 a+b` joins options marked as combinable; numbers you leave out stay open and come back) | Leitstelle | Goal, acceptance criteria and your questions on one page. The Leitstelle relays your answer to the Erkundung; spec and tickets are created. Small jobs without open questions run without a stop, except after a single question: then one `ja <TICKET>`. |
| 3 | Hand-over (Übergabe): read the page, try it out, then `übergeben <TICKET>` or `nacharbeit <TICKET>: <text>` | Leitstelle | Only in repos with Übergabe (a line in `lokal.md`, or a merge by your account failed there for lack of rights). In repos without push rights the Leitstelle starts nothing. Comes as soon as every ticket of the job has a green PR. Try it on the PR's preview deployment, otherwise in the preview the Trupp starts on its own port; if Claude runs over SSH, the page carries the ready `ssh -N -L …` command. The Leitstelle writes the checked head to the PRs and tickets. If a PR changes after that, the hand-over is stale and comes back briefly, showing only what is new. |
| 4 | Read the PR, then `merge <TICKET>` | Leitstelle | Or `merge alle <spec TICKET>` once for all PRs of the spec. `stopp` ends that. Free words like "merge everything" merge nothing; the Leitstelle asks back with `merge alle <spec>` or `merge <TICKET>`. Before the merge, `nacharbeit <TICKET>: <text>` goes to the Trupp, into the same PR. If merging a PR applies database changes, the merge line says so, and that PR always needs `merge <TICKET>`. If it contains a migration you apply after the merge, the Leitstelle asks for both at once: `merge <TICKET> mit migration` merges and applies it as the repo docs say; after `merge <TICKET>` it stays open until you apply it yourself and type `migration <TICKET> angewandt`. The Nachweis waits until then. With Übergabe the Leitstelle merges only after `übergeben`, otherwise only on `merge <TICKET> ohne Übergabe`; if your account may not merge, it never merges ("merged durch andere"); after their merge or a review, type `weiter`. If `lokal.md` has "Merge mit Jev" for the repo, the Leitstelle merges small PRs without signals itself when Jev agrees; `stopp` pauses that, `Jev weiter` resumes it. |
| 5 | Acceptance: `abgenommen <TICKET>`, `abgenommen <TICKET>, offen: <points>` or name follow-up work | Leitstelle | Comes when the job is done: at most five exceptions and how to try it out. After a hand-over only what changed since then or can only be checked after the deploy; if that is nothing, the Leitstelle records the acceptance itself. You answer in the Leitstelle chat; Linear is only for reading. Open points go to the collection ticket, follow-up work becomes a new ticket. Afterwards (for a spec after the retro) the Leitstelle archives the job's sessions by itself. |
| 6 | Pick suggestions: `ja` for the recommended ones or "1–3 umsetzen" | Nachbesprechung (retro) | It starts by itself when the spec is done. In the Leitstelle with the ticket: `ja <spec TICKET>` or `<spec TICKET>: 1–3 umsetzen`. |

The Leitstelle's **Lagebild** (status board) tells you where you are needed: 👉 **Wartet auf dich**
(waiting for you) on top, each item ❓ and below it ➡️ what to type, with the ticket (`ja <TICKET>`
accepts the recommendation); at the end 🔄 **Läuft** (running) and ✅ **Fertig** (done). All messages
to you have the same form; only questions you answer by number carry a number (job brief, retro).

- Fundamental questions (Grundsatzfragen) come as a single question (Einzelfrage), alone and before the job brief, at most
  two per job: questions whose answer changes the scope or that other questions depend on. You
  answer with `ja <TICKET>` or `<TICKET>: b`. With `einzeln <TICKET>` every question of this job
  comes one at a time, including those of a job brief that is already there. `reden <TICKET>`
  opens the planning session next to the Leitstelle: you discuss the question there before you
  choose. It is decided only once you choose explicitly, there or in the Leitstelle; after
  choosing there, type `weiter` in the Leitstelle.
- Buttons (desktop app): under every turn of the Leitstelle there are up to two buttons with exactly
  the word you would otherwise type; a click counts as typed, `merge` included. `Fragen <TICKET>`
  shows the questions of a job brief, or a single question, as cards to click. The answers go on only once every number
  has one; otherwise you complete the prepared line `<TICKET>: …`. Without the app you type the
  same words.
- If a job overlaps an open one ("Berührt:" in the ticket), the Leitstelle names the merge order. If
  both touch the same function or component, it proposes a later start: `später <TICKET>` before
  `ja <TICKET>`.
- `weiter`: repeat the reconcile pass when something seems stuck, or after you answered in a
  sub-session after all.
- `stopp` in a repo whose rules tie pushes to your stop word: the Trupps stop pushing and tagging.
  `weiter frei` allows pushes and tags again.
- When the Leitstelle shows a card for a start: click it. The app allows starts only on your word.
- If a repo's rules tie `Done` to deploy and a live check, or a merge deploys and the deploy state
  can be checked, the Trupp checks read-only after the merge (Nachweis); `Done` comes after that.
  Without such rules it only confirms the deploy; looking at the result stays with the acceptance.
  If it cannot check something itself (for example because the browser lacks the login), it says
  "Nachweis offen: nicht selbst prüfbar": fix the cause, then type `nachweis <TICKET>`, and it
  checks itself. If the check
  failed, `nachweis <TICKET>` requests it again after the fix. If it says "Nachweis offen" (deploy
  not checkable): look at it live yourself, then type `nachweis <TICKET> gesehen`.
  "Nachweis offen: keine Route" means no server answers at the address; the Leitstelle then shows
  the missing setup (next point) instead of further Nachweise.
- If a setup is still missing (app at the hoster, DNS, network access), the Lagebild shows "Dein
  Teil / mein Teil, in dieser Reihenfolge" at the top. Do your part up to the first "Mein Teil",
  then type `einrichten <TICKET>`: that lets the Leitstelle save in your signed-in browser tab, for
  this setup only. Signing in stays your part.
- `Grenze 7`, `Schwelle 95 %`, `Schwelle Woche 98 %`: more or fewer Trupps at once, stop earlier or
  later (Schwelle: 5-hour limit, Schwelle Woche: weekly limit).
- If the Leitstelle says "Remote Control ist aus": turn on the switch in the column beside the
  chat, or its notifications do not reach your phone.
- If Claude runs on a server (SSH) and should look at something in a browser: connect Chrome with
  "Claude in Chrome" on your PC. `lokal.md`, section "Umgebung", tells the sessions what exists.

Way back to the state before a rebuild: `git -C ~/.claude/leitstelle checkout <tag>` (e.g.
`stand-2026-12-04`), return with `git -C ~/.claude/leitstelle checkout main`. While you are on the
tag, session start fetches no updates.

### Status words of the sessions

| Word | Means |
| --- | --- |
| `LAGEMELDUNG` | Interim status. The session keeps working. |
| 🙋 `SPRECHWUNSCH` | You have to answer: for an Erkundung in the Leitstelle, otherwise there. |
| 🚨 `MAYDAY` | The session is stuck and says what it needs. |
| `FEUER AUS` | The result is there: tickets, a PR or suggestions. |

## Without the Leitstelle (terminal or a single session)

| # | You type | What you do |
| --- | --- | --- |
| 1 | `erkundung <TICKET or idea in 1–2 sentences>` | Answer the job brief: `ja` or answers to the numbers (`1 ja, 2 b` accepts the recommendation for question 1 and picks option b for question 2). Fundamental questions come one at a time before it; with `einzeln` every question comes one at a time. |
| 2 | `/clear`, then `umsetzen <TICKET>` | Nothing, until the PR is there. |
| 3 | Read and merge the PR | Then tell Claude: "merged". Claude cleans up and first confirms the deploy (Nachweis) where one applies. |
| 4 | Steps 2–3 per ticket | Until all tickets are done. |
| 5 | `/clear`, then "Abnahme <TICKET>" (the spec, or the ticket of a small job) | Read the page, write `abgenommen <TICKET>`, `abgenommen <TICKET>, offen: <points>` or name follow-up work. |
| 6 | `nachbesprechung <spec TICKET>` (only for a spec) | Say which suggestions to adopt. |

After each step, Claude names the next command. A small job is already at the PR after step 1.

## When something is stuck

- Claude misunderstood something: `/wait-what`.
- Something is broken and the cause is unclear: `/diagnosing-bugs`.
- Not sure which command fits: `/ask-matt <situation>`.
- Session very long: `/compact` at a step boundary.

## New repo

Type `/leitstelle-einrichten`, or add a line to the "project per repo" table in `lokal.md`. Nothing else.
`/leitstelle-einrichten prüfen` only checks the prerequisites and changes nothing.
