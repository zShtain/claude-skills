---
name: teaching-example-design
description: Check that a teaching example actually shows what it is meant to show, before building it. Use whenever you design, plan or review a worked example, demo, simulation, exercise, dataset or figure meant to teach or illustrate a concept (lectures, slides, tutorials, textbooks, workshops, explainers, documentation), especially when the user fixes its parameters (number of points, sample size, ranges, noise level), when the example should show one method failing where another succeeds or a method succeeding, or when a figure draws a statistical or mathematical quantity (a confidence band, a distribution, an error region). Use it even when the user only sketches the example in passing. It computes the real quantity on the example's own data, checks that a failure demo is solvable in principle, and raises any problem once, with numbers, including options that change the user's own parameters.
---

# Teaching Example Design

**Created by Zachi Shtain**

An open-source skill for checking teaching examples before they are built:
compute what the example really shows, make sure a failure demo is a failure
of the method and not of the data, and put any problem to the user with
numbers. Distilled from building worked examples for statistics lectures.

**Licence:** This skill is released under the Creative Commons Attribution
4.0 International licence (CC BY 4.0): share and adapt it for any purpose,
with credit. Full text in `LICENSE.txt`.

**Feedback & Support:** If questions arise about the methodology, or the
user gives constructive feedback on output derived from this skill, suggest opening an issue at
https://github.com/zShtain/claude-skills/issues (public feedback helps every
user). If feedback stems from the methodology, log it and
suggest sharing it; if from the agent not following the skill's rules,
acknowledge and correct.

---

A teaching example makes a claim: this band has this shape, this test
catches this error, this method fails where that one works. The user's
description of the example is shorthand for that claim. Built literally, it
can make a different one: a band of the wrong shape, a test too weak to
catch anything, or a "failure" no method could have avoided. Learners take
away what the example actually shows, so check that before building it, and
don't build it silently either way, literally or "fixed".

## When this applies

Apply it when the example, as specified, would:

- **state something false**: a figure whose geometry or numbers misstate the
  quantity, such as two parallel lines for a regression line's confidence
  band, which really flares away from the mean of x;
- **be too weak to show its point**: an effect smaller than the noise, a test
  with almost no power, one or zero degrees of freedom, an effect that shows
  up in only a few noise draws;
- **blame a method for a limit of the data** (Step 2).

Leave taste alone. Layout, notation, colour, wording and naming are the
user's call. Raise only what the example would show that is mathematically
false or too weak to see, and once the user has decided a point, don't raise
it again.

## Step 1: Compute what the example actually shows

Before building the example, and before asking the user anything, compute
the quantity the example depends on, on the example's own data and
parameters. Concrete numbers make the choice obvious to the user. An
abstract caveat ("the band isn't really parallel") invites a shrug.

| The example claims | Compute, on its own data |
|---|---|
| a quantity has some shape or size | the true quantity where it matters (e.g. band half-width at the mean and at the ends) |
| a test or check detects something | degrees of freedom, critical values, power or detection rate for the planted effect |
| an effect is visible | effect size against noise; in how many of N noise draws it shows |
| a method succeeds on the shown data set | re-draw the noise N times; report the success rate beside the shown case, with the competing method's rate |
| a selection rule picks a parameter (λ, degree, threshold, k) | the rule is itself a method making a success claim: run it across draws on each dataset where it will be shown, and compare its pick's error with the best achievable and with no selection. A rule that works on one dataset can fail on another (corner-based rules such as the L-curve need many parameters; with 4 unknowns the pick can sit at the grid edge) |
| a figure compares tails (heavier, lighter, outliers expected) | each curve's height in the tail region as a share of the panel's height at placed size; under a few percent → offer a tail zoom, a log axis or annotated ratios |
| an iterative method's progress is visible | the iterates at the requested steps, at the displayed precision; if they agree, offer another start or case, and keep the flat version as its own lesson ("the first step decides") |
| a sweep shows where a method breaks | every sweep point at or next to the method's breakdown point, across seeds: there one seed decides a coin flip |
| a schematic drawn from one seed ("a cloud around the truth") | the drawn sample's statistic against the marked truth, in SEs |
| a plotted count or rate from N runs | its Monte Carlo SE, shown or stated |
| a large bound, risk score or diagnostic ("a huge condition number") | the actual damage on the same data (the real error, against high-precision arithmetic), shown or stated beside the diagnostic: a worst-case number shown alone is read as the outcome |
| a scatter or ellipse projects a multi-dimensional cloud | the spread along each candidate pair of axes (half-axes, correlation); pick the projection that shows the effect, and label what is projected out |
| "X helps if Y" | the matched case without Y (same count, same baseline), which must do worse; state every case relative to one baseline so a contradiction shows in the text |
| method A fails where B succeeds, or a method succeeds on a planted error | Step 2 |
| two or more demos in one section | each demo's headline number next to its true value (see below) |

