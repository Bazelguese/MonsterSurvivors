"""Il corpo base del domatore: chi c'è sotto l'equipaggiamento (Davide, 2026-12-28: "Fai il corpo base").

    python3 tools/tamer_base.py                     sforna modello, tessuto e ritratto in art/tamer/base/
    python3 tools/tamer_base.py --preview <file>    anche un foglio di foto da guardare
    python3 tools/tamer_base.py --check             solo i controlli

Maglia con le maniche arrotolate, avambracci e mani nudi, pantaloni, stivali semplici; viso, sciarpa, ossa
e movimenti sono quelli di sempre (tools/tamer_model.py, tamer_moves.py). Un corpo intero, chiuso da ogni
parte: ci si può mettere sopra un pezzo solo e il resto si vede.
Y in alto, guarda verso +Z, la sinistra è +X.
"""
import argparse
import io
import os
import sys

import numpy as np
from PIL import Image

import tamer_model as tm
from model_core import Model, hexes, noise, ramp, smooth, snapshot, write_glb
from tamer_model import BODY, FORE, INK, INWARD, LEATHER, UPPER, blend, folds, line, ring, shade, sided, tube
from tamer_moves import ARM, bones, learn_soles
from tamer_wardrobe import GLB_IMPORT, PNG_IMPORT, write_new
from wardrobe_core import snake

OUT = os.path.join(tm.OUT, "base")
ATLAS = 512
MOST = 4500          # triangoli: in scena ce n'è uno solo, e un set intero arriva a più di così
SHIRT = hexes("090909 161514 262422 3a3632 534d46")
TROUSERS = hexes("090807 15120f 25201a 393229 51493c")
FACE_SKIN = hexes("33241f 5e4a3f 8b7463 b39a85 cfbca6")
LIPS = hexes("5c3a33 8a6156")
WRAP = hexes("1a1613 3d362e 6b6153 978b78 b8ad98")


def girdle(levels, n=12):
    """Giri attorno al corpo: quota, mezza larghezza, quanto sporge davanti, quanto dietro, quanto è squadrato."""
    a = np.arange(n) * 2 * np.pi / n + np.pi / n
    s, c = np.sin(a), np.cos(a)
    return np.array([np.stack([wide * np.sign(s) * np.abs(s) ** square, np.full(n, y), np.where(c > 0, front, back) * np.abs(c) ** square * np.sign(c)], 1)
                     for y, wide, front, back, square in levels])


def torso(m):
    # Il busto: dal collo alla cintura, con petto, scapole e vita.
    # La maglia è di una taglia in più e cade dritta: sotto non si legge né un uomo né una donna.
    rows = girdle([(1.421, .034, .022, .054, 1), (1.424, .070, .050, .076, 1), (1.404, .104, .060, .084, 1), (1.380, .146, .070, .092, .95), (1.345, .164, .084, .099, .92), (1.280, .152, .098, .104, .9),
                   (1.210, .145, .101, .101, .92), (1.120, .137, .099, .095, .94), (1.050, .149, .109, .104, .95), (1.006, .150, .112, .107, .95), (.984, .131, .095, .094, .95)])

    def weigh(r, c):
        x, y = abs(rows[r][c][0]), rows[r][c][1]
        w = dict(blend(BODY, y))
        # La spalla segue un poco il braccio, se no alzandolo si apre un buco.
        pull = .38 * float(smooth(.08, .15, x)) * float(smooth(1.18, 1.30, y))
        w = {k: v * (1 - pull) for k, v in w.items()}
        w["arm" + ("L" if rows[r][c][0] > 0 else "R")] = pull
        return w

    m.sheet("shirt", rows, weigh, True, density=1.7, paint="shirt")
    # Lo scollo: un giro di stoffa attorno al collo, aperto in tre bottoni.
    drop = lambda g: g - np.outer(np.maximum(np.cos(np.arange(12) * np.pi / 6), 0) ** 2, (0, .030, -.004))
    band = [drop(ring((0, 1.440, -.012), .062, .062, 12)), drop(ring((0, 1.447, -.012), .070, .070, 12)), drop(ring((0, 1.412, -.010), .088, .078, 12))]
    m.sheet("neckband", band, lambda r, c: {"chest": .7, "neck": .3}, True, paint="band")
    hips = girdle([(.990, .128, .090, .090, .95), (.945, .141, .100, .102, .92), (.880, .149, .103, .112, .9), (.825, .139, .094, .108, .9), (.785, .098, .066, .084, .9), (.772, .030, .030, .040, 1)])
    m.sheet("hips", hips, lambda r, c: blend([(.76, {"hips": .6, "thighL": .2, "thighR": .2}), (.90, {"hips": 1}), (.99, {"hips": .5, "spine": .5})], hips[r][c][1])
            if abs(hips[r][c][0]) < .05 else mixed_hip(hips[r][c]), True, density=1.7, paint="trousers")
    belt = girdle([(.992, .134, .094, .094, .94), (.990, .143, .102, .103, .94), (.948, .150, .107, .110, .93), (.946, .142, .099, .102, .93)])
    m.sheet("belt", belt, lambda r, c: {"hips": .7, "spine": .3}, True, density=1.6, paint="belt")
    tm.box(m, (0, .969, .108), (.024, .025, .009), {"hips": .7, "spine": .3}, "buckle", density=1.8)


def mixed_hip(p):
    side = "L" if p[0] > 0 else "R"
    return blend([(.77, {"hips": .45, "thigh" + side: .55}), (.90, {"hips": .92, "thigh" + side: .08}), (.99, {"hips": .5, "spine": .5})], p[1])


