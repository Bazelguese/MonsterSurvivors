"""Il cortile dentro la cabina, in 3D: bozza (docs/bozze/hub/).

    python3 yard_model.py <radice del progetto> <cartella> <0|1|2|3|fondo|aria> [--quick]

Un pozzo di palazzi che si stringe e si avvita salendo. I quattro muri (0 nord, 1 est, 2 sud,
3 ovest) sono quattro modelli, più il fondo e quello che pende. Ogni muro si costruisce dritto
nel piano z = 0, davanti verso +Z; poi va al suo posto e `warp` lo storce, uguale per tutti,
così gli angoli combaciano. La luce delle finestre e delle porte è cotta in un secondo
tessuto (`*_luce.png`), perché con così tante luci il motore non ce la farebbe.
"""
import io
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabin_model as cm
from cabin_model import *          # noqa: gli attrezzi e i materiali della cabina
from model_core import BAYER, ramp

cm.MOSSY = False
R = 4.0            # mezzo lato del cortile
H = 2.75           # altezza di un piano
FLOORS = 8
BAY = 2.0
WALK = .92         # quanto sporge un ballatoio
WALKS = (1, 2, 3, 4)
WALL = (np.array([-R, 0, 0]), X)
WARM, GREEN, RED, COLD = (1.0, .56, .17), (.66, .92, .42), (1.0, .16, .05), (.55, .85, .75)
WORLDS = dict(moor=(.62, .80, .62), canyon=(1.0, .60, .22), lake=(.18, .85, .72), forest=(.55, .95, .28), volcano=(1.0, .26, .06), snow=(.80, .95, 1.0))

# w = finestra, W = con qualcuno, g / r = verde / rossa, b = inchiodata, k = buia, d = porta,
# x = incatenata, D = quella arancione da cui si entra, s = saracinesca, . = muro, G = scritta sul muro
SPEC = {
    0: ["keys D bath x", "W moor d canyon", "cell W volcano b", "snow d W bath", "W b d W", "d W g d", "W W d W", "W W W W"],
    1: ["d . . arch", "lake W . d", "forest d cell w", "W b d W", "d W W b", "W d r W", "W W b W", "W W W W"],
    2: [". b d s", "W d x w", "d W k d", "b W d W", "W d W k", "W W d W", "W r W W", "W W W W"],
    3: ["arch G G k", "x w d W", "W bath d r", "d W cell W", "b W d W", "W d W W", "W W W d", "W W W W"],
}
SPEC = {k: [row.split() for row in v] for k, v in SPEC.items()}
SKINS = {0: "brick plaster tiles brick plaster tiles brick brick", 1: "tiles brick plaster tiles brick plaster brick brick",
         2: "plaster brick tiles brick brick plaster tiles brick", 3: "plaster tiles brick paper tiles brick plaster brick"}
SKINS = {k: v.split() for k, v in SKINS.items()}
# Dove il ballatoio manca: la scala sul muro est, un crollo a ovest.
HOLES = {(1, 1): (2.7, 6.0), (3, 2): (4.2, 5.7), (0, 4): (4.6, 6.1), (2, 3): (1.5, 3.2)}
r0 = np.random.default_rng(21)


def turn_of(k):
    return rot(y=(0, -90, 180, 90)[k])


def placed(p, k):
    return (np.asarray(p, float) - (0, 0, R)) @ turn_of(k).T


def warp(w):
    """Da dritto a incubo: salendo si stringe, si avvita e piega da una parte."""
    q = np.array(w, float)
    h = np.clip(q[:, 1] / (H * FLOORS), 0, 1.25)
    s = 1 - .40 * h ** 1.25
    a = np.radians(24) * h ** 1.5
    x, z = q[:, 0] * s, q[:, 2] * s
    q[:, 0] = np.cos(a) * x + np.sin(a) * z + .9 * h ** 2.2 + .035 * np.sin(q[:, 1] * 1.1 + w[:, 2])
    q[:, 2] = -np.sin(a) * x + np.cos(a) * z + .3 * h ** 2 + .035 * np.sin(q[:, 1] * .9 + w[:, 0] * .7)
    # I piani non sono in bolla.
    q[:, 1] += np.clip(q[:, 1] / 3, 0, 1) * (.045 * w[:, 0] * np.sin(q[:, 1] * .55) + .04 * w[:, 2] * np.cos(q[:, 1] * .43))
    return q


# --- Le luci ---------------------------------------------------------------------------------
def lights():
    """Tutte le luci del cortile, dritte: (posto, colore, forza, quanto arriva)."""
    out = []
    add = lambda k, u, y, d, c, e, far: out.append((placed((u - R, y, d), k), np.array(c), e, far))
    for k, rows in SPEC.items():
        for f, row in enumerate(rows):
            for b, code in enumerate(row):
                u, y = b * BAY + 1, f * H
                if code in ("w", "W"):
                    add(k, u, y + 1.45, .55, WARM, .85, 2.5)
                elif code in ("g", "r"):
                    add(k, u, y + 1.45, .55, GREEN if code == "g" else RED, 1.1, 2.8)
                elif code in WORLDS:
                    add(k, u, y + 1.15, .55, WORLDS[code], 1.9, 3.4)
                elif code == "bath":
                    add(k, u + .1, y + 1.95, -.55, (.62, 1.0, .34), 2.6, 3.6)
                elif code == "cell":
                    add(k, u, y + 2.05, -.5, (1.0, .90, .62), 1.9, 2.8)
                elif code == "keys":
                    add(k, u, y + 1.95, -.55, WARM, 2.4, 3.6)
                elif code == "arch":
                    add(k, u, y + 1.5, -.35, (1.0, .52, .16) if k == 3 else (.45, 1.0, .62), 1.9, 3.8)
                elif code == "D":
                    add(k, u, y + 2.35, .45, (.80, 1.0, .45), 1.7, 3.0)
    # I neon malati sotto i ballatoi.
    for k, f, u in TUBES:
        add(k, u, f * H - .30, .55, GREEN, 1.7, 3.9)
    out.append((np.array(FIRE) + (0, .85, 0), np.array((1.0, .45, .12)), 1.3, 4.8))
    out.append((np.array(LAMP), np.array((.84, 1.0, .56)), 1.5, 7.0))
    return out


TUBES = ((0, 1, 5.0), (0, 2, 2.0), (1, 2, 5.0), (3, 1, 3.0), (3, 3, 6.0), (2, 1, 4.0), (0, 3, 6.4), (1, 4, 3.0), (3, 4, 1.6), (0, 5, 3.0))
FIRE = (-1.75, .0, -.55)
LAMP = (1.55, 3.55, -1.75)
SKY = np.array((1.0, .44, .20))


def baked(p, n, ao, rows, cols):
    """La luce che arriva a ogni quadretto: a gradini, col retino come i colori."""
    total = np.zeros((len(p), 3))
    for at_, color, power, far in lights():
        v = at_ - p
        d = np.linalg.norm(v, axis=1)
        near = d < far
        if not near.any():
            continue
        q, w, m = p[near], v[near], d[near]
        fall = (1 - (m / far) ** 2) ** 2 / (1 + m * m * .55)
        lam = np.clip(np.einsum("ij,ij->i", n[near], w) / np.maximum(m, 1e-3) * .8 + .2, 0, 1)
        # Un ballatoio in mezzo ferma la luce.
        free = np.ones(len(q))
        for level in WALKS:
            y = level * H - .02
            cross = (at_[1] - y) * (q[:, 1] - y) < 0
            t = (y - at_[1]) / np.where(np.abs(q[:, 1] - at_[1]) < 1e-6, 1e-6, q[:, 1] - at_[1])
            hit = at_ + t[:, None] * (q - at_)
            free *= np.where(cross & (np.maximum(np.abs(hit[:, 0]), np.abs(hit[:, 2])) > R - WALK), .10, 1)
        total[near] += color * (power * fall * lam * free)[:, None]
    # Dall'alto: il cielo arrossato, che non arriva fino in fondo.
    up = np.clip(p[:, 1] / (H * FLOORS), 0, 1)
    total += SKY * (np.clip(n[:, 1] * .7 + .45, 0, 1) * (.10 + 1.25 * up ** 1.6))[:, None]
    total += np.array((.150, .165, .110))
    # Gli angoli e i bordi sotto i ballatoi affondano.
    corner = np.clip((R - np.minimum(np.abs(p[:, 0]), np.abs(p[:, 2]))) / 1.0, .50, 1)
    total *= (np.clip(ao * 1.25, .20, 1) * corner)[:, None]
    level = total.max(axis=1, keepdims=True) + 1e-6
    step = np.round(np.sqrt(level) * 9 + BAYER[rows % 4, cols % 4][:, None] * .95) / 9
    return total / level * step ** 2


# --- I muri ----------------------------------------------------------------------------------
LOD = 0
fine_block, full_rod = block, rod


def rod(m, way, r, n, paint, smoothly=False, cap=None):
    """Come nella cabina, ma i tubi sottili non hanno i tappi: non si vedrebbero."""
    full_rod(m, way, r, n, paint, smoothly, np.max(r) > .03 if cap is None else cap)


def simple_block(m, *what):
    global LOD
    old, LOD = LOD, 1
    block(m, *what)
    LOD = old


def block(m, center, size, paint, turn=np.eye(3), bevel=.03, seed=None, hot=()):
    """In alto bastano scatole un po' storte: gli smussi non si vedrebbero."""
    if LOD == 0:
        return fine_block(m, center, size, paint, turn, bevel, seed, hot)
    s = np.asarray(size, float) / 2
    e = np.random.default_rng(seed or 0).uniform(-.06, .06, (8, 3)) * min(size)
    c = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * s + e
    c = c @ np.asarray(turn).T + center
    mid = c.mean(axis=0)
    for q in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (1, 3, 7, 5)):
        poly(m, c[list(q)], c[list(q)].mean(axis=0) - mid, paint, .7)


cm.block = block
face = lambda u, y, d=0.0: at(WALL, u, y, d)
quad = lambda m, u0, y0, u1, y1, d, paint, density=1.0, **more: poly(m, [face(u0, y0, d), face(u1, y0, d), face(u1, y1, d), face(u0, y1, d)], Z, paint, density, **more)


