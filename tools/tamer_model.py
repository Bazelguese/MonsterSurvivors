"""Il domatore in 3D, low-poly: la ricetta (docs/superpowers/specs/2026-12-26-domatore-3d-design.md).

    python3 tools/tamer_model.py                     sforna i tre aspetti (modello, tessuto e ritratto) in art/tamer/
    python3 tools/tamer_model.py --look hood         uno solo: hood, hat o bare
    python3 tools/tamer_model.py --preview <file>    anche un foglio di foto da guardare
    python3 tools/tamer_model.py --check             solo i controlli

È la figura cupa del gioco (Davide, 2026-12-26): persona vera e non pupazzo, stoffa quasi nera,
sporca e strappata, un solo colore acceso. I tre aspetti cambiano solo la testa e le spalle; ne
resterà uno, quello che sceglie Davide.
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

from model_core import (Model, axis_rot, edged, hexes, noise, paint_model, ramp, smooth, snapshot, write_glb)
from tamer_moves import (ARM, CHAINS, CLIPS, COAT_JOINTS, COAT_SKIRT, FORE, GROUND_SHARE, RUN_SECONDS, RUN_SPEED, SHOULDER, SHORT_TOP, SHORT_WAY, TAIL_STEP, TAIL_TOP, TAIL_WAY, UPPER, bones, learn_soles, portrait_pose)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "tamer")
ATLAS = 384
DENSITY = 86.0       # pixel di tessuto per unità di gioco
FPS = 30
MAX_TRIANGLES = 2900

# Cappuccio, cappello, capo scoperto.
LOOKS = ("hood", "hat", "bare")
LOOK = "hood"
# Quanto è in ombra la mascella: con la sciarpa sta al buio, a collo nudo sembrerebbe una barba.
JAW = .46
TEMPLE = .24

# --- Colori: dal più scuro al più chiaro. Niente viola né rosa. ------------------------------
COAT = hexes("060708 0e1012 191c1f 282d30 3d4447 5c6464")
MUD = hexes("080706 14110e 221d18 342c24 4a3f33")
LINING = hexes("0c0605 1e0d09 39180f 5a2817")
SCARF = hexes("1f1004 4a2a0a 804f10 b0761c cf9c3a")
PANTS = hexes("07080a 101316 1b2024 2b3136 40474b")
LEATHER = hexes("090605 160f0b 291c15 432f23 664b37")
SHIRT = hexes("0a0c0c 161b1b 252c2b 3a4341")
SKIN = hexes("1c1512 43342c 75604f a68e78 c9b49a")
HAIR = hexes("050506 0d0e11 191b20 2c3037 4b5259")
BRASS = hexes("1f170b 4a3818 85682e b99a56")
INK = np.array([8, 8, 10], float)
EDGE = (226, 214, 190)     # il bordo chiaro dei ritratti
# Questo colore si accende da solo nell'ombra (il gioco non lo scurisce).
EMBER = np.array([255, 190, 84], float)
GLOWS = [EMBER]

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


def legs(m, thigh=1.0):
    """Gambe, stivali e piedi. Le suole stanno a terra: i movimenti li misurano su questi piedi.
    thigh = quanto è grossa la coscia (sotto un mantello chiuso dietro è più magra, se no lo buca)."""
    for side in "LR":
        f = (lambda p: p) if side == "L" else (lambda p: p * (-1, 1, 1))
        flip = side == "R"
        leg = [ring((0.070, 0.93, -0.003), .062 * thigh, .072 * thigh, 8, 22.5), ring((0.084, 0.80, 0.003), .068 * thigh, .076 * thigh, 8, 22.5),
               ring((0.099, 0.64, 0.008), .072 * thigh, .080 * thigh, 8, 22.5), ring((0.106, 0.52, 0.018), .070, .080, 8, 22.5),
               ring((0.108, 0.44, 0.012), .068, .074, 8, 22.5), ring((0.110, 0.36, 0.0), .066, .070, 8, 22.5)]
        w = [(0.40, {"shin" + side: 1}), (0.475, {"shin" + side: .5, "thigh" + side: .5}), (0.55, {"thigh" + side: 1}),
             (0.84, {"thigh" + side: 1}), (0.95, {"hips": .7, "thigh" + side: .3})]
        leg = np.array([f(r) for r in leg])
        m.sheet("leg" + side, leg, lambda r, c, g=leg, w=w: blend(w, g[r, c, 1]), True, flip, paint="pants")
        boot = [ring((0.110, 0.435, 0.004), .092, .096, 8, 22.5), ring((0.110, 0.385, 0.002), .084, .088, 8, 22.5),
                ring((0.110, 0.25, -0.008), .070, .078, 8, 22.5), ring((0.110, 0.13, -0.012), .062, .074, 8, 22.5)]
        boot = np.array([f(r) for r in boot])
        m.sheet("boot" + side, boot, lambda r, c, g=boot: blend([(0.08, {"foot" + side: .5, "shin" + side: .5}), (0.16, {"shin" + side: 1})], g[r, c, 1]), True, flip, paint="boot")
        foot(m, side)


def foot(m, side):
    """Il piede: giri che vanno dal tallone alla punta. Sempre questo: i movimenti ne misurano la suola."""
    f, flip = sided(side), side == "R"
    foot = []
    for z, wide, low, high in ((-0.105, .048, 0.0, .13), (-0.055, .064, 0.0, .165), (0.02, .066, 0.0, .165), (0.085, .074, 0.0, .108), (0.145, .070, 0.0, .084), (0.185, .040, 0.012, .058)):
        foot.append([(0.112 + wide * x, low + (high - low) * y, z) for x, y in ((0, 1), (-.72, .86), (-1, .28), (-.94, 0), (.94, 0), (1, .28), (.72, .86))])
    foot = np.array([f(np.array(r)) for r in foot])
    m.sheet("foot" + side, foot, lambda r, c: {"foot" + side: 1}, True, flip, paint="foot")
    for r, toe in ((0, False), (5, True)):
        cap = np.array([foot[r], np.repeat(foot[r].mean(axis=0)[None], 7, 0)])
        m.sheet("cap", cap, lambda r, c: {"foot" + side: 1}, True, flip != toe, paint="toe" if toe else "sole")


def trunk(m):
    """Il corpo sotto il cappotto: camicia, cintura."""
    shirt = [ring((0, 1.41, -0.005), .070, .066, 8, 22.5), ring((0, 1.34, 0.0), .135, .092, 8, 22.5), ring((0, 1.24, 0.008), .160, .112, 8, 22.5),
             ring((0, 1.12, 0.004), .134, .098, 8, 22.5), ring((0, 1.00, 0.0), .132, .102, 8, 22.5), ring((0, 0.90, 0.0), .146, .112, 8, 22.5), ring((0, 0.82, 0.0), .10, .085, 8, 22.5)]
    m.sheet("trunk", shirt, lambda r, c: blend(BODY, shirt[r][c, 1]), True, density=.8, paint="shirt")
    belt = [ring((0, 1.005, 0.0), .150, .114, 10, 18), ring((0, 0.940, 0.0), .160, .122, 10, 18)]
    m.sheet("belt", belt, lambda r, c: {"hips": .6, "spine": .4}, True, paint="belt")
    box(m, (0.0, 0.972, 0.128), (.034, .036, .016), {"hips": .6, "spine": .4}, "buckle", density=1.6)
    box(m, (0.118, 0.925, 0.098), (.042, .052, .030), {"hips": .7, "coatL00": .3}, "pouch", turn=38)
    box(m, (-0.112, 0.915, 0.102), (.036, .044, .028), {"hips": .7, "coatR00": .3}, "pouch", turn=-36)


def build():
    m = Model(bones(), DENSITY, ATLAS)
    legs(m)
    trunk(m)
    coat(m)
    sleeves(m)
    scarf(m)
    neck(m)
    if LOOK == "hood":
        face(m)
        hood(m)
        mantle(m)
    elif LOOK == "hat":
        face(m)
        hat(m)
        collar(m)
    else:
        face(m)
        ears(m)
        hair(m)
        collar(m)
    m.finish()
    m.solid = None
    learn_soles(m)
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
             (1.09, .162, .120, 0, 24, 0)] + COAT_SKIRT
EMBLEM = True          # lo stemma del domatore sulla schiena del cappotto
WAIST = len(COAT_ROWS) - len(COAT_SKIRT)
COAT_COLUMNS = 9
# Quanto manca all'orlo, colonna per colonna: strappato, diverso fra destra e sinistra.
TORN = {True: (.02, .10, .00, .07, .13, .03, .09, .00, .06), False: (.08, .00, .06, .12, .02, .10, .01, .08, .03)}


def coat_point(row, t, left, inset=0.0):
    y, rx, rz, cz, opening, slit = COAT_ROWS[row]
    a = np.radians(opening + (180 - slit - opening) * t)
    # Le pieghe grosse sono forma, non solo pittura: crescono verso l'orlo.
    wave = 1 + smooth(0.95, 0.35, y) * 0.075 * np.cos(t * np.pi * 5.0 + 0.5) - inset / max(rx, rz)
    s, c = np.sin(a), np.cos(a)
    x = rx * wave * np.abs(s) ** .86
    z = cz + rz * wave * np.sign(c) * np.abs(c) ** .92
    if y < 0.5:
        y = y + TORN[left][int(round(t * (COAT_COLUMNS - 1)))] * smooth(0.42, 0.22, y) - 0.03 * t * smooth(0.5, 0.3, y)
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
    # Ogni punto segue le due file più vicine e, nella fila, il pezzo alla sua altezza.
    hang = smooth(0.985, 0.90, y)
    w = {"spine": (1 - hang) * .5, "hips": (1 - hang) * .5}
    chain = min(int(t * (CHAINS - 1)), CHAINS - 2)
    k = t * (CHAINS - 1) - chain
    down = row - WAIST
    links = [n for n, first in enumerate(COAT_JOINTS) if first <= down <= (COAT_JOINTS + (len(COAT_SKIRT) - 1,))[n + 1]]
    for c, part in ((chain, 1 - k), (chain + 1, k)):
        for n in links:
            w["coat%s%d%d" % (side, c, n)] = hang * part / len(links)
    return {bone: v for bone, v in w.items() if v > 1e-6}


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


def along(d):
    """Un punto lungo il braccio sinistro in riposo: d = quanto è lontano dalla spalla."""
    return SHOULDER + ARM * d


def sided(side):
    """Il braccio destro è il sinistro allo specchio."""
    return (lambda p: p) if side == "L" else (lambda p: p * (-1, 1, 1))


def cuffed(m, name, side, spots, weights, paint, density=1.0, n=8):
    """Un tubo attorno al braccio: spots = (quanto lontano dalla spalla, larghezza, spessore)."""
    f = sided(side)
    g = np.array([f(r) for r in tube(ARM, [(along(d), a, b) for d, a, b in spots], n, 180.0 / n)])
    m.sheet(name, g, lambda r, c: weights(spots[r][0]), True, side == "R", density=density, paint=paint)


SLEEVE = [(-.030, .040, .060), (.015, .070, .080), (.08, .074, .080), (.17, .066, .070), (.255, .062, .067), (.30, .066, .070)]


def sleeve(m, side, spots, paint="sleeve"):
    levels = [(-0.02, {"chest": .7, "arm" + side: .3}), (0.05, {"arm" + side: 1}), (UPPER - .05, {"arm" + side: 1}), (UPPER + .05, {"fore" + side: 1})]
    cuffed(m, "sleeve" + side, side, spots, lambda d: blend(levels, d), paint)


def cuff(m):
    """Il polsino rivoltato della manica destra."""
    cuffed(m, "cuff", "R", [(.410, .064, .068), (.400, .084, .088), (.488, .080, .084), (.488, .056, .058), (.476, .030, .040)], lambda d: {"foreR": 1}, "cuff")


def gauntlet(m):
    """Il guantone da falconiere: largo al gomito, tre placche."""
    cuffed(m, "gauntlet", "L", [(.325, .070, .074), (.305, .104, .108), (.390, .094, .098), (.392, .086, .090), (.450, .076, .080), (.452, .070, .074), (.525, .056, .060)],
           lambda d: blend([(.27, {"armL": .25, "foreL": .75}), (.34, {"foreL": 1})], d), "gauntlet", 1.25)


INWARD = np.cross(ARM, (0, 0, 1))  # il palmo guarda la coscia


def hand(m, side, k=1.0, paint=None):
    """La mano: palmo e dita in due pezzi, più il pollice."""
    f, flip = sided(side), side == "R"
    paint = paint or "glove" + side
    w = {"hand" + side: 1}
    curl = [(UPPER + FORE - .01, .030, .044, 0), (UPPER + FORE + .035, .034 * k, .054 * k, 0), (UPPER + FORE + .085, .032 * k, .056 * k, .006),
            (UPPER + FORE + .130, .026 * k, .050 * k, .024), (UPPER + FORE + .165, .020 * k, .040 * k, .050)]
    g = tube(ARM, [(along(d) + INWARD * bend, a, b) for d, a, b, bend in curl], 6, 30)
    g = np.concatenate([g, np.repeat(g[-1].mean(axis=0)[None, None], 6, 1)])
    g = np.array([f(r) for r in g])
    m.sheet("hand" + side, g, lambda r, c: w, True, flip, density=1.3, paint=paint)
    way = ARM * .72 + np.array((0, 0, .62)) + INWARD * .25
    way /= np.linalg.norm(way)
    root = along(UPPER + FORE + .022) + np.array((0, 0, .034))
    g = tube(way, [(root, .022, .020), (root + way * .045 * k, .021, .019), (root + way * .085 * k, .010, .010)], 4, 45, (0.3, 0.2, -1))
    g = np.array([f(r) for r in np.concatenate([g, np.repeat(g[-1].mean(axis=0)[None, None] + way * .006, 4, 1)])])
    m.sheet("thumb" + side, g, lambda r, c: w, True, flip, density=1.2, paint=paint)


def sleeves(m):
    # Destra: manica lunga col polsino rivoltato. Sinistra: finisce nel guantone.
    sleeve(m, "L", SLEEVE + [(.345, .062, .066)])
    gauntlet(m)
    hand(m, "L", 1.12)
    sleeve(m, "R", SLEEVE + [(.38, .062, .066), (.440, .066, .070)])
    cuff(m)
    hand(m, "R")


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


HEAD_SCALE = 1.06


def grown(p):
    base = np.array((0, 1.452, -.005))
    return (np.asarray(p, float) - base) * HEAD_SCALE + base


def neck(m):
    rows = [ring((0, 1.50, -.012), .052, .055, 8), ring((0, 1.36, -.012), .062, .062, 8)]
    m.sheet("neck", rows, lambda r, c: {"neck": 1} if r else {"head": 1}, True, density=.6, paint="skin")


# Il viso, giro per giro: quota, larghezza, profondità, centro in z, quanto sporge in mezzo (naso, bocca).
FACE_ROWS = [(1.728, .030, .038, -.012, 0), (1.708, .064, .076, -.010, 0), (1.670, .086, .100, -.006, .000), (1.630, .090, .106, -.004, .004),
             (1.606, .088, .103, -.004, -.004), (1.582, .083, .100, -.003, .014), (1.552, .076, .097, -.001, .027), (1.540, .074, .096, 0, .009),
             (1.514, .066, .093, .002, .010), (1.490, .058, .090, .006, .008), (1.468, .036, .070, .012, 0)]


def on_face(y, degrees):
    """Un punto della pelle (prima di `grown`) e da che parte guarda."""
    rows = np.array(FACE_ROWS)[::-1]
    rx, rz, cz = (np.interp(y, rows[:, 0], rows[:, k]) for k in (1, 2, 3))
    s, c = np.sin(np.radians(degrees)), np.cos(np.radians(degrees))
    p = np.array((rx * np.sign(s) * np.abs(s) ** .84, y, cz + rz * np.sign(c) * np.abs(c) ** .80))
    out = np.array((s / rx, 0, c / rz))
    return p, out / np.linalg.norm(out)


def face(m):
    n = 14
    rows = []
    for y, rx, rz, cz, nose in FACE_ROWS:
        a = np.arange(n) * 2 * np.pi / n + np.pi
        s, c = np.sin(a), np.cos(a)
        pts = np.stack([rx * np.sign(s) * np.abs(s) ** .84, np.full(n, y), cz + rz * np.sign(c) * np.abs(c) ** .80], 1)
        pts[n // 2, 2] += nose
        rows.append(grown(pts))
    m.sheet("face", rows, lambda r, c: {"head": 1}, True, density=2.2, paint="face")


def ears(m):
    for s in (1, -1):
        ear = grown([[(.084 * s, 1.612, .000), (.106 * s, 1.618, -.020), (.084 * s, 1.606, -.030)], [(.084 * s, 1.556, .006), (.094 * s, 1.560, -.010), (.084 * s, 1.556, -.022)]])
        m.sheet("ear", ear, lambda r, c: {"head": 1}, False, s < 0, density=1.6, paint="skin")


# Dove il cappuccio si stringe attorno al collo, arco per arco dalla fronte alla nuca: larghezza, quota, z.
GATHER = [(.056, 1.462, .086), (.082, 1.468, .046), (.094, 1.474, -.004), (.084, 1.482, -.054), (.052, 1.488, -.088), (.0, 1.490, -.098)]


def hood(m):
    """Il cappuccio: archi dalla fronte alla nuca, che in basso si stringono attorno al collo. L'ultimo è
    chiuso su sé stesso, una cucitura in mezzo alla schiena: dietro non resta nessun buco. Sotto, un giro di
    stoffa intero scende dentro il cappotto (la sciarpa ci si avvolge sopra)."""
    arches = [(.128, 1.605, .096, .138, .060), (.096, 1.608, .114, .152, .034), (.010, 1.612, .125, .158, .0), (-.075, 1.616, .116, .148, .0), (-.145, 1.608, .074, .104, .0), (-.182, 1.585, .0, .062, .0)]
    angles = np.radians([-140, -105, -70, -35, 0, 35, 70, 105, 140])
    outer, inner = [], []
    for k, ((z, y, rx, ry, over), (wide, low, deep)) in enumerate(zip(arches, GATHER)):
        for into, shrink in ((outer, 0.0), (inner, .012)):
            line = []
            peak = 1 + .10 * np.exp(-(angles / .5) ** 2)
            tight = lambda v: max(v - shrink, 0)
            back = 1 if shrink == 0 or k < 3 else .92
            for a, p in zip(angles, peak):
                line.append(np.array((tight(rx) * np.sin(a), y + (ry - shrink) * p * np.cos(a), z * back + over * np.cos(a))))
            # Dalla guancia in giù la stoffa va dritta verso il collo.
            for end, side in ((0, -1), (-1, 1)):
                foot = np.array((side * tight(wide), low, deep * back))
                line[end] = line[end + side * -1] * .42 + foot * .58 + (side * .010 * (k < 5), 0, 0)
                line.insert(0, foot) if side < 0 else line.append(foot)
            into.append(line)

    def weigh(r, c):
        t = float(smooth(1.47, 1.57, outer[r][c][1]))
        return {"head": t, "chest": (1 - t) * .25, "neck": (1 - t) * .75}

    m.sheet("hood", outer, weigh, False, True, paint="hood")
    m.sheet("hoodin", inner, weigh, False, False, density=.6, paint="dark")
    m.sheet("hoodrim", [outer[0], inner[0]], weigh, False, False, paint="hoodrim")
    n = 12
    folds_ = 1 + .05 * np.cos(np.arange(n) * 2.6)
    levels = [(1.500, .080, .086, -.004), (1.476, .098, .102, -.004), (1.448, .104, .104, -.008), (1.418, .094, .092, -.010), (1.380, .092, .086, -.012)]
    cowl = [ring((0, y, cz), rx * (folds_ if 0 < k < 4 else 1), rz * (folds_ if 0 < k < 4 else 1), n) + np.outer(np.cos(np.arange(n) * 2 * np.pi / n), (0, -.022 if k < 3 else 0, 0)) for k, (y, rx, rz, cz) in enumerate(levels)]
    m.sheet("cowl", cowl, lambda r, c: {"neck": (.8, .7, .5, .2, 0)[r], "chest": (.2, .3, .5, .8, 1)[r]}, True, paint="hood")


def mantle(m):
    """La mantellina strappata sulle spalle, sotto il cappuccio."""
    n = 13
    levels = [(1.430, .105, .100, -.008), (1.392, .190, .132, -.008), (1.325, .262, .160, -.010), (1.215, .290, .186, -.014), (1.110, .300, .204, -.020)]
    torn = (.03, .10, .0, .07, .02, .11, .03, .0, .08, .02, .10, .01, .06)
    ts = np.linspace(20, 340, n)
    rows = []
    for k, (y, rx, rz, cz) in enumerate(levels):
        a = np.radians(ts)
        wave = 1 + (.05 * np.cos(np.arange(n) * 2.4) if k >= 3 else 0)
        drop = np.array(torn) if k == 4 else np.zeros(n)
        rows.append(np.stack([rx * wave * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .8, y + drop, cz + rz * wave * np.cos(a)], 1))
    rows = np.array(rows)

    def weigh(r, c):
        x = rows[r, c, 0]
        pull = .52 * float(smooth(.10, .26, abs(x))) * float(smooth(1.42, 1.33, levels[r][0]))
        return {"chest": 1 - pull, "arm" + ("L" if x > 0 else "R"): pull}

    m.sheet("mantle", rows, weigh, False, False, paint="mantle")
    m.sheet("mantlein", rows[1:, ::2] * (.965, 1, .965), lambda r, c: weigh(r + 1, c * 2), False, True, density=.6, paint="lining")


def hat(m):
    """Il cappello a tesa larga, consumato: la tesa cade davanti e nasconde gli occhi."""
    n = 12
    a = np.arange(n) * 2 * np.pi / n + np.pi
    s, c = np.sin(a), np.cos(a)
    bent = .012 * np.cos(np.arange(n) * 2.7)

    def turn(rx, rz, y, front, side):
        # front: quanto scende davanti e dietro; side: quanto si alza ai lati.
        return grown(np.stack([rx * s, y - front * np.abs(c) ** 1.5 * (np.where(c > 0, 1, .6)) + side * np.abs(s) ** 2, -.012 + rz * c], 1))

    crown = [turn(0, .030, 1.799, 0, 0), turn(.004, .030, 1.800, 0, 0), turn(.052, .078, 1.812, .010, 0), turn(.078, .098, 1.790, .006, 0), turn(.101, .118, 1.668, 0, 0)]
    m.sheet("crown", crown, lambda r, c: {"head": 1}, True, paint="hat")
    brim = [turn(.100, .117, 1.672, 0, 0), turn(.175, .195, 1.666, .022, .006), turn(.250, .262, 1.655, .052, .034) + np.stack([bent * 0, bent, bent * 0], 1)]
    under = [brim[2] - (0, .012, 0), turn(.172, .192, 1.655, .022, .006), turn(.094, .110, 1.656, 0, 0)]
    m.sheet("brim", brim, lambda r, c: {"head": 1}, True, paint="hat")
    m.sheet("under", [brim[2]] + under, lambda r, c: {"head": 1}, True, density=.8, paint="dark", settled=True)
    band = [turn(.098, .1155, 1.704, 0, 0), turn(.1045, .1215, 1.672, 0, 0)]
    m.sheet("band", band, lambda r, c: {"head": 1}, True, paint="band")
    # Sotto, capelli corti e neri: solo la nuca.
    nape = [grown(ring((0, y, -.018), rx, rz, 8)) * (1, 1, 1) - (0, 0, back) for y, rx, rz, back in ((1.665, .092, .102, .010), (1.585, .088, .096, .016), (1.525, .070, .078, .022))]
    m.sheet("nape", nape, lambda r, c: {"head": 1}, True, density=.8, paint="hair")


def collar(m):
    """Il bavero alto, aperto davanti: chiude il collo da dietro."""
    for side in "LR":
        s = 1 if side == "L" else -1
        a = np.radians(np.linspace(52, 180, 6))
        rows = [np.stack([s * rx * np.sin(a), y - drop * np.cos(a), cz + rz * np.cos(a)], 1)
                for y, rx, rz, cz, drop in ((1.545, .196, .176, -.030, .045), (1.480, .188, .166, -.026, .030), (1.392, .150, .118, -.012, 0))]
        rows = np.array(rows)
        m.sheet("collar" + side, rows, lambda r, c: {"chest": .8, "neck": .2}, False, side == "R", paint="collar")
        m.sheet("collarin" + side, rows * (.95, 1, .95), lambda r, c: {"chest": .8, "neck": .2}, False, side == "L", density=.7, paint="lining")


def hair(m):
    """Neri, lunghi, bagnati: tirati indietro, con due ciocche cadute sul viso."""
    n = 12
    cap = []
    for y, rx, rz, cz, front in ((1.760, .018, .026, -.018, 0), (1.748, .064, .082, -.016, 0), (1.706, .094, .113, -.012, .004), (1.660, .100, .117, -.014, .030), (1.590, .098, .110, -.024, .095), (1.500, .088, .100, -.036, .15), (1.420, .082, .084, -.062, .17)):
        a = np.arange(n) * 2 * np.pi / n + np.pi
        s, c = np.sin(a), np.cos(a)
        z = np.where(c > .1, cz + rz * c - front * c, cz + rz * c)
        cap.append(grown(np.stack([rx * s * np.where(c > .4, .90, 1), np.full(n, y), z], 1)))
    # In fondo le punte sono disuguali, a ciocche.
    cap[-1][:, 1] += np.array((.000, .034, .008, .044, .016, .050, .0, .050, .020, .040, .004, .030))
    cap.insert(0, np.repeat(cap[0].mean(axis=0)[None] + (0, .003, 0), n, 0))  # chiusi in cima
    levels = [r[:, 1].mean() for r in cap]
    m.sheet("cap", cap, lambda r, c: {"head": 1} if levels[r] > 1.52 else {"head": .4, "neck": .3, "chest": .3}, True, density=1.3, paint="hair")
    # Le ciocche: strisce sottili posate sul viso (quota, gradi da davanti), dalla fronte alla guancia.
    for path, wide in ((((1.722, 8), (1.690, 22), (1.645, 34), (1.590, 41), (1.535, 40), (1.480, 30)), .016),
                       (((1.722, -12), (1.690, -30), (1.645, -46), (1.590, -54), (1.530, -54), (1.470, -44)), .019)):
        rows = []
        for k, (y, degrees) in enumerate(path):
            p, out = on_face(y, degrees)
            p = p + out * (.016, .013, .009, .008, .010, .014)[k]
            k_wide = wide * (.7, 1.1, 1.1, .95, .7, .08)[k]
            side = np.cross((0, 1, 0), out)
            rows.append(grown([p + side * k_wide - out * .004, p + out * .007, p - side * k_wide - out * .004, p - out * .006]))
        m.sheet("strand", rows, lambda r, c: {"head": 1}, True, density=1.3, paint="hair")


# --- Il tessuto ------------------------------------------------------------------------------
def paint(m, directions=72):
    return paint_model(m, PAINTERS, GLOWS, directions)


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


def wear(t):
    """Macchie e consumo, da 0 a 1: rovinano la stoffa senza un disegno."""
    p = t["p"]
    return np.clip(noise(p * 6.5, 201) * .6 + noise(p * 21, 202) * .4 - .42, 0, .5) * 2


def grime(t, base):
    """Il fango che sale dall'orlo, a chiazze."""
    p, y = t["p"], t["p"][:, 1]
    up = .20 + .34 * noise(p * (5, 1.5, 5), 211) + .08 * noise(p * 24, 212)
    k = smooth(up + .16, up - .16, y)
    mud = shade(t, MUD, .30 + t["lit"] * .45 + noise(p * 15, 213) * .34)
    # Niente bordo netto: le chiazze si diradano salendo.
    return np.where((k > .12 + .76 * noise(p * 42, 214))[:, None], mud, base)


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
    v += .08 * smooth(.9, 1.3, y) - wear(t) * .30
    out = grime(t, shade(t, COAT, v))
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
    back = (p[:, 2] < -.02) & EMBLEM
    dx, dy = p[:, 0], y - 1.190
    for cx, over in ((-.034, 1), (.034, -1)):
        r = np.hypot(dx - cx, dy)
        hole = (np.abs(dx) < .02) & (dy * over < 0)
        on = back & (np.abs(r - .054) < .0125) & ~hole
        out = np.where(on[:, None], shade(t, BRASS, .46 + t["lit"] * .55 - wear(t) * .8), out)
    for cx, over in ((-.034, 1), (.034, -1)):
        r = np.hypot(dx - cx, dy)
        on = back & (np.abs(r - .054) < .0125) & (np.abs(dx) < .02) & (dy * over < 0)
        other = np.abs(np.hypot(dx + cx, dy) - .054) < .0125
        out = np.where((on & ~other)[:, None], shade(t, BRASS, .46 + t["lit"] * .55 - wear(t) * .8), out)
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
    out = shade(t, COAT, .46 + t["lit"] * .7 - wear(t) * .3)
    side = t["u"] if t["name"] == "lapelL" else 1 - t["u"]
    return np.where((side > .86)[:, None], shade(t, COAT, .75 + t["lit"] * .5), out)


