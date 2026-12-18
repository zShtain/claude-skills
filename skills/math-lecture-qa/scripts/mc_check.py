"""Check a distributional claim by simulation on several independent seeds.

    import sys; sys.path.insert(0, "<path to this skill>/scripts")
    from mc_check import mc_check
    mc_check(draw, stats.f(2, 7), alpha=0.05)

draw(rng, n) returns n simulated values of the statistic, built on a generic
instance (random design, non-identity weights), not the worked example.
dist is the claimed distribution as a frozen scipy.stats object.
alpha is the slide's own significance level; tail is the side the slide's
test rejects on ("upper", "lower" or "two").

One goodness-of-fit p-value is itself a random draw (under a true claim it is
uniform), so the check refuses fewer than three seeds and reports the
rejection rate at alpha next to each p-value.
"""
import numpy as np
from scipy import stats


def mc_check(draw, dist, alpha=0.05, n=40_000, seeds=(1, 2, 3), tail="upper"):
    if len(set(seeds)) < 3:
        raise ValueError("use at least three distinct seeds")
    se = (alpha * (1 - alpha) / n) ** 0.5
    rows = []
    for seed in seeds:
        x = np.asarray(draw(np.random.default_rng(seed), n), dtype=float)
        p = stats.kstest(x, dist.cdf).pvalue
        if tail == "upper":
            rate = np.mean(x > dist.ppf(1 - alpha))
        elif tail == "lower":
            rate = np.mean(x < dist.ppf(alpha))
        elif tail == "two":
            rate = np.mean((x < dist.ppf(alpha / 2)) | (x > dist.ppf(1 - alpha / 2)))
        else:
            raise ValueError("tail must be 'upper', 'lower' or 'two'")
        rows.append((seed, p, rate))
        print(f"seed {seed}: KS p = {p:.3f}   rejection rate at alpha={alpha}: "
              f"{rate:.4f}  ({(rate - alpha) / se:+.1f} SE)")
    rate_ok = all(abs(r - alpha) <= 4 * se for _, _, r in rows)
    p_ok = sum(p < 0.01 for _, p, _ in rows) <= 1
    verdict = "consistent with the claim" if rate_ok and p_ok else "SUSPECT: inspect before changing the slide"
    print(f"verdict: {verdict} (rates within 4 SE of alpha: {rate_ok}; "
          f"at most one seed with p < 0.01: {p_ok})")
    return {"rows": rows, "rate_ok": rate_ok, "p_ok": p_ok}


def supported(est, se, k=2):
    """The digits a simulated estimate supports: est rounded at the finest
    decimal place where est - k*se and est + k*se round to the same value.
    Returns (string, places); places < 0 means rounding to tens, hundreds...
    If not even the estimate's leading digit is supported, returns
    ('est ± se', None): quote the value with its error, not a rounded figure.

        supported(24.658, 0.010)   -> ('25', 0)      not '24.7'
        supported(0.6611, 0.0018)  -> ('0.66', 2)
        supported(4.06, 0.279)     -> ('4.1 ± 0.3', None)
    """
    import math
    from decimal import ROUND_HALF_UP, Decimal

    def rnd(x, d):
        return Decimal(repr(float(x))).quantize(Decimal(1).scaleb(-d), rounding=ROUND_HALF_UP)

    d = max(d for d in range(-12, 13) if rnd(est - k * se, d) == rnd(est + k * se, d))
    if est != 0 and se > 0 and d < -math.floor(math.log10(abs(est))):
        p = max(0, -math.floor(math.log10(se)))
        return f"{rnd(est, p)} ± {rnd(se, p)}", None
    return (str(rnd(est, d)) if d >= 0 else str(int(rnd(est, d)))), d
