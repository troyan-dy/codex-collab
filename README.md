# codex-collab

A Claude Code skill that makes Claude treat OpenAI Codex as a standing partner. Before Claude acts on a plan, settles a technical choice or calls finished code done, it talks the matter through with Codex in a real multi-turn dialogue, shows you every line of it, and only then acts.

Codex stays read-only the whole time: it reads the repo, argues and reviews. Claude writes all the code.

## What it looks like

> Claude → Codex: The plan is to apply synergy bonuses in `startBattle()` by mutating unit stats. What breaks or is missing here?
>
> Codex: Mutating stats in place makes bonuses stack across battles, because `startBattle()` gets the roster objects, not copies. Apply them to a per-battle copy instead. OBJECT: bonuses accumulate between battles.
>
> Claude → Codex: Agreed. I'll build a battle-local copy in `startBattle()` and add a test that runs two battles in a row. Anything else?
>
> Codex: No. AGREE.

## When Claude calls Codex

- A plan of more than a couple of steps is ready, even one you already approved: you approved *what*, Codex checks *how*.
- A technical fork between approaches (data shape, library, module boundary, algorithm). Choices about what you want still come to you.
- Non-trivial code is finished, before Claude reports it done: a regular Codex review, or an adversarial review that challenges the approach.

Typos, renames, one-liners and config edits skip Codex. A topic gets at most three rounds; after that Claude decides and tells you where they disagreed.

You can also invoke it explicitly with `/codex-collab` or by asking Claude to discuss something with Codex.

## Requirements

- [Claude Code](https://claude.com/claude-code)
- The official Codex plugin for Claude Code, with Codex CLI logged in:

  ```
  /plugin marketplace add openai/codex-plugin-cc
  /plugin install codex@openai-codex
  /codex:setup
  ```

- `node` and `bash`

## Install

```bash
git clone https://github.com/troyan-dy/codex-collab ~/.claude/skills/codex-collab
```

Claude Code picks the skill up automatically. Update with `git -C ~/.claude/skills/codex-collab pull`.

The skill fires on its own when Claude matches the situation to its description. To make it fire more reliably in long sessions, add a line to your `~/.claude/CLAUDE.md`, for example:

```
Before implementing a plan, choosing between technical approaches, or reporting non-trivial code as done, use the codex-collab skill.
```

## How it works

`scripts/codex.sh` is a thin wrapper over the Codex plugin's `codex-companion.mjs` runtime:

| Command | What it does |
|---|---|
| `codex.sh ask <file>` | Starts a new read-only Codex thread with the message in `<file>` |
| `codex.sh reply <file>` | Continues the latest thread in this repo; Codex keeps the context |
| `codex.sh review [--base <ref>]` | Codex's built-in review of local changes |
| `codex.sh challenge [--base <ref>] [focus]` | Adversarial review that questions the approach |

stdout is Codex's answer only. Every exchange is also logged to `~/.claude/codex-collab/logs/<repo>/<date>.md`, which is how you can read the dialogue after unattended runs.

## License

MIT
