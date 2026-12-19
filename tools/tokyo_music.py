"""After the Last Train. Rebuild with python3 -m tools.tokyo_music.

All sounds are synthesized here using the same oscillator, filter and room
helpers as the original score. No samples, external instruments or MIDI files.
"""
import numpy as np
from scipy import signal

from tools.score import RATE, TAU, add, blank, clock, echo, hiss, hit, impact, noise, rand, ring, save

BEAT = .84
# Bass, third through ninth or thirteenth, then the passing bass into the next bar.
# Spread the left and right hands to keep the melody clear on a small speaker.
BARS = [
    (40, (55, 59, 62, 66), 47),  # Em9
    (33, (55, 59, 61, 66), 37),  # A13
    (38, (54, 57, 61, 64), 45),  # Dmaj9
    (43, (54, 57, 59, 62), 42),  # Gmaj9
    (36, (52, 59, 62, 67), 40),  # Cmaj9
    (42, (52, 57, 60, 64), 36),  # F#m7b5
    (35, (51, 57, 60, 64), 39),  # B7b9
    (40, (55, 59, 61, 66), 39),  # Em6/9
    (33, (55, 59, 60, 64), 37),
    (38, (54, 60, 64, 71), 42),
    (43, (54, 59, 62, 69), 35),
    (36, (52, 59, 62, 66), 40),
    (42, (52, 57, 60, 64), 36),
    (35, (51, 57, 60, 67), 39),
    (40, (55, 59, 62, 66), 47),
    (38, (54, 60, 64, 69), 37),
    (36, (52, 55, 59, 62), 43),
    (35, (54, 57, 62, 69), 40),
    (33, (55, 59, 60, 64), 38),
    (43, (54, 57, 59, 62), 42),
    (42, (52, 57, 60, 64), 36),
    (35, (51, 57, 60, 67), 39),
    (40, (55, 59, 62, 66), 42),
    (35, (51, 57, 60, 64), 39),
]

# Beat, MIDI note, length, expressive scoop in semitones. Leave several bars
# to the rhythm section so the room can breathe between phrases.
WIND = [
    (2.6, 59, .32, -.14), (3, 62, .5, 0), (3.62, 64, 1.52, -1.15),
    (5.55, 61, .36, -.18), (6, 59, .81, .1), (7.58, 57, 1.95, -.3),
    (10.6, 54, .58, -.7), (11.55, 57, .34, -.12), (12, 59, 1.62, -.4),
    (16.6, 64, .29, 0), (17, 67, 1.3, -.82), (18.6, 64, .32, .14),
    (19, 62, .76, -.05), (20, 60, 1.25, -.4), (21.56, 57, .6, .13),
    (23.58, 55, .33, -.09), (24, 54, 1.74, -.45), (26, 51, .79, 0),
    (27.62, 52, 2.08, -1.02),
    (35, 60, .33, 0), (35.58, 64, 1.13, -.4), (37, 66, .48, 0),
    (37.62, 69, 1.57, -1.15), (39.53, 66, .34, -.18),
    (40, 62, 1.62, .33), (42.6, 59, .32, -.14), (43, 62, .47, 0),
    (43.62, 64, 1.86, -.6), (46, 67, .34, 0), (46.59, 64, .71, -.16),
    (48, 60, 1.63, .36), (49.65, 57, .32, 0), (50, 54, .71, -.3),
    (51.6, 55, .24, 0), (52, 54, .85, -.3), (53.57, 51, .66, .04),
    (55.58, 52, 2.5, -.55),
    (65.6, 55, .29, -.12), (66, 59, .32, 0), (66.58, 62, .91, -.49),
    (68, 66, 1.57, -.9), (70, 62, .52, .14), (70.62, 59, .37, 0),
    (71.6, 60, 1.02, -.8), (73, 64, .43, 0), (73.62, 67, 1.1, -.6),
    (75, 64, .32, .12), (75.59, 62, 1.83, -.2),
    (80.63, 60, .33, 0), (81, 57, .66, .14), (82, 54, .83, -.38),
    (83.6, 55, .3, 0), (84, 54, 1.15, -.3), (85.56, 51, .64, 0),
    (87.58, 52, 2.44, -.85),
]


def hz(key):
    return 440. * 2 ** ((key - 69) / 12)


def gate(t, attack, release):
    return np.minimum(t / attack, 1.) * np.minimum((t[-1] - t) / release, 1.)


def reed(key, length, scoop):
    t = clock(length * BEAT + .076)
    swell = (1 - np.exp(-t / .4)) * np.sin(TAU * rand(4.6, 5.1) * t)
    cents = (scoop * 100 * np.exp(-t / .061) + 10 * swell
             - 28 * np.exp((t - t[-1]) / .073) + 1.8 * noise(t, 2, 9))
    p = TAU * hz(key) / RATE * np.cumsum(2 ** (cents / 1200))
    air = .065 * noise(t, 480, 1740) + .031 * noise(t, 1710, 6800)
    tone = (np.sin(p) + .43 * np.sin(2*p + .2) + .21 * np.sin(3*p + .8)
            + .1 * np.sin(4*p) + .058 * np.sin(5*p + 1.2) + .03 * np.sin(7*p))
    tone *= (1 + .072 * swell + .024 * noise(t, 3, 32)) * gate(t, .08, .19)
    return (tone + air * (1 + np.exp(-t / .09))) * gate(t, .018, .088)