def paint_cloth(t):
    """Cappuccio, mantellina, bavero, cappello: la stoffa del cappotto, con l'orlo consumato."""
    p = t["p"]
    along = np.array((10, 2.5, 10)) if t["name"] == "mantle" else np.array((7, 7, 7))
    v = .30 + t["lit"] * .80 + folds(p, along, 23) * .62 - wear(t) * .34
    if t["name"] == "brim":
        v -= .22  # guarda tutta in su: senza, prende troppa luce
    edge = (1 - t["v"]) * t["h"] if t["name"] in ("mantle", "brim") else t["v"] * t["h"]
    v += .30 * (edge < .014) * (noise(p * 30, 231) > .40)
    return shade(t, COAT, v)


def paint_band(t):
    return shade(t, SCARF, .30 + t["lit"] * .5 - wear(t) * .5)


def paint_sleeve(t):
    d = t["v"] * t["h"]
    # Al gomito la stoffa si ammucchia.
    crush = folds(np.stack([t["p"][:, 0] * 4, d * 26, t["p"][:, 2] * 7], 1), np.ones(3), 31)
    near = np.exp(-((d - .30) / .11) ** 2)
    v = .32 + t["lit"] * .78 + crush * (.40 + .50 * near) - wear(t) * .32
    out = shade(t, COAT, v)
    return line(COAT[1], out, np.abs(d - .062) < .006, .55)


