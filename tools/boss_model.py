"""Il boss in 3D, "L'ultimo domatore": la ricetta (docs/superpowers/specs/2026-12-26-boss-3d-design.md).

    python3 tools/boss_model.py                       sforna art/boss/boss.glb e boss.png
    python3 tools/boss_model.py --preview <cartella>  anche le foto da guardare
    python3 tools/boss_model.py --check               solo i controlli
    python3 tools/boss_model.py --strip <cartella> [--only slamL,run]  i movimenti a fotogrammi

Un domatore di prima, preso dalla corruzione: cammina su quattro braccia e tiene chiusa nelle
costole una massa di buio con gli occhi rossi, uguale in ogni partita (Davide, 2026-12-26:
"qualcosa di generico"). Sta sull'osso "cage".
La posa calma è quella di riposo delle ossa. Ossa e movimenti stanno in tools/boss_moves.py; qui
ci sono forme, tessuto e controlli. Si cambiano lì e qui e si risforna: i file scritti non si
ritoccano a mano. Gli attrezzi sono in tools/model_core.py. Y in alto, guarda verso +Z, la sinistra
è +X. Nel tessuto l'alfa dice cosa è acceso: 0 gli occhi del volto, da 40 a 88 quelli nella gabbia
(uno ogni 8, nell'ordine in cui si spengono quando il boss è vinto), 160 la
massa, che si accende quando attacca da lontano; 255 tutto il resto.
"""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

from boss_moves import (ARMS, EMERGE_AT, BIG, between, CAGE, CLIPS, FPS, RISEN_AT, HAND, HEAD, HEAD_SIZE, HUNCH, PIVOT, SMALL, STRETCH, T, V, THICK, bones, build, finger_points, fists, held, in_head,
                        make_clips, mask_point, unit)
from model_core import Model, Texels, axis_rot, hexes, noise, ramp, smooth, snapshot, write_glb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "boss")
DENSITY = 150.0      # pixel di tessuto per unità del modello (nel gioco è ingrandito quasi tre volte)
MAX_TRIANGLES = 5000

# --- Colori, dal più scuro al più chiaro. Viola solo la massa nella gabbia. -----------------------------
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
    caged(m)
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
    m.sheet("hood", rows, one("head"), closed=True, paint="inhood", settled=True)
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


def eye(m, at, wide, tall, slant, way):
    """Un occhio acceso nella gabbia: una lente inclinata."""
    way = unit(V(*way))
    x = unit(np.cross((0, 1, 0), way))
    r = axis_rot(way, slant)
    at = CAGE + V(*at)
    tube(m, "eye", [at - way * .015, at, at + way * .008], [wide, wide * .85, wide * .1], 6, one("cage"), "glow", frame=(r @ x, r @ np.cross(way, x) * tall / wide))


def lump(a, y):
    """La massa: quanto è larga verso l'angolo a (0 = davanti) all'altezza y, da -1 a 1."""
    return np.sqrt(max(0, 1 - y * y)) ** .7 * (1 + .16 * np.sin(2 * a + 4 * y) + .11 * np.sin(3 * a - 5 * y + 1))


# In che ordine si spengono i suoi occhi: per ultimi i due grandi.
EYES_OUT = (5, 6, 3, 1, 4, 2, 0)


def caged(m):
    """Quello che c'è nella gabbia: nessuna creatura precisa, solo buio con degli occhi."""
    rows = []
    for y in np.linspace(-.985, .985, 9):
        rows.append([CAGE + V(np.sin(a) * .195 * lump(a, y), -.01 + .235 * y, np.cos(a) * .165 * lump(a, y) - .01) for a in 2 * np.pi * np.arange(10) / 10])
    m.sheet("mass", rows, one("cage"), closed=True, paint="beast", settled=True)
    for y, a, wide, tall, slant in ((.36, -.42, .034, .019, -24), (.30, .40, .040, .024, 20), (-.02, -.05, .025, .017, 8), (.02, .80, .018, .012, 30), (-.08, -.78, .021, .013, -12), (-.40, .34, .022, .012, -18), (.66, .06, .016, .012, 0)):
        r = lump(a, y)
        eye(m, (np.sin(a) * .195 * r, -.01 + .235 * y, np.cos(a) * .165 * r - .004), wide, tall, slant, (np.sin(a), .35 * y, np.cos(a)))
    # I filamenti con cui si aggrappa.
    for a, y, up in ((-1.15, .30, .07), (1.10, .10, .06), (-.95, -.35, -.05), (.85, -.52, -.06), (-.25, -.62, -.05), (2.2, .2, .05), (-2.3, 0, -.04)):
        way, r = V(np.sin(a), 0, np.cos(a)), lump(a, y)
        start = CAGE + V(way[0] * .150 * r, .235 * y - .01, way[2] * .125 * r)
        tube(m, "strand", [start, start + way * .07 + V(0, up * .3, 0), start + way * .125 + V(0, up, 0)], [.030, .014, .001], 4, one("cage"), "beast")


