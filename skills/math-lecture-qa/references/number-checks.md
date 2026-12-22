# Number checks: detail for Part A (A1–A5)

SKILL.md states each rule in a line or two. This file holds the recipes and
the worked cases behind them. Read the section for the rule that fired.

## Options you offer: a case

An approved closing row, "Breakdown about 50%, efficiency far
below 0.95", fit its line but held for only one of the slide's two cases
(h = 15 breaks down at 3/17). A "two significant figures" option failed A2,
and an offered letter T was already a test statistic. Each cost a second
round of questions.

## A1: why a generic instance

Worked examples are chosen to be easy: identity or diagonal weights, square
or orthogonal matrices, equal variances, round numbers, a single positive
value for each free parameter. Many wrong general formulas are true in
exactly those cases. A check on the example's own data, or on the live demo
that uses the same data, then agrees with the wrong formula.

*Example.* A derivation slide said rank(R) = tr(W R) for the residual
projector R = I − A(AᵀWA)⁻¹AᵀW. With W = I, the deck's example, both sides
equal n − u. On SKILL.md's instance, tr(W R) = 71.05 while rank(R) = 5; the
correct statement is rank(R) = tr(R). An eigenvalue lemma in the same
derivation was wrong in the same way, and the demo agreed with both.

## A1: more cases