def paint_cuff(t):
    out = shade(t, COAT, .40 + t["lit"] * .75)
    return out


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
    v = leather(t, 51, .22)
    out = shade(t, LEATHER, v + .18 * (y > .395))
    for at in (.33, .20):
        d = np.abs(y - at)
        out = line(LEATHER[0], out, d < .020, .75)
        out = np.where((d < .012)[:, None], shade(t, LEATHER, v + .22), out)
        out = line(BRASS[2], out, (d < .014) & (np.abs(np.abs(t["p"][:, 0]) - .165) < .02) & (np.abs(t["p"][:, 2]) < .03))
    return line(LEATHER[0], out, np.abs(y - .392) < .007, .8)


def paint_foot(t):
    y = t["p"][:, 1]
    out = shade(t, LEATHER, leather(t, 55, .22) + .16 * (t["p"][:, 2] > .10))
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
    return line(LEATHER[4], out, stitch, .7)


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
    return shade(t, SCARF, .36 + t["lit"] * .62 + (f ** .5 - .62) * .85 - wear(t) * .55, .4)


def paint_tail(t):
    p = t["p"]
    f = folds(np.stack([t["u"] * 5.0, t["v"] * 2.2, np.zeros(len(p))], 1), np.ones(3), 111)
    out = shade(t, SCARF, .44 + t["lit"] * .5 + f * .55 - .34 * t["v"] - wear(t) * .55)
    d = (1 - t["v"]) * t["h"]
    for at in (.085, .125):
        out = line(SCARF[0], out, np.abs(d - at) < .010, .85)
    return out