def cells(m, u0, u1, y0, y1, holes, deep, density, step, **more):
    """Il muro di un piano, bucato davvero."""
    def cuts(a, b, own):
        ks = sorted({a, b, *[k for k in own if a < k < b]})
        out = []
        for p, q in zip(ks, ks[1:]):
            n = max(1, round((q - p) / step))
            out += [p + (q - p) * k / n for k in range(n)]
        return out + [b]
    us, ys = cuts(u0, u1, [h[k] for h in holes for k in (0, 2)]), cuts(y0, y1, [h[k] for h in holes for k in (1, 3)])
    for a, b in zip(us, us[1:]):
        for c, d in zip(ys, ys[1:]):
            if not any(h[0] < (a + b) / 2 < h[2] and h[1] < (c + d) / 2 < h[3] for h in holes):
                quad(m, a, c, b, d, 0, "skin", density, **more)
    for h, dp in zip(holes, deep):
        mid = face((h[0] + h[2]) / 2, (h[1] + h[3]) / 2, -dp / 2)
        c = [(h[0], h[1]), (h[2], h[1]), (h[2], h[3]), (h[0], h[3])]
        for p, q in zip(c, c[1:] + c[:1]):
            pts = [face(*p), face(*q), face(*q, -dp), face(*p, -dp)]
            poly(m, pts, mid - np.mean(pts, axis=0), "jamb", density)


SHOPS = ("keys", "cloth", "relics", "soup", "files")


def opening(code, u, y):
    """Il buco di un vano: (u0, y0, u1, y1) e quanto è profondo."""
    if code in "wWgrbk":
        return (u - .43, y + .90, u + .43, y + 2.04), .20
    if code in ("d", "x") or code in WORLDS:
        return (u - .47, y + .03, u + .47, y + 2.12), .24
    if code == "D":
        return (u - .50, y + .10, u + .50, y + 2.16), .24
    if code in ("bath", "cell"):
        return (u - .86, y + .12, u + .86, y + 2.36), 1.25
    if code == "arch":       # il passaggio verso un'altra ala
        return (u - .88, y + .0, u + .88, y + 2.42), .92
    if code in SHOPS:
        return (u - .90, y + .02, u + .90, y + 2.30), 1.5
    if code == "s":
        return (u - .80, y + .02, u + .80, y + 2.20), .22
    return None, 0


def window(m, u, y, code, seed):
    h, _ = opening(code, u, y)
    r = np.random.default_rng(seed)
    if code == "b":
        quad(m, *h, -.19, "dark")
        for q in range(4 if LOD else 5):
            block(m, face(u + r.uniform(-.04, .04), h[1] + .14 + q * (1.10 / (4 if LOD else 5)), .03 + .015 * (q % 2)), (1.05 + r.uniform(-.1, .12), .15, .03), "wood", rot(z=r.uniform(-11, 11)), .007, seed + q)
    elif code == "k":
        quad(m, *h, -.19, "dark")
    else:
        quad(m, *h, -.19, "pane", 1.0 if LOD < 2 else .8, who=code, seed=seed)
    if code != "b":
        turn = np.eye(3)
        put = lambda a, b, w, t, s: block(m, face(a, b, -.11), (w, t, .06), "sash", turn, .008, s)
        put(h[0] + .03, y + 1.47, .06, 1.14, 1), put(h[2] - .03, y + 1.47, .06, 1.14, 2)
        put(u, h[1] + .03, .86, .06, 3), put(u, h[3] - .03, .86, .06, 4)
        put(u, y + 1.47, .035, 1.08, 5), put(u, y + 1.62, .80, .035, 6)
    block(m, face(u, h[1] - .045, .05), (1.06, .085, .24), "cement", rot(z=r.uniform(-1.5, 1.5)), .02, seed + 30)
    if LOD == 0:
        for q in range(11):
            simple_block(m, face(u - .46 + q * .092, h[3] + .09, .012 + .01 * (q % 3)), (.08, .18, .05), "raw", rot(z=(q - 5) * 1.4), .010, seed + 40 + q)
    else:
        block(m, face(u, h[3] + .08, .02), (1.02, .16, .07), "raw", rot(z=r.uniform(-1, 1)), .02, seed + 40)


def shut_door(m, u, y, code, seed):
    h, _ = opening(code, u, y)
    r = np.random.default_rng(seed)
    tone = "door" if code == "D" else ("teal_door", "pale_door", "iron_door", "pale_door")[seed % 4]
    door_leaf(m, face(h[0] + .05, h[1] + .01, -.13), h[2] - h[0] - .10, h[3] - h[1] - .06, 0, tone, seed)
    quad(m, h[0], h[1], h[2], h[3], -.20, "dark", .3)
    jambs(m, h, seed)
    if code == "x":        # incatenata: due catene in croce e il lucchetto
        for a, b in (((h[0] - .02, y + 1.62), (h[2] + .02, y + .72)), ((h[0] - .02, y + .80), (h[2] + .02, y + 1.55))):
            a, b = face(*a, .01), face(*b, .01)
            n = 15 if LOD == 0 else 7
            for q in range(n):
                p = a + (b - a) * (q + .5) / n - (0, .16 * np.sin(np.pi * (q + .5) / n), 0) + (0, 0, .035)
                way = np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0]))
                simple_block(m, p, (.085, .034, .022) if q % 2 else (.085, .020, .040), "iron", rot(z=way))
        block(m, face(u, y + 1.02, .075), (.12, .14, .05), "brass", rot(z=6), .015, seed)
    elif r.random() < .5 and LOD == 0:
        for q in range(r.integers(1, 4)):
            note(m, u + r.choice([-1, 1]) * r.uniform(.62, .80), y + r.uniform(1.1, 1.9), int(r.integers(0, 6)), r.uniform(-9, 9))


def note(m, u, y, k, t, d=.012):
    w, g, tt = .22, [], rot(z=t)
    for v in (0, .5, 1):
        g.append([face(u, y, d) + tt @ np.array([w * (s - .5), w * 1.34 * (.5 - v), .05 * v ** 3 * (1 + k % 2)]) for s in (0, 1)])
    m.sheet("notice", np.array(g), ONE, paint="notice", hard=True)
    m.parts[-1]["seed"] = k


def jambs(m, h, seed, paint="iron"):
    u = (h[0] + h[2]) / 2
    for a, w in ((h[0] + .02, .08), (h[2] - .02, .08)):
        block(m, face(a, (h[1] + h[3]) / 2, -.05), (w, h[3] - h[1], .16), paint, rot(), .014, seed)
    block(m, face(u, h[3] - .02, -.05), (h[2] - h[0], .08, .17), paint, rot(), .014, seed + 1)


def door_leaf(m, foot, wide, tall, swing, paint, seed):
    """Un'anta coi riquadri incassati; foot = cardine in basso, swing = di quanto è aperta verso fuori."""
    t = rot(y=-swing)
    P = lambda x, y, z=0.0: np.asarray(foot) + t @ np.array([x, y, z])
    n, whole = t @ Z, (0, 0, wide, tall)
    put = lambda q, z, pn=n: poly(m, [P(a, b, c) for (a, b), c in zip(q, z)], pn, paint, box=whole)
    if LOD:
        put([(0, 0), (wide, 0), (wide, tall), (0, tall)], [0] * 4)
    else:
        a, b = .10, wide - .10
        rows = [(.13, .80), (.92, tall - .13)]
        put([(0, 0), (a, 0), (a, tall), (0, tall)], [0] * 4), put([(b, 0), (wide, 0), (wide, tall), (b, tall)], [0] * 4)
        ys = [0] + [q for w in rows for q in w] + [tall]
        for y0, y1 in zip(ys[::2], ys[1::2]):
            put([(a, y0), (b, y0), (b, y1), (a, y1)], [0] * 4)
        for y0, y1 in rows:
            e = .03
            o, i = [(a, y0), (b, y0), (b, y1), (a, y1)], [(a + e, y0 + e), (b - e, y0 + e), (b - e, y1 - e), (a + e, y1 - e)]
            for j in range(4):
                put([o[j], o[(j + 1) % 4], i[(j + 1) % 4], i[j]], [0, 0, -.03, -.03])
            put(i, [-.03] * 4)
    if swing:        # il retro e il taglio dell'anta
        poly(m, [P(0, 0, -.05), P(wide, 0, -.05), P(wide, tall, -.05), P(0, tall, -.05)], -n, paint, box=whole)
        poly(m, [P(wide, 0, 0), P(wide, 0, -.05), P(wide, tall, -.05), P(wide, tall, 0)], t @ X, paint)
        poly(m, [P(0, tall, 0), P(wide, tall, 0), P(wide, tall, -.05), P(0, tall, -.05)], Y, paint)
    block(m, P(wide - .09, 1.0, .012), (.065, .20, .024), "iron", t, .01)
    rod(m, [P(wide - .09, 1.03, .0), P(wide - .09, 1.03, .065), P(wide - .20, 1.01, .065)], .015, 5, "brass")
    for y in (.25, tall - .25):
        rod(m, [P(.0, y - .07, .012), P(.0, y + .07, .012)], .022, 5, "iron")


def grid_pile(m, paint, us, ds, lift, base, density=1.0):
    """Un mucchio: lift(u, d) = quanto è alto; base = quota del piano."""
    rows = [[face(u, base + lift(u, d), d) for u in us] for d in ds]
    m.sheet(paint, np.array(rows), ONE, paint=paint, hard=True, flip=False)
    k = len(m.parts) - 1
    # Verso giusto: in su.
    ids = [i for i, tr in enumerate(m.tris) if m.part_of[tr[0]] == k]
    p = [m.pos[j] for j in m.tris[ids[0]]]
    if np.cross(p[1] - p[0], p[2] - p[0])[1] < 0:
        for i in ids:
            m.tris[i] = tuple(m.tris[i])[::-1]


