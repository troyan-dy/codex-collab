---
name: codex-collab
description: Use when a plan of more than a couple of steps is ready to implement (even one the user already approved), when choosing between technical approaches (data shape, library, module boundary, algorithm), or when non-trivial code changes are finished and about to be reported as done. Also when the user asks, in any language, to consult, ask or discuss something with Codex, or to have Codex check or review it. Not for typos, renames, one-line or config edits.
---

# Codex Collab

Codex is your standing partner, not a rescue tool. Before acting on a plan, a technical fork or finished code, you talk it through with Codex in a real multi-turn dialogue, the user watches every line of it, and only then you act. Codex is read-only: it reads the repo, argues and reviews. You write all code.

## When

| Moment | What you bring Codex | Skip when |
|---|---|---|
| Plan ready, before the first line of code | the plan (or its file path) and the goal | plan is 1–2 trivial steps |
| Technical fork | the options, constraints, your leaning | the choice is about what the user wants (behaviour, product, taste): that goes to the user |
| Code done, before reporting it done | a review: `review`, or `challenge` when the approach itself is debatable | typo, rename, one-liner, config value |

The user approving a plan is not a reason to skip the plan check: they approved *what*, Codex checks *how*. A fork you could settle by reading code yourself is still a fork: read the code, then bring Codex your reading. Offering a review in one line is not a review.

## Commands

Write each message to a file in your scratchpad (or a temp dir), then run in the foreground with a 10-minute timeout (`timeout: 600000`):

```bash
bash ~/.claude/skills/codex-collab/scripts/codex.sh ask   <msg-file>   # new thread
bash ~/.claude/skills/codex-collab/scripts/codex.sh reply <msg-file>   # same thread, Codex remembers
bash ~/.claude/skills/codex-collab/scripts/codex.sh review    [--base <ref>]
bash ~/.claude/skills/codex-collab/scripts/codex.sh challenge [--base <ref>] [focus text]
```

stdout is Codex's answer only. A turn usually takes 10 s – 3 min. Run turns in the foreground so the dialogue appears inline, even if your instructions send long operations to background agents. Only a review of a large diff (expected over 5 min) goes to the background.

`reply` continues the latest Codex thread in this repo; start each new topic with `ask`.

## The opening message

Address Codex as a peer, in the user's language. Contents, in this order:
1. Goal in one or two sentences.
2. The material: the plan, the options, or what changed. Point at files and line ranges instead of pasting them; Codex reads the repo itself.
3. Your current position and why.
4. The question: "What breaks or is missing here? Which option would you pick, and why?"
5. "You are an advisor: do not modify files. Answer briefly; make the last line AGREE or OBJECT: <main point>."

## Showing the dialogue

Before each call, write your message in the chat; after it, Codex's answer verbatim (trim only output over ~60 lines, and say you trimmed):

> Claude → Codex: …
>
> Codex: …

Never paraphrase Codex. Your own reaction goes after the quote, as the next "Claude → Codex" turn or as your decision.

## Arguing it out

- Each Codex objection gets an explicit answer: accept and change the plan or code, or reject with a concrete reason (a fact, a file, a test). "Good point" without a change or a counter-argument is not an answer.
- After review findings you accept: fix, then `reply` with what you fixed and ask Codex to check the fix.
- At most 3 rounds per topic. Still disagreeing → you decide, and tell the user in one or two lines where you diverged and why you chose your side.
- A disagreement that turns out to be about what the user wants → stop and ask the user, with both positions.

## Autonomous mode

When nobody is watching (auto mode, `/loop`, unattended runs), run the same dialogue and skip the chat quotes. The wrapper logs every exchange to `~/.claude/codex-collab/logs/<repo>/<date>.md`; mention that path in the final report.

## Not this skill

- Delegating implementation to Codex (`--write`, `codex:codex-rescue` with edits): here Codex never writes code.
- Being stuck on a bug: use your debugging or rescue workflow. Codex here is a partner from the start, not advice of last resort.

## Red flags

| Thought | Reality |
|---|---|
| "The plan is approved, I'll start coding" | The user approved the goal. Codex checks the how. Ask first. |
| "The fork is small, I'll settle it from the code" | Read the code, then bring your reading to Codex. That is the cheap way to catch your blind spot. |
| "Tests are green, I'll offer a review in one line" | Run `review`. Offering is not reviewing. |
| "Codex agreed, I'll summarise it" | Quote it verbatim. The user wants the lines, not your summary. |
| "I disagree with that finding, I'll just skip it" | Answer it with a reason, in the dialogue. |