def paint_skin(t):
    return shade(t, SKIN, .30 + t["lit"] * .8)


def paint_hair(t):
    p = t["p"]
    x = t["u"] * (9 if t["name"] == "strand" else 54)
    strand = noise(np.stack([x, t["v"] * 1.3, p[:, 0] * 6], 1), 121)
    # Bagnati: righe di luce strette, il resto nero.
    v = .10 + t["lit"] * .42 + (strand - .5) * 1.0
    return shade(t, HAIR, v, .3)


def paint_dark(t):
    return shade(t, HAIR, .10 + t["lit"] * .25)


def paint_face(t):
    base = np.array((0, 1.452, -.005))
    q = (t["p"] - base) / HEAD_SCALE + base
    x, y, z = q[:, 0], q[:, 1], q[:, 2]
    ax = np.abs(x)
    front = z > .02
    # Un viso scavato: orbite, zigomi, tempie; la luce resta su fronte e naso.
    v = .34 + t["lit"] * .60 + (noise(q * 60, 141) - .5) * .06
    v -= .62 * np.exp(-((y - 1.600) / .017) ** 2 - ((ax - .034) / .024) ** 2) * front
    v += .20 * np.exp(-((y - 1.572) / .010) ** 2 - ((ax - .056) / .018) ** 2) * front
    v -= JAW * smooth(1.566, 1.535, y) * smooth(.024, .050, ax)
    v -= TEMPLE * smooth(.060, .088, ax)
    v += .20 * np.exp(-(x / .007) ** 2) * (y > 1.55) * (y < 1.615)
    v -= .28 * np.exp(-((ax - .015) / .007) ** 2) * (y > 1.545) * (y < 1.590)
    shadow = {"hood": .20, "hat": .62, "bare": .92}[LOOK]
    v *= shadow
    out = ramp(SKIN, v * (.50 + .50 * t["dark"]), t["rows"], t["cols"], .06)
    # Occhi piccoli e socchiusi: una fessura chiara, l'iride ambra. Mai rossi, mai spalancati.
    lid = 1.6010 + (ax - .020) * .10
    low = 1.5935 + (ax - .034) * .06
    slit = front & (ax > .021) & (ax < .048) & (y < lid) & (y > low)
    iris = slit & (np.abs(ax - .034) < .0062)
    if LOOK == "hood":
        # Nel buio del cappuccio si vedono solo loro.
        return line(EMBER, out, front & (ax > .022) & (ax < .046) & (np.abs(y - 1.5975 - (ax - .034) * .22) < .0040))
    out = line((132, 122, 106), out, slit)
    out = line((214, 150, 62), out, iris)
    out = line(INK, out, front & (ax > .018) & (ax < .051) & (np.abs(y - lid - .0015) < .0024))
    brow = 1.6150 + (ax - .014) * .20 - np.maximum(ax - .044, 0) * .7
    out = line(HAIR[1], out, front & (ax > .013) & (ax < .056) & (np.abs(y - brow) < .0036), .85)
    # La cicatrice: dalla fronte alla guancia, attraverso l'occhio sinistro.
    scar = front & (y > 1.548) & (y < 1.660) & (np.abs(x - .036 - (1.600 - y) * .20) < .0022) & ~slit
    out = line(SKIN[4] * shadow, out, scar, .7)
    return out


