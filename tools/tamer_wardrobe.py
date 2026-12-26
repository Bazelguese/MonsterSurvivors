"""Il guardaroba del domatore: la ricetta dei set (docs/superpowers/specs/2026-12-26-set-domatore-design.md).

    python3 tools/tamer_wardrobe.py                     sforna tutto in art/tamer/wardrobe/ e data/tamer/
    python3 tools/tamer_wardrobe.py --only raven        un set solo: hood, hat, bare, raven, diver, stag
    python3 tools/tamer_wardrobe.py --preview <file>    anche un foglio di foto da guardare
    python3 tools/tamer_wardrobe.py --check             solo i controlli

Il domatore è diviso in quattro pezzi con le stesse ossa: corpo (collo, sciarpa, movimenti), testa,
mani e vestito (dal collo agli stivali). Ogni pezzo va con tutti gli altri, quindi ha dei confini:
- la testa copre dal collo in su e non scende sotto 1.40;
- le maniche di un vestito, dopo il gomito (0.30 dalla spalla), stanno entro 0.070 dal mezzo del braccio,
  e le mani coprono da 0.40 in giù;
- le suole restano quelle di `legs`: i movimenti sono misurati lì.
Un set ha un colore solo e al massimo un punto che brilla (GLOWS). Mai viola, rosa o occhi rossi.
Le forme comuni sono in tools/tamer_model.py. Y in alto, guarda verso +Z, la sinistra è +X.
"""
import argparse
import io
import os
import sys

import numpy as np
from PIL import Image

import tamer_model as tm
from model_core import Model, axis_rot, hexes, noise, smooth, snapshot, write_glb
from tamer_model import BODY, COAT, FORE, INWARD, LEATHER, UPPER, blend, folds, leather, line, ring, shade, tube, wear
from tamer_moves import ARM, bones, learn_soles

HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ART = "art/tamer/wardrobe"
DATA = "data/tamer"
SLOTS = ("body", "head", "hands", "dress")
SHEET = 768          # il foglio di una figura intera: un quarto per pezzo
MOST = dict(body=700, head=1500, hands=1100, dress=3000)   # triangoli

# --- Colori: dal più scuro al più chiaro ---------------------------------------------------------
FEATHER = hexes("040506 090b0d 101418 1a2025 2c373f 5b707d")
CROW = hexes("08090a 131416 1f2122 303130 47463f")
BEAK = hexes("0b0c0d 1a1d1f 2e3336 4a5257 717c82")
ASH = hexes("10181d 25343d 41586a 7593a3")
BRASS = hexes("0d0d08 241f12 43391e 6b5a30 95824c")
VERDE = hexes("0a1311 14261f 26443b 3f6358 688a7b")
OILSKIN = hexes("070a09 0f1513 1a2320 28332e 3b4840 566358")
RUBBER = hexes("060707 0e1010 191c1b 292d2b 40453f")
LEAD = hexes("0b0d0e 191d1f 2b3134 434b4e 636c6e")
BONE = hexes("100d09 2c2519 554a37 85775c b3a482 d0c3a4")
MOSS = hexes("080a05 12170b 212a13 37431f 566234")
FUR = hexes("080605 14100c 231b14 382b1f 54422f")
HIDE = hexes("060504 0e0b09 17130f 221c16 312920 463c2f")
LEAF = hexes("0e0805 23140a 3e2511 5d3a1a 7d552a")
ROOT = hexes("0a0806 1c1510 33271b 50402c 705c41")
# Il colore della sciarpa, uno per classe.
SCARVES = dict(ochre=tm.SCARF, rust=hexes("170806 3a120b 662013 8f3520 b45a3b"), petrol=hexes("051013 0c2930 154952 286c75 55969a"))
# Quello che brilla da solo.
LENS = np.array([150, 190, 208], float)
LAMP = np.array([128, 206, 172], float)
WISP = np.array([168, 196, 92], float)
tm.GLOWS += [LENS, LAMP, WISP]


# --- Attrezzi ------------------------------------------------------------------------------------
def snake(m, name, path, radii, n, weights, paint, front=(0, 0, 1), density=1.0, closed_end=True):
    """Un tubo lungo una strada storta: corna, radici, tubi. radii: un numero o (largo, spesso) per punto."""
    path = np.asarray(path, float)
    ways = np.gradient(path, axis=0)
    rows = []
    front = np.asarray(front, float)
    for k, (p, way) in enumerate(zip(path, ways)):
        way = way / np.linalg.norm(way)
        side = np.cross(way, front)
        side /= np.linalg.norm(side)
        front = np.cross(side, way)
        wide, deep = np.broadcast_to(radii[k], 2)
        a = np.arange(n) * 2 * np.pi / n
        rows.append([p - side * wide * np.sin(t) + front * deep * np.cos(t) for t in a])
    if closed_end:
        rows = [np.repeat(path[:1], n, 0)] + rows + [np.repeat(path[-1:], n, 0)]
        weigh = lambda r, c: weights(min(max(r - 1, 0), len(path) - 1))
    else:
        weigh = lambda r, c: weights(r)
    m.sheet(name, rows, weigh, True, density=density, paint=paint)


def plate(m, name, root, down, out, length, wide, weights, paint, lift=0.0, twist=0.0, both=False, density=1.2, crease=.10):
    """Una penna, un ciuffo o una foglia: una lama piegata nel mezzo. down = dove punta, out = da che parte
    si vede, lift = quanto la punta si stacca, weights(quanto giù, 0-1) = a cosa è appesa."""
    root, down, out = (np.asarray(v, float) for v in (root, down, out))
    down = down / np.linalg.norm(down)
    out = out - down * (out @ down)
    out /= np.linalg.norm(out)
    side = axis_rot(down, twist) @ np.cross(out, down)
    out = np.cross(down, side)
    rows = []
    for s, w, up in ((0, .55, 0), (.55, 1, .45), (1, 0, 1)):
        c = root + down * length * s + out * lift * up
        rows.append([c - side * wide * w, c + out * wide * crease * 4 * w, c + side * wide * w])
    rows = np.array(rows)
    turned = np.cross(rows[1, 0] - rows[0, 0], rows[0, 1] - rows[0, 0]) @ out < 0
    m.sheet(name, rows, lambda r, c: weights((0, .55, 1)[r]), False, turned, density=density, paint=paint)
    if both:
        m.sheet(name, rows - out * .002, lambda r, c: weights((0, .55, 1)[r]), False, not turned, density=density, paint=paint)


def puck(m, name, center, way, radius, depth, weights, paint, n=10, hole=.70, sunk=.5, up=(0, 1, 0), density=1.2):
    """Un tondo che sporge, col bordo e il fondo incassato: oblò, lenti, bulloni."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    center = np.asarray(center, float)
    spots = [(center, radius, radius), (center + way * depth, radius * .97, radius * .97), (center + way * depth, radius * hole, radius * hole),
             (center + way * depth * (1 - sunk), radius * hole, radius * hole)]
    g = tube(way, spots, n, 180 / n, up)
    g = np.concatenate([g, np.repeat(g[-1].mean(axis=0)[None, None], n, 1)])
    m.sheet(name, g, lambda r, c: weights, True, density=density, paint=paint)


def cloth_row(y):
    """A che riga del cappotto sta questa quota (anche a metà)."""
    ys = [r[0] for r in tm.COAT_ROWS]
    return float(np.interp(-y, [-v for v in ys], range(len(ys))))


def on_coat(y, t, side, out=0.0):
    """Un punto sul cappotto (quota, da davanti 0 a dietro 1), staccato di out, da che parte guarda e i suoi pesi."""
    row = cloth_row(y)
    lo = min(int(row), len(tm.COAT_ROWS) - 2)
    k = row - lo
    left = side == "L"
    at = lambda u: tm.coat_point(lo, u, left) * (1 - k) + tm.coat_point(lo + 1, u, left) * k
    p = at(t)
    way = at(min(t + .05, 1)) - at(max(t - .05, 0))
    away = np.array((way[2], 0, -way[0]))
    away /= np.linalg.norm(away)
    if away @ (p * (1, 0, 1)) < 0:
        away = -away
    w = {}
    for r, share in ((lo, 1 - k), (lo + 1, k)):
        for bone, v in tm.coat_weights(r, t, side).items():
            w[bone] = w.get(bone, 0) + v * share
    p = p + away * out
    p[1] = y
    return p, away, w


class Shoulders:
    """Una forma attorno alle spalle: levels = (quota, larghezza, profondità, centro in z), dall'alto."""

    def __init__(self, levels, pull=.52):
        self.levels, self.pull = np.array(levels, float), pull

    def at(self, y, degrees, out=0.0):
        ys = -self.levels[:, 0]
        rx, rz, cz = (np.interp(-y, ys, self.levels[:, k]) for k in (1, 2, 3))
        a = np.radians(degrees)
        s, c = np.sin(a), np.cos(a)
        p = np.array(((rx + out) * np.sign(s) * np.abs(s) ** .8, y, cz + (rz + out) * c))
        away = np.array((s / rx, .55 * smooth(1.25, 1.42, y) / .15, c / rz))
        return p, away / np.linalg.norm(away)

    def weights(self, p):
        pull = self.pull * float(smooth(.10, .26, abs(p[0]))) * float(smooth(1.42, 1.33, p[1]))
        return {"chest": 1 - pull, "arm" + ("L" if p[0] > 0 else "R"): pull}

    def sheet(self, m, name, n, start, paint, lining="lining"):
        ts = np.linspace(start, 360 - start, n)
        rows = np.array([[self.at(y, t)[0] for t in ts] for y in self.levels[:, 0]])
        m.sheet(name, rows, lambda r, c: self.weights(rows[r, c]), False, False, paint=paint)
        m.sheet(name + "in", rows[1:, ::2] * (.965, 1, .965), lambda r, c: self.weights(rows[r + 1, c * 2]), False, True, density=.5, paint=lining)