def legs(m):
    for side in "LR":
        f, flip = sided(side), side == "R"
        # Coscia, ginocchio, e i pantaloni che si gonfiano appena dove entrano nello stivale.
        rows = [ring((.070, .915, -.004), .068, .090, 10, 18), ring((.080, .835, -.002), .075, .090, 10, 18), ring((.091, .740, .004), .072, .085, 10, 18), ring((.100, .630, .008), .064, .076, 10, 18),
                ring((.105, .555, .018), .060, .072, 10, 18), ring((.107, .505, .014), .056, .067, 10, 18), ring((.108, .455, .002), .065, .073, 10, 18), ring((.110, .395, -.002), .075, .081, 10, 18), ring((.110, .350, -.002), .070, .076, 10, 18), ring((.110, .338, -.002), .056, .060, 10, 18)]
        g = np.array([f(r) for r in rows])
        w = [(.42, {"shin" + side: 1}), (.49, {"shin" + side: .55, "thigh" + side: .45}), (.56, {"thigh" + side: 1}), (.80, {"thigh" + side: 1}), (.93, {"hips": .6, "thigh" + side: .4})]
        m.sheet("leg" + side, g, lambda r, c, g=g, w=w: blend(w, g[r, c, 1]), True, flip, 1.7, paint="trousers")
        boot = [ring((.110, .358, .000), .056, .060, 10, 18), ring((.110, .310, -.004), .062, .068, 10, 18), ring((.110, .240, -.010), .056, .067, 10, 18), ring((.110, .165, -.012), .045, .057, 10, 18), ring((.111, .105, -.008), .046, .060, 10, 18)]
        g = np.array([f(r) for r in boot])
        m.sheet("boot" + side, g, lambda r, c, g=g: blend([(.09, {"foot" + side: .6, "shin" + side: .4}), (.16, {"shin" + side: 1})], g[r, c, 1]), True, flip, 1.7, paint="boot")
        foot(m, side)


def foot(m, side):
    """Il piede, più stretto e basso di quello degli scarponi; la suola è lunga uguale, se no pattina."""
    f, flip = sided(side), side == "R"
    rows = []
    for z, wide, low, high in ((-.105, .034, 0, .100), (-.060, .050, 0, .140), (.015, .049, 0, .142), (.075, .055, 0, .094), (.140, .053, 0, .066), (.185, .026, .010, .042)):
        rows.append([f(np.array((.112 + wide * x, low + (high - low) * y, z))) for x, y in ((0, 1), (-.70, .84), (-1, .30), (-.96, 0), (.96, 0), (1, .30), (.70, .84))])
    rows = np.array(rows)
    m.sheet("foot" + side, rows, lambda r, c: {"foot" + side: 1}, True, flip, 1.4, paint="shoe")
    for r, toe in ((0, False), (5, True)):
        m.sheet("cap", [rows[r], np.repeat(rows[r].mean(axis=0)[None], 7, 0)], lambda r, c: {"foot" + side: 1}, True, flip != toe, paint="shoe")


def arms(m):
    for side in "LR":
        # La manica: dalla spalla a sopra il gomito, con due giri di stoffa arrotolata.
        up = [(-.045, {"chest": .75, "arm" + side: .25}), (.03, {"chest": .2, "arm" + side: .8}), (.07, {"arm" + side: 1}), (UPPER - .04, {"arm" + side: 1}), (UPPER + .05, {"fore" + side: 1})]
        tm.cuffed(m, "sleeve" + side, side, [(-.070, .018, .036), (-.040, .032, .054), (.000, .047, .066), (.060, .052, .064), (.130, .051, .059), (.205, .054, .060)], lambda d: blend(up, d), "sleeve", 1.7, n=10)
        tm.cuffed(m, "roll" + side, side, [(.200, .050, .056), (.192, .060, .066), (.210, .063, .069), (.230, .059, .065), (.234, .063, .069), (.256, .060, .065), (.260, .042, .046)], lambda d: blend(up, d), "roll", 1.5, n=10)
        # Il braccio nudo: gomito, muscolo dell'avambraccio, polso.
        tm.cuffed(m, "bare" + side, side, [(.170, .038, .042), (.225, .037, .040), (.265, .035, .038), (.305, .037, .041), (.345, .036, .041), (.400, .031, .036), (.460, .025, .031), (.500, .0218, .0305), (.522, .0165, .0255)],
                  lambda d: blend(up + [(UPPER + FORE - .03, {"fore" + side: 1}), (UPPER + FORE + .012, {"fore" + side: .25, "hand" + side: .75})], d), "bare", 1.7, 10)
        hand(m, side)
    # Il polso destro è fasciato: morsi vecchi e nuovi.
    tm.cuffed(m, "wrap", "R", [(.414, .028, .034), (.412, .034, .040), (.446, .032, .037), (.480, .029, .036), (.508, .027, .036), (.510, .020, .028)], lambda d: {"foreR": 1}, "wrap", 1.6, 10)


# Le dita, dall'indice al mignolo: dove nascono (avanti, lungo la mano), falangi, larghezza, quanto piega ogni nocca.
FINGERS = ((.0295, .086, (.042, .027, .021), .0112, (12, 30, 18)), (.0095, .091, (.046, .030, .022), .0114, (18, 35, 20)),
           (-.0105, .087, (.043, .028, .021), .0110, (24, 39, 22)), (-.0295, .078, (.034, .021, .019), .0098, (29, 42, 22)))