def world_door(m, u, y, code, seed):
    h, _ = opening(code, u, y)
    r = np.random.default_rng(seed)
    quad(m, h[0] - .25, h[1] - .35, h[2] + .25, h[3] + .55, -.62, "world", 1.0, kind=code)
    for side in (0, 1):      # il passaggio fra il muro e il mondo
        a = h[0] if side == 0 else h[2]
        poly(m, [face(a, h[1], -.24), face(a, h[3], -.24), face(a, h[3], -.62), face(a, h[1], -.62)], X if side == 0 else -X, "jamb")
    poly(m, [face(h[0], h[1], -.24), face(h[2], h[1], -.24), face(h[2], h[1], -.62), face(h[0], h[1], -.62)], Y, "cement")
    poly(m, [face(h[0], h[3], -.24), face(h[2], h[3], -.24), face(h[2], h[3], -.62), face(h[0], h[3], -.62)], -Y, "jamb")
    jambs(m, h, seed)
    door_leaf(m, face(h[0] + .03, h[1] + .02, .03), h[2] - h[0] - .08, h[3] - h[1] - .05, -(104 + seed % 3 * 9), ("teal_door", "pale_door", "iron_door")[seed % 3], seed)
    noisy = lambda a, b, s=0: noise(np.array([[a * 3.1, b * 3.1, s + .5]]), 7)[0]
    edge = WALK - .03
    if code in ("moor", "forest"):
        for q in range(110 if code == "moor" else 40):
            a, d = u + r.normal(0, .42), r.uniform(-.5, edge + .02)
            tall, lean = r.uniform(.12, .42) * (1.2 - d * .5), r.uniform(-.14, .14)
            droop = -r.uniform(.1, .4) if d > edge - .06 else tall
            p = face(a, y + .02, d)
            side = np.array([np.cos(q), 0, np.sin(q)]) * .022
            tip = p + (lean, droop, .10 if droop < 0 else r.uniform(-.05, .10))
            for s in (1, -1):
                m.face("grass", np.array([p - side * s, p + side * s, tip]), {"root": 1}, "grass", 1.0)
        for q in range(9 if code == "moor" else 0):
            a, d = u + r.normal(0, .4), r.uniform(0, edge)
            p = face(a, y + r.uniform(.2, .38), d)
            for j in range(4):
                t = j * 1.57 + q
                poly(m, [p, p + (np.cos(t) * .045, .02, np.sin(t) * .045), p + (np.cos(t + .8) * .045, .02, np.sin(t + .8) * .045)], Y + Z * .4, "petal")
    if code == "forest":
        for q in range(15):
            a = r.uniform(0, 2 * np.pi)
            start = face(u + r.uniform(-.35, .35), y + r.uniform(.05, 2.0), -.3)
            way, p = [start, start + (0, 0, .36)], start + (0, 0, .36)
            for j in range(9):
                a += r.uniform(-.5, .5)
                p = p + (np.cos(a) * .27, np.sin(a) * .27 - .02, r.uniform(-.03, .03))
                p[2] = np.clip(p[2], .02, .10)
                way.append(p)
            thick = r.uniform(.035, .075)
            rod(m, curve(way, 13), np.linspace(thick, .008, 13), 5, "root")
            for j in range(3, 11, 2):
                q0 = np.array(way[j]) + (r.uniform(-.1, .1), r.uniform(-.1, .1), .05)
                s = r.uniform(.06, .11)
                d = rot(z=r.uniform(0, 360), x=r.uniform(-30, 30))
                poly(m, [q0 + d @ np.array(v) * s for v in ((0, -1, 0), (.6, 0, .2), (0, 1, 0), (-.6, 0, .2))], Z, "grass")
    if code in ("canyon", "snow"):
        paint = "sand" if code == "canyon" else "snow"
        us, ds = np.linspace(u - 1.05, u + 1.05, 13), np.linspace(-.5, edge, 8)
        lift = lambda a, d: max(0, .52 * np.exp(-((a - u) / .52) ** 2) * (1 - (d + .5) / 2.1) + .10 * (noisy(a, d) - .5)) * (1 - .55 * smooth(edge - .25, edge, d)) - .015
        grid_pile(m, paint, us, ds, lift, y + .02)
        if code == "canyon":     # la sabbia che cola di sotto
            for q, (a, w) in enumerate(((u + .10, .16), (u - .22, .06), (u + .42, .05))):
                rows = [[face(a + s * w * (1 - .5 * j / 5), y + .10 - (j / 5) ** 1.4 * (H - .2) , edge + .02 + .05 * min(j, 1)) for s in (-.5, 0, .5)] for j in range(6)]
                drape(m, np.array(rows), "sand", .02)
            us, ds = np.linspace(u - .75, u + .85, 9), np.linspace(edge - .7, edge + .75, 8)
            grid_pile(m, "sand", us, ds, lambda a, d: max(-.01, .46 - .62 * np.hypot(a - u - .08, d - edge - .05) + .05 * (noisy(a, d, 3) - .5)), y - H + .01)
        else:
            for q in range(16):
                a, l = u + r.uniform(-1.0, 1.0), r.uniform(.12, .55)
                top = face(a, y - .10, edge + .01)
                rod(m, [top, top - (0, l * .5, 0), top - (0, l, 0)], [.030, .017, .002], 4, "ice")
    if code == "lake":
        us, ds = np.linspace(u - .8, u + .8, 9), np.linspace(-.6, edge, 6)
        grid_pile(m, "water", us, ds, lambda a, d: .028 + .012 * np.sin(a * 9 + d * 11), y + .015)
        for a, w, l in ((u, 1.15, H - .05), (u + .72, .10, H - .1), (u - .74, .07, 1.7)):
            rows = [[face(a + s * w * (1 - .22 * j / 6), y + .04 - (j / 6) ** 1.6 * l, edge + .03 + .16 * np.sqrt(j / 6) + .03 * np.sin(s * 9 + j)) for s in np.linspace(-.5, .5, 7 if w > .5 else 3)] for j in range(7)]
            drape(m, np.array(rows), "waterfall", .02)
    if code == "volcano":
        for q in range(26):
            a, d = u + r.normal(0, .38), r.uniform(-.4, edge - .05)
            s = r.uniform(.05, .17) * (1.2 - d * .5)
            stone(m, splinter(np.array([s, s * .6, s]), 60 + q + seed, 8), "coal", lambda p, a=a, d=d: p + face(a, y + .04, d))
        us, ds = np.linspace(u - .40, u + .40, 7), np.linspace(-.6, edge, 7)
        grid_pile(m, "lava", us, ds, lambda a, d: .035 - .10 * abs(a - u - .15 * np.sin(d * 5)) , y + .02)
        for a, l in ((u + .12, 1.35), (u - .08, .55), (u + .3, .30)):
            rows = [[face(a + s * .10 * (1 - .4 * j / 4), y + .03 - j / 4 * l, edge + .02) for s in (-.5, .5)] for j in range(5)]
            drape(m, np.array(rows), "lava", .03)


def sliced(m, u, y, code, seed):
    """Una stanza tagliata a metà: si vede dentro come in una casa di bambola."""
    (a, b, c, d), deep = opening(code, u, y)
    deep += .15
    skin = "greentile" if code == "bath" else "pad"
    P = face
    mid = P(u, (b + d) / 2, -deep / 2)
    for q in ([P(a, b, -deep), P(c, b, -deep), P(c, d, -deep), P(a, d, -deep)], [P(a, b, 0), P(a, b, -deep), P(a, d, -deep), P(a, d, 0)], [P(c, b, 0), P(c, b, -deep), P(c, d, -deep), P(c, d, 0)],
              [P(a, d, 0), P(c, d, 0), P(c, d, -deep), P(a, d, -deep)], [P(a, b, 0), P(c, b, 0), P(c, b, -deep), P(a, b, -deep)]):
        if code == "bath":
            poly(m, q, mid - np.mean(q, axis=0), skin)
    # Il bordo spezzato del taglio.
    r = np.random.default_rng(seed)
    if LOD < 2:
        for q in range(26 if LOD == 0 else 14):
            t = q / (26 if LOD == 0 else 14) * 4
            s, v = int(t), t % 1
            x, z = ((a + (c - a) * v, b), (c, b + (d - b) * v), (c - (c - a) * v, d), (a, d - (d - b) * v))[s]
            simple_block(m, P(x, z, .0), (.19, .075, .14), "raw", rot(r.uniform(-9, 9), r.uniform(-15, 15), r.uniform(-14, 14) + (90 if False else 0)), .012, seed + q)
    if code == "cell":       # l'imbottitura: cuscini gonfi, bottoni, uno squarciato
        def pads(o, e1, n1, e2, n2, out):
            for i in range(n1):
                for j in range(n2):
                    p0, p1, p2, p3 = o + e1 * i / n1 + e2 * j / n2, o + e1 * (i + 1) / n1 + e2 * j / n2, o + e1 * (i + 1) / n1 + e2 * (j + 1) / n2, o + e1 * i / n1 + e2 * (j + 1) / n2
                    top = (p0 + p1 + p2 + p3) / 4
                    ring = [q + (top - q) * .30 + out * .065 for q in (p0, p1, p2, p3)]
                    for k in range(4):
                        poly(m, [(p0, p1, p2, p3)[k], (p0, p1, p2, p3)[(k + 1) % 4], ring[(k + 1) % 4], ring[k]], out, "pad")
                    poly(m, ring, out, "pad", torn=bool((i * 5 + j * 3 + seed) % 11 == 0))
        w, t = X * (c - a), Y * (d - b)
        dd = -Z * deep
        pads(P(a, b, -deep), w, 4, t, 5, Z)
        pads(P(a, b, 0), dd, 3, t, 5, X)
        pads(P(c, b, 0), dd, 3, t, 5, -X)
        pads(P(a, b, 0), w, 4, dd, 3, Y)
        poly(m, [P(a, d, 0), P(c, d, 0), P(c, d, -deep), P(a, d, -deep)], -Y, "cement")
        lamp = P(u, d - .06, -.55)
        block(m, lamp, (.30, .06, .30), "iron", rot(), .015)
        block(m, lamp - (0, .035, 0), (.22, .02, .22), "bulb", rot(), .004)
        # Qualcosa seduto nell'angolo: una creatura voltata, di stoffa.
        toy(m, P(a + .42, b + .07, -.95), .42)
    else:
        # Il bagno: vasca, lavandino, specchio, la porta arancione in fondo, la lampadina.
        door_leaf(m, P(u + .12, b + .01, -deep + .05), .60, 1.78, 0, "door", seed)
        t0 = P(a + .42, b, -.62)
        ring = [(np.sin(k * np.pi / 5) * .27, np.cos(k * np.pi / 5) * .55) for k in range(10)]
        tub = [[t0 + (x * s, v, z * q) for x, z in ring] for v, s, q in ((.04, .72, .80), (.46, 1.0, 1.0), (.50, 1.10, 1.06), (.50, .92, .93), (.40, .86, .88))]
        m.sheet("china", np.array(tub), ONE, True, paint="china", hard=True)
        poly(m, [t0 + (x * .84, .41, z * .86) for x, z in ring], Y, "black_water")
        rod(m, curve([P(a + .42, b + .55, -deep + .02), P(a + .42, b + .62, -deep + .22), P(a + .42, b + .55, -deep + .26)], 5), .02, 5, "brass")
        quad(m, u + .30 - .62, b + 1.15, u + .30 - .26, b + 1.68, -deep + .02, "mirror")
        rod(m, [P(u + .1, d, -.55), P(u + .1, d - .34, -.55)], .007, 3, "iron")
        m.sheet("bulb", capped(lathe([(.06, .018), (.02, .042), (-.04, .042), (-.065, .012)], 6) + P(u + .1, d - .40, -.55)), ONE, True, paint="bulb", hard=True)
        rod(m, [P(c - .10, b, -.35), P(c - .10, d, -.35)], .035, 6, "rusty")