def cowl(m, paint, low=1.405, density=.9):
    """La cuffia sotto una maschera: copre testa e collo, niente viso."""
    rows = [ring((0, y, z), rx, rz, 10, 180) for y, rx, rz, z in ((1.768, .030, .036, -.014), (1.750, .070, .084, -.012), (1.700, .098, .114, -.008), (1.630, .102, .118, -.006),
                                                                 (1.555, .095, .108, -.006), (1.490, .080, .090, -.008), (low, .078, .082, -.012))]
    m.sheet("cap", rows, lambda r, c: {"head": 1} if rows[r][c][1] > 1.52 else {"head": .4, "neck": .4, "chest": .2}, True, density=density, paint=paint)


HEAD = {"head": 1}


# --- Oggi: le tre teste, i guanti, i due cappotti --------------------------------------------------
def head_hood(m):
    tm.face(m)
    tm.hood(m)


def head_hat(m):
    tm.face(m)
    tm.hat(m)


def head_bare(m):
    tm.face(m)
    tm.ears(m)
    tm.hair(m)


def hands_usual(m):
    tm.gauntlet(m)
    tm.hand(m, "L", 1.12)
    tm.cuff(m)
    # Il polso dentro il polsino: fra la manica e la mano restava un filo di vuoto.
    tm.cuffed(m, "wrist", "R", [(.440, .038, .046), (.535, .031, .046)], lambda d: {"foreR": 1}, "gloveR")
    tm.hand(m, "R")


# Sotto un mantello senza spacco la coscia è più magra: se no, correndo e in ginocchio, lo buca.
CLOSED_THIGH = .76


def underneath(m, thigh=1.0):
    """Quello che ogni cappotto ha sotto: gambe, camicia, cintura, maniche."""
    tm.legs(m, thigh)
    tm.trunk(m)
    for side in "LR":
        tm.sleeve(m, side, tm.SLEEVE + [(.38, .062, .066), (.440, .064, .068)])


def dress_mantle(m):
    underneath(m)
    tm.coat(m)
    tm.mantle(m)


def dress_collar(m):
    underneath(m)
    tm.coat(m)
    tm.collar(m)


# --- Il Corvo ------------------------------------------------------------------------------------
def head_raven(m):
    """Maschera a becco e cappello piatto: di profilo è un uccello."""
    cowl(m, "crowskin")
    # Il becco: lungo, curvo, appuntito.
    way = [(0, 1.602, .070), (0, 1.598, .140), (0, 1.588, .220), (0, 1.566, .300), (0, 1.526, .378), (0, 1.462, .440)]
    snake(m, "beak", way, [(.072, .078), (.058, .066), (.046, .053), (.034, .041), (.021, .027), (.005, .006)], 6, lambda k: HEAD, "beak", front=(0, 1, 0), density=1.6)
    for s in (1, -1):
        puck(m, "lens", (.060 * s, 1.648, .090), (.70 * s, .10, 1), .038, .026, HEAD, "lens", 8, .66, density=2.2)
    # Il cappello: tesa tonda e piatta, cupola bassa.
    n = 14
    a = np.arange(n) * 2 * np.pi / n + np.pi
    tilt = axis_rot((1, 0, 0), 1) @ axis_rot((0, 0, 1), -4)
    middle = np.array((0, 1.722, -.020))

    def turn(r, y, dent=0.0):
        p = np.stack([r * np.sin(a), y + dent * np.cos(a * 2 + .6), r * 1.08 * np.cos(a)], 1)
        return p @ tilt.T + middle

    m.sheet("crown", [turn(.004, .092), turn(.098, .100), turn(.116, .088), turn(.112, 0)], lambda r, c: HEAD, True, paint="crowhat")
    m.sheet("brim", [turn(.110, .006), turn(.180, .004, .004), turn(.248, .000, .009)], lambda r, c: HEAD, True, paint="crowhat")
    m.sheet("under", [turn(.248, .000, .009), turn(.246, -.013, .009), turn(.176, -.012, .004), turn(.100, -.012)], lambda r, c: HEAD, True, density=.7, paint="dark", settled=True)
    m.sheet("band", [turn(.118, .034), turn(.1185, .004)], lambda r, c: HEAD, True, paint="ashband")
    # Tre penne lunghe infilate nel nastro, all'indietro.
    for k, (turned, up, length) in enumerate(((148, 34, .34), (166, 48, .30), (186, 26, .27))):
        r = np.radians(turned)
        out = np.array((np.sin(r), 0, np.cos(r)))
        way = out * np.cos(np.radians(up)) + np.array((0, 1, 0)) * np.sin(np.radians(up))
        root = tilt @ np.array((.112 * np.sin(r), .018, .12 * np.cos(r))) + middle
        plate(m, "quill", root, way, np.cross(way, np.cross((0, 1, 0), way)), length, .032, lambda s: HEAD, "plume", lift=-.03, both=True)


def hands_raven(m):
    """Bracciali di cuoio con le penne lungo il braccio, e un artiglio di penna per dito."""
    for side in "LR":
        f = tm.sided(side)
        fore = {"fore" + side: 1}
        tm.cuffed(m, "bracer", side, [(.300, .074, .078), (.310, .080, .084), (.400, .074, .078), (.505, .054, .058)], lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d), "bracer", 1.2)
        tm.hand(m, side, 1.02, "crowglove")
        w = {"hand" + side: 1}
        for k, z in enumerate((-.036, -.012, .013, .036)):
            root = tm.along(UPPER + FORE + .128 - .010 * abs(k - 1.5)) + INWARD * .022 + (0, 0, z)
            way = ARM + INWARD * .30 + np.array((0, 0, z * 3.0))
            way /= np.linalg.norm(way)
            long = (.105, .130, .125, .100)[k]
            path = [root, root + way * long * .5 + INWARD * .004, root + way * long + INWARD * .026]
            snake(m, "talon", [f(p) for p in path], [.012, .008, .0015], 4, lambda k: w, "talon", density=1.4)
        root = tm.along(UPPER + FORE + .070) + (0, 0, .072)
        way = ARM * .8 + (0, 0, .5) + INWARD * .3
        snake(m, "talon", [f(p) for p in (root, root + way * .05, root + way * .10 + INWARD * .012)], [.011, .008, .0015], 4, lambda k: w, "talon", density=1.4)
        # Le penne lungo l'avambraccio, verso il gomito: un'ala chiusa.
        for k in range(6):
            d = .495 - .030 * k
            root = tm.along(d) + np.array((0, 0, -.040)) - INWARD * .048
            way = np.array((0, 0, -.55 - .06 * k)) - INWARD * (.30 + .03 * k) - ARM * (1.0 - .12 * k)
            plate(m, "wing", f(root), f(way), f(-INWARD + (0, 0, .15)), .20 + .022 * k, .036, lambda s: fore, "plume", both=True)


