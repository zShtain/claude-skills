# Brute-force solvability check: outliers and faults in linear models

Load this when a failure demo is about detecting outliers, gross errors or
faults in a linear (or linearised) least-squares model, e.g. "an iterative
outlier test misses these two, a robust method finds them". It implements
check 2 of Step 2 in `SKILL.md`.

## The idea

1. **Noise-free:** build the data with only the planted faults, no noise.
   Find the smallest sets of observations whose removal leaves an exact fit.
   The truth is identifiable only if the planted set is the single set
   returned. Two or more sets mean the data cannot say which one is wrong.
   An empty set means the fault leaves no residual at all.
2. **With noise:** over N noise draws, check that the planted set stays the
   best-fitting set of its size, by a margin. Count, in the same draws, how
   often method A finds it. "A misses, the truth is still the best fit" is a
   real method failure.

## Code

Needs Python with numpy. Replace the three cases with the example's own
design matrix, true parameters and planted faults.

```python
import itertools
import numpy as np


def rank_removals(A, y, size, w=None):
    """Weighted SSR left after removing each set of `size` observations, best first."""
    n, u = A.shape
    w = np.ones(n) if w is None else np.asarray(w, float)
    rows = []
    for S in itertools.combinations(range(n), size):
        keep = np.setdiff1d(np.arange(n), S)
        if len(keep) <= u or np.linalg.matrix_rank(A[keep]) < u:
            continue  # nothing left to check the fit against: not an explanation
        sw = np.sqrt(w[keep])
        xh, *_ = np.linalg.lstsq(A[keep] * sw[:, None], y[keep] * sw, rcond=None)
        r = (y[keep] - A[keep] @ xh) * sw
        rows.append((float(r @ r), S))
    return sorted(rows)


def minimal_exact_explanations(A, y, k):
    """On noise-free data: the smallest sets (size <= k) whose removal leaves an exact fit."""
    tol = 1e-12 * max(1.0, float(y @ y))  # absolute floor, so an exactly-zero SSR matches
    for size in range(k + 1):
        exact = [S for ssr, S in rank_removals(A, y, size) if ssr <= tol]
        if exact:
            return exact
    return []


# Case 1: straight line, two clustered high-leverage outliers.
x = np.r_[np.arange(1, 11, dtype=float), 25.0, 26.0]
A = np.c_[np.ones_like(x), x]
truth = (10, 11)
y_clean = A @ np.array([2.0, 0.5])
y_clean[list(truth)] -= 15.0
print("case 1:", minimal_exact_explanations(A, y_clean, 2))

# Case 2: one quantity measured five times, another only twice; fault on one of the two.
B = np.zeros((7, 2)); B[:5, 0] = 1; B[5:, 1] = 1
yb = B @ np.array([1.0, 3.0]); yb[5] += 4.0
print("case 2:", minimal_exact_explanations(B, yb, 1))

# Case 3: fault on the only observation that determines the slope.
C = np.c_[np.ones(10), np.r_[np.zeros(9), 10.0]]
yc = C @ np.array([1.0, 0.2]); yc[9] += 5.0
print("case 3:", minimal_exact_explanations(C, yc, 1))

# Noisy check for case 1: is the planted pair still the best-fitting pair?
rng = np.random.default_rng(1)
draws, best, gaps = 20, 0, []
for _ in range(draws):
    rows = rank_removals(A, y_clean + rng.standard_normal(len(x)), len(truth))
    best += rows[0][1] == truth
    gaps.append(rows[1][0] - rows[0][0])
print(f"case 1 with noise: truth best in {best}/{draws}, median SSR gap {np.median(gaps):.1f}")
```

Output:

```text
case 1: [(10, 11)]
case 2: [(5,), (6,)]
case 3: [()]
case 1 with noise: truth best in 20/20, median SSR gap 17.4
```

| Case | Result | What it means for the demo |
|---|---|---|
| 1 | only the planted pair | identifiable: a method that misses it has failed |
| 2 | either copy of the twice-measured quantity | ambiguous: no method can say which copy is wrong |
| 3 | the empty set | invisible: the fault leaves no residual, so no method can see it |

For case 1, an iterative test on the largest normalised residual (known
sigma, Bonferroni 5%) found both outliers in only 3 of the same 20 draws, so
case 1 is genuine masking.

## Notes

- Weights don't change the noise-free check, because an exact fit is exact
  under any positive weights. Pass them for the noisy check.
- Removals that leave no redundancy (`n - |S| <= u`) or a rank-deficient
  design are skipped, because they fit exactly whatever the data are.
- The tolerance has an absolute floor, because a purely relative tolerance
  never matches a residual that is exactly zero.
- Cost is C(n, k) least-squares fits: about 4,000 for n = 30, k = 3. That is
  fine for teaching-sized examples.
