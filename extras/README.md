# Companion extras for built-in Claude skills

Each skill in this folder **patches one skill or command that ships with Claude**. It adds rules
the built-in lacks and does nothing on its own: install it alongside the built-in it names. Where
an extra and its built-in disagree, the extra's rules win.

| Extra | Patches | What it adds |
|---|---|---|
| [dataviz-extras](dataviz-extras/SKILL.md) | built-in `dataviz` skill | validate fallback colours; draw static figures at their placed size and check label clearance; place per-series marks only where that series is clearly apart; keep table emphasis consistent with its row; make a shared legend true for every panel |
| [pptx-extras](pptx-extras/SKILL.md) | built-in `pptx` skill | budget slide text from the free space; check every text path in code; inspect the user's running Office session before automating it; find the user's edits before regenerating a deck; read equation objects; compare a re-exported PDF with what changed |
| [doctor-extras](doctor-extras/SKILL.md) | built-in `/doctor` command (Claude Code) | join usage counters to outcome records before trusting them; rule out a non-compliant parser before reporting a settings file as broken |

These extras contain no text from the built-in skills; they only name them. They were written
during the author's own work sessions and are released under CC BY 4.0 like the rest of this
repository.

Not affiliated with or endorsed by Anthropic. "Claude" and the names of its built-in skills are
used only to say what each extra works with.