def toy(m, at_, s):
    """Un pupazzo di creatura, di spalle, con le orecchie."""
    body = lathe([(1.0, .02), (.92, .20), (.70, .30), (.56, .22), (.40, .30), (.12, .34), (.0, .24)], 8)
    m.sheet("toy", capped(body) * s + at_, ONE, True, paint="toy", hard=True)
    for x in (-.14, .14):
        rod(m, [at_ + np.array([x, .86, 0]) * s, at_ + np.array([x * 1.3, 1.25, .02]) * s, at_ + np.array([x * (2.3 if x > 0 else 1.5), 1.45 if x < 0 else 1.22, .05]) * s], np.array([.07, .075, .02]) * s, 5, "toy")


def broken(m, u, y, seed):
    """Il muro sfondato a mazzate: mattoni a vista tutto attorno, e un architrave di ferro."""
    (a, b, c, d), _ = opening("arch", u, y)
    r = np.random.default_rng(seed)
    for q in range(34):
        t = q / 34 * 3
        s, v = int(t), t % 1
        x, z = ((a, b + (d - b) * v), (a + (c - a) * v, d), (c, d - (d - b) * v))[s]
        simple_block(m, face(x + r.uniform(-.05, .05), z, .0), (.24, .085, .16), "raw", rot(r.uniform(-9, 9), r.uniform(-15, 15), r.uniform(-9, 9)), .012, seed + q)
    block(m, face(u, d + .04, .06), (c - a + .5, .13, .14), "rusty", rot(z=1.2), .015, seed)


def shutter(m, u, y, seed):
    (a, b, c, d), _ = opening("s", u, y)
    n = 11
    t = rot(z=1.6)
    rows = []
    for k in range(n * 2 + 1):
        v = d - .02 - (d - b - .30) * k / (n * 2)
        rows.append([face(x, v + (x - u) * .05, -.10 - .035 * (k % 2)) for x in np.linspace(a + .04, c - .04, 4)])
    m.sheet("shutter", np.array(rows), ONE, paint="shutter", hard=True)
    quad(m, a, b, c, d, -.21, "dark", .3)
    jambs(m, (a, b, c, d), seed)
    block(m, face(u, b + .29, -.10), (c - a - .06, .07, .07), "iron", t, .012, seed)


def walkway(m, k, f):
    y = f * H
    a0, a1 = (0, 2 * R) if k % 2 == 0 else (WALK, 2 * R - WALK)
    gap = HOLES.get((k, f), (99, 99))
    r = np.random.default_rng(k * 10 + f)
    u = a0
    while u < a1 - .05:
        w = min(r.uniform(.85, 1.35), a1 - u)
        if w > a1 - u - .35:
            w = a1 - u
        lo, hi = u, u + w
        u = hi
        if lo < gap[1] and hi > gap[0]:
            lo, hi = (lo, min(hi, gap[0])) if lo < gap[0] else (max(lo, gap[1]), hi)
        if hi - lo < .12:
            continue
        block(m, face((lo + hi) / 2, y - .075, WALK / 2), (hi - lo, .13, WALK + r.uniform(-.03, .02)), "cement", rot(z=r.uniform(-.7, .7), x=r.uniform(-.8, .8)), .025, k * 100 + f * 10 + int(lo * 7))
    # Le mensole di ferro, e la ringhiera: storta, con dei buchi.
    for q in np.arange(a0 + .35 if k % 2 == 0 else a0 + .1, a1, 1.21):
        if gap[0] < q < gap[1]:
            continue
        rod(m, [face(q, y - .17, 0), face(q, y - .17, WALK - .05)], .035, 4, "rusty")
        rod(m, [face(q, y - .72, .02), face(q, y - .19, WALK - .22)], .022, 4, "rusty")
    posts = np.arange(WALK, 2 * R - WALK + .01, (2 * R - 2 * WALK) / 7)
    d, tops = WALK - .06, []
    for q in posts:
        lean = r.uniform(-.05, .05), r.uniform(-.04, .07)
        ok = not (gap[0] - .02 < q < gap[1] + .02) and r.random() > .06
        tops.append((face(q + lean[0], y + .98, d + lean[1]), ok))
        if ok:
            rod(m, [face(q, y - .02, d), tops[-1][0]], .018, 4, "rusty")
    for (a, ok), (b, ok2) in zip(tops, tops[1:]):
        if not (ok and ok2):
            continue
        for h in (1.0, .62, .24):
            if r.random() < .08:
                continue
            lo_a, lo_b = np.array([a[0], y + .98 * h, d + (a[2] - face(0, 0, d)[2]) * h]), np.array([b[0], y + .98 * h, d + (b[2] - face(0, 0, d)[2]) * h])
            rod(m, [lo_a, (lo_a + lo_b) / 2 + (0, -r.uniform(0, .05) - (.16 if r.random() < .08 else 0), r.uniform(-.02, .05)), lo_b], .013 if h < 1 else .020, 4, "rusty")
        if r.random() < .26:       # una lamiera legata alla ringhiera
            w = b[0] - a[0]
            tin(m, (a[0] + .03, y + .90, d + .05), (b[0] - .05, y + .86, d + .05), (b[0] - .04, y + .12, d + .05), (a[0] + .05, y + .16, d + .05), max(4, int(w / .13)), amp=.016, rows=2, paint="tin" if r.random() < .6 else "tin_red")


def stairs(m):
    """La scala di ferro sul muro est, dal fondo al primo ballatoio."""
    n, (u0, u1) = 13, (5.95, 3.0)
    P = lambda t, up=0, d=.5: face(u0 + (u1 - u0) * t, H * t + up, d)
    for k in range(n):
        t = (k + 1) / n
        block(m, P(t, -.03, .50), (.30, .035, .74), "rusty", rot(z=np.sin(k * 3.7) * 2.5), .008, k)
    way = np.degrees(np.arctan2(H, u1 - u0))
    for d in (.12, .88):
        rod(m, [P(0, -.05, d), P(1.0, -.02, d)], .045, 4, "rusty")
        rod(m, [P(.02, .95, d), P(.98, .92, d)], .020, 4, "rusty") if d > .5 else None
    for t in (.02, .26, .5, .74, .98):
        rod(m, [P(t, -.02, .88), P(t, .94, .88)], .016, 4, "rusty")


def clutter_wall(m, k):
    """Tubi, condizionatori, fili, neon: quello che si è attaccato ai muri negli anni."""
    global LOD
    r = np.random.default_rng(50 + k)
    for q, u in enumerate((2.0 + r.uniform(-.05, .05), 4.0, 6.0, .22, 7.8)):
        if r.random() < .22 or (k == 3 and q == 1):
            continue
        top = H * r.integers(3, 8) + r.uniform(0, 1.5)
        wid = (.05, .075, .035)[q % 3]
        y, way = .15, [face(u, .1, .09)]
        while y < top:
            y = min(y + r.uniform(1.0, 1.9), top)
            way.append(face(u + r.uniform(-.03, .03), y, .09))
            if r.random() < .22:
                u = u + r.choice([-1, 1]) * .16
                way.append(face(u, y + .12, .09))
        rod(m, way, wid, 6, ("teal", "rusty", "iron")[(q + k) % 3])
        for y in np.arange(.8, top, 1.37):
            block(m, face(way[0][0] + R, y, .06), (wid * 3.1, .05, .12), "rusty", rot(), .008)
    for f in range(0, FLOORS):
        for b in range(4):
            LOD = 0 if f < 3 else 1
            code = SPEC[k][f][b]
            if code in "wWgrk" and r.random() < .42:
                side = .74 * r.choice([-1, 1])
                c = face(b * BAY + 1 + side * .98, f * H + r.uniform(1.0, 1.9), .20)
                block(m, c, (.52, .40, .34), "machine", rot(z=r.uniform(-4, 4)), .018)
                g = c + (.05, 0, .175)
                m.sheet("fan", capped(lathe([(-.002, .15), (-.006, .15)], 8) @ rot(x=90).T + g), ONE, True, paint="dark", hard=True)
                for q in range(4):
                    rod(m, [g + (-.14, -.10 + q * .067, .008), g + (.14, -.10 + q * .067, .008)], .006, 3, "iron")
    LOD = 0
    for kk, f, u in TUBES:
        if kk == k:
            c = face(u, f * H - .24, .50)
            block(m, c, (1.05, .06, .12), "iron", rot(z=2 if f % 2 else -5), .012)
            block(m, c - (0, .05, 0), (.94, .045, .05), "neon", rot(z=2 if f % 2 else -5), .008)
    # Le parabole, tutte girate verso il fondo del pozzo.
    for q in range(3):
        f, u = int(r.integers(4, 8)), r.uniform(.8, 7.2)
        t = rot(x=72, z=r.uniform(-25, 25))
        c = face(u, f * H + r.uniform(.2, .7), .42)
        dish = np.array(lathe([(.0, .001), (.03, .15), (.10, .29)], 9)) @ t.T + c
        m.sheet("dish", dish, ONE, True, paint="dish", hard=True, settled=True)
        m.sheet("dish_back", dish - t @ Y * .012, ONE, True, paint="dish", hard=True, settled=True, flip=True)
        rod(m, [c, face(u, f * H + .2, 0)], .02, 4, "iron")