def hand(m, side, fat=0.0, paints=("palm", "finger", "thumb")):
    """La mano, mezza chiusa come sta una mano che non fa niente: il palmo con la carne del pollice, le nocche ad arco,
    quattro dita vicine con le loro falangi e il pollice che gli va incontro. fat = quanto è più grossa (un guanto).
    Restituisce le punte, dall'indice al pollice: (dove, verso)."""
    f, w, flip = sided(side), {"hand" + side: 1}, side == "R"
    at, z = UPPER + FORE, np.array((0, 0, 1.0))
    spot = lambda d, x, y: tm.along(at + d) + z * x + INWARD * y          # lungo la mano, verso il pollice, verso il palmo
    # Il palmo: ogni giro ha dorso piatto e lato del pollice più grosso. (lungo, metà larghezza, centro, dorso, palmo, polpa)
    rows = []
    for d, half, mid, back, front, thumb in ((-.022, .0296, .000, .0216, .0216, 0), (.010, .0315, .001, .0200, .0225, .005), (.034, .0370, .003, .0185, .0235, .010),
                                             (.060, .0405, .001, .0170, .0205, .006), (.080, .0410, .000, .0150, .0170, .001), (.094, .0360, .000, .0085, .0110, 0)):
        half, back, front = half + fat, back + fat, front + fat
        rows.append([spot(d - .010 * (x / .04) ** 2 * (d > .07), mid + x, y) for x, y in ((half, .000), (half * .74, -back * .86), (0, -back), (-half * .74, -back * .80), (-half, .002),
                                                                                         (-half * .70, front * .84), (0, front * .72), (half * .62, front + thumb))])
    rows.append(np.repeat(np.mean(rows[-1], axis=0)[None] + ARM * .004, 8, 0))
    m.sheet("palm" + side, [[f(p) for p in r] for r in rows], lambda r, c: w, True, not flip, density=2.6, paint=paints[0])
    tips = []
    for x, d, bones_, wide, bends in FINGERS:
        turn, p = 0, spot(d - .020, x * .97, -.002)
        path = [p, spot(d, x, -.0035)]                                     # dentro il palmo, poi la nocca, appena in rilievo
        for long, bend in zip(bones_, bends):
            turn += np.radians(bend)
            path.append(path[-1] + (ARM * np.cos(turn) + INWARD * np.sin(turn)) * long - z * x * .045)
        end = path[-1] - path[-2]
        path.insert(-1, path[-1] - end * .30)
        tips.append((f(path[-1]), f(end / np.linalg.norm(end))))
        k = np.array((1.0, 1.04, .98, .90, .82, .50)) * wide + fat
        snake(m, "finger", [f(q) for q in path], [(r * .93, r) for r in k], 6, lambda q: w, paints[1], density=2.6)
    path = [spot(.004, .010, .008), spot(.030, .034, .013), spot(.058, .050, .019), spot(.079, .0545, .026), spot(.088, .055, .030)]
    snake(m, "thumb", [f(q) for q in path], [(r + fat, q + fat) for r, q in ((.0150, .0165), (.0150, .0160), (.0122, .0128), (.0104, .0118), (.0058, .0070))], 6, lambda q: w, paints[2], density=2.6)
    end = path[-1] - path[-2]
    return tips + [(f(path[-1]), f(end / np.linalg.norm(end)))]


def neck(m):
    rows = [ring((0, 1.525, -.016), .042, .047, 10), ring((0, 1.475, -.016), .041, .046, 10), ring((0, 1.430, -.014), .046, .051, 10), ring((0, 1.385, -.014), .066, .058, 10)]
    m.sheet("neck", rows, lambda r, c: ({"head": .7, "neck": .3}, {"neck": 1}, {"neck": .7, "chest": .3}, {"chest": 1})[r], True, paint="neck")


# --- La testa --------------------------------------------------------------------------------
# Un viso affusolato: zigomi alti, mascella che stringe, mento piccolo. Quota, larghezza, profondità, centro,
# quanto sporge la riga di mezzo, quanto è squadrato.
FACE = ((1.728, .030, .038, -.012, 0, .84), (1.708, .062, .074, -.010, 0, .84), (1.672, .082, .096, -.006, 0, .84), (1.636, .086, .102, -.005, .001, .84), (1.612, .085, .098, -.004, .000, .86),
        (1.594, .084, .098, -.004, .009, .86), (1.572, .079, .097, -.003, .019, .88), (1.557, .073, .096, -.001, .025, .90), (1.548, .070, .095, .000, .007, .92), (1.534, .063, .093, .002, .009, .94),
        (1.518, .054, .089, .004, .004, .96), (1.500, .041, .083, .007, .009, 1), (1.484, .026, .070, .012, .006, 1), (1.474, .010, .046, .022, 0, 1))
# Le colonne sono fitte davanti, dove stanno naso e bocca.
FACE_TURN = np.radians([-180, -145, -112, -86, -64, -43, -25, -10, 0, 10, 25, 43, 64, 86, 112, 145])
# I capelli contro la testa: quota, larghezza, profondità, centro.
SKULL = np.array(((1.420, .078, .082, -.030), (1.500, .084, .092, -.028), (1.560, .092, .101, -.024), (1.620, .097, .112, -.018), (1.680, .096, .114, -.013), (1.716, .084, .101, -.013), (1.746, .054, .070, -.014), (1.758, .020, .028, -.016)))


