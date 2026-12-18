"""Build a tileable relief field for the Marlowe in architectural units.

RG are slopes, B combines local occlusion with fired clay colour, and A
contains independent mineral grain. The game samples these as data. No
lighting, perspective, masks or camera position are baked into the map.
Run python3 -m tools.masonry with NumPy, SciPy and Pillow.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HEIGHT, WIDTH = 816, 960
PITCH = 142.0 / 14
LENGTH = 24.0


def smooth(lower, upper, value):
    x = np.clip((value - lower) / (upper - lower), 0, 1)
    return x * x * (3 - 2 * x)


def build():
    rng = np.random.default_rng(96521)

    def grit(sigma):
        data = rng.standard_normal((HEIGHT, WIDTH))
        if sigma:
            data = gaussian_filter(data, sigma, mode="wrap")
        return np.tanh(data / data.std() * 0.72)

    # Frequencies wrap at both edges. A broad tool mark, scuffs in the
    # mortar and individual pores have quite different spatial scales.
    dust, sand, chips, pits = (grit(r) for r in (0, 0.9, 2.2, 5.8))
    strata, kiln = grit((2, 16)), grit(14)
    fy, fx = np.mgrid[:HEIGHT, :WIDTH]
    x = (fx + 0.5) * (10 * LENGTH / WIDTH)
    y = (fy + 0.5) * (20 * PITCH / HEIGHT)
    v = y + 0.14 * sand + 0.15 * strata + 0.17 * pits
    course = np.floor(v / PITCH)
    u = x + np.remainder(course, 2) * LENGTH * 0.5 + 0.68 * np.sin(course * 0.7 * np.pi)
    u += 0.19 * chips + 0.15 * sand + 0.18 * kiln
    row, column = course.astype(int) % 20, np.floor(u / LENGTH).astype(int) % 10
    cell = rng.uniform(-1, 1, (5, 20, 10))[:, row, column]
    # Rounded, chipped arrises cut into the raised brick. Part of every
    # joint is bevel and part is a shadowed, slightly uneven mortar bed.
    dx = np.abs(u % LENGTH - LENGTH * 0.5) - LENGTH * 0.5
    dy = np.abs(v % PITCH - PITCH * 0.5) - PITCH * 0.5
    radius = 0.9 + 0.42 * cell[0]
    corner = np.hypot(np.maximum(dx + radius, 0), np.maximum(dy + radius, 0))
    bevel = radius - corner - np.minimum(np.maximum(dx, dy) + radius, 0)
    bevel -= smooth(0.56, 0.96, chips + 0.4 * sand) * 0.67
    bevel -= smooth(0.58, 0.94, pits + 0.38 * chips) * 0.72
    raised = smooth(0.23, 1.31 + 0.25 * cell[1], bevel)
    mineral = 0.22 * dust + 0.26 * sand + 0.18 * chips + 0.21 * strata + 0.27 * pits
    pores = smooth(0.47, 0.77, mineral)
    height = raised * (0.72 + 0.12 * cell[2] + 0.15 * kiln + 0.09 * strata)
    height += 0.06 * mineral - pores * 0.27 + 0.08 * chips
    height = gaussian_filter(height, 0.78, mode="wrap")
    slope = [(np.roll(height, 1, i) - np.roll(height, -1, i)) * 1.98 for i in (1, 0)]
    scale = 0.52 / np.sqrt(1 + slope[0] ** 2 + slope[1] ** 2)
    value = 0.18 + 0.36 * raised + 0.052 * smooth(1.2, 3, bevel)
    value += raised * (0.135 * cell[3] + 0.041 * cell[4]) - 0.19 * pores
    value += 0.092 * mineral + 0.033 * kiln
    grain = 0.5 + 0.61 * mineral + 0.12 * kiln
    packed = np.stack([0.5 + scale * a for a in slope] + [value, grain], axis=-1)
    return np.rint(np.clip(packed, 0, 1) * 255).astype(np.uint8)


if __name__ == "__main__":
    out = Path(__file__).resolve().parents[1] / "missions/new_york/clay.png"
    Image.fromarray(build()).save(out)
