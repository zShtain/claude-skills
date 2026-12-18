# Claude skills

Agent skills by Zachi Shtain, written and refined over real work sessions: checking mathematical
teaching material, designing examples, reviewing course code, and getting HTML and spreadsheet
tables onto paper. Each skill is a folder with a `SKILL.md` and, where needed, reference files and
scripts.

## Install

**Claude Code, as plugins.** Each skill installs on its own. Run the line for each one you want
(Claude Code 2.1.275 or later):

```
/plugin install citation-verification --marketplace zShtain/claude-skills
/plugin install html-print-layout --marketplace zShtain/claude-skills
/plugin install math-lecture-qa --marketplace zShtain/claude-skills
/plugin install teaching-code-review --marketplace zShtain/claude-skills
/plugin install teaching-example-design --marketplace zShtain/claude-skills
/plugin install xlsx-to-a4-table --marketplace zShtain/claude-skills
/plugin install dataviz-extras --marketplace zShtain/claude-skills
/plugin install pptx-extras --marketplace zShtain/claude-skills
/plugin install doctor-extras --marketplace zShtain/claude-skills
```

On older versions, add the marketplace first, then install by name:

```
/plugin marketplace add zShtain/claude-skills
/plugin install math-lecture-qa@zachi-skills
```

**Any agent that reads skill folders.** Copy one folder (for example `skills/math-lecture-qa/`) into
your skills directory, such as `~/.claude/skills/`.

## Skills

| Skill | Use it when |
|---|---|
| [citation-verification](skills/citation-verification/SKILL.md) | writing or checking reading lists, syllabi or bibliographies whose chapter, section and page numbers point into a book or paper |
| [html-print-layout](skills/html-print-layout/SKILL.md) | a multi-page HTML document is printed to PDF by headless Chrome, Edge or Chromium and page breaks must land in the right places |
| [math-lecture-qa](skills/math-lecture-qa/SKILL.md) | slides, notes or handouts contain formulas, derivations, statistics or computed numbers that must be right |
| [teaching-code-review](skills/teaching-code-review/SKILL.md) | reviewing the code behind a course's slides, figures and demos, split across agents and safe to run unattended |
| [teaching-example-design](skills/teaching-example-design/SKILL.md) | designing a worked example, demo, simulation or figure, to check it really shows the concept before building it |
| [xlsx-to-a4-table](skills/xlsx-to-a4-table/SKILL.md) | turning a range of an Excel sheet into an HTML table and an exactly-one-page A4 PDF (Windows; right-to-left supported) |

## Companion extras for built-in Claude skills

The skills in [`extras/`](extras/) **patch skills that ship with Claude**: each adds rules to one
built-in skill or command and does nothing without it. See [extras/README.md](extras/README.md).

| Extra | Patches |
|---|---|
| [dataviz-extras](extras/dataviz-extras/SKILL.md) | built-in `dataviz` skill |
| [pptx-extras](extras/pptx-extras/SKILL.md) | built-in `pptx` skill |
| [doctor-extras](extras/doctor-extras/SKILL.md) | built-in `/doctor` command (Claude Code) |

Not affiliated with or endorsed by Anthropic.

## Other skills I use

Not mine, so not copied here; get them from their authors:

- [task-observer](https://github.com/rebelytics/one-skill-to-rule-them-all) by Eoghan Henn, which
  logs improvement ideas during work and turns them into skill updates; most skills here grew out of it
- [impeccable](https://github.com/pbakaus/impeccable): frontend design and critique
- [archify](https://github.com/tt-a1i/archify): architecture and workflow diagrams as standalone HTML

## Licence

[CC BY 4.0](LICENSE): share and adapt for any purpose, with credit to Zachi Shtain. Each skill
folder carries its own copy of the licence.

## Feedback

Open an issue in this repository. Say which skill, what you asked for, and what went wrong.