def face(m):
    s, c = np.sin(FACE_TURN), np.cos(FACE_TURN)
    rows = []
    for y, rx, rz, cz, nose, square in FACE:
        p = np.stack([rx * np.sign(s) * np.abs(s) ** square, np.full(len(s), y), cz + rz * np.sign(c) * np.abs(c) ** (square - .03)], 1)
        p[8, 2] += nose
        p[[7, 9], 2] += nose * .30
        rows.append(tm.grown(p))
    m.sheet("face", rows, lambda r, c: {"head": 1}, True, density=3.3, paint="face")


def ears(m):
    for s in (1, -1):
        ear = tm.grown([[(.080 * s, 1.612, -.004), (.097 * s, 1.616, -.022), (.080 * s, 1.608, -.032)], [(.079 * s, 1.562, .000), (.086 * s, 1.566, -.012), (.079 * s, 1.562, -.022)]])
        m.sheet("ear", ear, lambda r, c: {"head": 1}, False, s < 0, density=1.6, paint="ear")


def on_skull(y, degrees):
    rx, rz, cz = (np.interp(y, SKULL[:, 0], SKULL[:, k]) for k in (1, 2, 3))
    a = np.radians(degrees)
    out = np.array((np.sin(a) / rx, 0, np.cos(a) / rz))
    return np.array((rx * np.sin(a), y, cz + rz * np.cos(a))), out / np.linalg.norm(out)


def lock(m, path, wide, thick=.013, root=.55):
    """Una ciocca: parte larga dalla testa e finisce a punta. path = (quota, gradi, quanto è staccata)."""
    rows = []
    for k, (y, degrees, off) in enumerate(path):
        p, out = on_skull(y, degrees)
        p = p + out * off
        t = k / (len(path) - 1)
        half = wide * (root + (1 - root) * min(t / .35, 1)) * (1 - max(t - .45, 0) / .55) ** .8 + .0008
        side = np.cross((0, 1, 0), out)
        fat = thick * (1 - .75 * t)
        rows.append(tm.grown([p + side * half - out * .003, p + out * fat, p - side * half - out * .003, p - out * .005]))
    m.sheet("lock", rows, lambda r, c: {"head": 1} if path[r][0] > 1.53 else {"head": .55, "neck": .45}, True, density=1.35, paint="lock", hard=False)


def hair(m):
    """Neri e scalati, tirati indietro: una calotta corta e, sopra, ciocche vere di lunghezze diverse."""
    n, a = 14, np.arange(14) * 360 / 14 + 180
    cap = [[on_skull(1.758, 0)[0] * (0, 1, 0) + (0, .004, -.016)] * n]
    for y in (1.746, 1.716, 1.680, 1.635, 1.585, 1.530):
        line = []
        for d in a:
            turn = abs((d + 180) % 360 - 180)
            # L'attaccatura: alta sulla fronte, scende dietro le orecchie.
            low = 1.684 - .012 * np.cos(np.radians(turn * 5)) if turn < 60 else np.interp(turn, (60, 85, 105, 125, 180), (1.660, 1.640, 1.585, 1.530, 1.520))
            line.append(on_skull(max(y, low), d)[0])
        cap.append(line)
    m.sheet("cap", [tm.grown(r) for r in cap], lambda r, c: {"head": 1}, True, density=1.2, paint="hair")
    # Sotto, il giro lungo sul collo; sopra, quello corto; poi i lati e la fronte.
    for d, tip, wide in ((96, 1.446, .021), (118, 1.402, .026), (142, 1.388, .029), (166, 1.410, .029), (190, 1.384, .031), (214, 1.412, .029), (238, 1.392, .027), (263, 1.436, .021)):
        lock(m, [(1.665, d, .000), (1.610, d + 1, .006), (1.550, d + 2, .005), ((1.550 + tip) / 2, d + 3, .004), (tip, d + 6, .008)], wide)
    for d, tip, wide in ((107, 1.520, .024), (132, 1.476, .029), (156, 1.504, .030), (181, 1.462, .031), (205, 1.500, .030), (228, 1.478, .029), (253, 1.528, .023)):
        lock(m, [(1.742, d - 8, .000), (1.700, d - 4, .009), (1.640, d, .013), ((1.640 + tip) / 2, d + 2, .013), (tip, d + 5, .018)], wide)
    for d, tip, wide in ((-80, 1.520, .018), (76, 1.546, .017)):
        lock(m, [(1.738, d * .55, .000), (1.704, d * .78, .009), (1.664, d, .011), (1.630, d * 1.07, .008), (tip, d * 1.12, .006)], wide)
    # Davanti: una ciocca lunga che taglia il viso, una corta dall'altra parte, un ciuffo ribelle.
    for path, wide in ((((1.728, -9, .004), (1.704, -27, .012), (1.660, -44, .010), (1.606, -53, .004), (1.548, -53, -.004), (1.486, -44, -.012)), .0165),
                       (((1.726, 10, .004), (1.704, 26, .012), (1.664, 40, .009), (1.622, 47, .002), (1.574, 45, -.006)), .0145),
                       (((1.732, 3, .004), (1.712, 9, .014), (1.682, 15, .015), (1.654, 13, .010)), .0095)):
        lock(m, path, wide, .009, .7)


