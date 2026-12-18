# teaching-example-design

**Check that a teaching example actually shows what it is meant to show, before building it.**

A teaching example makes a claim: this band has this shape, this test catches this error, this method fails where that one works. The way a user describes an example is shorthand for that claim. Built literally, it can make a different one: a band of the wrong shape, a test too weak to catch anything, or a "failure" that no method could have avoided. Learners take away what the example actually shows. This skill has Claude compute that first, and raise any problem with numbers before building anything.

## How it works

1. **Compute what the example shows, on its own data.** Before asking anything, Claude computes the quantity the example depends on, with a script: the band's real half-width at the mean and at the ends, a test's degrees of freedom, critical value and power, an effect's size against the noise. Concrete numbers make the choice obvious; an abstract caveat invites a shrug.
2. **Give failure demos two separate checks.** An example meant to show method A failing where method B succeeds needs both:
   - **A fails**, and how often;
   - **the case is solvable in principle**: a brute-force search shows the data determine the truth uniquely.

   If the second check fails, the example shows a limit of the data, not of A, and every method, B included, fails on it.
3. **Raise it once, with numbers.** One message: the problem in a sentence with its numbers, then the options, correct or strong one first, each with its own computed numbers. The options always include **changing the user's own parameters** (counts, sizes, ranges, noise level). A user's numbers are usually shorthand for intent, and changing them is often the simplest fix. The literal version stays on the list, with the condition under which it is valid.

Matters of taste (layout, notation, colour, wording) are left to the user, and a point the user has decided is not raised again.

## When it triggers

Whenever Claude designs, plans or reviews a worked example, demo, simulation, exercise, dataset or teaching figure. It matters most when:
- the user fixes the example's parameters (number of points, sample size, noise level);
- the example should show one method failing where another succeeds;
- a figure draws a statistical quantity (a confidence band, a distribution, an error region).

## Examples it was built from

- **A confidence band drawn as two parallel lines.** The true band flares away from the mean of x. Shown its real half-widths for their own data, the user picked the curved band at once.
- **A comparison with too little redundancy.** Three observations for two unknowns left 1 degree of freedom per variant, so the test's critical value was 648. The options offered all kept "three observations". The user changed the parameter instead: five observations, critical value 15.4. That simplest fix had been missing from the list.
- **A masking demo no method could pass.** Every miss had another set of observations that explained the residuals exactly as well. The replacement, two clustered high-leverage outliers in a line fit, is a genuine failure of the method: the iterative test finds both in only 3 of 20 noise draws, while the true pair fits best in all 20.

## What's in the bundle

| File | Purpose |
|---|---|
| `SKILL.md` | The three steps, a table of brute-force solvability checks per kind of failure demo, the pre-flight checklist and worked examples |
| `references/failure-demo-check.md` | The solvability check for outlier and fault detection in linear least-squares models, step by step |
| `LICENSE.txt` | CC BY 4.0 |

The source folder also holds `evals/`, three test cases. They aren't part of the installable bundle.

## Installation

The `.skill` file is a zip archive of the skill folder.

- **Claude Code:** unpack it into your skills folder, which creates `~/.claude/skills/teaching-example-design/`:

  ```
  python -m zipfile -e teaching-example-design.skill "$HOME/.claude/skills"
  ```

- **Claude apps (web, desktop):** upload the bundle, or a zip of the `teaching-example-design` folder, under Settings → Capabilities.

## Testing

Tested with Anthropic's skill-creator on three cases: a parallel-line confidence band, a request whose own parameter makes the example weak, and a failure demo whose truth isn't identifiable. Each case ran once with the skill and once without:

| | With skill | Without |
|---|---|---|
| Pass rate | 100% | 92% |
| Time | 143 s | 156 s |
| Tokens | 98k | 98k |

Three cases with one run each is a small sample.

## Related skills

- **math-lecture-qa** checks the material once it's built: formulas on generic instances, displayed numbers, terms defined before use.
- **citation-verification** checks the reading lines that go with it.

## Licence and author

Created by Zachi Shtain. Released under [CC BY 4.0](LICENSE.txt): share and adapt for any purpose, with credit.

## Feedback

Questions about the method, or feedback on output it produced: pass it on to the author. If Claude didn't follow one of the skill's rules, say so in the session; that's a lapse to correct, not a flaw in the method.