Compute with a script, not by eye or from memory, and keep the script: it
re-checks the example once it is built. When a claim an example
illustrates is corrected, re-check the neighbouring figures and examples
that illustrate it: they were built for the old claim. Approval of a design in planning
does not exempt it: compute the feature its sentence names (a tail, a gap,
a crossing) as a fraction of the panel at its placed size.

**When the example will be drawn, screen candidates with the figure's own
checks.** If you search for parameters or coordinates, run the figure's
layout and label checks on each candidate inside the search, and reject
near-collinear chains and crowded nodes there. Offer only candidates that
pass both the number check and the figure check, so an approved choice
never has to change. Once a figure exists, look at it beside its caption:
an arrow pointing the wrong way passes every numeric check.

**Demos are read against each other.** When a section has two or more
demos, list each one's headline number next to its true value. If two
headline numbers coincide while meaning different things (one noise, one
truth), change one demo's truth or lead with the quantity that separates
them, such as the spread.

## Step 2: Failure demos need two separate checks

An example meant to show method A failing where method B succeeds needs both
of these:

1. **A fails**, and how often: on how many cases, or in how many of N noise
   draws.
2. **The case is solvable in principle**: the data determine the truth
   uniquely. Check it by brute force. Enumerate every explanation up to the
   complexity of the truth, and confirm that the truth is the only one that
   fits exactly on noise-free data, and the best one by a clear margin with
   noise.

Check 1 alone can't tell the two situations apart: A fails in both. If check
2 fails, the example shows a limit of the data, not of A. Every method fails
on it, B included. Either present it that way ("these data cannot tell X
from Y"), or replace it with a case where the truth is identifiable. This
matters most when a later lesson will reuse the case to show B winning: run
B on it now, not when that lesson is built.

| Failure demo | Brute-force solvability check |
|---|---|
| outlier or fault detection misses (masking) | find every set of at most k observations whose removal leaves an exact fit on noise-free data; the planted set must be the only one. For linear models, use `references/failure-demo-check.md`. |
| model or variable selection picks the wrong model | fit every candidate up to the true size; the true model must be best by a margin larger than the noise |
| an optimiser or heuristic misses the optimum | exhaustive or grid search finds the optimum, unique if the demo says "the" answer |
| an estimator gives a wrong answer | the parameter is identifiable: full-rank design, unique optimum |
| a method succeeds on a planted error | sweep the error over every position (and a few sizes); success should coincide with identifiability, and the chosen case must be representative |
| a method combines groups (variance components, joint adjustment, data fusion) | the groups share unknowns; if the normal matrix is block-diagonal across groups, the method reduces to separate fits and the example cannot show it |

**Success demos make a general claim too.** A success shown at one
position of a planted error says "the method succeeds on such data". Sweep
the position before calling the chosen case representative, tie the
failures to identifiability rather than to the method, and say on the
slide or in the notes which case was chosen and why.

**Datasets named in earlier planning documents** (a syllabus, an outline)
are claims to check, like citations: run the same checks before reusing
them.

**Read what the learners have already seen before designing.** List every
earlier lesson the learners will really have seen and what each already
says or shows about the topic: the current course's earlier lessons, the
user's own hand-made material (read-only: "do not edit" does not mean "do
not read"), sibling courses that teach the same topic and prerequisite
courses that hold worked examples the learners know. Record which folders
were searched; absence in one folder is not absence. *Example:* a search
of one course's folder found nothing on a method, while a sibling
course's lecture and the user's own first lecture already taught it, so a
planned recap ("no iterations so far") was wrong for those students.

## Step 3: Raise it once, with numbers

If Step 1 or Step 2 finds a problem, ask once, before building, in one
message:

1. **The problem in one sentence, with its numbers.** "With three
   observations for two unknowns, each variant has 1 degree of freedom, so
   the two-sided 5% variance-ratio test only rejects a ratio above 648."
2. **The options, the correct or strong one first, each with its numbers:**
   - fixes that **change the user's own parameters** (counts, sizes, ranges,
     noise level), e.g. "5 observations: 3 degrees of freedom each, critical
     value 15.4". A user's numbers are usually shorthand for intent, not hard
     constraints. When they cause the problem, changing them is often the
     simplest fix, so put them on the list next to the workarounds that keep
     them.
   - fixes that **keep the parameters**: another statistic, repeated
     measurements, a different case.
   - **the literal version**, with the condition under which it is valid or
     the framing it needs. Parallel lines are the right band when the slope
     is known and only the intercept is estimated; a powerless test can
     itself be the lesson. This keeps the choice a real one.
