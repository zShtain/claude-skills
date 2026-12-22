# First-use audit: method and report

Run it after first building any deck or document, before reporting it as
done, and whenever a user finds one undefined term (there are usually
more). On one deck that had passed every layout, numeric and visual check,
the user had been finding undefined terms one at a time. A single audit
pass then found 4 real gaps and 10 minor ones.

## 1. Put everything a student sees into one file, in order

First use is a property of order, so read one file top to bottom rather
than slide by slide in separate views. Include the earlier lectures the
material builds on, earlier ones first.

- **.pptx decks:** `python scripts/dump_pptx_text.py lecture1.pptx lecture2.pptx > dump.txt`
  writes titles, text and tables in reading order. It lists pictures,
  embedded objects and charts, and ends with the slides it could not read.
- **Material built by a script:** dump the script's own text structures
  (titles, bullet strings, equation strings) as well. That is the only
  place equations rendered as images can be read as text.
- **LaTeX or Markdown sources:** the source is the dump.
- **Figures:** note which figure sits on which slide and read its labels
  and legend from the script that draws it.
- **Live demos and notebooks** run in class are student-visible. Include
  their printed output.

## 2. Find each term's first use and check that it is defined there

1. **Inventory** every glossary term, symbol, named concept, acronym, and
   every label of the form "— the <name>", "called the <name>" or "the
   <name> test".
2. **First use** is the first place in the dump where it appears. Search
   every spelling (Unicode, LaTeX, ASCII).
3. **Defined** means that place or an earlier one says what the thing *is*
   or *does*, not only how it is computed or what it is called.
4. **Earlier lectures count only if they actually define it.** Check their
   deck source or glossary, not memory. A glossary row that only repeats
   the formula is not a definition, and it makes the gap look covered.
5. **Forward references are fine** when they say where the definition
   comes ("defined in Lecture 6", "see 'Power' below").

### What else has a first use

Named symbols and terms are the easy part. The gaps students ask about
first are the steps a slide skips, and plain words that turn out to be
terms. Check each of these the same way. A glossary row does not close any
of them.

- **Function arguments.** Every argument of a function written on a slide
  (the t in ρ(t)), not only the function's name.
- **"Hence", "so", "⇒", "therefore".** The reason must be on the slide or
  an earlier one. *Example:* "ρ = −ln f, Week 2's ML estimate, hence “M”"
  left f undefined and the reasoning absent. A student asked what t and ρ
  were, what the scaled residual was for, and why ρ = −ln f gives ML. The
  slide had passed an audit and a full QA. The fix took two slides.
- **Constructions with no stated purpose.** A scaling, a normalization or a
  change of variable needs its why (unit-free, one scale for every
  observation), not only its formula.
- **Plain words that the material later defines, gives a formula, or
  attaches a number to:** price, cost, efficient, robust, resist, error,
  weight, significant. A slide title naming the word ("Efficiency: …") or a
  number after it is the signal. Search the dump for the stems of every
  word in a definition row or a section title. *Example:* a recap slide
  said "the price" (with a variance ratio of 1.4) and "stay efficient" six
  slides before "Efficiency: The Price at the Normal". Three audits passed
  it, because the words read as plain English.
- **Names as well as concepts.** When a later slide refers to something by
  a name ("the tie-break", "the correction", "the test"), the defining
  slide must use that name. A rule stated under another name is a gap.
  *Example:* "equal counts: the smaller Σmin(ẽ², c²)" was stated as a
  sub-bullet; three slides later "the tie-break rejects it" read as never
  explained.
- **Counter words** ("step N", "case N"): see `notation-changes.md`.
- **Cross-references to labels.** References drafted from a plan inherit
  the plan's labels (section letters, step numbers, case names). For each
  "section X", "step N" or "case K" in student-visible text, find where
  the material displays that label. If nowhere, display it (letter the
  section slides) or replace the reference with the displayed title.
  Then check what each reference *says* about the labelled part against
  that part's own slides: a resolvable reference can still be false.
  *Example:* six rows said "sections A, B and E" or "Section C" while the
  section slides showed only titles. Once the letters were displayed, two
  overview rows turned out to name the wrong sections (a dataset listed
  under a section that never uses it), and were corrected to the sections
  that do.
