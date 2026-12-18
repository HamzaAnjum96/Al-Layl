"""Original report and location returns. Run python3 tools/shot_sound.py.

Launch any of the three near takes and one environment return together.
All delays live in the rendered audio so frame pacing cannot change the room.
"""

import numpy as np
from scipy import signal

from score import RATE, add, blank, clock, hiss, noise, rand, ring, save


def band(wave, low, high):
    sos = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
    return signal.sosfilt(sos, wave, axis=0)


def unit(wave):
    return wave / np.sqrt(np.sum(wave**2))


def close(tune, brightness, weight):
    """A hard snap, a short column of air and the instrument's lower register."""
    dry = blank(.34)
    # A positive pressure peak and the rarefaction that follows. Keep the
    # first few milliseconds centred so mono speakers get the whole attack.
    t = clock(.008)
    u = t * 2370 * tune
    add(dry, 0, (1 - u) * np.exp(-u) * (1 - np.exp(-11*u)), 12.)
    add(dry, .0001, hiss(1410, 11200, .007, .00014), 2.04 * brightness)
    add(dry, .0005, hiss(515, 5420, .022, .00037), 1.19 * brightness)
    add(dry, .0011, hiss(181, 1900, .041), 1.2)
    add(dry, .0012, hiss(72, 442, .068, .003), .66 * weight)
    add(dry, .0014, ring(414*tune, .034, 89*tune, .008), 1.08 * weight)
    add(dry, .0035, ring(152*tune, .07, 59*tune, .017), .83 * weight)
    # A few very short reflections from the stock and ledge, changing
    # polarity and time slightly between takes.
    core = dry[:, 0].copy()
    for dt, level, pan in [(.003, -.34, -.54), (.008, .28, .49), (.016, .21, -.33)]:
        add(dry, dt * rand(.86, 1.16), core, level, pan)
    add(dry, .005, hiss(1720, 8190, .022), .35, .37)
    add(dry, .019, hiss(520, 2260, .034), .39, -.47)
    # Let the middle of the transient saturate while the edges stay
    # sharp. The rapid retreat gives room for the target material.
    dry = np.tanh(dry * 1.03)
    dry = band(dry, 42, 11500)
    dry *= np.exp(-np.maximum(clock(.34) - .023, 0.) / .036)[:, None]
    return dry


def space(source, duration, low, ceiling, spread, taps):
    """Early distinct returns, then dense, progressively darker reflections."""
    out = blank(duration)
    t = clock(duration)
    # Early echoes are correlated in both ears. Distant reverberation
    # shares a low centre with wider noise above it for headphone depth.
    midst = noise(t, low, 780)
    for c in range(2):
        dust = noise(t, low, ceiling) * np.exp(-t*10/duration)
        air = noise(t, 950, ceiling*1.46) * np.exp(-t*17/duration)
        roll = (.73*midst + .54*noise(t, low, 1050)) * np.exp(-t*6/duration)
        env = np.maximum(0., t - taps[0][0])
        ir = unit((dust + .63*air + roll) * (1 - np.exp(-env/.052))**2)
        out[:, c] = signal.fftconvolve(source, ir)[:len(t)] * spread
    for i, (delay, level, pan) in enumerate(taps):
        bounce = band(source, low, ceiling / (1 + .28*i))
        add(out, delay, bounce, level, pan)
        # Break up each return so it reads as one broad face of stone.
        for _ in range(8):
            add(out, delay + rand(.002, .046), bounce, level * rand(-.23, .23), pan * .73)
    return out


def main():
    takes = [close(1., 1., 1.), close(.922, .87, 1.19), close(1.084, 1.14, .91)]
    source = np.mean(takes, axis=(0, 2))
    for name, take in zip("abc", takes):
        save("report_" + name, take, -4.6, -15.)
    # A single bright wave off water, a gap, then the distant breakwater.
    port = space(source, 1.68, 83, 4160, .49, [
        (.073, .82, -.24), (.235, .54, .42), (.375, -.29, -.56),
        (.64, .13, .35), (.882, .074, -.06),
    ])
    # Drier, closely spaced pairs between low parapets on the rooftops.
    roof = space(source, .92, 192, 5490, .62, [
        (.047, .85, .51), (.074, -.62, -.52), (.144, .51, .3),
        (.192, .26, -.58), (.264, -.16, .37),
    ])
    # Tall alternating facades and a dark, long decay under the train line.
    city = space(source, 1.94, 91, 3370, .94, [
        (.042, .88, -.6), (.118, -.63, .55), (.174, .50, -.41),
        (.239, .39, .56), (.292, -.29, -.22), (.366, .19, .41),
        (.52, .12, -.31), (.73, -.08, .06),
    ])
    # Rain-softened concrete beneath an open span. A thin resonant
    # doublet recurs higher up between the elevated steel beams.
    tokyo = space(source, 1.43, 152, 6540, .73, [
        (.058, .75, -.43), (.089, .62, .42), (.208, -.36, .27),
        (.33, .22, -.59), (.603, .12, .38),
    ])
    for hz in (744, 1139, 1787):
        for delay, level, pan in [(.06, .052, -.44), (.213, .03, .38)]:
            add(tokyo, delay, ring(hz, .09), level, pan)
    save("report_tokyo", tokyo, -14.4, -28.)
    save("report_port", port, -14.5, -28.)
    save("report_roof", roof, -14., -26.)
    save("report_city", city, -13.8, -27.)


if __name__ == "__main__":
    main()