PAINTERS = dict(pants=paint_pants, boot=paint_boot, foot=paint_foot, sole=paint_foot, toe=lambda t: shade(t, LEATHER, .36 + t["lit"] * .36), shirt=paint_shirt, belt=paint_belt,
                buckle=paint_buckle, pouch=paint_pouch, coatL=paint_coat, coatR=paint_coat, lining=paint_lining, rim=lambda t: grime(t, shade(t, COAT, .60 + t["lit"] * .5)),
                lapel=paint_lapel, sleeve=paint_sleeve, cuff=paint_cuff, gauntlet=paint_gauntlet, gloveL=paint_glove(LEATHER, .30),
                gloveR=paint_glove(PANTS, .34), scarf=paint_scarf, tailcloth=paint_tail, skin=paint_skin, face=paint_face, hair=paint_hair, dark=paint_dark, hood=paint_cloth, mantle=paint_cloth, collar=paint_cloth, hat=paint_cloth, band=paint_band,
                hoodrim=lambda t: shade(t, COAT, .62 + t["lit"] * .5 - wear(t) * .4))


# --- Le pose (i movimenti stanno in tools/tamer_moves.py) -------------------------------------
def pose_at(m, name, t):
    p = CLIPS[name][0](t)
    if CLIPS[name][3]:
        # Il punto più basso tocca terra.
        air = CLIPS[name][3](t) if callable(CLIPS[name][3]) else 0
        p.move("hips", 0, air - m.posed(p)[SOLID(m), 1].min())
    return p


