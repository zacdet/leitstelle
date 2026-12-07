# leitstelle

My personal way of working with [Claude Code](https://code.claude.com). One chat, the **Leitstelle**
(German for a fire service dispatch centre), hands work to other sessions, keeps a status board and merges
when I say so. I only answer the questions that are mine to answer.

It is built on [Matt Pocock's skills](https://github.com/mattpocock/skills) (grilling, TDD, code review, PR
text) instead of superpowers. What this repo adds is who starts the next step: a planning session per job, an
implementation session per ticket, and a retro at the end, all started for you.

The rules live in your own user folder (`~/.claude`), not in your repos. People who work in the same repos
do not notice them.

The rules and the cheat sheet are in German by default. English versions are next to them (`_en`); see
[Switch to English](#switch-to-english). The skills are German only, and so are their commands and status
words.

## What's inside

| File | Purpose |
| --- | --- |
| `skills/leitstelle/` | The dispatcher (`/leitstelle`). Needs the session tools of the Claude desktop app. Also holds the acceptance step (`abnahme.md`), its read-only signal script (`abnahme.sh`, needs `gh` and `jq`; `--offen` checks an open PR) and `jev.sh`, the optional second opinion (below). |
| `skills/erkundung/` | Planning: triage, one job brief (Einsatzauftrag: goal, acceptance criteria, numbered questions), spec and tickets in one session. |
| `skills/umsetzen/` | Implementation: one ticket up to an open, green PR. |
| `skills/nachbesprechung/` | Retro over all sessions of a finished spec. |
| `skills/leitstelle-einrichten/` | Setup helper (`/leitstelle-einrichten`): asks for your tracker, repos, starting values, environment (local or SSH server, browser) and Jev, writes `lokal.md` and checks the setup. |
| `arbeitsweise.md` | The rules for the agent (German): the flow, branches, review, finishing work, and what replaces superpowers. |
| `spickzettel.md` | Cheat sheet for you (German): what to type when. |
| `arbeitsweise_en.md`, `spickzettel_en.md` | The same two files in English. |
| `lokal.beispiel.md` | Template for `lokal.md`: your issue tracker and which repo belongs to which project. |
| `lokal.md` | Your own details. Stays on your machine and is listed in `.gitignore`. |
| `einrichten.sh` | Sets up a machine. Safe to run more than once. |

The flow: `/leitstelle <spec, tickets or idea>` → answer the job brief in the Leitstelle → `merge <TICKET>`
→ accept the finished job (`abgenommen <TICKET>`) → pick from the retro's suggestions. Without the desktop
app you start the steps yourself: `erkundung`, then `umsetzen` per ticket, then the acceptance step, then,
for a spec, `nachbesprechung`.

Each rebuild of the flow gets a tag (`stand-<date>`) on the commit before it, so you can go back.

## Set up

You need Claude Code, `git` and `jq`. Run these in a terminal (macOS or Linux):

```bash
git clone https://github.com/zacdet/leitstelle.git ~/.claude/leitstelle
```

```bash
bash ~/.claude/leitstelle/einrichten.sh
```

The script uses only official Claude Code features:

- It installs the `mattpocock-skills` plugin for your user.
- In `~/.claude/settings.json`, it turns mattpocock on and superpowers off. The first run keeps a backup as
  `settings.json.vor-leitstelle`.
- It adds a SessionStart hook that runs `git pull --ff-only` in `~/.claude/leitstelle` at the start of every
  session. The hook is silent and never fails.
- It creates `lokal.md` from the template if it does not exist yet.
- It adds `@~/.claude/leitstelle/arbeitsweise.md` and `@~/.claude/leitstelle/lokal.md` to
  `~/.claude/CLAUDE.md`.
- It links every folder under `skills/` into `~/.claude/skills`, so Claude loads the skills in every
  project. A folder of your own with the same name is left alone.

Then, by hand:

1. Start a new Claude session and type `/leitstelle-einrichten`. It asks for your tracker (tickets through
   an MCP such as Linear, GitHub Issues, or local markdown), the project for each repo, your assignee and
   the Leitstelle's starting values, writes `~/.claude/leitstelle/lokal.md` and checks the setup. You can
   run it again at any time, or edit `lokal.md` by hand.
2. In the desktop app, open "+" → Plugins → Manage plugins and turn off superpowers. The app ships its own
   plugins, and a script cannot turn those off.
3. Check it: start a new session in a repo and type `/superpowers`. Nothing should come up. Then ask "Which
   tracker and project apply here?" The answer should come from `lokal.md`.

### Coming from work-like-matt

This repo used to be called `work-like-matt` and lived in `~/.claude/matt`. Move the folder and run the
script again. It replaces the old hook and the old import lines.

```bash
mv ~/.claude/matt ~/.claude/leitstelle
```

```bash
bash ~/.claude/leitstelle/einrichten.sh
```

The tag `prod-2026-12-03` is the last state of the old flow, where you start every step yourself.

### Switch to English

If you don't work in German, switch to the English rules. In `~/.claude/CLAUDE.md`, change the line
`@~/.claude/leitstelle/arbeitsweise.md` to `@~/.claude/leitstelle/arbeitsweise_en.md`. Running
`einrichten.sh` again keeps your choice. Use `spickzettel_en.md` as your cheat sheet. The template
`lokal.beispiel.md` is in German; write your `lokal.md` in whichever language you like.

## Keep up to date

There is nothing to do. The hook pulls the latest rules and skills at the start of every session. They apply
from the next session on.

To update right away:

```bash
git -C ~/.claude/leitstelle pull --ff-only
```

If `einrichten.sh` changes or a skill is added, run it again. It only adds what is missing.

## Change the rules

Edit the files in `~/.claude/leitstelle`, then commit and push. Your other machines pick up the change at
their next session start.

## Undo

Delete the two `@~/.claude/leitstelle/…` lines from `~/.claude/CLAUDE.md`, remove the links to this folder
from `~/.claude/skills`, and copy the settings backup back to `~/.claude/settings.json`.

## Related

[claude-mods](https://github.com/zacdet/claude-mods): my Claude Code mods. A theme that changes color as the
context fills up, a status line above the prompt with branch, ticket, PR state and usage, and `schwer`,
which keeps a shared machine from being overloaded.
