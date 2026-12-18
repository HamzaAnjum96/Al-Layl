"""Offscreen responses for Al Layl. Rebuild with python3 tools/echoes.py.

The only sources are pressure pulses, filtered noise and the stone reflections
from score.py. Each take comes from the same seeded generator.
"""
import numpy as np
from scipy import signal

from score import RATE, ROOT, TAU, add, blank, clock, echo, hiss, noise, rand, save


def cavity(source, centre, width):
    """Short, moving vocal or feather resonance, with bandwidth in Hz."""
    r = np.exp(-np.pi * width / RATE)
    a = 2 * r * np.cos(TAU * centre / RATE)
    out = np.zeros_like(source)
    # Equal emphasis on the rising and falling edges of each air pulse.
    for i in range(2, len(source)):
        out[i] = source[i] - source[i-2] + a[i]*out[i-1] - r*r*out[i-2]
    return out * (1-r)


def bark(length, tone):
    t = clock(length)
    u = t / length
    # Fold pressure builds abruptly, then collapses into a breathy growl.
    breath = np.interp(u, [0, .035, .081, .16, .31, .49, .73, 1],
                      [0, .12, .67, 1, .84, .6, .11, 0])
    f = tone * np.interp(u, [0, .11, .22, .4, .63, 1], [.45, .93, 1, .79, .51, .39])
    f *= 1 + .043*noise(t, 22, 95) + .032*noise(t, 93, 305)
    phase = TAU * np.cumsum(f) / RATE
    # Unequal successive pulses add a rough lower octave to the throat.
    train = np.maximum(0., np.cos(phase))**4 - .19
    train *= 1 + .51*np.cos(.5*phase) + .22*noise(t, 44, 212)
    air = noise(t, 162, 3290)
    source = breath * (train + (.086 + .172*(1-breath))*air)
    # The jaw opens just after the initial consonant, then rounds the vowel.
    jaw = np.interp(u, [0, .12, .27, .47, .68, 1], [.14, .59, 1, .63, .21, .05])
    voice = (cavity(source, 392 + 487*jaw, 241)
             + .65*cavity(source, 995 + 403*jaw, 366)
             + .36*cavity(source, 2168 + 320*jaw, 490))
    return np.tanh(voice*4.1) + .075*breath*noise(t, 167, 453)


def hounds():
    courtyard = blank(1.5)
    for at, length, tone, gain in [(.006, .256, 413, 1.), (.447, .221, 361, .59)]:
        voice = bark(length, tone)
        add(courtyard, at, voice, gain)
        # A warm return from the opposite wall and one across the water.
        dull = signal.sosfilt(signal.butter(2, 1370, fs=RATE, output="sos"), voice)
        add(courtyard, at+.039, dull, .36*gain, -.57)
        add(courtyard, at+.167, dull, .18*gain, .71)
    field = echo(courtyard, .315, 1.32)
    field = signal.sosfilt(signal.butter(3, 2190, fs=RATE, output="sos"), field, axis=0)
    save("hounds", field, -16., -34.)


def takeoff(scene, start, strength, pan, period):
    """Beats start close together. As the bird glides, the upstroke softens."""
    t = clock(.128)
    at = start
    for i in range(9):
        stroke = period * rand(.94, 1.07) * (1+.027*i)
        force = strength * rand(.88, 1.08) * np.exp(-.036*i*i)
        u = t / stroke
        down = np.exp(-((u-.32)/.188)**2)
        lift = np.exp(-((u-.81)/.14)**2)
        # Air under the wing, then a finer comb of vanes on the way back up.
        air = noise(t, 92, 376) + .59*noise(t, 511, 1487)
        silk = noise(t, 1420, 5690)
        flutter = cavity(silk, rand(1530, 1910) + 750*down, 450)
        wing = down*(air+.27*silk) + (.52*down+.83*lift)*(.36*silk+flutter)
        wing *= np.minimum(1., t/.009) * np.minimum(1., (.128-t)/.022)
        add(scene, at, wing, force, pan)
        for _ in range(4):
            # Primary tips separate in a loose cluster at the turn.
            click = hiss(rand(850, 1770), rand(3140, 5880), rand(.002, .005), .0008)
            add(scene, at + stroke*rand(.39, .62), click, .67*force, pan)
        at += stroke
        pan += .032


def pigeons():
    scene = blank(1.3)
    takeoff(scene, .001, 1., -.15, .103)
    takeoff(scene, .073, .51, .27, .121)
    takeoff(scene, .178, .32, -.47, .092)
    field = signal.sosfilt(signal.butter(2, 6360, fs=RATE, output="sos"), scene, axis=0)
    save("pigeons", echo(field, .12, .66), -15.5, -33.)


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True)
    hounds()
    pigeons()
