"""Rebuild the three mechanical Tokyo cues with python3 -m tools.tokyo_street."""
import numpy as np
from tools.score import RATE, TAU, add, blank, clock, echo, impact, noise, rand, ring


def horn():
    # Twin diaphragm horns. Partial pressure at the leading edge bends
    # both reeds. Leave an audible gap on the off-beat of each indicator.
    x = blank(2.68)
    for start in (.13, .93, 1.73):
        t = clock(.405)
        env = np.interp(t, [0, .038, .21, .27, .39], [0, .9, .86, .2, 0])
        for f in (413, 491):
            freq = f * (1 - .048 * np.exp(-t / .009) - .016 * t)
            p = TAU * np.cumsum(freq) / RATE
            reed = np.sin(p) + .34 * np.sin(2 * p) + .18 * np.sin(3 * p)
            add(x, start, reed * env, .5, .09 if f > 450 else -.09)
        add(x, start, ring(327, .082, 181), .21)
    impact("tokyo_taxi", echo(x, .38, 1.36), -13, -28)


def pipe():
    x = blank(3.24)
    t = clock(3.24)
    pressure = np.interp(t, [0, .069, .55, 1.5, 2., 3.1], [0, 1, .71, .36, .19, 0])
    w = TAU * np.cumsum(460 + 155 * pressure + 7 * np.sin(20*t)) / RATE
    add(x, 0, (noise(t, 490, 3760) + .28 * np.sin(w)) * pressure, .49)
    add(x, .062, noise(t, 2100, 8200) * pressure, .24)
    add(x, .01, ring(857, .072, 701), .61)
    impact("tokyo_vent", echo(x, .24, .94), -13, -29)


def broth():
    x = blank(1.67)
    t = clock(1.67)
    add(x, .02, ring(367, .15, 291), .55)
    add(x, .09, ring(755, .16, 633), .41)
    add(x, .09, noise(t, 800, 7600) * t * np.exp(-4.65 * t), 1.85)
    for at in rand(.07, 1.36, 219):
        freq = rand(430, 2740)
        add(x, at, ring(freq, .007, 1.83 * freq, .018), .29 * (1 - at / 1.4), rand(-.28, .28))
    impact("tokyo_broth", echo(x, .26, .78), -12, -28)


if __name__ == "__main__":
    horn()
    pipe()
    broth()