def piano(key, length, force):
    t = clock(length * BEAT)
    p = TAU * hz(key) * t
    # Detuned tine and tone bar, fast pickup bark, slow tremolo.
    mod = force * (.88 * np.exp(-t * 7) + .27 * np.exp(-t))
    tone = np.sin(p + mod * np.sin(2.007 * p))
    tone += .17 * np.sin(2.003*p) + .29 * np.sin(5.036*p) * np.exp(-t * 8)
    return force * tone * gate(t, .008, .186) * np.exp(-.86*t)


def bass(key, length):
    t = clock(length * BEAT)
    p = TAU * hz(key) * (t + .0011 * (1 - np.exp(-t / .055)))
    body = np.sin(p) + .58 * np.sin(2*p) + .31 * np.sin(3*p) * np.exp(-1.7*t)
    return (body + .17 * noise(t, 193, 1430) * np.exp(-48*t)) * gate(t, .012, .096) * np.exp(-1.24*t)


def record():
    duration = len(BARS) * 4 * BEAT
    keys = blank(duration + 4)
    horn, rhythm = np.zeros_like(keys), np.zeros_like(keys)
    for bar, (root, voicing, walk) in enumerate(BARS):
        start = .05 + bar * 4 * BEAT
        for beat, length, force in [(0, 2.53, .64), (2.59, 1.16, .38)]:
            if beat and bar % 4 in (1, 3):
                continue
            for i, key in enumerate(voicing):
                at = start + beat * BEAT + .011 * i + rand(-.009, .009)
                add(keys, at, piano(key, length if beat or bar % 2 == 0 else 3.85,
                                    force * rand(.82, 1.1)), .46, (i - 1.5) * .17)
        add(rhythm, start, bass(root, 2.53), .91)
        add(rhythm, start + BEAT * (3.05 if bar % 2 else 2.6), bass(walk, .86), .61)
        add(rhythm, start, ring(134, .1, 58, .016), .62)
        for beat in (1, 3):
            at = start + beat * BEAT + rand(.01, .032)
            add(rhythm, at, hiss(900, 7500, .1, .013), rand(.09, .14), -.17)
            add(rhythm, at, ring(202, .06, 151), .089, -.17)
            add(rhythm, at - .41, hiss(810, 4000, .17, .29), .1, -.24)
        for beat in (0, 1, 1.61, 2, 3, 3.61):
            add(rhythm, start + BEAT * beat + rand(-.011, .011),
                hiss(4000, 10900, .068), rand(.04, .094), .34)
    for beat, key, length, scoop in WIND:
        add(horn, .08 + beat * BEAT, reed(key, length, scoop), rand(.38, .53), -.09)
    t = clock(duration + 4)
    keys *= 1. + .12 * np.sin(TAU * 3.31 * t[:, None] + [0, 2.7])
    music = rhythm + echo(keys, .34, 2.1) + echo(horn, .45, 2.79)
    # Fold decays across the loop. Roll off the cabinet at both ends, then
    # add an occasional tick of groove noise almost buried under the rain.
    n = round(duration * RATE)
    music[:4*RATE] += music[n:]
    music = music[:n]
    for at in rand(.1, duration - .22, 160):
        add(music, at, hiss(220, 4700, .003), rand(.005, .031))
    cabinet = signal.butter(2, [54, 5900], btype="bandpass", fs=RATE, output="sos")
    music = signal.sosfilt(cabinet, np.tanh(.81 * music), axis=0)
    save("tokyo_record", music, -15, -30, seamless=True)


def foley():
    # A snag across several grooves, the slowing platter and a final skip.
    x = blank(.99)
    t = clock(.68)
    speed = np.interp(t, [0, .08, .145, .27, .33, .68], [1, 2.34, .17, 1.58, .89, .04])
    p = TAU * 458 / RATE * np.cumsum(speed)
    scrape = np.sin(p + 2.4*np.sin(1.3*p)) + .36 * np.sin(3.17*p)
    add(x, .012, scrape * gate(t, .016, .24) * speed, .39)
    add(x, .012, noise(t, 620, 6200) * gate(t, .009, .36) * speed, .26)
    for at in (0, .023, .043, .064, .133, .207, .289, .48, .574):
        add(x, at, hiss(220, 7400, .006), .84)
        add(x, at, ring(470, .023, 161), .67)
    impact("tokyo_needle", echo(x, .23, 1.24), -11, -26)

    # Two aluminium shells land on the concrete and rock on their rolled lips.
    x = blank(2.08)
    for start, tone, pan in [(.04, 734, -.24), (.22, 868, .31)]:
        for delay, strength in [(0, 1), (.19, .7), (.31, .54), (.38, .38)]:
            hit(x, start + delay, tone, strength, pan, .068, True)
            add(x, start + delay, ring(tone * .37, .06), strength, pan)
        for j in range(22):
            at = start + .44 + .034*j + .001*j*j
            hit(x, at, tone*rand(.88, 1.08), .18 * (1-j/22), pan, .024, True)
    impact("tokyo_soda", echo(x, .28, 1.23), -11, -27)

    x = blank(.49)
    add(x, 0, ring(203, .052, 77), .91)
    add(x, 0, hiss(94, 840, .075), .68)
    add(x, .022, hiss(1140, 5390, .052, .012), .39)
    for at in rand(.014, .217, 46):
        f = rand(501, 2201)
        add(x, at, ring(f, .011, 1.79*f, .014), rand(.039, .17))
    save("tokyo_puddle", echo(x, .17, .61), -21, -37)


if __name__ == "__main__":
    foley()
    record()
