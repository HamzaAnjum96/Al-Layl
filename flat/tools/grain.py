"""Makes art/grain.png, the painted paper. Red is the sheet itself: speckle and
short crooked fibres, seen flat on with no light across them. Green is the
drift of tone that a loaded brush leaves, from finger marks to broad washes.
Both wrap without a seam.
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

N = 1024
rng = np.random.default_rng(1001)
f = np.fft.fftfreq(N) * N
fx, fy = np.meshgrid(f, f)
r = np.hypot(fx, fy)


def band(low, high, soft=.30, lean=None):
    """Seamless noise between two wavelengths, in pixels."""
    k = r if lean is None else np.hypot(fx * lean[0] + fy * lean[1], (fy * lean[0] - fx * lean[1]) * lean[2])
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    d = np.log(np.maximum(k, 1e-6) / (N / np.sqrt(low * high)))
    half = .5 * np.log(high / low)
    gain = np.exp(-np.maximum(0, np.abs(d) - half) ** 2 / (2 * soft ** 2)) / np.maximum(k, 1.)
    gain[0, 0] = 0
    out = np.fft.ifft2(spec * gain).real
    return out / out.std()


def fibres(low, high, thin, share):
    """Hairs in the pulp: the lines where bent noise crosses nought, broken up
    so that only a share of each is left."""
    n = band(low, high, .20)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    n = map_coordinates(n, [yy + band(12, 26) * 2.6, xx + band(12, 26) * 2.6], order=1, mode="grid-wrap")
    gy, gx = np.gradient(n)
    line = np.exp(-(np.abs(n) / (np.hypot(gx, gy) + .02) / thin) ** 2)
    keep = band(9, 22, .25)
    return line * np.clip((keep - np.quantile(keep, 1. - share)) * 2.2, 0, 1)


light = fibres(9, 15, .62, .34) + fibres(14, 24, .75, .26) * .9
dark = fibres(10, 17, .60, .20)
speck = rng.standard_normal((N, N))
speck = speck - gaussian_filter(speck, 1.4, mode="wrap")
tooth = speck / speck.std() * .55 + band(2.2, 4.5) * 1.25 + light * 4.2 - dark * 2.2
tooth = (tooth - tooth.mean()) / tooth.std()
blot = band(6, 12) * .55 + band(12, 26) * .70 + band(26, 60) * .85 + band(60, 150) * 1. + band(170, 420) * 1.05
blot /= blot.std()
# A soft knee: no stray dots.
soft = lambda v: np.tanh(v * .5) / .5
out = np.stack([
    np.clip(128 + soft(tooth) * 42, 0, 255), np.clip(128 + soft(blot) * 42, 0, 255), np.full((N, N), 128.)
], -1).astype(np.uint8)
Image.fromarray(out, "RGB").save("art/grain.png", optimize=True)
print("tooth %.1f blot %.1f" % (out[..., 0].std(), out[..., 1].std()))
