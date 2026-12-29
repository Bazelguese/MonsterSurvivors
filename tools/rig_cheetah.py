"""Quello che i tre ghepardi hanno in comune nel montarsi: il taglio e le parti nascoste seguono i quadretti del loro disegno.
I movimenti no: ognuno ha i suoi (rig_cheetah_cub, rig_cheetah_dash, rig_cheetah_calm)."""

import numpy as np
from PIL import Image

import rig_cut
from rig_core import RES, SIDE, Part, creep, spread


class Cells:
    """I quadretti di un disegno: size = quanto e' grande uno, start = (x, y) del bordo del primo, in pixel dei pezzi."""

    def __init__(self, size, start):
        at = np.arange(SIDE) + 0.5
        self.size, self.start = size, start
        self.col, self.row = (np.floor((at - s) / size).astype(int) + 1 for s in start)
        self.wide, self.high = self.col.max() + 1, self.row.max() + 1
        self.where = (self.row[:, None] * self.wide + self.col[None, :]).ravel()
        self.count = np.maximum(np.bincount(self.where, minlength=self.wide * self.high), 1)

    def small(self, grid):
        """La media di ogni quadretto."""
        flat = grid.reshape(SIDE * SIDE, -1)
        out = np.stack([np.bincount(self.where, flat[:, k], self.wide * self.high) for k in range(flat.shape[1])], 1) / self.count[:, None]
        return out.reshape(self.high, self.wide, *grid.shape[2:])

    def big(self, grid):
        return grid[self.row][:, self.col]


def dark(c):
    return c.max(-1) < 0.26


def finish(src, drawing, parts, cells, gifts=(), plain=(), line=1.5, crumb=5):
    """Il taglio va da quadretto a quadretto (ognuno e' tutto di chi ne ha di piu'), e cio' che sta nascosto si dipinge negli stessi
    quadretti, col contorno dove il pezzo finisce davvero. drawing = il disegno com'era prima del taglio. gifts = [(pezzo, poligono,
    quali colori)]: quadretti che vanno a quel pezzo, chiunque li abbia. plain = i pezzi senza contorno sotto agli altri.
    line = quanti quadretti e' grosso il contorno (1.5 = anche in diagonale)."""
    src[..., :3] = drawing[..., :3]
    whole = src[..., 3] > 0.05
    votes = np.stack([cells.small((p.real[..., 3] > 0.5).astype(np.float64)) for p in parts])
    owner = np.where(votes.max(0) > 0, votes.argmax(0), -1)
    tone = cells.small(src[..., :3] * src[..., 3:].astype(np.float64)) / np.maximum(cells.small(src[..., 3:].astype(np.float64)), 1e-6)
    for part, points, which in gifts:
        spot = (cells.small(rig_cut.area_of(points).astype(np.float64)) > 0.5) & (owner >= 0)
        owner[spot & which(tone) if which else spot] = parts.index(part)
    for k in range(len(parts)):
        crumbs(owner, k, crumb)
    for k, part in enumerate(parts):
        mine = owner == k
        part.real = None
        part.take_mask(src, whole & cells.big(mine))
        room = (owner >= 0) & (owner < k)      # l'elenco va da chi sta davanti a chi sta dietro
        paint = np.zeros(mine.shape, bool)
        color = np.zeros(mine.shape + (3,))
        if part.img is not None:
            drawn = np.array(part.img.resize((SIDE, SIDE), Image.BOX), np.float64) / 255.0
            drawn[..., :3] *= drawn[..., 3:]
            small = cells.small(drawn)
            paint = (small[..., 3] > 0.5) & room & ~mine
            color[paint] = np.round(small[..., :3] / np.maximum(small[..., 3:], 1e-6), 3)[paint]
        close(mine, paint, color, tone, room)
        if part not in plain:
            # Dove la pelle finisce sotto a un altro pezzo: una riga dentro il dipinto, o appena fuori dal vero.
            body = mine | paint
            rim = paint & spread(~body & ~(whole_cells(whole, cells) & ~room & ~mine), line)
            bare = room & ~body & spread(mine & ~dark(tone), line)
            for _ in range(3):
                bare &= around(mine | paint | bare) >= 2      # niente spine
            paint |= bare
            color[rim | bare] = np.array(part.ink) / 255.0
        part.img = None
        part.under = np.concatenate([cells.big(color), cells.big(paint.astype(np.float64))[..., None]], -1).astype(np.float32)
        part.block, part.grow, part.outlined, part.keeps = 1.0 / RES, 0.0, False, True


def around(mask):
    """Quanti vicini (sopra, sotto, ai lati) ha ogni quadretto."""
    m = np.pad(mask, 1).astype(int)
    return m[:-2, 1:-1] + m[2:, 1:-1] + m[1:-1, :-2] + m[1:-1, 2:]


