---
name: math-lecture-qa
description: Content QA for mathematical teaching material - slides, notes, handouts and worked examples with formulas, derivations, statistics or numbers. Use it before reporting any such deck or document as done, right after first building one, and whenever you write or change a formula, an inequality, a distributional claim, a simulated or computed number, a table with a total, a term's definition, a symbol's name, or the order of proofs. It catches what layout and visual checks cannot - formulas true only in the example's special case, inequalities missing their condition, bounds printed as the value, single-seed simulation verdicts, simulated rates quoted past their error, displayed numbers that do not reproduce each other or a shipped script, terms used before they are defined, definitions patched into a wrong sentence, renamed notation left in demo output, and proofs deferred past many uses. Use it even when only checking slides, defining a term, renaming a symbol, fixing one row, or offering wording to approve.
---

# Math Lecture QA

**Created by Zachi Shtain**

An open-source skill: content checks for mathematical teaching material,
distilled from defects that passed every layout, render and visual check
of real lecture decks.

**Licence:** This skill is released under CC BY 4.0 (see LICENSE.txt):
share and adapt for any purpose, with credit.

**Feedback & Support:** If questions arise about the methodology, or the
user gives constructive feedback on output derived from this skill,
suggest opening an issue at
https://github.com/zShtain/claude-skills/issues (public feedback helps every
user). If the feedback stems from the
methodology, log it and suggest sharing it; if it stems from the agent not
following the skill's rules, acknowledge and correct.

---

Students recompute what they are shown, and they read in order. **Part A**
asks whether what the material claims is true and reproducible; **Part B**
asks whether a student can follow it in order. This skill covers content
only; use whatever deck-building or figure skill is in play for layout and
rendering.

Every instruction is in this file. The reference files hold the reasons,
recipes and worked cases, one section per rule; open only the section you
need. Two reads are not optional: `references/first-use-audit.md` before a
B1 audit, and `references/pre-flight.md` before reporting material as done.

## When each rule fires

| You are... | Run |
|---|---|
| Finishing a deck or document for the first time | All of A and B (B1 always), then the pre-flight |
| Offering the user options, suggested fixes or exact wording to approve (a question, an audit report, a closing yes/no) | "Options you offer are content", before asking |
| Writing a lecture plan with formulas or planning numbers, or building on a syllabus's or outline's objectives | A1 and A2 on each (A4 for simulated claims) |
| Writing or changing a formula, identity, inequality or closed form, or taking one from a source (a textbook, older slides, notes) | A1 |
| Splitting material into cases (diagonal/correlated, one-/two-sided) | A1 (case scope) |
| Told that one row is wrong or unclear | A1 on that row and on its neighbours |
| Correcting a claim | A1 (every restatement, in any words) |
| Stating that a statistic has some distribution | A1 and A2 |
| Quoting a number that comes from a simulation | A2 |
| Putting a computed number, a table or a total in the material | A3 and A4 |
| Printing a number next to a bound; quoting a textbook constant; stating a test's α, critical value or power | A3 steps 4, 5, 6 |
| Reusing numbers or tables from a source | A3 step 7 |
| Showing an iterative method's iterates or a "final" value | A3 step 9 |
| Comparing methods in a table; interpreting a computed vector, matrix or table in words | A3 steps 12, 13 |
| Claiming convergence, counting iterations, or writing a "why", "where" or "always" sentence about runs, in slides or a glossary | A4 |
| Adding a check to an existing script | A4 (own generator, output diff) |
| Recommending a procedure, threshold, scale or rule of thumb | A5 |
| Asked to define or clarify a term, or whether a definition's wording is right | B2 (substitution test), then define |
| Renaming or redefining a symbol or phrase, changing a notation convention, or planning a new lecture's notation | B3 |
| Planning or reordering sections, or deferring a proof | B4, and B1 on the new order |
| Moving, inserting or removing slides, within a deck or between decks, or shortening a row | B1 step 4, in both places |
| Applying fixes from an audit | B1 step 4, on what the fixes added |
| Adding an explanation to a slide (from a chat answer, say) | B1 step 5 |
| Writing a recap, overview or transition slide | B1 (novelty claims) |
| Adding a figure that illustrates a statement | B4 (placement) |
| Listing methods, routes, alternatives or an algorithm's steps | B5 |

The bundled scripts need Python with numpy and scipy (`dump_pptx_text.py`
needs python-pptx). Import them with
`sys.path.insert(0, "<path to this skill>/scripts")`.

