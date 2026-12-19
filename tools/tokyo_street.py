"""Rebuild the mechanical Tokyo cues with python3 -m tools.tokyo_street."""
import numpy as np
from tools.score import RATE, TAU, add, blank, clock, echo, impact, noise, rand, ring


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
    pipe()
    broth()
