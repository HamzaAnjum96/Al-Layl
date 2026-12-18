"""Synthesize scope and Tokyo audio with python3 tools/scope_sound.py.

The layers contain no recordings. Run in a fresh process for the seeded
oscillators, filtered noise and acoustic reflections from score.py.
"""
import numpy as np

from score import RATE, TAU, add, blank, clock, echo, hiss, noise, rand, save


def chest():
    # A short lower pulse and a brighter closure. The upper resonances
    # keep the rhythm audible even when a small speaker loses the bass.
    out = blank(16.)
    for i in range(18):
        at = .08 + i * (16. / 18) + .035 * np.sin(i * TAU / 6.)
        for delay, hz, width, level in [(0., 83, .048, .9), (.254, 112, .031, .57)]:
            t = clock(.39)
            f = hz * rand(.955, 1.045)
            phase = TAU * f * (.81*t + .017*(1.-np.exp(-t/.042)))
            beat = np.sin(phase) + .37*np.sin(phase*2.11) + .16*np.sin(phase*3.16)
            beat += .16*noise(t, 96, 242)
            beat *= (1.-np.exp(-t/.009))*np.exp(-t/width)
            add(out, at + delay + rand(-.009, .009), beat, level*rand(.88, 1.), -.034)
    for start, length in [(.12, 5.25), (5.46, 4.8), (10.38, 5.59)]:
        for inward in [True, False]:
            t = clock(length * (.335 if inward else .455))
            u = t / t[-1]
            shape = np.sin(np.pi*u)**1.8 * (1.07-.25*u)
            shape *= 1.+.072*noise(t, 3., 9.)
            air = .58*noise(t, 280, 505) + .56*noise(t, 580, 1200)
            if inward:
                air += (1.-u)*noise(t, 1380, 3020) + .13*noise(t, 3420, 5220)
            else:
                air += .29*noise(t, 1260, 2440) + .66*noise(t, 155, 312)
            offset = start if inward else start + length*.467
            add(out, offset, air*shape, .071 if inward else .057, .052 if inward else -.04)
    save("breath", out, -16.5, -33., seamless=True)


def city():
    # Rain has its own player. The low body here is distant road and
    # elevated track resonance with the whine of trains in other blocks.
    t = clock(20.)
    out = blank(20.)
    roll = noise(t, 84., 430.) * (.41+.14*np.sin(.82*t))
    for c in range(2):
        out[:, c] += roll + .15*noise(t, 350, 1110) + .07*noise(t, 1610, 3170)
    for offset, pan in [(2.1, .72), (9.5, -.51), (14.3, .65)]:
        u = clock(rand(3.8, 5.2))
        near = np.sin(u / u[-1] * np.pi)**3
        tyre = .24*noise(u, 152., 464.) + .29*noise(u, 651., 3240.)
        phase = TAU * rand(176., 209.) * (1.061*u-.015*u*u)
        engine = .16*np.sin(phase)+.08*np.sin(phase*2.04)
        lane = pan*np.linspace(-1., 1., len(u))
        x = (tyre+engine)*near
        add(out, offset, np.column_stack([x*(1.-lane), x*(1.+lane)]))
    # A single distant electric brake along the back of the loop.
    u = clock(4.2)
    whine = TAU * (821.*u + 23.*np.sin(.49*u) + .13*np.sin(9.*u))
    brake = .044*np.sin(whine) + .026*np.sin(whine*1.78) + .16*noise(u, 750., 918.)
    add(out, 6.07, brake*np.sin(np.pi*u/u[-1])**3, 1., -.46)
    save("tokyo", out, -15., -30.5, wrap=2.)


def neon():
    # A transformer under a load on 50 Hz mains. Complete periods of
    # the line and ripple meet at the loop point without a phase jump.
    t = clock(8.)
    phase = TAU*100.*t + .047*np.sin(TAU*3.*t/8.)
    load = .8 + .09*np.sin(TAU*5.*t/8.) + .06*np.sin(TAU*17.*t/8.)
    ballast = sum(g*np.sin(phase*k+.37*k) for k, g in
                  [(1, .96), (2, .55), (3, .32), (4, .19), (8, .08), (16, .045)])
    arc = .08*noise(t, 670., 3590.) * (1.-np.cos(phase))
    out = blank(8.)
    add(out, 0., load*ballast + arc*np.minimum(1., 64.*np.sin(np.pi*t/8.)**2), 1., .35)
    save("neon", out, -23., -38., seamless=True)


def warning():
    out = blank(1.45)
    for at, f, gain in [(0., 937., 1.), (.451, 744., .92)]:
        t = clock(.94)
        chime = np.zeros_like(t)
        for ratio, strength, decay in [(1., 1., .189), (1.018, .31, .112), (1.51, .33, .101),
                                        (2.37, .41, .075), (3.84, .16, .051)]:
            chime += strength * np.sin(TAU*f*ratio*t) * np.exp(-t/decay)
        add(out, at, chime*(1.-np.exp(-t/.0021)), gain)
        add(out, at, hiss(650., 4600., .009, .001), .29)
    save("crossing", echo(out, .37, .91), -14., -27.5)


if __name__ == "__main__":
    chest()
    city()
    neon()
    warning()
