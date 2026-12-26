"""Il domatore in 3D, low-poly: la ricetta (docs/superpowers/specs/2026-12-26-domatore-3d-design.md).

    python3 tools/tamer_model.py                     sforna art/tamer/tamer.glb e tamer.png
    python3 tools/tamer_model.py --preview <file>    anche un foglio di foto da guardare
    python3 tools/tamer_model.py --check             solo i controlli

Forme, tessuto e movimenti si cambiano qui e si risforna: i file scritti non si ritoccano a
mano. Gli attrezzi sono in tools/model_core.py. Y in alto, guarda verso +Z, la sinistra è +X.
"""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

from model_core import (Model, Texels, axis_rot, hexes, noise, ramp, rot, smooth, snapshot, write_glb)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "tamer")
ATLAS = 384
DENSITY = 86.0       # pixel di tessuto per unità di gioco
FPS = 24
MAX_TRIANGLES = 2500

# --- Colori: dal più scuro al più chiaro. Niente viola né rosa. ------------------------------
COAT = hexes("2f3b4a 5b6a78 8f999c c9c5b6 ebe4d0 fffaea")
LINING = hexes("35190a 6b3a10 a5681a d2962c")
SCARF = hexes("6a3208 b06810 e8a21a ffc832 ffe884")
PANTS = hexes("0a0e18 151c2c 232e42 384860 566a84")
LEATHER = hexes("1a0e0a 3a2016 643a24 94603a c8935c")
SHIRT = hexes("0e1518 1d2b30 32484c 527070")
SKIN = hexes("6e3826 ad6644 dd9c6e f6c898 ffe2bc")
HAIR = hexes("070a14 121a2e 22304e 3c5480 6c92bc")
BRASS = hexes("3b2a12 8a6424 d4a83e fff0b0")
INK = np.array([14, 14, 22], float)

# --- Lo scheletro ----------------------------------------------------------------------------
ARM = np.array([0.60, -0.80, 0.0])
SHOULDER = np.array([0.176, 1.314, -0.005])
UPPER, FORE = 0.27, 0.25
ELBOW = SHOULDER + ARM * UPPER
WRIST = ELBOW + ARM * FORE
TAIL_TOP = np.array([0.100, 1.440, -0.105])
TAIL_WAY = np.array([0.50, -0.80, -0.40]) / np.linalg.norm([0.50, -0.80, -0.40])
TAIL_STEP = 0.17
SHORT_TOP = np.array([0.082, 1.425, -0.112])
SHORT_WAY = np.array([0.40, -0.86, -0.22]) / np.linalg.norm([0.40, -0.86, -0.22])


def mirror(p):
    return np.asarray(p, float) * (-1, 1, 1)


def bones():
    out = [("hips", None, (0, 0.92, 0)), ("spine", "hips", (0, 1.02, 0)), ("chest", "spine", (0, 1.17, 0)),
           ("neck", "chest", (0, 1.41, -0.01)), ("head", "neck", (0, 1.475, 0))]
    for side, f in (("L", lambda p: np.asarray(p, float)), ("R", mirror)):
        out += [("arm" + side, "chest", f(SHOULDER)), ("fore" + side, "arm" + side, f(ELBOW)), ("hand" + side, "fore" + side, f(WRIST)),
                ("thigh" + side, "hips", f((0.095, 0.88, 0))), ("shin" + side, "thigh" + side, f((0.105, 0.475, 0.01))),
                ("foot" + side, "shin" + side, f((0.110, 0.095, -0.015))),
                ("back" + side, "spine", f((0.09, 0.98, -0.11))), ("backlow" + side, "back" + side, f((0.13, 0.70, -0.20))),
                ("front" + side, "spine", f((0.15, 0.98, 0.05))), ("frontlow" + side, "front" + side, f((0.21, 0.70, 0.09)))]
    parent = "chest"
    for k in range(4):
        out.append(("tail%d" % k, parent, TAIL_TOP + TAIL_WAY * TAIL_STEP * k))
        parent = "tail%d" % k
    parent = "chest"
    for k in range(2):
        out.append(("short%d" % k, parent, SHORT_TOP + SHORT_WAY * TAIL_STEP * k))
        parent = "short%d" % k
    return out


# --- Le forme --------------------------------------------------------------------------------
def ring(center, rx, rz, n, start=0.0, square=1.0):
    """Un giro attorno all'asse Y: parte da davanti e va verso la sinistra di lui (+X)."""
    a = np.radians(start) + np.arange(n) * 2 * np.pi / n
    s, c = np.sin(a), np.cos(a)
    return np.stack([center[0] + rx * np.sign(s) * np.abs(s) ** square, np.full(n, center[1]), center[2] + rz * np.sign(c) * np.abs(c) ** square], 1)


def tube(way, spots, n, start=0.0, front=(0, 0, 1)):
    """Giri attorno a una direzione: spots = (centro, larghezza, spessore davanti-dietro)."""
    way = np.asarray(way, float)
    side = np.cross(way, front)
    side /= np.linalg.norm(side)
    ahead = np.cross(side, way)
    a = np.radians(start) + np.arange(n) * 2 * np.pi / n
    return np.array([[np.asarray(c, float) - side * wide * np.sin(t) + ahead * deep * np.cos(t) for t in a] for c, wide, deep in spots])


def blend(levels, x):
    """levels: [(quota, {osso: peso})] dal basso in alto."""
    if x <= levels[0][0]:
        return dict(levels[0][1])
    for (y0, a), (y1, b) in zip(levels, levels[1:]):
        if x <= y1:
            t = (x - y0) / (y1 - y0)
            out = {k: v * (1 - t) for k, v in a.items()}
            for k, v in b.items():
                out[k] = out.get(k, 0) + v * t
            return out
    return dict(levels[-1][1])


BODY = [(0.90, {"hips": 1}), (1.00, {"hips": .4, "spine": .6}), (1.10, {"spine": 1}), (1.22, {"chest": 1})]


