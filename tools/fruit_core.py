"""Quello che i frutti dei tipi hanno in comune: colori, forme e materiali. Le ricette sono in
fruit_model.py. Il colore di un tipo si legge dal suo file in data/types/, mai copiato qui."""
import os
import re

import numpy as np

from model_core import hexes, noise, smooth
from relic_core import ONE, capped, curve, lathe, pipe
from tamer_model import line, shade

TYPES = ("fire", "water", "earth", "nature", "air", "lightning", "metal", "corruption")
_DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "types")


def type_color(kind):
    found = re.search(r"^color = Color\(([^)]*)\)", open(os.path.join(_DATA, kind + ".tres")).read(), re.M)
    return np.array([float(x) for x in found.group(1).split(",")[:3]]) * 255


def scale_of(c):
    """Dal più scuro al più chiaro; il penultimo gradino è il colore del tipo, preciso."""
    shadow = np.array([10, 9, 14.])
    return np.array([c * .10 + shadow * .6, c * .27 + shadow * .5, c * .50 + shadow * .2, c * .76, c, c * .55 + 255 * .45])


SCALE = {k: scale_of(type_color(k)) for k in TYPES}
GLOW = {k: [tuple(int(x) for x in np.round(type_color(k) * a + 255 * (1 - a))) for a in (.92, .58, .22)] for k in TYPES}
LEAF = hexes("0b0f09 1a2414 2f3f20 4c6330 748a48")
HUSK = hexes("0b0705 21150d 3d2919 60452b 8a6a45")
CREAM = hexes("3a2c20 7c6448 bba47c e6d6ae f7eed2")
IVORY = hexes("2a1c1c 74605a b8a698 e6dccb fbf6e8")
STEEL = hexes("0a0b0d 1c1f23 373c42 5c636b 8d959e")


# --- Forme -----------------------------------------------------------------------------------
def put(m, name, rows, paint, closed=True, **more):
    """Un telo che ricorda le sue misure per il pittore (t["part"])."""
    flags = {k: more.pop(k) for k in ("flip", "density", "settled", "hard") if k in more}
    k = m.sheet(name, rows, ONE, closed, paint=paint, **flags)
    m.parts[k].update(more)


def round_(profile, count):
    """Un profilo morbido (quota, raggio) che passa per questi punti."""
    p = curve(profile, count)
    p[:, 1] = np.maximum(p[:, 1], 0)
    p[0, 1] = p[-1, 1] = 0
    return p


def girth(profile, y):
    p = np.asarray(profile)[::-1]
    return np.interp(y, p[:, 0], p[:, 1])


def orb(m, at, size, paint, n=6, rows=5, **more):
    size = np.broadcast_to(size, 3)
    a = np.linspace(0, np.pi, rows)
    ball = lathe([(np.cos(x), np.sin(x)) for x in a], n) * size + at
    put(m, "orb", ball, paint, **more)


def spike(m, at, way, long, wide, paint, n=4, **more):
    way = np.asarray(way, float) / np.linalg.norm(way)
    put(m, "spike", pipe([at - way * wide * .5, at + way * long * .45, at + way * long], [wide, wide * .55, .003], n), paint, **more)


def stem(m, points, thick=.030, paint="husk", n=5, **more):
    way = curve(points, 5)
    put(m, "stem", capped(pipe(way, np.linspace(thick, thick * .8, 5) * (1, .85, .85, 1, 1.45), n)), paint, **more)