# --- Il tessuto ----------------------------------------------------------------------------------
def paint(m, quality=60):
    tx = Texels(m)
    tx.occlusion(quality, 220, .010)
    n = m.atlas
    img, alpha = np.zeros((n, n, 3)), np.full((n, n), 255.0)
    kinds = np.array([p["paint"] for p in m.parts] + ["-"])[tx.part]
    ys, xs = np.mgrid[0:n, 0:n]
    for kind in sorted(set(kinds.flat) - {"-"}):
        q = kinds == kind
        t = dict(p=tx.p[q], n=tx.n[q], u=tx.u[q], v=tx.v[q], ao=tx.ao[q], r=ys[q], c=xs[q])
        t["fine"], t["mid"], t["big"] = noise(t["p"] * 90, 1), noise(t["p"] * 28, 2), noise(t["p"] * 9, 3)
        t["light"] = .5 + .5 * t["n"][:, 1]
        t["base"] = .16 + .62 * t["ao"] ** 1.2 + .14 * (t["light"] - .5) + .16 * (t["mid"] - .5) + .10 * (t["fine"] - .5)
        color, lit = PAINTS[kind](t)
        img[q], alpha[q] = color, np.where(lit, 0, 160 if kind == "beast" else 255)
    for k, part in enumerate(i for i, p in enumerate(m.parts) if p["paint"] == "glow"):
        alpha[tx.part == part] = 40 + 8 * EYES_OUT[k]
    return np.dstack([np.clip(img, 0, 255), alpha]).round().astype(np.uint8)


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


def paint_beast(t):
    """La massa: viola cupo, che si muove appena fra una macchia e l'altra."""
    x = .16 + .40 * t["ao"] + .24 * (t["light"] - .4) + .40 * (noise(t["p"] * V(26, 11, 26), 6) - .5)
    return shade(t, BEAST, x), False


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
    "beast": paint_beast,
    "glow": paint_eye,
}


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


ELBOW_IN = .30          # di quanto un gomito può passare verso il centro la sua spalla: di più sembra un braccio al contrario
ELBOW_STEP = 26         # di quanto può girare un gomito attorno al suo braccio in un fotogramma
PLANTED = ("idle", "twitch", "point", "pointL", "loom", "ready_cast", "hit", "split", "cast")      # qui le quattro mani non si muovono
CLOTHES = ("train", "cape", "strip", "tail", "spine", "scarf")


def check_body(m, bad):
    check_shape(m, MAX_TRIANGLES, bad)
    check_cage(m, bad)
    check_fists(m, bad)
    say(bad, m.pos[:, 1].max() < 2.35, "alto %.2f" % m.pos[:, 1].max())


SHUT = ("asleep", "wake", "walk", "roar", "emerge", "arise", "bow", "command", "stir")