**A sign-dependent identity.** A row read E[w_j] = ρ_ij √λ_i, for the effect of a bias in
observation i on statistic j. The square root is non-negative, so the row
holds only for a positive bias; for a negative one every sign flips. The
build-time check used a single positive bias. When a wrong identity is
fixed, prefer a form that holds for every sign over adding "±": here
E[w_j] = ρ_ij E[w_i], which also needs no new symbol. The same check found
that corr(w) differs from corr(ê) once the weights are non-diagonal (by up
to 0.5 on SKILL.md's 9 × 4 instance), so a formula that treats them as equal is
another one an identity-weight example would have hidden.

**An equality checked in its textbook form.** A check script confirmed a
Cauchy–Schwarz bound and its equality at the right general direction. The slide said "equality
for the observation's own fitted value ŷ_i", which holds only for
uncorrelated observations: on random correlated cases the shortfall
reached 99%.

**An interpretive sentence after a case split.** "r_i = 0: no test can see a
blunder" held for diagonal weights. With correlated weights the blunder
can land in another observation's residual and still be detected. The
formulas on the slide were all labelled with their case; the reading was
not.

**A corrected claim that survived.** A claim corrected on one slide
survived, reworded, 24 slides later. That is why the search uses the
claim's subject words, not its old phrasing.

**An objective without its condition.** A syllabus's objectives and outlines
get copied into the material. One said Gauss–Newton "converges
quadratically", which needs zero residuals at the solution; in general it
is linear.

**A plan check.** A builder-check subagent reading a lecture plan found three formulas valid only for
diagonal weights, a lower bound written as an approximation, and an
example labelled "two new points" that had three, before any slide existed.
A subagent does this check well.

**A formula from a source table.** An older lecture's table gave a weight w = exp(−v/(3σ)) for
|v| > 3σ, with no absolute value on v. At v = −6σ that is e² ≈ 7.4, so the
"robust" weight would amplify negative blunders. Every other row used |v|
or v², and an example with positive residuals would never have shown it.

**A bound missing its condition.** A slide read P(at least one false alarm) ≤ 1 − (1 − α)ⁿ for n
correlated tests at level α each. It holds for two-sided tests on jointly
Gaussian statistics, by Šidák's inequality: on standardized residuals of a
random 9 × 4 fit with non-diagonal weights, the rate at α = 0.05 is about
29%, under the bound's 37%. With one-sided tests it fails: two statistics
with correlation −1 give exactly 2α = 10%, above the bound's 9.75%. The
slide's own example had a correlation of exactly −1, so a one-sided variant
of the same slide would have broken its bound.

**What a counterexample shows.** An inequality is only as true as its
hypotheses, and slides often leave them out. A counterexample shows that
the condition carries weight. Failing to find one shows nothing.

**A recursion from a source, at the material's first index.** A book
numbers the first iteration t = 1 and bias-corrects an exponential average
by dividing by 1 − bᵗ. Material that starts at x₀ has its first average at
k = 0, where the same formula with k divides by 1 − b⁰ = 0; the right
power is k + 1. The shipped code was right only because its loop counted
from 1, and the slip surfaced when the formula was about to be offered as
slide wording. Write out the first three iterations in the material's own
numbering and compare them with the code's.

**An update that is right once.** As the session reported, an update
formula in an older deck agreed with the correct one after a single
iteration and never converged afterwards; only iterating it showed this.
Check an iterative formula over at least three iterations.

**A check's own step size.** A numerical check has an error budget: a
step too large hides behind higher-order terms, a step too small behind
rounding. When a correct formula fails its check, test the check before
doubting the formula.

- *First-order (linearized) formulas* against an exact re-solve: scale the
  relative perturbation by the instance's conditioning (≲ 10⁻³/κ²), and
  confirm the error shrinks at the expected rate when the step shrinks.
  On a generic 20 × 5 least-squares instance with κ(A) = 790, the
  perturbation formula δx̂ = N⁻¹Aᵀ(δy − δA x̂) + N⁻¹δAᵀê had relative
  error 7.6·10⁻⁴ at a relative step of 10⁻⁶ (against a 10⁻³ tolerance,
  borderline), falling tenfold per decade of step to 7.6·10⁻⁶ at 10⁻⁸,
  then flattening near 2–3·10⁻⁷ at 10⁻⁹–10⁻¹⁰, where rounding takes over.
- *Existence claims* ("some small t > 0 improves f"): test at the
  source's stated sufficient range, or at a finite t from a closed form,
  not at an infinitesimal t. A session reported that "some λ > 0 lowers
  the ridge MSE" failed at λ = 10⁻⁶·s², where the improvement was below
  the rounding of the MSE itself, and passed on 200 instances inside
  Hoerl and Kennard's sufficient interval (λ < σ²/max αᵢ²).

## A2: seeds, digits and repeat counts

**One p-value is a random draw.** When the claim is true, the p-value is
uniform, so about 1 seed in 250 gives p ≤ 0.004. The rejection rate at the
slide's own α is the better summary, because the slide's decision rule
depends on it. *Example:* a 40,000-draw check gave KS p = 0.004 for a
statistic that is exactly F-distributed; its rejection rate at α = 5% was
5.03%. Three more seeds gave p = 0.18–0.97. Acting on the first p-value
would have "corrected" a correct slide.

**Digits past the error.** A Monte Carlo estimate's last digit is noise
until its standard error says otherwise. *Example:* a family-wise
false-alarm rate was reported as "24.6%" from one 2M-draw run. A 20M-draw
reference gave 24.66% ± 0.01%, right on the 24.6/24.7 edge, and 1M-draw
seeds ranged from 24.5% to 24.7%. The supported figure is "about 25%". A
companion value, 0.661% ± 0.002%, supports "0.66%", but the 1M-draw demo
printed 0.67% on one seed of five.

**Repeat counts that disagree.** One slide quoted 200 repeats between two
slides quoting 2000, from a separate run, with nothing saying so.

## A2: the error of a simulated number

**One error recipe per statistic.** Pool the draws from every seed first,
then compute the statistic's own error. The spread of a handful of
per-seed estimates is not an error estimate: three numbers give a very
noisy SE, and that noise can make a digit look settled when it is not.

| Statistic | Error to quote |
|---|---|
| mean | SE of the mean, √(var/N) on the pooled draws |
| share or rate p | binomial √(p(1 − p)/N) |
| quantile at level p | distribution-free CI from order statistics: the sorted pooled draws at ranks Np ± 1.96√(Np(1 − p)) |
| standard deviation, ratio, other | bootstrap over the pooled draws |

*Example.* A 90th percentile from 60,000 pooled draws (three seeds of
20,000) was 5.848. Its order-statistic CI (ranks 53,856 and 54,144) ran
from about 5.72 to 5.98, so the second significant figure is not settled.
The earlier QA had averaged the three seeds' percentiles (5.863) and used
their spread as the SE, which made two significant figures look safe.

**A seed-to-seed wobble is often a cost problem.** When a plan or draft
says a simulated value "moves between seeds", first make the simulation
cheap (vectorize over draws) and rerun with many more draws. Decide the
wording only after that. *Example (as the session reported):* a 4000-draw
loop left an upper percentile unstable; vectorized, 3 × 20,000 draws took
10 s and settled it to ±2% across seeds.

**Check a bound against the thing it bounds.** When the material calls
something a bound on an estimator's variance, measure the gap with a Monte
Carlo of that same estimator, not with another approximation of it. *Example
(as the session reported):* a plan said a variance bound was "about 10%
optimistic"; it had compared the bound with an asymptotic formula. The
iterated estimator's own simulated variance showed the bound 18–29% low.

## A3: displayed numbers

**Step 2, float formatting is not a rounding rule.** `f"{-9.25:.1f}"` gives
`-9.2` because it rounds half to even on an exact binary value, while a
computed `-9.250000000000002` gives `-9.3`. numpy's `round` is half to even
as well.

**Step 5, a limit constant.** The median's variance relative to the mean is
π/2 ≈ 1.57 only in the limit. At a slide's n = 12, 400k draws give 1.41, so
π/2 "for this example" would overstate the cost by about 11%.

**Step 6, an inverted error rate.** A slide gave α₀ = 0.001 (critical value
3.29) and 80% power, and a reader concluded that |wᵢ| > 3.29 means a
blunder in observation i. The deck's own worked example, the session found,
had three statistics over the critical value with one corrupted
observation. One added row fixed it: "evidence, not proof: a blunder in j
raises it too".

**Steps 1–2 with the bundled helpers.** "F = 3.93²/2.50² = 2.46": the displayed inputs give 2.47,
because the second input was 2.5050; showing three decimals fixed it. A
residual table held −9.250 exactly, on a tie at the displayed 0.1, and
four more values that would be ties at 0.01. Trap: numpy 2's
`repr(np.float64(x))` is `'np.float64(...)'`, so `Decimal(repr(x))` raises;
`scripts/display_round.py` converts with `float(x)` first.

**Numbers copied from source material are claims.** This includes the
user's own older slides and a predecessor course's tables. Recompute them
from the stated data, every intermediate column included, before reusing
them. Show a corrected value with what it corrects.

- *Example.* A five-value data set with one outlier had sorted absolute
  deviations 0, 0.01, 0.03, 0.06, 56.82, so the MAD is 0.03. The source
  table said 0.04. Another table's column of inner medians was permuted,
  and an IQR box used a different outlier from the other tables. The final
  answers of two tables were right, so a bottom-line check would have
  passed.
- **Before calling a disagreement a slip in the source, reproduce one of
  its intermediate columns under its stated convention.** If even the
  intermediate does not reproduce, the mismatch is probably a convention on
  your side (how terms combine, units, one- vs two-sided). *Example:* a
  recomputed detectable-blunder value disagreed with a tutorial's in the
  third digit. The tutorial's own σ column (3.001 cm for 3 cm + 8 ppm at
  100 m) showed that it combines the terms as √(a² + (bs)²), not a + bs.
  Under that convention the tutorial was right. The same column exposed a
  real slip that the end values hid: one exercise used 8 ppm while stating
  3 ppm.