- **Quantities printed from a vague parameter.** When a demo prints an
  iteration count, a run time or a sample size that depends on a parameter
  the slides leave vague ("repeat until x stops changing"), the slides or
  the glossary must state the parameter. *Example:* a table printed
  "final (79)" next to columns that had stopped changing at iteration 2; the
  tolerance (10⁻¹⁰) was stated nowhere.
- **The slide's title concept, and constants introduced inside a bound.**
  A title names a concept ("Sensitivity") that the slide must define,
  here or earlier. A constant that first appears inside an inequality and
  is then set equal to a formula is not defined by either: say what it is
  the largest or smallest of, then derive the formula and the bound from
  that. *Example:* a slide introduced a condition number inside a bound
  and equated it with a ratio of singular values; neither it nor the
  title's "sensitivity" was defined, and the audit passed it.
- **Superlatives and selectors.** "The shortest solution", "the best
  fit", "the remaining points" each hide a set and a measure. Both must be
  on the page or earlier. *Example:* "for the shortest LS solution"
  presupposed that several solutions exist and that "shortest" means
  smallest norm; neither had been said, and each word is ordinary, so the
  audit passed it.
- **Novelty and scope claims.** "New today", "so far", "until now", "for
  the first time" and "becomes" are claims about earlier lectures. Search
  the earlier lectures' slides and demos for a counterexample and write
  down what exactly is new. When a patch adds an exception to such a
  claim, re-read the claim itself. *Example:* a recap said "so far: the
  linear model, no iterations", but earlier lectures had solved nonlinear
  networks by iterating; the claim came from the plan's context paragraph.
- **Pointers to other documents.** A reference to another week's deck,
  the syllabus or a predecessor course costs the reader attention. Keep it
  only where the page uses something its own document neither states nor
  derives. Name reused data descriptively instead of by provenance, keep
  provenance in the glossary, and give a closing slide one look-ahead.
  *Example:* seven decks had accumulated about 170 such pointers on about
  120 slides, some drawn inside figures; under this test 16 stayed.
- **A paraphrase that replaced a term.** When a gap is fixed by rewording
  instead of defining, audit the new wording as a new term. The dependency
  survives under a name the search no longer finds. *Example:* "from each
  minimal sample" became "from each exact fit to u points", which was still
  explained only 38 slides later.

### The reverse pass: defined but never used

For each term or symbol the material defines, list its later uses. A
definition with none must either say which earlier informal usage it
settles ("earlier weeks' leverage, measured"), or merge into the slide that
already names the same quantity. Flag slides whose every row repeats rows
elsewhere. *Example:* a slide defined h_ii and the hat matrix; no later
slide used them, and its numbers repeated two other slides. It was folded
into the slide where the same quantity already had a name (h_ii = 1 − r_i).

### When the order changes

A definition belongs to an order, not to a slide. Re-run the first-use
check whenever the order changes, at planning time, before any build:

- **Moving slides between decks:** on the moved slides in the target's
  order (terms the source defined earlier are now undefined), and on the
  source after removal (a later slide may have relied on a removed
  definition). *Example:* moved slides used "breakdown 50%" and "efficiency
  0.37", defined only in the source deck, and one opened "Beside MAD, …"
  while MAD's definition stayed behind.
- **Moving slides within one deck:** the same check. It found three
  dependencies in a move of two slides.