LOOSE = ("coat", "cowl", "lining", "rim", "tail", "short", "mantle", "hood", "brim", "under", "strand", "cap", "collar")


def SOLID(m):
    """I punti che toccano terra: tutto tranne la stoffa che pende."""
    if m.solid is None:
        loose = {k for k, p in enumerate(m.parts) if p["name"].startswith(LOOSE)}
        m.solid = np.array([q not in loose for q in m.part_of])
    return m.solid


def bake_clips(m):
    clips = {}
    for name, (_make, seconds, loop, _g) in CLIPS.items():
        count = round(seconds * FPS)
        poses = [pose_at(m, name, k / count) for k in range(count + 1)]
        clips[name] = (poses, loop)
    return clips


def foot_slide(m, side):
    """Quanto pattina nella corsa: la velocità sul terreno del punto più fermo del piede che poggia."""
    mine = (m.joints[:, 0] == m.index("foot" + side)) & (m.amounts[:, 0] > .6)
    worst, n = 0.0, 24
    for k in range(1, n - 1):
        a, b = ((q / n * GROUND_SHARE + (.5 if side == "R" else 0)) for q in (k, k + 1))
        pa, pb = m.posed(CLIPS["run"][0](a))[mine], m.posed(CLIPS["run"][0](b))[mine]
        down = (pa[:, 1] < .012) & (pb[:, 1] < .012)
        speed = (pb - pa)[down, 2] / ((b - a) * RUN_SECONDS) + RUN_SPEED
        worst = max(worst, np.abs(speed).min() if down.any() else 9.0)
    return worst