- **When quoting or correcting one entry of a source table, recompute every
  row.** The table above had a second wrong entry next to the known one.

**The same quantity at different precisions.** When a value appears in more
than one display (a bullet and a table, text and a figure label), recompute
the most precise display from the least precise inputs shown anywhere on
the slide. If they disagree, show the inputs to enough digits to reproduce
it. *Example:* a bullet gave scaled residuals −1.49, −1.75 and weights
k/|ẽ| = 0.90, 0.77 (k = 1.345). The table below printed 0.901 and 0.768,
from the unrounded −1.4935 and −1.7515. From the bullet's inputs a student
gets 0.903 and 0.769. Showing −1.493 and −1.751 reproduces the table.

**A displayed "final" iterate.** Compare it with the converged value at the
shown digits, not the last step with half a unit. Under linear convergence
with ratio r, the remaining distance is about r/(1 − r) times the last step:
at r ≈ 0.83 that is about 4.9 steps' worth. If the user wants the run to
stop "at the shown digits", compute the tolerance that actually delivers
them, and show it next to theirs. *Example (as the session reported):* a
stop at 5·10⁻⁴ ended one run before the iterations the table was meant to
show, and another short of the answer (2.722 against 2.724). Only 5·10⁻⁶
made every shown digit final. Weights were more sensitive than the
parameters because of leverage.