- **Inserting slides before existing ones:** re-check every term and
  convention the inserted slides use, not only the new ones. A convention
  defined further on (a table's stopping rule, a "final (j)" column) is not
  a new term, so a new-terms-only check misses it.
- **Moving section Y ahead of section X:** list, slide by slide, what Y
  uses from X as well as what X uses from Y. If both lists are non-empty,
  propose moving only Y's X-free slides, and place Y's X-dependent slides
  inside or after X, next to the slide they extend. *Example:* 3 of Y's 6
  slides used X's main result; the user chose the split over the swap.
- **Removing slides, moving them to another lecture, or shortening a
  row:** for each removed part, list every term, symbol, abbreviation and
  relation it defined, then search everything that stays (figure text and
  legends included) for each, and fix every orphaned use. *Examples:* a
  deck cut by 14 slides left a kept slide quoting bias, SD and RMS error
  whose relation RMS² = bias² + SD² lived only on a removed slide, a
  figure legend's "RMSE" spelled out only there, and two dataset names
  defined only on a removed overview. A reworded row that replaced "has
  standard deviation …" with "SD" removed the only place the abbreviation
  was spelled out.

### A page that needs several borrowed definitions

Two or more missing definitions on one page, all from a later section,
suggest the page is in the wrong place. Before patching, compare each of
its rows with the rest of the material and report which rows are unique;
offer to move those and drop the page. *Example:* a slide got two
sub-bullet definitions, one at a time; a row-by-row comparison later
showed all but one of its statements already on other slides. It was
removed, and its one unique result moved to the later section.

### Explanations brought onto a slide

A chat answer may use any theory; a slide may use only what its lecture
covers. Before copying an explanation onto a slide, and after moving a
topic to a later lecture, search the material for the moved topic's terms
and check the addition against the list of deferred topics. Explain with
quantities the lecture already defines, and leave one pointer. *Example:*
a day after a topic's error theory moved to a later lecture, a chat
explanation using it was put on a slide with a table column about it,
while a neighbouring slide still showed the same split from before the
move.

### After fixes

A fix can introduce the defect class the audit just cleared. Re-run the
check on every symbol or term the fixes added, including text inside
figures and tables: search the generating scripts' label strings, table
headers and axis labels, not only slide text. *Example:* a rewritten table
headed a column "bound √λx" one slide before λx was defined; the symbol
lived in a table image.

## 3. Classify each gap

1. **Undefined:** used with no definition anywhere.
2. **Named, not defined:** a label gives the quantity a name and a formula
   but never says what it means ("λ = ... — the non-centrality", "the
   reference value").
3. **Reused symbol:** a symbol takes a new meaning (q used for a cofactor
   entry, then for a number of restrictions).
4. **Clashing symbol:** two nearby uses collide ("A's column" next to a
   point named A, where A is also the design matrix).

Then grade each gap:

- **Real:** a student cannot follow this slide, or a later one, without
  the definition.
- **Minor:** an acronym left unexpanded, a synonym, an informal word, or a
  definition that arrives one slide late. A definition many slides late,
  for a row that describes the method itself, is real.

## 4. Report, then let the user choose

Report before fixing anything; the user often prefers a different fix, or
a forward reference to a full definition.

```markdown
| # | Term / symbol | First use | Gap kind | Also used on | Real/minor | Suggested fix |
|---|---|---|---|---|---|---|
| 1 | λ (non-centrality) | slide 18 | named, not defined | 19, 21, 24 | real | one line: what a non-central distribution is, before the formula |
```

The "First use" column must come from a full search of the dump,
including figure labels, not from where the term's section begins. A fix
list written hours earlier can point past an earlier use, so re-run the
search on the current deck before each fix. *Example (as reported by the fixing session):* a fix list said to
expand an acronym "on slide 41", where its section starts. A fresh search
found it already on slide 10 (an overview list) and in a roadmap figure on
slide 5. A second acronym was expanded on slide 15 but used on slides 1, 5
and 10.

**Overview slides and roadmap figures** often use a term before the section
that introduces it. A report's proposed fix location names the first use
including overview and roadmap slides, or says that it treats them as
teasers. If the user already approved a location and the fresh search finds
an earlier use, apply the approved fix and report the earlier use with its
slide as a choice for the user; do not move or widen an approved fix
unasked.

**A suggested fix is offered wording.** Users often approve an audit's
fixes wholesale, so each suggestion is a commitment. Before reporting a fix
that adds or changes slide text, put it through the checks in SKILL.md's
"Options you offer are content": dry-run it through the deck's renderer
against the slide's free height, and check it is true for every case on
the slide. If the literal fix does not fit, report the one that does, or
say it needs room the slide lacks. A "fits?" column helps. *Example:* "write
'standard deviation' on slide 62" wrapped a row and pushed the slide's table
0.16 in past the footer; the user had already approved it.

**Choosing a fix:**

- **Reuse the course's existing word.** Before defining a flagged term,
  search the earlier lectures and the glossary for a word already used for
  the same thing. *Example:* an undefined "draws" became "seeds", which an
  earlier lecture already defined, fixing three slides without a new row.
- **A label is part of a numbering.** When a fix moves or removes a step
  label, list every place the step numbers are printed (other slides, demo
  output, glossary) and keep one numbering.
- **Derive slide numbers from the build's key-to-slide mapping**, not by
  hand from 0-based keys. A hand count put one definition on slide 60
  instead of 59.

List the real gaps first, then the minor ones. Make the fixes the user
picks through B2 (audit the host sentence before adding a definition) and
B3 (rename everywhere students see the symbol).

## Cases for B2, B4 and B5

**B4, why count uses.** Deferring a proof is a debt that grows with every
slide that uses the result before it is proved. Within an argument, symbols
that are all defined do not make the link between two slides visible.

**B2, a definition narrower than its uses.** A redesigned definition of
the condition number needed a matrix inverse, while the same deck later
applied it to rectangular and rank-deficient matrices. The fix defined it
by the largest and smallest stretch of a unit vector, with the inverse
formula as a consequence for the square, invertible case.

**B4, a picture far from its statement.** A figure of "largest over
smallest stretch" came four slides after that definition, after two
examples and a decomposition slide, labelled with the decomposition's
symbols. The user read it as eigenvectors. Every symbol was defined, so
the audit passed it; the fix moved it next to the definition, in its
words, with one line on why stretches are not eigenvalues.

**B4, a consequence shown before its premise.** One slide ended with "the
parameters are near 0"; the next stated an objective with a new penalty
term and constant; the derivation came a slide later, worded as a
property of the method. Swapping the two slides made the penalty the
result of the premise.

**B5, two steps in one row.** "Top row down for R x, then bottom row up
for x" saved a row but had no verb and did not say that the product R x is
the first solve's unknown. The slide had 0.8 in free. One row per solve,
each naming its unknown, fixed it.

**B2, a definition patched into a wrong sentence.** Asked to define "restriction" in "H₀ is H₁ with q
restrictions", the agent wrote a careful definition. The previous lecture
defined H₁ as the negation of H₀, so the sentence itself was wrong: nesting
is a property of the fitted models, not of the hypotheses. The same
conflation sat on another slide and in four glossary rows.

**B2, testing a proposed wording.** "η = the probability of a sample being an
inlier" fails the slide's own "a sample is all inliers with prob. η^m",
because the deck uses "sample" for the m-point subset; η is per drawn
observation.

**B4, a deferred proof.** A deck deferred a χ² result to keep the opening on the
motivating tool. About ten slides in three sections used it before the
proof, and the proof section pointed only backward. The fix was to prove
it first and turn every forward reference into a backward one.

**B5, an enumeration.** "One route: decorrelate first, then the r of Gᵀy" never named
the direct route, and "Gᵀy" suggested measurements were needed. A redraft
listed "transform c_i too" as a last row, which the user read as a third
route. The fix: Route 1 (direct), Route 2 (decorrelate, with the c_i
transform inside it), and "Not a route" for the shortcut.
