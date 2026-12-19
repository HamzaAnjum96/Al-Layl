"""Rebuild the three prop landings with python3 -m tools.prop_foley.

All sources are damped modes and seeded noise. Trigger on contact with the
surface. The brief metal rattle and the wet page folds are part of each take.
"""
import numpy as np

from tools.score import add, blank, echo, hiss, impact, rand, ring


def case():
    x = blank(.61)
    # The folded rim flexes under the latch. The second edge settles on the
    # first zero crossing of the case bounce in Tokyo's person.gd.
    for n, weight in enumerate((1., .39, .095)):
        at = n * np.pi / 22
        add(x, at, hiss(180, 1210, .022, .00055), .52 * weight)
        add(x, at, hiss(1550, 6100, .005, .00023), .23 * weight)
        for hz, level, decay in [(172, 1., .043), (281, .69, .031),
                                 (459, .62, .022), (794, .34, .018)]:
            add(x, at, ring(hz * 1.24, decay, hz, .004), level * weight)

        # Alternating spring and clasp, each successive strike weaker.
        for dt, force in [(.011, 1.), (.029, .68), (.041, .36), (.048, .19)]:
            level = force * weight
            tap = at + dt + rand(-.001, .001)
            add(x, tap, hiss(910, 6650, .004, .00027), .33 * level)
            add(x, tap, ring(1337, .018), .48 * level)
            add(x, tap, ring(2462, .011), .36 * level)
            add(x, tap, ring(3911, .016), .21 * level)

    add(x, .007, hiss(374, 2360, .077, .013), .16)
    impact("prop_case", echo(x, .18, .64), -13.5, -29., delay=0.)


def news():
    x = blank(.43)
    # The damp folded spine hits first, squeezing out the pocket of air.
    add(x, 0., hiss(170, 862, .031, .0016), .54)
    add(x, .002, hiss(535, 2660, .019), .48)
    # The outer pages fan out unevenly. Short, closely spaced creases
    # get darker as each sheet sticks to the wet pavement.
    for at, level, high in [(0., 1., 8200), (.047, .76, 6100), (.126, .45, 4350)]:
        add(x, at, hiss(990, high, .022, .006), .43 * level)
        for _ in range(23):
            dt = rand(0., .063)
            tick = hiss(rand(530, 1760), high, rand(.0006, .0024), .00015)
            add(x, at + dt, tick, level * rand(.12, .67) * (1. - dt / .075), rand(-.23, .23))
    # Tiny water flicks, under the edge of the rustle.
    for at, hz in [(.025, 890), (.055, 1327), (.118, 937), (.157, 1680)]:
        add(x, at, ring(hz, .009, hz * 1.55, .006), .25)
    impact("prop_news", echo(x, .13, .52), -16., -32., delay=0.)


def tea():
    x = blank(.42)
    # Short timber knock under a split ceramic resonance. The fingers
    # still touch the cup, damping it as the lip of the foot seats flat.
    for at, weight in [(0., 1.), (.016, .43)]:
        add(x, at, hiss(220, 1150, .012, .0006), .48 * weight)
        add(x, at, hiss(1330, 7070, .003, .00016), .43 * weight)
        add(x, at, ring(356, .022, 246, .004), .95 * weight)
        add(x, at, ring(618, .016), .42 * weight)
        for hz, level, decay in [(1517, .42, .041), (1536, .27, .038),
                                 (2914, .26, .027), (4781, .11, .014)]:
            add(x, at, ring(hz, decay), level * weight)
    add(x, .019, hiss(560, 2640, .024, .013), .092)
    impact("prop_tea", echo(x, .16, .43), -16., -32., delay=0.)


if __name__ == "__main__":
    case()
    news()
    tea()