**Every displayed number names its referent.** An expression built from
example values must say which item each value belongs to, on the slide or
in the row just before. Flag grouped coefficients over per-item values
("k × v") and sums of unlabelled values. With more than about three items,
use a labelled table. *Example:* "4 × 0.525 + 0.600 + 0.500 + 2 × 0.400 = 4"
is correct arithmetic, and it reproduces n − u. But the slide never said
which observation has which value, and n and u came a line later. The fix
was a two-row table, observations as columns, under a line naming the
example.

**Demo print lines and f-strings are displays.** Every check above applies
to what a demo prints, not only to slide text. Defects found there that
the slide checks missed: an inequality printed without its condition; a
hard-coded verdict string resting on a single seed; a loop printing the
label "23 mm" next to the value computed at 22.81 mm; a rate printed to
three digits with no SE.

**A reproducing number can still sit inside a false claim.** Four traps
that every "numbers reproduce" check passed:

- **Parts truncated so the total adds up.** A constant shown as 3.290 for
  3.2905 so that the displayed parts sum to the displayed total. Round
  honestly and say the total is rounded, or show more digits.
- **A blanket claim over a family**, such as "each constant set for
  efficiency 0.95", that one member breaks. Check the claim row by row.
- **A claim about which inputs produced a number**, such as "assumed
  σ₀ = 4 mm" where the script used the estimate σ̂. Read the script.
- **A title naming one estimator over a slide that reports another**, such
  as "MLE of σ²" above a value of s².

**A chained bound (step 4).** "|γ| ≤ u_f = 2⁻⁵³ ≈ 1.1·10⁻¹⁶" is a valid
chain, but a reader took the equality and the approximation as statements
about |γ| and thought the row wrong; the slide also never said what fl or
γ is. The fix split it into "with |γ| ≤ u_f", a row naming fl and γ, and
"u_f = 2⁻⁵³ ≈ 1.1·10⁻¹⁶: the unit roundoff".

**One yardstick (step 12).** As the session reported, a table headed
"iterations until within 1 mm" showed one method's count from its own
stopping rule (4) and the others' from the 1 mm criterion; by the common
criterion the first was 3. The ranking survived; the header did not.

**A sentence that reads a vector (step 13).** A weakest singular vector
(−0.04, 0.37, 0.78, 0.50) was correct, but the sentence under it paired
components 3 and 4 and called component 2 a follower. The gap 0.78 − 0.50
= 0.28 is larger than 0.50 − 0.37 = 0.13, and, as reported, the quoted
correlation (0.88) was the smallest of the three pairs (the others were
0.97 and 0.95). QA had checked every number and no interpretation.

