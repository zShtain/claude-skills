"""Round numbers for display with a declared rule, find exact rounding ties,
and check that displayed numbers reproduce each other.

    import sys; sys.path.insert(0, "<path to this skill>/scripts")
    from display_round import fmt, ties, reproduces

    fmt(-9.250000000000002, 1)              -> '-9.3'   (half away from zero)
    ties([14.075, -9.25, 23.3], 1)          -> [1]      (indices on a tie)
    reproduces(lambda a, b: a**2 / b**2, ["3.93", "2.50"], "2.46")
                                            -> (False, '2.47')

Values are first snapped to `places + 6` decimals, which removes binary float
noise from values that come from exact arithmetic on decimal inputs. Pass
`snap=` for very large magnitudes (keep snap below the float's noise level,
about 15 significant digits in total).
"""
from decimal import ROUND_HALF_UP, Decimal

MINUS = "−"  # slides often show U+2212 instead of a hyphen-minus


def to_decimal(x, places, snap=None):
    """Decimal of x after snapping float noise. float(x) accepts numpy scalars,
    whose numpy-2 repr ('np.float64(...)') Decimal cannot parse."""
    snap = places + 6 if snap is None else snap
    return Decimal(f"{float(x):.{snap}f}")


def fmt(x, places, rounding=ROUND_HALF_UP, snap=None):
    """x rounded to `places` decimals with an explicit rule (default: half away
    from zero), as a string. Never returns '-0.0'."""
    d = to_decimal(x, places, snap).quantize(Decimal(1).scaleb(-places), rounding=rounding)
    if d == 0:
        d = abs(d)
    return str(d)


def ties(values, places, snap=None):
    """Indices of values that sit exactly on a rounding tie at `places`."""
    half = Decimal("0.5")
    return [i for i, x in enumerate(values)
            if abs(to_decimal(x, places, snap).scaleb(places) % 1) == half]


def parse_shown(s):
    """A number as displayed ('−9.3', '+14.1', '2.50') -> float."""
    return float(s.strip().replace(MINUS, "-"))


def decimals_shown(s):
    s = s.strip()
    return len(s.split(".")[1]) if "." in s else 0


def reproduces(f, shown_inputs, shown_output, rounding=ROUND_HALF_UP):
    """Recompute f from the displayed inputs, round it to the displayed output's
    precision with the same rule, and compare. Returns (ok, recomputed)."""
    got = fmt(f(*[parse_shown(s) for s in shown_inputs]),
              decimals_shown(shown_output), rounding)
    want = fmt(parse_shown(shown_output), decimals_shown(shown_output), rounding)
    return got == want, got