def build():
    m = Model(bones(), DENSITY, ATLAS)

    # Gambe e stivali.
    for side in "LR":
        f = (lambda p: p) if side == "L" else (lambda p: p * (-1, 1, 1))
        flip = side == "R"
        leg = [ring((0.085, 0.93, -0.005), .100, .108, 8, 22.5), ring((0.098, 0.80, 0.0), .094, .102, 8, 22.5),
               ring((0.102, 0.64, 0.008), .080, .088, 8, 22.5), ring((0.106, 0.52, 0.018), .070, .080, 8, 22.5),
               ring((0.108, 0.44, 0.012), .068, .074, 8, 22.5), ring((0.110, 0.36, 0.0), .066, .070, 8, 22.5)]
        w = [(0.40, {"shin" + side: 1}), (0.475, {"shin" + side: .5, "thigh" + side: .5}), (0.55, {"thigh" + side: 1}),
             (0.84, {"thigh" + side: 1}), (0.95, {"hips": .7, "thigh" + side: .3})]
        leg = np.array([f(r) for r in leg])
        m.sheet("leg" + side, leg, lambda r, c, g=leg, w=w: blend(w, g[r, c, 1]), True, flip, paint="pants")
        boot = [ring((0.110, 0.435, 0.004), .092, .096, 8, 22.5), ring((0.110, 0.385, 0.002), .084, .088, 8, 22.5),
                ring((0.110, 0.25, -0.008), .070, .078, 8, 22.5), ring((0.110, 0.13, -0.012), .062, .074, 8, 22.5)]
        boot = np.array([f(r) for r in boot])
        m.sheet("boot" + side, boot, lambda r, c, g=boot: blend([(0.08, {"foot" + side: .5, "shin" + side: .5}), (0.16, {"shin" + side: 1})], g[r, c, 1]), True, flip, paint="boot")
        # Il piede: giri che vanno dal tallone alla punta.
        foot = []
        for z, wide, low, high in ((-0.105, .048, 0.0, .13), (-0.055, .064, 0.0, .165), (0.02, .066, 0.0, .165), (0.085, .074, 0.0, .108), (0.145, .070, 0.0, .084), (0.185, .040, 0.012, .058)):
            foot.append([(0.112 + wide * x, low + (high - low) * y, z) for x, y in ((0, 1), (-.72, .86), (-1, .28), (-.94, 0), (.94, 0), (1, .28), (.72, .86))])
        foot = np.array([f(np.array(r)) for r in foot])
        m.sheet("foot" + side, foot, lambda r, c: {"foot" + side: 1}, True, flip, paint="foot")
        for r, toe in ((0, False), (5, True)):
            cap = np.array([foot[r], np.repeat(foot[r].mean(axis=0)[None], 7, 0)])
            m.sheet("cap", cap, lambda r, c: {"foot" + side: 1}, True, flip != toe, paint="toe" if toe else "sole")

    # Il corpo sotto il cappotto: camicia, cintura.
    trunk = [ring((0, 1.41, -0.005), .070, .066, 8, 22.5), ring((0, 1.34, 0.0), .135, .092, 8, 22.5), ring((0, 1.24, 0.008), .160, .112, 8, 22.5),
             ring((0, 1.12, 0.004), .134, .098, 8, 22.5), ring((0, 1.00, 0.0), .132, .102, 8, 22.5), ring((0, 0.90, 0.0), .160, .116, 8, 22.5), ring((0, 0.82, 0.0), .10, .085, 8, 22.5)]
    m.sheet("trunk", trunk, lambda r, c: blend(BODY, trunk[r][c, 1]), True, density=.8, paint="shirt")
    belt = [ring((0, 1.005, 0.0), .150, .114, 10, 18), ring((0, 0.940, 0.0), .160, .122, 10, 18)]
    m.sheet("belt", belt, lambda r, c: {"hips": .6, "spine": .4}, True, paint="belt")
    box(m, (0.0, 0.972, 0.128), (.034, .036, .016), {"hips": .6, "spine": .4}, "buckle", density=1.6)
    box(m, (0.118, 0.925, 0.098), (.042, .052, .030), {"hips": .7, "frontL": .3}, "pouch", turn=38)
    box(m, (-0.112, 0.915, 0.102), (.036, .044, .028), {"hips": .7, "frontR": .3}, "pouch", turn=-36)

    coat(m)
    sleeves(m)
    scarf(m)
    head(m)
    m.finish()
    return m


def box(m, center, half, weights, paint, turn=0.0, density=1.0):
    r = axis_rot((0, 1, 0), turn)
    hx, hy, hz = half
    rows = []
    for y, k in ((hy, 0.0), (hy, .82), (hy * .72, 1), (-hy, .92), (-hy, 0.0)):
        rows.append([np.asarray(center) + r @ np.array((hx * k * sx, y, hz * k * sz)) for sx, sz in ((-1, 1), (1, 1), (1, -1), (-1, -1))])
    m.sheet("box", rows, lambda r_, c: weights, True, density=density, paint=paint)


# Il cappotto: due metà che si toccano sulla schiena fino alla vita, poi uno spacco. Righe:
# quota, larghezza, profondità, centro in z, apertura davanti (gradi), spacco dietro (gradi).
COAT_ROWS = [(1.415, .080, .078, -.012, 34, 0), (1.402, .140, .098, -.010, 28, 0), (1.366, .212, .112, -.006, 24, 0), (1.23, .196, .134, -.002, 22, 0),
             (1.09, .162, .120, 0, 24, 0), (0.98, .160, .126, 0, 28, 0), (0.84, .206, .172, -.006, 34, 1.5), (0.66, .258, .228, -.016, 40, 5), (0.46, .306, .284, -.028, 46, 8), (0.31, .336, .318, -.036, 49, 10)]
COAT_COLUMNS = 7


def coat_point(row, t, left, inset=0.0):
    y, rx, rz, cz, opening, slit = COAT_ROWS[row]
    a = np.radians(opening + (180 - slit - opening) * t)
    # Le pieghe grosse sono forma, non solo pittura: crescono verso l'orlo.
    wave = 1 + smooth(0.95, 0.35, y) * 0.075 * np.cos(t * np.pi * 5.0 + 0.5) - inset / max(rx, rz)
    s, c = np.sin(a), np.cos(a)
    x = rx * wave * np.abs(s) ** .86
    z = cz + rz * wave * np.sign(c) * np.abs(c) ** .92
    if y < 0.5:
        y = y + 0.022 * np.cos(t * np.pi * 5.0) - 0.05 * t * smooth(0.5, 0.3, y)
    return np.array((x if left else -x, y, z))


def coat_weights(row, t, side):
    y = COAT_ROWS[row][0]
    if y >= 1.0:
        w = blend(BODY, y)
        if y > 1.2:
            pull = 0.30 * np.exp(-((t - .45) / .22) ** 2) * smooth(1.18, 1.34, y) * smooth(1.42, 1.36, y)
            w = {k: v * (1 - pull) for k, v in w.items()}
            w["arm" + side] = pull
        return w
    behind = smooth(0.30, 0.72, t)
    low = smooth(0.80, 0.58, y)
    hang = smooth(1.02, 0.86, y)
    w = {"spine": (1 - hang) * .5, "hips": (1 - hang) * .5}
    for name, k in (("back", behind), ("front", 1 - behind)):
        w[name + side] = hang * k * (1 - low)
        w[name + "low" + side] = hang * k * low
    return w


def coat(m):
    rows, cols = len(COAT_ROWS), COAT_COLUMNS
    for side in "LR":
        left = side == "L"
        ts = np.linspace(0, 1, cols)
        out = np.array([[coat_point(r, t, left) for t in ts] for r in range(rows)])
        inn = np.array([[coat_point(r, t, left, 0.014) for t in ts] for r in range(rows)])
        weigh = lambda r, c, side=side: coat_weights(r, ts[c], side)
        m.sheet("coat" + side, out, weigh, False, not left, paint="coat" + side)
        # La fodera si vede solo dalla vita in giù e sui bordi davanti.
        m.sheet("lining" + side, inn[4:, ::2], lambda r, c: weigh(r + 4, c * 2), False, left, density=.62, paint="lining")
        # Lo spessore dell'orlo.
        rim = [[out[r, 0] for r in range(2, rows)] + [out[-1, c] for c in range(1, cols)] + [out[r, -1] for r in range(rows - 2, 5, -1)],
               [inn[r, 0] for r in range(2, rows)] + [inn[-1, c] for c in range(1, cols)] + [inn[r, -1] for r in range(rows - 2, 5, -1)]]
        who = [(r, 0) for r in range(2, rows)] + [(rows - 1, c) for c in range(1, cols)] + [(r, cols - 1) for r in range(rows - 2, 5, -1)]
        m.sheet("rim" + side, rim, lambda r, c, who=who: weigh(*who[c]), False, not left, paint="rim")
        # Il risvolto: una lastra piegata in fuori lungo l'apertura.
        s = 1 if left else -1
        lapel = np.array([[(.052, 1.405, .078), (.100, 1.392, .070)], [(.070, 1.345, .112), (.142, 1.335, .106)],
                          [(.078, 1.265, .134), (.150, 1.235, .128)], [(.074, 1.150, .137), (.098, 1.135, .137)]]) * (s, 1, 1)
        m.sheet("lapel" + side, lapel, lambda r, c: blend(BODY, lapel[r, c, 1]), False, not left, paint="lapel")


