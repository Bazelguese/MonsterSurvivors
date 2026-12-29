"""I pezzi della zavorra dello scorpione, in pixel art: tre sassi e tre cubi di magnetite (ScrapView).
Uso: python3 tools/scrap_sprites.py  (scrive art/rig/scraps.png, poi si importa)"""

from pathlib import Path

import numpy as np
from PIL import Image

from dig_clods import SIDE, clod

STONE = np.array([206, 160, 96]) / 255.0
INK = np.array([30, 27, 36]) / 255.0
FACES = [np.array(c) / 255.0 for c in ([196, 205, 220], [118, 127, 148], [74, 79, 100])]
GLINT = np.array([240, 246, 255]) / 255.0


def cube(turn):
    """Un cubo visto di tre quarti: sopra chiaro, una faccia media, una scura."""
    y, x = np.mgrid[0:SIDE, 0:SIDE] + 0.5
    x, y = x - SIDE / 2, y - SIDE / 2
    r = 11.5
    bend = turn * 5.0
    top = [(0, -r), (r * 0.9, -r * 0.5 + bend * 0.3), (bend * 0.5, r * 0.02), (-r * 0.9, -r * 0.5 - bend * 0.3)]
    down = r * 0.98
    left = [top[3], top[2], (top[2][0], top[2][1] + down), (top[3][0], top[3][1] + down)]
    right = [top[2], top[1], (top[1][0], top[1][1] + down), (top[2][0], top[2][1] + down)]

    def inside(points):
        mask = np.ones_like(x, bool)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            mask &= (bx - ax) * (y - ay) - (by - ay) * (x - ax) >= -0.6
        return mask

    out = np.zeros((SIDE, SIDE, 4))
    solid = np.zeros_like(x, bool)
    for face, tone in zip((top, left, right), FACES):
        mask = inside(face)
        out[mask, :3] = tone
        solid |= mask
    # Le tacche incise sulle facce, e il filo di luce sugli spigoli di sopra.
    for (ax, ay), (bx, by) in ((top[3], top[2]), (top[2], top[1])):
        along = np.clip(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
        near = np.hypot(x - ax - along * (bx - ax), y - ay - along * (by - ay))
        out[(near < 0.75) & solid, :3] = GLINT
    notch = inside([(px * 0.4 - r * 0.45, py * 0.4 + r * 0.32) for px, py in left]) if turn != 0 else np.zeros_like(solid)
    out[notch & solid, :3] = FACES[2]
    edge = solid & ~(np.roll(solid, 1, 0) & np.roll(solid, -1, 0) & np.roll(solid, 1, 1) & np.roll(solid, -1, 1))
    out[edge, :3] = INK
    out[..., 3] = solid
    return out


def main():
    rng = np.random.default_rng(23)
    stones = []
    for _ in range(3):
        stone = clod(rng)
        dark = stone[..., 0:1] <= 0.11
        stone[..., :3] = np.where(dark, INK, stone[..., :3] * STONE)
        stones.append(stone)
    sheet = np.concatenate(stones + [cube(t) for t in (0.0, 1.0, -1.0)], 1).repeat(2, 0).repeat(2, 1)
    target = Path(__file__).resolve().parent.parent / "art/rig/scraps.png"
    Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8)).save(target)
    print(target)


if __name__ == "__main__":
    main()