# --- Il tessuto ------------------------------------------------------------------------------
def strokes(a, b, lines, wide=.0062):
    """Le pieghe, disegnate a una a una: ognuna è un tratto che si assottiglia, scuro dentro e chiaro sul lato
    che prende luce. lines = (da, a, forza)."""
    out = np.zeros(len(a))
    for (a0, b0), (a1, b1), force in lines:
        da, db = a1 - a0, b1 - b0
        long = np.hypot(da, db)
        along = ((a - a0) * da + (b - b0) * db) / long ** 2
        off = ((a - a0) * db - (b - b0) * da) / long * (1 if db < 0 else -1)
        off = off + .10 * long * (along - along ** 2)          # appena curvo
        w = wide * np.clip(1.15 - along, .2, 1)
        on = (along > 0) & (along < 1)
        dark = on & (np.abs(off) < w)
        light = on & (off >= w) & (off < w * 2.6)
        out = np.where(dark, np.minimum(out, -.30 * force), np.where(light & (out == 0), .17 * force, out))
    return out


SHIRT_FRONT = (((.128, 1.318), (.052, 1.232), 1), ((.134, 1.272), (.072, 1.168), .9), ((-.130, 1.310), (-.060, 1.206), 1), ((-.134, 1.256), (-.092, 1.150), .8), ((.040, 1.262), (.006, 1.150), .6),
               ((.026, .984), (.036, 1.078), .9), ((.068, .984), (.056, 1.046), .8), ((.104, .984), (.112, 1.098), 1), ((-.022, .984), (-.012, 1.040), .7), ((-.058, .984), (-.072, 1.090), 1), ((-.106, .984), (-.098, 1.056), .8))
SHIRT_BACK = (((.126, 1.312), (.040, 1.206), 1), ((.132, 1.250), (.070, 1.130), .8), ((-.126, 1.306), (-.030, 1.222), 1), ((-.130, 1.238), (-.062, 1.108), .9), ((.004, 1.350), (.012, 1.180), .6),
              ((.034, .984), (.022, 1.088), 1), ((.080, .984), (.092, 1.060), .8), ((-.018, .984), (-.026, 1.044), .7), ((-.064, .984), (-.052, 1.096), 1), ((-.108, .984), (-.116, 1.050), .8))
# Sulla manica: giro del braccio (0-1, per .36) e quanto in giù (per .27).
SLEEVE_LINES = (((.020, .246), (.110, .196), 1), ((.150, .250), (.090, .180), .8), ((.200, .246), (.290, .186), 1), ((.330, .250), (.270, .206), .8), ((.040, .070), (.090, .160), .7), ((.190, .060), (.170, .150), .7), ((.300, .076), (.330, .160), .6))
# Le gambe, viste da davanti e da dietro: quanto è in fuori, quota.
TROUSER_LINES = (((.018, .826), (.112, .782), 1), ((.020, .806), (.098, .706), 1), ((.034, .770), (.078, .640), .8), ((.146, .900), (.112, .838), .7), ((.062, .596), (.092, .560), .7),
                 ((.052, .462), (.116, .436), 1), ((.166, .450), (.104, .414), .9), ((.054, .408), (.120, .392), .8), ((.160, .490), (.124, .470), .7))


def paint_shirt(t):
    x, y, z = t["p"].T
    v = .30 + t["lit"] * .50 + (noise(t["p"] * 5.5, 63) - .5) * .16
    v = v + np.where(z > 0, strokes(x, y, SHIRT_FRONT), strokes(x, y, SHIRT_BACK))
    v = v * (.80 + .20 * smooth(.985, 1.03, y))
    out = shade(t, SHIRT, v, 0)
    front = z > 0
    open_ = front & (np.abs(x) < (y - 1.352) * .42)
    placket = front & (y > 1.27)
    out = line(SHIRT[0], out, placket & (np.abs(np.abs(x) - .016) < .0045), .7)
    out = line(SHIRT[0], out, front & (np.abs(y - 1.268) < .005) & (np.abs(x) < .018), .7)
    for at in (1.334, 1.292):
        out = line(tm.BRASS[2], out, front & (np.hypot(x, y - at) < .0085))
    out = np.where(open_[:, None], shade(t, FACE_SKIN, flesh(t, .02), .06), out)
    out = line(SHIRT[0], out, front & (np.abs(np.abs(x) - (y - 1.352) * .42 - .004) < .0055) & (y > 1.345), .75)
    # Le cuciture: fianchi e schiena.
    out = line(SHIRT[0], out, (np.abs(z) < .006) & (y < 1.22), .5)
    # Uno strappo ricucito sul fianco.
    along = (x + .085) * .6 + (y - 1.13) * .8
    cut = front & (np.abs((x + .085) * .8 - (y - 1.13) * .6) < .005) & (np.abs(along) < .042)
    stitch = front & (np.abs((x + .085) * .8 - (y - 1.13) * .6) < .013) & (np.abs(along) < .040) & (np.mod(along, .018) < .006)
    return line(WRAP[2], line(SHIRT[0], out, cut, .8), stitch, .7)


def paint_band(t):
    return shade(t, SHIRT, .42 + t["lit"] * .55, .1)


def paint_sleeve(t):
    v = .30 + t["lit"] * .52 + (noise(t["p"] * 6, 67) - .5) * .14 + strokes(t["u"] * .36, t["v"] * .27, SLEEVE_LINES)
    return shade(t, SHIRT, v, 0)


def paint_roll(t):
    v = .34 + t["lit"] * .62 + folds(np.stack([t["u"] * 9, t["v"] * 1.5, np.zeros(len(t["u"]))], 1), np.ones(3), 69) * .30
    return line(SHIRT[0], shade(t, SHIRT, v, .10), np.abs(t["v"] - .62) < .05, .6)