def godet(m, paint, lining):
    """Il telo che chiude dietro lo spacco del cappotto: senza, da dietro le due falde sembrano calzoni."""
    rows = range(tm.WAIST + 2, len(tm.COAT_ROWS))
    out, weights = [], []
    for r in rows:
        left, right = (tm.coat_point(r, 1.0, side) for side in (True, False))
        middle = (left + right) / 2 - (0, .02 * (r > rows[-3]), .012)
        a, b = (tm.coat_weights(r, 1.0, side) for side in "LR")
        out.append([left + (.004, 0, .004), middle, right + (-.004, 0, .004)])
        weights.append([a, mixed(a, b, .5), b])
    out = np.array(out)
    m.sheet("coatback", out, lambda r, c: weights[r][c], False, False, paint=paint)
    m.sheet("coatbackin", out + (0, 0, .012), lambda r, c: weights[r][c], False, True, density=.6, paint=lining)


FEATHERS = Shoulders([(1.432, .110, .104, -.008), (1.392, .196, .140, -.008), (1.325, .268, .172, -.012), (1.225, .300, .202, -.018), (1.130, .312, .220, -.024)])


def dress_raven(m):
    """Il mantello di penne: tre giri sulle spalle, poi file che scendono fino all'orlo."""
    underneath(m, CLOSED_THIGH)
    tm.coat(m)
    FEATHERS.sheet(m, "mantle", 13, 16, "crowcloth")
    rng = np.random.default_rng(11)
    for row, (y, n, length, wide, lift) in enumerate(((1.418, 13, .13, .040, .030), (1.350, 17, .17, .044, .036), (1.262, 19, .19, .046, .040), (1.170, 19, .24, .048, .040))):
        for k in range(n):
            deg = 17 + (k + (.5 if row % 2 else 0)) * (326 / (n - .5))
            if deg > 343:
                continue
            p, away = FEATHERS.at(y, deg, .006)
            # Le ultime cadono dritte, quelle in alto seguono la spalla.
            below, _ = FEATHERS.at(max(y - .09, 1.13), deg, .006)
            down = below - p if row < 3 else np.array((0, -1, 0)) + away * .12
            w = FEATHERS.weights(p)
            plate(m, "feather", p, down, away, length * rng.uniform(.88, 1.14), wide, lambda s, w=w: w, "feather", lift=lift, twist=rng.uniform(-9, 9), density=1.1)
    for row, (y, n, length) in enumerate(((.900, 6, .20), (.755, 7, .21), (.610, 7, .22), (.465, 8, .23), (.330, 8, .24))):
        for side in "LR":
            for k in range(n):
                t = .09 + .89 * np.clip((k + (.25 if row % 2 else .5)) / n, 0, 1)
                tail = .06 * t * (row == 4)
                p, away, w = on_coat(y, t, side, .013)
                end, _, low = on_coat(max(y - length, .215), t, side, .016)
                down = end - p
                plate(m, "feather", p, down, away, length * rng.uniform(.9, 1.12) + tail, .044 + .004 * row, lambda s, w=w, low=low: mixed(w, low, s), "feather", lift=.018, twist=rng.uniform(-10, 10), density=1.0)


    godet(m, "crowcloth", "crowcloth")
    twin = lambda w: {b.replace("coatL", "coatR"): v for b, v in w.items()}
    for y, xs, length in ((.72, (0,), .22), (.60, (0,), .24), (.50, (-.5, .5), .26), (.42, (0,), .38), (.38, (-.8, .8), .34)):
        for x in xs:
            p, _, w = on_coat(y, 1.0, "L", .020)
            end, _, low = on_coat(.215, 1.0, "L", .030)
            share = .5 - .5 * x
            p, end = (q * (x * 1.3, 1, 1) - (0, 0, .004) for q in (p, end))
            plate(m, "feather", p, end - p, (x * .3, 0, -1), length, .050, lambda s, w=w, low=low, k=share: mixed(mixed(w, low, s), twin(mixed(w, low, s)), k), "feather", lift=.022, density=1.0)


def mixed(a, b, k):
    out = {bone: v * (1 - k) for bone, v in a.items()}
    for bone, v in b.items():
        out[bone] = out.get(bone, 0) + v * k
    return out


# --- Il Palombaro ---------------------------------------------------------------------------------
def head_diver(m):
    """L'elmo d'ottone: una palla con l'oblò, la valvola e il tubo dell'aria strappato."""
    n = 14
    base = np.array((0, 1.655, .004))
    rows = []
    for deg in (90, 68, 46, 24, 2, -20, -40):
        r = np.radians(deg)
        rows.append(ring(base + (0, .194 * np.sin(r), 0), max(.196 * np.cos(r), .002), max(.202 * np.cos(r), .002), n, 180))
    rows.append(ring((0, 1.518, .002), .138, .140, n, 180))
    m.sheet("helmet", rows, lambda r, c: HEAD, True, paint="helmet", density=1.1)
    m.sheet("helmetring", [ring((0, y, .002), rx, rx * 1.02, n, 180) for y, rx in ((1.542, .136), (1.540, .166), (1.512, .170), (1.496, .160), (1.496, .120))], lambda r, c: HEAD, True, paint="boltring")
    # L'oblò davanti, i due ai lati, quello in alto.
    puck(m, "window", (0, 1.655, .184), (0, -.04, 1), .106, .050, HEAD, "window", 12, .78, sunk=.35, density=2.0)
    for s in (1, -1):
        puck(m, "porthole", (.178 * s, 1.665, .030), (1, .05, .12) * np.array((s, 1, 1)), .066, .040, HEAD, "porthole", 10, .72, sunk=.3, density=1.5)
    puck(m, "valve", (0, 1.828, -.030), (0, 1, -.15), .034, .040, HEAD, "brass", 8, .4)
    # Il tubo: parte dalla nuca, sale e ricade sulla spalla destra, strappato.
    path = [(-.050, 1.700, -.165), (-.070, 1.735, -.225), (-.115, 1.715, -.275), (-.155, 1.620, -.285), (-.172, 1.500, -.268), (-.176, 1.380, -.250), (-.170, 1.285, -.262)]
    hang = lambda k: {"head": 1 - max(k - 2, 0) / 5, "chest": max(k - 2, 0) / 5}
    snake(m, "hose", path, [.024, .024, .023, .023, .023, .023, .026], 7, lambda k: {b: v for b, v in hang(k).items() if v > 0}, "hose")


def hands_diver(m):
    """Guantoni di gomma: tre anelli e mani grosse."""
    for side in "LR":
        fore = {"fore" + side: 1}
        rings = []
        for d in (.312, .378, .444):
            rings += [(d, .080, .084), (d + .008, .098, .102), (d + .030, .098, .102), (d + .038, .078, .082)]
        rings += [(.520, .064, .066)]
        tm.cuffed(m, "rubber", side, rings, lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d), "rubber", 1.1)
        tm.hand(m, side, 1.42, "rubberhand")


CORSELET = Shoulders([(1.448, .098, .094, -.004), (1.420, .168, .132, -.004), (1.362, .232, .152, -.004), (1.300, .246, .160, -.002), (1.292, .226, .146, -.002)], .20)