def build_wall(k):
    global LOD
    m = Model([("root", None, (0, 0, 0))], 70.0, 3072)
    m.reach = 11.5
    for f in range(-1, FLOORS + 1):      # dietro è tutto chiuso: niente spiragli
        back = -.72 if k % 2 and f < 2 else -1.62      # di fianco, in basso, ci sono le altre ali
        west, east = (0 if k == 3 else -1.4), 2 * R + (0 if k == 1 else 1.4)
        if k % 2:      # il taglio verso chi guarda: chiuso, se no si vedono le stanze da fuori
            e = 2 * R if k == 1 else 0
            poly(m, [face(e, f * H, 0), face(e, f * H, back - .1), face(e, (f + 1) * H, back - .1), face(e, (f + 1) * H, 0)], X if k == 1 else -X, "dark", .05)
        for a, b in ((west, east),) if f or k % 2 == 0 else (((west, 5.9),) if k == 1 else ((2.1, east),)):
            quad(m, a, f * H, b, (f + 1) * H, back, "dark", .05)
    for f in range(FLOORS):
        LOD = 0 if f < 3 else (1 if f < 5 else 2)
        dens = (1, 1, 1, .85, .75, .62, .55, .5)[f]
        y0 = f * H
        row = SPEC[k][f]
        holes, deep = [], []
        for b, code in enumerate(row):
            h, d = opening(code, b * BAY + 1, y0)
            if h:
                holes.append(h), deep.append(d)
        cells(m, 0, 2 * R, y0, y0 + H, holes, deep, dens, .95, floor=f, skin=SKINS[k][f], wall=k)
        for b, code in enumerate(row):
            u, seed = b * BAY + 1, k * 1000 + f * 100 + b * 17
            if code in "wWgrbk":
                window(m, u, y0, code, seed)
            elif code in ("d", "x", "D"):
                shut_door(m, u, y0, code, seed)
            elif code in WORLDS:
                world_door(m, u, y0, code, seed)
            elif code in ("bath", "cell"):
                sliced(m, u, y0, code, seed)
            elif code == "s":
                shutter(m, u, y0, seed)
            elif code == "arch":
                broken(m, u, y0, seed)
            elif code in SHOPS:
                import wings_model
                wings_model.shop(m, u, y0, code, seed)
        if f in WALKS:
            walkway(m, k, f)
        elif f:
            for b in range(4):
                block(m, face(b * BAY + 1, y0, .03), (BAY - .02, .15, .16), "cement", rot(z=np.sin(b * 7 + f) * .8), .02, f * 9 + b)
    LOD = 0
    if k == 1:
        stairs(m)
    if k == 0:
        # La porta da cui si entra è quella della cabina, con la sua lampada.
        c = face(3.0, 2.34, .10)
        block(m, c, (.80, .07, .12), "iron", rot(), .012)
        block(m, c - (0, .045, -.02), (.70, .04, .07), "neon", rot(), .006)
        for q, (u, y) in enumerate(((2.25, 1.9), (2.2, 1.55), (2.28, 1.2), (3.72, 1.85), (3.78, 1.5), (2.24, .85), (3.70, 1.15))):
            note(m, u, y, q % 6, (q * 37 % 15) - 7)
    clutter_wall(m, k)
    # La scaletta a pioli che sale oltre i ballatoi, e si ferma a metà.
    if k in (0, 3):
        u, y0, y1 = (7.35, 4 * H + .1, 7 * H - .6) if k == 0 else (.7, 1 * H + .1, 4 * H - .2)
        for a in (-.2, .2):
            rod(m, [face(u + a, y0, .16), face(u + a, y1 + a, .16)], .02, 4, "rusty")
        for y in np.arange(y0 + .2, y1 - .2, .30):
            rod(m, [face(u - .2, y, .16), face(u + .2, y, .16)], .013, 3, "rusty")
    return m, lambda p: placed(p, k)


# --- Il fondo --------------------------------------------------------------------------------
def build_floor():
    m = Model([("root", None, (0, 0, 0))], 84.0, 2048)
    m.reach = 6.2
    r = np.random.default_rng(3)
    dip = lambda x, z: -.10 * np.exp(-(x * x + z * z) / 3.0) + .03 * (noise(np.array([[x * .9, 5, z * .9]]), 3)[0] - .5)
    n = 14
    s = np.linspace(-R, R, n + 1)
    for i in range(n):
        for j in range(n):
            poly(m, [(s[i], dip(s[i], s[j]), s[j]), (s[i + 1], dip(s[i + 1], s[j]), s[j]), (s[i + 1], dip(s[i + 1], s[j + 1]), s[j + 1]), (s[i], dip(s[i], s[j + 1]), s[j + 1])], Y, "floor")
    # Il tombino al centro, con le sbarre: tutto il pozzo scola lì.
    poly(m, [(np.cos(-a) * .62, -.10, np.sin(-a) * .62) for a in np.arange(10) * np.pi / 5], Y, "dark")
    ring = [[(np.sin(a) * q, y, np.cos(a) * q) for a in np.arange(12) * np.pi / 6] for q, y in ((.76, -.09), (.74, -.012), (.62, -.012), (.60, -.10))]
    m.sheet("iron", np.array(ring), ONE, True, paint="iron", hard=True)
    for q in range(-4, 5):
        x = q * .135
        rod(m, [(x, -.030, -np.sqrt(.6 ** 2 - x * x)), (x, -.030, np.sqrt(.6 ** 2 - x * x))], .020, 4, "rusty")
    # Il bidone col fuoco: qui aspetta la squadra.
    f = np.array(FIRE)
    can = lathe([(.86, .29), (.84, .31), (.58, .30), (.565, .32), (.54, .30), (.30, .30), (.285, .32), (.26, .30), (.02, .30)], 11, lambda p, k: p * ((.92, 1, 1) if k in (2, 3) else (1, 1, 1)))
    m.sheet("rusty", can + f, ONE, True, paint="rusty", hard=True)
    m.sheet("coal", capped(lathe([(.70, .29), (.69, .28)], 9)) + f, ONE, True, paint="coal", hard=True)
    for q in range(6):
        t = q * 60 + 11
        d = rot(y=t) @ np.array([.10, 0, 0])
        block(m, f + d + (0, .84, 0), (.05, .44, .05), "coal", rot(x=22 * np.cos(q), z=20 * np.sin(q)), .01, q)
    for q in range(9):
        a, l = q * 2.4, .34 + .28 * (q % 3) / 2
        p = f + (np.cos(a) * .13, .74, np.sin(a) * .13)
        rod(m, [p, p + (np.sin(q) * .03, l * .45, np.cos(q) * .03), p + (np.sin(q * 2) * .06, l, np.cos(q * 3) * .05)], [.075, .060, .004], 5, "flame", cap=True)
    # Le casse e il resto.
    def crate(x, z, y, s_, t):
        turn = rot(y=t)
        c = np.array([x, y + s_ / 2, z])
        block(m, c, (s_ * .94, s_ * .94, s_ * .94), "wood", turn, .01, int(x * 50) + 500)
        for sx in (-1, 1):
            for ax in (0, 1):
                v = np.zeros(3)
                v[0], v[2] = (sx * s_ * .43, s_ * .485) if ax == 0 else (0, s_ * .485)
                v[1] = 0 if ax == 0 else sx * s_ * .43
                size = (s_ * .13, s_, .035) if ax == 0 else (s_, s_ * .13, .035)
                for face_ in range(4):
                    b = turn @ rot(y=90 * face_)
                    block(m, c + b @ v, size, "wood", b, .006, 9)
    for x, z, y, s_, t in ((-3.45, -1.95, 0, .74, 8), (-3.50, -1.18, 0, .58, -12), (-3.42, -1.90, .74, .56, 27), (-3.45, .75, 0, .52, 50), (2.35, 3.5, 0, .62, 20)):
        crate(x, z, y, s_, t)
    # Il lampione, piegato: guarda chi entra.
    base = np.array([LAMP[0] + 1.35, 0, LAMP[2] - .55])
    head = np.array(LAMP) + (0, .12, 0)
    rod(m, curve([base, base + (.02, 1.4, 0), base + (.05, 2.9, .02), base + (-.12, 3.72, .12), head + (.55, .28, -.22), head + (.12, .05, -.04)], 15), np.linspace(.075, .035, 15), 7, "iron")
    m.sheet("iron", capped(lathe([(.30, .07), (.22, .10), (.0, .11)], 8)) + base, ONE, True, paint="iron", hard=True)
    m.sheet("iron", capped(lathe([(.10, .05), (.05, .16), (-.03, .24), (-.035, .20)], 9)) + head, ONE, True, paint="iron", hard=True)
    m.sheet("bulb", capped(lathe([(-.03, .15), (-.09, .12), (-.12, .03)], 8)) + head, ONE, True, paint="bulb", hard=True)
    # Un materasso contro il muro, sacchi, una sedia a rotelle vuota, fogli a terra.
    mat_ = rot(x=-14, y=90)
    rows = [[np.array([3.58, .92, .9]) + mat_ @ np.array([x, y, z + .03 * np.sin(x * 4) + (.05 if abs(y) < .3 else 0)]) for x, z in ((-.45, .09), (.45, .09), (.47, .0), (.45, -.09), (-.45, -.09), (-.47, 0))] for y in (.88, .5, .1, -.3, -.88)]
    m.sheet("mattress", capped(np.array(rows)), ONE, True, paint="mattress", hard=True)
    for q, (x, z, s_) in enumerate(((1.75, 3.6, .42), (1.2, 3.65, .34), (3.5, 1.55, .30), (-1.9, 3.6, .45), (-3.5, .15, .30))):
        bag = lathe([(1.15, .10), (.98, .14), (.92, .10), (.80, .42), (.45, .62), (.12, .58), (.0, .40)], 8, lambda p, k: p * (1 + .13 * np.sin(k * 2.1 + q), 1, 1 + .13 * np.cos(k * 1.7)))
        m.sheet("bag", capped(bag) * s_ + (x, 0, z), ONE, True, paint="bag", hard=True)
    chair(m, np.array([2.35, .0, .55]), 300)
    for q in range(44):
        x, z = r.uniform(-3.7, 3.7), r.uniform(-3.7, 3.7)
        if np.hypot(x, z) < .8:
            continue
        t, w = rot(y=r.uniform(0, 360), x=r.uniform(-4, 4)), .105
        c = np.array([x, dip(x, z) + .014, z])
        g = [[c + t @ np.array([a * w, .03 * r.random() * (v == 1), (v - .5) * w * 2.7]) for a in (-1, 1)] for v in (0, .5, 1)]
        m.sheet("notice", np.array(g), ONE, paint="notice", hard=True)
        m.parts[-1]["seed"] = int(r.integers(0, 6))
    return m, lambda p: p