def sleeves(m):
    at = lambda d: SHOULDER + ARM * d
    for side in "LR":
        f = (lambda p: p) if side == "L" else (lambda p: p * (-1, 1, 1))
        flip = side == "R"
        along = [(-0.02, {"chest": .7, "arm" + side: .3}), (0.05, {"arm" + side: 1}), (UPPER - .05, {"arm" + side: 1}),
                 (UPPER + .05, {"fore" + side: 1})]
        spots = [(-.030, .040, .060), (.015, .070, .080), (.08, .074, .080), (.17, .066, .070), (.255, .062, .067), (.30, .066, .070)]
        # Destra: manica lunga col polsino rivoltato. Sinistra: finisce nel guantone.
        spots += [(.38, .062, .066), (.440, .066, .070)] if side == "R" else [(.345, .062, .066)]
        g = np.array([f(r) for r in tube(ARM, [(at(d), a, b) for d, a, b in spots], 8, 22.5)])
        m.sheet("sleeve" + side, g, lambda r, c, s=spots, w=along: blend(w, s[r][0]), True, flip, paint="sleeve")
        if side == "R":
            spots = [(.410, .064, .068), (.400, .084, .088), (.488, .080, .084), (.488, .056, .058)]
            g = np.array([f(r) for r in tube(ARM, [(at(d), a, b) for d, a, b in spots], 8, 22.5)])
            m.sheet("cuff", g, lambda r, c: {"foreR": 1}, True, flip, paint="cuff")
            glove = [(.470, .050, .052), (.520, .044, .046)]
        else:
            # Il guantone da falconiere: largo al gomito, tre placche.
            spots = [(.325, .070, .074), (.305, .104, .108), (.390, .094, .098), (.392, .086, .090), (.450, .076, .080), (.452, .070, .074), (.525, .056, .060)]
            g = np.array([f(r) for r in tube(ARM, [(at(d), a, b) for d, a, b in spots], 8, 22.5)])
            m.sheet("gauntlet", g, lambda r, c, s=spots: blend([(.27, {"armL": .25, "foreL": .75}), (.34, {"foreL": 1})], s[r][0]), True, flip, density=1.25, paint="gauntlet")
            glove = [(.505, .050, .052), (.528, .046, .048)]
        # La mano: palmo e dita in due pezzi, più il pollice.
        k = 1.12 if side == "L" else 1.0
        hand = {"hand" + side: 1}
        inward = np.cross(ARM, (0, 0, 1))  # il palmo guarda la coscia
        curl = [(UPPER + FORE - .01, .030, .044, 0), (UPPER + FORE + .035, .034 * k, .054 * k, 0), (UPPER + FORE + .085, .032 * k, .056 * k, .006),
                (UPPER + FORE + .130, .026 * k, .050 * k, .024), (UPPER + FORE + .165, .020 * k, .040 * k, .050)]
        g = tube(ARM, [(at(d) + inward * bend, a, b) for d, a, b, bend in curl], 6, 30)
        g = np.concatenate([g, np.repeat(g[-1].mean(axis=0)[None, None], 6, 1)])
        g = np.array([f(r) for r in g])
        m.sheet("hand" + side, g, lambda r, c, w=hand: w, True, flip, density=1.3, paint="glove" + side)
        way = ARM * .72 + np.array((0, 0, .62)) + inward * .25
        way /= np.linalg.norm(way)
        root = at(UPPER + FORE + .022) + np.array((0, 0, .034))
        g = tube(way, [(root, .022, .020), (root + way * .045 * k, .021, .019), (root + way * .085 * k, .010, .010)], 4, 45, (0.3, 0.2, -1))
        g = np.array([f(r) for r in np.concatenate([g, np.repeat(g[-1].mean(axis=0)[None, None] + way * .006, 4, 1)])])
        m.sheet("thumb" + side, g, lambda r, c, w=hand: w, True, flip, density=1.2, paint="glove" + side)


def scarf(m):
    # Due giri attorno al collo, storti: quello sopra copre la bocca.
    for name, tilt, y, rx, rz, cz, thick, high in (("wrapB", -5, 1.432, .130, .120, -.004, .042, .044), ("wrapA", -7, 1.500, .112, .116, .008, .038, .050)):
        n = 10
        a = np.arange(n) * 2 * np.pi / n
        rows = []
        for ang in np.radians([95, 30, -35, -100, 170]):
            line = []
            for k, t in enumerate(a):
                fat = 1 + .16 * np.sin(k * 2.3 + (1 if name == "wrapA" else 0))
                r_out = np.cos(ang) * thick * fat
                p = np.array((np.sin(t) * (rx + r_out), np.sin(ang) * high * fat, np.cos(t) * (rz + r_out)))
                line.append(axis_rot((1, 0, .5), tilt) @ p + (0, y, cz))
            rows.append(line)
        rows.append(rows[0])
        w = {"chest": .45, "neck": .55} if name == "wrapB" else {"neck": .7, "head": .3}
        m.sheet(name, rows, lambda r, c, w=w: w, True, density=1.05, paint="scarf")
    # Le due code: strisce spesse che cadono dietro la spalla sinistra.
    for prefix, top, way, count, step, wides in (("tail", TAIL_TOP, TAIL_WAY, 4, TAIL_STEP, (.050, .074, .086, .094, .104, .092)),
                                                 ("short", SHORT_TOP, SHORT_WAY, 2, TAIL_STEP, (.046, .066, .078, .070))):
        across = np.cross(way, (0, 0, -1))
        across /= np.linalg.norm(across)
        thick = np.cross(across, way)
        n = len(wides)
        rows, spots = [], []
        for k, wide in enumerate(wides):
            d = step * count * k / (n - 1)
            c = top + way * d + thick * (.012 * np.sin(k * 1.9))
            e = .013 if k < n - 1 else .007
            rows.append([c - across * wide, c - across * wide * .3 + thick * e, c + across * wide * .4 + thick * e * .4, c + across * wide,
                         c + across * wide * .3 - thick * e, c - across * wide * .4 - thick * e * .4])
            spots.append(d)
        # La punta è tagliata storta e chiusa.
        rows[-1] = [p + way * (.055 * j / 3 if j <= 3 else .055 * (6 - j) / 3) for j, p in enumerate(rows[-1])]
        rows.append([(rows[-1][j] + rows[-1][(6 - j) % 6]) / 2 for j in range(6)])
        spots.append(spots[-1])

        def weigh(r, c, spots=spots, prefix=prefix, count=count):
            x = spots[r] / step - .5
            lo = int(np.clip(np.floor(x), 0, count - 1))
            hi = min(lo + 1, count - 1)
            t = float(np.clip(x - lo, 0, 1)) if x > 0 else 0.0
            w = {prefix + str(lo): 1 - t}
            w[prefix + str(hi)] = w.get(prefix + str(hi), 0) + t
            return w

        m.sheet(prefix, rows, weigh, True, paint="tailcloth")


HEAD_SCALE = 1.20


def grown(p):
    base = np.array((0, 1.452, -.005))
    return (np.asarray(p, float) - base) * HEAD_SCALE + base


