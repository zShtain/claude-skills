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

Layout, render and visual checks confirm that material *looks* right. They
cannot tell whether a formula is true in general, whether the numbers agree
with each other, or whether a term was defined before it was used. Students
check exactly those things: they recompute what they are shown, and they
read in order. Each rule below exists because a defect of its kind passed
every other check.

The rules come in two parts. **Part A** asks whether what the material
claims is true and reproducible. **Part B** asks whether a student can
follow it in order. This skill covers content only; use whatever
deck-building or figure skill is in play for layout and rendering.

## When each rule fires

| You are... | Run |
|---|---|
| Finishing a deck or document for the first time | All of A and B (B1 always) |
| Offering the user options, suggested fixes or exact wording to approve (a question, an audit report, a closing yes/no) | "Options you offer are content", before asking |
| Writing a lecture plan that lists formulas or planning numbers | A1 and A2 on that list |
| Building on a syllabus's or outline's objectives | A1 (conditions) and A2/A4 (simulated claims) on each objective |
| Writing or changing a formula, identity, inequality or closed form | A1 |
| Splitting material into cases (diagonal/correlated, one-/two-sided) | A1 (case scope) |
| Recommending a procedure, threshold, scale or rule of thumb | A5 |
| Taking a formula from a source (a textbook, older slides, notes) | A1 |
| Reusing numbers or tables from a source | A3 (source numbers) |
| Quoting a textbook constant (an efficiency, a critical value) | A3 (step 5) |
| Stating a test's α, critical value or power | A3 (step 6) |
| Claiming convergence or counting iterations | A4 |
| Stating that a statistic has some distribution | A1 and A2 |
| Quoting a number that comes from a simulation | A2 |
| Printing a number next to a bound or inequality | A3 (step 4) |
| Putting a computed number, a table or a total in the material | A3 and A4 |
| Interpreting a computed vector, matrix or table in words, or comparing methods in a table | A3 (steps 12–13) |
| Adding a check to an existing script | A4 (own generator, output diff) |
| Writing a "why", "where" or "always" sentence about runs, in slides or a glossary | A4 |
| Showing an iterative method's iterates or a "final" value | A3 (final iterates) |
| Asked to define or clarify a term | B2, then define |
| Asked whether a wording of a definition is right | B2 (substitution test) |
| Renaming or redefining a symbol or phrase, or changing a notation convention | B3 |
| Planning a new lecture's notation | B3 (new symbols against earlier glossaries) |
| Planning or reordering sections, or deferring a proof | B4, and B1 on the new order |
| Moving or inserting slides, within a deck or between decks | B1 on the new order, both places |
| Removing slides, moving them to another lecture, or shortening a row | B1 on what the removed text defined |
| Applying fixes from an audit | B1 again on what the fixes added |
| Adding an explanation to a slide (from a chat answer, say) | B1 (deferred topics) |
| Writing a recap, overview or transition slide | B1 (novelty claims) |
| Adding a figure that illustrates a statement | B4 (placement) |
| Listing methods, routes, alternatives or an algorithm's steps | B5 |
| Told that one row is wrong or unclear | A1 on that row and on its neighbours |
| Correcting a claim | A1 (every restatement, in any words) |

The bundled scripts need Python with numpy and scipy (`dump_pptx_text.py`
needs python-pptx). Import them with
`sys.path.insert(0, "<path to this skill>/scripts")`.

Detail lives in three reference files, loaded when their rule fires:
`references/number-checks.md` (Part A), `references/first-use-audit.md`
(B1, B2, B4, B5) and `references/notation-changes.md` (B3).

## Options you offer are content

A choice put to the user is a draft deliverable: users approve offered
fixes and wording as shown, often wholesale, and a failing option wastes
the approval. Before any question round, audit report or closing question
that offers exact content, run on each option: **A1** against every case on
its host slide (each parameter value, data set and sign); **A2** on any
number it displays; the **letter inventory** (`references/notation-changes.md`)
on any symbol it introduces; and the deck skill's **layout dry-run** on any
wording for a fixed slot. A dry run piped to the interpreter's stdin writes
no files, so it works in plan mode. If a check cannot run yet, offer the
meaning and say the wording is fitted at edit time.