def dress_diver(m):
    """La tuta cerata: tronco grosso, piastra d'ottone, piombi, falda corta e pesante, stivaloni."""
    tm.legs(m)
    suit = [(1.415, .088, .082, -.004), (1.36, .170, .118, 0), (1.27, .200, .150, .004), (1.15, .196, .154, .006), (1.03, .184, .148, .004), (.96, .186, .150, .002), (.88, .160, .128, 0)]
    rows = [ring((0, y, cz), rx, rz, 12, 15) for y, rx, rz, cz in suit]
    m.sheet("suit", rows, lambda r, c: blend(BODY, suit[r][0]), True, paint="oilskin")
    m.sheet("belt", [ring((0, y, .004), rx, rz, 12, 15) for y, rx, rz in ((1.010, .196, .160), (.945, .200, .164))], lambda r, c: {"hips": .6, "spine": .4}, True, paint="strap")
    for k, deg in enumerate((28, 72, 118, 242, 288, 332)):
        a = np.radians(deg)
        tm.box(m, (.205 * np.sin(a), .978, .004 + .170 * np.cos(a)), (.036, .040, .020), {"hips": .6, "spine": .4}, "lead", turn=deg)
    for side in "LR":
        f = tm.sided(side)
        tm.sleeve(m, side, [(-.030, .050, .068), (.015, .084, .094), (.08, .092, .098), (.17, .086, .092), (.25, .078, .082), (.30, .068, .070), (.38, .064, .066), (.440, .064, .066)], "oilsleeve")
        # Le gambe larghe sopra quelle di sempre, infilate negli stivaloni di piombo.
        leg = [(.90, .072, .066, .076, -.002), (.76, .088, .070, .078, .002), (.61, .100, .076, .084, .010), (.50, .106, .098, .108, .018), (.42, .110, .108, .112, .008), (.385, .110, .088, .092, .002)]
        g = np.array([f(ring((x, y, z), rx, rz, 8, 22.5)) for y, x, rx, rz, z in leg])
        bend = [(0.40, {"shin" + side: 1}), (0.475, {"shin" + side: .5, "thigh" + side: .5}), (0.55, {"thigh" + side: 1}), (0.80, {"thigh" + side: 1}), (0.93, {"hips": .7, "thigh" + side: .3})]
        m.sheet("wide" + side, g, lambda r, c: blend(bend, leg[r][0]), True, side == "R", paint="oilskin")
        boot = [(.36, .092, .098, 0), (.350, .102, .106, 0), (.315, .102, .106, -.002), (.305, .086, .094, -.004), (.17, .078, .092, -.010), (.10, .080, .096, -.014)]
        g = np.array([f(ring((.110, y, z), rx, rz, 8, 22.5)) for y, rx, rz, z in boot])
        m.sheet("bootlead" + side, g, lambda r, c: blend([(0.08, {"foot" + side: .5, "shin" + side: .5}), (0.16, {"shin" + side: 1})], boot[r][0]), True, side == "R", paint="rubber")
        cap = []
        for z, wide, high in ((.095, .082, .112), (.110, .086, .114), (.160, .080, .094), (.205, .050, .066)):
            cap.append([(0.112 + wide * x, .012 + high * y, z) for x, y in ((0, 1), (-.75, .86), (-1, .25), (-.95, 0), (.95, 0), (1, .25), (.75, .86))])
        cap.append([(.112, .040, .212)] * 7)
        m.sheet("toecap" + side, np.array([f(np.array(r)) for r in cap]), lambda r, c: {"foot" + side: 1}, True, side == "R", paint="lead")
    # La falda corta: le prime righe del cappotto, più larga, coi pesi cuciti nell'orlo.
    first, last = tm.WAIST, tm.WAIST + 5
    for side in "LR":
        left = side == "L"
        ts = np.linspace(0, 1, tm.COAT_COLUMNS)

        def spot(r, t, inset=0.0):
            y, rx, rz, cz, opening, slit = tm.COAT_ROWS[r]
            a = np.radians(opening * .85 + (180 - opening * .85) * t)
            fat = .038 + .020 * (r - first) / (last - first) - inset
            x = (rx + fat) * np.abs(np.sin(a)) ** .86
            return np.array((x if left else -x, y, cz + (rz + fat) * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .92))

        out = np.array([[spot(r, t) for t in ts] for r in range(first, last + 1)])
        inn = np.array([[spot(r, t, .016) for t in ts] for r in range(first, last + 1)])
        weigh = lambda r, c, side=side: tm.coat_weights(first + r, ts[c], side)
        m.sheet("coatskirt" + side, out, weigh, False, not left, paint="oilskirt")
        m.sheet("lining" + side, inn[:, ::2], lambda r, c: weigh(r, c * 2), False, left, density=.6, paint="crowcloth")
        edge = [[out[r, 0] for r in range(len(out))] + [out[-1, c] for c in range(1, len(ts))], [inn[r, 0] for r in range(len(out))] + [inn[-1, c] for c in range(1, len(ts))]]
        who = [(r, 0) for r in range(len(out))] + [(len(out) - 1, c) for c in range(1, len(ts))]
        m.sheet("rim" + side, edge, lambda r, c, who=who: weigh(*who[c]), False, not left, paint="oilrim")
        for k in range(1, len(ts) - 1, 2):
            p = out[-1, k]
            way = np.degrees(np.arctan2(p[0], p[2]))
            tm.box(m, p + (0, .012, 0), (.026, .026, .018), weigh(len(out) - 1, k), "lead", turn=way)
    # La piastra d'ottone sulle spalle, sotto la sciarpa, coi bulloni; due piombi sul petto, uno sulla schiena.
    ts = np.arange(14) * 360 / 14
    rows = np.array([[CORSELET.at(y, t)[0] for t in ts] for y in CORSELET.levels[:, 0]])
    m.sheet("corselet", rows, lambda r, c: CORSELET.weights(rows[r, c]), True, paint="corselet")
    for x, y, z, turn in ((.082, 1.180, .172, 16), (-.082, 1.172, .172, -16), (0, 1.190, -.168, 180)):
        tm.box(m, (x, y, z), (.058 if z > 0 else .080, .074, .026), {"chest": .7, "spine": .3}, "plumb", turn=turn, density=1.3)


# --- Il Cervo ------------------------------------------------------------------------------------
# Dove comincia il teschio, dietro la fronte: da lì scende sul viso.
SKULL_AT = np.array((0, 1.758, -.012))


def head_stag(m):
    """Il teschio di cervo calato sul viso, con le corna: una intera e una spezzata."""
    cowl(m, "nape")
    slope = axis_rot((1, 0, 0), 38)
    start = SKULL_AT
    at = lambda s, x=0.0, up=0.0: start + slope @ np.array((x, up, s))
    # Il cranio e il muso: giri attorno alla linea che scende sul viso.
    shape = [(-.030, .040, .034, 0), (0, .082, .062, 0), (.060, .100, .072, .002), (.120, .096, .064, .004), (.165, .074, .052, -.002), (.225, .050, .042, -.008), (.300, .042, .037, -.010), (.360, .040, .032, -.010), (.392, .026, .020, -.014)]
    n = 10
    rows = []
    for s, wide, high, up in shape:
        a = np.arange(n) * 2 * np.pi / n + np.pi / n
        x, y = np.sin(a), np.cos(a)
        rows.append([at(s, wide * np.sign(q) * abs(q) ** .85, up + high * (1.0 if v > 0 else .75) * v) for q, v in zip(x, y)])
    rows = [np.repeat([at(-.034)], n, 0)] + rows + [np.repeat([at(.396, 0, -.014)], n, 0)]
    m.sheet("skull", rows, lambda r, c: HEAD, True, density=1.8, paint="skull")
    # Le orbite: tondi incassati col bordo che sporge.
    for s in (1, -1):
        puck(m, "socket", at(.112, .085 * s, .040), slope @ np.array((s, .80, .42)), .040, .012, HEAD, "socket", 7, .90, sunk=.10, density=2.2)
    # Le corna. Punti: (di lato, alto, avanti), radice nel cranio.
    beam = [(.050, 1.755, -.020), (.095, 1.830, -.070), (.175, 1.915, -.115), (.270, 2.005, -.120), (.345, 2.110, -.075), (.375, 2.215, -.005)]
    thick = [.034, .031, .028, .025, .021, .006]
    tines = [((.095, 1.830, -.070), (.118, 1.850, .010), (.112, 1.905, .075), .019), ((.175, 1.915, -.115), (.205, 1.965, -.035), (.196, 2.045, .010), .018),
             ((.270, 2.005, -.120), (.330, 2.045, -.185), (.352, 2.120, -.225), .017), ((.345, 2.110, -.075), (.415, 2.165, -.110), (.455, 2.250, -.110), .014)]
    snake(m, "antler", beam, thick, 6, lambda k: HEAD, "antler")
    for a, b, c, r in tines:
        snake(m, "antler", [a, b, c], [r, r * .8, .003], 5, lambda k: HEAD, "antler")
    # La destra è spezzata a metà.
    flip = np.array((-1, 1, 1))
    snake(m, "antler", np.array([(.050, 1.755, -.020), (.100, 1.835, -.065), (.185, 1.905, -.120), (.262, 1.965, -.140)]) * flip, [.034, .031, .028, .024], 6, lambda k: HEAD, "antler")
    snake(m, "antler", np.array(tines[0][:3]) * flip, [.019, .015, .003], 5, lambda k: HEAD, "antler")
    # Muschio che pende dalle corna.
    for x, y, z, long in ((.225, 1.955, -.118, .17), (.300, 2.040, -.105, .12), (-.150, 1.872, -.095, .15), (.120, 1.858, -.085, .10)):
        plate(m, "moss", (x, y, z), (0.05, -1, .02), (.2, .1, 1), long, .026, lambda s: HEAD, "moss", both=True)