def head(m):
    neck = [ring((0, 1.50, -.012), .052, .055, 8), ring((0, 1.36, -.012), .062, .062, 8)]
    m.sheet("neck", neck, lambda r, c: {"neck": 1} if r else {"head": 1}, True, density=.6, paint="skin")
    # Il viso: metà giro per livello (dal davanti alla nuca), poi specchiato. Angolo, raggio.
    levels = [(1.728, .030, .038, -.012, 0), (1.708, .064, .076, -.010, 0), (1.670, .086, .100, -.006, .000), (1.630, .090, .106, -.004, .004),
              (1.606, .088, .103, -.004, -.004), (1.582, .086, .102, -.003, .012), (1.556, .082, .100, -.001, .026), (1.544, .080, .099, 0, .008),
              (1.518, .072, .096, .002, .010), (1.490, .058, .090, .006, .008), (1.468, .036, .070, .012, 0)]
    n = 14
    rows = []
    for y, rx, rz, cz, nose in levels:
        a = np.arange(n) * 2 * np.pi / n + np.pi
        s, c = np.sin(a), np.cos(a)
        pts = np.stack([rx * np.sign(s) * np.abs(s) ** .84, np.full(n, y), cz + rz * np.sign(c) * np.abs(c) ** .80], 1)
        pts[n // 2, 2] += nose
        rows.append(grown(pts))
    m.sheet("face", rows, lambda r, c: {"head": 1}, True, density=2.2, paint="face")
    for s in (1, -1):
        ear = grown([[(.084 * s, 1.612, .000), (.106 * s, 1.618, -.020), (.084 * s, 1.606, -.030)], [(.084 * s, 1.556, .006), (.094 * s, 1.560, -.010), (.084 * s, 1.556, -.022)]])
        m.sheet("ear", ear, lambda r, c: {"head": 1}, False, s < 0, density=1.6, paint="skin")
    hair(m)


def hair(m):
    n = 10
    cap = []
    for y, rx, rz, cz, front in ((1.768, .018, .022, -.020, 0), (1.752, .064, .074, -.018, 0), (1.708, .094, .108, -.016, 0), (1.655, .101, .114, -.016, .0), (1.590, .099, .108, -.020, .055), (1.530, .080, .090, -.024, .12)):
        a = np.arange(n) * 2 * np.pi / n + np.pi
        s, c = np.sin(a), np.cos(a)
        z = cz + rz * c
        # Davanti la calotta si ferma alla fronte: più in basso rientra nel viso.
        z = np.where(c > .1, z - front * c, z)
        rows_x = rx * s * np.where(c > .55, .92, 1)
        cap.append(grown(np.stack([rows_x, np.full(n, y) + (.030 if y < 1.6 else 0) * np.clip(c, 0, 1), z], 1)))
    m.sheet("cap", cap, lambda r, c: {"head": 1}, True, density=1.3, paint="hair")
    # Le ciocche: lame a tre punte di sezione. (radice, direzione, lunghezza, larghezza, piega in giù)
    locks = [
        # Il ciuffo davanti: tutto da una parte, sull'occhio destro.
        ((.050, 1.738, .062), (.52, -.40, .72), .120, .034, .42), ((.016, 1.746, .074), (.10, -.30, .92), .118, .036, .62), ((-.022, 1.744, .074), (-.34, -.34, .84), .150, .042, .50),
        ((-.060, 1.728, .056), (-.70, -.42, .54), .150, .040, .44), ((.078, 1.712, .036), (.80, -.50, .34), .112, .034, .40),
        # Le tempie.
        ((.092, 1.668, .004), (.66, -.72, .10), .112, .032, .16), ((-.092, 1.672, .002), (-.68, -.70, .08), .118, .032, .16),
        # Sopra e dietro: pettinati all'indietro dal vento.
        ((.044, 1.758, .012), (.34, .44, -.83), .150, .044, .10), ((-.030, 1.764, .022), (-.18, .52, -.84), .170, .046, .08), ((.006, 1.766, -.030), (.08, .34, -.94), .180, .048, .06),
        ((.080, 1.722, -.036), (.62, .16, -.77), .150, .042, .10), ((-.078, 1.726, -.032), (-.64, .20, -.74), .160, .044, .10),
        ((.040, 1.712, -.104), (.32, -.04, -.95), .160, .048, .10), ((-.040, 1.700, -.108), (-.34, -.10, -.93), .165, .050, .08),
        ((.066, 1.640, -.096), (.52, -.44, -.73), .130, .042, .04), ((-.066, 1.636, -.094), (-.52, -.46, -.72), .130, .042, .04)]
    for root, way, size, wide, bend in locks:
        root = grown(root)
        way = np.array(way) / np.linalg.norm(way)
        size, wide = size * HEAD_SCALE, wide * HEAD_SCALE
        out = root - grown((0, 1.655, -.015))
        out /= np.linalg.norm(out)
        side = np.cross(way, out)
        side /= np.linalg.norm(side)
        up = np.cross(side, way)
        up *= np.sign(up @ out) or 1
        rows = []
        for t, k in ((-.15, .80), (.30, 1.0), (.70, .60), (1.0, 0.0)):
            c = root + way * size * t + np.array((0, -1, 0)) * bend * size * max(t, 0) ** 2
            rows.append([c + up * wide * .42 * k, c - side * wide * k, c - up * wide * .22 * k, c + side * wide * k])
        rows = np.array(rows)
        turn = np.cross(rows[1, 1] - rows[1, 0], way) @ up
        m.sheet("lock", rows, lambda r, c: {"head": 1}, True, turn < 0, density=1.1, paint="hair")


# --- Il tessuto ------------------------------------------------------------------------------
def paint(m):
    tx = Texels(m)
    tx.occlusion()
    img = np.zeros((ATLAS, ATLAS, 3))
    for k, part in enumerate(m.parts):
        rows, cols = np.where(tx.part == k)
        if len(rows) == 0:
            continue
        t = dict(p=tx.p[rows, cols], n=tx.n[rows, cols], u=tx.u[rows, cols], v=tx.v[rows, cols], ao=tx.ao[rows, cols], rows=rows, cols=cols,
                 w=part["w"], h=part["h"], name=part["name"])
        # La luce dipinta: dall'alto, un po' davanti, e gli angoli riparati più scuri.
        t["lit"] = 0.50 + 0.26 * t["n"][:, 1] + 0.05 * t["n"][:, 2]
        t["dark"] = 0.35 + 0.65 * np.clip(t["ao"] * 1.12, 0, 1)
        img[rows, cols] = PAINTERS[part["paint"]](t)
    return np.clip(np.round(img), 0, 255).astype(np.uint8)


def folds(p, along, seed, sharp=2.2):
    """Pieghe di stoffa: righe storte, col bordo netto da una parte e morbido dall'altra."""
    q = p * along
    bend = noise(p * 5.0, seed) * 1.6
    x = noise(q + bend[:, None] * .55, seed + 1)
    y = noise(q * 1.9 + 7.3, seed + 2)
    f = np.abs(x - .5) * 2
    return np.clip(f ** (1 / sharp) * .75 + y * .25, 0, 1) - .62


def shade(t, scale, value, dither=.55):
    return ramp(scale, value * t["dark"], t["rows"], t["cols"], dither)


def line(color, base, mask, k=1.0):
    out = base.copy()
    out[mask] = out[mask] * (1 - k) + np.asarray(color, float) * k
    return out


def paint_coat(t):
    p, y = t["p"], t["p"][:, 1]
    # Dalla vita in giù pieghe lunghe che cadono; sopra, tese dalle spalle alla cintura.
    fall = folds(p, np.array((9, 1.3, 9)), 3)
    pull = folds(p, np.array((6, 9, 6)), 11)
    k = smooth(1.08, .92, y)
    v = .36 + t["lit"] * .74 + (fall * k * .92 + pull * (1 - k) * .52)
    v += .10 * smooth(.9, 1.3, y) - .20 * smooth(.55, .30, y)
    out = shade(t, COAT, v)
    edge = (1 - t["v"]) * t["h"]
    front = t["u"] * t["w"] if t["name"] == "coatL" else (1 - t["u"]) * t["w"]
    # Il fregio ocra lungo l'orlo e l'apertura.
    trim = ((edge > .030) & (edge < .056)) | ((front > .020) & (front < .040) & (y < 1.12))
    out = np.where(trim[:, None], shade(t, SCARF, .30 + t["lit"] * .55 + fall * .5), out)
    # Le cuciture: centro schiena, spalla.
    seam = (np.abs(p[:, 0]) < .007) & (p[:, 2] < 0) & (y > .86) & (y < 1.36)
    out = line(COAT[1], out, seam, .7)
    # La martingala dietro, coi due bottoni.
    strap = (np.abs(y - 1.0) < .026) & (p[:, 2] < -.05)
    out = np.where(strap[:, None], shade(t, LEATHER, .38 + t["lit"] * .5), out)
    out = line(COAT[0], out, (np.abs(y - .969) < .006) & (p[:, 2] < -.05), .6)
    for s in (1, -1):
        out = line(BRASS[2], out, (np.hypot(p[:, 0] - .075 * s, y - 1.0) < .013) & (p[:, 2] < 0))
    # Due anelli intrecciati sulla schiena: il legame.
    back = p[:, 2] < -.02
    dx, dy = p[:, 0], y - 1.190
    for cx, over in ((-.034, 1), (.034, -1)):
        r = np.hypot(dx - cx, dy)
        hole = (np.abs(dx) < .02) & (dy * over < 0)
        on = back & (np.abs(r - .054) < .0125) & ~hole
        out = np.where(on[:, None], shade(t, SCARF, .42 + t["lit"] * .55), out)
    for cx, over in ((-.034, 1), (.034, -1)):
        r = np.hypot(dx - cx, dy)
        on = back & (np.abs(r - .054) < .0125) & (np.abs(dx) < .02) & (dy * over < 0)
        other = np.abs(np.hypot(dx + cx, dy) - .054) < .0125
        out = np.where((on & ~other)[:, None], shade(t, SCARF, .42 + t["lit"] * .55), out)
    # Le tasche: una riga con la sua ombra.
    pocket = (np.abs(y - (.855 - np.abs(p[:, 0]) * .25)) < .009) & (np.abs(p[:, 0]) > .13) & (p[:, 2] > -.06) & (p[:, 2] < .12)
    return line(COAT[1], out, pocket, .85)


def paint_lining(t):
    f = folds(t["p"], np.array((9, 1.3, 9)), 3)
    return shade(t, LINING, .52 + t["lit"] * .35 + f * .5)


def paint_plain(scale, base, amount, along, seed):
    def go(t):
        return shade(t, scale, base + t["lit"] * .8 + folds(t["p"], np.array(along), seed) * amount)
    return go


def paint_lapel(t):
    out = shade(t, COAT, .42 + t["lit"] * .7)
    side = t["u"] if t["name"] == "lapelL" else 1 - t["u"]
    return np.where((side > .80)[:, None] | (t["v"] > .94)[:, None], shade(t, SCARF, .45 + t["lit"] * .4), out)


def paint_sleeve(t):
    d = t["v"] * t["h"]
    # Al gomito la stoffa si ammucchia.
    crush = folds(np.stack([t["p"][:, 0] * 4, d * 26, t["p"][:, 2] * 7], 1), np.ones(3), 31)
    near = np.exp(-((d - .30) / .11) ** 2)
    v = .30 + t["lit"] * .78 + crush * (.40 + .50 * near)
    out = shade(t, COAT, v)
    return line(COAT[1], out, np.abs(d - .062) < .006, .55)


def paint_cuff(t):
    out = shade(t, COAT, .40 + t["lit"] * .75)
    return np.where(((t["v"] > .36) & (t["v"] < .52))[:, None], shade(t, SCARF, .4 + t["lit"] * .5), out)


def paint_pants(t):
    y = t["p"][:, 1]
    f = folds(t["p"], np.array((8, 6, 8)), 41)
    knee = np.exp(-((y - .50) / .07) ** 2) * (t["p"][:, 2] > .03)
    return shade(t, PANTS, .22 + t["lit"] * .62 + f * .62 + knee * .22)


def leather(t, seed, base=.30):
    p = t["p"]
    wear = noise(p * 34, seed) * .5 + noise(p * 13, seed + 1) * .5
    return base + t["lit"] * .62 + (wear - .5) * .42


def paint_boot(t):
    y = t["p"][:, 1]
    v = leather(t, 51)
    out = shade(t, LEATHER, v + .18 * (y > .395))
    for at in (.33, .20):
        d = np.abs(y - at)
        out = line(LEATHER[0], out, d < .020, .75)
        out = np.where((d < .012)[:, None], shade(t, LEATHER, v + .22), out)
        out = line(BRASS[2], out, (d < .014) & (np.abs(np.abs(t["p"][:, 0]) - .165) < .02) & (np.abs(t["p"][:, 2]) < .03))
    return line(LEATHER[0], out, np.abs(y - .392) < .007, .8)


def paint_foot(t):
    y = t["p"][:, 1]
    out = shade(t, LEATHER, leather(t, 55, .40) + .16 * (t["p"][:, 2] > .10))
    out = line(LEATHER[0], out, y < .026)
    return line(LEATHER[3], out, (np.abs(y - .034) < .007), .5)


def paint_shirt(t):
    x, y = t["p"][:, 0], t["p"][:, 1]
    out = shade(t, SHIRT, .28 + t["lit"] * .62 + folds(t["p"], np.array((9, 7, 9)), 61) * .5)
    front = t["p"][:, 2] > 0
    out = line(SHIRT[0], out, front & (np.abs(x) < .008), .8)
    for k in range(4):
        out = line(BRASS[2], out, front & (np.hypot(x - .016, y - 1.30 + k * .075) < .010))
    return out


def paint_belt(t):
    v = t["v"]
    out = shade(t, LEATHER, leather(t, 65, .28))
    out = line(LEATHER[0], out, (v < .16) | (v > .86), .6)
    return line(BRASS[2], out, (np.abs(v - .5) < .10) & (np.mod(t["u"] * t["w"], .052) < .014), .9)


def paint_buckle(t):
    out = shade(t, BRASS, .45 + t["lit"] * .7)
    return line(LEATHER[0], out, (np.abs(t["p"][:, 0]) < .014) & (np.abs(t["p"][:, 1] - .968) < .014))


def paint_pouch(t):
    y = t["p"][:, 1]
    middle = (y.max() + y.min()) / 2
    out = shade(t, LEATHER, leather(t, 71, .36))
    out = line(LEATHER[0], out, np.abs(y - middle - .008) < .006, .85)
    return line(BRASS[3], out, (np.abs(y - middle + .004) < .009) & (np.abs(t["u"] - .125) < .035))


def paint_gauntlet(t):
    d = t["v"] * t["h"]
    v = leather(t, 81, .30)
    out = shade(t, LEATHER, v)
    # L'orlo di ogni placca prende luce, sotto resta il buio.
    for at in (.030, .118, .186):
        out = line(LEATHER[4], out, np.abs(d - at) < .006, .8)
    for at in (.106, .176):
        out = line(LEATHER[0], out, np.abs(d - at) < .007, .85)
    around = np.mod(t["u"] * 8, 1)
    out = line(BRASS[2], out, (np.abs(d - .052) < .009) & (np.abs(around - .5) < .16))
    stitch = (np.abs(d - .085) < .005) & (np.mod(t["u"] * t["w"], .030) < .017)
    return line(SCARF[3], out, stitch, .9)


def paint_glove(scale, base):
    def go(t):
        out = shade(t, scale, leather(t, 91, base))
        # Le dita: righe scure dal palmo alle punte.
        if t["name"].startswith("hand"):
            fingers = (t["v"] > .50) & (np.abs(np.mod(t["p"][:, 2] / .026 + .5, 1) - .5) < .13)
            out = line(scale[0], out, fingers, .7)
        return out
    return go


def paint_scarf(t):
    p = t["p"]
    a = np.arctan2(p[:, 0], p[:, 2])
    # Pieghe che girano col collo, un po' in diagonale.
    wrap = noise(np.stack([np.sin(a) * 1.7, np.cos(a) * 1.7, p[:, 1] * 34 + a * .9], 1), 101)
    f = np.abs(wrap - .5) * 2
    return shade(t, SCARF, .40 + t["lit"] * .62 + (f ** .5 - .62) * .85, .4)


def paint_tail(t):
    p = t["p"]
    f = folds(np.stack([t["u"] * 5.0, t["v"] * 2.2, np.zeros(len(p))], 1), np.ones(3), 111)
    out = shade(t, SCARF, .46 + t["lit"] * .5 + f * .55 - .10 * t["v"])
    d = (1 - t["v"]) * t["h"]
    for at in (.085, .125):
        out = line(SCARF[0], out, np.abs(d - at) < .010, .85)
    return out


def paint_skin(t):
    return shade(t, SKIN, .30 + t["lit"] * .8)


def paint_hair(t):
    p = t["p"]
    if t["name"] == "lock":
        x, along = t["u"] * 14, t["v"]
    else:
        x, along = t["u"] * 40, t["v"]
    strand = noise(np.stack([x, along * 1.6, p[:, 0] * 9], 1), 121)
    shine = np.exp(-((p[:, 1] - 1.752) / .035) ** 2) * .34
    v = .08 + t["lit"] * .48 + (strand - .5) * .95 + shine + .22 * along * (t["name"] == "lock")
    return shade(t, HAIR, v, .28)


def paint_face(t):
    base = np.array((0, 1.452, -.005))
    q = (t["p"] - base) / HEAD_SCALE + base
    x, y, z = q[:, 0], q[:, 1], q[:, 2]
    v = .40 + t["lit"] * .62
    v -= .20 * smooth(1.655, 1.70, y)                      # l'ombra dei capelli sulla fronte
    v -= .20 * np.exp(-((y - 1.612) / .012) ** 2) * smooth(.012, .020, np.abs(x)) * smooth(.066, .054, np.abs(x)) * (z > 0)   # l'orbita
    v += .16 * np.exp(-(x / .008) ** 2) * (y > 1.55) * (y < 1.61)        # il dorso del naso
    v -= .18 * np.exp(-((np.abs(x) - .016) / .007) ** 2) * (y > 1.545) * (y < 1.60)
    v -= .10 * smooth(.05, .085, np.abs(x))
    out = ramp(SKIN, v * (.55 + .45 * t["dark"]), t["rows"], t["cols"], .35)
    front = z > .02
    ax = np.abs(x)
    # Gli occhi: taglio affilato, iride ambra, luce bianca. Mai rossi.
    lid = 1.6060 + (ax - .018) * .22
    low = 1.5865 + (ax - .036) * .20
    eye = front & (ax > .015) & (ax < .055) & (y < lid) & (y > low)
    out = line((238, 236, 226), out, eye)
    iris = eye & (np.abs(ax - .033) < .0105)
    out = line((176, 100, 16), out, iris)
    out = line((255, 196, 60), out, iris & (y < 1.5925))
    out = line(INK, out, eye & (np.abs(ax - .033) < .0045) & (y > 1.5875))
    out = line((255, 255, 255), out, eye & (np.abs(x - np.sign(x) * .033 + .0065) < .0030) & (np.abs(y - 1.6000) < .0032))
    out = line(INK, out, front & (ax > .012) & (ax < .060) & (np.abs(y - lid - .0010) < .0032))
    out = line(SKIN[0], out, front & (ax > .022) & (ax < .050) & (np.abs(y - low + .0018) < .0020), .55)
    # Le sopracciglia: decise, più basse verso il naso, staccate dall'occhio.
    brow = 1.6275 + (ax - .014) * .26 - np.maximum(ax - .046, 0) * .7
    out = line(HAIR[1], out, front & (ax > .013) & (ax < .062) & (np.abs(y - brow) < .0042))
    # Un graffio sulla guancia sinistra: ricordo di una creatura.
    for k in range(2):
        cut = front & (x > .040) & (x < .072) & (np.abs(y - (1.571 - k * .012) + (x - .056) * .5) < .0024)
        out = line(SKIN[1], out, cut, .9)
    return out


PAINTERS = dict(pants=paint_pants, boot=paint_boot, foot=paint_foot, sole=lambda t: np.tile(LEATHER[0], (len(t["u"]), 1)), toe=lambda t: shade(t, LEATHER, .52 + t["lit"] * .4), shirt=paint_shirt, belt=paint_belt,
                buckle=paint_buckle, pouch=paint_pouch, coatL=paint_coat, coatR=paint_coat, lining=paint_lining, rim=lambda t: shade(t, COAT, .55 + t["lit"] * .5),
                lapel=paint_lapel, sleeve=paint_sleeve, cuff=paint_cuff, gauntlet=paint_gauntlet, gloveL=paint_glove(LEATHER, .30),
                gloveR=paint_glove(PANTS, .34), scarf=paint_scarf, tailcloth=paint_tail, skin=paint_skin, face=paint_face, hair=paint_hair)


# --- I movimenti -----------------------------------------------------------------------------
ELBOW_L = np.cross(ARM, (0, 0, 1))
ELBOW_R = np.cross(mirror(ARM), (0, 0, 1))


class Pose(dict):
    """Una posa: turn(osso, x, y, z) in gradi, gli arti con le loro scorciatoie."""

    def turn(self, bone, x=0.0, y=0.0, z=0.0):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (rot(x, y, z) @ old[0], old[1])
        return self

    def move(self, bone, x=0.0, y=0.0, z=0.0):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (old[0], old[1] + (x, y, z))
        return self

    def arm(self, side, swing=0.0, close=22.0, bend=12.0, roll=0.0, wrist=0.0):
        """swing: avanti (+) o indietro; close: quanto è vicino al corpo; bend: gomito; roll: verso il petto."""
        s = 1 if side == "L" else -1
        self["arm" + side] = (axis_rot((0, 1, 0), -roll * s) @ rot(-swing, 0, -close * s), np.zeros(3))
        self["fore" + side] = (axis_rot(ELBOW_L if side == "L" else ELBOW_R, bend), np.zeros(3))
        self["hand" + side] = (axis_rot(ELBOW_L if side == "L" else ELBOW_R, wrist), np.zeros(3))
        return self

    def leg(self, side, swing=0.0, bend=0.0, foot=0.0, out=0.0):
        """swing: coscia avanti (+); bend: ginocchio; foot: punta in su (+); out: gambe larghe."""
        s = 1 if side == "L" else -1
        self["thigh" + side] = (rot(-swing, 0, out * s), np.zeros(3))
        self["shin" + side] = (rot(bend), np.zeros(3))
        self["foot" + side] = (rot(-foot, 0, -out * s), np.zeros(3))
        return self

    def cloth(self, back=0.0, front=0.0, side=0.0, low=0.5, twist=0.0):
        """Le falde: back = quella dietro si alza, front = quella davanti si apre in fuori."""
        for s, name in ((1, "L"), (-1, "R")):
            self["back" + name] = (rot(back + twist * s, 0, side * s), np.zeros(3))
            self["backlow" + name] = (rot(back * low + twist * s * .6, 0, side * s * low), np.zeros(3))
            self["front" + name] = (rot(front + twist * s, 0, side * s * 1.4), np.zeros(3))
            self["frontlow" + name] = (rot(front * low, 0, side * s * low), np.zeros(3))
        return self

    def tails(self, lift=0.0, wave=0.0, phase=0.0, sway=0.0, lag=.9):
        """La sciarpa: lift = quanto si alza dietro, wave = l'onda che la percorre."""
        for k in range(4):
            self["tail%d" % k] = (rot(lift * (.62 if k == 0 else .20) + wave * np.sin(phase - k * lag), 0, sway * np.sin(phase * 1.0 - k * lag + 1)), np.zeros(3))
        for k in range(2):
            self["short%d" % k] = (rot(lift * (.50 if k == 0 else .24) + wave * np.sin(phase + 1.3 - k * lag), 0, -sway * np.sin(phase - k * lag)), np.zeros(3))
        return self


def stance(p, wide=1.0):
    """In piedi, peso su una gamba: la posa di partenza."""
    p.turn("hips", 0, -14 * wide, -2)
    p.turn("spine", 2, 5, 2).turn("chest", -3, 7, 1)
    p.leg("L", 11 * wide, 9, 3, 7 * wide).leg("R", -7 * wide, 7, 1, 6 * wide)
    return p


def idle(t):
    b = np.sin(t * 2 * np.pi)
    late = np.sin(t * 2 * np.pi - .9)
    p = stance(Pose())
    p.turn("chest", -1.4 * b).turn("neck", 2 + .8 * b).turn("head", 1.0 * late - 2, 4 + 2 * late)
    p.arm("L", 6 + 1.5 * b, 8 + 1.5 * b, 34 + 2 * b, 6, 8).arm("R", -4 + 1.5 * b, 13 + 1.5 * b, 22 + 2 * b, 0, 10)
    p.cloth(3 + 1.6 * late, -2 - 1.0 * late, 2 + .8 * b)
    return p.tails(9, 5, t * 2 * np.pi, 5)


def run(t):
    a = t * 2 * np.pi
    p = Pose()
    p.turn("hips", 9, 9 * np.sin(a), 3 * np.cos(a)).move("hips", 0, 0, 0)
    p.turn("spine", 8, -7 * np.sin(a)).turn("chest", 7, -14 * np.sin(a)).turn("neck", -9).turn("head", -9, 11 * np.sin(a))
    for side, phase in (("L", a), ("R", a + np.pi)):
        s = np.sin(phase)
        # Il ginocchio si piega mentre la gamba torna avanti, il piede spinge dietro.
        fold = max(0.0, np.cos(phase)) ** .8 * 88 + 18 + 26 * max(0.0, -s) * .6
        p.leg(side, 12 + 47 * s, fold, 6 * s - 14 * max(0.0, -s), 2)
    for side, phase in (("L", a + np.pi), ("R", a)):
        s = np.sin(phase)
        p.arm(side, -4 + 50 * s, 12, 72 + 18 * s, 12, 6)
    beat = np.sin(2 * a - .8)
    p.cloth(38 + 7 * beat, 13 + 6 * np.sin(2 * a), 7 + 3 * beat, .42, 5 * np.sin(a - .7))
    return p.tails(56, 13, 2 * a, 9)


def run_lift(t):
    """Quanto è staccato da terra: due voli per giro."""
    return .055 * max(0.0, np.cos(2 * t * 2 * np.pi + .35))


def curve(t, keys):
    """Passaggi morbidi fra i momenti: keys = [(quando, valore)]."""
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t <= t1:
            return a + (b - a) * smooth(t0, t1, t)
    return keys[-1][1]


def order(t):
    """Si raccoglie e punta il guantone: 'là!'."""
    wind = curve(t, [(0, 0), (.22, 1), (.36, 0), (1, 0)])
    hit = curve(t, [(0, 0), (.22, 0), (.36, 1.08), (.46, 1), (.80, 1), (1, 0)])
    calm = 1 - min(1.0, max(wind, hit))
    shake = np.sin(t * 34) * hit * max(0, .60 - t) * 5
    p = Pose()
    p.turn("hips", 3 * hit, -14 * calm - 34 * wind + 24 * hit * -1, -2 * calm)
    p.turn("spine", 2 + 5 * hit - 5 * wind, 5 * calm - 12 * wind - 6 * hit).turn("chest", -3 + 3 * hit - 5 * wind, 7 * calm - 16 * wind - 10 * hit)
    p.turn("neck", 0, 14 * wind + 14 * hit).turn("head", -2 - 2 * hit, 4 * calm + 34 * wind + 26 * hit)
    p.leg("L", 11 * calm + 4 * wind + 36 * hit, 9 * calm + 20 * wind + 38 * hit, 3 * calm - 2 * hit, 7 + 3 * hit)
    p.leg("R", -7 * calm - 10 * wind - 31 * hit, 7 * calm + 26 * wind + 8 * hit, 1 + -14 * wind * .3 + 20 * hit, 6 + 3 * hit)
    p.arm("L", 6 * calm - 20 * wind + 86 * hit + shake, 8 * calm + 2 * wind - 20 * hit, 34 * calm + 104 * wind + 3 * hit, 6 * calm + 10 * wind + 14 * hit, 8 * calm - 10 * hit)
    p.arm("R", -4 * calm + 20 * wind - 34 * hit, 13 * calm + 6 * wind - 4 * hit, 22 * calm + 40 * wind + 50 * hit, 0, 10)
    blow = curve(t, [(0, 0), (.24, -.25), (.42, 1), (.62, .55), (.80, .35), (1, 0)])
    ripple = np.sin(t * 20) * blow
    p.cloth(3 + 34 * blow + 5 * ripple, -2 + 10 * blow, 2 + 7 * blow, .5, 4 * ripple)
    return p.tails(9 + 48 * blow, 5 + 10 * abs(blow), t * 2 * np.pi * 2, 5 + 4 * abs(blow))


def hit(t):
    """Colpito: si piega all'indietro e torna."""
    k = curve(t, [(0, 0), (.24, 1), (.42, .82), (1, 0)])
    c = 1 - k
    p = Pose()
    p.turn("hips", -11 * k, -14 * c + 16 * k, -2 * c)
    p.turn("spine", 2 * c - 13 * k, 5 * c + 8 * k).turn("chest", -3 * c - 12 * k, 7 * c + 14 * k, 6 * k).turn("neck", 14 * k).turn("head", 16 * k - 2, 4 * c - 18 * k, -8 * k)
    p.leg("L", 11 * c + 34 * k, 9 * c + 12 * k, 3 + 8 * k, 7).leg("R", -7 * c - 4 * k, 7 * c + 40 * k, 1 + 6 * k, 6 + 3 * k)
    p.arm("L", 6 * c + 42 * k, 8 * c - 14 * k, 34 * c + 54 * k, 6 + 20 * k, 8).arm("R", -4 * c - 20 * k, 13 * c - 46 * k, 22 * c + 38 * k, 0, 10)
    p.cloth(3 * c - 6 * k, -2 * c - 24 * k, 2 + 9 * k, .7)
    return p.tails(9 * c - 14 * k, 6, t * 6, 6)


def down(t):
    """A terra: cede sulle ginocchia, poi cade in avanti su un braccio."""
    knees = curve(t, [(0, 0), (.42, 1), (1, 1)])
    fall = curve(t, [(0, 0), (.40, .12), (.78, 1.03), (.88, 1), (1, 1)])
    c = 1 - max(knees, fall)
    p = Pose()
    p.turn("hips", 6 * knees * (1 - fall) + 84 * fall, -14 * c + 12 * fall, -2 * c + 8 * fall)
    p.turn("spine", 10 * knees - 6 * fall, 5 * c).turn("chest", 10 * knees - 10 * fall, 7 * c + 6 * fall).turn("neck", 14 * knees - 26 * fall).turn("head", 10 * knees - 18 * fall, 4 * c + 52 * fall)
    p.leg("L", 11 * c + 10 * knees * (1 - fall) + 26 * fall, 9 * c + 104 * knees * (1 - fall) + 44 * fall, -40 * knees, 7)
    p.leg("R", -7 * c - 6 * knees * (1 - fall) - 2 * fall, 7 * c + 92 * knees * (1 - fall) + 12 * fall, -44 * knees, 6)
    p.arm("L", 6 * c + 16 * knees + 122 * fall, 8 * c - 20 * fall, 34 * c + 30 * knees * (1 - fall) + 46 * fall, 6, 8)
    p.arm("R", -4 * c - 8 * fall, 13 * c - 14 * fall, 22 * c + 20 * knees, 0, 10)
    up = np.sin(np.clip((t - .30) / .55, 0, 1) * np.pi)
    p.cloth(3 * c + 34 * up - 4 * fall, -2 + 12 * knees * (1 - fall) - 14 * fall, 2 + 9 * fall, .5)
    return p.tails(9 * c + 66 * up - 58 * fall, 4 * (1 - fall), t * 8, 4 + 10 * fall)


def ride(t):
    """In sella: seduto, piegato in avanti, una mano alla presa e il cappotto al vento."""
    a = t * 2 * np.pi
    bounce = np.sin(a)
    late = np.sin(a - 1.0)
    p = Pose()
    p.move("hips", 0, .018 * bounce).turn("hips", 6 + 3 * late)
    p.turn("spine", 12 + 2 * late).turn("chest", 8 - 2 * bounce, -8).turn("neck", -10).turn("head", -10 + 2 * late, 6)
    p.leg("L", 74, 78, 8, 24).leg("R", 74, 78, 8, 24)
    p.arm("L", 44 + 3 * late, 14, 42, 8, 0).arm("R", -14 + 6 * late, -2, 58, 0, 10)
    p.cloth(36 + 7 * np.sin(2 * a), 62, 16 + 3 * late, .35, 3 * bounce)
    return p.tails(58, 13, 2 * a, 9)


# nome: (funzione, secondi, si ripete, coi piedi a terra)
CLIPS = {"idle": (idle, 2.4, True, True), "run": (run, 0.62, True, True), "order": (order, 1.15, False, True),
         "hit": (hit, 0.5, False, True), "down": (down, 1.1, False, True), "ride": (ride, 0.62, True, False)}


def pose_at(m, name, t):
    make, _seconds, _loop, grounded = CLIPS[name]
    p = make(t)
    if grounded:
        # Il punto più basso tocca terra (nella corsa si stacca due volte per giro).
        low = m.posed(p)[SOLID(m), 1].min()
        p.move("hips", 0, -low + (run_lift(t) if name == "run" else 0))
    return p


_solid = {}


def SOLID(m):
    """I punti che toccano terra: tutto tranne stoffa che pende e capelli."""
    if id(m) not in _solid:
        loose = {k for k, p in enumerate(m.parts) if p["name"].startswith(("coat", "lining", "rim", "tail", "short", "lock"))}
        _solid[id(m)] = np.array([q not in loose for q in m.part_of])
    return _solid[id(m)]


def bake_clips(m):
    clips = {}
    for name, (_make, seconds, loop, _g) in CLIPS.items():
        count = round(seconds * FPS)
        poses = [pose_at(m, name, k / count) for k in range(count + 1)]
        clips[name] = (poses, loop)
    return clips


# --- Controlli e file ------------------------------------------------------------------------
def checks(m, clips):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + text), None if ok else bad.append(text))
    say(len(m.tris) <= MAX_TRIANGLES, "triangoli: %d (al massimo %d)" % (len(m.tris), MAX_TRIANGLES))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    say(np.allclose(m.amounts.sum(axis=1), 1) and (m.amounts >= 0).all(), "ogni punto è legato alle ossa, pesi che fanno 1")
    p = m.pos[m.tris]
    area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
    say(area.min() > 1e-8, "nessun triangolo vuoto")
    say(m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))
    say(set(clips) == {"idle", "run", "order", "hit", "down", "ride"}, "i sei movimenti ci sono")
    for name, (poses, loop) in clips.items():
        first, last = m.posed(poses[0]), m.posed(poses[-1])
        if loop:
            say(np.abs(first - last).max() < 1e-6, "%s si ripete senza scatto" % name)
        if CLIPS[name][3]:
            low = min(m.posed(q)[SOLID(m), 1].min() for q in poses)
            say(low > -.002, "%s: niente sotto terra (il punto più basso è a %.3f)" % (name, low))
        steps = [np.abs(m.posed(b) - m.posed(a)).max() for a, b in zip(poses, poses[1:])]
        say(max(steps) < .45, "%s: nessun salto fra un fotogramma e l'altro (al più %.2f)" % (name, max(steps)))
    say(m.posed(clips["idle"][0][0])[:, 1].max() < 1.95, "alto %.2f" % m.posed(clips["idle"][0][0])[:, 1].max())
    return bad


