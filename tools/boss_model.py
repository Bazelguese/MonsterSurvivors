"""Il boss in 3D, "L'ultimo domatore": la ricetta (docs/superpowers/specs/2026-12-26-boss-3d-design.md).

    python3 tools/boss_model.py                       sforna il corpo e le quattro creature in art/boss/
    python3 tools/boss_model.py --only squalo         uno solo: body, rampasso, lombrico, squalo o sfinge
    python3 tools/boss_model.py --preview <cartella>  anche le foto da guardare
    python3 tools/boss_model.py --check               solo i controlli

Un domatore di prima, preso dalla corruzione: cammina su quattro braccia e tiene una creatura
chiusa nelle costole. Le creature sono modelli a parte, con l'origine sull'osso "cage".
La posa calma è quella di riposo delle ossa: le altre portano polsi e gomiti sui punti voluti
(arm_to). Forme, tessuto e pose si cambiano qui e si risforna: i file scritti non si ritoccano a
mano. Gli attrezzi sono in tools/model_core.py. Y in alto, guarda verso +Z, la sinistra è +X.
Nel tessuto l'alfa a 0 dice cosa è acceso da solo (gli occhi).
"""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

from model_core import Model, Texels, axis_rot, hexes, noise, ramp, rot, smooth, snapshot, write_glb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "boss")
DENSITY = 150.0      # pixel di tessuto per unità del modello (nel gioco è ingrandito quasi tre volte)
FPS = 24
MAX_BODY, MAX_CREATURE = 4400, 600      # insieme al massimo 5000
CREATURES = ("rampasso", "lombrico", "squalo", "sfinge")
STRETCH = 1.25       # quanto può allungarsi un braccio

# --- Colori, dal più scuro al più chiaro. Viola solo la creatura. -----------------------------
SKIN = hexes("0a0809 1a1315 32282b 554a4b 82746e aea091 d6cbba")
CLAW = hexes("050404 0d0a0a 1b1615 332b28 574c44")
CLOTH = hexes("050607 0c0e10 16191c 24292c 383f42 525a5a")
MUD = hexes("080706 14110e 221d18 342c24 4a3f33")
OCHRE = hexes("120a05 2a1a0b 4a3012 6f4b1c 8f6a30")
MASK = hexes("2a211d 5c4e44 958674 c4b8a2 e2dac8")
FLESH = hexes("060202 160506 330a0b 5c1413 8a2a22")
IRON = hexes("060607 111213 1f2122 34373a 565a5c")
BEAST = hexes("07050d 120a1e 211333 36204f 553878 7a57a0")
TEETH = hexes("3a2a1c 7b6847 b8a67c dccfa8")
EYE, CORE = (255, 46, 28), (255, 100, 58)

HUNCH = axis_rot((1, 0, 0), 13)
PIVOT = np.array([0, 1.15, -.1])


def V(*a):
    return np.array(a, float)


def T(*p):
    """Dal corpo dritto al corpo chino."""
    return HUNCH @ (V(*p) - PIVOT) + PIVOT


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


def frames(pts):
    """Un riferimento per ogni punto di una linea, senza avvitarsi."""
    t = [unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]) for i in range(len(pts))]
    a = V(0, 0, 1) if abs(t[0][2]) < 0.8 else V(1, 0, 0)
    n = unit(a - t[0] * (a @ t[0]))
    out = []
    for k in t:
        n = unit(n - k * (n @ k))
        out.append((n, np.cross(k, n)))
    return out


