"""Alberi, sassi e cose lontane della Terra intatta (passo T1).

    python3 tools/wilds_models.py [--preview <file.png>]

Scrive art/wilds/*.obj: facce piatte, senza tessuto. Il colore di ogni punto dice di che cosa è fatto
(rosso: 1 foglia, 0,75 legno spaccato, 0,5 pietra, 0,25 fungo, 0 corteccia), quanto è riparato (verde) e quanto lo muove il vento (blu): i
colori veri li mettono gli shader wilds_tree e wilds_rock. Ogni albero ha due versioni: quella da vicino e
quella da lontano (_far). Poi si importa.
"""
import sys
from pathlib import Path

import numpy as np

from model_core import noise

OUT = Path(__file__).resolve().parent.parent / "art/wilds"
LEAF, BARK, ROCK = 1.0, 0.0, 0.5
CAP, CUT = 0.25, 0.75     # cappello di fungo, legno spaccato: solo nella notte del Bosco


class Shape:
    def __init__(self):
        self.p, self.c, self.f = [], [], []

    def add(self, points, faces, kind, shade, sway=0.0):
        n = len(self.p)
        points = np.asarray(points, float)
        shade = np.broadcast_to(shade, len(points)); sway = np.broadcast_to(sway, len(points))
        self.p += points.tolist()
        self.c += np.column_stack([np.full(len(points), kind), shade, sway]).tolist()
        self.f += (np.asarray(faces) + n).tolist()

    def write(self, name):
        OUT.mkdir(parents=True, exist_ok=True)
        text = ["# tools/wilds_models.py", "o " + name]
        text += ["v %.3f %.3f %.3f %.3f %.3f %.3f" % (*p, *np.clip(c, 0, 1)) for p, c in zip(self.p, self.c)]
        text += ["f %d %d %d" % tuple(i + 1 for i in f) for f in self.f]
        (OUT / (name + ".obj")).write_text("\n".join(text) + "\n")
        print("%s: %d triangoli, alto %.1f" % (name, len(self.f), np.array(self.p)[:, 1].max()))


