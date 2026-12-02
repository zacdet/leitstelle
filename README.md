# work-like-matt

My personal way of working with [Claude Code](https://code.claude.com), built on
[Matt Pocock's skills](https://github.com/mattpocock/skills) instead of superpowers.

The rules live in your own user folder (`~/.claude`), not in your repos. People who work in the same repos
do not notice them. They apply in the terminal and in the Claude desktop app (Code tab).

The rules and the cheat sheet are in German by default. English versions are next to them (`_en`); see
[Switch to English](#switch-to-english).

## What's inside

| File | Purpose |
| --- | --- |
| `arbeitsweise.md` | The rules for the agent (German): the flow, branches, review, finishing work, and what replaces superpowers. |
| `spickzettel.md` | Cheat sheet for you (German): what to type when. |
| `arbeitsweise_en.md`, `spickzettel_en.md` | The same two files in English. |
| `lokal.beispiel.md` | Template for `lokal.md`: your issue tracker and which repo belongs to which project. |
| `lokal.md` | Your own details. Stays on your machine and is listed in `.gitignore`. |
| `einrichten.sh` | Sets up a machine. Safe to run more than once. |

The flow: `/grill-with-docs` → `/to-spec` → `/to-tickets` → `/implement` per ticket → `/retro`.

## Set up

You need Claude Code, `git` and `jq`. Run these in a terminal (macOS or Linux):

```bash
git clone https://github.com/zacdet/work-like-matt.git ~/.claude/matt
bash ~/.claude/matt/einrichten.sh
```

The script uses only official Claude Code features:

- It installs the `mattpocock-skills` plugin for your user.
- In `~/.claude/settings.json`, it turns mattpocock on and superpowers off. The first run keeps a backup as
  `settings.json.vor-matt`.
- It adds a SessionStart hook that runs `git pull --ff-only` in `~/.claude/matt` at the start of every
  session. The hook is silent and never fails.
- It creates `lokal.md` from the template if it does not exist yet.
- It adds `@~/.claude/matt/arbeitsweise.md` and `@~/.claude/matt/lokal.md` to `~/.claude/CLAUDE.md`.

Then, by hand:

1. Fill in `~/.claude/matt/lokal.md`: your tracker, ticket prefix, assignee, and the project for each repo.
2. In the desktop app, open "+" → Plugins → Manage plugins and turn off superpowers. The app ships its own
   plugins, and a script cannot turn those off.
3. Check it: start a new session in a repo and type `/superpowers`. Nothing should come up. Then ask "Which
   tracker and project apply here?" The answer should come from `lokal.md`.

### Switch to English

If you don't work in German, switch to the English rules. In `~/.claude/CLAUDE.md`, change the line
`@~/.claude/matt/arbeitsweise.md` to `@~/.claude/matt/arbeitsweise_en.md`. Running `einrichten.sh` again keeps
your choice. Use `spickzettel_en.md` as your cheat sheet. The template `lokal.beispiel.md` is in German; write
your `lokal.md` in whichever language you like.

## Keep up to date

There is nothing to do. The hook pulls the latest rules at the start of every session. New rules apply from
the next session on.

To update right away:

```bash
git -C ~/.claude/matt pull --ff-only
```

If `einrichten.sh` changes, run it again. It only adds what is missing.

## Change the rules

Edit the files in `~/.claude/matt`, then commit and push. Your other machines pick up the change at their
next session start.

## Undo

Delete the two `@~/.claude/matt/…` lines from `~/.claude/CLAUDE.md`, and copy
`~/.claude/settings.json.vor-matt` back to `~/.claude/settings.json`.

## Related

[claude-mods](https://github.com/zacdet/claude-mods): my Claude Code mods. A theme that changes color as the
context fills up, and a status line above the prompt with branch, ticket, PR state and usage.
