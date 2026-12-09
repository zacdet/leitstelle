# How I work: Leitstelle

Personal rules that apply in every repo and on every machine. They are not stored in the repos and affect
no one else. A repo's own rules (`CLAUDE.md`, `docs/agents/`) take precedence, with one exception:
superpowers (see below).

The building blocks are Matt Pocock's skills (`mattpocock-skills`). Who starts the next step is settled by
the skills in this repo: `leitstelle` (dispatch), `erkundung` (planning), `umsetzen` (implementation) and
`nachbesprechung` (retro). The skills themselves are written in German.

Whatever applies only to this user (tracker, projects, ticket id, assignee, the Leitstelle's starting
values) is in `lokal.md`.
If a step needs a detail that is missing there: ask, don't guess.

## Agent skills

### Issue tracker

See `lokal.md`. In general:

- Search for duplicates before creating a ticket.
- Sub-tickets use the parent relation, blockers use the native relation, not text.
- Add or remove labels one at a time; never replace the whole list.
- Tickets with a different assignee: don't change their status, only comment.

### Triage labels

The five standard labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. Both are created only during grilling.

## Flow

Erkundung (planning) with an Einsatzauftrag (job brief) → one Trupp (implementation session) per ticket
→ Abnahme (acceptance) → Nachbesprechung (retro).

Below, `<TICKET>` stands for the ticket id from `lokal.md` (e.g. `ABC-123`), and `<ticket>` for the same id
in lowercase.

- **With the Leitstelle (desktop app):** The human types `/leitstelle <spec, tickets or idea>`. The
  Leitstelle starts one Erkundung per job, one Trupp per ticket and the Nachbesprechung at the end, keeps
  the status board (Lagebild), presents the job brief and the acceptance page, and merges on
  `merge <TICKET>`.
- **Without the Leitstelle (terminal, single session):** `erkundung <TICKET or idea>`, then per ticket in a
  fresh context `umsetzen <TICKET>`, after the last ticket of a job (a spec, or the one ticket of a
  small job) the acceptance step from `~/.claude/leitstelle/skills/leitstelle/abnahme.md` (the human
  writes "Abnahme <TICKET>"), for a spec then `nachbesprechung <spec TICKET>`. After a follow-up
  ticket ("Nacharbeit zu <TICKET>"), the acceptance is for the ticket it names. Every step ends with a line **Next step:** with the exact command,
  including `/clear` and the ticket number (e.g. `/clear`, then `umsetzen <TICKET>`).
- A small job that fits in one session: the Erkundung implements it itself.
- Matt's step commands (`/grill-with-docs`, `/to-spec`, `/to-tickets`, `/implement`, `/retro`,
  `/mattpocock-skills:implement-spec`) still apply when the human calls them. For `implement-spec` the
  integration branch is its own `feat/<ticket>-<short>` branch, never the default branch.
- When the human writes "merged" after a PR (in any language): **Finishing** (below), then the next step.

## Implementation

1. Move the ticket to `In Progress`. A small change without a ticket: create one first.
2. Branch `feat/<ticket>-<short>` (or `fix/`, `docs/`) from the repo's default branch
   (`git symbolic-ref --short refs/remotes/origin/HEAD`). Never commit to the default branch.
3. `/tdd` at the points agreed in the spec.
4. Check commands from the repo docs or `package.json`. The actual output goes into the PR.
5. The commit subject ends with `(<TICKET>)`.
6. Push, open a PR against the default branch, move the ticket to `In Review`.

## Review

- Always `mattpocock-skills:code-review` with the full name; the short name hits the built-in review.
- Fixed point: the default branch. Spec source: `(<TICKET>)` in the commit → ticket → its parent.

## Merge and finishing

- The human merges, or says explicitly "merge it" (in the Leitstelle: `merge <TICKET>`). Then
  `gh pr merge <n> --squash --delete-branch`. The one exception: "Merge mit Jev" in `lokal.md`, only in
  the Leitstelle and only where the repo's rules do not tie the merge to the human's word.
- A ticket is done when the checks with their output are in the PR, the PR is merged, the ticket is
  `Done` (with a closing comment and the PR link), and the branch is deleted remotely and locally.
  If the repo asks for more (e.g. deploy and a live check before `Done`), the repo wins; that check
  (Nachweis) is done by `umsetzen nachweis <TICKET>`. It also comes before `Done` without such a
  rule when merging the PR deploys and the deploy state can be checked (a GitHub signal or a version
  endpoint named in the repo docs).
- After the last ticket of a job: for a spec close the spec ticket the same way, then the acceptance
  step (`~/.claude/leitstelle/skills/leitstelle/abnahme.md`), for a spec then the Nachbesprechung.

## Changing the guardrails

Applies to changes to the skills, rules, hooks and scripts of this flow and to your own mods.

- If the human leaves the scope open ("maybe", "could also"), that is first a scope question, with a
  recommendation. Building starts only after the answer.
- One commit and one review round per change. A fix round checks only the fix and the places it
  affects; the next change starts after that.
- Mechanics (states, API queries, case distinctions) go into a script with a test; judgement and
  reasons go into the text. What a script decides is not repeated as prose.
- Before every commit run the repo's check: here `bash pruefe.sh` at the root, for a mod
  `schwer claude plugin test <mod folder>`. Red is not committed.

## superpowers

Turned off. If a repo asks for superpowers skills, follow the intent of that rule with these commands:

| Repo asks for | Instead |
| --- | --- |
| `brainstorming`, `writing-plans` | `erkundung` |
| `subagent-driven-development`, `executing-plans` | `umsetzen` per ticket, through the Leitstelle or by hand: a fresh session per ticket; the two-axis `mattpocock-skills:code-review` covers the two-stage review |
| `test-driven-development` | `/tdd` |
| `systematic-debugging` | `/diagnosing-bugs` |
| `verification-before-completion`, `requesting-code-review` | Checks with output, `mattpocock-skills:code-review` |
| `finishing-a-development-branch` | Finishing: **Merge and finishing** (above), or the Leitstelle's end of job (Einsatzende) |

If a `superpowers:` skill shows up anyway: don't use it, and tell the human.