# --- Controlli e file ------------------------------------------------------------------------
def checks(m, clips):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + text), None if ok else bad.append(text))
    say(len(m.tris) <= MAX_TRIANGLES, "triangoli: %d (al massimo %d)" % (len(m.tris), MAX_TRIANGLES))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    for k, q in enumerate(m.parts):
        if q["name"] == "under":
            mine = m.pos[m.tris[m.part_of[m.tris[:, 0]] == k]]
            say(np.cross(mine[:, 1] - mine[:, 0], mine[:, 2] - mine[:, 0])[:, 1].sum() < 0, "il sotto della tesa guarda in giù")
    say(np.allclose(m.amounts.sum(axis=1), 1) and (m.amounts >= 0).all(), "ogni punto è legato alle ossa, pesi che fanno 1")
    if any(q["name"] == "hood" for q in m.parts):
        # Dietro il cappuccio è cucito: l'ultimo arco sta tutto in mezzo alla schiena (Davide, 2026-12-27: "bucato dietro").
        mine = m.pos[np.array([m.parts[q]["name"] == "hood" for q in m.part_of])]
        say(np.abs(mine[mine[:, 2] < mine[:, 2].min() + .002][:, 0]).max() < 1e-6 and np.abs(mine[(mine[:, 1] < 1.50) & (mine[:, 2] < -.097)][:, 0]).max() < 1e-6, "il cappuccio dietro è chiuso, dalla cima al collo")
    p = m.pos[m.tris]
    area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1)
    say(area.min() > 1e-8, "nessun triangolo vuoto")
    say(m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))
    say(set(clips) == set(CLIPS), "i %d movimenti ci sono" % len(CLIPS))
    for name, (poses, loop) in clips.items():
        first, last = m.posed(poses[0]), m.posed(poses[-1])
        if loop:
            say(np.abs(first - last).max() < 1e-6, "%s si ripete senza scatto" % name)
        if CLIPS[name][3]:
            low = min(m.posed(q)[SOLID(m), 1].min() for q in poses)
            say(low > -.002, "%s: niente sotto terra (il punto più basso è a %.3f)" % (name, low))
        steps = [np.abs(m.posed(b) - m.posed(a)).max() for a, b in zip(poses, poses[1:])]
        say(max(steps) < .45, "%s: nessun salto fra un fotogramma e l'altro (al più %.2f)" % (name, max(steps)))
    slide = max(foot_slide(m, side) for side in "LR")
    say(slide < .6, "corsa: il piede a terra non pattina (al più %.2f unità al secondo)" % slide)
    for name in ("idle", "glance", "guard", "ready", "after"):
        body = [m.posed(q) for q in clips[name][0]]
        shoes = np.isin(m.joints[:, 0], [m.index("footL"), m.index("footR")]) & (m.amounts[:, 0] > .9)
        moved = np.abs(np.array(body) - body[0]).max(axis=(0, 2))
        say(moved[shoes].max() < .004 and moved[SOLID(m)].max() > (.04 if name == "after" else .10), "%s: i piedi restano piantati (%.3f), il corpo no (%.2f)" % (name, moved[shoes].max(), moved[SOLID(m)].max()))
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


