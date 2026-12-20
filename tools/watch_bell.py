"""Synthesize the bronze practice bell with python3 -m tools.watch_bell."""
import numpy as np
from tools.score import TAU, add, blank, clock, echo, hiss, pitch, save


def bell():
    # Hum, prime, minor third and increasingly inharmonic high modes.
    # The paired modes beat slightly as the bell swings past the striker.
    stage = blank(2.94)
    t = clock(2.85)
    for ratio, gain, decay in [(0.5, .42, 1.06), (1, .93, .72), (1.19, .68, .57),
                              (1.493, .36, .49), (2, .61, .48), (2.762, .58, .28),
                              (4.174, .49, .19), (5.381, .28, .105), (8.59, .16, .07)]:
        for d in [-1., 1.]:
            f = pitch(12) * ratio + .68*d
            attack = np.minimum(1., t/.004)
            wave = np.sin(TAU*f*t + .095*np.sin(10.8*t)) * attack * np.exp(-t/decay)
            add(stage, .005, wave, gain*.65, d*.24)
    add(stage, .002, hiss(560, 5800, .023), .18)
    add(stage, .098, hiss(230, 2200, .013), .06)
    save("watch_bell", echo(stage, .32, 1.75), -8., -23.)


if __name__ == "__main__":
    bell()