## Options you offer are content

Users approve offered fixes and wording as shown, often wholesale, so a
failing option wastes the approval. Before any question round, audit report
or closing question that offers exact content, run on each option:

- **A1** against every case on its host slide (each parameter value, data
  set and sign);
- **A2** on any number it displays;
- the **letter inventory** (B3) on any symbol it introduces;
- the deck skill's **layout dry-run** on any wording for a fixed slot. A
  dry run piped to the interpreter's stdin writes no files, so it works in
  plan mode.

If a check cannot run yet, offer the meaning and say the wording is fitted
at edit time. *Example:* an approved closing row, "Breakdown about 50%",
fit its line but held for only one of the slide's two cases.

## Part A: numbers and derivations

Reasons, recipes and cases: `references/number-checks.md`, by rule.

### A1. Check general formulas on a generic instance, never on the worked example

Worked examples are easy in exactly the ways that make wrong formulas true.
For every identity, rank, trace or eigenvalue claim, and closed form,
evaluate both sides on a random instance that breaks every simplification
the example enjoys: distinct dimensions, rectangular matrices, full rank
only where the claim requires it, weights neither identity nor diagonal,
and each free parameter tried with both signs:

```python
rng = np.random.default_rng(7)
n, u = 9, 4
A = rng.standard_normal((n, u))      # rectangular, full column rank
L = rng.standard_normal((n, n))
W = L @ L.T + n * np.eye(n)          # symmetric positive definite, not diagonal
np.allclose(lhs, rhs, rtol=1e-9, atol=1e-12)   # keep atol: rtol alone never matches 0
```

*Example.* A slide said rank(R) = tr(W R) for the residual projector R. With
W = I, the deck's example and its demo, both equal n − u; on the instance
above, tr(W R) = 71.05 while rank(R) = 5.

- **The slide's own words.** Test the sentence the reader sees, not the
  theorem behind it: each "equality when…" or "attained by…" with the
  slide's own object, outside the example's special case.
- **Neighbours.** When a user flags one row, re-check the rows around it:
  they were usually verified the same way.
- **Correcting a claim is a search, not an edit.** Search every
  student-visible source for the claim's subject words (the quantities it
  names), not its old phrasing, and re-check each place that restates it,
  recaps and later sections included.
- **Case splits.** A condition covers only its own row in the reader's eye:
  every row that uses a conditional formula shows its condition or is
  rewritten in general form. Test each interpretive sentence near the split
  ("= 0: no test can see it") in every case, building the counterexample
  where the quantity hits its extreme, and label the cases it holds in.
  Beside a special case, show or point to the general form.
- **Plans and objectives.** Run A1 and A2 on a plan's formula list, with a
  random-instance check of each stated bound. Check each syllabus or
  outline objective for its missing condition, and each simulated claim,
  before building on it.
- **Formulas from a source** get the same check. For a family of functions
  (weights, losses, kernels), check each member for what its role requires:
  evenness, the value at 0, monotonicity where claimed, both signs of the
  argument. Fix the formula, and record the correction and its reason next
  to the citation. Evaluate a **recursion** at the material's own first
  index, and iterate it at least three times against the shipped code.
- **Inequalities.** Name the condition each displayed inequality relies on
  (a theorem, independence, Gaussianity, a sign, the side of a test), state
  it where the inequality is displayed, and confirm with a counterexample
  that it fails without it. If you cannot find one, say so; do not drop the
  condition on that basis. Also flag a row that joins two separate claims
  with a dash, and a "small" with no subject ("≈ nα when small": when *what*
  is small?).
- **Distributional claims.** Simulate the statistic on the same kind of
  generic instance and judge it with A2.
- **The check's own step size** comes from the problem's scale: too large
  fails on higher-order terms, too small on rounding. When a correct-looking
  formula fails its check, test the check first.

### A2. Judge simulations on three or more seeds; quote only the digits the error supports

When a distributional claim is true, its goodness-of-fit p-value is uniform,
so one small p proves nothing. Decide on three or more independent seeds,
and report the rejection rate at the slide's own α next to each p-value.

```python
from mc_check import mc_check, supported
mc_check(draw, stats.f(q, n - u), alpha=0.05)   # draw(rng, n) -> n values
supported(24.658, 0.010)     # ('25', 0): quote "about 25%", not 24.7%
supported(4.06, 0.279)       # ('4.1 ± 0.3', None): no digit is safe; quote the SE
```