def crumbs(owner, k, most):
    """I quadretti rimasti soli vanno a chi ce li ha attorno."""
    left = owner == k
    islands = []
    while left.any():
        seed = np.zeros_like(left)
        seed[tuple(np.argwhere(left)[0])] = True
        size = 0
        while seed.sum() != size:
            size = seed.sum()
            seed = creep(seed, left, 8)
        left &= ~seed
        islands.append(seed)
    for island in sorted(islands, key=lambda i: -i.sum())[1:]:
        near = owner[spread(island, 1.0) & ~island & (owner >= 0) & (owner != k)]
        if island.sum() <= most and len(near):
            owner[island] = np.bincount(near).argmax()


def close(mine, paint, color, tone, room):
    """Le fessure di un quadretto fra il vero e il dipinto si chiudono col colore che hanno accanto."""
    if not paint.any():
        return
    for _ in range(4):
        body = mine | paint
        for y, x in np.argwhere(room & ~body & (around(body) >= 3)):
            near = [(y + dy, x + dx) for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)) if paint[y + dy, x + dx]]
            near = [color[at] for at in near] or [tone[y + dy, x + dx] for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)) if mine[y + dy, x + dx]]
            color[y, x], paint[y, x] = max(near, key=lambda c: c.max()), True


def whole_cells(whole, cells):
    return cells.small(whole.astype(np.float64)) > 0.5


def lid(name, shape, line, fur, ink, width=3.4):
    """La palpebra: pelo sopra tutto l'occhio e una riga corta, quasi dritta."""
    part = Part(name, [name], 0.0, ink)
    part.fill(shape, fur)
    return part.stroke(line, width)


def patch(name, cells, first, rows, tones, ink):
    """La palpebra di chi ha l'occhio grande, un quadretto alla volta come il suo disegno: rows = una riga di lettere per riga di quadretti
    ("." = niente), first = (colonna, riga) della prima lettera, tones = il colore di ogni lettera."""
    part = Part(name, [name], 0.0, ink)
    size, (left, top) = cells.size / RES, (s / RES for s in cells.start)
    for only, over in ((rows[0].strip(".")[0], 0.8), ("", 0.0)):      # il pelo esce appena dai quadretti: niente fili dell'occhio attorno
        for j, row in enumerate(rows):
            for i, letter in enumerate(row):
                if letter != "." and (not only or letter == only):
                    x, y = left + (first[0] + i) * size, top + (first[1] + j) * size
                    part.fill([(x - over, y - over), (x + size + over, y - over), (x + size + over, y + size + over), (x - over, y + size + over)], tones[letter])
    return part


def closest(x, y, bones, power=9.0):
    """Di quale di queste ossa e' ogni punto: ognuno va, quasi tutto, a quello che ha piu' vicino."""
    near = []
    for _, _, a, b in bones:
        dx, dy = b[0] - a[0], b[1] - a[1]
        u = np.clip(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
        near.append(1.0 / (np.hypot(x - a[0] - u * dx, y - a[1] - u * dy) + 3.0) ** power)
    near = np.stack(near, 1)
    return near / near.sum(1, keepdims=True)


# --- Il fuoco ---------------------------------------------------------------------------------------------------------------

TAU = 2 * np.pi


def flicker(made, tongues, size, much=5.0, grow=0.06, rate=2.2, scale=None):
    """Il fuoco non sta mai fermo: ogni lingua ondeggia per conto suo, in ogni movimento. tongues = le ossa delle lingue; size = l'osso
    che dice quanto e' grande il fuoco (spento, ondeggia meno); scale = {movimento: quanto di piu' o di meno}."""
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = len(t["body.y"])
        p = np.arange(n) / 60.0 / s
        turns = max(round(s * rate), 1)
        edge = np.ones(n) if clip["loop"] else np.minimum(np.minimum(p, 1.0 - p) * s / 0.12, 1.0).clip(0.0, 1.0)
        alive = np.clip(1.0 + 1.1 * np.asarray(t.get(f"{size}.lungo", 0.0)) * np.ones(n), 0.25, 1.15) * edge * (scale or {}).get(title, 1.0)
        for i, bone in enumerate(tongues):
            beat = turns + (i * 2) % 3 - (turns > 2)
            turn = np.sin(TAU * (beat * p + 0.37 * i)) + 0.45 * np.sin(TAU * ((beat + turns) * p + 0.61 * i))
            tall = np.sin(TAU * (beat * p + 0.37 * i + 0.3))
            t[f"{bone}.giro"] = t.get(f"{bone}.giro", 0.0) + much * alive * turn
            t[f"{bone}.lungo"] = t.get(f"{bone}.lungo", 0.0) + grow * alive * tall
    return made
