"""Rebuild the mechanical Tokyo cues with python3 -m tools.tokyo_street.

Pass cue names to rebuild only those, for example
python3 -m tools.tokyo_street crows chimes thunder jet tink pop.
"""
import sys
import numpy as np
from scipy import signal
from tools.score import RATE, TAU, add, blank, clock, echo, impact, noise, rand, ring, save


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


def cavity(source, centre, width):
    """A moving resonance, with its bandwidth in Hz."""
    r = np.exp(-np.pi * width / RATE)
    a = 2 * r * np.cos(TAU * centre / RATE)
    out = np.zeros_like(source)
    for i in range(2, len(source)):
        out[i] = source[i] - source[i-2] + a[i]*out[i-1] - r*r*out[i-2]
    return out * (1-r)


def caw(length, tone, rasp):
    """One hoarse call. The beak snaps open on a bright vowel and closes low."""
    t = clock(length)
    u = t / length
    level = np.interp(u, [0, .05, .13, .6, .84, 1], [0, .66, 1, .88, .31, 0])
    f = tone * np.interp(u, [0, .1, .32, .72, 1], [.76, 1.04, 1, .92, .7])
    f *= 1 + .055*noise(t, 30, 140) + .035*noise(t, 140, 420)
    phase = TAU * np.cumsum(f) / RATE
    # Alternate pulses differ in strength, which adds the rough undertone.
    pulses = np.maximum(0., np.cos(phase))**3 - .24
    pulses *= 1 + rasp*np.cos(.5*phase) + .18*noise(t, 60, 260)
    source = level * (pulses + (.3 + .22*rasp)*noise(t, 640, 6100))
    jaw = np.interp(u, [0, .14, .5, .84, 1], [.25, 1, .88, .46, .15])
    voice = (cavity(source, 880 + 430*jaw, 290)
             + .82*cavity(source, 1640 + 390*jaw, 410)
             + .44*cavity(source, 2720 + 310*jaw, 620))
    # No chest in a crow's call: clear the rumble left by the uneven pulses.
    low = signal.butter(2, 420, btype="highpass", fs=RATE, output="sos")
    return signal.sosfilt(low, np.tanh(voice * 3.3))


def wings(scene, start, strength, pan, period, beats=7):
    """Heavier, slower strokes than the pigeons, with a long glide after."""
    at = start
    for i in range(beats):
        stroke = period * rand(.95, 1.06) * (1 + .035*i)
        force = strength * rand(.9, 1.06) * np.exp(-.048*i*i)
        t = clock(stroke)
        u = t / stroke
        down = np.exp(-((u-.3)/.2)**2)
        lift = np.exp(-((u-.8)/.15)**2)
        air = noise(t, 66, 290) + .5*noise(t, 380, 1260)
        vanes = noise(t, 1180, 4700)
        wing = down*(air + .24*vanes) + (.44*down + .7*lift)*.42*vanes
        wing *= np.minimum(1., t/.011) * np.minimum(1., (stroke-t)/.022)
        add(scene, at, wing, force, pan)
        at += stroke
        pan += .028


def crows():
    scene = blank(2.7)
    wings(scene, 0., .72, -.22, .158)
    wings(scene, .085, .46, .2, .173)
    wings(scene, .19, .33, -.48, .149)
    calls = [(.15, .33, 612, .48, 1., -.24), (.47, .37, 545, .66, .74, .32),
             (.6, .3, 598, .55, .82, -.3), (1.12, .34, 520, .7, .5, .41)]
    for at, length, tone, rasp, gain, pan in calls:
        voice = caw(length, tone, rasp)
        add(scene, at, voice, gain, pan)
        # A dull return from the wet facades on the far side of the tracks.
        dull = signal.sosfilt(signal.butter(2, 1500, fs=RATE, output="sos"), voice)
        add(scene, at + .047, dull, .31*gain, -pan)
    field = echo(scene, .22, 1.1)
    field = signal.sosfilt(signal.butter(2, 6900, fs=RATE, output="sos"), field, axis=0)
    save("tokyo_crows", field, -15.5, -33.)


def bell(freq, length):
    """A soft struck bar: two inharmonic partials die before the fundamental."""
    t = clock(length)
    tone = (np.sin(TAU*freq*t) + .42*np.sin(TAU*2.76*freq*t)*np.exp(-t/.21)
            + .17*np.sin(TAU*5.4*freq*t)*np.exp(-t/.09))
    return tone * np.exp(-t/.78) * np.minimum(1., t/.004)


def chime(name, notes, beat):
    """An original approach phrase, heard through the platform horns."""
    phrase = blank(len(notes)*beat + 1.9)
    at = 0.
    for i, (semitone, hold) in enumerate(notes):
        freq = 659.26 * 2**(semitone/12)
        add(phrase, at, bell(freq, 1.6), .62 + .1*(i % 2), .08)
        at += hold * beat
    horn = signal.sosfilt(signal.butter(2, (360, 4300), btype="bandpass", fs=RATE,
                                        output="sos"), phrase, axis=0)
    horn = np.tanh(1.7*horn / np.abs(horn).max())
    save(name, echo(horn, .42, 1.5), -19., -36.)


def chimes():
    # Inbound and outbound platforms each have their own phrase.
    chime("tokyo_chime_a", [(-5, 1), (0, 1), (4, 1), (7, 2), (5, 1), (4, 1), (2, 1), (0, 3)], .19)
    chime("tokyo_chime_b", [(0, 1), (2, 1), (7, 1), (4, 2), (9, 1), (7, 1), (4, 1), (7, 3)], .19)