*Example.* An approved closing row, "Breakdown about 50%, efficiency far
below 0.95", fit its line but held for only one of the slide's two cases
(h = 15 breaks down at 3/17). A "two significant figures" option failed A2,
and an offered letter T was already a test statistic. Each cost a second
round of questions.

## Part A: numbers and derivations

### A1. Check general formulas on a generic instance, never on the worked example

Worked examples are chosen to be easy: identity or diagonal weights, square
or orthogonal matrices, equal variances, round numbers, a single positive
value for each free parameter. Many wrong general
formulas are true in exactly those cases. A check on the example's own
data, or on the live demo that uses the same data, then agrees with the
wrong formula.

For every identity, rank, trace or eigenvalue claim, and closed form,
evaluate both sides on a random instance that breaks every simplification
the example enjoys. Distinct dimensions, rectangular matrices, full rank
only where the claim requires it, weights that are neither the identity
nor diagonal, and each free parameter tried with both signs:

```python
rng = np.random.default_rng(7)
n, u = 9, 4
A = rng.standard_normal((n, u))      # rectangular, full column rank
L = rng.standard_normal((n, n))
W = L @ L.T + n * np.eye(n)          # symmetric positive definite, not diagonal
np.allclose(lhs, rhs, rtol=1e-9, atol=1e-12)
```

Keep the absolute floor `atol`: a purely relative tolerance never matches a
quantity that is exactly zero.

*Example.* A derivation slide said rank(R) = tr(W R) for the residual
projector R = I − A(AᵀWA)⁻¹AᵀW. With W = I, the deck's example, both sides
equal n − u. On the instance above, tr(W R) = 71.05 while rank(R) = 5; the
correct statement is rank(R) = tr(R). An eigenvalue lemma in the same
derivation was wrong in the same way, and the demo agreed with both.

When a user flags one row, re-check its neighbours too: they were usually
verified the same way, so they may share the flaw. **Correcting a claim
is a search, not an edit.** Search every student-visible source for the
claim's subject words (the quantities it names), not its old phrasing,
and re-check each place that restates it, recaps and later sections
included. A claim corrected on one slide survived, reworded, 24 slides
later.

**Check the sentence the reader sees, not the theorem behind it.** Test
each "equality when…" or "attained by…" with the slide's own object, on
instances outside the example's special case.