def chair(m, o, turn):
    t = rot(y=turn)
    P = lambda *v: o + t @ np.array(v, float)
    for x in (-.29, .29):
        for rad, zz, yy in ((.30, -.05, .30), (.09, .36, .09)):
            a = np.arange(15) * 2 * np.pi / 14
            rod(m, [P(x, yy + np.cos(q) * rad, zz + np.sin(q) * rad) for q in a], .014, 4, "iron", cap=False)
            for q in range(0, 14, 2):
                rod(m, [P(x, yy, zz), P(x, yy + np.cos(a[q]) * rad, zz + np.sin(a[q]) * rad)], .005, 3, "iron")
        rod(m, [P(x * .8, .98, -.36), P(x * .8, .92, -.24), P(x * .8, .50, -.20), P(x * .8, .48, .26), P(x * .8, .12, .42)], .015, 4, "iron")
        rod(m, [P(x * .8, .72, -.22), P(x * .8, .72, .18), P(x * .8, .48, .20)], .013, 4, "iron")
        block(m, P(x * .55, .10, .50), (.13, .02, .17), "iron", t @ rot(x=-14), .005)
    drape(m, [[P(x, y, z) for x in (-.23, 0, .23)] for y, z in ((.90, -.25), (.70, -.275), (.50, -.215))][::-1], "leather_")
    drape(m, [[P(x, .50 - (.03 if x == 0 else 0), z) for x in (-.23, 0, .23)] for z in (-.20, .03, .25)], "leather_")
    # Sulla sedia c'è una sciarpa ocra, piegata.
    block(m, P(.02, .53, .02), (.26, .07, .20), "ocra", t @ rot(y=12), .02, 5)


# --- Quello che pende ------------------------------------------------------------------------
def build_air():
    m = Model([("root", None, (0, 0, 0))], 72.0, 2048)
    m.reach = 11.5
    r = np.random.default_rng(8)
    def rope(a, b, sag, thick=.013, paint="cable"):
        a, b = np.array(a, float), np.array(b, float)
        s = np.linspace(0, 1, 9)[:, None]
        way = a + (b - a) * s - Y * sag * 4 * s * (1 - s)
        rod(m, way, thick, 4, paint, cap=False)
        return lambda t: a + (b - a) * t - Y * sag * 4 * t * (1 - t)
    E = R - .02
    for q in range(26):
        y = r.uniform(3.0, 20.5)
        a, b = r.uniform(-3.4, 3.4, 2)
        dy = r.uniform(-1.3, 1.3)
        if q % 2:
            rope((-E, y, a), (E, y + dy, b), r.uniform(.2, .8), r.choice([.010, .014, .022]))
        else:
            rope((a, y, -E), (b, y + dy, E), r.uniform(.2, .8), r.choice([.010, .014, .022]))
    # I cappotti: stesi ad asciugare, vuoti, ognuno con la sua sciarpa. Uguali al suo.
    for (a, b, sag), spots in ((((-E, 7.35, -1.7), (E, 7.0, -1.2), .45), (.24, .42, .74)), (((-1.6, 10.0, -E), (-.6, 9.8, E), .5), (.20, .55)), (((-E, 12.6, .4), (E, 12.9, -.6), .4), (.35, .52, .70))):
        line = rope(a, b, sag, .012, "rope")
        way = (np.array(b) - a) / np.linalg.norm(np.array(b) - a)
        ang = np.degrees(np.arctan2(-way[2], way[0]))
        for q, t in enumerate(spots):
            coat(m, line(t), ang + r.uniform(-24, 24), q)
    # La rete: tesa da muro a muro, sfondata dal peso di quello che ci è caduto dentro.
    s = np.linspace(-E, E, 13)
    for level, holes in ((10.6, ((1.2, -1.0, 1.3), (-2.6, 2.2, 1.0))), (19.0, ())):
        rows = [[(x, level - .75 * np.cos(x * .39) * np.cos(z * .39) - .25 * np.exp(-((x + 1.4) ** 2 + (z + .6) ** 2) * 1.6), z) for x in s] for z in s]
        for flip in (False, True):
            m.sheet("net", np.array(rows), ONE, paint="net", hard=True, flip=flip, density=.55)
            m.parts[-1]["torn"] = holes
    for q, (x, z, y) in enumerate(((-1.4, -.6, 9.66), (-1.75, -.25, 9.75), (.5, 1.7, 9.95), (2.6, 1.9, 10.3))):
        if q < 2:
            toy(m, np.array([x, y, z]), .55)
        else:
            simple_block(m, (x, y, z), (.5, .08, .34), "wood", rot(8, q * 40, 6), .01, q)
    # Lampadine nude su fili lunghissimi.
    for x, z, y, top in ((-1.1, -2.3, 5.4, 12), (2.1, -.4, 7.9, 15), (-2.2, .9, 9.6, 17), (.8, -1.5, 12.2, 19)):
        rod(m, [(x, top, z), (x + .03, (y + top) / 2, z), (x, y + .1, z)], .008, 3, "cable")
        m.sheet("bulb", capped(lathe([(.10, .022), (.06, .03), (.03, .058), (-.05, .058), (-.09, .015)], 7) + (x, y, z)), ONE, True, paint="bulb", hard=True)
    return m, lambda p: p


def coat(m, o, turn, seed):
    t = rot(y=turn, z=(-4, 3, 6)[seed % 3])
    P = lambda *v: o + t @ np.array(v, float)
    r = np.random.default_rng(seed + 5)
    rod(m, [P(0, .02, 0), P(.02, -.06, 0), P(0, -.10, 0)], .010, 4, "iron")
    rod(m, [P(-.21, -.20, 0), P(0, -.10, 0), P(.21, -.20, 0)], .012, 4, "wood")
    n = 10
    rows = []
    for y, w, d in ((-.12, .075, .055), (-.17, .20, .085), (-.42, .185, .10), (-.72, .165, .085), (-1.0, .215, .11), (-1.36, .27, .13)):
        rows.append([P(np.sin(a) * w * (1 + .10 * np.sin(q * 2.6) * (y < -.8)), y - (r.uniform(0, .16) if y < -1.3 else 0), np.cos(a) * d) for q, a in enumerate(np.arange(n) * 2 * np.pi / n)])
    m.sheet("coat", np.array(rows), ONE, True, paint="coat", hard=True)
    inner = np.array(rows) * .985 + np.mean(np.array(rows), axis=(0, 1)) * .015
    m.sheet("coat_in", inner, ONE, True, paint="coat", hard=True, settled=True, flip=True)
    for s in (-1, 1):
        rod(m, [P(s * .17, -.20, 0), P(s * .27, -.42, .02), P(s * .29, -.66, .05), P(s * .285, -.84, .07)], [.068, .062, .055, .060], 6, "coat")
    way = curve([P(-.12, -.15, .08), P(0, -.20, .13), P(.10, -.17, .10), P(.11, -.40, .13), P(.09, -.72, .15)], 9)
    drape(m, [[p + t @ np.array([.055 * s, .01 * s, 0]) for p in way] for s in (1, -1)], "ocra")


# --- I colori --------------------------------------------------------------------------------
PAD = hexes("17130c 3a3222 675b40 97895f bdb083 d9cfa8")
GREENTILE = hexes("070d08 162619 2b432c 47613f 6e8558 9fab78")
SAND = hexes("2a1508 5c3212 93561f bd7c33 dba455")
SNOW = hexes("2b3a40 5b7178 93a8aa c3d2cf eaf1ea")
LAVA = hexes("3a0a04 8a1c06 d9480c ff8a1e ffd25a")
WATER = hexes("03201f 0a4542 137069 2ba391 7fdcc4")
GRASS = hexes("0f1a0a 24381a 45602a 6f8a3c a0b45c")
SICK_TINT = np.array([.88, .94, .74])


