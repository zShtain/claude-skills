# teaching-code-review

**Plan and run a specialist, multi-agent code review of the code that generates teaching material.**

Decks, figures, tables, demos and notebooks are often built by scripts. Reviewing those scripts with generic dimensions (bugs, security, performance) misses what matters: a wrong number on a slide, labels shrunk to 5 pt, a demo that crashes in class, a rebuild that overwrites a hand-edited deck. And a whole-codebase review by several agents is expensive and fragile. It can use up a usage window in minutes, restart from zero after each limit, stall while a laptop sleeps, and return with units silently missing. This skill plans for all of it.

## How it works

1. **Scout inline.** `scripts/scout.py` lists the code (the scope), finds copy families whose versions differ (drift leads), the scripts that write files when run, and the absolute output paths that make a scratch copy write into the real project. It also takes the "before" snapshot.
2. **Derive specialties from what the code produces** (numerics, material-to-code consistency, build pipeline, figures, cross-copy drift, runtime), each mapped to the user's own QA skill where one exists.
3. **Guardrails in every brief:** the project is read-only (scratch copies with the same relative structure, with output interception for hard-coded paths); no Office automation; workers never write shared state such as the observation log; report, don't fix. A before/after hash proves the review was read-only.
4. **Units sized to the budget:** specialty × module, about 60 tool calls each, with a checkpoint file per unit so that a restart resumes instead of repeating.
5. **Review → adversarial verify** per unit, in a pipeline.
6. **Unattended runs:** a display-required keep-awake (`scripts/keep_awake.ps1`), a morning-after standby check, a re-run pass for failed units, a started marker and an outcome check after each usage reset.
7. **Coverage from the plan.** "Did not finish" is the expected units minus those with results, never what the runtime reported as failed. The report leads with the read-only proof, and its severity scale is written for the audience: learner-visible, rebuild-visible, or tidiness.

## When it triggers

When the user asks to review, audit or QA the code behind lectures, slides, figures or demos; wants such a review split across subagents or a workflow, or run overnight; or when an earlier review run used up its usage, restarted from zero, stalled overnight or came back with units missing.

## Where it came from

A review of about 140 build, figure and demo scripts. The first attempt used six whole-codebase reviewers. It stalled in screen-off standby until morning, then used up each usage window in minutes and returned nothing. The second design (26 checkpointed units, each with a verifier, plus a keep-awake and re-run passes) finished over four workflow runs with every unit reviewed and verified.

## What's in the bundle

| File | Purpose |
|---|---|
| `SKILL.md` | The seven steps, the guardrails, the severity scale and the pre-flight checklist |
| `references/briefs.md` | Reviewer and verifier brief templates, the checkpoint protocol and the output fields |
| `references/unattended-runs.md` | Budget ceiling, keep-awake, the morning-after standby check, runtime failure modes, re-run and safety-net checks |
| `scripts/scout.py` | Inventory, copy families, writers, absolute paths; before/after snapshots and compare (standard library only) |
| `scripts/keep_awake.ps1` | Windows display-required power request until a deadline or stop file |
| `LICENSE.txt` | CC BY 4.0 |

## Installation

The `.skill` file is a zip archive of the skill folder.

- **Claude Code:** unpack it into your skills folder, which creates `~/.claude/skills/teaching-code-review/`:

  ```
  python -m zipfile -e teaching-code-review.skill "$HOME/.claude/skills"
  ```

- **Claude apps (web, desktop):** upload the bundle, or a zip of the `teaching-code-review` folder, under Settings → Capabilities.

## Testing

Both scripts were run against a real course codebase before release. The inventory, and a before/after snapshot around it that showed no change, were run on about 140 files. The keep-awake script was checked by reading the system execution state while it held and after it released. No with-skill/without-skill evaluation was run: a realistic case is itself a multi-hour, multi-window review.

## Related skills

- **math-lecture-qa**, **dataviz-extras**, **pptx-extras**: content, figure and deck QA that the specialist reviewers load as checklists.
- **teaching-example-design**: checks that an example shows what it should, before it is built.

## Licence and author

Created by Zachi Shtain. Released under [CC BY 4.0](LICENSE.txt): share and adapt for any purpose, with credit.

## Feedback

Questions about the method, or feedback on output it produced: pass it on to the author. If Claude didn't follow one of the skill's rules, say so in the session; that's a lapse to correct, not a flaw in the method.
