"""Synthesize Al Layl's weather and stage cues. Run python3 tools/foley.py.

No recordings or external samples. The common stereo, delay and Vorbis
helpers in score.py are used so both sets of sounds share a room and pitch.
"""
import numpy as np
from scipy import signal

from score import ROOT, RATE, TAU, add, blank, clock, echo, hiss, noise, pitch, rand, ring, save


def curve(t, points):
    return np.interp(t, *zip(*points))


def rain():
    """Distant moving sheets, stone patter, gutter drips and lighter spray."""
    seconds = 20.5
    x = blank(seconds)
    t = clock(seconds)
    # Independent direct and diffuse fields keep a stable mono fold-down.
    wind = .74 + .18*np.cos(.533*t) + .11*np.sin(1.14*t)
    canopy = noise(t, 135, 785)*wind
    for ch in range(2):
        haze = noise(t, 960, 5200)*(.41+.059*np.sin(.76*t+ch))
        field = noise(t, 414, 1430)*(.55+.073*np.cos(.93*t+ch*.64))
        high = noise(t, 3810, 10370)*(.11+.04*np.sin(1.31*t+ch))
        x[:, ch] = canopy*.59 + wind*(haze+high) + field

    # A cloud of tiny, unevenly spaced drops excites a sloping stone roof.
    # Filtering an impulse train preserves the texture even on phone speakers.
    for ch in range(2):
        strikes = np.zeros_like(t)
        where = np.floor(rand(0, len(t), round(2100*seconds))).astype(int)
        np.add.at(strikes, where, rand(-1, 1, len(where))**3)
        for center, q, gain in [(1230, 3., .13), (2910, 5., .119), (6380, 6., .08)]:
            b, a = signal.iirpeak(center, q, fs=RATE)
            patter = signal.lfilter(b, a, strikes)
            x[:, ch] += patter * (gain/patter.std()) * wind

    for i in range(460):
        pan = rand(-.92, .92)
        at = rand(0, seconds-.044)
        f = rand(738, 2937)
        force = rand(.24, 1.25)
        add(x, at, ring(f, .006, f*1.26, .004), force, pan)
        add(x, at+.001, hiss(720, 6340, .007), force*.8, pan)
        if i%10 == 0:
            # Larger drips strike puddles beneath the eaves.
            freq = rand(342, 830)
            add(x, at, hiss(270, 1220, .019), .97, pan)
            add(x, at+.009, ring(freq, .021, freq*1.71, .019), 1.6, pan)
            add(x, at+.042, ring(freq*1.88, .009, freq*2.22), .45, pan*.81)
    save("rain", echo(x, .091, 1.3), -17., -32., wrap=2.5)


def sole(x, at, freq, force, decay):
    """Heel or forefoot on a hard stone quay."""
    add(x, at, hiss(95, 460, decay, .001), force*.55)
    for factor, gain in [(1., 1.21), (1.65, .42), (2.86, .18), (4.03, .097)]:
        f = freq*factor
        add(x, at, ring(f, decay*1.28/factor, f*.86), gain*force)
    add(x, at, hiss(1050, 7311, .009, .0004), force*.33)


def footsteps():
    for i, (heel, delay) in enumerate([(142, .082), (168, .074), (151, .091)]):
        x = blank(.49)
        add(x, .002, hiss(880, 3390, .018, .009), .16)
        sole(x, .012, heel, 1., .028)
        sole(x, delay, heel*1.69, .55, .024)
        add(x, delay-.011, hiss(471, 3440, .044, .016), .18)
        for j in range(4):
            add(x, delay+rand(.018, .084), ring(rand(745, 1730), .005), .11)
        save("step" if not i else "step"+str(i+1), echo(x, .21, .49), -20., -34.5)


def engine():
    """One pass from a low idle through a shift to a receding engine."""
    duration = 2.1
    x = blank(duration)
    t = clock(duration)
    rpm = curve(t, [(0., 930), (.16, 1410), (.83, 3470), (.96, 3720),
                    (1.08, 2380), (1.23, 2460), (1.9, 3100)])
    # Uneven firing times stop harmonics from sounding like a test oscillator.
    rate = rpm/60.*(1.+.008*np.sin(31.*t)+.004*noise(t, 4, 26))
    phase = TAU*np.cumsum(rate)/RATE
    level = curve(t, [(0.,0.), (.041,.29), (.28,.97), (.69,.78), (.99,.45),
                      (1.06,.23), (1.17,.32), (1.82,.096), (2.06,0.)])
    pulse = np.zeros_like(t)
    for order, amplitude in [(2., .48), (3., .18), (4., 1.), (5., .21),
                             (6., .44), (8., .27), (12., .18), (16., .091)]:
        pulse += amplitude*np.sin(order*phase+rand(0.,TAU))
    pulse *= 1.+.092*np.sin(phase)
    body = np.tanh(.69*pulse) + .32*noise(t, 79, 352) + .15*noise(t, 577, 1220)
    add(x, 0., level*body)
    add(x, .078, hiss(295, 1727, .143, .041), .21)
    add(x, 1.016, ring(123, .047, 69), .32)
    save("engine", echo(x,.19,.92), -17.5, -29.5)


def spill():
    x = blank(1.33)
    add(x, 0., hiss(282, 3860, .133, .006), .32)
    # Each fruit has its own pitch, landing time and shrinking bounce period.
    for _ in range(8):
        at = rand(.02, .31)
        delay = rand(.134, .27)
        strength = rand(.64, 1.26)
        pitch_hz = rand(177, 349)
        pan = rand(-.55, .55)
        for j in range(4):
            add(x, at, ring(pitch_hz, .021, pitch_hz*.59, .011), strength*1.48, pan)
            add(x, at, hiss(230, 1635, .023, .001), strength*.54, pan)
            at += delay
            delay *= .63
            strength *= .59
        add(x, at, hiss(197, 589, .092, .029), .11, pan)
    save("spill", echo(x,.27,.91), -15., -28.)


def cloth():
    """Three quiet swishes and pressure creases of a moving envelope."""
    x = blank(.61)
    for at, force, pan in [(0., .59, -.16), (.081, .92, .04), (.159, .43, .21)]:
        add(x, at, hiss(930, 3670, .039, .019), force, pan)
        add(x, at, hiss(274, 869, .057, .021), force*.53, pan)
        for _ in range(5):
            add(x, at+rand(.014,.037), hiss(1665,7660,.003,.0001), force*.52, pan)
    add(x, .124, ring(527, .022, 235), .81)
    add(x, .141, hiss(453, 1521, .017), .68)
    save("cloth", echo(x,.16,.61), -18., -30.)


def fade():
    """A brushed arpeggio leaves the upper register to the oud."""
    x = blank(1.86)
    for key, delay, gain in [(-12, 0., .9), (-5, .07, .64), (0, .135, .46), (4, .239, .24)]:
        t = clock(1.86-delay)
        freq = pitch(key)
        wave = np.zeros_like(t)
        for harmonic in range(1, 12):
            f = harmonic*freq*(1.+.000015*harmonic**2)
            pluck = np.sin(np.pi*.214*harmonic) / harmonic**1.48
            wave += pluck*np.sin(TAU*f*t)*np.exp(-t*(1.9+.66*harmonic))
        wave *= 1.-np.exp(-t/.005)
        pan = rand(-.24,.24)
        add(x, delay, wave, gain, pan)
        add(x, delay, hiss(319,2590,.019), .029*gain, pan)
    save("fade", echo(x,.42,1.85), -14., -27.5)


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True)
    rain()
    footsteps()
    engine()
    spill()
    cloth()
    fade()