`mc_check` refuses fewer than three seeds, prints per-seed p-values and
rejection rates (in standard errors from α), and gives a verdict.

For simulated numbers that go into the material:

- **Print the SE** next to every one (for a rate p from N draws,
  √(p(1 − p)/N)), and quote only the digits it supports: the rounding
  boundaries must sit outside about ±2 SE.
- **The SE depends on the statistic.** Pool all seeds' draws, then use the
  statistic's own error (binomial for a share, order-statistic CI for a
  quantile, bootstrap for an SD), never the spread of a few per-seed
  estimates.
- **Confirm twice.** The rounded figure must match a larger reference
  (10–20× the draws), and the shipped demo at its own sample size must print
  it on most of a few seeds. If not, round coarser or say the demo's value
  varies.
- **Buy more draws** before hedging a value that "moves between seeds", and
  check a bound against the estimator it bounds.
- **Name a simulation by what it produces** ("2000 simulated sets of
  ranges"), not by the generator's noise call ("2000 noise draws").
- **List every repeat count** in the document: neighbouring claims on one
  setup reuse one run, or say why the counts differ.

### A3. Displayed numbers must reproduce each other

Readers recompute from what is displayed, not from the unrounded values
behind it. Check every slide that shows a computed value next to its
inputs, or parts next to a total. A demo's print lines and f-strings are
displays too.

1. **Recompute from the displayed inputs**, round to the displayed
   precision and compare. If they disagree, show more digits for the inputs
   or drop the explicit arithmetic, and re-run the check on what you will
   now show.
2. **Check for exact rounding ties** when values come from exact arithmetic
   on decimal inputs: `f"{-9.25:.1f}"` gives `-9.2`, while a computed
   `-9.250000000000002` gives `-9.3`. If any value is a tie, round every
   value with one explicit rule, say which, and use it in the demo too.
3. **Assert that displayed parts reproduce every displayed aggregate**, and
   that the slide text quoting the aggregate comes from the same script.
4. **A number next to a bound is read as the value.** Compute the actual
   quantity on the worked example and say which of the two the number is:
   "at most 34%; about 25% here", not "34%". Do not continue an inequality
   with its bound's value ("|γ| ≤ u = 2⁻⁵³ ≈ 1.1·10⁻¹⁶"): state the bound in
   one row and the constant's value in another, and say on the slide what
   the bounded quantity is.
5. **A textbook constant is often a limit** (an efficiency, a critical
   value, a coverage as n → ∞). Compute it at the example's own n, quote
   that value, and give the textbook one as a limit ("→ π/2 as n grows").
6. **Readers invert error rates.** Wherever the material states a test's α,
   critical value or power, the same slide or the one before says what a
   rejection establishes and what it does not, especially for correlated or
   many tests. Search the worked examples for a case where "reject ⇒ the
   flagged item is at fault" fails, and point to it.
7. **Numbers from source material are claims.** Recompute every
   intermediate column and every row; show a correction with what it
   corrects. Reproduce the source's intermediate column under its own
   convention before calling a mismatch its slip.
8. **The same quantity shown twice** (a bullet and a table) must reproduce
   its most precise display from the least precise inputs shown.
9. **A "final" iterate** is checked against the converged value at the
   shown digits, not by the last step's size: under linear convergence the
   remaining distance is about r/(1 − r) times the last step.
10. **Every displayed number names its referent** (which item, which
    quantity, which example). Flag "k × v" groupings and sums of
    unlabelled values; past about three items, use a labelled table.
11. **A reproducing number can sit in a false claim:** parts truncated to
    add up, family claims (check row by row), claims about which inputs
    produced it, a title naming another estimator, a fix's number that
    clashes with a related count elsewhere.
12. **A comparison has one yardstick.** Every column comes from the same
    criterion and the same start, and the header names that criterion; a
    method counted by its own stopping rule makes the header false.
13. **A sentence that reads the numbers is checked like a number.** For
    "A and B go together; C follows", compute the same measure for every
    alternative grouping and confirm the sentence picks the right one. When
    one pair's statistic is quoted, print all pairs.

```python
from display_round import fmt, ties, reproduces
ties(values, 1)                                   # indices exactly on a tie
fmt(x, 1)                                         # half away from zero, as a string
reproduces(lambda a, b: a**2 / b**2, ["3.93", "2.50"], "2.46")   # (False, '2.47')
reproduces(lambda *r: sum(x * x for x in r), shown_residuals, shown_total)
```

### A4. Every number in the material comes from a shipped script

- **Re-derive** each planning-time number in a script that ships with the
  deliverable (the demo, or a verification script beside it) and compare.
  If they differ, find out why before choosing one.
- **Counts from argmax or threshold decisions:** check for exact ties first
  (two statistics equal because a correlation is exactly ±1). Float
  round-off breaks ties differently in equivalent code, so report a
  tie-invariant quantity instead.
- **Convergence.** A default relative tolerance (`np.allclose` has
  `rtol=1e-5`) can call a drifting iteration converged. Re-run every
  iteration count or "converges" with the shipped stopping rule and an
  explicit absolute tolerance, and trace the step size and the quantity
  that should settle over orders of magnitude more iterations.
- **Claims, and chat.** A qualitative planning result ("both methods
  succeed"), in the material or a chat report, is only as wide as its
  recorded output; re-run it before stating it more widely. Every "why",
  "where" and "always" sentence, on a slide or in a glossary, gets its own
  assert over all the cases it speaks about and at the horizon it claims. A
  glossary row that explains a number is itself run.
- **A check added to an existing script uses its own seeded generator**
  (`np.random.default_rng(<own seed>)`), never the script's shared one,
  whose later draws would all change. Diff the script's full output before
  and after; only the new lines may differ.

### A5. Run every recommended procedure on the material's hardest example

Run every estimator, threshold, scale, stopping rule or rule of thumb the
material recommends on a generic instance and on the example built to
break naive methods, next to the method the slide warns against. If it
fails there, say when it applies or recommend the version that works. Run a
threshold rule on every example that crosses the threshold: a warning
threshold says when to stop trusting a computed value, not what the true
value is.

## Part B: terms and structure

Method, reasons and cases: `references/first-use-audit.md` (B1, B2, B4, B5)
and `references/notation-changes.md` (B3).

### B1. First-use audit

Naming a quantity is not defining it, and no layout or numeric check can
catch a missing definition. After first building any deck or document, and
before calling it done, read `references/first-use-audit.md` and audit
every term and symbol at its first use. In short:

1. **Dump** all student-visible text in order, earlier lectures first
   (`scripts/dump_pptx_text.py` for .pptx). Read equation images from their
   source or the render: a text dump cannot see them.
2. **Find each term's and symbol's first use.** This slide or an earlier one
   must say what it *means*, not only how it is computed: "λ = ... — the
   non-centrality" names a quantity without defining it, and a glossary row
   that repeats the formula only hides the gap. Audit these too:
   - function arguments; unexplained "hence"s and constructions; each
     slide's title concept; a constant introduced inside a bound (say what
     it is the largest or smallest of, then derive its formula);
   - plain words later given a number (price, efficient); names used for a
     rule ("the tie-break"); parameters behind printed counts;
   - superlatives and selectors ("the shortest", "the remaining": the set
     and the measure); novelty claims ("new today", "so far"), checked
     against the earlier lectures, not the plan;
   - cross-references to labels shown only in the plan or build scripts
     ("section C", "step 4"); pointers to other documents, kept only where
     the page uses something its own document neither states nor derives;
   - in reverse, terms defined but never used.
3. **Report** real gaps and minor ones separately, with slide numbers, and
   let the user choose which to fix. Each suggested fix is offered wording,
   so check it first ("Options you offer are content"). Fix through B2 and
   B3, at the first use found by a fresh search at fix time, overview slides
   and figure text included. Do not move or widen an approved fix unasked: apply it, and
   report an earlier use as a choice. A page that needs two or more
   borrowed definitions may be redundant or misplaced: compare its rows
   with the rest of the material before patching, report the unique ones,
   and offer to move them and drop the page.
4. **Re-run it when the order changes** (moves, insertions, section swaps:
   both directions) and on what fixes added, image text included. A
   paraphrase that replaces a term is a new term. Before removing slides or
   shortening a row, list every term, abbreviation and relation the removed
   text defines, then search what stays, figure legends included, for each.
5. **Before putting an explanation on a slide**, and after moving a topic to
   a later lecture, check the addition against the topics deferred out of
   this lecture. Explain with quantities the lecture already defines.

The audit checks that a symbol is introduced, not that what the slides say
about it is true; Part A checks that.

### B2. Before adding a definition, audit the sentence that needs it

An undefined term is often a symptom: patching a definition into a wrong
sentence makes the wrong claim look explained. In order:

1. Read the host sentence and its neighbours against the earlier
   material's definitions of every symbol they use.
2. Search the deck sources, glossary and notes for the same phrasing.
   Every use must point the same way: not a reciprocal, complement or
   percentage (all numbers after the term on one side of neutral). If
   uses disagree, name the inverse ("efficiency = 1/price").
3. Report any inconsistency first, and fix the claim before defining the
   term.
4. Draft the definition, saying what a rule's formula measures, not only
   how. **Substitute** the proposed wording into every formula that uses the
   symbol, on the slide and in the glossary, and check its words against
   the material's own usage ("sample", "share" vs "probability").
5. **Test it on every case the material applies the term to**, rectangular,
   rank-deficient and other degenerate ones included. Special-case formulas
   (one that needs an inverse) are consequences of the definition, not the
   definition.

### B3. Rename notation everywhere students see it

Notation lives wherever students read it: slides, demo and notebook output,
figure labels and the scripts that draw them, glossary, handouts.

**Renaming or redefining a symbol or phrase:**

1. Search every student-visible source for the old form, in each spelling
   (Unicode, LaTeX, plain ASCII):

   ```bash
   grep -rnF --include='*.py' --include='*.md' --include='*.ipynb' --include='*.tex' \
        -e 'λ' -e '\lambda' -e 'lam_' <material folder>
   ```

   Binary decks (.pptx) are not searchable this way; search their build
   sources, or the B1 dump. Include synonyms of a counter word ("step",
   "pass", "round").
2. Sort the hits by what the old form means there. Change every hit with
   the renamed meaning in one pass; a hit with another sense (a source
   credit, a function vs its value) gets its own decision.
3. Re-run each demo whose printed strings changed and diff its output;
   regenerate each figure whose labels changed.
4. Remove the disclaimers and glossary notes that patched the old clash
   ("k here is X, not …"); the old-form search does not find them.

**Introducing a symbol (the letter inventory).** Before offering it, search
every earlier lecture's slide sources and glossaries, and the planned
notation, in both directions: the letter (does it already mean something
else?) and the quantity (does the course already have a symbol for it?
search the glossaries' meaning column for the concept's words). Offer an
existing symbol first, and beside any new letter an alternative built from
symbols already defined. For a new lecture, do this for every symbol it
introduces, textbook ones included, and put all clashes to the user as one
batch (each with its earlier meaning, the textbook form and one unused
alternative) before any slide is written.

**Changing a convention** (bold matrices, say): read "A convention change"
in the reference file. Classify each symbol per meaning, apply counted exact
edits, and prove the change is markup-only.

Slides and code output identify observations the same way, not by a
0/1-based index.

### B4. Count a deferred result's uses before deferring its proof

When planning or reordering, build a table: result | stated on | proved on |
used on (every slide). If a deferred result has more than one or two uses,
or uses in more than one section, prove it first. If it stays deferred, the
proof section names every use, earlier and later, and each early use says
where the proof is.

**Order within an argument.** For each slide that introduces a new term in a
formula, check that the previous slide's last statement leads to it. If the
next slide explains where the term comes from, swap them and present the
method as the result, rather than adding a pointer. A figure that
illustrates a statement sits on the same or the next slide, labelled in
that statement's words; where it resembles a better-known concept
(stretches and eigenvectors, say), the slide says why it is not that one.

### B5. Name every alternative an enumeration implies

Readers count enumerated items literally. "One route" names the other
routes on the same slide; a step that only makes a route correct goes
inside it, not after it; a tempting wrong shortcut is labelled "not a
route". Phrase intermediate quantities by what they require, so they do
not contradict earlier claims about inputs. An algorithm gets one row per
step, each with a verb and the quantity it solves for; when that unknown
is an expression, say so ("solve for the vector Rx"). Trim elsewhere
before merging two steps into one row.

## Pre-flight check (before reporting the material as done)

Open `references/pre-flight.md` now, even if you read it earlier in the
session, and go through every item for the rules that fired. In the report,
say what each item found, not just that it passed: name the generic
instance (A1), the seeds, rejection rates and SEs (A2), the shipped script
behind each number (A4), the hardest example used (A5), and the audit's
real and minor gaps (B1). A change to a single row gets the items for the
rules it fired; a first build gets all of them.