FACE = 256           # lato del ritratto, in pixel


def portrait(m, texture, tall=.70, middle=1.545):
    """Il busto di tre quarti, per le caselle e i riquadri del duello: grande, poi rimpicciolito,
    col fondo trasparente e un filo chiaro attorno, perché lo scuro non si perda nella casella.
    tall e middle: quanto mondo si vede e a che altezza sta il centro."""
    big = 4
    empty = (255, 0, 255)
    p = portrait_pose()
    p.move("hips", 0, -m.posed(p)[SOLID(m), 1].min())
    img = snapshot(m, texture, p, 38, 4, FACE * big, FACE * big, tall, middle, back=empty)
    solid = np.any(img != np.array(empty, np.uint8), 2)
    return Image.fromarray(edged(img, solid, FACE, EDGE), "RGBA")


def make(look, args):
    global LOOK
    LOOK = look
    print("--- %s" % look)
    m = build()
    clips = bake_clips(m)
    bad = checks(m, clips)
    if args.check and not args.preview:
        return not bad
    texture = paint(m)
    if args.preview:
        name, end = os.path.splitext(args.preview)
        sheet_of(m, texture, "%s_%s%s" % (name, look, end))
        Image.fromarray(texture[:, :, :3]).resize((1024, 1024), 0).save("%s_%s_tessuto%s" % (name, look, end))
        portrait(m, texture).save("%s_%s_volto%s" % (name, look, end))
    if bad or args.check:
        return not bad
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, "tamer_%s.png" % look), "wb") as f:
        f.write(data.getvalue())
    portrait(m, texture).save(os.path.join(OUT, "tamer_%s_face.png" % look))
    path = os.path.join(OUT, "tamer_%s.glb" % look)
    write_glb(path, m, data.getvalue(), clips, FPS)
    print("Scritti art/tamer/tamer_%s.glb e .png, impronta %s" % (look, hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--look", choices=LOOKS)
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    good = [make(look, args) for look in ([args.look] if args.look else LOOKS)]
    if not all(good):
        sys.exit("Un controllo non passa: quell'aspetto non è stato scritto.")


if __name__ == "__main__":
    main()
