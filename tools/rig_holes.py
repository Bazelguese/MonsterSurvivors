"""Cerca i difetti dei pezzi nelle pose in movimento, sui fogli a sfondo verde della scena di prova:
buchi (sfondo chiuso dentro la figura), pezzetti staccati e schegge sottili.
Da fermo non si vedono: per questo il controllo del forno non basta.
Uso: test_rig.tscn -- --who=N --sheet=<cartella> --plain --big, poi python3 tools/rig_holes.py <foglio.png>..."""

import sys

import numpy as np
from PIL import Image

from rig_core import creep, spread

WIDE, HIGH = 900, 720
SPECK = 2            # un pixel o due del foglio non si vedono
SMALL_HOLE = 500     # in pixel del foglio: fra due zampe ci si vede davvero, ed e' piu' grande


def pieces(mask):
    """Le macchie unite di una maschera: (quanti pixel, x, y)."""
    left, out = mask.copy(), []
    while left.any():
        y, x = np.argwhere(left)[0]
        seed = np.zeros_like(left)
        seed[y, x] = True
        size = 0
        while seed.sum() != size:
            size = int(seed.sum())
            seed = creep(seed, left, 12)
        left &= ~seed
        out.append((size, int(np.argwhere(seed)[:, 1].mean()), int(np.argwhere(seed)[:, 0].mean())))
    return out


def look(shot):
    r, g, b = (shot[..., k].astype(int) for k in range(3))
    back = (g > 170) & (r < 90) & (b < 110)
    figure = ~back
    ys, xs = np.nonzero(figure)
    box = (slice(max(ys.min() - 3, 0), ys.max() + 4), slice(max(xs.min() - 3, 0), xs.max() + 4))
    figure = figure[box]
    out = np.zeros_like(figure)
    out[0], out[-1], out[:, 0], out[:, -1] = ~figure[0], ~figure[-1], ~figure[:, 0], ~figure[:, -1]
    size = 0
    while out.sum() != size:
        size = int(out.sum())
        out = creep(out, ~figure, 25)
    holes = [p for p in pieces(~figure & ~out) if p[0] < SMALL_HOLE]
    loose = sorted(pieces(figure))[:-1]
    thin = pieces(figure & ~spread(~spread(~figure, 3.0), 4.2))
    at = (box[1].start, box[0].start)
    return [[(n, int(x + at[0]), int(y + at[1])) for n, x, y in found if n > SPECK] for found in (holes, loose, [p for p in thin if p[0] > 25])]


if __name__ == "__main__":
    total = 0
    for path in sys.argv[1:]:
        sheet = np.array(Image.open(path).convert("RGB"))
        for i in range((sheet.shape[0] // HIGH) * (sheet.shape[1] // WIDE)):
            x, y = i % (sheet.shape[1] // WIDE) * WIDE, i // (sheet.shape[1] // WIDE) * HIGH
            found = look(sheet[y:y + HIGH, x:x + WIDE])
            total += sum(map(len, found))
            if any(found):
                print(path.split("/")[-1], "posa", i, *(f"{name} {spots}" for name, spots in zip(("buchi", "staccati", "schegge"), found) if spots))
    print("Difetti:", total)