def check_moves(m, clips, bad):
    """I movimenti: niente sotto terra, mani ferme dove devono, niente scatti fra un fotogramma e l'altro."""
    soft = np.isin(m.part_of, [k for k, q in enumerate(m.parts) if q["name"] in CLOTHES])
    wrists = [m.index("hand" + k) for k in BIG]
    mass, spine, cage = m.pos[points_of(m, "mass")], m.index("spine"), m.index("cage")
    for name, (poses, loop) in clips.items():
        told = []
        if name == "emerge":
            poses = poses[int(EMERGE_AT * FPS):]        # prima è sotto terra: non si vede
        if name == "arise":
            poses = poses[int(RISEN_AT * FPS):]
        places = np.array([m.globals_of(p)[1] for p in poses])
        turns = np.array([m.globals_of(p)[0] for p in poses])
        lows = [m.posed(p)[~soft][:, 1].min() for p in poses[::2]]
        if min(lows) < -.05:
            i = 2 * int(np.argmin(lows))
            under = sorted({m.parts[k]["name"] for k in m.part_of[(m.posed(poses[i])[:, 1] < -.05) & ~soft]})
            told.append("sotto terra di %.2f al secondo %.2f: %s" % (-min(lows), i / FPS, ", ".join(under)))
        pull = max(max(p.pull.values()) for p in poses)
        if pull > STRETCH:
            told.append("braccia allungate del %.0f%%" % (100 * pull - 100))
        if name in PLANTED and np.abs(places[:, wrists] - places[0, wrists]).max() > .002:
            told.append("una mano a terra striscia di %.3f" % np.abs(places[:, wrists] - places[0, wrists]).max())
        if loop and np.abs(places[0] - places[-1]).max() > .02:
            told.append("non si richiude")
        # Quanto gira ogni osso rispetto a quello da cui parte, da un fotogramma al dopo.
        for k, bone in enumerate(m.names):
            local = np.array([p.get(bone, (np.eye(3), 0))[0] for p in poses])
            cos = (np.einsum("nij,nij->n", local[1:], local[:-1]) - 1) / 2
            worst = np.degrees(np.arccos(np.clip(cos, -1, 1)))
            # Un braccio che cala a tutta forza può girare di più.
            if worst.max() > (105 if bone.startswith("arm") else 75):
                told.append("%s gira di %.0f gradi in un fotogramma (secondo %.2f)" % (bone, worst.max(), worst.argmax() / FPS))
        # Il gomito non passa mai di scatto dall'altra parte del braccio: sembrerebbe montato al contrario.
        for k in BIG:
            s, e, w = (places[:, m.index(part + k)] for part in ("arm", "fore", "hand"))
            inside = -(e - s)[:, 0] * (1 if k[1] == "L" else -1)
            if name != "die" and k[0] == "F" and inside.max() > ELBOW_IN:
                told.append("il gomito %s passa dall'altra parte del corpo di %.2f (secondo %.2f)" % (k, inside.max(), np.argmax(inside) / FPS))
            lines = [unit(q) for q in w - s]
            poles = [unit(q - n * (q @ n)) for q, n in zip(e - s, lines)]
            steps = [np.degrees(np.arccos(np.clip(between(a, b) @ p @ q, -1, 1))) for a, b, p, q in zip(lines, lines[1:], poles, poles[1:])]
            if name != "die" and max(steps) > ELBOW_STEP:
                told.append("il gomito %s gira di %.0f gradi in un fotogramma (secondo %.2f)" % (k, max(steps), np.argmax(steps) / FPS))
        # La massa non esce dalle costole quando sono chiuse.
        for i, p in enumerate(poses):
            if np.trace(p["ribL1"][0]) > 2.98:
                out = (mass - m.rest[cage]) @ (turns[i, spine].T @ turns[i, cage]).T + turns[i, spine].T @ (places[i, cage] - places[i, spine]) + m.rest[spine]
                room = max(cage_room(q) for q in out[::3])
                if room > 1.12:
                    told.append("la massa esce dalla gabbia chiusa (%.2f, secondo %.2f)" % (room, i / FPS))
                    break
        # Nella tana la maschera non si apre mai (deciso da Davide il 2026-12-27).
        if name in SHUT and max(np.abs(p["maskL"][1]).max() for p in poses) > 1e-6:
            told.append("apre la maschera")
        at = CLIPS[name][3]
        if name[:-1] in ("slam", "pound", "sweep", "snap", "grab"):
            i = int(round(at * FPS))
            hand = "hand" + ("FR" if name[-1] == "R" else "FL")
            far = np.linalg.norm(places[i, m.index(hand)] - places[i, m.index("target")])
            if far > (.60 if name[-1] == "B" else .45) or poses[i]["aim"][1][1] < .95:
                told.append("al colpo la mano è a %.2f dal bersaglio" % far)
        say(bad, not told, "%s: %.1f secondi %s" % (name, (len(poses) - 1) / FPS, "; ".join(told)))


def check_thumbs(bad):
    """Le mani sinistre hanno il pollice a destra del dorso, le destre a sinistra: se no sono scambiate."""
    wrong = [k for k, a in ARMS.items() if (finger_points(k, 4)[-1] - V(*a["w"])) @ np.cross(V(*a["f"]), V(*a["u"])) * (1 if k[1] == "L" else -1) <= 0]
    say(bad, not wrong, "le mani hanno il pollice dalla parte giusta %s" % ", ".join(wrong))


def cage_room(p):
    """Quanto un punto riempie lo spazio dentro le costole chiuse: sotto 1 ci sta."""
    q = HUNCH.T @ (p - PIVOT) + PIVOT
    t = np.clip((1.45 - q[1]) / .60, 0, 1)
    w, d = .335 * np.sin(np.pi * (.30 + .52 * t)) ** .6 - .02, .285 * np.sin(np.pi * (.30 + .5 * t)) ** .5 - .02
    return (q[0] / w) ** 2 + ((q[2] - .015) / d) ** 2