def flesh(t, base=.10):
    return base + t["lit"] * .74 + (noise(t["p"] * 26, 71) - .5) * .05


def paint_bare(t):
    # Muscoli e tendini accennati; tre graffi lunghi sul sinistro, un morso ad arco sul destro.
    v = flesh(t) - .16 * np.exp(-((t["v"] - .20) / .07) ** 2) * (np.abs(t["n"][:, 2]) < .6)
    out = shade(t, FACE_SKIN, v, .06)
    side = 1 if t["name"].endswith("L") else -1
    d = (t["p"] * (side, 1, 1) - tm.SHOULDER) @ ARM
    z = t["p"][:, 2]
    outer = t["n"][:, 0] * side > .1
    if side > 0:
        for k in range(3):
            slope = z + .016 - k * .018 - (d - .37) * .20
            out = line((104, 62, 50), out, outer & (np.abs(slope) < .0040) & (np.abs(d - .365 - k * .012) < .058 - k * .008), .70)
    else:
        for k in range(6):
            q = np.radians(200 + k * 28)
            out = line((118, 72, 58), out, outer & (np.hypot(z - np.cos(q) * .026, d - .355 - np.sin(q) * .020) < .0056), .7)
    return out


def hand_axes(t):
    """Dove sta un punto della mano: lungo il braccio dal polso, verso il pollice, e quanto guarda il dorso."""
    side = 1 if t["p"][:, 0].mean() > 0 else -1
    p, n = t["p"] * (side, 1, 1) - tm.SHOULDER, t["n"] * (side, 1, 1)
    return p @ ARM - UPPER - FORE, p[:, 2], -n @ INWARD


def paint_palm(t):
    """La pelle è di un tono solo, come il viso; si disegnano appena le nocche e le pieghe del palmo."""
    d, z, back = hand_axes(t)
    out = shade(t, FACE_SKIN, np.minimum(flesh(t), SKIN_TOP), 0)
    for x, far, *_ in FINGERS:
        out = line(FACE_SKIN[1], out, (back > .5) & (np.hypot((z - x) / 1.5, d - far + .012) < .0032), .20)
    crease = np.abs(d - .046 - np.abs(z + .012) * .55) < .0022
    return line(FACE_SKIN[1], out, (back < -.5) & crease, .55)


def paint_finger(t):
    """Una piega per nocca, e l'unghia sul dorso dell'ultima falange."""
    v, side = t["v"], 1 if t["p"][:, 0].mean() > 0 else -1
    out = shade(t, FACE_SKIN, np.minimum(flesh(t), SKIN_TOP), 0)
    thumb = t["name"] == "thumb"
    for at in ((.60,) if thumb else (.545, .765)):
        out = line(FACE_SKIN[1], out, np.abs(v - at) < .013, .24)
    # Il dorso dell'ultima falange guarda avanti: la mano è mezza chiusa.
    over = np.radians(35 if thumb else 66)
    back = (t["n"] * (side, 1, 1)) @ (ARM * np.sin(over) - INWARD * np.cos(over) + (0, 0, .5 * thumb))
    return line(FACE_SKIN[3], out, (np.abs(v - (.84 if thumb else .880)) < (.075 if thumb else .055)) & (back > .72), .55)


def paint_neck(t):
    y = t["p"][:, 1]
    x, z = t["p"][:, 0], t["p"][:, 2]
    v = flesh(t, .06) - .20 * smooth(1.47, 1.51, y)
    # I due tendini che scendono alla fossetta.
    v += .08 * np.exp(-((np.abs(x) - (y - 1.40) * .36 - .006) / .007) ** 2) * (z > 0)
    return shade(t, FACE_SKIN, v, 0)


def paint_trousers(t):
    x, y, z = np.abs(t["p"][:, 0]), t["p"][:, 1], t["p"][:, 2]
    v = .24 + t["lit"] * .58 + (noise(t["p"] * 5.5, 41) - .5) * .16 + strokes(x, y, TROUSER_LINES)
    out = shade(t, TROUSERS, v, 0)
    if t["name"] == "hips":
        out = line(TROUSERS[0], out, (x < .005) & (y < .95), .6)
        return line(TROUSERS[0], out, (np.abs(y - .925 + (x - .09) * .7) < .0045) & (x > .060) & (x < .135) & (z > 0), .7)
    # La tasca grande, di fianco sulla coscia.
    outside = t["n"][:, 0] * np.sign(t["p"][:, 0]) > .35
    in_pocket = np.maximum(np.abs(z - .012) / .046, np.abs(y - .690) / .058)
    out = line(TROUSERS[0], out, outside & (np.abs(in_pocket - 1) < .075), .7)
    out = np.where((outside & (in_pocket < .93) & (y > .722))[:, None], shade(t, TROUSERS, v + .12, 0), out)
    out = line(TROUSERS[0], out, outside & (in_pocket < 1) & (np.abs(y - .720) < .0045), .7)
    out = line(tm.BRASS[2], out, outside & (np.hypot(z - .012, y - .734) < .0075))
    # Una toppa sul ginocchio, cucita.
    here = np.maximum(np.abs(x - .104) / .042, np.abs(y - .520) / .052)
    patch = (here < 1) & (z > .02)
    out = np.where(patch[:, None], shade(t, LEATHER, .24 + t["lit"] * .60 + (noise(t["p"] * 22, 47) - .5) * .20, 0), out)
    edge = (np.abs(here - 1) < .07) & (z > .02)
    out = line(TROUSERS[0], out, edge, .7)
    out = line(WRAP[2], out, (np.abs(here - .84) < .06) & (z > .02) & (np.mod((x + y) * 1, .016) < .007), .55)
    # La cucitura di fianco.
    return line(TROUSERS[0], out, (np.abs(z - .004) < .0045) & (t["n"][:, 0] * np.sign(t["p"][:, 0]) > .3), .55)