def thunder():
    """Distant thunder over the bay. The crack is lost; the roll remains."""
    x = blank(5.4)
    t = clock(5.4)
    body = np.interp(t, [0, .12, .5, 1.6, 3.2, 5.4], [0, .55, 1, .62, .22, 0])
    add(x, 0, noise(t, 34, 190) * body, 1.)
    add(x, .03, noise(t, 90, 520) * body**2, .42, .1)
    for at in np.sort(rand(.05, 2.7, 9)):
        burst = noise(clock(.9), 45, 300) * np.exp(-clock(.9)/rand(.12, .32))
        add(x, at, burst, rand(.4, .9), rand(-.4, .4))
    roll = signal.sosfilt(signal.butter(3, 620, fs=RATE, output="sos"), x, axis=0)
    save("tokyo_thunder", echo(roll, .3, 2.2), -17., -33.)


def jet():
    """A distant pair of turbofans. The game supplies the flyby envelope."""
    # Independent seed so rebuilding other street effects first makes no
    # difference to the loop or the phase offset of the second service.
    rng = np.random.default_rng(4219)
    t = clock(13.5)

    def band(low, high):
        filt = signal.butter(3, (low, high), btype="bandpass", fs=RATE, output="sos")
        wave = signal.sosfilt(filt, rng.normal(size=len(t)))
        return wave / wave.std()

    scene = blank(13.5)
    # Airflow carries the low rumble. A narrow band of fan noise and two
    # slightly detuned shaft harmonics keep it audible on small speakers.
    add(scene, 0, band(70, 182) * (1 + .11 * np.sin(t * 2.18)), .62)
    for shaft, pan in ((86.2, -.23), (87.6, .23)):
        wander = .009 * np.sin(1.43*t + shaft) + .004 * band(1, 5)
        phase = TAU * np.cumsum(shaft * (1 + wander)) / RATE
        fan = .19 * np.sin(3*phase) + .10 * np.sin(5*phase)
        core = band(157, 410) + .46 * band(405, 660) + fan
        add(scene, 0, core * (.85 + .12 * band(2, 9)), .47, pan)
    # Dull, oblique returns from the far shore. Low-pass before closing
    # the loop to leave the platform horns above the engine noise.
    add(scene, .163, scene[:, ::-1].copy(), .18)
    soft = signal.sosfilt(signal.butter(5, 685, fs=RATE, output="sos"), scene, axis=0)
    save("tokyo_jet", soft, -19., -36., wrap=1.5)


def distant(seed):
    """Band-limited noise from its own seed, so building the distant strikes
    never shifts the noise of the other cues."""
    rng = np.random.default_rng(seed)

    def band(t, low, high):
        filt = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
        wave = signal.sosfilt(filt, rng.normal(size=len(t)))
        return wave / wave.std()
    return rng, band


def partial(freq, decay):
    t = clock(decay * 6)
    return np.sin(TAU * freq * t) * np.exp(-t / decay)


def across(x, returns, length):
    """Returns off the towers across the water, then distance and rain take
    the top off."""
    head = x[:round(length * RATE)].mean(axis=1)
    for delay, gain, pan in returns:
        add(x, delay, head, gain, pan)


def tink():
    """A stray round ringing off steel across the bay: a short, high ping,
    quickly damped, with a faint return off the towers."""
    rng, band = distant(7311)
    x = blank(1.5)
    add(x, 0, band(clock(.02), 1800, 7000) * np.exp(-clock(.02) / .004), .5)
    for freq, decay, level in ((1240, .16, .35), (1870, .09, .7), (2940, .06, .45), (4410, .035, .3)):
        add(x, .004, partial(freq * rng.uniform(.99, 1.01), decay), level)
    across(x, ((.21, .22, -.3), (.37, .14, .35), (.58, .08, -.15)), .3)
    soft = signal.sosfilt(signal.butter(4, 3200, fs=RATE, output="sos"), x, axis=0)
    save("tokyo_tink", soft, -24., -44.)


def pop():
    """A stray round breaking glass across the bay: a dull crack and a few
    shards a moment later, with a faint return off the towers."""
    rng, band = distant(5179)
    x = blank(1.4)
    add(x, 0, band(clock(.16), 1100, 4800) * np.exp(-clock(.16) / .03), 1.)
    add(x, .002, band(clock(.1), 300, 1200) * np.exp(-clock(.1) / .02), .45)
    # The pane lets go a beat later and its pieces fall.
    for at in np.sort(rng.uniform(.04, .5, 11)):
        add(x, at, partial(rng.uniform(2200, 4600), rng.uniform(.012, .03)), rng.uniform(.25, .55), rng.uniform(-.3, .3))
    across(x, ((.19, .22, .3), (.34, .13, -.3)), .3)
    soft = signal.sosfilt(signal.butter(4, 3800, fs=RATE, output="sos"), x, axis=0)
    save("tokyo_pop", soft, -20., -38.)


if __name__ == "__main__":
    cues = {"vent": pipe, "broth": broth, "crows": crows, "chimes": chimes, "thunder": thunder,
            "jet": jet, "tink": tink, "pop": pop}
    for key in sys.argv[1:] or ["vent", "broth"]:
        cues[key]()
