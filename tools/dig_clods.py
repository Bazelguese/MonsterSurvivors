"""Le zolle che la talpa solleva quando segue il domatore mezza sepolta (passo SK6 degli scheletri):
quattro sagome di terra in pixel art, in grigio, che il gioco colora e muove (DigClods).
Uso: python3 tools/dig_clods.py  (scrive art/rig/clods.png, poi si importa)"""

from pathlib import Path

import numpy as np
from PIL import Image

SIDE = 32            # pixel di una zolla; il foglio li raddoppia, come i disegni dei mostri
KINDS = 4
INK, TONES = 0.10, (0.52, 0.74, 1.0)


def clod(rng):
    """Una zolla spigolosa: scura sotto, chiara in alto a sinistra, col suo contorno."""
    y, x = np.mgrid[0:SIDE, 0:SIDE] + 0.5
    x, y = x - SIDE / 2, y - SIDE * 0.56
    corners = rng.integers(6, 9)
    angles = np.sort((np.arange(corners) + rng.uniform(-0.3, 0.3, corners)) / corners * 2 * np.pi)
    # Ogni spigolo taglia via quello che sta oltre: ne esce un sasso di terra, mai un cerchio.
    far = np.max([(x * np.cos(a) + y * np.sin(a) * 1.15) / r for a, r in zip(angles, rng.uniform(9.5, 13.0, corners))], 0)
    solid = far < 1.0
    ink = solid & ~(far < 0.80)
    light = -0.55 * x - 0.85 * y + 3.0 * np.sin(x * 0.9 + rng.uniform(0, 6)) * np.sin(y * 0.8)
    tone = np.where(light > 5.0, TONES[2], np.where(light > -4.0, TONES[1], TONES[0]))
    # Qualche sassolino chiaro e qualche crepa.
    for _ in range(3):
        px, py = rng.uniform(-6, 6, 2)
        tone[(np.abs(x - px) < 1.3) & (np.abs(y - py) < 1.0)] = rng.choice([TONES[2] * 1.0, TONES[0] * 0.8])
    out = np.zeros((SIDE, SIDE, 4))
    out[..., :3] = np.where(ink, INK, tone)[..., None]
    out[..., 3] = solid
    return out


def main():
    rng = np.random.default_rng(5)
    sheet = np.concatenate([clod(rng) for _ in range(KINDS)], 1).repeat(2, 0).repeat(2, 1)
    target = Path(__file__).resolve().parent.parent / "art/rig/clods.png"
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8)).save(target)
    print(target)


if __name__ == "__main__":
    main()