def hands_stag(m):
    """Braccia fasciate di radici, che escono dalle dita."""
    rng = np.random.default_rng(5)
    for side in "LR":
        f = tm.sided(side)
        fore = {"fore" + side: 1}
        elbow = lambda d: blend([(.27, {"arm" + side: .3, "fore" + side: .7}), (.34, fore)], d)
        tm.cuffed(m, "wrap", side, [(.330, .068, .072), (.345, .076, .080), (.430, .068, .072), (.525, .050, .054)], elbow, "bark", 1.1)
        # Due radici attorno all'avambraccio, dal gomito al polso.
        across = np.cross(ARM, (0, 0, 1))
        for phase, turns, far in ((0, 1.7, .012), (2.6, -1.3, .010), (4.4, 1.0, .013)):
            path, spots = [], []
            for k in range(8):
                d = .300 + .235 * k / 7
                a = phase + turns * 2 * np.pi * k / 7
                r = np.interp(d, (.30, .345, .430, .525), (.078, .080, .072, .056)) + .004
                path.append(f(tm.along(d) + across * np.cos(a) * r + np.array((0, 0, 1.05 * np.sin(a) * r))))
                spots.append(d)
            snake(m, "root", path, [far * (.6 if k in (0, 7) else 1.0) for k in range(8)], 4, lambda k, s=spots: elbow(s[k]), "root", density=1.1)
        tm.hand(m, side, 1.10, "bark")
        w = {"hand" + side: 1}
        for k, z in enumerate((-.040, -.014, .014, .040)):
            root = tm.along(UPPER + FORE + .125) + INWARD * .020 + (0, 0, z)
            way = ARM + np.array((0, 0, z * 7.0)) + INWARD * rng.uniform(-.1, .35)
            way /= np.linalg.norm(way)
            long = rng.uniform(.10, .165)
            kink = across * rng.uniform(-.020, .020) + (0, 0, rng.uniform(-.015, .015))
            path = [root, root + way * long * .40 + kink, root + way * long * .72 - kink * .4, root + way * long + kink]
            snake(m, "root", [f(p) for p in path], [.012, .009, .006, .002], 4, lambda k: w, "root", density=1.2)
        # Una radice morta che spunta dal gomito.
        root = tm.along(.335) - INWARD * .060
        snake(m, "root", [f(p) for p in (root, root - INWARD * .055 - ARM * .02 + (0, 0, -.02), root - INWARD * .085 - ARM * .075 + (0, 0, -.035))], [.013, .009, .002], 4, lambda k: fore, "root")


PELT = Shoulders([(1.446, .116, .112, -.010), (1.420, .222, .166, -.012), (1.360, .306, .206, -.018), (1.275, .334, .230, -.022), (1.190, .322, .230, -.024)], .46)


def dress_stag(m):
    """La pelliccia sulle spalle col muschio sopra; sotto il cappotto finisce in foglie morte."""
    underneath(m, CLOSED_THIGH)
    tm.coat(m)
    PELT.sheet(m, "mantle", 13, 24, "fur")
    rng = np.random.default_rng(23)
    for row, (y, n, length, lift) in enumerate(((1.425, 13, .12, .055), (1.375, 19, .16, .070), (1.305, 22, .18, .070), (1.225, 24, .22, .055))):
        for k in range(n):
            deg = 22 + (k + rng.uniform(.1, .9)) * 316 / n
            p, away = PELT.at(y + rng.uniform(-.018, .018), deg, .004)
            below, _ = PELT.at(max(y - .09, 1.185), deg, .004)
            down = below - p if row < 3 else np.array((0, -1, 0)) + away * .15
            w = PELT.weights(p)
            plate(m, "tuft", p, down, away, length * rng.uniform(.75, 1.3), rng.uniform(.020, .034), lambda s, w=w: w, "tuftmoss" if y > 1.29 and rng.random() < .42 else "tuft", lift=lift * rng.uniform(.6, 1.3), twist=rng.uniform(-24, 24), density=1.0)
    # Le foglie: rade in alto, fitte all'orlo.
    for y, n in ((.560, 3), (.455, 5), (.370, 8), (.300, 9), (.235, 9)):
        for side in "LR":
            for k in range(n):
                t = .08 + .90 * (k + rng.uniform(.15, .85)) / n
                p, away, w = on_coat(y + rng.uniform(-.025, .025), t, side, .018)
                spin = rng.uniform(-38, 38)
                down = axis_rot(away, spin) @ np.array((0, -1, 0))
                plate(m, "leaf", p, down, away, rng.uniform(.10, .145), rng.uniform(.034, .048), lambda s, w=w: w, "leafmoss" if rng.random() < .22 else "leaf", lift=.022, twist=rng.uniform(-16, 16), density=1.1)
    godet(m, "coatL_stag", "lining_stag")
    for y in (.44, .36, .29, .25):
        p, _, w = on_coat(y, 1.0, "L", .012)
        plate(m, "leaf", p * (rng.uniform(-1, 1), 1, 1), (rng.uniform(-.5, .5), -1, 0), (0, 0, -1), .13, .044, lambda s, w=w: mixed(w, {b.replace("coatL", "coatR"): v for b, v in w.items()}, .5), "leaf", lift=.02, density=1.1)
    # Un cordone di radice in vita.
    ring_ = [np.array((.170 * np.sin(a), 1.0 + .012 * np.sin(a * 3), .134 * np.cos(a))) for a in np.linspace(0, 2 * np.pi, 13)]
    snake(m, "root", ring_, [.013] * 13, 4, lambda k: {"hips": .5, "spine": .5}, "root", front=(0, 1, 0))
    snake(m, "root", [(.020, 1.0, .140), (.034, .93, .166), (.026, .85, .176), (.040, .79, .182)], [.013, .012, .010, .003], 4, lambda k: {"hips": .8, "spine": .2}, "root")


# --- Il tessuto ----------------------------------------------------------------------------------
def one(t, seed):
    """Un numero a caso, sempre lo stesso, per ogni lama: così due penne vicine non sono uguali."""
    return float(noise(t["p"].mean(axis=0)[None] * 97.0, seed)[0])


def paint_feather(t):
    """Nere: il grigio azzurro sta solo sulla costa e sulla punta."""
    u, v = t["u"], t["v"]
    side = np.abs(u - .5) * 2
    barbs = np.abs(np.mod(v * t["h"] / .034 + side * .8, 1) - .5) * 2
    out = shade(t, FEATHER, .12 + t["lit"] * .52 + .16 * (barbs - .5) + .22 * (one(t, 301) - .5) + .20 * smooth(.45, 1, v) * side)
    out = np.where((side < .16)[:, None], shade(t, FEATHER, .40 + t["lit"] * .5 - .3 * v), out)
    return np.where((v > .86)[:, None], shade(t, FEATHER, .46 + t["lit"] * .5), out)


def paint_plume(t):
    side = np.abs(t["u"] - .5) * 2
    out = shade(t, FEATHER, .16 + t["lit"] * .4 + .25 * side)
    out = np.where((side < .18)[:, None], shade(t, ASH, .52), out)
    return np.where((t["v"] > .80)[:, None], shade(t, ASH, .22 + t["lit"] * .45), out)


def paint_crowskin(t):
    p = t["p"]
    out = shade(t, CROW, leather(t, 311, .16))
    seam = (np.abs(p[:, 0]) < .005) | (np.abs(p[:, 1] - 1.560 - np.abs(p[:, 2]) * .15) < .005)
    return line(CROW[4], out, seam & (noise(p * 90, 312) > .45), .6)


