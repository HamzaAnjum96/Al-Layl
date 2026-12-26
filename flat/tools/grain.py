"""Makes art/grain.png: a seamless sheet of paper fibre and mottle.

Fibres are noise smeared along a slowly turning direction field, so they curl
the way pulp does. Everything wraps, so the sheet tiles without a seam.
"""
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(1001)
f = np.fft.fftfreq(N) * N
fx, fy = np.meshgrid(f, f)
r = np.hypot(fx, fy)


def band(low, high, soft=.35):
    """Seamless noise between two wavelengths, in pixels."""
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    k = np.log(np.maximum(r, 1e-6) / (N / np.sqrt(low * high)))
    half = .5 * np.log(high / low)
    gain = np.exp(-np.maximum(0, np.abs(k) - half) ** 2 / (2 * soft ** 2))
    gain[0, 0] = 0
    out = np.fft.ifft2(spec * gain).real
    return out / out.std()


def take(img, x, y):
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    u, v = x - x0, y - y0
    a, b, c, d = x0 % N, (x0 + 1) % N, y0 % N, (y0 + 1) % N
    return (img[c, a] * (1 - u) + img[c, b] * u) * (1 - v) + (img[d, a] * (1 - u) + img[d, b] * u) * v


angle = band(26, 60) * 1.5 + band(110, 220) * 1.2
seed = band(2.1, 3.6)
yy, xx = np.mgrid[0:N, 0:N].astype(float)
fibre = seed.copy()
for way in (1, -1):
    x, y = xx.copy(), yy.copy()
    for step in range(1, 5):
        a = take(angle, x, y)
        x += np.cos(a) * way * .9
        y += np.sin(a) * way * .9
        fibre += take(seed, x, y) * (1 - step / 5.5)
fibre /= fibre.std()
mottle = band(24, 60) * .55 + band(90, 200) * .65
speck = band(2., 2.6)
grain = fibre * .84 + mottle * .52 + speck * .24
grain /= grain.std()
# A soft knee: no stray bright dots.
grain = np.tanh(grain * .55) / .55
out = np.clip(128 + grain * 34, 0, 255).astype(np.uint8)
Image.fromarray(out, "L").save("art/grain.png", optimize=True)
print("grain: mean %.1f, spread %.1f" % (out.mean(), out.std()))