def shifted(t):
    """Il piano di sopra dipinto coi pennelli del pianterreno: ognuno crede di essere a terra."""
    q = dict(t)
    f = t["part"].get("floor", int((t["p"][:, 1].mean() + .3) // H))
    q["p"] = t["p"] - (0, f * H, 0) + (f * 31.7 + t["part"].get("wall", 0) * 57.3, 0, 0)
    return q, f


def paint_skin(t):
    q, f = shifted(t)
    k, skin = t["part"]["wall"], t["part"]["skin"]
    a, y = lay(q)
    g = noise(q["p"] * 30, 301)
    if skin == "brick":
        out = plaster_on(q, bricks(q), a, y, .635, 31, wide=.36)
    elif skin == "tiles":
        out = paint_tiles(q)
    elif skin == "paper":
        out = paint_paper(q)
    else:
        out = plaster_on(q, bricks(q), a, y, .34, 35, wide=.7)
        # Lo zoccolo verde da ospedale.
        dado = (y < 1.28) & (out.sum(axis=1) > 0) & (noise(np.stack([a * 1.6, y * 1.6, a * 0 + 2], 1), 302) * .75 + g * .25 < .60)
        out = over(out, dado, shade(t, GREENTILE, .30 + t["lit"] * .5 + (g - .5) * .2))
        out = over(out, np.abs(y - 1.30) < .014, SOOT[1])
    # Ruggine e nero che colano dal ballatoio di sopra: è la cosa che fa più paura delle tue immagini.
    drip = drips(q, a, y, 311, H, 2.3)[:, None]
    out = out * (1 - drip * np.array([.38, .60, .76]))
    stain = np.clip((noise(q["p"] * (.9, .55, .9), 312) - .50) * 3.2, 0, 1)[:, None]
    out = out * (1 - stain * np.array([.30, .46, .58]))
    if k == 3 and f == 0:
        out = graffiti(t, out)
    if f == 0 and k in (0, 2):      # tacche: i giorni, a centinaia
        x, y = t["p"][:, 0] + R, t["p"][:, 1]
        zone = ((x > 6.05) & (x < 6.5) | (x > .05) & (x < 2.0) & (k == 2)) & (y > .7) & (y < 2.3)
        cell = (np.floor(x / .036), np.floor(y / .15))
        tick = (np.abs(x / .036 - cell[0] - .5) < .20) & (np.abs(y / .15 - cell[1] - .5) < .36) & (cell[0] % 6 < 5) & (h2(cell[0], cell[1], 3) > .06)
        bar = (np.abs((y / .15 - cell[1]) - .2 - (x / .036 % 6) / 6 * .6) < .07) & (cell[0] % 6 < 5)
        out = over(out, zone & (tick | bar), PLASTER[4] * .8)
    return out * SICK_TINT


def graffiti(t, out):
    """La maschera sul muro ovest: una creatura enorme, dipinta a mano, che cola."""
    x, y = t["p"][:, 0] + R - 4.0, t["p"][:, 1] - 1.32
    p = t["p"]
    w = noise(p * 3, 321) - .5
    x, y = x + w * .06, y + w * .05
    head = np.hypot(x / 1.05, y / .80) < 1
    ears = (np.hypot((x + .62 + (y - .8) * .12) / .20, (y - .98) / .44) < 1) | (np.hypot((x - .60 - (y - .8) * .20) / .20, (y - .92) / .42) < 1)
    line = noise(p * 26, 322)
    shape = (head | ears) & (line > .20)
    out = over(out, shape, shade(t, PAPER, .48 + (line - .5) * .3 + (noise(p * 4, 323) - .5) * .5))
    run = np.zeros(len(x), bool)
    for ex, big in ((-.40, .24), (.42, .27)):
        eye = np.hypot((x - ex) / big, (y - .10) / (big * 1.12)) < 1
        out = over(out, eye, np.array([9., 9, 8]))
        for q in range(4):
            dx = ex - .13 + q * .085
            run |= (np.abs(x - dx) < .016) & (y < .1) & (y > -.35 - .30 * ((q * 7 + int(ex * 10)) % 5) / 4)
        out = over(out, np.hypot(x - ex, y - .10) < .045, np.array([232., 120, 34]))
    out = over(out, run, np.array([9., 9, 8]))
    mouth = (np.abs(y + .42 - .16 * (x / .6) ** 2) < .10 * np.sqrt(np.clip(1 - (x / .66) ** 2, 0, 1)))
    out = over(out, mouth, np.array([9., 9, 8]))
    tooth = mouth & (np.abs((x / .115) % 1 - .5) < .34) & (np.abs(y + .42 - .16 * (x / .6) ** 2) < .055)
    return over(out, tooth, shade(t, PAPER, .6 + (line - .5) * .3))


def paint_pane(t):
    """Una finestra accesa: tende, e in tante qualcuno che guarda giù."""
    r = np.random.default_rng(t["part"]["seed"] * 7 + 3)
    who = t["part"]["who"]
    x, y = t["u"], t["v"]
    scale = {"g": hexes("0a1a06 1d400c 3f7a16 7ab82c c4e85e"), "r": hexes("1a0402 4a0c05 8e1c0a d03e16 ff7a3a")}.get(who)
    if scale is None:
        scale = (hexes("1c0a03 4f240a 944c12 d58526 f8bf50 ffe08c"), hexes("1a1104 463209 82620f c49a24 ecca55 fff0a0"), hexes("1a0803 4c1a08 8c3a10 cc6c1e f0a23c ffcf70"))[int(r.integers(0, 3))]
    lx = r.uniform(.25, .75)
    v = 1.02 - np.hypot((x - lx) * .85, (y - .95)) * .62 + (noise(t["p"] * 14, 331) - .5) * .16
    out = ramp(scale, v, t["rows"], t["cols"])
    ink = np.array([13., 8, 6])
    cur = r.random()
    fold = .10 * np.sin(x * 60)
    side = x < .22 + .05 * np.sin(y * 9) if cur < .4 else (x > .76 - .05 * np.sin(y * 7) if cur < .8 else np.zeros(len(x), bool))
    out = over(out, side, ramp(scale, .30 + fold + (y - .5) * .2, t["rows"], t["cols"]))
    if who == "W":
        for q in range(1 if r.random() < .8 else 2):
            cx, s, low = r.uniform(.36, .66) + q * .1, r.uniform(.85, 1.10) * (1 if q == 0 else .7), -.13
            tilt_ = r.uniform(-.12, .12)
            X_ = (x - cx - tilt_ * y) / s
            y_ = (y - low) / s
            head = np.hypot(X_ / .135, (y_ - .575) / .125) < 1
            hood = (np.abs(X_) < .15 * np.sqrt(np.clip((.76 - y_) / .24, 0, 1))) & (y_ > .5)
            body = np.abs(X_) < np.where(y_ > .46, 0, .13 + .22 * np.sqrt(np.clip((.46 - y_) / .30, 0, 1)))
            out = over(out, head | hood | body, ink)
            for e in (-.048, .048):
                out = over(out, (np.abs(X_ - e) < .019) & (np.abs(y_ - .57) < .015), scale[-1])
        if r.random() < .35:     # una mano sul vetro
            hx = r.uniform(.15, .8)
            palm = np.hypot((x - hx) / .05, (y - .35) / .05) < 1
            for q in range(4):
                palm |= (np.abs(x - hx + .036 - q * .024) < .010) & (y > .35) & (y < .47 - .02 * abs(q - 1.5))
            out = over(out, palm, ink)
    dirt = noise(t["p"] * 7, 332)
    return out * np.where(dirt > .62, .72, 1)[:, None] * (.72 + .28 * smooth(0, .12, np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))))[:, None]


def paint_world(t):
    """Quello che c'è oltre la porta: un pezzo di mondo, lontano e tranquillo."""
    x, y, k = t["u"], t["v"], t["part"]["kind"]
    q = noise(np.stack([x * 5, x * 0, x * 0], 1), 341)
    hill = lambda f, a, b, s: y < a + b * (noise(np.stack([x * f, x * 0 + s, x * 0], 1), 342) - .5)
    rr = lambda sc, v: ramp(hexes(sc), v, t["rows"], t["cols"])
    grain = noise(t["p"] * 18, 343)
    if k == "moor":
        out = rr("4a5f55 6f8a78 9db79c c9d8b4 eef0cc", .35 + (1 - np.abs(y - .55) * 1.6) * .6)
        for a, b, s, c in ((.52, .16, 1, "50705a 5f8064"), (.42, .20, 2, "34543a 456b42"), (.28, .22, 3, "223a20 33552a")):
            out = over(out, hill(4, a, b, s), rr(c, .5 + (grain - .5)))
    elif k == "canyon":
        out = rr("a84a1a d9772a f3a648 ffd27c fff0b8", .30 + (1 - np.abs(y - .5) * 1.5) * .6)
        mesa = np.floor(noise(np.stack([x * 6, x * 0 + 5, x * 0], 1), 344) * 5) / 5
        out = over(out, y < .34 + mesa * .42, rr("6a2a10 93421a b85c26", .5 + .5 * np.sin(y * 60) * .5 + (grain - .5) * .4))
        out = over(out, hill(3, .26, .12, 6), rr("4a1c0a 7a3714", grain))
    elif k == "lake":
        out = rr("0a3a3e 14606a 2f9a92 84d8c0 d8fbe0", .25 + .55 * y + .5 * (np.hypot(x - .62, y - .76) < .10))
        out = over(out, y < .45, rr("04262a 0b4a4c 1b7f78 5cc8b0", .35 + (np.abs(x - .62) < .10 + .06 * np.sin(y * 70)) * .5 + (noise(np.stack([x * 8, y * 55, x * 0], 1), 345) - .5) * .6))
    elif k == "forest":
        out = rr("142a10 2c5a1c 66962e b4d458 ecf6a0", .45 + .5 * (1 - np.hypot(x - .5, y - .6) * 1.5) + (grain - .5) * .2)
        for q_, w in ((.12, .07), (.30, .035), (.47, .05), (.66, .03), (.80, .08), (.94, .05)):
            out = over(out, np.abs(x - q_ - .02 * np.sin(y * 6 + q_ * 20)) < w * (1 + .8 * np.clip(.2 - y, 0, 1)), rr("0a1408 162610", grain))
        out = over(out, (y > .78 + .15 * noise(np.stack([x * 9, x * 0, x * 0 + 8], 1), 346)) | hill(5, .16, .16, 9), rr("0c1c08 1e3a12", grain))
    elif k == "volcano":
        out = rr("2a0604 6e1206 c2330a ff7a1c ffc850", .55 - .45 * y + .5 * (1 - np.hypot(x - .5, y - .66) * 1.8) + (grain - .5) * .25)
        cone = np.abs(x - .5) < .05 + (.68 - y) * .75
        out = over(out, cone & (y < .68), rr("0a0404 1e0a08", grain))
        out = over(out, (np.abs(x - .5 - .05 * np.sin(y * 18)) < .022 + .03 * (y < .3)) & (y < .68), LAVA[3])
        out = over(out, hill(5, .20, .12, 4), rr("060303 140807", grain))
    else:
        out = rr("8fa9b0 b4cacc d3e2de eef5ee ffffff", .35 + .4 * y + (grain - .5) * .1)
        for a, b, s, c in ((.56, .34, 11, "7d98a2 93abb2"), (.34, .16, 12, "c8d8d8 e2ece8")):
            out = over(out, hill(5, a, b, s), rr(c, .5 + (grain - .5)))
        out = over(out, noise(t["p"] * 34, 347) > .80, np.array([255., 255, 255]))
    return out * np.array([.84, .78, .70])


