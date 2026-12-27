#!/usr/bin/env python3
"""Il ramo secco della pagina Cimeli: lo disegna a pixel grossi in art/relics/branch.png e scrive in
data/config/zones_branch.tres dove passa (sopra e sotto), perché i fili ci si leghino.
Uso: python3 tools/relic_branch.py   (poi si importa)"""
import math
import pathlib
import random
import re

from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
PICTURE = ROOT / "art/relics/branch.png"
CONFIG = ROOT / "data/config/zones_branch.tres"
SIZE = (640, 360)      # un terzo dello schermo: ogni punto ne vale tre
BIG = 3
SEED = 4
INK = (8, 11, 15, 255)
MOON_EDGE = (52, 68, 78, 255)


def grow(draw, x, y, angle, width, steps, depth, bend=0.0, spine=None):
    """Un ramo che cresce a passetti, e ogni tanto ne butta un altro più sottile."""
    way = angle
    for k in range(steps):
        angle += random.uniform(-0.17, 0.17) + (way - angle) * 0.12 + bend
        nx, ny = x + math.cos(angle) * 4, y + math.sin(angle) * 4
        draw.line([(x, y), (nx, ny)], fill=INK, width=max(1, round(width)))
        if width > 2:
            draw.ellipse([nx - width / 2, ny - width / 2, nx + width / 2, ny + width / 2], fill=INK)
        if width > 4 and k % 3:
            draw.line([(x, y - width / 2 + 1), (nx, ny - width / 2 + 1)], fill=MOON_EDGE, width=1)
        x, y = nx, ny
        if spine is not None:
            spine.append((x, y, width))
        width = max(1, width * (0.988 if depth == 0 else 0.95))
        if depth < 3 and random.random() < (0.17 if depth == 0 else 0.16):
            grow(draw, x, y, angle + random.choice([-1, 1, 1]) * random.uniform(0.45, 1.0), width * 0.55, int(steps * (0.16 if depth == 0 else 0.5)), depth + 1)


def main():
    random.seed(SEED)
    picture = Image.new("RGBA", SIZE)
    draw = ImageDraw.Draw(picture)
    spine = []
    grow(draw, -10, 34, 0.04, 19, 132, 0, spine=spine)
    grow(draw, -10, 90, -0.5, 13, 30, 1)
    picture.save(PICTURE)
    points = [(x * BIG, y * BIG, max(w, 2) * BIG) for x, y, w in spine][::3]
    text = CONFIG.read_text()
    line = ", ".join(f"{x:.0f}, {y:.0f}, {w:.0f}" for x, y, w in points)
    text, times = re.subn(r"^spine = .*$", f"spine = PackedVector3Array({line})", text, flags=re.M)
    assert times == 1, "nella configurazione manca la riga spine"
    CONFIG.write_text(text)
    print(f"ramo: {PICTURE.relative_to(ROOT)}, {len(points)} punti fino a x = {points[-1][0]:.0f}")


if __name__ == "__main__":
    main()
