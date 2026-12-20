"""Original Marlowe and Ferry impacts. Rebuild with python3 -m tools.material_hits."""
import numpy as np
from tools.score import RATE, TAU, add, blank, clock, echo, hiss, impact, noise, rand, ring


def radiator():
    """Bent brass fins, boiling coolant and a jet losing pressure."""
    scene = blank(4.68)
    # The grille rings twice as the tube opens, well above the rifle tail.
    for at, hz, gain in [(0., 723, 1.), (.008, 1328, .61), (.036, 2311, .34)]:
        add(scene, at, ring(hz, .107, .89 * hz, .028), gain)
    add(scene, .003, hiss(580, 5200, .023), .7)
    t = clock(4.25)
    pressure = np.interp(t, [0, .04, .18, 1., 2.35, 3.1, 4.25], [0, .72, 1, .54, .27, .11, 0])
    flutter = 1 + .16 * noise(t, 3, 11) + .06 * noise(t, 22, 53)
    air = noise(t, 550, 1730) + .78 * pressure * noise(t, 2400, 6520)
    # A faint, unstable whistle bends down with the steam pressure.
    phase = TAU * np.cumsum(861 + 284 * pressure + 9 * noise(t, 4, 17)) / RATE
    add(scene, .021, pressure * flutter * (air + .26 * np.sin(phase)), .47)
    for at in np.sort(rand(.18, 3., 32)):
        level = rand(.12, .31) * (1 - at / 3.5)
        add(scene, at, hiss(220, 1370, .031), level)
        add(scene, at + .014, ring(545, .019, 278, .012), level * .6)
    for at, hz in [(2.4, 1753), (3.12, 1465), (3.86, 1653)]:
        add(scene, at, ring(hz, .024), .09)
    impact("radiator", echo(scene, .19, .83), -10., -27.)


def wicker():
    """A rim splitting, then a handful of reeds snapping out of the weave."""
    scene = blank(.87)
    add(scene, 0., ring(368, .061, 157, .026), 1.26)
    add(scene, 0., hiss(430, 3110, .035), .89)
    for at in [.024, .061, .074, .111, .152, .164, .227, .293]:
        hz = rand(535, 1440)
        level = rand(.65, 1.) * np.exp(-at * 4.6)
        pan = rand(-.23, .23)
        add(scene, at, ring(hz, .023, hz * .53, .015), level, pan)
        add(scene, at + .002, hiss(1660, 7840, .012, .0004), level * .83, pan)
    impact("wicker", echo(scene, .17, .47), -10., -25.)


def orange():
    """A short, wet pop with a soft rind instead of a second basket break."""
    scene = blank(.67)
    add(scene, 0., ring(448, .043, 92, .012), 1.27)
    add(scene, .002, hiss(185, 910, .024), .68)
    add(scene, .012, hiss(940, 4650, .037), .41)
    for at in np.sort(rand(.02, .19, 14)):
        hz = rand(444, 1390)
        level = rand(.24, .56) * np.exp(-at * 7.)
        add(scene, at, ring(hz, .009, hz * 1.72, .008), level, rand(-.25, .25))
    impact("orange", echo(scene, .11, .4), -11., -26.)


if __name__ == "__main__":
    radiator()
    wicker()
    orange()