**Case splits** (diagonal/correlated, one-/two-sided). A condition stated
once covers only its own row in the reader's eye: every row that uses a
conditional formula shows its condition or is rewritten in general form.
Test each interpretive sentence near the split ("controlled", "= 0: no test
can see it") in every case, building the counterexample where the quantity
hits its extreme, and label the cases it holds in. Beside a special case,
show or point to the general form.

**Plans first.** Run A1 and A2 on a plan's formula list, with a
random-instance check of each stated bound; a builder-check subagent
reading the plan does this well. A syllabus's objectives and outlines are
claims too, and they get copied into the material: check each for its
missing condition and each simulated claim before building on it (an
objective said Gauss–Newton "converges quadratically", which needs zero
residuals at the solution; in general it is linear).

**Formulas taken from a source get the same check.** A source is not a
proof, and a table copied faithfully copies its typos. For a family of
functions (weights, losses, kernels), check each member against the
properties the family's role requires: evenness, the value at 0,
monotonicity where claimed, and both signs of the argument. Fix the
formula, and record the correction and its reason next to the citation.
A **recursion** taken from a source is evaluated at the material's own
first index (index origins travel with the source, not with the formula),
and iterated at least three times against the shipped code: a wrong
update can be exact on its first iteration.

**Inequalities and bounds.** An inequality is only as true as its
hypotheses, and slides often leave them out. For each displayed inequality,
name the condition it relies on (a theorem, independence, Gaussianity, a
sign, the side of a test), state it where the inequality is displayed, and
confirm with a counterexample that it fails without that condition. A
counterexample shows that the condition carries weight. If you cannot find
one, say so; do not drop the condition on that basis.

While reading such a row, flag two wording faults: a row that joins two
separate claims with a dash, and an approximation whose "small" has no
subject ("≈ nα when small": when *what* is small?).

For a distributional claim, simulate the statistic on the same kind of
generic instance and judge it with A2.

**Pick a check's step size from the problem's scale.** A linearized
formula checked with a perturbation too large for the instance's
conditioning fails on higher-order terms; an existence claim ("some small
t > 0 helps") checked at a tiny t fails on rounding. When a correct-looking
formula fails its check, test the check first.

More A1 cases (a sign-dependent identity, an equality's wording, a case
split, a plan check, a source table, a one-sided bound, a check's step
size):
`references/number-checks.md`.

### A2. Judge simulations on three or more seeds; quote only the digits the error supports

A goodness-of-fit p-value from a simulation is itself a random draw: when
the claim is true it is uniform, so about 1 seed in 250 gives p ≤ 0.004.
Decide on three or more independent seeds, and report the rejection rate at
the slide's own α next to each p-value. That rate is what the slide's
decision rule depends on.

```python
from mc_check import mc_check
mc_check(draw, stats.f(q, n - u), alpha=0.05)   # draw(rng, n) -> n values
```

`scripts/mc_check.py` refuses fewer than three seeds, prints per-seed
p-values and rejection rates (in standard errors from α), and gives a
verdict.

*Example.* A 40,000-draw check gave KS p = 0.004 for a statistic that is
exactly F-distributed; its rejection rate at α = 5% was 5.03%. Three more
seeds gave p = 0.18–0.97. Acting on the first p-value would have "corrected"
a correct slide.

**Simulated numbers that go into the material.** A Monte Carlo estimate's
last digit is noise until its standard error says otherwise. For a rate p
from N draws, SE = √(p(1 − p)/N). Print the SE next to every simulated
number, and quote only the digits it supports: the rounding boundaries
must sit outside about ±2 SE.

```python
from mc_check import supported
supported(24.658, 0.010)     # ('25', 0): quote "about 25%", not 24.7%
supported(4.06, 0.279)       # ('4.1 ± 0.3', None): no digit is safe; quote the SE
```

Before a simulated number goes into the material, run a larger reference
(10–20× the draws), and run the shipped demo at its own sample size on a
few seeds. The rounded figure on the slide must match the reference, and
the demo must print it on most seeds; if it does not, round coarser or say
the demo's value varies.

**Name a simulation by what it produces**, the thing a reader would
measure ("2000 simulated sets of ranges"), not by the generator's noise
call ("2000 noise draws"). List every repeat count in the document:
neighbouring claims on one setup reuse one run, or say why the counts
differ (one slide quoted 200 repeats between two slides quoting 2000, from
a separate run, with nothing saying so).

**The SE depends on the statistic.** Pool all seeds' draws, then use the
statistic's own error (binomial for a share, order-statistic CI for a
quantile, bootstrap for an SD), never the spread of a few per-seed
estimates. Buy more draws before hedging a value that "moves between
seeds", and check a bound against the estimator it bounds. Recipes:
`references/number-checks.md`.

*Example.* A family-wise false-alarm rate was reported as "24.6%" from one
2M-draw run. A 20M-draw reference gave 24.66% ± 0.01%, right on the
24.6/24.7 edge, and 1M-draw seeds ranged from 24.5% to 24.7%. The supported figure is "about 25%". A companion value, 0.661% ±
0.002%, supports "0.66%", but the 1M-draw demo printed 0.67% on one seed
of five.

### A3. Displayed numbers must reproduce each other

Readers recompute from what is displayed, not from the unrounded values
behind it. Check every slide that shows a computed value next to its
inputs, or parts next to a total. A demo's print lines and f-strings are
displays too:

1. **Recompute from the displayed inputs.** Round the result to the
   displayed precision and compare. If they disagree, show more digits for
   the inputs or drop the explicit arithmetic, and re-run the check on what
   you will now show.
2. **Check for exact rounding ties** when values come from exact arithmetic
   on decimal inputs. Default float formatting is not a rounding rule:
   `f"{-9.25:.1f}"` gives `-9.2` (half to even on an exact binary value),
   while a computed `-9.250000000000002` gives `-9.3`, and numpy's `round`
   is half to even as well. If any value is a tie, round every value with
   one explicit rule, say which, and use it in the demo printout too.
3. **Assert that displayed parts reproduce every displayed aggregate**, and
   that the slide text quoting the aggregate comes from the same script.
4. **A number next to a bound is read as the value.** When the material
   prints a number beside an inequality, compute the actual quantity on the
   worked example and say which of the two the number is: "at most 34%;
   about 25% here", not "34%". (The 25% is the example in A2.) Do not
   continue an inequality with its bound's value
   ("|γ| ≤ u = 2⁻⁵³ ≈ 1.1·10⁻¹⁶"): readers take the whole chain to be
   about its first term. State the bound in one row and the constant's
   value in another, and say on the slide what the bounded quantity is.
5. **A textbook constant is often a limit.** When the material quotes a
   constant derived as n → ∞ (an efficiency, a critical value, a
   coverage), compute it at the example's own n. Quote that value and
   give the textbook one as a limit ("→ π/2 as n grows"). (Case: `references/number-checks.md`.)
6. **Error rates are conditioned on the truth, and readers invert them.**
   Wherever the material states a test's α, critical value or power, check
   that the same slide or the one before says what a rejection establishes
   and what it does not, especially when the tests are correlated or many
   are run at once. Search the material's worked examples for a case where
   the naive reading ("reject ⇒ the flagged item is at fault") fails, and
   point to it. (Case: `references/number-checks.md`.)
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
12. **A comparison has one yardstick.** In a table or chart comparing
    methods, every column comes from the same criterion and the same
    start, and the header names that criterion. A method counted by its
    own stopping rule beside others counted by the header's criterion
    makes the header false for that column.
13. **A sentence that reads the numbers is checked like a number.** For
    each sentence interpreting a computed vector, matrix or table ("A and
    B go together; C follows"), compute the same measure for every
    alternative grouping and confirm the sentence picks the right one.
    When one pair's statistic is quoted, print all pairs.

Cases for steps 7–13: `references/number-checks.md`.

```python
from display_round import fmt, ties, reproduces
ties(values, 1)                                   # indices exactly on a tie
fmt(x, 1)                                         # half away from zero, as a string
reproduces(lambda a, b: a**2 / b**2, ["3.93", "2.50"], "2.46")   # (False, '2.47')
reproduces(lambda *r: sum(x * x for x in r), shown_residuals, shown_total)
```

Cases (an F ratio, a residual table on a tie, a numpy 2 `repr` trap):
`references/number-checks.md`.

### A4. Every number in the material comes from a shipped script

Numbers computed in planning scratchpads drift between implementations:
different tolerances, different tie-breaking, different data. Before a
planning-time number goes into the material, re-derive it in a script that
ships with the deliverable (the demo, or a verification script beside it)
and compare. If they differ, find out why before choosing one.

When the number counts what a procedure with argmax or threshold decisions
does, check for exact ties first, such as two test statistics that are
equal because a correlation is exactly ±1. Ties are broken by float
round-off, so equivalent implementations disagree. Report a tie-invariant
quantity instead, which is usually the stronger claim anyway.

**A convergence claim is only as good as its stopping rule.** A default
relative tolerance (`np.allclose` has `rtol=1e-5`) can call a steadily
drifting iteration converged once its steps are small relative to the
iterate. When a planning number counts iterations or says "converges",
re-run it with the shipped stopping rule and an explicit absolute
tolerance. Trace the step size and the quantity that should settle over
orders of magnitude more iterations before writing "converges".

**A4 covers claims, and chat.** A qualitative planning result ("both
methods succeed"), in the material or a chat report, is only as wide as
its recorded output; re-run it before stating it more widely. Every
"why", "where" and "always" sentence, on a slide or in a glossary, gets
its own assert over all the cases it speaks about and at the horizon it
claims. A glossary row that explains a number is itself run, not only the
number beside it.

**A check added to an existing script uses its own seeded generator**
(`np.random.default_rng(<own seed>)`), never the script's shared one:
draws inserted before others change every later result, and with it the
values the slides quote. Diff the script's full output before and after
the edit; only the new lines may differ.

### A5. Run every recommended procedure on the material's hardest example

Run every estimator, threshold, scale, stopping rule or rule of thumb the
material recommends on a generic instance and on the example built to
break naive methods, next to the method the slide warns against. If it
fails there, say when it applies or recommend the version that works.
Recommendations read as standard practice, so A1 never fires on them.
Run a threshold rule on every example in the material that crosses the
threshold, not only on the hardest one: a warning threshold says when to
stop trusting a computed value, not what the true value is.
Cases: `references/number-checks.md`.

## Part B: terms and structure

### B1. First-use audit

Naming a quantity is not defining it, and no layout or numeric check can
catch a missing definition. After first building any deck or document,
and before calling it done, audit every term and symbol at its first use.
Read `references/first-use-audit.md` for the method and the report format.
In short:

1. Dump all student-visible text in order, earlier lectures first
   (`scripts/dump_pptx_text.py` for .pptx). Read equation images from
   their source or the render: a text dump cannot see them.
2. For each term and symbol, find its first use. Check that this slide or
   an earlier one says what it *means*, not only how it is computed. A
   "λ = ... — the non-centrality" label names a quantity without defining
   it, and a glossary row that repeats the formula makes the gap look
   covered. Also audit function arguments, unexplained "hence"s and
   constructions, plain words later given a number (price, efficient),
   names used for a rule ("the tie-break"), parameters behind printed
   counts, cross-references to labels shown only in the plan or build
   scripts ("section C", "step 4"), and, in reverse, terms defined but
   never used. Further kinds: each slide's title concept; a constant
   introduced inside a bound (say what it is the largest or smallest of,
   then derive its formula); superlatives and selectors ("the shortest",
   "the remaining": the set and the measure); novelty and scope claims
   ("new today", "so far"), checked against the earlier lectures, not the
   plan; and pointers to other documents, kept only where the page uses
   something its own document neither states nor derives.
3. Report real gaps and minor ones separately, with slide numbers, and let
   the user choose which to fix. Each suggested fix is offered wording, so
   check it first ("Options you offer are content"). Fix through B2 and B3.
   At fix time, search for the term's first use again in the current deck,
   figure text included, and fix it there: overview slides and roadmap
   figures often use a term before the section that introduces it. An
   audit report's proposed fix location names the first use including
   overview and roadmap slides, or says that it treats them as teasers.
   If the user already approved a location and the fresh search finds an
   earlier use, apply the approved fix and report the earlier use with its
   slide as a choice for the user; do not move or widen an approved fix
   unasked. When one page needs two or more definitions borrowed from a
   later section, compare its rows with the rest of the material before
   patching: it may be redundant or misplaced. Report its unique rows and
   offer to move them and drop the page.
4. Re-run it when the order changes (moves, insertions, section swaps:
   both directions) and on what fixes added, image text included. A
   paraphrase that replaces a term is a new term. Removal breaks
   definitions too: before removing slides or shortening a row, list every
   term, abbreviation and relation the removed text defines, then search
   what stays, figure legends included, for each.
5. Before putting an explanation on a slide (a chat answer, say), and
   after moving a topic to a later lecture, check the addition against the
   topics deferred out of this lecture: a slide may use only what its
   lecture covers. Explain with quantities the lecture already defines.

The audit checks that a symbol is introduced, not that what the slides say
about it is true. A formula can pass B1 and still be wrong; Part A checks
that.

### B2. Before adding a definition, audit the sentence that needs it

An undefined term is often a symptom: the sentence around it may contradict
earlier material. Patching in a definition then makes a wrong claim look
explained. Before writing the definition:

1. Read the host sentence and its neighbours against the earlier
   material's definitions of every symbol they use.
2. Search the deck sources, glossary and notes for the same phrasing.
   Every use must point the same way: not a reciprocal, complement or
   percentage (all numbers after the term on one side of neutral). If
   uses disagree, name the inverse ("efficiency = 1/price").
3. Report any inconsistency first. Fix the claim, then define the term,
   saying what a rule's formula measures, not only how.

**Testing a proposed wording:** substitute it into every formula that uses
the symbol, on the slide and in the glossary, and check its words against
the material's own usage ("sample", "share" vs "probability").

**A definition covers every case the material applies it to.** Before
proposing one, list each case in which the material uses the term
(rectangular, rank-deficient and other degenerate cases included) and test
the definition on each. Special-case formulas (one that needs an inverse)
are consequences of the definition, not the definition.

Cases (a definition patched into a wrong sentence; a proposed wording
that fails the slide's formula): `references/first-use-audit.md`.

### B3. Rename notation everywhere students see it

Notation lives wherever students read it: slides, demo and notebook output,
figure labels and the scripts that draw them, glossary, handouts. When
renaming or redefining a symbol or phrase:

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

Inventory a new symbol across all lectures and the planned notation
before offering it: grep every earlier lecture's slide sources and
glossaries, not only the current lecture's. Search in both directions:
the letter (does it already mean something else?) and the quantity (does
the course already have a symbol for it? search the glossaries' meaning
column for the concept's words, such as "objective", "cost", "loss"). Offer
an existing symbol first, and beside any new letter an alternative built
from symbols already defined (a matrix power, say). When planning a new lecture, do this for every symbol
it introduces, textbook symbols included: grep the earlier lectures'
glossaries and symbol tables, and put all clashes to the user as one
batch, each with its earlier meaning, the textbook form and one unused
alternative, before any slide is written. A convention change (bold matrices) is classified per
meaning, applied by counted exact edits, and proved markup-only. Slides and
code output identify observations the same way, not by a 0/1-based index.
Procedures: `references/notation-changes.md`.

### B4. Count a deferred result's uses before deferring its proof

Deferring a proof is a debt that grows with every slide that uses the
result before it is proved. When planning or reordering, build a table:
result | stated on | proved on | used on (every slide). If a deferred
result has more than one or two uses, or uses in more than one section,
prove it first. If it stays deferred, the proof section names every use,
earlier and later, and each early use says where the proof is.

**Order within an argument.** A premise is followed by its consequence:
for each slide that introduces a new term in a formula, check that the
previous slide's last statement leads to it. If the next slide explains
where the term comes from, swap them and present the method as the
result, rather than adding a pointer. A figure that illustrates a
statement sits on the same or the next slide, labelled in that
statement's words; where it resembles a better-known concept (stretches
and eigenvectors, say), the slide says why it is not that one. Symbols
that are all defined do not make the link visible.

Cases: `references/first-use-audit.md`.

### B5. Name every alternative an enumeration implies

Readers count enumerated items literally. "One route" names the other
routes on the same slide; a step that only makes a route correct goes
inside it, not after it; a tempting wrong shortcut is labelled "not a
route". Phrase intermediate quantities by what they require, so they do
not contradict earlier claims about inputs. An algorithm gets one row per
step, each with a verb and the quantity it solves for; when that unknown
is an expression, say so ("solve for the vector Rx"). Trim elsewhere
before merging two steps into one row.

Case: `references/first-use-audit.md`.

## Pre-flight check (before reporting the material as done)

Re-read the rules above, then check each item and report what it found,
not just that it passed:

- [ ] Options (once per question round, audit report or closing question):
      every option offered had A1 against each case on its host slide, A2
      on its numbers, the letter inventory on new symbols, and the layout
      dry-run on its wording, before it was offered.
- [ ] A1: every general formula was evaluated on a generic instance, not on
      the example's data, with each free parameter tried at both signs.
      Name the instance. After a flagged row, its neighbours were checked too.
      Every inequality names its condition where it is displayed, with a
      counterexample showing the condition is needed; dash-joined rows and
      subjectless "small" were flagged. Formulas taken from a source were
      checked against their family's required properties. Each check used
      the slide's own wording and object. After a case split, every row and
      every interpretive sentence carries its scope. Every corrected claim
      was searched for by its subject words across all sources. Imported
      recursions were evaluated at the material's first index and iterated
      three times against the code. Syllabus objectives built on were
      checked like slide claims.
- [ ] A2: every distributional claim was simulated on three or more seeds,
      with the rejection rate at the slide's α reported. Every simulated
      number shows its SE and only the digits `supported()` returns, checked
      against a larger reference and against the demo's own N on a few seeds.
      Each SE uses the statistic's own recipe on pooled draws. Simulations
      are named by what they produce, and every repeat count in the
      document is either shared by neighbouring claims or explained.
- [ ] A3: every displayed computation, demo printouts included, was
      recomputed from its displayed inputs; ties were checked; any rounding
      rule is stated; displayed parts reproduce displayed totals; each
      number beside a bound says whether it is the bound or the actual
      value; limit constants were evaluated at the example's n; each stated
      α or power says what a rejection establishes. Source numbers were
      recomputed column by column; repeated quantities agree across
      displays; "final" iterates match the limit at the shown digits; each
      number names its referent. No inequality runs on into its bound's
      value; every comparison table uses one criterion named in its
      header; every sentence reading a vector, matrix or table was checked
      against all alternative groupings.
- [ ] A4: every number and every qualitative claim, in the material or in
      chat, traces to a shipped script; counts from argmax or threshold
      procedures are tie-invariant; convergence claims were re-run with an
      explicit absolute stopping rule. Every "why/where/always" sentence,
      glossary rows included, has an assert over all its cases at its
      horizon. Checks added to a script use their own generator, and the
      script's output was diffed before and after.
- [ ] A5: every recommended procedure was run on the hardest worked
      example, with its output next to the method it replaces; every
      threshold rule was run on every example that crosses it.
- [ ] B1: the first-use audit was run and reported (real vs minor), with
      the extra first-use kinds and the reverse pass, and the user chose
      the fixes; each fix went to the first use found by a fresh search at
      fix time; the audit was re-run after any reordering, removal or
      shortened row, and on what the fixes added. Title concepts, constants
      in bounds, superlatives, novelty claims and cross-document pointers
      were checked; a page needing several borrowed definitions was
      checked for redundancy first; additions were checked against the
      deferred topics.
- [ ] B2: each new definition had its host sentence audited, its phrasing
      searched for elsewhere, every use checked for direction, and was
      tested on every case the material applies it to.
- [ ] B3: each rename was searched across all student-visible sources,
      hits were sorted by sense, changed demos were re-run and diffed, and
      stale disclaimers were removed. A new symbol was inventoried first,
      in every earlier lecture and in both directions (letter and
      quantity).
- [ ] B4: each deferred proof has a use table, and its proof section names
      every use. Each new formula term follows from the slide before it;
      each illustrating figure sits by its statement, in its words.
- [ ] B5: every enumeration names its alternatives, with fix-up steps
      inside their route; every algorithm step has its own row, verb and
      unknown.

## Underlying principles

- A check on the special case your example uses is no check: break every
  simplification the example enjoys.
- Students recompute what they see and read in order. The material must
  survive both.
