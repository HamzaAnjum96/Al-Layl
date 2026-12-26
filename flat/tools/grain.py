"""Makes art/grain.png, the painted paper: red holds fine fibre and tooth,
green holds the soft blotches a wide brush leaves. Both wrap without a seam.

The strength of each size of mark follows measurements of gouache on rough
paper: little at the pixel, most between 10 and 80 pixels across.
"""
import numpy as np
from PIL import Image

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


def fibres(count, long, wide, field, spread):
    """Short straight strokes, each a soft dash of light or shade."""
    out = np.zeros((N, N))
    x = rng.uniform(0, N, count)
    y = rng.uniform(0, N, count)
    a = field[y.astype(int) % N, x.astype(int) % N] + rng.normal(0, spread, count)
    length = rng.uniform(*long, count)
    width = rng.uniform(*wide, count)
    ink = rng.choice([-1., 1.], count) * rng.uniform(.4, 1., count)
    curl = rng.normal(0, .035, count)
    for i in range(count):
        reach = int(length[i] * .5 + 4)
        ox, oy = int(x[i]), int(y[i])
        yy, xx = np.mgrid[-reach:reach + 1, -reach:reach + 1]
        dx, dy = xx - (x[i] - ox), yy - (y[i] - oy)
        c, s = np.cos(a[i]), np.sin(a[i])
        u, v = dx * c + dy * s, dy * c - dx * s
        v = v - curl[i] * u * u * .5
        g = np.exp(-(v / width[i]) ** 2) * np.clip((length[i] * .5 - np.abs(u)) / 2.5 + .5, 0, 1)
        out[np.ix_((oy + yy[:, 0]) % N, (ox + xx[0]) % N)] += g * ink[i]
    return out / out.std()


turn = band(220, 420) * .5 + .6
tooth = fibres(52000, (5., 17.), (.65, 1.35), turn, .75) * .82 + band(2., 3.2) * .30 + band(4., 9.) * .50
tooth /= tooth.std()
blot = band(9, 16, lean=(.94, .34, 1.7)) * .50 + band(16, 32, lean=(.8, .6, 1.6)) * .80 + band(32, 90) * .95 + band(110, 330) * .75
blot /= blot.std()
# A soft knee: no stray dots.
soft = lambda v: np.tanh(v * .5) / .5
out = np.stack([
    np.clip(128 + soft(tooth) * 42, 0, 255), np.clip(128 + soft(blot) * 42, 0, 255), np.full((N, N), 128.)
], -1).astype(np.uint8)
Image.fromarray(out, "RGB").save("art/grain.png", optimize=True)
print("tooth %.1f blot %.1f" % (out[..., 0].std(), out[..., 1].std()))