def ball(cuts):
    g = (1 + 5 ** 0.5) / 2
    p = [np.array(v, float) / np.hypot(1, g) for v in [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]]
    # Godot gira le facce in senso orario.
    f = [(0, 5, 11), (0, 1, 5), (0, 7, 1), (0, 10, 7), (0, 11, 10), (1, 9, 5), (5, 4, 11), (11, 2, 10), (10, 6, 7), (7, 8, 1), (3, 4, 9), (3, 2, 4), (3, 6, 2), (3, 8, 6), (3, 9, 8), (4, 5, 9), (2, 11, 4), (6, 10, 2), (8, 7, 6), (9, 1, 8)]
    for _ in range(cuts):
        mid, new = {}, []

        def half(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid:
                v = p[a] + p[b]
                p.append(v / np.linalg.norm(v))
                mid[k] = len(p) - 1
            return mid[k]
        for a, b, c in f:
            x, y, z = half(a, b), half(b, c), half(c, a)
            new += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = new
    return np.array(p), np.array(f)


BALLS = [ball(0), ball(1), ball(2)]


def clump(s, at, size, seed, cuts=1, sprays=0, sway=0.6, kind=LEAF, rough=0.34):
    """Una massa di foglie (o un masso): palla ammaccata, piatta sotto, con le punte che sporgono."""
    p, f = BALLS[cuts]
    at, size = np.asarray(at, float), np.asarray(size, float)
    out = p * (1 + rough * (noise(p * 1.7 + seed * 3.1, seed) * 2 - 1))[:, None]
    if kind == LEAF:
        out[:, 1] = np.where(out[:, 1] < 0, out[:, 1] * 0.55, out[:, 1])
    shade = 0.42 + 0.58 * np.clip(p[:, 1] * 0.55 + 0.55, 0, 1)
    s.add(at + out * size, f, kind, shade, sway)
    r = np.random.default_rng(seed + 50)
    for _ in range(sprays):
        d = r.normal(size=3); d[1] = abs(d[1]) * 0.7 - 0.25; d /= np.linalg.norm(d)
        side = np.cross(d, r.normal(size=3)); side /= np.linalg.norm(side)
        a = at + d * size * 0.86
        long, wide = size.mean() * r.uniform(0.26, 0.42), size.mean() * r.uniform(0.10, 0.17)
        tip = a + (d + [0, -0.25, 0]) * long
        s.add([a - side * wide, tip, a + side * wide], [(0, 1, 2)], kind, 0.5 + 0.5 * max(d[1], 0) + r.uniform(-0.1, 0.15), sway * 1.3)


def pipe(s, line, radii, sides, kind=BARK, seed=0, knots=0.0, low=0.55):
    line = np.asarray(line, float); rows = []
    for k, (o, r) in enumerate(zip(line, radii)):
        way = line[min(k + 1, len(line) - 1)] - line[max(k - 1, 0)]; way /= np.linalg.norm(way)
        x = np.cross(way, [0.13, 0.05, 1.0]); x /= np.linalg.norm(x); z = np.cross(x, way)
        a = np.arange(sides) * 2 * np.pi / sides + k * 0.25
        w = r * (1 + knots * (noise(np.column_stack([np.cos(a) * 2, np.full(sides, k * 0.9), np.sin(a) * 2]) + seed, seed) * 2 - 1))
        rows.append(o + np.outer(np.cos(a) * w, x) + np.outer(np.sin(a) * w, z))
    f = []
    for k in range(len(rows) - 1):
        for i in range(sides):
            a, b = k * sides + i, k * sides + (i + 1) % sides
            f += [(a, b, a + sides), (b, b + sides, a + sides)]
    share = np.repeat(np.linspace(low, 1.0, len(rows)), sides)
    s.add(np.vstack(rows), f, kind, share, 0.0)


def shard(s, base, tip, wide, kind=ROCK, sides=5, seed=0):
    """Una scheggia di pietra: larga in basso, a punta storta."""
    base, tip = np.asarray(base, float), np.asarray(tip, float)
    r = np.random.default_rng(seed); a = np.arange(sides) * 2 * np.pi / sides + r.uniform(0, 6)
    rows = []
    for t, w in ((0, 1.0), (0.38, 0.86), (0.72, 0.52), (0.93, 0.2)):
        o = base + (tip - base) * t + np.array([r.uniform(-1, 1), 0, r.uniform(-1, 1)]) * wide * 0.16
        rows.append(o + np.column_stack([np.cos(a), np.zeros(sides), np.sin(a)]) * (wide * w * r.uniform(0.82, 1.12, sides))[:, None])
    p = np.vstack(rows + [[tip]]); f = []
    for k in range(3):
        for i in range(sides):
            q, b = k * sides + i, k * sides + (i + 1) % sides
            f += [(q, q + sides, b), (b, q + sides, b + sides)]
    f += [(3 * sides + i, 4 * sides, 3 * sides + (i + 1) % sides) for i in range(sides)]
    s.add(p, f, kind, np.append(np.repeat([0.5, 0.75, 0.9, 1.0], sides), 1.0))


def roots(s, count, wide, long, seed, sides=5):
    r = np.random.default_rng(seed)
    for k in range(count):
        a = k * 2 * np.pi / count + r.uniform(-0.3, 0.3); d = np.array([np.cos(a), 0, np.sin(a)]); e = np.array([-d[2], 0, d[0]]) * r.uniform(-0.3, 0.3)
        l = long * r.uniform(0.7, 1.2)
        pipe(s, [d * wide * 0.4 + [0, wide * 1.7, 0], d * wide * 1.3 + [0, wide * 0.55, 0], (d + e * 0.5) * l * 0.62 + [0, wide * 0.12, 0], (d + e) * l + [0, -wide * 0.5, 0]], [wide * 0.5, wide * 0.44, wide * 0.25, wide * 0.08], sides, seed=k)


# ---------------------------------------------------------------------------- gli alberi

def column(far):
    """Il fusto alto del Bosco vecchio: dritto, spoglio, la chioma in cima."""
    s = Shape()
    if far:
        pipe(s, [(0, -0.6, 0), (0.2, 11.5, 0)], [0.75, 0.42], 4)
        clump(s, (0.2, 11.4, 0), (4.0, 2.4, 3.8), 3, 0); clump(s, (0.3, 14.2, 0.2), (2.9, 2.6, 2.8), 5, 0)
        return s
    pipe(s, [(0, -0.6, 0), (0.05, 1.0, 0), (0.25, 4.5, 0.1), (0.1, 8.5, -0.1), (0.3, 12.5, 0.1)], [1.05, 0.78, 0.6, 0.5, 0.28], 7, knots=0.35)
    roots(s, 5, 0.75, 2.6, 4)
    for k, (h, a, l) in enumerate([(7.6, 0.5, 2.6), (8.8, 2.7, 2.9), (9.6, 4.6, 2.4)]):
        d = np.array([np.cos(a), 0, np.sin(a)])
        pipe(s, [(0.15, h, 0), d * l * 0.6 + [0, h + 0.7, 0], d * l + [0, h + 1.7, 0]], [0.26, 0.17, 0.07], 4, seed=k)
        clump(s, d * (l + 0.2) + [0, h + 2.1, 0], (2.3, 1.3, 2.2), k + 11, 1, 16)
    for k, (x, y, z, w) in enumerate([(0.2, 11.6, -1.2, 2.9), (1.4, 12.8, 1.0, 2.6), (-1.4, 13.2, 0.6, 2.4), (0.3, 15.0, 0.0, 2.3)]):
        clump(s, (x, y, z), (w, w * 0.68, w), k + 21, 1, 20)
    return s


def oak(far):
    s = Shape()
    if far:
        pipe(s, [(0, -0.6, 0), (0, 6.4, 0)], [1.0, 0.6], 4)
        clump(s, (0, 7.9, 0), (5.8, 2.7, 5.5), 7, 0); clump(s, (0.4, 10.0, 0.3), (3.7, 2.3, 3.6), 8, 0)
        return s
    pipe(s, [(0, -0.6, 0), (0.1, 1.0, 0), (-0.25, 3.0, 0.2), (0.2, 5.2, 0)], [1.5, 1.08, 0.86, 0.78], 8, knots=0.45)
    roots(s, 6, 1.05, 3.4, 8)
    for k in range(5):
        a = k * 2 * np.pi / 5 + 0.4; d = np.array([np.cos(a), 0, np.sin(a)]); l = 3.4 + 0.7 * np.sin(k * 2.3); h = 6.7 + 0.8 * np.sin(k * 1.7)
        pipe(s, [(0.1, 4.6, 0), d * l * 0.5 + [0, h - 0.9, 0], d * l + [0, h, 0]], [0.5, 0.32, 0.12], 5, seed=k)
        clump(s, d * (l + 0.4) + [0, h + 0.5, 0], (2.7, 1.5, 2.6), k + 31, 1, 18)
    for k, (x, y, z, w) in enumerate([(-0.8, 8.4, 0.9, 3.0), (1.2, 9.2, -0.8, 2.9), (0.0, 10.6, 0.3, 2.5)]):
        clump(s, (x, y, z), (w, w * 0.66, w), k + 41, 1, 20)
    return s


def crooked(far):
    s = Shape()
    if far:
        pipe(s, [(0, -0.6, 0), (1.0, 3.4, 0), (0.1, 6.4, 0.3)], [0.6, 0.45, 0.3], 4)
        clump(s, (0.1, 7.2, 0.4), (3.7, 1.7, 3.4), 9, 0); clump(s, (2.6, 5.4, -0.6), (1.9, 1.0, 1.8), 10, 0)
        return s
    pipe(s, [(0, -0.6, 0), (0.2, 0.9, 0), (1.05, 2.6, 0.2), (0.7, 4.4, -0.2), (0.0, 6.0, 0.2)], [0.9, 0.62, 0.5, 0.4, 0.25], 7, knots=0.55)
    roots(s, 5, 0.6, 2.4, 12)
    pipe(s, [(1.0, 2.9, 0.1), (2.0, 4.1, -0.3), (2.7, 4.9, -0.6)], [0.3, 0.2, 0.08], 5)
    clump(s, (2.8, 5.2, -0.6), (1.8, 0.95, 1.7), 51, 1, 16)
    pipe(s, [(0.5, 4.8, 0), (-1.2, 5.8, 0.8), (-2.0, 6.6, 1.0)], [0.26, 0.17, 0.07], 5)
    clump(s, (-2.1, 6.9, 1.0), (1.9, 1.0, 1.8), 52, 1, 16)
    clump(s, (0.2, 7.0, -0.3), (2.5, 1.35, 2.4), 53, 1, 20); clump(s, (0.6, 8.1, 0.3), (1.8, 1.1, 1.8), 54, 1, 16)
    return s


def pine(far):
    """Il pino a ombrello della costa, piegato dal vento."""
    s = Shape()
    if far:
        pipe(s, [(0, -0.6, 0), (0.8, 5, 0), (1.9, 9.4, 0)], [0.62, 0.42, 0.24], 4)
        clump(s, (2.1, 10.2, 0), (5.4, 1.35, 5.0), 13, 0)
        return s
    pipe(s, [(0, -0.6, 0), (0.15, 0.9, 0), (0.7, 3.8, 0.1), (1.3, 6.8, 0), (1.9, 9.2, 0)], [0.95, 0.62, 0.48, 0.38, 0.24], 7, knots=0.35)
    roots(s, 4, 0.6, 2.2, 17)
    for k in range(6):
        a = k * np.pi / 3 + 0.3; d = np.array([np.cos(a), 0, np.sin(a)]); l = 3.0 + 0.6 * np.sin(k * 1.9)
        pipe(s, [(1.5, 7.6, 0), np.array([1.7, 8.7, 0]) + d * l * 0.55, np.array([1.9, 9.6, 0]) + d * l], [0.22, 0.14, 0.05], 4, seed=k)
        clump(s, np.array([2.0, 9.95, 0]) + d * (l + 0.1), (2.2, 0.8, 2.1), k + 61, 1, 16)
    clump(s, (2.0, 10.4, 0), (3.0, 1.05, 2.9), 69, 1, 18)
    return s


def bush(far):
    s = Shape()
    if far:
        clump(s, (0, 0.6, 0), (2.0, 1.4, 1.9), 15, 0)
        return s
    for k, (x, z, w) in enumerate([(0, 0, 1.6), (1.2, 0.5, 1.1), (-1.0, 0.7, 1.2), (0.2, -1.0, 1.0)]):
        clump(s, (x, 0.45 * w, z), (w, w * 0.78, w), k + 71, 1, 38, 0.5)
    return s


# ---------------------------------------------------------------------------- le cose grandi

def father():
    """L'Albero padre: alto come una torre, si vede da tutte e due le regioni."""
    s = Shape()
    pipe(s, [(0, -4, 0), (0.5, 3, 0), (2.0, 14, 1.0), (0.5, 27, -1.0), (-1.0, 40, 0.5)], [15.5, 11.5, 8.6, 7.4, 6.0], 14, knots=0.4)
    r = np.random.default_rng(2)
    roots(s, 9, 9.0, 30.0, 3, 7)
    for k in range(9):
        a = k * 2 * np.pi / 9 + 0.2; d = np.array([np.cos(a), 0, np.sin(a)]); l = 27 + 7 * np.sin(k * 2.1); h = 50 + 6 * np.sin(k * 1.3)
        pipe(s, [(0, 33, 0), d * l * 0.42 + [0, 43, 0], d * l * 0.8 + [0, h - 3, 0], d * l + [0, h + 1, 0]], [5.0, 3.4, 2.0, 0.8], 7, seed=k, knots=0.3)
        for q in range(3):
            o = d * (l * (0.72 + 0.22 * q)) + [r.uniform(-5, 5), h + r.uniform(-1, 5), r.uniform(-5, 5)]
            w = r.uniform(9.5, 13)
            clump(s, o, (w, w * 0.6, w), k * 3 + q + 100, 1, 34, 0.3)
    for k in range(13):
        a = k * 2.4; q = np.sqrt(k) * 5.6
        w = 14.5 - q * 0.16
        clump(s, (np.cos(a) * q, 66 - q * 0.42 + 2 * np.sin(k * 2.0), np.sin(a) * q), (w, w * 0.62, w), k + 200, 2, 40, 0.3)
    return s


def tooth():
    """Il Dente nero: schegge di pietra scura, la più alta quasi 190."""
    s = Shape()
    for k in range(17):
        a = k * 2.4; r = np.sqrt(k) * 17.0
        b = np.array([np.cos(a) * r, -14, np.sin(a) * r * 0.8])
        shard(s, b, b + [-12 + np.cos(a) * r * 0.25, 206 - r * 2.4 + np.sin(k * 1.7) * 15, np.sin(a) * r * 0.2], 28 - r * 0.24, sides=6, seed=k)
    return s


def arch():
    s = Shape()
    a = np.linspace(-0.15, np.pi + 0.15, 11)
    line = np.column_stack([np.cos(a) * 62, np.sin(a) * 66 - 12, 5 * np.sin(a * 2)])
    pipe(s, line, 15 + 7 * np.abs(np.cos(a)) + 2 * np.sin(np.arange(11) * 2.0), 8, ROCK, 5, 0.4, 0.8)
    return s


def boulder(k):
    s = Shape()
    clump(s, (0, 0.35, 0), (1.15, 0.95, 1.0), 300 + k * 7, 1, 0, 0.0, ROCK, 0.5)
    return s


def outcrop():
    """Lo spuntone dell'affaccio: lastre di pietra che sporgono sulla gola."""
    s = Shape()
    r = np.random.default_rng(6)
    for k in (0, 1, 2, 7, 8, 9):  # in mezzo resta aperto
        a = -1.35 + k * 0.3; d = np.array([np.cos(a), 0, np.sin(a)])
        o = d * r.uniform(8.5, 12.5)
        clump(s, o + [0, r.uniform(-1.4, -0.4), 0], (r.uniform(2.2, 3.6), r.uniform(1.4, 2.4), r.uniform(1.8, 3.0)), 400 + k, 1, 0, 0.0, ROCK, 0.45)
    return s


# ---------------------------------------------------------------------------- a terra, nella notte del Bosco

def shroom(s, at, tall, wide, seed=0, sides=8):
    """Un fungo: gambo e cappello a tre giri, più chiaro in cima."""
    at = np.asarray(at, float)
    pipe(s, [at, at + [0.03, tall, 0]], [wide * 0.26, wide * 0.2], 5, CUT)
    a = np.arange(sides) * 2 * np.pi / sides + seed
    rows = [at + np.column_stack([np.cos(a) * q, np.full(sides, tall + y), np.sin(a) * q]) for q, y in ((wide, -0.10 * wide), (wide * 0.88, wide * 0.24), (wide * 0.5, wide * 0.52))]
    f = []
    for i in range(sides):
        j = (i + 1) % sides
        for k in (0, sides):
            f += [(i + k, i + k + sides, j + k), (j + k, i + k + sides, j + k + sides)]
        f += [(i + 2 * sides, 3 * sides, j + 2 * sides), (i, j, 3 * sides + 1)]
    p = np.vstack(rows + [[at + [0, tall + wide * 0.62, 0]], [at + [0, tall + wide * 0.12, 0]]])
    s.add(p, f, CAP, np.r_[np.repeat([0.12, 0.5, 0.85], sides), 1.0, 0.0])


def log():
    """Un tronco caduto, lungo la x: i suoi cerchi per chi cammina sono THING_DISCS di wilds_land_data.gd."""
    s = Shape()
    pipe(s, [(-3.4, 0.42, 0.1), (-1.6, 0.46, 0), (0.6, 0.42, 0.12), (2.7, 0.34, 0)], [0.62, 0.56, 0.5, 0.42], 8, knots=0.4, seed=3, low=0.8)
    a = np.arange(8) * 2 * np.pi / 8
    for x, r, side in ((-3.4, 0.62, 1), (2.7, 0.42, -1)):
        ring = np.column_stack([np.full(8, x + side * 0.02), 0.4 + np.sin(a) * r * 0.92, np.cos(a) * r * 0.92])
        s.add(np.vstack([ring, [[x + side * 0.4, 0.36, 0.1]]]), [(i, (i + 1) % 8, 8) for i in range(8)], CUT, np.r_[np.full(8, 1.0), 0.2])
    pipe(s, [(0.2, 0.7, 0), (0.5, 1.4, 0.3), (0.4, 1.9, 0.5)], [0.2, 0.13, 0.03], 5)
    pipe(s, [(1.6, 0.4, 0.2), (2.1, 0.7, 1.0), (2.2, 0.5, 1.8)], [0.17, 0.11, 0.03], 5)
    for x, z, h, r in ((-2.2, 0.62, 0.42, 0.2), (-1.8, 0.8, 0.3, 0.14), (-0.6, -0.68, 0.38, 0.17)):
        shroom(s, (x, 0, z), h, r)
    return s


def stump():
    s = Shape()
    pipe(s, [(0, -0.3, 0), (0, 0.4, 0), (0.05, 1.0, 0)], [0.95, 0.68, 0.6], 8, knots=0.4, seed=5)
    roots(s, 5, 0.6, 1.7, 9)
    a = np.arange(8) * 2 * np.pi / 8 + 0.5; r = np.random.default_rng(3)
    ring = np.column_stack([np.cos(a) * 0.56 + 0.05, 0.95 + r.uniform(0, 0.3, 8), np.sin(a) * 0.56])
    s.add(np.vstack([ring, [[0.05, 0.86, 0]]]), [(i, 8, (i + 1) % 8) for i in range(8)], CUT, np.r_[np.full(8, 1.0), 0.3])
    for k in range(4):
        shroom(s, (0.8 * np.cos(k * 0.7 + 1), 0, 0.8 * np.sin(k * 0.7 + 1)), 0.3 + 0.1 * (k % 2), 0.17)
    return s


def stones():
    s = Shape()
    for k, (x, z, q) in enumerate(((0, 0, 1.2), (1.5, 0.3, 0.75), (-1.0, 0.8, 0.6), (0.9, -0.9, 0.45), (2.1, -0.4, 0.3), (-1.4, -0.4, 0.35))):
        clump(s, (x, q * 0.22, z), (q, q * 0.72, q * 0.9), 500 + k * 7, 1, 0, 0, ROCK, 0.5)
    return s


def shrooms():
    s = Shape()
    r = np.random.default_rng(4)
    for k in range(7):
        a, q = k * 2.4, np.sqrt(k) * 0.36
        h = r.uniform(0.3, 0.9) * (1.15 - q * 0.6)
        shroom(s, (np.cos(a) * q, -0.05, np.sin(a) * q), h, h * 0.36 + 0.05, k)
    return s


def bramble():
    """Il cespuglio della notte: rami ad arco e foglie una per una, ci si vede attraverso."""
    s = Shape()
    r = np.random.default_rng(8)
    for k in range(15):
        a = k * 2.4; d = np.array([np.cos(a), 0, np.sin(a)]); l = r.uniform(1.3, 2.2); h = r.uniform(0.9, 1.9)
        line = [d * 0.2, d * l * 0.45 + [0, h, 0], d * l * 0.85 + [0, h * 0.8, 0], d * l * 1.15 + [0, h * 0.3, 0]]
        pipe(s, line, [0.07, 0.055, 0.04, 0.01], 3)
        for j in range(15):
            q = (0.25 + 0.75 * j / 15) * 3; i = min(int(q), 2)
            o = np.array(line[i]) * (1 - q + i) + np.array(line[i + 1]) * (q - i)
            e = r.normal(size=3); e[1] = abs(e[1]) * 0.8; e /= np.linalg.norm(e)
            side = np.cross(e, r.normal(size=3)); side /= np.linalg.norm(side)
            z = r.uniform(0.3, 0.5)
            s.add([o, o + e * z * 0.5 + side * z * 0.3, o + e * z, o + e * z * 0.5 - side * z * 0.3], [(0, 1, 2), (0, 2, 3)], LEAF, 0.45 + 0.5 * o[1] / 1.9 + r.uniform(-0.1, 0.1), 0.5)
    return s


def all_shapes():
    out = {}
    for name, make in (("column", column), ("oak", oak), ("crooked", crooked), ("pine", pine), ("bush", bush)):
        out[name] = make(False); out[name + "_far"] = make(True)
    out.update(father=father(), tooth=tooth(), arch=arch(), outcrop=outcrop())
    out.update(log=log(), stump=stump(), stones=stones(), shrooms=shrooms(), bramble=bramble())
    for k in range(3):
        out["boulder_%d" % k] = boulder(k)
    return out


if __name__ == "__main__":
    for name, s in all_shapes().items():
        s.write(name)
