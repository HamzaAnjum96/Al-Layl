"""Makes art/grain.png, the painted paper.
Red is the sheet: fine strands lying side by side in whorls, a few of them
paler than the rest, leaning to the two diagonals.
Green is the drift of tone that a loaded brush leaves, from finger marks to
broad washes. Both wrap without a seam.
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

N = 1024
f = np.fft.fftfreq(N) * N
fx, fy = np.meshgrid(f, f)
r = np.hypot(fx, fy)
yy, xx = np.mgrid[0:N, 0:N].astype(float)

# How strong the sheet is at each size of mark, in pixels across a wave.
WAVE = [230, 185, 149, 120, 97, 78, 63, 50, 41, 33, 26, 21, 17, 13.8, 11, 8.9, 7.2, 5.8, 4.7, 3.75, 3.0, 2.4, 1.96, 1.58]
MUCH = [14, 17, 17, 19, 19, 23, 28, 34, 39, 45, 55, 67, 76, 81, 84, 84, 80, 72, 62, 50, 38, 25, 16, 12]


def strands(rng, reach, low, high):
    """Combed paper: noise smeared along a field of directions that turns every
    few strands, and keeps nearer to the two diagonals than to the level."""
    across, along = band(rng, low, high), band(rng, low, high)
    turn = .5 * np.arctan2(along * 1.9 - .55, across)
    dx, dy = np.cos(turn), np.sin(turn)
    fuzz = gaussian_filter(rng.standard_normal((N, N)), .7, mode="wrap")
    out = fuzz.copy()
    look = lambda a, y, x: map_coordinates(a, [y, x], order=1, mode="grid-wrap")
    for way in (1., -1.):
        x, y = xx.copy(), yy.copy()
        ax, ay = dx * way, dy * way
        for n in range(1, reach + 1):
            x += ax
            y += ay
            out += look(fuzz, y, x) * (1. - .8 * (n / reach) ** 2)
            # The field has no front or back, so keep going the way we came.
            bx, by = look(dx, y, x), look(dy, y, x)
            back = np.sign(bx * ax + by * ay + 1e-9)
            long = np.hypot(bx, by) + 1e-6
            ax, ay = bx * back / long, by * back / long
    return out / out.std()


def graded(a):
    """The same marks, brought to the strengths above."""
    F = np.fft.fft2(a)
    rough = np.abs(F) / N
    edges = np.geomspace(4, 724, 25)
    have = np.array([np.sqrt((rough[(r >= lo) & (r < hi)] ** 2).mean()) for lo, hi in zip(edges[:-1], edges[1:])])
    gain = np.exp(np.interp(np.log(np.maximum(r, 1e-6)), np.log(N / np.array(WAVE)), np.log(np.array(MUCH) / have)))
    gain[0, 0] = 0
    return np.fft.ifft2(F * gain).real


def band(rng, low, high, soft=.30):
    """Seamless noise between two wavelengths, in pixels."""
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    d = np.log(np.maximum(r, 1e-6) / (N / np.sqrt(low * high)))
    half = .5 * np.log(high / low)
    gain = np.exp(-np.maximum(0, np.abs(d) - half) ** 2 / (2 * soft ** 2)) / np.maximum(r, 1.)
    gain[0, 0] = 0
    out = np.fft.ifft2(spec * gain).real
    return out / out.std()


rng = np.random.default_rng(1001)
sheet = strands(rng, 3, 12, 30) + strands(rng, 2, 8, 18) * .9
# A few strands lie on top and catch the light.
sheet += np.clip(sheet - 1.2, 0, None) * .7
sheet += gaussian_filter(rng.standard_normal((N, N)), .5, mode="wrap") * 1.0
sheet = graded(sheet)
sheet /= sheet.std()

rng = np.random.default_rng(1002)
blot = band(rng, 5, 11) * .55 + band(rng, 11, 24) * 1.05 + band(rng, 24, 55) * 1.15 + band(rng, 55, 140) * .9 + band(rng, 160, 400) * .85
blot /= blot.std()
# A soft knee: no stray dots.
soft = lambda v, k: np.tanh(v * k) / k
out = np.stack([
    np.clip(128 + np.where(sheet > 0, soft(sheet, .16), soft(sheet, .30)) * 40, 0, 255), np.clip(128 + soft(blot, .5) * 42, 0, 255), np.full((N, N), 128.)
], -1).astype(np.uint8)
Image.fromarray(out, "RGB").save("art/grain.png", optimize=True)
print("sheet %.1f blot %.1f skew %.2f" % (out[..., 0].std(), out[..., 1].std(), ((out[..., 0] - 128.) ** 3).mean() / out[..., 0].std() ** 3))