def paint_boot(t):
    y, z = t["p"][:, 1], t["p"][:, 2]
    x = np.abs(t["p"][:, 0]) - .110
    ankle = strokes(t["u"] * .40, y, (((.02, .190), (.13, .160), 1), ((.24, .196), (.15, .150), .9), ((.27, .180), (.38, .142), 1), ((.06, .140), (.16, .126), .7), ((.36, .250), (.29, .214), .6)))
    out = shade(t, LEATHER, .22 + t["lit"] * .58 + (noise(t["p"] * 14, 51) - .5) * .16 + ankle * .8, 0)
    # I lacci, sul davanti.
    lane = (z > .02) & (y > .12) & (y < .325)
    out = line(LEATHER[0], out, lane & (np.abs(x) < .026), .75)
    rung = np.mod(y - x * .35, .034) < .0095
    return line(WRAP[1], out, lane & rung & (np.abs(x) < .021), .85)


def paint_belt(t):
    y = t["p"][:, 1]
    out = shade(t, LEATHER, .26 + t["lit"] * .60, .1)
    out = line(LEATHER[4], out, np.abs(np.abs(y - .969) - .015) < .0028, .45)
    return out


def paint_wrap(t):
    turn = np.mod(t["v"] * 3.4 + t["u"], 1)
    out = shade(t, WRAP, .30 + t["lit"] * .60 - .30 * noise(t["p"] * 30, 81) + .15 * turn, .1)
    return line(WRAP[0], out, turn < .20, .6)


SKIN_TOP = .60                                                      # il viso è di un tono solo: più chiari solo naso e cicatrice


def paint_face(t):
    """Il viso: pochi toni netti, occhi ambra a mezza palpebra, bocca seria. Un pixel è 0,0036."""
    base = np.array((0, 1.452, -.005))
    x, y, z = ((t["p"] - base) / tm.HEAD_SCALE + base).T
    ax, front = np.abs(x), z > .02
    # La fronte guarda un po' in su: senza tetto prende il tono dopo, con un taglio dritto sotto i capelli (Davide, 2026-12-28).
    v = np.minimum(.44 + t["lit"] * .30, SKIN_TOP)
    v -= .26 * np.exp(-((y - 1.606) / .013) ** 2 - ((ax - .035) / .022) ** 2) * front     # le orbite
    v += .12 * np.exp(-(x / .006) ** 2) * (y > 1.553) * (y < 1.612)
    out = ramp(FACE_SKIN, v, t["rows"], t["cols"], 0)
    line_ = lambda color, mask, k=1.0: line(color, out, mask, k)
    # Il naso: un'ombra da una parte sola, e la punta.
    out = line_(FACE_SKIN[2], front & (x < -.006) & (x > -.0115) & (y > 1.556) & (y < 1.600), .55)
    out = line_(FACE_SKIN[1], front & (ax < .0105) & (np.abs(y - 1.5495) < .0024), .70)
    # Le occhiaie.
    out = line_(FACE_SKIN[1], front & (ax > .020) & (ax < .047) & (np.abs(y - 1.5880 - (ax - .034) * .10) < .0024), .40)
    # Gli occhi: a mandorla, l'angolo di fuori appena più alto.
    tilt = (ax - .034) * .16
    mid = 1.6010 + tilt
    half = .0084 * np.sqrt(np.maximum(1 - ((ax - .0345) / .0175) ** 2, 0))
    eye = front & (half > 0) & (np.abs(y - mid) < half) & (y < mid + .0048)
    iris = eye & (np.abs(ax - .0335) < .0062)
    out = line_((150, 140, 122), eye)
    out = line_((196, 132, 50), iris)
    out = line_((236, 184, 96), iris & (y < mid - .0010))
    out = line_(INK, iris & (np.abs(ax - .0335) < .0024) & (y > mid - .0030))
    # Le ciglia di sopra: una riga che scappa in fuori.
    out = line_(INK, front & (ax > .0165) & (ax < .0560) & (np.abs(y - (1.6010 + tilt + .0058 - ((ax - .0345) / .0175) ** 2 * .0040)) < .0024))
    # Sopracciglia sottili e quasi dritte.
    brow = 1.6205 + (ax - .015) * .19 - np.maximum(ax - .042, 0) * .55
    out = line_(tm.HAIR[1], front & (ax > .0165) & (ax < .0555) & (np.abs(y - brow) < .0028 - np.maximum(ax - .042, 0) * .06), .78)
    # La bocca: piccola, chiusa, dritta.
    part = 1.5350 - np.maximum(ax - .010, 0) * .16
    out = line_(LIPS[0], front & (ax < .0180) & (y > part) & (y < part + .0066 - ax * .20 - .0014 * np.exp(-(ax / .003) ** 2)), .75)
    out = line_(LIPS[1], front & (ax < .0150) & (y <= part) & (y > part - .0078 + ax * .22), .70)
    out = line_(FACE_SKIN[0], front & (ax < .0195) & (np.abs(y - part) < .0019), .9)
    out = line_(FACE_SKIN[1], front & (ax < .0090) & (np.abs(y - 1.5215) < .0020), .40)
    # La cicatrice: dalla fronte alla guancia, attraverso l'occhio sinistro.
    scar = front & (y > 1.556) & (y < 1.652) & (np.abs(x - .036 - (1.600 - y) * .20) < .0022) & ~eye
    return line_(FACE_SKIN[4], scar, .60)


