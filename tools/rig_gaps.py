"""Cerca dove due pezzi si staccano: fessure strette di sfondo che da fermo non ci sono (la coda di Voltino che
restava indietro da sola). Non sa se una fessura e' giusta (fra due zampe si', fra corpo e coda no): mette in
fila le pose da guardare, dalla peggiore. Vuole i fogli a sfondo verde: test_rig.tscn -- --who=N --sheet=<cartella> --plain --big
Uso: python3 tools/rig_gaps.py <cartella> [quante per mostro] > elenco; con --sheet <file.png> ne fa anche un foglio."""

import re
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

WIDE, HIGH = 900, 720
WIDTH = 13         # una fessura e' piu' stretta di cosi' (pixel del foglio rimpicciolito a meta')
SMALL = 25         # piu' piccola di cosi' non si vede


def widen(mask):
    """Allarga una maschera di mezza WIDTH da ogni parte (a quadrato: basta, e va svelto)."""
    half = WIDTH // 2
    for axis in (0, 1):
        room = [(half + 1, half) if k == axis else (0, 0) for k in (0, 1)]
        total = np.cumsum(np.pad(mask, room), axis, dtype=np.int32)
        ends = [np.s_[WIDTH:] if k == axis else np.s_[:] for k in (0, 1)]
        starts = [np.s_[:-WIDTH] if k == axis else np.s_[:] for k in (0, 1)]
        mask = total[tuple(ends)] - total[tuple(starts)] > 0
    return mask


def crevices(shot):
    """Lo sfondo che sparisce se si chiudono le strettoie: una maschera."""
    r, g, b = (shot[..., k].astype(int) for k in range(3))
    figure = ~((g > 150) & (r < 110) & (b < 130))
    return ~widen(~widen(figure)) & ~figure


def look(path):
    sheet = Image.open(path).convert("RGB")
    out = []
    for i in range((sheet.height // HIGH) * (sheet.width // WIDE)):
        x, y = i % (sheet.width // WIDE) * WIDE, i // (sheet.width // WIDE) * HIGH
        shot = np.asarray(sheet.crop((x, y, x + WIDE, y + HIGH)).resize((WIDE // 2, HIGH // 2), Image.NEAREST))
        out.append((int(crevices(shot).sum()), str(path), i))
    return out


def main():
    folder, many = Path(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 and sys.argv[2].isdigit() else 3
    found = {}
    with Pool() as pool:
        for shots in pool.imap_unordered(look, sorted(p for p in folder.glob("*_*.png") if re.match(r"[a-z]\w*_\d_[a-z]+\.png$", p.name)), 4):
            for size, path, i in shots:
                name, clip = re.match(r"(.+_\d)_(\w+)\.png", Path(path).name).groups()
                found.setdefault(name, []).append((size, clip, i, path))
    worst = []
    for name, shots in sorted(found.items()):
        rest = np.median([s[0] for s in shots if s[1] == "stand"] or [0])
        seen, mine = set(), []
        for size, clip, i, path in sorted(shots, reverse=True):
            if clip not in seen and size - rest > SMALL:
                seen.add(clip)
                mine.append((int(size - rest), name, clip, i, path))
        worst += mine[:many]
    worst.sort(reverse=True)
    for size, name, clip, i, _path in worst:
        print(size, name, clip, i)
    if "--sheet" in sys.argv:
        across, box = 6, 330
        page = Image.new("RGB", (across * box, -(-len(worst) // across) * box))
        pen = ImageDraw.Draw(page)
        for k, (size, name, clip, i, path) in enumerate(worst):
            sheet = Image.open(path).convert("RGB")
            x, y = i % (sheet.width // WIDE) * WIDE, i // (sheet.width // WIDE) * HIGH
            shot = np.array(sheet.crop((x, y, x + WIDE, y + HIGH)).resize((WIDE // 2, HIGH // 2), Image.NEAREST))
            gap = crevices(shot)
            shot[gap] = (255, 0, 255)
            at = np.argwhere((shot != shot[0, 0]).any(-1))
            (y0, x0), (y1, x1) = at.min(0), at.max(0)
            tile = Image.fromarray(shot[y0:y1 + 1, x0:x1 + 1])
            tile.thumbnail((box - 4, box - 18))
            page.paste(tile, (k % across * box, k // across * box + 14))
            pen.text((k % across * box + 2, k // across * box + 1), f"{name} {clip} {i}: {size}", fill=(255, 255, 255))
        page.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