**A number added by a fix.** Search the whole material for other counts of
a similar-sounding quantity. Different values need a reason shown where
both are visible, or the fix should drop the number. *Example:* a fix cited
"the 136-pair search" (17 choose 2). A later slide printed 135 pairs that
could be fitted, one pair being degenerate. The offered fix dropped the
number.

## A4: ties, convergence and claims

**Why planning numbers drift.** Numbers computed in planning scratchpads
drift between implementations: different tolerances, different
tie-breaking, different data. A tie-invariant quantity is usually the
stronger claim anyway.

**Ties in a count.** An approved outline said an iterative removal procedure "misses
31 of 56" cases. The shipped script found 30: exact ties broke differently,
and a relative-only tolerance missed an exactly-zero vector. The
tie-invariant statement, "46 of 56 cases are ambiguous and every
identifiable case is found", was stable and went on the slide.

**A convergence claim from a default tolerance.** A plan reported that a multiplicative reweighting rule
"converges slowly (about 980 iterations)", from a scratch loop stopped by
`np.allclose`. The shipped code, stopping on max|Δx| < 1e-10, never
stopped. Every weight shrank on every pass, the number of points that
effectively contributed kept falling, and the fit drifted toward an exact
fit through two points. The slide's claim changed from "slow" to
"degenerates".

**Qualitative claims and chat reports.** A4 covers qualitative claims derived from planning computations
("succeeds", "works on every case", "converges") and claims made in chat
reports, not only numbers placed in the material. A summary or memory of a
result carries only what was written down. Before stating a planning
result for more methods or cases than its recorded output covers, re-run
it in the shipped script. *Example (as the session reported):* a scratch
sweep recorded one method's bound over every position of a planted blunder.
A chat report extended it to "both methods succeed wherever the blunder can
be pinned to one leg". The shipped run showed the second method 6.7 and
7.3 mm off on two identifiable positions, more than twice its σ.

**Explanations generalised from one run.** *As the session reported:* a
glossary said that Newton's method ends at one particular saddle from 104
starts; only one of those runs had been traced, and the full run gave six
different saddles. A slide said a method "drifts away", while the check
script stopped that run at 8000 iterations, 250 m off; the full 100 000
gave 7.2 km. The slide was right, but nothing showed it. Each such
sentence gets an assert over all the cases it names, at the horizon it
claims.

**A check inserted into a long script.** A new check placed in the middle
of a verification script drew from its module-level generator, so every
later section would have drawn different numbers and could have drifted
from the values the slides quote. The fix: give the check its own
`np.random.default_rng(seed)`, and diff the script's whole output before
and after the edit, where only the new line may differ.

## A5: recommended procedures on the hardest example

Recommendations read as standard practice, so A1 never fires on them. That
is why they have a rule of their own.

*Example (as the session reported).* A slide recommended a robust scale
for unknown σ₀: the MAD of the residuals, which in that course meant the
least-squares residuals. It also warned that σ̂ from least squares is
inflated by outliers. On the deck's own masking example (two high-leverage
outliers), the MAD of the LS residuals was 2.09 against σ₀ = 1, worse than
the σ̂ = 1.47 it warned against: leverage drags the whole line, so every
residual moves. The MAD of a robust fit's residuals gave 0.82 on all 21
seeds. The slide changed to recommend the robust fit's residuals.

*Example (a threshold, as the session reported).* A drafted rule of thumb,
"read a computed condition number of 10¹⁶ or more as singular", was
contradicted by the deck's own example, whose value of 1.8·10¹⁷ is correct
and finite (confirmed in 100-digit arithmetic). Running the rule on every
matrix in the deck caught it before it was offered. A threshold says when
to stop trusting the computed value, not what the true value is.

What counts as a recommended procedure: an estimator, a threshold, a scale,
a stopping rule, a diagnostic, a rule of thumb. Run each on a generic
instance and on the example built to break naive methods. Report its
output next to the method the slide warns against.