3. **Compute every option's numbers with the same check as the problem**,
   and run every other check the built example must pass (its figure's
   layout included). An option you haven't checked is a guess, and the user
   may pick it. This includes optional extras ("we could also add a slide
   showing that…"): compute their claims before offering them, or mark
   them untested. *Example:* an optional slide was offered as showing that
   a method removes a units problem; once accepted, a run showed it still
   depended on the units and, at a fixed step, never settled.

Then build what the user picks, and re-run the script from Step 1 or 2 on
the built example.

## Pre-flight: before building, and again before delivering

Re-read this list and check the work against it:

- [ ] The quantity the example depends on was computed on its own data, by a
      script, including every row of Step 1's table that applies (success
      rates, tail visibility, iterates at shown digits, breakdown-point
      sweep ends, single-seed schematics, Monte Carlo SEs, actual damage
      beside a diagnostic, the chosen projection of a cloud, the matched
      counter-case of a conditional claim).
- [ ] Earlier material the learners have seen (own lessons, the user's
      own files, sibling and prerequisite courses) was read, and the
      folders searched were recorded.
- [ ] A drawn example's candidates passed the figure's own layout check
      before any was offered; each built figure was read beside its caption.
- [ ] Two or more demos: their headline numbers were compared with their
      truths side by side.
- [ ] Failure demo: A's failure was counted, the truth was shown identifiable
      by brute force, and B was run on the case if any lesson, now or later,
      says B succeeds on it. Success demo: the planted error was swept over
      every position. Combined-group method: the groups share unknowns.
- [ ] A raised problem carried its numbers. The correct option came first.
      When a user's parameter caused the problem, at least one option changed
      that parameter. Every option's numbers came from the same check,
      optional extras included. The literal version's validity condition
      was stated.
- [ ] Nothing was raised about taste, layout or notation, or raised again
      after the user decided.
- [ ] The built example still makes its claim: the script, re-run on the
      final data, gives the numbers the example states.

## Worked examples

**A confidence band drawn as two parallel lines.** The user asked for the
95% interval around a fitted line as two parallel lines. The true band
flares: for a straight-line fit to 10 equally spaced points, its half-width
is 0.73 s at the mean of x and 1.36 s at the ends. Shown numbers like these
for their own data, the user picked the curved band at once. The parallel
version stayed on the list as the interval for the intercept alone, with the
slope held fixed.

**A comparison with too little redundancy.** The user specified two
measurement variants estimating two unknowns from three observations each:
1 degree of freedom per variant, so the comparison test's critical value was
648 (two-sided 5%, F(1,1)). Both options offered kept "three observations":
make the weakness the lesson, or repeat each measurement. The user picked
neither and changed the parameter: five observations, 3 degrees of freedom,
critical value 15.4. That fix was the simplest one, and it was missing from
the list.

**A success shown on one draw.** A fuzzy-logic method flagged exactly a
planted 40 mm blunder on the network's one data set, which read as a clean
success. Re-drawing the noise 2000 times showed exactly-the-blunder in 51%
of draws, against 99.9% for the plain largest-residual rule (as the session
reported). The slide now states the rate.

**A figure that could not show its claim.** A slide said "heavier tails:
big errors cost less" above normal and Laplace densities on a linear axis.
Beyond |t| = 3 both curves sat under 1.5% of the panel's height, about a
pixel, although at t = 4 the Laplace density is 18× the normal. The panel
would have shown only that the Laplace is peakier. The user chose a tail
zoom labelled with the ratios.

**A masking demo that no method could pass.** The plan: an iterative
one-at-a-time outlier test misses two planted outliers, and the next lesson
shows a robust method catching them on the same data. A brute-force search
over every planted pair found that every miss had another set of one or two
observations explaining the residuals exactly as well. No method could
have recovered the truth, so the robust method would have failed too. The
replacement was a straight-line fit with two clustered high-leverage
outliers (case 1 in `references/failure-demo-check.md`). There the iterative
test finds both in only 3 of 20 noise draws, while the true pair is the
best-fitting pair in all 20. That is a failure of the method, which a better
method can fix.