def curve(keys, count):
    """Una linea morbida fra i punti chiave."""
    k = [np.array(x, float) for x in keys]
    k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]
    out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s)
        f = s - i
        a, b, c, d = k[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def one(bone):
    return lambda r, c: {bone: 1.0}


def by_row(*rows):
    """Un peso per riga: ogni voce è un osso o {osso: peso}. L'ultima vale fino in fondo."""
    def weigh(r, _c):
        w = rows[min(r, len(rows) - 1)]
        return w if isinstance(w, dict) else {w: 1.0}
    return weigh


def tube(m, name, pts, radii, sides, weights, paint=None, density=1.0, flat=1.0, frame=None):
    pts = np.array(pts)
    turn = frames(pts)
    rows = []
    for i, p in enumerate(pts):
        n, b = turn[i] if frame is None else frame
        rows.append([p + (n * np.cos(a) + b * np.sin(a) * flat) * radii[i] for a in 2 * np.pi * np.arange(sides) / sides])
    m.sheet(name, rows, weights, closed=True, paint=paint, density=density)


# --- Le braccia: dove stanno a riposo ----------------------------------------------------------
def leg(s, e, w, f, u=(0, 1, 0), b=(26, -30, -74), spread=1.25):
    return dict(s=s, e=e, w=w, f=f, u=u, b=b, spread=spread)


# spalla (nel corpo dritto), gomito, polso, verso della mano, dorso, pieghe delle dita.
BIG = dict(FL=leg((.17, 1.53, .00), (.66, 1.86, .34), (.50, .21, .84), (.25, -.42, 1)),
           FR=leg((-.17, 1.53, .00), (-.74, 1.64, .36), (-.80, .21, .70), (-.45, -.42, 1)),
           BL=leg((.15, 1.52, -.10), (.94, 1.98, -.40), (1.16, .21, -.22), (.9, -.42, .5)),
           BR=leg((-.15, 1.52, -.10), (-.86, 2.10, -.40), (-1.24, .21, -.36), (-1, -.42, .35)))
SMALL = dict(SL=leg((.15, 1.52, .06), T(.40, 1.22, .16), T(.17, 1.015, .335), (-1, .12, .10), (0, .15, 1), (-8, -22, -30), 1.0),
             SR=leg((-.15, 1.52, .06), T(-.40, 1.16, .16), T(-.15, .915, .325), (1, .02, .06), (0, .15, 1), (-8, -22, -30), 1.0))
ARMS = {**BIG, **SMALL}
HAND = dict(big=1.55, small=.58)
SEGMENTS = (.115, .10, .105)
# Da che parte sta il pollice.
THUMB = dict(FL=1, BL=1, FR=-1, BR=-1, SL=-1, SR=1)

HEAD = T(0, 1.90, .24)
LOOK = rot(8, 0, 0)
HEAD_SIZE = 1.34
CAGE = T(0, 1.15, -.02)


def in_head(x, y, z):
    return HEAD + V(0, .02, 0) + LOOK @ V(x, y, z) * HEAD_SIZE


def mask_point(q, v):
    """Il volto: q dal naso (0) alla tempia (1), v dalla fronte (0) al mento (1)."""
    half = .074 * np.sqrt(max(0, 1 - ((v - .44) / .585) ** 2)) ** .8
    z = .052 * np.sqrt(max(0, 1 - q * q * .93)) - .03 * (v - .4) ** 2
    nose = max(0., 1 - q / .3) ** 2
    z += .016 * nose * smooth(.36, .60, v) * (1 - smooth(.60, .66, v))
    z -= .010 * np.exp(-((q - .45) / .22) ** 2 - ((v - .43) / .09) ** 2)
    z += .005 * np.exp(-(q / .35) ** 2 - ((v - .76) / .04) ** 2)
    return q * half, .098 - .205 * v, z


def finger_base(k, i):
    """Dove nasce un dito e il verso in cui va, nella posa di riposo."""
    a = ARMS[k]
    size = HAND["small" if k in SMALL else "big"]
    f = unit(V(*a["f"]))
    u = unit(V(*a["u"]) - f * (V(*a["u"]) @ f))
    s = np.cross(u, f)
    w = np.array(a["w"], float)
    thumb = THUMB[k]
    if i == 4:
        base, angle, long = w + f * .05 * size + s * .045 * thumb * size, 62 * thumb, .80
    else:
        q = (i - 1.5) / 1.5
        base, angle, long = w + f * (.135 - .02 * abs(q)) * size - s * .045 * q * thumb * size, -17 * q * thumb * a["spread"], [1., 1.14, 1.08, .86][i]
    d = axis_rot(u, angle) @ f
    return base, d, np.cross(d, u), long * size


def finger_points(k, i):
    base, d, axis, long = finger_base(k, i)
    out = [base]
    for length, bend in zip(SEGMENTS, ARMS[k]["b"]):
        out.append(out[-1] + axis_rot(axis, bend) @ d * length * long)
    out = np.array(out)
    if k in BIG:
        out[:, 1] = np.maximum(out[:, 1], .012)
    return out


# --- Lo scheletro ------------------------------------------------------------------------------
TRAIN = [T(0, 1.655, -.12), T(0, 1.10, -.40), T(0, .60, -.56)]
RIB_Y = (1.40, 1.15, .90)


def bones():
    out = [("hips", None, T(0, 1.15, -.10)), ("spine", "hips", T(0, 1.32, -.16)), ("neck", "spine", T(0, 1.63, .0)), ("head", "neck", HEAD + V(0, -.09, -.05)),
           ("ring", "neck", HEAD + V(0, -.10, -.17)), ("cage", "spine", CAGE), ("low0", "hips", T(0, .92, -.18)), ("low1", "low0", T(0, .64, -.07))]
    for side, s in (("L", 1), ("R", -1)):
        out.append(("mask" + side, "head", in_head(s * .072, 0, -.005)))
        x, y, z = mask_point(.47, .442)
        out.append(("eye" + side, "mask" + side, in_head(s * x, y, z)))
        for g, y in enumerate(RIB_Y):
            out.append(("rib%s%d" % (side, g), "spine", T(s * .06, y, -.20)))
        out.append(("cape" + side, "spine", T(s * .14, 1.62, -.02)))
    for k, a in ARMS.items():
        out += [("arm" + k, "spine", T(*a["s"])), ("fore" + k, "arm" + k, a["e"]), ("hand" + k, "fore" + k, a["w"])]
        for i in range(5):
            p = finger_points(k, i)
            out.append(("f%s%da" % (k, i), "hand" + k, p[0]))
            if k in BIG:
                out.append(("f%s%db" % (k, i), "f%s%da" % (k, i), p[1]))
    out += [("train0", "spine", TRAIN[0]), ("train1", "train0", TRAIN[1]), ("train2", "train1", TRAIN[2])]
    knot = HEAD + V(.07, -.145, .0)
    return out + [("tail0", "neck", knot), ("tail1", "tail0", knot + V(.0, -.17, .05))]


# --- Le forme ----------------------------------------------------------------------------------
def build_body():
    m = Model(bones(), DENSITY, 1024)
    torso(m)
    ribs(m)
    for k in BIG:
        limb(m, k)
        hand(m, k)
    for k in SMALL:
        small_arm(m, k)
        hand(m, k)
    head(m)
    rags(m)
    m.finish()
    return m


def torso(m):
    pts = curve([T(0, 1.60, -.10), T(0, 1.42, -.21), T(0, 1.20, -.235), T(0, .98, -.22), T(0, .82, -.13), T(0, .70, -.06), T(0, .56, -.09), T(0, .44, -.16)], 17)
    wide = np.array([.040 + .018 * (i % 2) for i in range(17)]) * np.interp(range(17), [0, 9, 16], [1.1, 1, .25])
    where = ["spine"] * 5 + [dict(spine=.5, hips=.5), "hips", dict(hips=.5, low0=.5)] + ["low0"] * 3 + [dict(low0=.5, low1=.5)] + ["low1"] * 5
    tube(m, "spine", pts, wide, 5, by_row(*where), "bone")
    # La parete dietro le costole, buia dentro.
    g = []
    for i in range(5):
        t = i / 4
        w, d = .312 * np.sin(np.pi * (.30 + .52 * t)) ** .6, .262 * np.sin(np.pi * (.30 + .5 * t)) ** .5
        g.append([T(w * np.sin(a), 1.44 - .60 * t, -d * np.cos(a)) for a in np.radians(np.linspace(-98, 98, 8))])
    where = by_row("spine", "spine", "spine", dict(spine=.5, hips=.5), "hips")
    m.sheet("wall", g, where, paint="void")
    m.sheet("wall", g, where, paint="wall", flip=True)
    pts = curve([T(0, 1.40, -.10), T(0, 1.50, -.075), T(0, 1.60, -.05), T(0, 1.665, -.01), T(0, 1.70, .02)], 6)
    tube(m, "hump", pts, [.15, .205, .185, .115, .06, .045], 9, by_row("spine", "spine", "spine", "spine", dict(spine=.6, neck=.4)), "torso", frame=(V(1, 0, 0), V(0, 0, .72)))
    for s in (-1, 1):
        tube(m, "collar", curve([T(s * .02, 1.545, .075), T(s * .11, 1.565, .09), T(s * .20, 1.54, .02)], 4), [.012, .017, .018, .02], 4, one("spine"), "bone")
    h = HEAD
    pts = curve([T(0, 1.62, -.01), T(0, 1.70, .03) * .6 + (h + V(0, -.12, -.05)) * .4, h + V(0, -.09, -.05)], 5)
    tube(m, "neck", pts, [.058, .044, .040, .043, .046], 6, by_row("spine", dict(spine=.4, neck=.6), "neck", dict(neck=.6, head=.4), "head"), "arm")


def rib_line(side, i, count=6):
    """Una costola, dalla schiena davanti: nel corpo dritto."""
    t = i / 6
    y = 1.45 - .60 * t
    w, d = .335 * np.sin(np.pi * (.30 + .52 * t)) ** .6, .285 * np.sin(np.pi * (.30 + .5 * t)) ** .5
    end = 170 - 12 * abs(t - .4) - 9 * ((i + (side > 0)) % 2)
    out = []
    for k, a in enumerate(np.linspace(8, end, count)):
        r, f = np.radians(a), k / (count - 1)
        out.append(V(side * w * np.sin(r), y + .035 - .10 * f + .04 * f * f, -d * np.cos(r) + .015))
    return out


def ribs(m):
    for side, name in ((-1, "R"), (1, "L")):
        for i in range(7):
            group = (0, 0, 1, 1, 1, 2, 2)[i]
            tube(m, "rib", [T(*p) for p in rib_line(side, i)], [.024, .030, .030, .027, .020, .002], 4, one("rib%s%d" % (name, group)), flat=.75, density=1.1)


def limb(m, k):
    a = ARMS[k]
    sh, el, wr = T(*a["s"]), V(*a["e"]), V(*a["w"])
    big = 1.06 if k[0] == "B" else 1.0
    out = unit(el - (sh + wr) / 2)
    along, down = unit(el - sh), unit(wr - el)
    up = curve([sh, sh * .62 + el * .38 + out * .035, sh * .25 + el * .75 - out * .012, el - along * .01], 5)[:-1]
    low = curve([el + down * .015, el * .80 + wr * .20 + out * .050, el * .45 + wr * .55 + out * .045, el * .15 + wr * .85 - out * .012, wr], 8)
    wide = [.098, .080, .062, .043] + [.056, .063, .065, .052, .036, .026, .0255, .034]
    arm, fore = "arm" + k, "fore" + k
    where = by_row(arm, arm, arm, {arm: .95, fore: .05}, {arm: .2, fore: .8}, fore, fore, fore, fore, fore, fore, {fore: .5, "hand" + k: .5})
    tube(m, "arm", np.concatenate([up, low]), np.array(wide) * big, 6, where, "arm", flat=.80)
    # L'osso del gomito esce dalla pelle.
    s = unit(along - down * .9)
    tube(m, "spur", [el - s * .05, el + s * .015, el + s * .075, el + s * .15], np.array([.046, .044, .024, .002]) * big, 5, one(arm), "spur")


def small_arm(m, k):
    a = ARMS[k]
    sh, el, wr = T(*a["s"]), V(*a["e"]), V(*a["w"])
    arm, fore = "arm" + k, "fore" + k
    pts = [sh, sh * .5 + el * .5, el - unit(el - sh) * .02, el + unit(wr - el) * .02, el * .5 + wr * .5, wr]
    tube(m, "small", pts, [.032, .023, .022, .022, .019, .013], 5, by_row(arm, arm, {arm: .8, fore: .2}, {arm: .2, fore: .8}, fore, {fore: .5, "hand" + k: .5}), "small", density=1.2)


def hand(m, k):
    a = ARMS[k]
    big = k in BIG
    size = HAND["big" if big else "small"]
    w, f = V(*a["w"]), unit(V(*a["f"]))
    u = unit(V(*a["u"]) - f * (V(*a["u"]) @ f))
    s = np.cross(u, f)
    where = by_row({"fore" + k: .5, "hand" + k: .5}, "hand" + k)
    tube(m, "palm", [w - f * .015 * size, w + f * .035 * size, w + f * .10 * size, w + f * .15 * size], np.array([.030, .044, .062, .050]) * size,
         6 if big else 5, where, "hand", flat=.5, frame=(s, u))
    for i in range(5):
        p = finger_points(k, i)
        first, second = "f%s%da" % (k, i), "f%s%db" % (k, i)
        if big:
            pts = [p[0], (p[0] + p[1]) / 2, p[1], (p[1] + p[2]) / 2, p[2], p[3]]
            where = by_row(first, first, {first: .5, second: .5}, second)
            tube(m, "finger", pts, np.array([.021, .0155, .0200, .0140, .0170, .0015]) * size, 4, where, "finger", density=1.1)
        else:
            tube(m, "finger", p, np.array([.021, .019, .016, .0015]) * size, 3, one(first), "finger", density=1.1)


def head(m):
    # Il cappuccio: anelli dal volto all'indietro, con la punta alta.
    prof = [(-.045, .0, .070, .098, 0), (.012, .0, .098, .128, 0), (.040, .004, .112, .146, .0), (.005, .012, .128, .165, .015), (-.06, .02, .128, .162, .03),
            (-.125, .012, .098, .122, .035), (-.170, -.01, .045, .055, .02), (-.18, -.02, .004, .004, .0)]
    rows = []
    for z, y, w, t, peak in prof:
        row = []
        for a in 2 * np.pi * np.arange(12) / 12:
            x, yy = np.sin(a) * w, np.cos(a) * t
            if yy > 0:
                yy += peak * np.cos(a) ** 4
                x *= 1 - .22 * np.cos(a) ** 2
            row.append(in_head(x, y + yy, z - .035 * (1 - np.cos(a)) * (z > 0)))
        rows.append(row)
    m.sheet("hood", rows, one("head"), closed=True, paint="hood", settled=True, flip=True)
    m.sheet("hood", rows[:4], one("head"), closed=True, paint="inhood", settled=True)
    # Il volto, in due metà che si aprono come ante.
    for s, side in ((1, "L"), (-1, "R")):
        g = [[in_head(*(V(s, 1, 1) * mask_point(c / 5, r / 10))) for c in range(6)] for r in range(11)]
        m.sheet("mask" + side, g, one("mask" + side), density=3.2, flip=s < 0)
        back = [[g[r][c] for c in (0, 2, 5)] for r in (0, 3, 6, 8, 10)]
        m.sheet("maskback", back, one("mask" + side), paint="flesh", flip=s > 0)
    # La bocca che c'è dietro: gola e denti da persona. Col volto chiuso non si vede.
    g = [[in_head(.070 * np.sin(a) * np.sin(np.pi * (.12 + .76 * v)), .068 - .166 * v, .000 - .052 * np.cos(a)) for a in np.radians(np.linspace(-90, 90, 6))] for v in np.linspace(0, 1, 6)]
    m.sheet("gum", g, one("head"), paint="throat", density=1.5)
    for s in (-1, 1):
        for i in range(8):
            v = (i + .5) / 8
            y, w, b = .062 - .150 * v, .056 * np.sin(np.pi * (.14 + .72 * v)), .0125 * (1 - .3 * abs(v - .5))
            pts = [in_head(s * w, y, -.004), in_head(s * (w - .016), y, .012), in_head(s * (w - .030), y, .013)]
            tube(m, "tooth", pts, np.array([b, b * .95, b * .5]) * HEAD_SIZE, 4, one("head"), "tooth", density=1.8)


def cloth(m, name, top, drop, rows, tatter, seed, weights, paint="cloth", sway=(0, 0, 0)):
    """Un lembo dai punti in alto (top) a quelli in basso (drop), con l'orlo strappato: due facce."""
    top = np.array(top, float)
    n = len(top)
    cut = 1 - tatter * np.random.default_rng(seed).random(n)
    low = np.array([drop(j) for j in range(n)], float)
    g = []
    for r in range(rows):
        t, row = r / (rows - 1), []
        for j in range(n):
            s = t * cut[j]
            p = top[j] * (1 - s) + low[j] * s
            out = unit(V(p[0], 0, p[2] + 1e-6))
            row.append(p + out * (.022 * np.sin(j * 2.1 + seed) * smooth(0, .5, s) + np.sin(np.pi * s) * .05) + V(*sway) * s * s)
        g.append(row)
    m.sheet(name, g, weights, paint=paint)
    m.sheet(name, g, weights, paint=paint, flip=True)


def rags(m):
    angles = np.linspace(-74, 74, 7)
    top = [T(.15 * np.sin(np.radians(a)), 1.655, -.12 * np.cos(np.radians(a))) for a in angles]
    drop = lambda j: T(.42 * np.sin(np.radians(angles[j])), .10, -.30 - .34 * np.cos(np.radians(angles[j])))
    where = by_row("spine", dict(spine=.5, train0=.5), "train0", dict(train0=.5, train1=.5), "train1", dict(train1=.4, train2=.6), "train2")
    cloth(m, "train", top, drop, 8, .42, 3, where, sway=(0, 0, -.05))
    for s, side in ((-1, "R"), (1, "L")):
        q = np.linspace(58, 138, 5)[::s] * s
        top = [T(.15 * np.sin(np.radians(a)), 1.655 - .03 * (abs(a) - 58) / 80, -.12 * np.cos(np.radians(a))) for a in q]
        drop = lambda j, q=q: T(.37 * np.sin(np.radians(q[j])), 1.20, -.30 * np.cos(np.radians(q[j])))
        cloth(m, "cape", top, drop, 4, .40, 5 + s, by_row("spine", dict([("spine", .4), ("cape" + side, .6)]), "cape" + side))
    for k, (x, z, y, w) in enumerate(((-.10, -.02, .34, .05), (.02, .05, .22, .055), (.12, -.03, .42, .045), (-.01, -.14, .30, .06))):
        top = [T(x + w * q, .97, z) for q in (-1.3, 0, 1.3)]
        cloth(m, "strip", top, lambda j: T(x * 1.15 + w * .8 * (j - 1), y, z + .02), 4, .3, 20 + k, by_row("hips", "low0", dict(low0=.5, low1=.5), "low1"))
    # La sciarpa: quel che resta.
    c = HEAD + V(0, -.125, -.035)
    for dy, r in ((.0, .078), (-.035, .088)):
        loop = [c + V(np.sin(a) * r, dy + .012 * np.sin(2 * a + dy * 60), np.cos(a) * r * .9) for a in 2 * np.pi * np.arange(9) / 9]
        rows = [[p + unit(p - c - V(0, dy, 0)) * ox + V(0, oy, 0) for p in loop] for ox, oy in ((0, .026), (.018, .012), (.018, -.012), (0, -.026))]
        m.sheet("scarf", rows, one("neck"), closed=True, paint="scarf")
    where = by_row("neck", "tail0", "tail0", dict(tail0=.5, tail1=.5), "tail1")
    cloth(m, "tail", [c + V(.055, -.02, .05), c + V(.09, -.02, .02)], lambda j: c + V(.085 + .05 * j, -.40, .12), 6, .2, 9, where, "scarf", (.02, 0, .03))
    # I due anelli del legame, spezzati, dietro la testa.
    middle = HEAD + V(0, .07, -.17)
    for radius, off, a0, a1, turned, count in ((.31, V(0, 0, 0), 38, 332, 0, 14), (.17, V(.235, -.135, .0), -150, 95, 62, 9)):
        r = axis_rot((0, 1, 0), turned) @ axis_rot((1, 0, 0), -8)
        pts = [middle + off + r @ V(np.sin(np.radians(a)) * radius, np.cos(np.radians(a)) * radius, 0) for a in np.linspace(a0, a1, count)]
        wide = np.full(count, .030 if radius > .2 else .022)
        wide[0] = wide[-1] = .007
        tube(m, "ring", pts, wide, 4, one("ring"), "iron", flat=.42)


# --- Le creature: origine al centro della gabbia, guardano +Z ------------------------------------
def build_creature(kind):
    m = Model([("body", None, (0, 0, 0)), ("head", "body", (0, .02, .0))], DENSITY * 1.25, 384)
    dict(rampasso=rampasso, lombrico=lombrico, squalo=squalo, sfinge=sfinge)[kind](m)
    m.finish()
    return m


def eye(m, at, wide, tall, slant, bone="head", way=(0, 0, 1)):
    """Un occhio acceso: una lente inclinata. slant positivo = cattivo, da tutti e due i lati."""
    way = unit(V(*way))
    x = unit(np.cross((0, 1, 0), way))
    y = np.cross(way, x)
    r = axis_rot(way, slant * np.sign(at[0]) if at[0] else 0)
    frame = (r @ x, r @ y * tall / wide)
    at = V(*at)
    tube(m, "eye", [at - way * .015, at, at + way * .008], [wide, wide * .85, wide * .1], 6, one(bone), "glow", frame=frame)


def spike(m, name, a, b, wide, bone, paint="beast", sides=4, flat=.5):
    a, b = V(*a), V(*b)
    tube(m, name, [a, a * .45 + b * .55, b], [wide, wide * .7, wide * .06], sides, one(bone), paint, flat=flat)


def blade(m, name, a, b, wide, bone, paint="beast"):
    """Una pinna o una penna: larga vista da davanti, sottile di taglio."""
    a, b = V(*a), V(*b)
    across = unit(np.cross(b - a, (0, 0, 1)))
    tube(m, name, [a, a * .55 + b * .45, a * .2 + b * .8, b], [wide * .6, wide, wide * .7, wide * .05], 4, one(bone), paint, frame=(across, V(0, 0, .25)))


def claws(m, y=-.03, x=.155, z=.235, count=2):
    """Le zampe davanti, che si aggrappano alle costole."""
    for s in (-1, 1):
        tube(m, "claw", [V(s * .10, y - .05, .04), V(s * (x - .005), y - .055, .15), V(s * x, y - .008, z - .025), V(s * x, y, z)], [.050, .042, .030, .004], 4, one("body"), "beast")
        for k in range(count):
            q = V(s * (x + .024 * (k - (count - 1) / 2)), y - .006, z - .022)
            tube(m, "claw", [q, q + V(0, .006, .030), q + V(0, -.036, .046)], [.013, .012, .001], 3, one("body"), "pale")


def rampasso(m):
    side = (V(1, 0, 0), V(0, 0, .82))
    tube(m, "body", [V(0, y, z) for y, z in ((-.27, -.03), (-.22, -.03), (-.12, -.04), (0, -.05), (.06, -.05))], [.06, .15, .185, .16, .09], 7, one("body"), "beast", frame=side)
    # La testa va in avanti: muso lungo, bocca spalancata.
    face = (V(1, 0, 0), V(0, 1, 0))
    tube(m, "head", [V(0, .10, -.12), V(0, .115, -.07), V(0, .115, .01), V(0, .095, .09), V(0, .070, .155), V(0, .062, .205), V(0, .06, .222)],
         [.004, .115, .128, .100, .060, .046, .002], 8, one("head"), "stripe", frame=face)
    tube(m, "jaw", [V(0, -.01, .0), V(0, -.055, .08), V(0, -.090, .160), V(0, -.093, .180)], [.075, .062, .040, .002], 6, one("head"), "beast", frame=(V(1, 0, 0), V(0, .45, .2)))
    tube(m, "maw", [V(0, .03, -.02), V(0, -.005, .07), V(0, -.02, .13)], [.075, .058, .012], 6, one("head"), "throat", frame=(V(1, 0, 0), V(0, .9, 0)))
    for s in (-1, 1):
        for z, w in ((.10, .058), (.145, .042), (.185, .026)):
            spike(m, "fang", (s * w, .045, z), (s * w * .9, -.012, z + .012), .011, "head", "tooth", 3, 1)
        for z, w in ((.115, .040), (.155, .026)):
            spike(m, "fang", (s * w, -.065, z), (s * w, -.020, z + .006), .010, "head", "tooth", 3, 1)
        tube(m, "ear", [V(s * .085, .185, -.05), V(s * .118, .225, -.055), V(s * .125, .245, -.06)], [.040, .036, .008], 5, one("head"), "beast", flat=.5)
        eye(m, (s * .044, .158, .118), .021, .013, 24, way=(s * .25, .35, 1))
        eye(m, (s * .092, .140, .072), .016, .011, 24, way=(s * .7, .35, 1))
    eye(m, (0, .222, .050), .020, .024, 0, way=(0, .7, 1))
    claws(m)


def lombrico(m):
    # Spire una sull'altra, e il collo che sale davanti.
    a = np.linspace(-.6 * np.pi, 2.15 * np.pi, 15)
    pts = [V(np.sin(q) * .135, -.215 + .175 * k / 14, np.cos(q) * .115 - .03) for k, q in enumerate(a)]
    pts += [V(.075, .015, .10), V(.02, .085, .095), V(-.01, .135, .085)]
    wide = np.array([.003, .045, .068] + [.080] * 10 + [.080, .078, .074, .070, .066]) * np.where(np.arange(18) % 2, 1.10, .92)
    tube(m, "coil", pts, wide, 7, by_row(*(["body"] * 16 + ["head"] * 2)), "ringed")
    c = V(-.012, .150, .115)
    tube(m, "head", [c + V(0, 0, z) for z in (-.085, -.05, .0, .045, .075, .085)], [.004, .078, .098, .084, .048, .002], 7, one("head"), "beast", frame=(V(1, 0, 0), V(0, .88, 0)))
    # L'antenna a fulmine.
    way = [c + V(0, .075, .0), c + V(-.030, .108, .0), c + V(.022, .098, .0), c + V(-.012, .146, -.01)]
    tube(m, "bolt", way, [.017, .015, .015, .002], 4, one("head"), "pale", flat=.5)
    for s in (-1, 1):
        eye(m, (c[0] + s * .042, c[1] + .016, c[2] + .073), .032, .015, 26, way=(s * .45, .15, 1))
        # Le pietre attorno alla bocca.
        for x, y in ((.022, -.046), (.062, -.034)):
            q = V(c[0] + s * x, c[1] + y, c[2] + .072 - x * .45)
            tube(m, "stone", [q - V(0, 0, .02), q, q + V(0, 0, .014)], [.021, .022, .004], 4, one("head"), "pale")
        for k in range(4):
            q = 2.15 * np.pi - k * .55 * np.pi - .3
            p = V(np.sin(q) * .20, -.09 - .035 * k, np.cos(q) * .17 - .03)
            if s > 0:
                spike(m, "stub", p * V(.8, 1, .8), p + V(0, -.02, 0), .018, "body")


def squalo(m):
    up = (V(1, 0, 0), V(0, 1, 0))
    # Il corpo gira su sé stesso dietro la testa.
    pts = curve([V(0, .035, .13), V(0, .03, .02), V(.02, -.02, -.10), V(.12, -.11, -.10), V(.13, -.19, .02), V(.02, -.225, .09), V(-.09, -.21, .06)], 12)
    tube(m, "body", pts, [.040, .085, .105, .110, .105, .095, .082, .068, .052, .038, .026, .012], 7, by_row("head", "head", dict(head=.5, body=.5), "body"), "beast")
    for y in (.055, -.055):
        spike(m, "fluke", (-.075, -.212, .063), (-.145, -.212 + y, .10), .024, "body", flat=.35)
    # Il martello: una sbarra larga, con un occhio per punta.
    xs = (-.232, -.215, -.12, 0, .12, .215, .232)
    bar = [V(x, .055 - .35 * x * x, .135 - .9 * x * x) for x in xs]
    tube(m, "hammer", bar, [.003, .048, .046, .054, .046, .048, .003], 7, one("head"), "beast", frame=(V(0, 1, 0), V(0, 0, 1.25)))
    tube(m, "maw", [V(0, -.012, .06), V(0, -.028, .125), V(0, -.026, .150)], [.075, .064, .018], 7, one("head"), "throat", frame=(V(1, 0, 0), V(0, .50, 0)))
    for k in range(6):
        x = (k - 2.5) * .019
        spike(m, "fang", (x, .004, .150 - 2.4 * x * x), (x, -.036, .152 - 2.4 * x * x), .0095, "head", "tooth", 3, 1)
    spike(m, "fin", (0, .085, .02), (0, .262, -.075), .062, "head", flat=.25)
    for s in (-1, 1):
        eye(m, (s * .196, .046, .148), .027, .019, 20, way=(s * .25, .05, 1))
        blade(m, "flipper", (s * .080, -.03, .03), (s * .215, -.175, .08), .050, "body")


def sfinge(m):
    side = (V(1, 0, 0), V(0, 0, .85))
    tube(m, "body", [V(0, y, z) for y, z in ((-.27, -.03), (-.23, -.03), (-.13, -.04), (-.03, -.02), (.03, .0))], [.06, .155, .165, .125, .07], 7, one("body"), "beast", frame=side)
    # Il copricapo: stretto in cima, largo sulle spalle, aperto davanti.
    rows = []
    for y, w, d, open_ in ((.235, .02, .02, 0), (.225, .075, .070, 0), (.185, .112, .100, 0), (.13, .122, .105, 1), (.06, .140, .105, 1), (-.02, .165, .100, 1), (-.055, .160, .095, 1)):
        row = []
        for q in np.radians(np.linspace(-142, 142, 8)):
            row.append(V(np.sin(q) * w, y, -np.cos(q) * d + .015 + (.02 if open_ else 0)))
        rows.append(row)
    m.sheet("nemes", rows, one("head"), paint="nemes", flip=True)
    m.sheet("nemes", rows[2:], one("head"), paint="void")
    face = (V(1, 0, 0), V(0, 0, .85))
    tube(m, "face", [V(0, .205, .055), V(0, .185, .07), V(0, .135, .075), V(0, .085, .072), V(0, .045, .062), V(0, .03, .055)], [.03, .076, .086, .076, .048, .01], 8, one("head"), "beast", frame=face)
    tube(m, "nose", [V(0, .150, .13), V(0, .105, .150), V(0, .082, .150), V(0, .070, .125)], [.012, .022, .032, .004], 5, one("head"), "beast")
    for s in (-1, 1):
        eye(m, (s * .040, .140, .140), .024, .015, 16, way=(s * .3, .0, 1))
        # Le ali ripiegate, a penne, ai lati.
        for k, (x, y, z) in enumerate(((.205, .235, -.045), (.255, .140, -.015), (.255, .030, .020))):
            blade(m, "feather", (s * .105, -.055 - .02 * k, -.055 + .02 * k), (s * x, y, z), .040, "body", "pale")
    claws(m, -.075, .11, .225)


# --- Il tessuto ----------------------------------------------------------------------------------
def paint(m, quality=60):
    tx = Texels(m)
    if m.names[0] == "body":
        # La creatura è piccola: la si guarda da vicino.
        m_pos, m.pos, tx.p = m.pos, m.pos * 4, tx.p * 4
        tx.occlusion(quality, 160, .02)
        m.pos, tx.p = m_pos, tx.p / 4
    else:
        tx.occlusion(quality, 220, .010)
    n = m.atlas
    img, glow = np.zeros((n, n, 3)), np.zeros((n, n), bool)
    kinds = np.array([p["paint"] for p in m.parts] + ["-"])[tx.part]
    ys, xs = np.mgrid[0:n, 0:n]
    for kind in sorted(set(kinds.flat) - {"-"}):
        q = kinds == kind
        t = dict(p=tx.p[q], n=tx.n[q], u=tx.u[q], v=tx.v[q], ao=tx.ao[q], r=ys[q], c=xs[q])
        t["fine"], t["mid"], t["big"] = noise(t["p"] * 90, 1), noise(t["p"] * 28, 2), noise(t["p"] * 9, 3)
        t["light"] = .5 + .5 * t["n"][:, 1]
        t["base"] = .16 + .62 * t["ao"] ** 1.2 + .14 * (t["light"] - .5) + .16 * (t["mid"] - .5) + .10 * (t["fine"] - .5)
        color, lit = PAINTS[kind](t)
        img[q], glow[q] = color, lit
    return np.dstack([np.clip(img, 0, 255), np.where(glow, 0, 255)]).round().astype(np.uint8)


def shade(t, scale, x, dither=.9):
    return ramp(scale, x, t["r"], t["c"], dither)


def put(color, where, other):
    return np.where(where[:, None], other, color)


def flesh_of(scale_down):
    """Pelle tirata sui tendini; le braccia grandi finiscono nere verso la mano."""
    def go(t):
        u, v, p = t["u"], t["v"], t["p"]
        sinew = np.abs(np.sin(u * 2 * np.pi * 3 + 3 * noise(np.stack([u * 0, v * 9, u * 0], 1), 7)))
        vein = np.abs(noise(p * V(16, 7, 16), 11) - .5) < .022
        x = t["base"] + .11 * sinew - .10 - .16 * vein
        if scale_down:
            x = x - .46 * smooth(.45, .95, v) - .10 * (t["big"] > .55) + .10 * np.exp(-((v - .29) / .04) ** 2) - .12 * smooth(.12, 0, v)
        color = shade(t, SKIN, x)
        bruise = (smooth(.55, .8, t["big"]) * .5)[:, None]
        return color * (1 - bruise) + color * V(.86, .52, .56) * bruise, False
    return go


def paint_finger(t):
    v = t["v"]
    x = t["base"] - .30 + .14 * np.exp(-((v - .36) / .05) ** 2) + .10 * np.exp(-((v - .68) / .04) ** 2) - .10 * v
    nail = shade(t, CLAW, t["base"] + .35 * np.exp(-((t["u"] - .3) / .1) ** 2))
    return put(shade(t, SKIN, x), v > .70, nail), False


def paint_bone(tip):
    def go(t):
        cracks = np.abs(noise(t["p"] * V(60, 14, 60), 5) - .5) < .03
        return shade(t, SKIN, t["base"] + .10 - (.30 * smooth(.86, 1, t["v"]) if tip else 0) - .22 * cracks), False
    return go


def paint_cloth(hood):
    def go(t):
        v = t["v"]
        x = t["base"] * .92 + .42 * (noise(t["p"] * V(22, 3.5, 22), 8) - .5) - .03
        if hood:
            x = x - .7 * (1 - smooth(.06, .16, v)) + .14 * np.exp(-((v - .20) / .02) ** 2)
            return shade(t, CLOTH, x), False
        dirt = smooth(.45, 1., v + .4 * (t["mid"] - .5)) > .5
        color = put(shade(t, CLOTH, x), dirt, shade(t, MUD, t["base"]))
        return put(color, v > .975, color * 1.35 + 6), False
    return go


def paint_iron(t):
    color = shade(t, IRON, t["base"] + .1 + .25 * (t["mid"] > .72))
    rust = smooth(.42, .7, .6 * t["big"] + .4 * t["mid"])[:, None]
    return color * (1 - rust) + color * V(1.35, .82, .58) * rust, False


def paint_beast(style):
    """La creatura: viola cupo, col pelo o le placche; di più chiaro solo quanto serve a riconoscerla."""
    def go(t):
        u, v, ao = t["u"], t["v"], t["ao"]
        x = .10 + .48 * ao * smooth(.0, .5, ao) + .24 * (t["light"] - .4) + .20 * (noise(t["p"] * V(70, 20, 70), 6) - .5)
        if style == "pale":
            x = x + .16
        elif style == "ringed":
            x = x - .30 * (np.abs(np.sin(v * np.pi * 17)) < .30) + .08
        elif style == "nemes":
            x = x + .26 * (np.sin(v * 46 + 2.5 * np.abs(u - .5)) > 0) - .06
        elif style == "stripe":
            # Le strisce della maschera del Rampasso.
            x = x + .22 * (np.abs(np.abs(((u + .25) % 1) - .5) - .16) < .06) * (v > .2)
        return shade(t, BEAST, x), False
    return go


def paint_eye(t):
    return put(np.tile(V(*EYE), (len(t["v"]), 1)), t["v"] > .62, V(*CORE)), True


def paint_mask(s):
    def go(t):
        u, v, p = t["u"], t["v"], t["p"]
        x = .62 + .30 * t["ao"] + .10 * (t["light"] - .5) + .10 * (t["big"] - .5) - .34 * smooth(.55, 1., u)
        x = x - .16 * smooth(.35, .75, noise(p * 40, 21)) * smooth(.3, 1, v)
        socket = ((u - .50) / .25) ** 2 + ((v - .44) / .058) ** 2
        x = x - .42 * np.exp(-np.maximum(socket - 1, 0) * .55)
        x = x - .22 * np.exp(-((v - .325 - .10 * (u - .4) ** 2) / .012) ** 2) * (u > .16) * (u < .8)
        x = x - .28 * np.exp(-((u - .10) / .05) ** 2 - ((v - .625) / .012) ** 2)
        color = put(shade(t, MASK, x, .7), socket < 1, V(9, 5, 6))
        iris = ((u - .47) / .095) ** 2 + ((v - .442) / .026) ** 2 < 1
        color = put(color, iris, V(*EYE))
        lip = (np.abs(v - .765 - .012 * np.cos(u * 6)) < .008 + .010 * (1 - u / .36)) & (u < .36)
        color = put(color, lip, V(38, 20, 18))
        color = put(color, (np.abs(v - .800) < .010) & (u < .20), color * V(.86, .52, .56))
        tear = (np.abs(u - .44 - .03 * np.sin(v * 30)) < .018) & (v > .47) & (v < (.90 if s > 0 else .66))
        color = put(color, tear, color * V(.55, .30, .28))
        split = np.abs(u - .012 - .035 * np.abs(np.sin(v * 21 + 1)) * noise(np.stack([v * 30, v * 0, v * 0], 1), 3)) < .006
        color = put(color, split, V(24, 16, 14))
        if s > 0:
            for start, slope in ((.17, .28), (.30, -.16)):
                color = put(color, (np.abs(v - start - slope * u - .03 * np.sin(u * 17)) < .006) & (u < .75), V(40, 30, 26))
        return color, iris
    return go


PAINTS = {
    "arm": flesh_of(True), "small": flesh_of(False), "torso": flesh_of(False), "finger": paint_finger,
    "hand": lambda t: (shade(t, SKIN, t["base"] - .34 + .1 * np.abs(np.sin(t["u"] * 14))), False),
    "bone": paint_bone(False), "rib": paint_bone(True), "spur": lambda t: (shade(t, SKIN, t["base"] + .22 - .1 * (t["fine"] > .6)), False),
    "wall": lambda t: (shade(t, SKIN, t["base"] - .22 - .15 * (np.sin(t["v"] * 44) > .4)), False),
    "void": lambda t: (shade(t, FLESH, .30 * t["ao"] + .10 * t["mid"]), False),
    "inhood": lambda t: (shade(t, CLOTH, .22 * t["ao"]), False), "hood": paint_cloth(True), "cloth": paint_cloth(False),
    "scarf": lambda t: (shade(t, OCHRE, t["base"] - .06 + .22 * (noise(t["p"] * V(18, 60, 18), 4) - .5) - .2 * smooth(.6, 1, t["v"])), False),
    "iron": paint_iron, "maskL": paint_mask(1), "maskR": paint_mask(-1),
    "flesh": lambda t: (shade(t, FLESH, t["base"] * .8 + .25 * np.abs(np.sin(t["v"] * 40)) - .1), False),
    "throat": lambda t: (shade(t, FLESH, .15 + .5 * np.abs(t["u"] - .5) + .12 * np.sin(t["v"] * 60)), False),
    "tooth": lambda t: (shade(t, TEETH, .55 + .35 * t["ao"] + .1 * (t["mid"] - .5) - .30 * (1 - smooth(0, .4, t["v"]))), False),
    "beast": paint_beast(""), "pale": paint_beast("pale"), "ringed": paint_beast("ringed"), "nemes": paint_beast("nemes"), "stripe": paint_beast("stripe"),
    "glow": paint_eye,
}


# --- Le pose -------------------------------------------------------------------------------------
def frame_of(way, up):
    y = unit(np.asarray(way, float))
    x = unit(np.asarray(up, float) - y * (np.asarray(up, float) @ y))
    return np.stack([x, y, np.cross(x, y)], 1)


class Pose(dict):
    """Una posa: {osso: (rotazione, spostamento)}, come la vuole Model.posed."""

    def __init__(self, m):
        super().__init__()
        self.m = m
        self.pull = {}      # quanto si è allungato ogni braccio

    def turn(self, bone, matrix):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (matrix @ old[0], old[1])
        return self

    def move(self, bone, by):
        old = self.get(bone, (np.eye(3), np.zeros(3)))
        self[bone] = (old[0], old[1] + np.asarray(by, float))
        return self

    def arm_to(self, k, wrist, elbow, way, up, bends=None, spread=None):
        """Porta il polso su wrist col gomito verso elbow: due ossa che tengono la loro misura e si
        allungano solo se il punto è troppo lontano. Il corpo deve essere già al suo posto."""
        m, a = self.m, ARMS[k]
        names = ("arm" + k, "fore" + k, "hand" + k)
        s0, e0, w0 = (m.rest[m.index(b)] for b in names)
        rs, os_ = m.globals_of(self)
        chest = m.parents[m.index(names[0])]
        base = rs[chest]
        sh = os_[chest] + base @ (s0 - m.rest[chest])
        wrist = np.asarray(wrist, float)
        upper, fore = np.linalg.norm(e0 - s0), np.linalg.norm(w0 - e0)
        reach = np.linalg.norm(wrist - sh)
        pull = max(1.0, reach / ((upper + fore) * .995))
        self.pull[k] = pull
        upper, fore = upper * pull, fore * pull
        line = unit(wrist - sh)
        reach = max(reach, abs(upper - fore) * 1.02)
        cos = np.clip((upper ** 2 + reach ** 2 - fore ** 2) / (2 * upper * reach), -1, 1)
        pole = np.asarray(elbow, float) - sh
        pole = unit(pole - line * (pole @ line))
        el = sh + line * cos * upper + pole * np.sqrt(1 - cos * cos) * upper
        # Il piano del gomito: lo stesso per le due ossa, se no un braccio molto piegato si ribalta.
        plane, plane0 = np.cross(pole, line), np.cross(e0 - s0, w0 - s0)
        turn_arm = frame_of(el - sh, plane) @ frame_of(e0 - s0, plane0).T
        turn_fore = frame_of(wrist - el, plane) @ frame_of(w0 - e0, plane0).T
        turn_hand = frame_of(way, up) @ frame_of(a["f"], a["u"]).T
        self[names[0]] = (base.T @ turn_arm, np.zeros(3))
        self[names[1]] = (turn_arm.T @ turn_fore, (e0 - s0) * (pull - 1))
        self[names[2]] = (turn_fore.T @ turn_hand, (w0 - e0) * (pull - 1))
        for i in range(5):
            self.finger(k, i, bends[i] if bends is not None and np.ndim(bends) == 2 else bends, spread)
        return self

    def finger(self, k, i, bends, spread):
        a = ARMS[k]
        _base, d, axis, _long = finger_base(k, i)
        old = a["b"]
        new = old if bends is None else bends
        first = new[0] - old[0]
        turn = axis_rot(axis, first)
        if spread is not None and i < 4:
            f = unit(V(*a["f"]))
            u = unit(V(*a["u"]) - f * (V(*a["u"]) @ f))
            turn = axis_rot(u, -17 * (i - 1.5) / 1.5 * THUMB[k] * (spread - a["spread"])) @ turn
        self["f%s%da" % (k, i)] = (turn, np.zeros(3))
        if k in BIG:
            self["f%s%db" % (k, i)] = (axis_rot(axis, ((new[1] + new[2]) - (old[1] + old[2])) / 2 - first), np.zeros(3))

    def stay(self, *arms):
        """Queste mani restano dove sono mentre il corpo si muove."""
        for k in arms:
            a = ARMS[k]
            _r, os_ = self.m.globals_of(self)
            self.arm_to(k, a["w"], np.asarray(a["e"]) + os_[0] - self.m.rest[0], a["f"], a["u"])
        return self

    def open_face(self, share):
        for s, side in ((1, "L"), (-1, "R")):
            self["mask" + side] = (axis_rot(LOOK @ V(0, 1, 0), s * 34 * share), LOOK @ V(s * .050, -.006 * s, .036) * HEAD_SIZE * share)
        return self

    def open_cage(self, share):
        for s, side in ((1, "L"), (-1, "R")):
            for g in range(3):
                self["rib%s%d" % (side, g)] = (axis_rot(HUNCH @ V(0, 0, 1), s * 9 * (1 - g) * share) @ axis_rot(HUNCH @ V(0, 1, 0), s * (50 + 4 * g) * share), np.zeros(3))
        return self


def calm(m):
    return Pose(m)


def order(m):
    """Una mano piccola indica, una enorme si alza."""
    p = Pose(m).move("hips", (.03, .03, .02)).turn("hips", rot(-3, -4, 0))
    p.turn("head", rot(-3, -9, 0)).stay("FL", "BL", "BR", "SL")
    p.arm_to("FR", (-.92, 2.50, .95), (-1.4, 1.7, .10), (.20, -.62, .80), (0, .75, .6), (18, -26, -44), 1.7)
    p.arm_to("SR", T(-.76, 1.41, .58), T(-.50, 1.10, .20), (-.75, .06, 1), (0, 1, 0), [(3, 0, -3), (-60, -80, -50), (-65, -90, -60), (-70, -90, -60), (-20, -40, -40)])
    return p


def split(m):
    """Sotto metà vita: la faccia si apre."""
    p = Pose(m).move("hips", (0, -.05, .06)).turn("head", rot(2, -6, 0)).open_face(1.0)
    p.stay("FL", "FR", "BL", "BR")
    return p


def down(m):
    """A terra: le braccia cedono e la gabbia si spalanca."""
    p = Pose(m).move("hips", (0, -.66, .04)).turn("neck", rot(8, 0, 4)).turn("head", rot(10, 14, 16)).open_cage(1.0)
    p.turn("low0", rot(-56)).turn("low1", rot(-34)).turn("train0", rot(4)).turn("train1", rot(28)).turn("train2", rot(42)).move("cage", HUNCH @ V(0, -.01, .09))
    flat = (4, -8, -14)
    p.arm_to("FL", (1.22, .10, 1.12), (.9, 3, .2), (.5, -.06, 1), (0, 1, 0), flat, 1.1).arm_to("FR", (-1.10, .10, 1.24), (-1.0, 3, .2), (-.3, -.06, 1), (0, 1, 0), flat, 1.1)
    p.arm_to("BL", (1.86, .10, .22), (1.3, 3, -.8), (1, -.06, .3), (0, 1, 0), flat, 1.1).arm_to("BR", (-1.90, .10, .26), (-1.4, 3, -.8), (-1, -.06, .4), (0, 1, 0), flat, 1.1)
    limp = (-4, -14, -20)
    p.arm_to("SL", (.50, .47, .40), (.9, .9, .1), (.2, -1, .3), (0, .2, 1), limp).arm_to("SR", (-.52, .44, .42), (-.9, .9, .1), (-.2, -1, .3), (0, .2, 1), limp)
    return p


POSES = {"calm": calm, "order": order, "down": down, "split": split}


# --- Controlli e file ----------------------------------------------------------------------------
def say(bad, ok, text):
    print(("[ok] " if ok else "[NO] ") + text)
    if not ok:
        bad.append(text)


def check_shape(m, limit, bad):
    say(bad, len(m.tris) <= limit, "triangoli: %d (al massimo %d)" % (len(m.tris), limit))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(bad, not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    say(bad, np.allclose(m.amounts.sum(axis=1), 1) and (m.amounts >= 0).all(), "ogni punto è legato alle ossa, pesi che fanno 1")
    p = m.pos[m.tris]
    say(bad, np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-9, "nessun triangolo vuoto")
    say(bad, m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))


def points_of(m, name, bone=None):
    """I punti delle parti con quel nome, legati soprattutto a quell'osso."""
    parts = [k for k, q in enumerate(m.parts) if q["name"] == name]
    keep = np.isin(m.part_of, parts)
    return keep & (m.joints[:, 0] == m.index(bone)) if bone else keep


def check_body(m, poses, bad):
    check_shape(m, MAX_BODY, bad)
    say(bad, set(poses) == set(POSES), "le quattro pose ci sono")
    spun = [(n, k) for n, p in poses.items() for k in ARMS if "fore" + k in p and np.trace(p["fore" + k][0]) < -.5]
    say(bad, not spun, "nessun gomito si ribalta %s" % spun)
    for name, pose in poses.items():
        at = m.posed(pose)
        say(bad, at[:, 1].min() > -.03, "%s: niente sotto terra (il punto più basso è a %.3f)" % (name, at[:, 1].min()) + ("" if at[:, 1].min() > -.03 else " " + ", ".join(sorted({m.parts[k]["name"] for k in m.part_of[at[:, 1] < -.03]}))))
        raised = {"order": ("FR",)}.get(name, ())
        lows = [at[np.isin(m.joints[:, 0], [m.index(b) for b in m.names if b.startswith("f" + k)]), 1].min() for k in BIG if k not in raised]
        say(bad, max(lows) < .05, "%s: le mani toccano terra (la più alta è a %.3f)" % (name, max(lows)))
        say(bad, max(pose.pull.values(), default=1) <= STRETCH, "%s: le braccia si allungano al massimo di %.0f%%" % (name, 100 * max(pose.pull.values(), default=1) - 100))
        for k in BIG:
            # Un braccio che si strozza al gomito: si guarda quanto è largo ogni anello.
            worst = 1.0
            for q, part in enumerate(m.parts):
                if part["name"] == "arm" and m.joints[np.where(m.part_of == q)[0][0], 0] == m.index("arm" + k):
                    ring = lambda pts: pts[m.part_of == q].reshape(-1, 7, 3)
                    wide = lambda g: np.linalg.norm(g - g.mean(1, keepdims=True), axis=2).mean(1)
                    worst = (wide(ring(at)) / wide(ring(m.pos))).min()
            if worst < .6:
                say(bad, False, "%s: il braccio %s si strozza (%.2f)" % (name, k, worst))
    _r, joints = m.globals_of(poses["order"])
    say(bad, np.linalg.norm(joints[m.index("handFR")] - (-.92, 2.50, .95)) < .01, "la mano va sul punto chiesto")
    say(bad, m.pos[:, 1].max() < 2.35, "alto %.2f" % m.pos[:, 1].max())


def cage_room(p):
    """Quanto un punto riempie lo spazio dentro le costole chiuse: sotto 1 ci sta."""
    q = HUNCH.T @ (p + CAGE - PIVOT) + PIVOT
    t = np.clip((1.45 - q[1]) / .60, 0, 1)
    w, d = .335 * np.sin(np.pi * (.30 + .52 * t)) ** .6 - .02, .285 * np.sin(np.pi * (.30 + .5 * t)) ** .5 - .02
    return (q[0] / w) ** 2 + ((q[2] - .015) / d) ** 2


def check_creature(m, bad):
    check_shape(m, MAX_CREATURE, bad)
    keep = ~points_of(m, "claw")
    room = np.array([cage_room(p) for p in m.pos[keep]])
    names = sorted({m.parts[k]["name"] for k in m.part_of[keep][room > 1]})
    say(bad, room.max() <= 1, "sta dentro le costole (al peggio %.2f) %s" % (room.max(), ", ".join(names)))
    say(bad, m.pos[keep][:, 1].min() > -.30 and m.pos[keep][:, 1].max() < .30, "sta fra la prima costola e l'ultima (da %.2f a %.2f)" % (m.pos[keep][:, 1].min(), m.pos[keep][:, 1].max()))
    eyes = [k for k, q in enumerate(m.parts) if q["name"] == "eye"]
    ahead = [m.pos[m.part_of == k][:, 2].mean() > .03 for k in eyes]
    say(bad, len(eyes) >= 2 and all(ahead), "occhi accesi, davanti: %d" % len(eyes))


def outline(m):
    """La sagoma vista da davanti, piccola: serve a dire se due creature si somigliano."""
    white = np.full((m.atlas, m.atlas, 3), 255, np.uint8)
    return snapshot(m, white, {}, 0, 0, 48, 48, .62, 0, back=(0, 0, 0)).max(2) > 0


def make(kind, args):
    print("--- %s" % kind)
    bad = []
    body = kind == "body"
    m = build_body() if body else build_creature(kind)
    poses = {name: go(m) for name, go in POSES.items()} if body else {}
    if body:
        check_body(m, poses, bad)
    else:
        check_creature(m, bad)
    if args.check and not args.preview:
        return not bad
    texture = paint(m)
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        if body:
            tiles = [snapshot(m, texture, poses[n], t, 6, 480, 480, 2.9, 1.18) for n in POSES for t in (28, -30, 160)]
            rows = [np.concatenate(tiles[k:k + 6], 1) for k in (0, 6)]
        else:
            rows = [np.concatenate([snapshot(m, texture, {}, t, 0, 420, 420, .62, 0) for t in (0, 30, -60, 180)], 1)]
        Image.fromarray(np.concatenate(rows, 0)).save(os.path.join(args.preview, kind + ".png"))
        Image.fromarray(texture[:, :, :3]).save(os.path.join(args.preview, kind + "_tessuto.png"))
    if bad or args.check:
        return not bad
    os.makedirs(OUT, exist_ok=True)
    name = "boss" if body else "creature_" + kind
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, name + ".glb")
    write_glb(path, m, data.getvalue(), {n: ([p, p], False) for n, p in poses.items()}, FPS)
    print("Scritti art/boss/%s.glb e .png, impronta %s" % (name, hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))
    return True


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=("body",) + CREATURES)
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    good = [make(kind, args) for kind in ([args.only] if args.only else ("body",) + CREATURES)]
    if not args.only:
        shapes = {k: outline(build_creature(k)) for k in CREATURES}
        alike = max((shapes[a] & shapes[b]).sum() / (shapes[a] | shapes[b]).sum() for i, a in enumerate(CREATURES) for b in CREATURES[i + 1:])
        bad = []
        say(bad, alike < .85, "le creature hanno sagome diverse (le due più simili si coprono al %.0f%%)" % (alike * 100))
        good.append(not bad)
    if not all(good):
        sys.exit("Un controllo non passa: quel modello non è stato scritto.")


if __name__ == "__main__":
    main()
