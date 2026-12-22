# math-lecture-qa

**Content checks for mathematical teaching material: lecture slides, notes, handouts and worked-example sheets.**

Layout, render and visual checks confirm that material *looks* right. They can't tell you whether a formula is true in general, whether the numbers on a slide agree with each other, or whether a term was defined before it was used. Students check exactly those things: they recompute what they are shown, and they read in order. This skill makes Claude check them too, before the material is called done.

Every rule in it comes from a defect that passed every other check on real lecture decks.

## What it checks

**Part A: are the claims true and reproducible?**

| Rule | Checks | Typical defect it catches |
|---|---|---|
| A1 | Every general formula, on a random instance that breaks every simplification the worked example enjoys (non-identity weights, rectangular matrices, both signs of each parameter). The same applies to formulas copied from a textbook or older slides. Every displayed inequality states its condition, with a counterexample showing the condition matters. | A rank identity true only for identity weights; a "robust" weight function copied without an absolute value, which amplifies negative blunders; a multiple-testing bound that fails for one-sided tests |
| A2 | Distributional claims are judged on at least three independent seeds. Simulated numbers are quoted only to the digits their standard error supports. | "Correcting" a correct slide because one seed gave p = 0.004; "24.6%" when the error supports only "about 25%" |
| A3 | Displayed numbers against each other: results recomputed from the *displayed* inputs, exact rounding ties, parts against totals. Also: a number beside a bound labelled as bound or value; a textbook limit constant evaluated at the example's own n; and what a test's rejection does and doesn't establish. | "F = 3.93²/2.50² = 2.46" when the shown inputs give 2.47; "34%" printed beside an inequality when the actual rate is about 25%; π/2 quoted where n = 12 gives 1.41 |
| A4 | Every number in the material traces to a script that ships with it; counts from argmax-type procedures are tie-invariant; convergence claims are re-run with the shipped stopping rule and an explicit absolute tolerance | A planning-time count no shipped script reproduces; "converges in about 980 iterations" for an iteration that never stops |

**Part B: can a student follow it in order?**

| Rule | Checks | Typical defect it catches |
|---|---|---|
| B1 | First-use audit: every term and symbol is defined at or before its first use, in this lecture or an earlier one. The first use is searched again at fix time, figure text included. | "λ = … — the non-centrality": named, used on three later slides, never defined |
| B2 | Before adding a definition, the sentence that needs it, against earlier definitions | A careful definition patched into a sentence that contradicts the previous lecture |
| B3 | Renamed notation, everywhere students see it: slides, demo output, figures, glossary | The slide uses the new symbol while the live demo beside it prints the old one |
| B4 | Deferred proofs: how many slides use the result before it's proved | A result used on ten slides in three sections before its proof |

It covers content only. Use whatever deck-building or figure skill you already use for layout and rendering.

## When it triggers

- right after first building a deck or document, and before reporting it as done (all rules; B1 always);
- when writing or changing a formula, an inequality, a distributional claim, a simulated or computed number, a table with a total, a definition, a symbol's name, or the order of proofs;
- when quoting a textbook constant, a test's α or power, or a convergence claim;
- when a user flags one row as wrong or unclear: that row and its neighbours are re-checked.

`SKILL.md` opens with a table mapping each of these situations to the rules it runs.

## What's in the bundle

| File | Purpose |
|---|---|
| `SKILL.md` | Every rule, stated once, and the situation-to-rule table |
| `references/pre-flight.md` | The full pre-flight checklist, opened just before the material is reported as done |
| `references/first-use-audit.md` | The B1 method in full (extra first-use kinds, the reverse pass, re-audits after reordering and fixes), the report format, how to choose a fix, and cases for B2, B4 and B5 |
| `references/number-checks.md` | Part A detail: more A1 cases, an SE recipe per statistic (A2), source numbers, cross-display precision, final iterates, referents and claim traps (A3), ties and claims (A4), the A5 case |
| `references/notation-changes.md` | B3 detail: choosing a new symbol, sorting hits by sense, counter words, index bases, and convention changes |
| `scripts/mc_check.py` | A2: `mc_check` runs a simulation check on several seeds, refuses fewer than three, and prints p-values, rejection rates and a verdict; `supported(estimate, se)` returns the digits an estimate's standard error supports |
| `scripts/display_round.py` | A3: `fmt` (round half away from zero), `ties` (values exactly on a tie), `reproduces` (do the displayed inputs give the displayed result?) |
| `scripts/dump_pptx_text.py` | B1: dumps all student-visible text of one or more .pptx decks in reading order, and lists the slides whose equations are images or OLE objects |
| `LICENSE.txt` | CC BY 4.0 |

The source folder also holds `evals/`, four test cases. They aren't part of the installable bundle.

## Requirements

Python 3 with numpy and scipy for the scripts; python-pptx for `dump_pptx_text.py`. The rules themselves need no tools.

## Installation

The `.skill` file is a zip archive of the skill folder.

- **Claude Code:** unpack it into your skills folder, which creates `~/.claude/skills/math-lecture-qa/`:

  ```
  python -m zipfile -e math-lecture-qa.skill "$HOME/.claude/skills"
  ```

- **Claude apps (web, desktop):** upload the bundle, or a zip of the `math-lecture-qa` folder, under Settings → Capabilities.

## Testing

Tested with Anthropic's skill-creator, one run per case with the skill and one without:

| Round | Cases | With skill | Without |
|---|---|---|---|
| Iteration 1 | reviewing a handout's numbers; auditing a sentence before defining; renaming a symbol a demo prints | 100% | 95% |
| Iteration 2 | the handout case again, after A1–A3 changed; a new handout with a bound printed as the rate and an over-precise simulated rate | 100% | 93% |

In both rounds the whole gap was one rule: without the skill, the run never declared a rounding rule for values sitting exactly on a tie (A3). The new iteration-2 case didn't discriminate on its checks; the differences were in form only. For example, the skill's run wrote "at most 40%; about 29% here" and quoted the standard error itself.

All runs had the authoring project's notes, which already state the first-use audit rule, so the comparison is "skill + notes" vs "model + notes", not against a bare model. The additions from 2026-11-30 and 2026-12-12 have not been benchmarked yet: source formulas, plan checks and case scope in A1, steps 5–11 of A3, convergence and claims in A4, A5, the extended B1, B2 and B3, B5, and the offered-options rule. With so few cases and runs, treat these numbers as a smoke test.

## Related skills

- **teaching-example-design** checks a worked example *before* it is built: does it really show what it is meant to show? This skill checks the built material.
- **citation-verification** checks the reading lines in the same material.

## Licence and author

Created by Zachi Shtain. Released under [CC BY 4.0](LICENSE.txt): share and adapt for any purpose, with credit.

## Feedback

Questions about the method, or feedback on output it produced: pass it on to the author. If Claude didn't follow one of the skill's rules, say so in the session; that's a lapse to correct, not a flaw in the method.