def paint_beak(t):
    p, v = t["p"], t["v"]
    out = shade(t, BEAK, leather(t, 315, .40) + .20 * smooth(.2, 0, np.abs(p[:, 0]) / .03) * (t["n"][:, 1] > 0))
    # La bocca: un taglio lungo tutto il becco; tre fasce di metallo; la punta di corno.
    cut = (np.abs(t["n"][:, 1] + .30) < .13) & (v > .12)
    out = line(CROW[0], out, cut, .85)
    for at in (.20, .43):
        out = np.where((np.abs(v - at) < .022)[:, None], shade(t, ASH, .30 + t["lit"] * .6), out)
    return np.where((v > .80)[:, None], shade(t, ASH, .16 + t["lit"] * .55), out)


def paint_lens(t):
    v = t["v"]
    out = shade(t, BRASS, .32 + t["lit"] * .62)
    p = t["p"] - t["p"].mean(axis=0)
    r = np.linalg.norm(p, axis=1)
    glass = v > .62
    out = np.where(glass[:, None], shade(t, ASH, .05 + .2 * t["lit"]), out)
    return line(LENS, out, glass & (r < .0125))


def paint_crowhat(t):
    v = .26 + t["lit"] * .62 + folds(t["p"], np.array((8, 8, 8)), 321) * .45 - wear(t) * .34
    if t["name"] == "brim":
        v -= .24 - .30 * ((1 - t["v"]) * t["h"] < .010)
    return shade(t, CROW, v)


def paint_plain(scale, base, seed, along=(7, 7, 7), amount=.5, light=.75):
    along = np.array(along, float)
    return lambda t: shade(t, scale, base + t["lit"] * light + folds(t["p"], along, seed) * amount - wear(t) * .28)


def paint_bracer(t):
    d = t["v"] * t["h"]
    out = shade(t, CROW, leather(t, 331, .24))
    for at in (.022, .075, .130, .182):
        out = line(CROW[0], out, np.abs(d - at) < .011, .7)
        out = np.where((np.abs(d - at) < .007)[:, None], shade(t, ASH, .22 + t["lit"] * .55), out)
    return out


def paint_talon(t):
    return shade(t, ASH, .06 + t["lit"] * .55 + .42 * t["v"])


# Il Palombaro.
def verdigris(t, out, much=0.0, seed=341):
    """Il verderame: a chiazze, dove l'acqua si ferma."""
    p = t["p"]
    k = noise(p * 13, seed) * .6 + noise(p * 41, seed + 1) * .4 + (1 - t["dark"]) * .35 + much - .06 * t["n"][:, 1]
    return np.where((k > .60)[:, None], shade(t, VERDE, .22 + t["lit"] * .62 + (k - .6) * .5), out)


def paint_brass(t):
    return verdigris(t, shade(t, BRASS, .16 + t["lit"] * .78 - wear(t) * .3))


def paint_helmet(t):
    p = t["p"]
    out = paint_brass(t)
    # Le saldature fra le lastre, e un'ammaccatura.
    across = np.abs(p[:, 1] - 1.715) < .005
    along = (np.abs(p[:, 0]) < .005) & (p[:, 1] > 1.715)
    out = line(BRASS[0], out, across | along, .75)
    dent = np.linalg.norm(p - (-.110, 1.765, .090), axis=1)
    out = np.where((dent < .040)[:, None], shade(t, BRASS, .10 + t["lit"] * .5), out)
    # Colature sotto gli oblò.
    drip = (noise(p * (60, 2, 60), 347) > .66) & (p[:, 1] < 1.62)
    return np.where(drip[:, None], shade(t, VERDE, .20 + t["lit"] * .45), out)


def bolts(t, out, around, high, count, size=.30):
    a = np.abs(np.mod(around * count, 1) - .5) * 2
    out = line(BRASS[0], out, (a < size * 1.7) & (np.abs(high) < .85), .6)
    return np.where(((a < size) & (np.abs(high) < .55))[:, None], shade(t, BRASS, .62 + t["lit"] * .4), out)


def paint_boltring(t):
    return bolts(t, paint_brass(t), t["u"], (t["v"] - .42) / .16, 12)


def paint_window(t):
    v = t["v"]
    p = t["p"]
    out = bolts(t, paint_brass(t), t["u"], (v - .46) / .10, 8)
    glass = v > .64
    x, y = p[:, 0], p[:, 1] - 1.655
    r = np.hypot(x, y)
    # Acqua scura e, in fondo, una luce sola che non illumina niente.
    out = np.where(glass[:, None], shade(t, VERDE, .30 - r * 3.2 + .10 * noise(p * 50, 351)), out)
    out = line(VERDE[3], out, glass & (np.hypot(x - .010, y + .004) < .026), .55)
    out = line(LAMP, out, glass & (np.hypot(x - .010, y + .004) < .0125))
    # La grata.
    bar = glass & ((np.abs(x + .026) < .0050) | (np.abs(x - .036) < .0050) | (np.abs(y - .030) < .0045))
    return np.where(bar[:, None], shade(t, BRASS, .36), out)


def paint_porthole(t):
    out = paint_brass(t)
    glass = t["v"] > .66
    return np.where(glass[:, None], shade(t, VERDE, .10 + .12 * noise(t["p"] * 40, 355)), out)


def paint_hose(t):
    rings = np.mod(t["v"] * t["h"] / .030, 1)
    return shade(t, RUBBER, .10 + t["lit"] * .55 + .32 * (rings > .55))


def paint_rubber(t):
    d = t["v"] * t["h"]
    out = shade(t, RUBBER, .18 + t["lit"] * .70 - wear(t) * .2)
    if t["name"] == "rubber":
        out = verdigris(t, out, -.14, 361)
    return out


def paint_oil(t):
    """La cerata: pieghe grosse e lucide, e il sale che resta in basso."""
    p, y = t["p"], t["p"][:, 1]
    f = folds(p, np.array((6, 5, 6)) if y.mean() > .95 else np.array((8, 2, 8)), 365)
    v = .22 + t["lit"] * .62 + f * .72 + .24 * (f > .22)
    out = shade(t, OILSKIN, v)
    seam = (np.abs(p[:, 0]) < .006) & (y > .95)
    out = line(OILSKIN[0], out, seam, .7)
    salt = smooth(.62, .40, y) * (noise(p * 26, 366) > .62)
    return np.where((salt > .4)[:, None], shade(t, VERDE, .22 + t["lit"] * .4), out)


def paint_strap(t):
    out = shade(t, LEATHER, leather(t, 371, .22))
    return line(LEATHER[0], out, (t["v"] < .16) | (t["v"] > .84), .6)


def paint_lead(t):
    return shade(t, LEAD, .12 + t["lit"] * .70 + (noise(t["p"] * 34, 375) - .5) * .35)


def paint_plumb(t):
    """Il piombo sul petto: una piastra con la corda che lo lega e un numero inciso, consumato."""
    p = t["p"]
    out = paint_lead(t)
    x, y = p[:, 0] - p[:, 0].mean(), p[:, 1] - (p[:, 1].max() + p[:, 1].min()) / 2
    out = np.where((np.abs(np.abs(y) - .044) < .010)[:, None], shade(t, LEATHER, .55 + t["lit"] * .4), out)
    return line(LEAD[0], out, (np.abs(x) < .020) & (np.abs(y) < .022) & ((np.abs(np.abs(y) - .018) < .005) | (np.abs(x - .010) < .005)), .7)


def paint_corselet(t):
    return bolts(t, paint_brass(t), t["u"], (t["v"] - .66) / .09, 14, .26)


