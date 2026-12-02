# Cheat sheet: working with Claude (Matt Pocock flow)

For you. What to type when. The rules for the agent are in `arbeitsweise_en.md`.

## Starting a session

- Always start at the **repo root**, never in the folder above it.
- Quick check: type `/superpowers`. Nothing should come up.

## Big or small?

- **Small:** fits in one session, one PR. → `/grill-with-docs`, then straight to `/implement`.
- **Big:** several PRs or days. → Grilling, spec, tickets, then `/implement` per ticket.

When in doubt, start with `/grill-with-docs`. At the end, Claude tells you which way fits.

## Big flow

| # | You type | What you do |
| --- | --- | --- |
| 1 | `/grill-with-docs <idea in 1–2 sentences>` | Answer the questions. "Recommendation ok" is enough. |
| 2 | `/to-spec` | Confirm the test points. Claude creates the spec in the tracker. |
| 3 | `/to-tickets` | Check the split, then "ok". |
| 4 | `/clear` | – |
| 5 | `/implement <TICKET>` | Nothing, until the PR is there. |
| 6 | Read and merge the PR | Then tell Claude: "merged". Claude cleans up. |
| 7 | `/clear`, then `/implement` for the next ticket | Until all tickets are done. |
| 8 | `/retro` | Say which suggestions to adopt. |

Steps 1–3 in **one** session. After each step, Claude names the next command.

### Alternative for big things

From about 5 tickets: instead of steps 5–7, run `/mattpocock-skills:implement-spec <spec TICKET>` once.
Claude builds all unblocked tickets in parallel in worktrees and merges them onto an integration branch;
you only review the integration PR.

## Small flow

| # | You type | What you do |
| --- | --- | --- |
| 1 | `/grill-with-docs <idea>` | Answer the questions. |
| 2 | `/implement` | Claude creates the ticket and builds. |
| 3 | Merge the PR, then "merged" | – |

## Working in parallel

- Different repos: one session per repo.
- Same repo: each task with worktree turned on (app) or its own worktree.
- Plan one after another, `/implement` in parallel. 2–3 sessions at a time is realistic.

## When something is stuck

- Claude misunderstood something: `/wait-what`.
- Something is broken and the cause is unclear: `/diagnosing-bugs`.
- Not sure which command fits: `/ask-matt <situation>`.
- Session very long: `/compact` at a step boundary.

## New repo

Add a line to the "project per repo" table in `lokal.md`. Nothing else.
