# How I work: Matt Pocock's skills instead of superpowers

Personal rules that apply in every repo and on every machine. They are not stored in the repos and affect
no one else. A repo's own rules (`CLAUDE.md`, `docs/agents/`) take precedence, with one exception:
superpowers (see below).

Whatever applies only to this user (tracker, projects, ticket id, assignee) is in `lokal.md`.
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

`/grill-with-docs` → `/to-spec` → `/to-tickets` → `/implement` per ticket → `/retro`.

Below, `<TICKET>` stands for the ticket id from `lokal.md` (e.g. `ABC-123`), and `<ticket>` for the same id
in lowercase.

- The agent cannot start the steps that the human starts. So every step ends with a line
  **Next step:** with the exact command, including `/clear` and the ticket number
  (e.g. `/clear`, then `/implement <TICKET>`).
- Grilling, spec and tickets run in one context. Then `/clear`; every `/implement` starts fresh.
- A small change that fits in one session: recommend `/implement` right after grilling.
- Alternative for large specs, only when the human calls it: `/mattpocock-skills:implement-spec`.
  The integration branch is its own `feat/<ticket>-<short>` branch, never the default branch.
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

- The human merges, or says explicitly "merge it". Then `gh pr merge <n> --squash --delete-branch`.
- A ticket is done when the checks with their output are in the PR, the PR is merged, the ticket is
  `Done` (with a closing comment and the PR link), and the branch is deleted remotely and locally.
  If the repo asks for more (e.g. deploy and a live check before `Done`), the repo wins.
- After the last ticket of a spec: close the spec ticket the same way, then `/retro`.

## superpowers

Turned off. If a repo asks for superpowers skills, follow the intent of that rule with these commands:

| Repo asks for | Instead |
| --- | --- |
| `brainstorming` | `/grill-with-docs` |
| `writing-plans` | `/to-spec`, then `/to-tickets` |
| `subagent-driven-development`, `executing-plans` | `/implement` per ticket or `/mattpocock-skills:implement-spec` |
| `test-driven-development` | `/tdd` |
| `systematic-debugging` | `/diagnosing-bugs` |
| `verification-before-completion`, `requesting-code-review` | Checks with output, `mattpocock-skills:code-review` |

If a `superpowers:` skill shows up anyway: don't use it, and tell the human.