# Il Cervo.
def paint_skull(t):
    p, v = t["p"], t["v"]
    q = (p - SKULL_AT) @ axis_rot((1, 0, 0), 38)
    x, up, s = np.abs(q[:, 0]), q[:, 1], q[:, 2]
    out = shade(t, BONE, .30 + t["lit"] * .72 + (noise(p * 40, 381) - .5) * .30 - .35 * (up < -.02))
    # Le narici lunghe, la cucitura del cranio, i denti, una crepa.
    out = line(BONE[0], out, (x < .020 - .05 * np.abs(s - .325)) & (s > .27) & (s < .385) & (up > 0), .92)
    out = line(BONE[1], out, (np.abs(x - .007 * np.sin(s * 160)) < .004) & (s < .24) & (up > 0), .6)
    out = line(BONE[0], out, (up < -.010) & (np.mod(s, .022) < .007) & (s > .16) & (s < .33), .7)
    crack = np.abs(q[:, 0] + .046 - .020 * np.sin(s * 60) - s * .10) < .0035
    out = line(BONE[0], out, crack & (up > 0) & (s > .0) & (s < .15), .8)
    # Il muschio che ci è cresciuto, dalla nuca.
    k = noise(p * 22, 385) + smooth(.09, -.03, s) * .55 + (1 - t["dark"]) * .3
    return np.where((k > .84)[:, None], shade(t, MOSS, .25 + t["lit"] * .6), out)


def paint_socket(t):
    v = t["v"]
    p = t["p"] - t["p"].mean(axis=0)
    out = shade(t, BONE, .28 + t["lit"] * .55)
    out = np.where((v > .50)[:, None], np.tile(BONE[0] * .6, (len(v), 1)), out)
    return line(WISP, out, (v > .72) & (np.linalg.norm(p, axis=1) < .0075))


def paint_antler(t):
    out = shade(t, BONE, .10 + t["lit"] * .50 + .38 * t["v"] ** 2 + (noise(t["p"] * (50, 14, 50), 391) - .5) * .4)
    k = noise(t["p"] * 26, 392) + .25 * t["n"][:, 1]
    return np.where(((k > .74) & (t["v"] < .7))[:, None], shade(t, MOSS, .22 + t["lit"] * .55), out)


def paint_moss(t):
    p = t["p"]
    k = noise(p * 48, 395) * .6 + noise(p * 17, 396) * .4
    return shade(t, MOSS, .02 + t["lit"] * .45 + (k - .4) * .9)


def paint_tuft(scale, seed):
    def go(t):
        hair = noise(np.stack([t["u"] * 7, t["v"] * 1.2, np.full(len(t["u"]), one(t, seed) * 9)], 1), seed + 1)
        return shade(t, scale, .10 + t["lit"] * .50 + (hair - .5) * .60 + .22 * t["v"] + .16 * (one(t, seed) - .5))
    return go


def paint_leaf(scale):
    def go(t):
        side = np.abs(t["u"] - .5) * 2
        vein = np.abs(np.mod(t["v"] * 3.2 - side * .6, 1) - .5) < .10
        out = shade(t, scale, .18 + t["lit"] * .50 + .44 * (one(t, 401) - .5))
        return line(scale[0], out, (side < .14) | vein, .55)
    return go


def paint_root(t):
    grain = noise(np.stack([t["u"] * 6, t["v"] * t["h"] * 16, t["p"][:, 0] * 8], 1), 405)
    return shade(t, ROOT, .14 + t["lit"] * .62 + (grain - .5) * .55)


def paint_bark(t):
    f = folds(t["p"], np.array((22, 7, 22)), 411)
    return shade(t, ROOT, .06 + t["lit"] * .46 + f * .55)


def paint_nape(t):
    """Il cappuccio di pelo del Cervo, col muschio che sale dalla sciarpa."""
    p = t["p"]
    hair = noise(p * (46, 9, 46), 421)
    out = shade(t, FUR, .04 + t["lit"] * .46 + (hair - .5) * .7)
    k = noise(p * 19, 422) + smooth(1.66, 1.50, p[:, 1]) * .25
    return np.where((k > .74)[:, None], shade(t, MOSS, .06 + t["lit"] * .5 + (hair - .5) * .5), out)


def dyed(painter, **scales):
    """Lo stesso disegno con altri colori."""
    def go(t):
        old = {k: getattr(tm, k) for k in scales}
        for k, scale in scales.items():
            setattr(tm, k, scale)
        out = tm.PAINTERS[painter](t)
        for k, scale in old.items():
            setattr(tm, k, scale)
        return out
    return go


# Il cappotto, i calzoni e gli stivali di sempre, tinti per il set.
WORN = ("coatL", "coatR", "lapel", "rim", "sleeve", "lining", "pants", "shirt", "boot", "foot", "sole", "toe", "belt", "pouch")
DYES = dict(
    raven=dict(COAT=np.vstack([CROW, CROW[-1:]]), LINING=CROW[:4], PANTS=CROW, SHIRT=CROW[:4], LEATHER=hexes("060505 0e0c0b 1b1815 2c2722 443c33"), MUD=hexes("070707 0f0f0e 191816 26241f 38342c")),
    diver=dict(PANTS=OILSKIN[:5], LEATHER=np.vstack([RUBBER[:4], RUBBER[3:4]])),
    stag=dict(COAT=HIDE, LINING=FUR[:4], PANTS=HIDE[:5], SHIRT=HIDE[:4], LEATHER=ROOT, MUD=hexes("080706 14110e 221d18 342c24 4a3f33")))
for _set, _scales in DYES.items():
    for _paint in WORN:
        tm.PAINTERS["%s_%s" % (_paint, _set)] = dyed(_paint, **_scales)

tm.PAINTERS.update(nape=paint_nape, feather=paint_feather, plume=paint_plume, crowskin=paint_crowskin, beak=paint_beak, lens=paint_lens, crowhat=paint_crowhat,
                   crowcloth=paint_plain(CROW, .06, 325, light=.5), ashband=paint_plain(ASH, .10, 327, light=.6), bracer=paint_bracer, crowglove=lambda t: shade(t, CROW, leather(t, 335, .22)), talon=paint_talon,
                   brass=paint_brass, helmet=paint_helmet, boltring=paint_boltring, window=paint_window, porthole=paint_porthole, hose=paint_hose, rubber=paint_rubber, rubberhand=paint_rubber,
                   oilskin=paint_oil, oilsleeve=paint_oil, oilskirt=paint_oil, oilrim=lambda t: shade(t, OILSKIN, .55 + t["lit"] * .5), strap=paint_strap, lead=paint_lead, plumb=paint_plumb, corselet=paint_corselet,
                   skull=paint_skull, socket=paint_socket, antler=paint_antler, moss=paint_moss, fur=paint_plain(FUR, .04, 397, light=.45), tuft=paint_tuft(FUR, 398), tuftmoss=paint_tuft(MOSS, 399),
                   leaf=paint_leaf(LEAF), leafmoss=paint_leaf(MOSS), root=paint_root, bark=paint_bark)

# --- I set ---------------------------------------------------------------------------------------
# Nome, testa, mani, vestito e quali pezzi si scrivono da questa figura. Un pezzo si dipinge addosso
# al suo set, così gli angoli riparati sono quelli giusti.
SETS = dict(
    hood=("Di sempre: cappuccio", head_hood, hands_usual, dress_mantle, ("head", "hands", "dress")),
    hat=("Di sempre: cappello", head_hat, hands_usual, dress_collar, ("body", "head", "dress")),
    bare=("Di sempre: capo scoperto", head_bare, hands_usual, dress_collar, ("head",)),
    raven=("Corvo", head_raven, hands_raven, dress_raven, SLOTS[1:]),
    diver=("Palombaro", head_diver, hands_diver, dress_diver, SLOTS[1:]),
    stag=("Cervo", head_stag, hands_stag, dress_stag, SLOTS[1:]))
# Da dove viene un pezzo che il set non scrive.
SHARED = dict(hat=dict(hands="hood"), bare=dict(hands="hood", dress="hat"))
# I vestiti senza lo spacco dietro.
CLOSED_BACK = ("raven", "stag")
PIECE_NAMES = dict(head="Testa", hands="Mani", dress="Vestito")


def build(name):
    _title, head, hands, dress, _own = SETS[name]
    m = Model(bones(), tm.DENSITY, SHEET, SLOTS)
    tm.scarf(m)
    tm.neck(m)
    for m.slot, make in (("head", head), ("hands", hands), ("dress", dress)):
        make(m)
    for part in m.parts:
        if part["slot"] == "dress" and part["paint"] in WORN and name in DYES:
            part["paint"] += "_" + name
    m.finish()
    m.solid = None
    learn_soles(m)
    return m


