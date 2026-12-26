"""Makes art/grain.png, the painted paper. Red is the paper itself: a crinkled
sheet lit from the top left, so every fine ridge has a light and a dark side.
Green is the slow drift of tone a wide brush leaves. Both wrap without a seam.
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


def ridges(low, high, bend, sharp):
    """Thin crooked creases: where bent noise crosses nought."""
    n = band(low, high, .22)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    dx, dy = band(18, 34) * bend, band(18, 34) * bend
    n = map_coordinates(n, [yy + dy, xx + dx], order=1, mode="grid-wrap")
    return np.exp(-np.abs(n) * sharp)


height = ridges(11, 18, 3.4, 3.2) * 1.0 + ridges(7, 11, 2.2, 2.6) * .55 + ridges(20, 34, 5., 4.) * .7
height = gaussian_filter(height, .75, mode="wrap")
# Light from the top left.
gy, gx = np.gradient(height)
tooth = -(gx * .8 + gy * .6)
tooth = tooth / tooth.std() + band(2., 3.4) * .22 + (height - height.mean()) / height.std() * .28
tooth /= tooth.std()
blot = band(170, 420) * 1. + band(60, 130) * .42 + band(26, 50) * .16
blot /= blot.std()
# A soft knee: no stray dots.
soft = lambda v: np.tanh(v * .5) / .5
out = np.stack([
    np.clip(128 + soft(tooth) * 42, 0, 255), np.clip(128 + soft(blot) * 42, 0, 255), np.full((N, N), 128.)
], -1).astype(np.uint8)
Image.fromarray(out, "RGB").save("art/grain.png", optimize=True)
print("tooth %.1f blot %.1f" % (out[..., 0].std(), out[..., 1].std()))
