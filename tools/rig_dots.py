"""I puntini staccati: pezzetti minuscoli rimasti su un pezzo sbagliato, che da fermi non si vedono e col movimento volano via da soli.
Una ricetta chiama sweep(src, parts) alla fine di build_parts; da riga di comando si elencano quelli rimasti:
python3 -B tools/rig_dots.py corteccino soffileo   (ricetta, pezzo, dove, quanti pixel: 9 = un punto del disegno)."""

import importlib
import sys

import numpy as np

import rig_core as c

SMALL = 60      # quanti pixel, al massimo, e' un puntino


def loose(mask):
    """Le macchie staccate, dalla piu' grande, guardando ogni pixel (rig_core.patches ne guarda uno su nove e salta i puntini)."""
    left, out = mask.copy(), []
    high, wide = mask.shape
    for y, x in np.argwhere(mask):
        if not left[y, x]:
            continue
        left[y, x], todo, spot = False, [(y, x)], []
        while todo:
            b, a = todo.pop()
            spot.append((b, a))
            for q in (b - 1, b, b + 1):
                for p in (a - 1, a, a + 1):
                    if 0 <= q < high and 0 <= p < wide and left[q, p]:
                        left[q, p] = False
                        todo.append((q, p))
        out.append(np.array(spot))
    return sorted(out, key=len, reverse=True)


def sweep(src, parts):
    """Ogni puntino va al pezzo che ha accanto; quello che non tocca nessuno si toglie dal disegno."""
    whole = src[..., 3] > 0.05
    for spot in loose(whole)[1:]:
        if len(spot) <= SMALL:
            src[spot[:, 0], spot[:, 1], 3] = 0.0
    for part in parts:
        if part.real is None or c.hidden(part.name):
            continue
        for spot in loose(part.real[..., 3] > 0.5)[1:]:
            if len(spot) <= SMALL:
                part.real[spot[:, 0], spot[:, 1], 3] = 0.0


if __name__ == "__main__":
    for name in sys.argv[1:]:
        r = importlib.import_module("rig_" + name)
        drawing = c.load_source(r.PICTURE)
        pieces = r.build_parts(drawing)
        images, _ = c.assemble(pieces, drawing, getattr(r, "INK_MAX", c.INK_MAX), getattr(r, "INK_REACH", c.INK_REACH), getattr(r, "SPUR", 0.0), getattr(r, "TIDY", False))
        found = 0
        for piece, image in zip(pieces, images):
            if c.hidden(piece.name):
                continue
            for spot in loose(image[..., 3] > 0.05)[1:]:
                (y0, x0), (y1, x1) = spot.min(0) / c.RES, spot.max(0) / c.RES
                print(f"{name} {piece.name}: x {x0:.1f}-{x1:.1f} y {y0:.1f}-{y1:.1f}, {len(spot)} pixel")
                found += 1
        print(f"{name}: {found} puntini staccati")
