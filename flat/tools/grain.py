"""Makes art/grain.png, the painted paper, seen with light falling across it.
Red is the sheet: short curled creases, each a pale line beside a dark one.
Green is the drift of tone that a loaded brush leaves, from finger marks to
broad washes. Both wrap without a seam.
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
rng = np.random.default_rng(1001)
f = np.fft.fftfreq(N) * N
fx, fy = np.meshgrid(f, f)
r = np.hypot(fx, fy)
yy, xx = np.mgrid[0:N, 0:N].astype(float)


def band(low, high, soft=.30):
    """Seamless noise between two wavelengths, in pixels."""
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    d = np.log(np.maximum(r, 1e-6) / (N / np.sqrt(low * high)))
    half = .5 * np.log(high / low)
    gain = np.exp(-np.maximum(0, np.abs(d) - half) ** 2 / (2 * soft ** 2)) / np.maximum(r, 1.)
    gain[0, 0] = 0
    out = np.fft.ifft2(spec * gain).real
    return out / out.std()


def bent(n, by, low, high):
    return map_coordinates(n, [yy + band(low, high) * by, xx + band(low, high) * by], order=1, mode="grid-wrap")


def some(share, low, high, hard=2.4):
    """Leaves only a share of a pattern, in patches."""
    keep = band(low, high, .25)
    return np.clip((keep - np.quantile(keep, 1. - share)) * hard, 0, 1)


def curls(low, high, thin, share):
    """Where bent noise crosses nought: lines that wander and turn back."""
    n = bent(band(low, high, .20), 2.6, low * 1.4, high * 2.)
    gy, gx = np.gradient(n)
    far = np.abs(n) / (np.hypot(gx, gy) + .03)
    return np.exp(-(far / thin) ** 2) * some(share, low * 1.1, high * 1.7)


def folds(cell, thin, share):
    """Paper that has been crushed and smoothed out: straight creases that meet
    in corners."""
    n = int((N / cell) ** 2)
    at = rng.random((n, 2)) * N
    tree = cKDTree(at, boxsize=N)
    far, _ = tree.query(np.stack([yy.ravel() % N, xx.ravel() % N], -1), k=2)
    gap = (far[:, 1] - far[:, 0]).reshape(N, N) * .5
    gap = bent(gap, 1.1, 9, 20)
    return np.exp(-(gap / thin) ** 2) * some(share, cell * .7, cell * 1.6)


high = curls(6.5, 11, .88, .64) + curls(4.8, 7.6, .72, .48) * .72 + folds(14, .80, .55) * .9 + folds(31, .95, .46) * 1.1
high = gaussian_filter(high, .38, mode="wrap")
# The light comes from the top left. A crease catches it on one side only, and
# has worn a little pale along its top.
lit = lambda d: map_coordinates(high, [yy + d, xx + d], order=1, mode="grid-wrap")
sheet = lit(.6) - lit(-.6)
worn = high - gaussian_filter(high, 2.2, mode="wrap")
speck = rng.standard_normal((N, N))
sheet = sheet / sheet.std() + worn / worn.std() * .50 + gaussian_filter(speck, .6, mode="wrap") * .34 + band(3., 5.) * .22
sheet /= sheet.std()
blot = band(6, 12) * .40 + band(12, 26) * .62 + band(26, 60) * .85 + band(60, 150) * 1. + band(170, 420) * 1.05
blot /= blot.std()
# A soft knee: no stray dots.
soft = lambda v: np.tanh(v * .5) / .5
out = np.stack([
    np.clip(128 + soft(sheet) * 48, 0, 255), np.clip(128 + soft(blot) * 42, 0, 255), np.full((N, N), 128.)
], -1).astype(np.uint8)
Image.fromarray(out, "RGB").save("art/grain.png", optimize=True)
print("sheet %.1f blot %.1f" % (out[..., 0].std(), out[..., 1].std()))