def sheet_of(m, texture, path):
    shots = [("idle", .0, 25), ("idle", .0, 90), ("idle", .0, 205), ("order", .5, 40), ("order", .5, 150), ("run", .23, 60), ("run", .23, 160), ("run", .5, -60),
             ("hit", .2, 50), ("down", 1, 70), ("ride", .2, 60)]
    w, h = 330, 440
    tiles = [snapshot(m, texture, pose_at(m, n, t), a, 14, w, h) for n, t, a in shots]
    tiles.append(snapshot(m, texture, pose_at(m, "idle", 0), 25, 14, w, h, wire=True))
    rows = [np.concatenate(tiles[k:k + 6], 1) for k in range(0, 12, 6)]
    Image.fromarray(np.concatenate(rows, 0)).save(path)


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    m = build()
    clips = bake_clips(m)
    bad = checks(m, clips)
    if args.check and not args.preview:
        sys.exit(1 if bad else 0)
    texture = paint(m)
    if args.preview:
        sheet_of(m, texture, args.preview)
        Image.fromarray(texture).resize((1024, 1024), 0).save(os.path.splitext(args.preview)[0] + "_tessuto.png")
    if bad:
        sys.exit("Un controllo non passa: non scrivo niente.")
    if args.check:
        return
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, "tamer.png"), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, "tamer.glb")
    write_glb(path, m, data.getvalue(), clips, FPS)
    print("Scritti art/tamer/tamer.glb e tamer.png, impronta %s" % hashlib.sha256(open(path, "rb").read()).hexdigest()[:12])


if __name__ == "__main__":
    main()
