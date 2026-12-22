# Pre-flight check

Run it before reporting the material as done. Re-read the rules in SKILL.md
that fired, then check each item and report what it found, not just that it
passed.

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