def check_fists(m, bad):
    """Nella presa le dita girano attorno a chi è in mano senza entrargli dentro, e gli si chiudono davanti."""
    fingers = points_of(m, "finger") & np.isin(m.joints[:, 0], [m.index("fFL%d%s" % (i, part)) for i in range(5) for part in "ab"])
    worst, front = 0.0, 1.0
    for u in np.linspace(0, 1, 9):
        look = fists(u)
        p = m.posed(build(m, look))[fingers] - look.target
        half = held(u)[1]
        # Quanto entra: nel corpo, a filo delle ossa delle dita.
        deep = np.minimum(half - np.abs(p[:, 0]), THICK - np.abs(p[:, 2]))
        worst = max(worst, deep.max())
        front = min(front, (p[:, 2] > THICK).mean())
    say(bad, worst < .012 and front > .04, "la mano che tiene: le dita entrano di %.3f, davanti ce n'è il %.0f%%" % (worst, 100 * front))


def check_cage(m, bad):
    room = max(cage_room(p) for name in ("mass", "eye") for p in m.pos[points_of(m, name)])
    say(bad, room <= 1, "la massa sta dentro le costole (al peggio %.2f)" % room)


def strips(m, folder, only):
    """Ogni movimento a fotogrammi, di tre quarti e di fianco, per guardarlo senza Godot."""
    os.makedirs(folder, exist_ok=True)
    with Image.open(os.path.join(OUT, "boss.png")) as f:
        texture = np.array(f.convert("RGBA"))
    for name, (poses, _loop) in make_clips(m, only).items():
        shown = [poses[i] for i in np.linspace(0, len(poses) - 1, 12).round().astype(int)]
        rows = [np.concatenate([snapshot(m, texture, p, turn, 5, 300, 300, 4.0, 1.35) for p in shown[k:k + 6]], 1) for turn in (28, 80) for k in (0, 6)]
        Image.fromarray(np.concatenate([rows[0], rows[2], rows[1], rows[3]], 0)).save(os.path.join(folder, name + ".png"))


def portrait(m, texture, pose):
    """Il suo ritratto per mappa e schermate: tutto intero, senza sfondo."""
    side, fine = 512, 2
    empty = (255, 0, 255)
    shot = snapshot(m, texture, pose, 24, 4, side * fine, side * fine, 2.72, 1.17, back=empty, glow=True)
    seen = (shot != empty).any(2)
    small = shot.astype(float) * seen[:, :, None]
    fold = lambda a: a.reshape(side, fine, side, fine, -1).mean((1, 3))
    cover = fold(seen[:, :, None].astype(float))
    color = fold(small) / np.maximum(cover, 1e-6)
    return Image.fromarray(np.dstack([np.clip(color, 0, 255), cover * 255]).round().astype(np.uint8))


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args.add_argument("--strip")
    args.add_argument("--only")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    bad = []
    m = build_body()
    if args.strip:
        return strips(m, args.strip, args.only.split(",") if args.only else None)
    check_body(m, bad)
    check_thumbs(bad)
    clips = make_clips(m)
    check_moves(m, clips, bad)
    if args.check and not args.preview:
        sys.exit("Un controllo non passa." if bad else 0)
    texture = paint(m)
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        tiles = [snapshot(m, texture, clips[n][0][0], t, 6, 480, 480, 2.9, 1.18) for n in ("idle", "downed") for t in (28, -30, 160)]
        Image.fromarray(np.concatenate([np.concatenate(tiles[k:k + 3], 1) for k in (0, 3)], 0)).save(os.path.join(args.preview, "body.png"))
        Image.fromarray(texture[:, :, :3]).save(os.path.join(args.preview, "cloth.png"))
    if bad:
        sys.exit("Un controllo non passa: il modello non è stato scritto.")
    if args.check:
        return
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(OUT, "boss.png"), "wb") as f:
        f.write(data.getvalue())
    portrait(m, texture, clips["idle"][0][0]).save(os.path.join(OUT, "boss_portrait.png"))
    path = os.path.join(OUT, "boss.glb")
    write_glb(path, m, data.getvalue(), clips, FPS, every=True)
    print("Scritti art/boss/boss.glb, boss.png e boss_portrait.png, impronta %s" % hashlib.sha256(open(path, "rb").read()).hexdigest()[:12])


if __name__ == "__main__":
    main()