def paint_scarf(t):
    """Lana pesante: pieghe lunghe che girano col collo, a toni pieni."""
    p = t["p"]
    a = np.arctan2(p[:, 0], p[:, 2])
    wrap = noise(np.stack([np.sin(a) * 1.5, np.cos(a) * 1.5, p[:, 1] * 30 + np.sin(a * 2) * .7], 1), 101)
    return shade(t, tm.SCARF, .30 + t["lit"] * .50 + (np.abs(wrap - .5) ** .6 - .42) * .85, 0)


def paint_tail(t):
    fall = noise(np.stack([t["u"] * 9 + np.sin(t["v"] * 5) * .5, t["v"] * 1.6, np.zeros(len(t["u"]))], 1), 111)
    out = shade(t, tm.SCARF, .36 + t["lit"] * .42 + (np.abs(fall - .5) ** .6 - .42) * .80 - .26 * t["v"], 0)
    d = (1 - t["v"]) * t["h"]
    for at in (.078, .100, .140):
        out = line(tm.SCARF[0], out, np.abs(d - at) < .0065, .85)
    return out


def paint_scalp(t):
    p = t["p"]
    strand = noise(np.stack([t["u"] * 46, t["v"] * 1.2, p[:, 0] * 5], 1), 123)
    return shade(t, tm.HAIR, .08 + t["lit"] * .34 + (strand - .5) * .62, .06)


def paint_ear(t):
    return shade(t, FACE_SKIN, .16 + t["lit"] * .70, .05)


def paint_lock(t):
    """Una ciocca: scura alla radice e in punta, una luce lunga dove piega."""
    strand = noise(np.stack([t["u"] * 7, t["v"] * .8, t["p"][:, 0] * 9], 1), 121)
    shine = np.exp(-((t["v"] - .34) / .13) ** 2)
    return shade(t, tm.HAIR, .10 + t["lit"] * .30 + (strand - .5) * .50 + shine * (.16 + .30 * strand), .06)


def paint_shoe(t):
    y, z = t["p"][:, 1], t["p"][:, 2]
    out = shade(t, LEATHER, .18 + t["lit"] * .58 + .12 * smooth(.09, .16, z) + (noise(t["p"] * 16, 55) - .5) * .14, 0)
    out = line(LEATHER[0], out, np.abs(z - .092 - (y - .05) * .4) < .005, .7)
    out = line(LEATHER[0], out, y < .022)
    return line(LEATHER[3], out, np.abs(y - .028) < .005, .45)


PAINTERS = dict(scarf=paint_scarf, tailcloth=paint_tail, shirt=paint_shirt, band=paint_band, sleeve=paint_sleeve, roll=paint_roll, bare=paint_bare, palm=paint_palm, finger=paint_finger, thumb=paint_finger, neck=paint_neck, ear=paint_ear, lock=paint_lock, shoe=paint_shoe, hair=paint_scalp,
                trousers=paint_trousers, boot=paint_boot, belt=paint_belt, wrap=paint_wrap, face=paint_face)


def build(scarf=True):
    tm.LOOK, tm.MAX_TRIANGLES = "bare", MOST
    m = Model(bones(), tm.DENSITY, ATLAS)
    torso(m)
    legs(m)
    arms(m)
    neck(m)
    if scarf:
        m.density *= 1.5          # la sciarpa è la sua bandiera: la stessa trama fine del resto
        tm.scarf(m)
        m.density /= 1.5
    face(m)
    ears(m)
    hair(m)
    m.finish()
    m.solid = None
    learn_soles(m)
    return m


def bake(name, scarf, args):
    m = build(scarf)
    clips = tm.bake_clips(m)
    bad = tm.checks(m, clips)
    if bad or args.check:
        return not bad
    kept = dict(tm.PAINTERS)
    tm.PAINTERS.update(PAINTERS)
    texture = tm.paint(m, 20 if args.quick else 72)
    tm.PAINTERS.clear()
    tm.PAINTERS.update(kept)
    if args.preview:
        stem, end = os.path.splitext(args.preview)
        tm.sheet_of(m, texture, "%s_%s%s" % (stem, name, end))
        Image.fromarray(texture[:, :, :3]).save("%s_%s_tessuto%s" % (stem, name, end))
        return True
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    open(os.path.join(OUT, name + ".png"), "wb").write(data.getvalue())
    write_glb(os.path.join(OUT, name + ".glb"), m, data.getvalue(), clips, tm.FPS)
    write_new("art/tamer/base/%s.glb.import" % name, GLB_IMPORT)
    write_new("art/tamer/base/%s.png.import" % name, PNG_IMPORT)
    print("Scritto art/tamer/base/%s" % name)
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args.add_argument("--quick", action="store_true", help="angoli riparati alla buona: per provare le forme in fretta")
    args.add_argument("--only", choices=("base", "base_no_scarf"))
    args = args.parse_args()
    # Due: con la sciarpa, come starà nel gioco, e senza, per vedere che sotto non manca niente.
    if not all([bake(name, scarf, args) for name, scarf in (("base", True), ("base_no_scarf", False)) if args.only in (None, name)]):
        sys.exit("Un controllo non passa.")


if __name__ == "__main__":
    main()