# --- Controlli e file ----------------------------------------------------------------------------
LOOSE = ("feather", "leaf", "quill", "wing", "moss")


def solid(m):
    """Chi tocca terra: solo gli stivali e il corpo di sempre. Le lame di stoffa e penna no."""
    loose = tm.LOOSE + LOOSE
    m.solid = np.array([not m.parts[q]["name"].startswith(loose) for q in m.part_of])


def checks(name, m):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + "%s: %s" % (name, text)), None if ok else bad.append(text))
    for slot in SLOTS:
        count = sum(m.parts[m.part_of[t[0]]]["slot"] == slot for t in m.tris)
        say(count <= MOST[slot], "%s, %d triangoli (al massimo %d)" % (slot, count, MOST[slot]))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    say(np.allclose(m.amounts.sum(axis=1), 1) and (m.amounts >= 0).all(), "ogni punto è legato alle ossa")
    p = m.pos[m.tris]
    say(np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-8, "nessun triangolo vuoto")
    slot_of = np.array([m.parts[q]["slot"] for q in m.part_of])
    say(m.pos[slot_of == "head"][:, 1].min() > 1.25, "la testa non scende sul vestito")
    # Le maniche dopo il gomito stanno strette, se no escono dai guanti di un altro set.
    for side in "LR":
        mine = np.array([m.parts[q]["name"] == "sleeve" + side for q in m.part_of])
        q = m.pos[mine] * (1 if side == "L" else -1, 1, 1) - tm.SHOULDER
        far = np.linalg.norm(q - np.outer(q @ ARM, ARM), axis=1)[q @ ARM > .32]
        say(far.max() < .071, "manica %s entro il guanto (%.3f)" % (side, far.max()))
    solid(m)
    say(abs(m.pos[m.solid][:, 1].min()) < .002, "le suole sono a terra (%.3f)" % m.pos[m.solid][:, 1].min())
    return bad


def sheet_of(m, texture, path):
    shots = [("idle", 0, 25, 14), ("idle", 0, 90, 14), ("idle", 0, 205, 14), ("run", .23, 60, 14), ("order", .5, 40, 14), ("idle", 0, 25, 45), ("run", .23, -60, 45), ("idle", 0, 180, 45)]
    w, h = 420, 520
    tiles = [snapshot(m, texture, tm.pose_at(m, n, t), a, tilt, w, h, 2.45, 1.10) for n, t, a, tilt in shots]
    rows = [np.concatenate(tiles[k:k + 4], 1) for k in range(0, 8, 4)]
    Image.fromarray(np.concatenate(rows, 0)).save(path)


# Come vuole i modelli e i fogli il gioco; il resto lo scrive Godot importando.
GLB_IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

meshes/ensure_tangents=false
meshes/generate_lods=false
meshes/create_shadow_meshes=false
meshes/light_baking=1
meshes/force_disable_compression=true
animation/import=true
animation/fps=30
gltf/embedded_image_handling=0
"""
PNG_IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


def write(path, data):
    path = os.path.join(HOME, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(data)


def write_new(path, text):
    if not os.path.exists(os.path.join(HOME, path)):
        write(path, text.encode())


def write_texture(path, texture):
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    write(path, data.getvalue())
    write_new(path + ".import", PNG_IMPORT)


def quarter(m, texture, slot):
    x, y = m.corner(slot)
    return texture[y:y + SHEET // 2, x:x + SHEET // 2]


def write_piece(name, slot, m, texture, clips):
    stem = "%s/%s" % (ART, "body" if slot == "body" else "%s_%s" % (slot, name))
    os.makedirs(os.path.join(HOME, ART), exist_ok=True)
    blank = io.BytesIO()
    Image.new("RGB", (1, 1)).save(blank, "PNG")
    write_glb(os.path.join(HOME, stem + ".glb"), m.only(slot), blank.getvalue(), clips if slot == "body" else {}, tm.FPS, skinned=True)
    write_new(stem + ".glb.import", GLB_IMPORT)
    if slot != "body":
        write_texture(stem + ".png", quarter(m, texture, slot))
        write("%s/pieces/%s_%s.tres" % (DATA, slot, name), (PIECE % (stem, stem, ("HEAD", "HANDS", "DRESS").index(slot.upper()), "%s: %s" % (SETS[name][0], PIECE_NAMES[slot].lower()), str(slot == "dress" and name in CLOSED_BACK).lower())).encode())
        return
    for scarf, scale in SCARVES.items():
        tm.SCARF = scale
        write_texture("%s/scarf_%s.png" % (ART, scarf), quarter(m, tm.paint(m), "body"))
    tm.SCARF = SCARVES["ochre"]


PIECE = """[gd_resource type="Resource" script_class="TamerPieceData" format=3]

[ext_resource type="Script" path="res://scripts/resources/tamer_piece_data.gd" id="1"]
[ext_resource type="PackedScene" path="res://%s.glb" id="2"]
[ext_resource type="Texture2D" path="res://%s.png" id="3"]

[resource]
script = ExtResource("1")
slot = %d
title = "%s"
model = ExtResource("2")
cloth = ExtResource("3")
closed_back = %s
"""


def write_data():
    """I set e il guardaroba, dai nomi di qui sopra."""
    for name, (title, *_rest) in SETS.items():
        lines = ['[gd_resource type="Resource" script_class="TamerSetData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/tamer_set_data.gd" id="1"]']
        for slot in SLOTS[1:]:
            lines.append('[ext_resource type="Resource" path="res://%s/pieces/%s_%s.tres" id="%s"]' % (DATA, slot, SHARED.get(name, {}).get(slot, name), slot))
        lines += ["", "[resource]", 'script = ExtResource("1")', 'title = "%s"' % title] + ['%s = ExtResource("%s")' % (s, s) for s in SLOTS[1:]]
        write("%s/sets/%s.tres" % (DATA, name), ("\n".join(lines) + "\n").encode())
    lines = ['[gd_resource type="Resource" script_class="TamerWardrobeData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/tamer_wardrobe_data.gd" id="1"]', '[ext_resource type="Script" path="res://scripts/resources/tamer_set_data.gd" id="set"]',
             '[ext_resource type="PackedScene" path="res://%s/body.glb" id="body"]' % ART]
    lines += ['[ext_resource type="Resource" path="res://%s/sets/%s.tres" id="%s"]' % (DATA, name, name) for name in SETS]
    lines += ['[ext_resource type="Texture2D" path="res://%s/scarf_%s.png" id="%s"]' % (ART, scarf, scarf) for scarf in SCARVES]
    lines += ["", "[resource]", 'script = ExtResource("1")', 'body = ExtResource("body")',
              'sets = Array[ExtResource("set")]([%s])' % ", ".join('ExtResource("%s")' % n for n in SETS),
              "scarves = Array[Texture2D]([%s])" % ", ".join('ExtResource("%s")' % n for n in SCARVES)]
    write("%s/wardrobe.tres" % DATA, ("\n".join(lines) + "\n").encode())


def make(name, args):
    tm.LOOK = name if name in tm.LOOKS else "hat"
    m = build(name)
    bad = checks(name, m)
    if args.check and not args.preview:
        return not bad
    texture = tm.paint(m, 20 if args.quick else 72)
    if args.preview:
        stem, end = os.path.splitext(args.preview)
        sheet_of(m, texture, "%s_%s%s" % (stem, name, end))
        Image.fromarray(texture[:, :, :3]).save("%s_%s_tessuto%s" % (stem, name, end))
        tm.portrait(m, texture).save("%s_%s_volto%s" % (stem, name, end))
    if bad or args.check:
        return not bad
    own = SETS[name][4]
    clips = tm.bake_clips(m) if "body" in own else {}
    for slot in own:
        write_piece(name, slot, m, texture, clips)
    print("%s: scritti %s (tessuto: %d righe su %d)" % (name, ", ".join(own), m.used, SHEET // 2))
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=SETS)
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args.add_argument("--quick", action="store_true", help="angoli riparati alla buona: per provare le forme in fretta")
    args = args.parse_args()
    good = [make(name, args) for name in ([args.only] if args.only else SETS)]
    if not all(good):
        sys.exit("Un controllo non passa: quel set non è stato scritto.")
    if not args.check and not args.preview:
        write_data()


if __name__ == "__main__":
    main()