def plate(m, base, way, out, long, wide, paint, flare=.3, keel=.22, shape=((0, .75), (.5, 1), (1, .04)), thick=.012, back=None, **more):
    """Una squama, un petalo o una foglia: parte da base, va verso way e si apre verso out."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    out = np.asarray(out, float) - way * (np.asarray(out, float) @ way)
    out /= np.linalg.norm(out)
    across = np.cross(out, way)
    rows = []
    for t, w in shape:
        spine = np.asarray(base) + way * long * t + out * long * flare * t * t
        rows.append([spine - across * wide * w, spine + out * wide * keel * w, spine + across * wide * w])
    rows = np.array(rows)
    put(m, "plate", rows, paint, False, **more)
    put(m, "plate_back", rows - out * thick, back or paint, False, flip=True, is_back=True, **more)


BROAD = ((0, .10), (.18, .66), (.45, 1.0), (.74, .70), (1.0, .02))


def leaf(m, base, way, long, wide, droop=-.45, paint="leaf", **more):
    plate(m, base, way, (0, 1, 0) if abs(way[1]) < .9 else (0, 0, 1), long, wide, paint, flare=droop, keel=-.32, shape=BROAD, thick=.006, **more)


def ring(count, start=0.0):
    return [np.radians(start) + k * 2 * np.pi / count for k in range(count)]


def out_of(a):
    return np.array([np.sin(a), 0, np.cos(a)])


def curl(m, base, up=.13, r=.062, thick=.026, paint="husk", way=1, turns=1.35):
    """Il picciolo a ricciolo: sale e si arrotola su sé stesso. È il segno di tutti i frutti."""
    base = np.asarray(base, float)
    a = np.linspace(0, turns * 2 * np.pi, 11)
    q = r * (1 - .80 * a / a[-1])
    centre = base + (way * r, up, 0)
    roll = np.stack([centre[0] - way * np.cos(a) * q, centre[1] + np.sin(a) * q, centre[2] + a * .004], 1)
    path = np.concatenate([[base, base + (0, up * .55, 0)], roll])
    put(m, "curl", capped(pipe(path, thick * np.linspace(1.25, .55, len(path)), 4, 45)), paint, density=.8)


# --- Il disegno sulla buccia: uno per tipo ------------------------------------------------------
def cells(n, seed):
    return np.random.default_rng(seed).uniform(.15, .85, (64, 64, 2))[:, :n]


def design(kind, X, Y, n):
    """Quanto scurire (solco) e schiarire (cresta) in ogni punto. X fa n giri attorno al frutto."""
    row = np.floor(Y)
    y = Y - row
    half = np.mod(X + .5 * (row % 2), 1) - .5
    x = np.mod(X, 1) - .5
    none = np.zeros(len(X), bool)
    if kind == "fire":            # lingue di fuoco, una fila sull'altra
        h = 1 - y
        lean = np.mod(X + .5 * (row % 2) + .13 * np.sin(h * 5.2), 1) - .5
        edge = np.abs(lean) - .40 * np.clip(1 - h, 0, 1) ** .75 * np.clip(h * 9, 0, 1)
        return np.abs(edge) < .055, (edge < -.13) & (h < .72)
    if kind == "water":           # onde a ventaglio
        dark, light, done = none.copy(), none.copy(), none.copy()
        for k in (2, 1, 0):
            line_ = np.floor(Y * 2) + k
            d = np.hypot(np.mod(X + .5 * (line_ % 2), 1) - .5, (line_ / 2 - Y) * .95)
            mine = (d < .5) & ~done
            ring_ = np.mod(d * 6 + .15, 1)
            dark |= mine & (ring_ < .34) & (d > .1)
            light |= mine & (d > .36) & ~(ring_ < .34)
            done |= mine
        return dark, light
    if kind == "earth":           # terra secca, spaccata
        pts = cells(n, 5)
        near = np.full((2, len(X)), 9.0)
        cx, cy = np.floor(X).astype(int), np.floor(Y).astype(int)
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                q = pts[(cy + j) % 64, (cx + i) % n]
                d = np.hypot(cx + i + q[:, 0] - X, cy + j + q[:, 1] - Y)
                near[1] = np.where(d < near[0], near[0], np.minimum(near[1], d))
                near[0] = np.minimum(near[0], d)
        gap = near[1] - near[0]
        return gap < .11, (gap > .11) & (gap < .22)
    if kind == "nature":          # un rampicante con le foglie
        c = .20 * np.sin(2 * np.pi * Y)
        dark = np.abs(x - c) < .055
        light = none.copy()
        for side, at in ((1, .25), (-1, .75)):
            u, w = (x - side * .02) * side, y - at
            u, w = u * .85 + w * .5, -u * .5 + w * .85
            inside = ((u - .06) / .27) ** 2 + (w / .125) ** 2
            leaf_ = inside < 1
            dark |= (np.abs(inside - 1) < .42) | (leaf_ & (np.abs(w) < .022))
            light |= leaf_ & ~dark
        return dark, light
    if kind == "air":             # mulinelli
        q, a = np.hypot(half, y - .5), np.arctan2(y - .5, half) * np.where(row % 2 == 0, 1, -1)
        turn = np.mod(q * 5.2 - a / (2 * np.pi), 1)
        return (q < .46) & (turn < .36), (q < .46) & (turn > .62)
    if kind == "lightning":       # saette
        c = .30 * (np.abs(np.mod(Y * 1.0, 1) - .5) * 2 - .5) + .16 * (np.mod(Y * 1.0, 1) < .5)
        off = np.abs(x - c)
        return (off > .075) & (off < .165), off < .075
    if kind == "metal":           # lamiere coi rivetti
        edge = np.minimum(.5 - np.abs(half), np.minimum(y, 1 - y))
        rivet = np.hypot(.5 - np.abs(half) - .17, np.minimum(y, 1 - y) - .17)
        return (edge < .045) | ((rivet > .065) & (rivet < .10)), (rivet < .065) | ((edge > .045) & (edge < .085))
    # Corruzione: occhi.
    lid = np.abs(y - .5) - .34 * np.cos(np.clip(half * 1.12, -.5, .5) * np.pi) ** 1.1
    iris = np.hypot(half, (y - .5))
    slit = (np.abs(half) < .035) & (iris < .20)
    ring_ = np.abs(iris - .215) < .045
    return (np.abs(lid) < .055) | ((lid < 0) & (ring_ | slit)), (lid < -.055) & ~ring_ & ~slit


# --- Materiali -------------------------------------------------------------------------------
def skin(t, scale, kind):
    """La buccia: il colore del tipo, con la luce dipinta, le macchie e qualche graffio."""
    q, p = t["part"], t["p"]
    v = .34 + t["lit"] * .76 + q.get("tone", 0)
    v += (noise(p * 7, 701) - .5) * q.get("mottle", .26) + (noise(p * 34, 702) - .5) * .20
    if q.get("mark", 1):  # il disegno del tipo: k = quante volte per unità
        k = q.get("mark", 1) * 3.4
        n = max(2, int(round(t["w"] * k)))
        dark, light = design(kind, t["u"] * n, t["v"] * t["h"] * n / t["w"] + q.get("shift", 0), n)
        fade = smooth(.03, .14, t["v"]) * smooth(.98, .86, t["v"]) if q["closed"] else 1
        v += (light * .13 - dark * .36) * fade
    if "ribs" in q:       # solchi da cima a fondo
        k = np.abs(np.mod(t["u"] * q["ribs"] + .5, 1) - .5) * 2
        v -= .34 * smooth(.30, .0, k)
    if "dip" in q:        # più scuro verso il picciolo e il fondo
        v -= q["dip"] * (smooth(.22, .0, t["v"]) + .8 * smooth(.80, 1.0, t["v"]))
    if "tip" in q:        # squame e spine: la punta chiara
        v += q["tip"] * (t["v"] - .45)
    if "dots" in q:
        cell = np.stack([t["u"] * t["w"], t["v"] * t["h"]], 1) * q["dots"]
        cell[:, 0] += np.floor(cell[:, 1]) % 2 * .5
        near = np.hypot(*(np.mod(cell, 1) - .5).T)
        v = np.where(near < .17, v + .24, v)
    if "net" in q:        # le losanghe dell'ananas
        a, b = t["u"] * q["net"], t["v"] * t["h"] / t["w"] * q["net"]
        k = np.minimum(np.abs(np.mod(a + b, 1) - .5), np.abs(np.mod(a - b, 1) - .5))
        v += np.where(k > .41, -.42, 0) + np.where(k < .13, .20, 0)
    if "melon" in q:      # le strisce frastagliate dell'anguria
        wave = t["u"] * q["melon"] + .10 * np.sin(t["v"] * t["h"] * 26) + .08 * (noise(p * 13, 709) - .5)
        v += np.where(np.abs(np.mod(wave, 1) - .5) < .21, -.42, .06)
    if "edge" in q:       # il bordo delle foglioline
        v += q["edge"] * (np.abs(t["u"] - .5) * 2 > .72)
    if q.get("is_back"):
        v -= .12
    out = shade(t, scale, v)
    scratch = np.abs(noise(p * (16, 4, 16), 704) - .5) < .012
    out = line(scale[1], out, scratch & (noise(p * 5, 705) > .52), .55)
    return out


def glowing(t, colors):
    return np.array(colors, float)[np.digitize(noise(t["p"] * 14, 711) + .35 * (t["lit"] - .6), (.40, .66))]


def leafy(t, scale=LEAF):
    side = np.abs(t["u"] - .5) * 2
    v = .26 + t["lit"] * .64 + (noise(t["p"] * 22, 721) - .5) * .30 - (.2 if t["part"].get("is_back") else 0)
    veins = np.abs(np.mod(t["v"] * 6 - side * .9, 1) - .5) < .10
    out = np.where((veins & (side < .85) | (side < .12))[:, None], shade(t, scale, v + .22), shade(t, scale, v))
    return line(HUSK[2], out, (side > .80) & (noise(t["p"] * 17, 723) > .52), .8)


def woody(t, scale=HUSK):
    grain = noise(np.stack([t["u"] * t["w"] * 60, t["v"] * t["h"] * 7, t["p"][:, 1]], 1), 731)
    return shade(t, scale, .14 + t["lit"] * .72 + (grain - .5) * .55)


def flesh(t, scale=CREAM):
    return shade(t, scale, .30 + t["lit"] * .66 + (noise(t["p"] * 26, 741) - .5) * .30)


def sliced(t, scale):
    """La polpa di un frutto tagliato: u = 0 alla buccia, 1 al centro (rows = dall'alto in basso)."""
    u, p = t["u"], t["p"]
    v = .72 + (noise(p * 24, 742) - .5) * .30 - .30 * u
    out = shade(t, scale, v)
    out = np.where((u < .26)[:, None], shade(t, CREAM, .80 + (noise(p * 24, 744) - .5) * .2), out)
    out = np.where((u < .09)[:, None], scale[2], out)
    a, b = t["v"] * 9, u * 5
    seed = np.hypot(np.mod(a + .5 * (np.floor(b) % 2), 1) - .5, (np.mod(b, 1) - .5) * .62) < .17
    return np.where((seed & (u > .36) & (u < .88))[:, None], HUSK[1], out)


def halved(t, scale):
    """La faccia dell'avocado: v = 0 alla buccia, 1 al nocciolo."""
    v = t["v"] + (noise(t["p"] * 15, 745) - .5) * .10
    out = np.where((v < .34)[:, None], shade(t, scale, 1.02 - .4 * v), shade(t, IVORY, .84 + (noise(t["p"] * 26, 746) - .5) * .25))
    return np.where((v < .07)[:, None], scale[1], out)


def dark_inside(t):
    return shade(t, HUSK, .05 + t["lit"] * .25)


def painters():
    out = {"husk": woody, "leaf": leafy, "cream": flesh, "ivory": lambda t: shade(t, IVORY, .46 + t["lit"] * .66 + (noise(t["p"] * 26, 747) - .5) * .22), "steel": lambda t: shade(t, STEEL, .18 + t["lit"] * .8 + (noise(t["p"] * 26, 751) - .5) * .34), "dark": dark_inside}
    for k in TYPES:
        out[k] = lambda t, s=SCALE[k], k=k: skin(t, s, k)
        out[k + "_glow"] = lambda t, g=GLOW[k]: glowing(t, g)
        out[k + "_cut"] = lambda t, s=SCALE[k]: sliced(t, s)
        out[k + "_half"] = lambda t, s=SCALE[k]: halved(t, s)
        out[k + "_hair"] = lambda t, s=SCALE[k]: woody(t, s)
        out[k + "_leaf"] = lambda t, s=SCALE[k] * .72: leafy(t, s)
    return out
