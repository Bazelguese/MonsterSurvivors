#!/usr/bin/env python3
"""La macchia nera di chi c'è nella tana finché non lo si sa: una sola, uguale per ogni boss (una sagoma direbbe
subito chi è). Scrive art/boss/unknown.png; poi si importa.

  python3 tools/boss_unknown.py
"""
import math
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "boss", "unknown.png")
# A pixel grossi, come il resto dell'interfaccia: tanti per lato, e quanto è grande il file.
CELLS, SIDE = 64, 512
SEED = 7


def main():
    dice = random.Random(SEED)
    waves = [(k, dice.uniform(0, math.tau), a) for k, a in ((2, .05), (3, .07), (5, .055), (8, .045), (13, .035), (21, .025))]
    small = Image.new("RGBA", (CELLS, CELLS), (0, 0, 0, 0))
    middle = (CELLS / 2, CELLS * .53)
    # Schizzi attorno: lontano sono radi e piccoli.
    drops = []
    for _ in range(26):
        turn, far = dice.uniform(0, math.tau), dice.uniform(.80, 1.06)
        drops.append((middle[0] + math.cos(turn) * far * 25, middle[1] + math.sin(turn) * far * 25, dice.uniform(.6, 2.1) * (1.35 - far)))
    for y in range(CELLS):
        for x in range(CELLS):
            dx, dy = x + .5 - middle[0], (y + .5 - middle[1]) * (1.0 if y > middle[1] else .92)
            turn = math.atan2(dy, dx)
            edge = 21.0 * (1 + sum(a * math.sin(k * turn + p) for k, p, a in waves))
            if math.hypot(dx, dy) < edge or any(math.hypot(x + .5 - a, y + .5 - b) < r * 1.6 for a, b, r in drops):
                small.putpixel((x, y), (0, 0, 0, 255))
    small.resize((SIDE, SIDE), Image.NEAREST).save(OUT)
    print("Scritto", os.path.relpath(OUT))


if __name__ == "__main__":
    main()