def paint_pad(t):
    g = noise(t["p"] * 25, 351)
    q = noise(t["p"] * 2.2, 352)
    out = shade(t, PAD, .30 + t["lit"] * .55 + (g - .5) * .14 + (q - .5) * .55)
    e = np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"])
    out = over(out, e < .012, SOOT[2])
    if t["part"].get("torn"):
        rip = np.abs((t["u"] - .5) - (t["v"] - .5) * .8 + (g - .5) * .2) < .09
        out = over(out, rip, SOOT[0]), 0
        out = out[0]
    stain = np.clip((noise(t["p"] * (3, 1.3, 3), 353) - .55) * 4, 0, 1)[:, None]
    return out * (1 - stain * np.array([.40, .55, .68]))


def paint_greentile(t):
    a, y = lay(t)
    s, j = .125, .011
    c, r = np.floor(a / s), np.floor(y / s)
    fx, fy = a - c * s, y - r * s
    g, one = noise(t["p"] * 24, 361), h2(r, c, 4)
    low = (y % H) < 1.35
    out = shade(t, GREENTILE, np.where(low, .30, .46) + t["lit"] * .42 + (one - .5) * .16 + (g - .5) * .14 + (noise(t["p"] * 2, 362) - .5) * .4)
    out = over(out, (fx < j) | (fy < j), SOOT[1])
    out = over(out, one < .045, shade(t, CEMENT, .15 + g * .2))
    w = drips(t, a, y % H, 363, 2.4, 1.9)[:, None]
    return out * (1 - w * np.array([.45, .68, .80]))


def paint_floor(t):
    p = t["p"]
    a, y = p[:, 0], p[:, 2]
    s, j = .44, .016
    c, r = np.floor(a / s), np.floor(y / s)
    fx, fy = a - c * s, y - r * s
    g, one = noise(p * 26, 371), h2(r, c, 6)
    v = .20 + (one - .5) * .16 + (g - .5) * .28 + (noise(p * 1.3, 372) - .5) * .5 + .14 * ((fx < j * 2.4) | (fy < j * 2.4))
    out = shade(t, CEMENT, v + .16)
    crack = (np.abs(noise(p * 1.5, 373) + (noise(p * 13, 374) - .5) * .13 - .5) < .010)
    out = over(out, crack | (fx < j) | (fy < j), SOOT[0])
    gone = one < .10
    out = over(out, gone, shade(t, SOOT, .25 + (g - .5) * .5))
    # Tutto cola verso il tombino.
    far = np.hypot(a, y)
    ang = np.arctan2(y, a)
    flow = np.clip((noise(np.stack([np.cos(ang) * 6, np.sin(ang) * 6, far * .7], 1), 375) - .46) * 3.4, 0, 1) * np.clip(1.25 - far / 4.2, 0, 1)
    out = out * (1 - flow[:, None] * np.array([.50, .68, .80]))
    return out * SICK_TINT


def paint_net(t):
    """Fil di ferro a rombi: quello che non è filo diventa vuoto (HOLLOW)."""
    x, z = t["p"][:, 0], t["p"][:, 2]
    a, b = (x + z) / .20, (x - z) / .20
    wire = (np.abs(a % 1 - .5) > .415) | (np.abs(b % 1 - .5) > .415)
    g = noise(t["p"] * 9, 385)
    for hx, hz, rad in t["part"]["torn"]:
        wire &= np.hypot(x - hx, z - hz) > rad * (.75 + .5 * noise(t["p"] * 2.2, 386))
    return over(np.tile(np.array(HOLLOW, float), (len(x), 1)), wire, shade(t, RUST, .20 + g * .5))


HOLLOW = (1, 254, 1)
glow_of = lambda sc, base, seed, amount, size=(16, 16, 16): (lambda t: ramp(sc, base + (noise(t["p"] * size, seed) - .5) * amount, t["rows"], t["cols"]))


def paint_flame(t):
    return ramp(hexes("a82a06 e8600e ff9a24 ffd050 fff2b0"), 1.0 - (t["p"][:, 1] - .72) * 1.5 + (noise(t["p"] * 20, 381) - .5) * .4, t["rows"], t["cols"])


def paint_mirror(t):
    x, y = t["u"], t["v"]
    out = shade(t, GREENTILE, .45 + (y - .5) * .4)
    crack = np.abs((x - .4) * .8 - (y - .55) * (1 + (x > .4))) < .02
    out = over(out, np.hypot((x - .5) / .2, (y - .45) / .28) < 1, SOOT[0])
    for e in (.43, .57):
        out = over(out, np.hypot(x - e, y - .50) < .035, np.array([210., 230, 150]))
    return over(over(out, crack, PAPER[4]), (np.minimum(x, 1 - x) < .06) | (np.minimum(y, 1 - y) < .05), IRON[2])


def paint_coat(t):
    p = t["p"]
    g = noise(p * 34, 391)
    v = .22 + t["lit"] * .55 + (noise(p * (9, 2.2, 9), 392) - .5) * .5 + (g - .5) * .22
    out = shade(t, CLOTH, v)
    return over(out, (t["v"] > .90) & (g > .45), shade(t, WOOD, .25))


def relocated(f):
    """Un pennello della cabina usato a un altro piano."""
    return lambda t: f(shifted(t)[0])


def leaf_paint(scale, seed):
    plain = painted(scale, .22, .62, seed)
    def go(t):
        out = plain(t)
        if "box" in t["part"]:
            w = drips(t, t["p"][:, 0] + t["p"][:, 2], (t["p"][:, 1] + .3) % H - .3, seed + 9, 2.1, 1.2)[:, None]
            out = out * (1 - w * np.array([.4, .6, .7]))
        return out
    return go


PAINTERS = dict(cm.PAINTERS)
PAINTERS.update(skin=paint_skin, jamb=lambda t: relocated(cm.PAINTERS["jamb"])(t) * SICK_TINT * .8, pane=paint_pane, world=paint_world, pad=paint_pad, greentile=paint_greentile, floor=paint_floor,
                cement=lambda t: relocated(cm.PAINTERS["cement"])(t) * SICK_TINT * .92, door=leaf_paint(DOOR, 121), teal_door=leaf_paint(TEAL, 401), pale_door=leaf_paint(PLASTER, 405), iron_door=leaf_paint(TIN, 409),
                shutter=painted(TIN, .10, .50, 413), neon=solid(214, 255, 140), sand=flat(SAND, .30, 421, .30, 30), snow=flat(SNOW, .42, 423, .22, 20), ice=glow_of(SNOW, .72, 425, .5),
                water=glow_of(WATER, .45, 427, .9, (5, 5, 14)), waterfall=glow_of(WATER, .52, 429, 1.3, (30, 2.2, 6)), lava=glow_of(LAVA, .55, 431, 1.1), coal=flat(SOOT, -.05, 433, .4), flame=paint_flame,
                grass=flat(GRASS, .30, 435, .5, 9), petal=solid(236, 226, 176), root=flat(WOOD, .16, 437, .5, 14), black_water=solid(8, 10, 8), mirror=paint_mirror, toy=flat(PAD, .10, 439, .5, 12),
                mattress=paint_pad, bag=flat(CLOTH, .0, 441, .25, 9), leather_=flat(CLOTH, .10, 443, .4), coat=paint_coat, net=paint_net)
SHINES = {"pane", "world", "neon", "bulb", "ice", "water", "waterfall", "lava", "flame"}


def main():
    name = sys.argv[3]
    m, where = build_wall(int(name)) if name.isdigit() else (build_floor if name == "fondo" else build_air)()
    bake(name, m, where, baked, warp, name.isdigit())


def bake(name, m, where, light_at, bend, has_rooms, painters=None):
    import wings_model
    PAINTERS.update(wings_model.EXTRA)
    m.finish()
    if "--count" in sys.argv:
        from collections import Counter
        c = Counter(m.parts[q]["paint"] for q in m.part_of[m.tris[:, 0]]); print(name, len(m.tris), m.used, m.atlas, c.most_common(6)); return
    print("%s: triangoli %d (al massimo 21800), tessuto alto %d su %d" % (name, len(m.tris), m.used, m.atlas), flush=True)
    assert len(m.pos) < 65536
    keep = {}
    import model_core
    old = model_core.Texels.occlusion

    def look(self, d):
        old(self, d, 560, .05)
        keep["t"] = self
    model_core.Texels.occlusion = look
    img = paint_model(m, painters or PAINTERS, (), 16 if "--quick" in sys.argv else 28)
    t = keep["t"]
    used = t.part >= 0
    rows, cols = np.where(used)
    p, n = where(t.p[used]), where(t.n[used]) - where(np.zeros((1, 3)))
    if has_rooms:      # dentro le stanze il cielo non c'entra: hanno la loro lampada
        t.ao[used] = np.where(t.p[used][:, 2] < -.22, np.maximum(t.ao[used], .72), t.ao[used])
    light = np.zeros(img.shape[:2] + (3,), np.uint8)
    light[used] = np.clip(light_at(p, n, t.ao[used], rows, cols) * 85, 0, 255)      # 85 = luce piena, fino a 3
    empty = (img[:, :, :3] == HOLLOW).all(axis=2)
    img[empty] = (52, 28, 16, 0)
    for part in m.parts:
        if part["paint"] in SHINES:
            x, y = part["at"]
            w, h = part["px"]
            img[y - 1:y + h + 1, x - 1:x + w + 1, 3] = 128
    m.pos = bend(where(m.pos))
    m._normals()
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(img).save(os.path.join(OUT, name + ".png"))
    Image.fromarray(light).save(os.path.join(OUT, name + "_luce.png"))
    png = io.BytesIO()
    Image.new("RGB", (4, 4)).save(png, "PNG")
    write_glb(os.path.join(OUT, name + ".glb"), m, png.getvalue(), {}, 30, "Cortile")


if __name__ == "__main__":
    main()
