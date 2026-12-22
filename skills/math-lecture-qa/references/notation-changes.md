# Notation changes: detail for B3

## Why every source counts

A slide's symbol was fixed after an audit. The live demo, run in
class beside that slide, still printed the old phrase ("A's h1 column"), so
students would have seen two notations at the same moment.

## Choosing the new symbol

B3's search changes every occurrence of the *old* form. The new form needs
its own check before you offer it.

1. **Inventory each candidate letter** as its own token (Unicode, LaTeX,
   ASCII; skip letters inside words and LaTeX command names). Search this
   lecture, every earlier lecture's slide sources *and* glossaries, and
   the planned notation (syllabus, outline, later weeks' plans), before
   the question is asked, not at build time. *Example:* a question round
   offered W for a whitening matrix, checked only against the current
   lecture; the user chose it, and the build-time inventory then found W
   already defined as the weight matrix in an earlier glossary and reused
   in a later lecture. A second round settled on D[y]^(−1/2), which needs
   no new letter. Beside any new letter, offer such an alternative built
   from symbols already defined.
   **Search the other direction too: the quantity.** A free letter is not
   yet a good one. Search the earlier glossaries' meaning column for the
   concept's words ("objective", "cost", "loss"), not only the symbol
   column, and if the course already names the quantity, offer that
   symbol first. *Example:* a letter for the objective function was
   checked and found free, but two earlier lectures already had a symbol
   for the objective; after the deck was built, 20 slides, three figures,
   the code and the syllabus had to change.
2. **Report** free letters, near-free ones (one dummy index to move), and
   any course convention the rename would break. Then let the user choose.
3. **After renaming, remove the patches.** Search for disclaimers and
   glossary notes written to work around the old clash ("k here is X, not
   …", "not the …", "here is …"). The old-form search does not find them,
   because they name the clash instead of using the symbol.

*Example.* A user wanted a lecture's iteration count off k, which was also a
named estimator's tuning constant. Every natural candidate was taken in the
same lecture (s, t, m, ℓ, r, j). ν was free there, but an earlier lecture
uses it for degrees of freedom. k was also the iteration index in an
earlier lecture's figures and in the plan for two later ones. With both
facts in the question, the user chose to free j by changing one slide's
dummy index.

**A new lecture's symbols, at planning time.** Standard textbook symbols
collide most, because earlier lectures used them first. For every symbol
the new lecture introduces, grep all earlier glossaries and symbol tables
in one pass, list each clash with its earlier meaning, and offer the
textbook form plus one unused alternative, as one batch of questions,
before any slide exists. *Example:* a conditioning lecture's λ (ridge),
σ_i (singular values), Σ (SVD), Q (QR factor) and κ each had an earlier
meaning (non-centrality, an observation's standard deviation, the
summation sign, the cofactor matrix, a threshold). One grep found all
five; the user chose per symbol (kept λ and Q₁, changed singular values
to s_i).

**Forward collisions count too.** A letter that a *later* lecture defines
differently (r_i as a residual here, a redundancy number later) collides
when the later lecture arrives. Include the planned notation in the
inventory.

## Sort every hit by sense before replacing

A rename maps one meaning to a new name, not one string to another. Read
each hit and sort it by what the old form means there. A hit that uses the
old form in a sense the new name does not carry is not replaced. Examples
of such pairs: a source credit vs a value, a function vs its value, a name
vs a reference to it. List those hits separately and offer a rewording for
each sense (dry-run, with previews). When credits leave the student-visible
material, keep them in the glossary or notes.

*Example.* "Former notes" was renamed "alternative values". Seven hits
named values ("efficiency 0.95 (former notes: 1.5–2)"). Two credited a
source ("this form: former notes"). A one-pass replace would have printed
"this form: alternative values". The user moved the credits to the
glossary.

## Counter words and their synonyms

A counter word ("step N", "case N", "iteration N", "test N") is notation.
Before new material counts with one, search the material for the same word
followed by a number, and for numbered lists on the slides the new text
refers to. If the word already counts something else, use the material's
own index symbol ("j = 3") or a distinct word. When renaming a counter
word, search its synonyms too ("pass", "round", "sweep"). *Example:* new
slides labelled iterations "step 1, step 2". The algorithm slide numbered
its items "1. Start … 3. Solve … 4. Repeat", and a later slide said
"Step 3 minimizes B", meaning item 3. "Step 1 sets the answer" then read as
"the start sets the answer".

## Identifiers shared by slides and code output

When slides and demo output both refer to observations, identify them by
something both print the same way: coordinates, a label column. Avoid an
index whose base differs between them. Python demos print 0-based indices,
and a slide audience reads 1-based ones, so "point 16" names two different
points.

## A convention change (many symbols at once)

A typographic convention (bold matrices and vectors, hats on estimates) is
many renames at once, over letters that also mean other things (y the
vector vs y_i an entry; P a projector vs point P; u a vector vs the number
of unknowns).

1. **Classify each symbol per meaning** before editing: matrix or vector,
   entry, point name, operator, scalar homograph.
2. **Apply exact (old, new, expected count) pairs**, and assert each count
   before writing anything. A count that is off usually means the text also
   sits somewhere unexpected, such as a code comment.
3. **Prove the markup is the only change.** Compare the material with all
   markup stripped, before and after. Where only string quoting changed,
   compare the evaluated content. The strip must know which occurrences
   are markup: protect tokens where the characters are literal (code
   spans, such as Python's `**kwargs`), and map known equivalent spellings
   on both sides (a prose `ê` that became `$\mathbf{\hat{e}}$`, a Unicode
   subscript that became `_0`) rather than loosening the comparison. For
   Markdown bold:

   ```python
   import re
   CODE = re.compile(r"`[^`\n]*`")
   def strip_markup(text, markup="**"):
       """Remove markup outside inline code spans; code spans stay verbatim."""
       out, last = [], 0
       for m in CODE.finditer(text):
           out.append(text[last:m.start()].replace(markup, "")); out.append(m.group()); last = m.end()
       out.append(text[last:].replace(markup, ""))
       return "".join(out)
   ```

   On a glossary with 202 bold markers, a plain `replace("**", "")` changed
   two lines that were untouched code spans (`weight(name, **override)`);
   this version changes none of them.
4. **Scan for leftovers in every written form**, subscripted and
   superscripted ones included. A regex with word boundaries misses Q_ê and
   c_i, because "_" is a word character. Run a separate scan for them.
5. **List every text path** that can carry the symbol and how each shows
   the new typography: rendered equations, native titles and bullets,
   figure labels (mathtext), glossary and handouts. Each needed its own
   plumbing in practice: the equation renderer added a space before
   punctuation glued to math, and native titles needed bold runs.
