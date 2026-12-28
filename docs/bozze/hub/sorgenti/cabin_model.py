"""La cabina dell'hub in 3D, low-poly: bozza (docs/bozze/hub/).

    python3 cabin_model.py <radice del progetto> <cartella dove scrivere> [--preview]

È un pezzo strappato dal cortile che c'è dentro: davanti una porta di ferro e una finestra
accesa, a sinistra il muro della stanza accanto, che non c'è più (piastrelle, carta da parati,
una porta nel vuoto). Tutto si costruisce e si dipinge dritto; alla fine lo si storce (`bent`),
così i mattoni seguono il muro che cede. Terra a quota zero, davanti è +Z. Attrezzi: tools/.
"""
import io
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.join(sys.argv[1], "tools"))
from model_core import Model, axis_rot, hexes, noise, paint_model, rot, smooth, snapshot, write_glb
from relic_core import ONE, capped, curve, lathe, pipe, shade, stone, splinter

OUT = sys.argv[2]
ATLAS = 2048
DENSITY = 92.0           # la grana del domatore è 86

BRICK = hexes("0c0807 1f1210 371f19 512f25 6c4535 886050")
SOOT = hexes("08080a 141214 231d1b 352b26 4a3d34 5f5145")
MORTAR = hexes("0f0e0c 26231e 443f35 645c4d")
PLASTER = hexes("15140f 302d23 514c3b 746c55 958b6f b2a887")
WALLPAPER = hexes("12140e 292d1f 454a32 646a47 858a60 a5a67c")
MOTIF = hexes("120c08 2f2013 54391f 7a5730 9c7746")
TILE = hexes("10130f 2b332d 505d52 7c8a7a a7b09b cbcfb6")
CEMENT = hexes("0c0c0b 201f1c 38362f 545045 716b5c 8f8873")
DOOR = hexes("1d0a05 4a1a08 82310c b34d14 d56d22 ea9440")
TEAL = hexes("06100f 0f2624 1b423e 2d625a 4a8476 72a592")
IRON = hexes("08090b 15181b 282d31 454c51 6f777a")
RUST = hexes("0f0704 2a140a 4d2811 75411d 99602f b5813f")
TIN = hexes("0c0d0d 20211f 393a35 57574e 79776a 9a9785")
WOOD = hexes("0a0705 1c130d 352419 523a29 715540 8f7156")
PAPER = hexes("2a261c 6b6350 a79c80 cfc5a4 e6dfc3")
CLOTH = hexes("08090a 131618 22282b 353d40 4f585a")
OCRA = hexes("1c0f04 4a2a0a 84510f b97a1e dba23c")
MOSS = hexes("0d140c 1c2a17 33472a 516a3d 748c4f")
MOSSY = True          # il cortile lo spegne: lì non cresce niente
BULB = [(236, 255, 176)]

X, Y, Z = np.eye(3)
# I muri: da dove cominciano (visti da fuori, in basso a sinistra) e da che parte va la destra.
W, D = 1.10, 1.00        # mezza larghezza e mezza profondità
BASE, MID, TOP = .34, 3.02, 5.06
FRONT = (np.array([-W, 0, D]), X)
BACK = (np.array([W, 0, -D]), -X)
RIGHT = (np.array([W, 0, D]), -Z)
LEFT = (np.array([-W, 0, -D]), Z)
out_of = lambda f: np.cross(f[1], Y)
rng = np.random.default_rng(7)


def roof_y(x, z):
    """Quanto è alto il muro sotto il tetto: scende verso dietro e un po' a sinistra."""
    return TOP + .17 * (z - D) + .05 * x


def poly(m, pts, toward, paint, density=1.0, **more):
    p = np.array(pts, float)
    if np.cross(p[1] - p[0], p[2] - p[0]) @ np.asarray(toward, float) < 0:
        p = p[::-1]
    m.face(paint, p, {"root": 1}, paint, density, **more)


def at(f, u, v, d=0.0):
    """Un punto del muro: a destra, in alto, e quanto sporge."""
    return f[0] + f[1] * u + Y * v + out_of(f) * d


def rect(m, f, u0, v0, u1, v1, d, paint, **more):
    poly(m, [at(f, u0, v0, d), at(f, u1, v0, d), at(f, u1, v1, d), at(f, u0, v1, d)], out_of(f), paint, **more)


def wall(m, f, wide, low, high, paint, holes=(), top=None, deep=.17, step=.62, jamb="jamb"):
    """Un muro coi suoi buchi veri: holes = (u0, v0, u1, v1). top(u) = quanto è alto lì."""
    def cuts(a, b, own):
        ks = sorted({a, b, *[k for k in own if a < k < b]})
        out = []
        for p, q in zip(ks, ks[1:]):
            n = max(1, round((q - p) / step))
            out += [p + (q - p) * k / n for k in range(n)]
        return out + [b]
    us = cuts(0, wide, [h[k] for h in holes for k in (0, 2)])
    vs = cuts(low, high, [h[k] for h in holes for k in (1, 3)])
    for u0, u1 in zip(us, us[1:]):
        for k, (v0, v1) in enumerate(zip(vs, vs[1:])):
            cu, cv = (u0 + u1) / 2, (v0 + v1) / 2
            if any(h[0] < cu < h[2] and h[1] < cv < h[3] for h in holes):
                continue
            a, b = (top(u0), top(u1)) if top else (v1, v1)
            last = k == len(vs) - 2
            h0, h1 = (a, b) if last else (min(v1, a), min(v1, b))
            if max(h0, h1) - v0 < .01:
                continue
            h0, h1 = max(h0, v0 + .002), max(h1, v0 + .002)
            poly(m, [at(f, u0, v0), at(f, u1, v0), at(f, u1, h1), at(f, u0, h0)], out_of(f), paint)
    for u0, v0, u1, v1 in holes:
        mid = at(f, (u0 + u1) / 2, (v0 + v1) / 2, -deep / 2)
        c = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        for p, q in zip(c, c[1:] + c[:1]):
            pts = [at(f, *p), at(f, *q), at(f, *q, -deep), at(f, *p, -deep)]
            poly(m, pts, mid - np.mean(pts, axis=0), jamb)


def block(m, center, size, paint, turn=np.eye(3), bevel=.03, seed=None, hot=()):
    """Un blocco con gli spigoli smussati; con seed ognuno è mangiato a modo suo."""
    s = np.asarray(size, float) / 2
    r = np.random.default_rng(seed)
    planes = [(e * k, s[j]) for j, e in enumerate(np.eye(3)) for k in (1, -1)]
    for a in range(3):
        for b in range(a + 1, 3):
            for ka in (1, -1):
                for kb in (1, -1):
                    v = np.zeros(3)
                    v[a], v[b] = ka, kb
                    cut = bevel * (1 if seed is None else r.uniform(.25, 2.4))
                    if seed is not None:
                        v += np.eye(3)[3 - a - b] * r.uniform(-.22, .22)
                    planes.append((v, (s[a] + s[b] - cut) / np.linalg.norm(v)))
    planes = [(np.asarray(n, float), d) for n, d in planes]
    c = np.asarray(center, float)
    stone(m, planes, paint, lambda p: p @ np.asarray(turn).T + c, hot)


def rod(m, way, r, n, paint, smoothly=False, cap=True):
    rows = pipe(way, r, n, 45)
    m.sheet(paint, capped(rows) if cap else rows, ONE, True, paint=paint, hard=not smoothly)


def tin(m, a, b, c, d, waves, paint="tin", amp=.022, rows=4, bend=lambda s, t: 0.0, thick=.008):
    """Una lastra ondulata: a in alto a sinistra, b in alto a destra, c in basso a destra, d in basso a sinistra."""
    a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d))
    n = np.cross(d - a, b - a)
    n /= np.linalg.norm(n)
    grid = []
    for t in np.linspace(0, 1, rows):
        row = []
        for k in range(waves * 2 + 1):
            s = k / (waves * 2)
            row.append((a + (b - a) * s) * (1 - t) + (d + (c - d) * s) * t + n * (amp * (1 if k % 2 else -1) + bend(s, t)))
        grid.append(row)
    grid = np.array(grid)
    m.sheet(paint, grid, ONE, paint=paint, hard=True)
    m.sheet(paint + "_back", grid - n * thick, ONE, flip=True, paint=paint, hard=True)


def drape(m, pts, paint, thick=.012):
    """Un telo a due facce, a piani netti."""
    p = np.asarray(pts, float)
    n = np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1))
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    m.sheet(paint, p, ONE, paint=paint, hard=True)
    m.sheet(paint + "_back", p - n * thick, ONE, flip=True, paint=paint, hard=True)


# --- I pezzi ---------------------------------------------------------------------------------
DOOR_AT = (.42, .50, 1.38, 2.56)            # sul davanti: u0, v0, u1, v1
LIT = (1.18, 3.48, 1.94, 4.50)
BLIND = (.30, 3.56, .80, 4.44)
SIDE = (.38, 3.52, 1.04, 4.40)              # di fianco a destra, la stessa stanza accesa
GRATE = (1.02, 1.55, 1.56, 2.20)


def walls(m):
    broken = {0: -.62, .1: -.50, .2: -.55, .31: -.30, .42: -.33, .5: -.10, .62: -.02}

    def front_top(u):
        k = max((q for q in broken if q <= u + 1e-6), default=0)
        return roof_y(u - W, D) + (broken[k] if u < .7 else 0)
    wall(m, FRONT, 2 * W, BASE, MID, "brick", [DOOR_AT], deep=.20)
    # Sopra: il muro è più indietro di un dito, e nell'angolo in alto a sinistra ha ceduto.
    wall(m, FRONT, 2 * W, MID, TOP - .02, "upper", [LIT, BLIND], front_top, deep=.17, step=.31)
    wall(m, RIGHT, 2 * D, BASE, MID, "brick", [GRATE], deep=.12)
    wall(m, RIGHT, 2 * D, MID, TOP - .02, "upper", [SIDE], lambda u: roof_y(W, D - u), deep=.17)
    wall(m, BACK, 2 * W, BASE, MID, "brick")
    wall(m, BACK, 2 * W, MID, TOP - .3, "upper", (), lambda u: roof_y(W - u, -D))
    wall(m, LEFT, 2 * D, BASE, MID + .10, "tiles", step=.7)
    wall(m, LEFT, 2 * D, MID + .10, TOP - .02, "paper", [(.52, MID + .16, 1.26, 4.62)], lambda u: roof_y(-W, u - D) - .04, deep=.10, jamb="trim")
    # Il buio dietro il muro caduto.
    poly(m, [(-W + .02, 4.2, D - .24), (.1, 4.2, D - .24), (.1, 5.1, D - .24), (-W + .02, 5.1, D - .24)], Z, "dark")


def torn(m):
    """Dove il palazzo si è strappato: i denti del muro davanti e di quello dietro, e i solai."""
    course = .152
    for z, inner, seed in ((D, D - .22, 3), (-D, -D + .22, 5)):
        r = np.random.default_rng(seed)
        y, k, far, ends = BASE, 0, .34, []
        while y < TOP - .12:
            low = y
            y = min(y + course, TOP - .1)
            # Più largo in basso, un morso a metà, un ultimo dente in cima.
            h = (low - BASE) / (TOP - BASE)
            want = (.50 - .55 * h + .22 * np.sin(h * 9 + seed)) if z > 0 else (.36 - .3 * h + .15 * np.sin(h * 7 + 1))
            far = np.clip(want + r.uniform(-.09, .09) + (.05 if k % 2 else -.05), .035, .7)
            slope = r.uniform(-.05, .05)
            a, b = -W - far, -W - max(far + slope, .03)
            paint = "brick" if low < MID else "upper"
            side = 1 if z > 0 else -1
            ends.append((low, b))
            e, zz = -W + .035, z - .005 * side
            poly(m, [(a, low, zz), (e, low, zz), (e, y, zz), (b, y, zz)], (0, 0, side), paint)
            poly(m, [(a, low, inner), (-W, low, inner), (-W, y, inner), (b, y, inner)], (0, 0, -side), "tiles" if low < MID - .2 else "paper")
            poly(m, [(a, low, z), (a, low, inner), (b, y, inner), (b, y, z)], (-1, 0, 0), "raw")
            poly(m, [(b, y, z), (-W, y, z), (-W, y, inner), (b, y, inner)], (0, 1, 0), "raw")
            poly(m, [(a, low, z), (-W, low, z), (-W, low, inner), (a, low, inner)], (0, -1, 0), "raw")
            k += 1
        # Qualche mattone che ha ceduto a metà, girato.
        for q in range(7):
            y0, x0 = ends[int(r.integers(2, len(ends) - 1))]
            block(m, (x0 - .015, y0 + .05, (z + inner) / 2 + r.uniform(-.05, .05)), (.20, .07, .10), "raw", rot(r.uniform(-8, 8), r.uniform(-24, 24), r.uniform(-4, 16)), .012, 40 + q + seed)
    # Il solaio spezzato fra i due piani, e quello di sopra: cemento, ferri storti, travi.
    for y, reach, seed, thick in ((MID - .02, .42, 11, .17), (BASE + .02, .58, 12, .20)):
        r = np.random.default_rng(seed)
        z = -D + .22
        while z < D - .24:
            wide = min(r.uniform(.22, .42), D - .22 - z)
            far = reach * r.uniform(.45, 1.1)
            block(m, (-W - far / 2 + .03, y + r.uniform(-.012, .012), z + wide / 2), (far + .06, thick, wide + .02), "cement", rot(z=r.uniform(-2, 5)), .03, seed * 9 + int(z * 50))
            for q in range(2):
                a = np.array([-W - far + .05, y + r.uniform(-.04, .04), z + wide * (.3 + .4 * q)])
                l = r.uniform(.15, .42)
                rod(m, curve([a, a + (-l * .5, r.uniform(-.02, .06), r.uniform(-.04, .04)), a + (-l, r.uniform(-.22, .12), r.uniform(-.12, .12))], 5), .011, 4, "rusty")
            z += wide
    for z in (-.55, .02, .56):
        far = {-.55: .30, .02: .52, .56: .20}[z]
        y = roof_y(-W, z) - .13
        block(m, (-W - far / 2 + .1, y, z), (far + .3, .13, .09), "wood", rot(z=2, y=rng.uniform(-4, 4)), .015, int(z * 10) + 50)


def party(m):
    """Il muro della stanza che non c'è più."""
    f = LEFT
    # La porta nel vuoto: chiusa, con la luce che passa sotto.
    rect(m, f, .52, MID + .16, 1.26, 4.62, -.09, "inner_door", box=(.52, MID + .16, 1.26, 4.62))
    rect(m, f, .54, MID + .165, 1.24, MID + .195, -.08, "seam")
    for u0, v0, u1, v1 in ((.44, MID + .1, .53, 4.70), (1.25, MID + .1, 1.34, 4.66), (.42, 4.60, 1.36, 4.71)):
        c = at(f, (u0 + u1) / 2, (v0 + v1) / 2, .012)
        block(m, c, (.05, v1 - v0, u1 - u0), "trim", rot(), .012, int(u0 * 100))
    block(m, at(f, 1.14, 3.82, -.045), (.07, .055, .055), "brass", rot(), .018)
    # Il battiscopa rimasto a pezzi, e un quadro storto.
    for u0, u1 in ((.02, .40), (1.40, 1.72)):
        block(m, at(f, (u0 + u1) / 2, MID + .17, .012), (.03, .12, u1 - u0), "trim", rot(x=1.5), .01, int(u0 * 99) + 3)
    t = rot(x=9)
    for du, dv, su, sv in ((0, .15, .30, .03), (0, -.15, .30, .03), (.14, 0, .03, .33), (-.14, 0, .03, .33)):
        block(m, at(f, 1.62, 4.12, .02) + t @ np.array([0, dv, du]), (.035, sv, su), "trim", t, .008)
    poly(m, [at(f, 1.62, 4.12, .012) + t @ np.array([0, y, z]) for z, y in ((-.13, -.14), (.13, -.14), (.13, .14), (-.13, .14))], (-1, 0, 0), "portrait")
    # Di sotto: il lavandino appeso alle piastrelle, coi tubi tagliati.
    sink = np.array([-W - .15, 1.42, -.28])
    rows = [[sink + (x * s, y, z * q) for x, z in ((.15, -.21), (-.12, -.17), (-.15, 0), (-.12, .17), (.15, .21))] for y, s, q in ((-.17, .55, .45), (-.05, .95, .9), (.03, 1.05, 1.05), (.035, .86, .84), (-.03, .7, .7))]
    m.sheet("china", np.array(rows), ONE, paint="china", hard=True, flip=True)
    rod(m, curve([sink + (.02, -.12, 0), sink + (.02, -.34, 0), sink + (-.05, -.45, .02), sink + (.0, -.52, .02)], 7), .026, 6, "rusty")
    rod(m, curve([(-W - .02, 1.66, -.30), (-W - .13, 1.68, -.30), (-W - .15, 1.60, -.30)], 5), .016, 5, "brass")
    rod(m, curve([(-W - .045, 2.80, .42), (-W - .05, 1.9, .43), (-W - .05, 1.2, .43), (-W - .06, .7, .42), (-W - .22, .52, .40)], 7), .034, 6, "rusty")
    rod(m, curve([(-W - .045, 2.80, .53), (-W - .05, 2.2, .53), (-W - .07, 1.9, .55), (-W - .28, 1.78, .62)], 7), .026, 6, "teal")


def door(m):
    u0, v0, u1, v1 = DOOR_AT
    f = FRONT
    c = lambda u, v, d: at(f, u, v, d)
    mid = (u0 + u1) / 2
    # Il telaio di ferro, e l'anta coi suoi riquadri battuti.
    for a, b in (((u0 + .035, (v0 + v1) / 2), (.07, v1 - v0)), ((u1 - .035, (v0 + v1) / 2), (.07, v1 - v0)), ((mid, v1 - .035), (u1 - u0, .07))):
        block(m, c(*a, -.075), (b[0], b[1], .13), "iron", rot(), .014, int(a[0] * 77))
    rect(m, f, u0 - .01, v0 - .02, u1 + .01, v1 + .01, -.165, "dark")
    a0, a1, b0, b1 = u0 + .045, u1 - .045, v0 - .01, v1 - .05
    whole = (a0, b0, a1, b1)
    panels = [(a0 + .09, b0 + .12, a1 - .09, b0 + .74), (a0 + .09, b0 + .84, a1 - .09, b1 - .52), (a0 + .09, b1 - .42, a1 - .09, b1 - .10)]
    us, face, sunk = (a0, a0 + .09, a1 - .09, a1), -.115, -.142
    for p, q in ((0, 1), (2, 3)):
        rect(m, f, us[p], b0, us[q], b1, face, "door", box=whole)
    ys = [b0] + [y for p in panels for y in (p[1], p[3])] + [b1]
    for y0, y1 in zip(ys[::2], ys[1::2]):
        rect(m, f, us[1], y0, us[2], y1, face, "door", box=whole)
    for k, (x0, y0, x1, y1) in enumerate(panels):
        e = .028
        o = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        i = [(x0 + e, y0 + e), (x1 - e, y0 + e), (x1 - e, y1 - e), (x0 + e, y1 - e)]
        for j in range(4):
            poly(m, [c(*o[j], face), c(*o[(j + 1) % 4], face), c(*i[(j + 1) % 4], sunk), c(*i[j], sunk)], Z, "door", box=whole)
        poly(m, [c(*q, sunk) for q in i], Z, "slot" if k == 2 else "door", box=whole)
    # Lo spioncino a feritoia: tre sbarre e qualcosa di acceso dietro.
    x0, y0, x1, y1 = panels[2]
    for k in range(4):
        rod(m, [c(x0 + .09 + k * (x1 - x0 - .18) / 3, y0 + .02, face + .005), c(x0 + .09 + k * (x1 - x0 - .18) / 3, y1 - .02, face + .005)], .014, 4, "iron")
    # Cardini, maniglia a leva, catenaccio di fuori: da fuori.
    for y in (b0 + .28, b0 + 1.02, b1 - .24):
        rod(m, [c(a0 + .005, y - .08, face + .02), c(a0 + .005, y + .08, face + .02)], .026, 6, "iron")
        block(m, c(a0 + .10, y, face + .012), (.19, .055, .02), "iron", rot(), .008)
    block(m, c(a1 - .055, b0 + .98, face + .012), (.075, .24, .024), "iron", rot(), .012)
    rod(m, [c(a1 - .055, b0 + 1.02, face), c(a1 - .055, b0 + 1.02, face + .07)], .018, 6, "brass")
    rod(m, curve([c(a1 - .045, b0 + 1.02, face + .07), c(a1 - .13, b0 + 1.015, face + .075), c(a1 - .20, b0 + .985, face + .068)], 4), [.02, .018, .017, .013], 6, "brass")
    block(m, c(a1 - .10, b0 + 1.34, face + .022), (.30, .045, .035), "iron", rot(), .01)
    for du in (-.19, -.03):
        block(m, c(a1 + du, b0 + 1.34, face + .02), (.04, .095, .055), "iron", rot(), .012)
    # La soglia e i gradini: tre lastre di cemento, spezzate.
    block(m, (mid - W, .42, D + .09), (1.24, .17, .50), "step", rot(y=1), .035, 71)
    block(m, (mid - W - .10, .27, D + .33), (1.42, .18, .52), "step", rot(y=-3, z=1.2), .045, 72)
    block(m, (mid - W + .10, .12, D + .62), (1.30, .17, .50), "step", rot(y=4, z=-1.5, x=2), .05, 73)
    # La pensilina di lamiera, storta, su due mensole di ferro.
    tin(m, (mid - W - .74, 2.93, D + .01), (mid - W + .70, 2.90, D + .01), (mid - W + .74, 2.70, D + .64), (mid - W - .78, 2.62, D + .60), 9, amp=.018, bend=lambda s, t: -.05 * t * t * (s < .3) - .03 * np.sin(s * 3.1) * t)
    for du in (-.58, .56):
        a = np.array([mid - W + du, 2.86, D + .01])
        rod(m, [a + (0, -.03, 0), a + (0, -.17, .52)], .016, 4, "rusty")
        rod(m, [a + (0, -.42, 0), a + (0, -.16, .46)], .013, 4, "rusty")
    # La lampada in gabbia.
    lamp = np.array([mid - W + .02, 2.695, D + .15])
    block(m, lamp + (0, .035, -.07), (.13, .10, .16), "iron", rot(), .02)
    m.sheet("bulb", capped(lathe([(.0, .034), (-.035, .052), (-.10, .046), (-.135, .018)], 7) + lamp), ONE, True, paint="bulb", hard=True)
    for k in range(6):
        t = k * np.pi / 3
        e = np.array([np.sin(t), 0, np.cos(t)])
        rod(m, [lamp + e * .062, lamp + e * .078 + (0, -.075, 0), lamp + e * .05 + (0, -.155, 0), lamp + (0, -.17, 0)], .006, 3, "iron")
    rod(m, pipe_ring(lamp + (0, -.075, 0), .078, 8), .006, 3, "iron", cap=False)


def pipe_ring(c, r, n):
    t = np.arange(n + 1) * 2 * np.pi / n
    return np.stack([c[0] + np.sin(t) * r, np.full(n + 1, c[1]), c[2] + np.cos(t) * r], 1)


def frame(m, f, hole, across=1, down=1, paint="sash", skip=()):
    """Telaio e traverse di legno, coi resti di vetro lo si lascia aperto: dentro si vede davvero."""
    u0, v0, u1, v1 = hole
    turn = np.stack([f[1], Y, out_of(f)], 1)
    put = lambda u, v, w, h, d, t, s: block(m, at(f, u, v, d), (w, h, t), paint, turn, .008, s)
    e, cu, cv = .055, (u0 + u1) / 2, (v0 + v1) / 2
    put(u0 + e / 2, cv, e, v1 - v0, -.09, .07, 1)
    put(u1 - e / 2, cv, e, v1 - v0, -.09, .07, 2)
    put(cu, v0 + e / 2, u1 - u0, e, -.09, .075, 3)
    put(cu, v1 - e / 2, u1 - u0, e, -.09, .07, 4)
    for k in range(across):
        put(u0 + (u1 - u0) * (k + 1) / (across + 1), cv, .036, v1 - v0 - .08, -.09, .05, 5)
    for k in range(down):
        if k not in skip:
            put(cu, v0 + (v1 - v0) * (.60 if down == 1 else (k + 1) / (down + 1)), u1 - u0 - .08, .036, -.09, .05, 6)


def sill(m, f, hole, seed):
    u0, v0, u1, v1 = hole
    turn = np.stack([f[1], Y, out_of(f)], 1)
    block(m, at(f, (u0 + u1) / 2, v0 - .045, .045), (u1 - u0 + .20, .085, .26), "cement", turn @ rot(z=rng.uniform(-1, 1), x=3), .02, seed)
    # L'architrave di mattoni messi in piedi.
    n = int((u1 - u0 + .12) / .085)
    for k in range(n):
        u = u0 - .06 + (k + .5) * (u1 - u0 + .12) / n
        block(m, at(f, u, v1 + .085, .010 + .012 * ((k * 7) % 3)), (.074, .17, .05), "raw", turn @ rot(z=(k - n / 2) * 1.6), .010, 200 + k + seed)


def windows(m):
    f = FRONT
    frame(m, f, LIT)
    sill(m, f, LIT, 21)
    frame(m, RIGHT, SIDE)
    sill(m, RIGHT, SIDE, 22)
    sill(m, f, BLIND, 23)
    # La stanza accesa: quattro muri veri, con la carta uguale a quella di fuori.
    x0, x1, z0, z1, y0, y1 = -.12, W - .17, -.55, D - .17, 2.95, 4.78
    room = np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2])
    c = lambda i, j, k: ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k])
    rect(m, RIGHT, SIDE[0], SIDE[1], SIDE[2], SIDE[3], -.160, "room")
    for q in ([c(1, 0, 0), c(1, 0, 1), c(1, 1, 1), c(1, 1, 0)], [c(0, 0, 0), c(1, 0, 0), c(1, 1, 0), c(0, 1, 0)], [c(0, 0, 0), c(0, 0, 1), c(0, 1, 1), c(0, 1, 0)], [c(0, 1, 0), c(1, 1, 0), c(1, 1, 1), c(0, 1, 1)], [c(0, 0, 0), c(1, 0, 0), c(1, 0, 1), c(0, 0, 1)]):
        poly(m, q, room - np.mean(q, axis=0), "room")
    # Il muro attorno alle finestre, visto da dentro.
    for g, hole, wide in ((FRONT, LIT, None),):
        a0, a1 = (x0 + W, x1 + W) if g is FRONT else (D - z1, D - z0)
        u0, v0, u1, v1 = hole
        for p in ((a0, y0, u0, y1), (u1, y0, a1, y1), (u0, y0, u1, v0), (u0, v1, u1, y1)):
            if p[2] - p[0] > .01 and p[3] - p[1] > .01:
                pts = [at(g, p[0], p[1], -.172), at(g, p[2], p[1], -.172), at(g, p[2], p[3], -.172), at(g, p[0], p[3], -.172)]
                poly(m, pts, -out_of(g), "room")
    # Una lampadina nuda che pende, e la tenda strappata.
    rod(m, [(.42, y1, .15), (.43, 4.47, .15)], .006, 3, "iron")
    m.sheet("bulb", capped(lathe([(.05, .018), (.02, .036), (-.03, .036), (-.05, .012)], 6) + (.43, 4.42, .15)), ONE, True, paint="bulb", hard=True)
    u0, v0, u1, v1 = LIT
    rag = [[at(f, u0 + .03 + s * (.30 - .06 * t), v1 - .04 - t * (.86 - .30 * abs(np.sin(s * 5.0))), -.14 - .022 * (k % 2)) for k, s in enumerate(np.linspace(0, 1, 7))] for t in np.linspace(0, 1, 4)]
    drape(m, rag, "curtain")
    # La finestra cieca: assi inchiodate, ognuna per conto suo, e il buio dietro.
    rect(m, f, BLIND[0], BLIND[1], BLIND[2], BLIND[3], -.165, "dark")
    for k, (v, turn, w) in enumerate(((3.67, 3, .74), (3.87, -5, .70), (4.06, 2, .78), (4.24, 11, .66), (4.41, -2, .72))):
        block(m, at(f, .55 + .02 * (k % 2), v, .022 + .016 * (k % 2)), (w, .125, .028), "wood", rot(z=turn), .007, 300 + k)
    # La persiana scardinata, che pende da un cardine solo.
    t = rot(z=-13, y=-16)
    hang = at(f, u1 + .05, v1 - .02, .05)
    p = lambda x, y, z=0: hang + t @ np.array([x, y, z])
    for a, b, w in (((.03, 0), (.03, -1.0), .05), ((.33, 0), (.33, -1.0), .05), ((0, -.025), (.36, -.025), .05), ((0, -.98), (.36, -.98), .05), ((0, -.5), (.36, -.5), .05)):
        mid, size = (np.array(a) + b) / 2, np.abs(np.array(b) - a) + w
        block(m, p(mid[0], mid[1]), (min(size[0], .39), size[1], .035), "shutter", t, .007, int(mid[1] * 50) + 90)
    for k in range(15):
        y = -.085 - k * .0605
        if k in (4, 7, 11, 12):
            continue
        block(m, p(.18, y), (.25, .012, .05), "shutter", t @ rot(x=38 + (17 if k == 5 else 0), z=9 if k == 5 else 0), .003)
    # In basso a destra: la grata, e dietro una luce verde.
    g = RIGHT
    rect(m, g, *GRATE, -.115, "sick")
    for k in range(5):
        u = GRATE[0] + .06 + k * (GRATE[2] - GRATE[0] - .12) / 4
        rod(m, [at(g, u, GRATE[1], -.03), at(g, u + (.03 if k == 3 else 0), (GRATE[1] + GRATE[3]) / 2, .03 if k == 3 else -.03), at(g, u, GRATE[3], -.03)], .014, 4, "rusty")
    sill(m, g, GRATE, 24)


def band(m):
    """Il marcapiano fra i due piani, a pezzi; e i cantonali di pietra agli angoli."""
    y = MID + .05
    for k, (a, b) in enumerate(((-1.16, -.58), (-.56, .02), (.05, .60), (.62, 1.17))):
        block(m, ((a + b) / 2, y - .012 * (k == 1), D + .015), (b - a, .16, .16), "cement", rot(z=(-1.4, 1.0, 0, .6)[k]), .028, 400 + k)
    for k, (a, b) in enumerate(((1.06, .42), (.40, -.30), (-.32, -1.06))):
        block(m, (W + .015, y, (a + b) / 2), (.16, .16, abs(b - a)), "cement", rot(x=(.5, -1, .4)[k]), .028, 410 + k)
    for k, (a, b) in enumerate(((-1.12, -.34), (-.32, .40), (.42, 1.14))):
        block(m, ((a + b) / 2, y, -D - .015), (b - a, .16, .16), "cement", rot(z=(.6, -1, .4)[k]), .028, 415 + k)
    for k in range(9):
        y = BASE + .17 + k * .295
        wide = .30 if k % 2 else .20
        if k in (3, 6):
            continue
        block(m, (W - wide / 2 + .022, y, D - (.50 - wide) / 2 + .022), (wide, .27, .50 - wide), "cement", rot(y=rng.uniform(-1.5, 1.5)), .024, 420 + k)


def roof(m):
    r = lambda x, z, up=.0: (x, roof_y(x, z) + up, z)
    # I travetti che sporgono, poi tre lastre sovrapposte: una si è alzata col vento.
    for k, x in enumerate((-.92, -.36, .24, .86)):
        a, b = np.array(r(x, 1.36, .035)), np.array(r(x, -1.30, .035))
        block(m, (a + b) / 2, (.085, .10, 2.66), "wood", rot(x=-np.degrees(np.arctan(.17)), y=(1.5, -1, 0, 1)[k]), .014, 500 + k)
    tin(m, r(-1.42, -1.38, .13), r(-.30, -1.40, .12), r(-.26, 1.40, .12), r(-1.36, 1.30, .11), 7, rows=5, bend=lambda s, t: .20 * smooth(.62, 1, t) * smooth(.5, 0, s) - .02 * np.sin(t * 6))
    tin(m, r(-.44, -1.36, .165), r(.66, -1.42, .16), r(.62, 1.44, .165), r(-.42, 1.42, .165), 7, rows=5, bend=lambda s, t: -.025 * np.sin(t * 5 + s))
    tin(m, r(.50, -1.42, .20), r(1.44, -1.34, .19), r(1.46, 1.26, .20), r(.54, 1.36, .20), 6, paint="tin_red", rows=5, bend=lambda s, t: -.12 * smooth(.6, 1, s) * smooth(.4, 1, t))
    # Quello che la tiene giù: una gomma, tre mattoni, un sasso.
    ring = [[(.17 + .068 * np.cos(q)) * np.sin(t) for q in ()] for t in ()]
    tire = np.array([[((.165 + .070 * np.cos(q) * (1.0 if np.cos(q) < .9 else 1.05)) * np.sin(t), .055 * np.sin(q), (.165 + .070 * np.cos(q)) * np.cos(t)) for q in np.arange(6) * np.pi / 3] for t in np.arange(13) * np.pi / 6])
    m.sheet("rubber", tire @ rot(x=10, z=3).T + r(-.05, .72, .25), ONE, True, paint="rubber", hard=True)
    for k, (x, z, t) in enumerate(((.92, .86, 20), (1.05, .62, 70), (-.86, .10, -30))):
        block(m, r(x, z, .265 if x > 0 else .19), (.21, .085, .105), "raw", rot(y=t, x=9), .012, 520 + k)
    # Il bidone dell'acqua sulle sue gambe, verde petrolio come la sciarpa di chi ci abita.
    o = np.array(r(.52, -.42, .0))
    for sx in (-1, 1):
        for sz in (-1, 1):
            rod(m, [o + (sx * .34, .10, sz * .34), o + (sx * .26, .66, sz * .26)], .024, 4, "rusty")
    for s in (-1, 1):
        rod(m, [o + (-.33, .18, s * .33), o + (.27, .60, s * .27)], .012, 4, "rusty")
        rod(m, [o + (s * .33, .18, -.33), o + (s * .27, .60, .27)], .012, 4, "rusty")
    block(m, o + (0, .67, 0), (.72, .045, .72), "wood", rot(y=2), .01, 530)
    can = lathe([(1.36, .02), (1.33, .20), (1.24, .335), (1.215, .345), (1.0, .335), (.985, .352), (.955, .352), (.94, .335), (.74, .33), (.70, .315)], 12, lambda p, k: p * ((.86, 1, .92) if k in (3, 4) and .9 < p[1] < 1.2 else (1, 1, 1)))
    m.sheet("teal", capped(can) @ rot(z=2.5).T + o, ONE, True, paint="teal", hard=True)
    rod(m, curve([o + (.0, .78, .33), o + (.0, .78, .44), o + (.02, .45, .50), o + (.05, .16, .56)], 7), .022, 6, "rusty")
    # Il comignolo di mattoni, con tubo e cappello.
    q = np.array(r(-.62, -.62, 0))
    for k in range(5):
        block(m, q + (0, .16 + k * .155, 0), (.42 + .02 * (k % 2), .15, .38 + .02 * (k % 2)), "raw", rot(y=(k * 37 % 7) - 3), .02, 540 + k)
    block(m, q + (0, .95, 0), (.52, .07, .48), "cement", rot(y=3, z=2), .018, 550)
    rod(m, [q + (0, .9, 0), q + (.02, 1.42, 0)], .085, 8, "rusty")
    m.sheet("rusty", capped(lathe([(1.60, .015), (1.50, .19), (1.485, .19)], 8)) @ rot(z=-8).T + q + (-.20, .0, 0), ONE, True, paint="rusty", hard=True)
    for k in range(3):
        e = np.array([np.sin(k * 2.1), 0, np.cos(k * 2.1)]) * .08
        rod(m, [q + e + (.02, 1.40, 0), q + e * 1.3 + (.03, 1.51, 0)], .008, 3, "iron")
    # L'antenna, con un pezzo di sciarpa ocra annodato.
    a = np.array([-1.0, 4.5, .80])
    top = a + (-.10, 2.75, .02)
    rod(m, curve([a, a + (.0, 1.0, 0), a + (-.02, 1.9, 0), top], 6), [.024, .024, .022, .02, .017, .012], 5, "iron")
    for k in range(6):
        c = a + (-.03 - .012 * k, 1.75 + k * .17, .0)
        l = .46 - k * .045
        s = rot(y=18, z=(-3, 2, 14, -2, 3, 1)[k]) @ X * l
        rod(m, [c - s, c + s], .009, 4, "iron")
    knot = a + (-.02, 1.45, .0)
    block(m, knot, (.085, .10, .085), "ocra", rot(y=20, z=15), .025, 560)
    for k, (reach, drop) in enumerate(((.95, .30), (.62, .42))):
        way = curve([knot, knot + (-.26, .03 - .1 * k, .10), knot + (-.55, -.10 - .1 * k, .06 + .1 * k), knot + (-reach, -drop, .16)], 8)
        rib = [[p + (.05 * s * (j == 7), .070 * (1 - .15 * j / 7) * s + .02 * np.sin(j * 1.7 + s), .035 * s * np.sin(j * 1.3)) for j, p in enumerate(way)] for s in (1, -1)]
        drape(m, rib, "ocra")
    # La parabola, che guarda da un'altra parte.
    c = np.array([W + .30, 4.70, -.62])
    dish = np.array(lathe([(.0, .001), (.012, .10), (.05, .21), (.11, .30)], 10)) @ rot(x=58, z=-38, y=40).T + c
    m.sheet("dish", dish, ONE, True, paint="dish", hard=True, settled=True)
    m.sheet("dish_back", dish + rot(x=58, z=-38, y=40) @ (0, -.012, 0), ONE, True, paint="dish", hard=True, settled=True, flip=True)
    rod(m, [c, (W, 4.45, -.62)], .022, 5, "iron")
    n = rot(x=58, z=-38, y=40) @ Y
    rod(m, [c - n * .0 + n * .11 + rot(y=0) @ np.array([0, -.28, 0]) * .6, c + n * .34], .009, 4, "iron")
    block(m, c + n * .35, (.06, .06, .09), "iron", rot(x=58), .014)


def clutter(m):
    """Tubi, fili, contatore, condizionatore, i fogli attaccati attorno alla porta."""
    # La grondaia: scende a gomiti, e in basso è staccata.
    rod(m, curve([(W - .16, 4.92, D + .22), (W - .17, 4.72, D + .10), (W - .17, 4.55, D + .065), (W - .165, 3.6, D + .06), (W - .16, 3.28, D + .10), (W - .15, 3.05, D + .15), (W - .15, 2.75, D + .10), (W - .15, 1.7, D + .06), (W - .13, .95, D + .09), (W - .10, .62, D + .24)], 19), .052, 7, "teal")
    for y in (4.3, 3.7, 2.45, 1.55):
        rod(m, pipe_ring(np.array([W - .168 if y > 3 else W - .15, y, D + .062]), .062, 7), .011, 3, "rusty", cap=False)
    # Il condizionatore, sulle sue mensole, che cola.
    c = np.array([W + .24, 2.62, .48])
    block(m, c, (.38, .46, .74), "machine", rot(x=-1.5), .022)
    n = np.array([W + .432, 2.62, .40])
    for k in range(5):
        block(m, (W + .435, 2.47 + k * .075, .755), (.012, .022, .13), "dark", rot(), .003)
    ring = lathe([(.012, .20), (.012, .17), (-.03, .16)], 10) @ rot(z=-90).T + n
    m.sheet("fan", capped(lathe([(-.03, .165), (-.04, .165)], 10)) @ rot(z=-90).T + n, ONE, True, paint="dark", hard=True)
    m.sheet("iron", ring, ONE, True, paint="iron", hard=True, settled=True)
    for k in range(5):
        t = k * 72 + 11
        d = rot(x=t)
        block(m, n + d @ np.array([-.012, .08, 0]), (.008, .15, .055), "iron", d @ rot(y=28), .003)
    for k in range(7):
        rod(m, [n + (.022, -.15 + k * .05, -np.sqrt(max(.0, .186 ** 2 - (-.15 + k * .05) ** 2))), n + (.022, -.15 + k * .05, np.sqrt(max(.0, .186 ** 2 - (-.15 + k * .05) ** 2)))], .006, 3, "iron")
    for z in (.22, .74):
        rod(m, [(W, 2.36, z), (W + .42, 2.37, z)], .018, 4, "rusty")
        rod(m, [(W, 2.05, z), (W + .36, 2.35, z)], .014, 4, "rusty")
    # Il contatore, lo sportello aperto, e i fili che ne escono.
    q = np.array([.72, 1.62, D + .07])
    block(m, q, (.34, .50, .13), "machine", rot(z=1.5), .014)
    poly(m, [q + (-.13, -.20, .067), q + (.13, -.20, .067), q + (.13, .20, .067), q + (-.13, .20, .067)], Z, "dark")
    for k in range(3):
        block(m, q + (-.07 + .07 * k, .08, .072), (.045, .085, .03), "china" if k != 1 else "rusty", rot(), .007)
    block(m, q + (-.20, .0, .17), (.02, .47, .27), "machine", rot(y=20, z=2), .006)
    for k in range(4):
        x = -.08 + k * .055
        s = [q + (x, .24, .02), q + (x + .02 * k, .62 + .1 * k, -.02), (.45 - .16 * k, 2.98 - .02 * k, D + .10), (.02 - .3 * k, 3.16 + .02 * k, D + .05)]
        rod(m, curve(s, 8), .010, 4, "cable")
    rod(m, curve([q + (-.05, -.1, .07), q + (-.10, -.34, .12), q + (.03, -.52, .05), q + (.06, -.80, .02), q + (.02, -1.15, .05)], 9), .012, 4, "cable")
    # Gli isolatori da cui partono i cavi lunghi.
    for x, y, z in ((-1.02, 4.86, D + .10), (W + .10, 4.86, .30), (W + .10, 4.72, .52)):
        rod(m, [(np.sign(x) * W, y - .06, z if x > 0 else D), (x, y - .06, z)], .014, 4, "iron")
        m.sheet("china", capped(lathe([(.07, .018), (.05, .034), (.02, .024), (.0, .042), (-.03, .042), (-.05, .02)], 7)) + (x, y, z), ONE, True, paint="china", hard=True)
    # I fogli: creature disegnate, qualcuna strappata via.
    for k, (x, y, t, w) in enumerate(((-.94, 1.96, 4, .24), (-.90, 1.60, -7, .22), (-.97, 1.27, 10, .20), (.40, 2.24, -4, .22), (.42, 1.93, 6, .20), (-.86, 2.36, -3, .21))):
        r = rot(z=t)
        g = [[np.array([x, y, D + .012]) + r @ np.array([w * (s - .5), w * 1.34 * (.5 - v), .05 * (v ** 3) * (1 if k % 2 else .4) + .02 * (s > .9) * v]) for s in (0, .5, 1)] for v in (0, .4, .75, 1)]
        m.sheet("notice", np.array(g), ONE, paint="notice", hard=True)
        m.parts[-1]["seed"] = k
    # La cassetta delle lettere, piena.
    b = np.array([.42, 1.40, D + .06])
    block(m, b, (.24, .30, .12), "door", rot(z=-3), .018, 620)
    for k in range(3):
        block(m, b + (-.03 + .035 * k, .17 + .01 * k, .01 * k), (.13, .14, .008), "sheet", rot(z=-16 + 15 * k, x=-6), .002)


def ground(m):
    """La base: la terra e le fondamenta venute via insieme, macerie, radici."""
    for k, (x, y, z, sx, sy, sz, t) in enumerate(((0, .14, 0, 2.62, .52, 2.44, 2), (-1.0, .06, .75, 1.2, .40, 1.0, 24), (.9, .05, .72, 1.3, .36, 1.1, -18), (.95, .05, -.75, 1.2, .40, 1.1, 30), (-.95, .06, -.7, 1.3, .42, 1.1, -25))):
        block(m, (x, y, z), (sx, sy, sz), "rubble", rot(y=t, z=(k * 5 % 4) - 2), .11, 700 + k)
    r = np.random.default_rng(12)
    for k in range(26):
        a = r.uniform(0, 2 * np.pi) if k > 12 else r.uniform(2.4, 4.4)
        d = r.uniform(1.35, 2.0)
        s = r.uniform(.08, .24)
        x, z = np.cos(a) * d * 1.1, np.sin(a) * d * .95
        if abs(x + .2) < .85 and z > 0:
            continue
        if k % 3:
            block(m, (x, .10, z), (s * 1.5, s * .8, s), "raw" if k % 2 else "cement", rot(r.uniform(-25, 25), r.uniform(0, 360), r.uniform(-25, 25)), .02, 720 + k)
        else:
            stone(m, splinter(np.array([s, s * .7, s]), 750 + k, 9), "rubble", lambda p, x=x, z=z: p + (x, .10, z))
    # Il rampicante: la conca che se la riprende, dal retro e dall'angolo destro.
    vines = [[(W + .22, .1, D - .1), (W + .06, .7, D - .22), (W + .05, 1.3, D - .55), (W + .05, 1.9, D - .75), (W + .05, 2.5, D - 1.15), (W + .10, 3.05, D - 1.3), (W + .05, 3.8, D - 1.25), (W + .06, 4.4, D - 1.5)],
             [(W + .2, .1, D - .3), (W + .05, .6, D - .75), (W + .05, 1.2, D - 1.2), (W + .05, 2.1, D - 1.45), (W + .08, 2.9, D - 1.75)],
             [(W - .02, .2, D + .2), (W - .28, .75, D + .05), (W - .22, 1.2, D + .04), (W - .02, 1.75, D + .05), (W - .06, 2.4, D + .05)],
             [(-W - .7, .1, -.5), (-W - .3, .5, -.7), (-W - .06, 1.0, -.6), (-W - .05, 1.7, -.72), (-W - .05, 2.3, -.55), (-W - .4, 2.95, -.6), (-W - .05, 3.5, -.72), (-W - .05, 4.2, -.62)]]
    for k, v in enumerate(vines):
        way = curve(v, 16)
        rod(m, way, np.linspace(.030, .009, 16), 5, "vine")
        side = np.array([1, 0, 0]) if k < 2 else np.array([0, 0, 1.]) if k == 2 else np.array([-1., 0, 0])
        for q in range(34):
            j = r.integers(1, 16)
            p = way[j] + r.uniform(-.17, .17, 3) * (1 - np.abs(side)) + side * r.uniform(.01, .07)
            s = r.uniform(.05, .10)
            d = rot(r.uniform(-30, 30), r.uniform(-30, 30), r.uniform(0, 360))
            e1 = np.cross(side, Y)
            leaf = [p + (e1 * a + Y * b + side * c) @ d.T * s for a, b, c in ((0, -.9, .0), (.62, .05, .25), (0, .9, -.05), (-.62, .05, .25))]
            poly(m, [leaf[0], leaf[1], leaf[2]], side + (0, .3, 0), "leaf")
            poly(m, [leaf[0], leaf[2], leaf[3]], side + (0, .3, 0), "leaf")


def bridge(m):
    """La passerella: assi storte, una spezzata, una che manca, pali veri e una corda."""
    r = np.random.default_rng(4)
    for k in range(15):
        z = 1.98 + k * .42
        if k == 9:
            continue
        w = 1.08 + r.uniform(-.10, .12)
        at_, turn = np.array([r.uniform(-.05, .05), .275 + r.uniform(-.012, .012), z]), rot(x=r.uniform(-3, 3), y=r.uniform(-4, 4), z=r.uniform(-1.5, 1.5))
        if k == 5:       # rotta: le due metà pendono
            block(m, at_ + (-.33, -.03, 0), (.50, .06, .36), "plank", rot(z=-13, y=3), .014, 900)
            block(m, at_ + (.36, -.02, .02), (.42, .06, .35), "plank", rot(z=9, y=-5), .014, 901)
            continue
        block(m, at_, (w, .06, .375), "plank", turn, .014, 900 + k)
    for x in (-.40, .40):
        block(m, (x, .19, 4.95), (.09, .11, 6.3), "plank", rot(z=2), .015, 930)
    tops = []
    for k, z in enumerate((2.35, 4.35, 6.25, 7.8)):
        for x in (-.60, .60):
            h = r.uniform(.62, .86)
            lean = np.array([r.uniform(-.07, .07), 0, r.uniform(-.06, .06)])
            way = np.array([(x, -.6, z), (x, .2, z), np.array([x, h, z]) + lean])
            m.sheet("plank", capped(pipe(way, [.068, .062, .055], 7, r.uniform(0, 40))), ONE, True, paint="plank", hard=True)
            tops.append(way[-1] - (0, .09, 0))
            rod(m, np.concatenate([pipe_ring(way[-1] - (0, .09 + .022 * q, 0), .066, 7) for q in (0, 1)]), .013, 4, "rope", cap=False)
    for side in (0, 1):
        for a, b in zip(tops[side::2], tops[side::2][1:]):
            if side and a[2] > 4:
                continue
            mid = (a + b) / 2 - (0, .24, 0)
            rod(m, curve([a, a * .72 + b * .28 - (0, .17, 0), mid, a * .28 + b * .72 - (0, .17, 0), b], 9), .014, 4, "rope")
    a = tops[3]
    rod(m, curve([a, a + (.05, -.3, .12), a + (.12, -.62, .30)], 6), .014, 4, "rope")


def build():
    m = Model([("root", None, (0, 0, 0))], DENSITY, ATLAS)
    m.reach = 4.4
    for part in (walls, torn, party, door, windows, band, roof, clutter, ground):
        part(m)
    m.still = len(m.parts)       # da qui in poi niente si storce
    bridge(m)
    m.finish()
    return m


# --- Il tessuto ------------------------------------------------------------------------------
def h2(a, b, s=0):
    """Un numero a caso fisso per ogni mattone."""
    x = (a.astype(np.int64) * 374761393 + b.astype(np.int64) * 668265263 + s * 1274126177) & 0xFFFFFFFF
    x = ((x ^ (x >> 13)) * 1103515245) & 0xFFFFFFFF
    return ((x ^ (x >> 16)) & 0xFFFF) / 65535.0


def lay(t):
    """Le due misure di un muro: quanto a destra e quanto in alto."""
    p, n = t["p"], np.abs(t["n"]).mean(axis=0)
    if n[1] > .7:
        return p[:, 0], p[:, 2]
    return (p[:, 0] if n[2] >= n[0] else p[:, 2]), p[:, 1]


def over(out, mask, new):
    return np.where(mask[:, None], new, out)


def drips(t, a, y, seed, frm, length):
    """Colature sotto una quota: strette, più fitte vicino a dove nascono."""
    s = noise(np.stack([a * 13, y * .8, a * 0 + seed], 1), seed)
    fall = np.clip(1 - (frm - y) / length, 0, 1) * (y < frm)
    return np.clip((s - .72 + fall * .42) * 3.4, 0, 1) * fall


def dirty(t, out, a, y, moss=.55):
    """Quello che il tempo fa a tutto: colature, nero in basso, muschio dove resta umido."""
    p = t["p"]
    low = np.clip((.95 - p[:, 1]) / .7, 0, 1)
    soot = np.clip(low * .55 + (noise(p * 2.1, 71) - .52) * .9, 0, .6)
    out = out * (1 - soot[:, None] * np.array([.75, .8, .85]))
    wet = noise(p * 3.1, 72) * .6 + noise(p * 17, 73) * .4
    green = MOSSY & ((wet > moss + .30 * np.clip(p[:, 1] - .35, 0, 1.2)) & (p[:, 1] < 1.7) | ((t["n"][:, 1] > .7) & (wet > moss - .03)))
    return over(out, green, shade(t, MOSS, .08 + t["lit"] * .62 + (noise(p * 41, 74) - .5) * .5))


def bricks(t, scale=BRICK, extra=0.0):
    a, y = lay(t)
    rows, wide, joint = .0765, .205, .0115
    r = np.floor(y / rows)
    a2 = a + (r % 2) * wide / 2 + (h2(r, r, 5) - .5) * .03
    b = np.floor(a2 / wide)
    fx, fy = a2 - b * wide, y - r * rows
    one, two = h2(r, b, 1), h2(r, b, 2)
    grain = noise(t["p"] * 33, 61)
    v = .22 + extra + t["lit"] * .40 + (one - .5) * .42 + (grain - .5) * .30 + (noise(t["p"] * 1.6, 62) - .5) * .34
    v = v + np.where(fy > rows - joint * 1.1, .15, 0) - np.where((fy < joint * 2) | (fx > wide - joint), .10, 0)
    out = np.where((two > .80)[:, None], shade(t, SOOT, v), shade(t, scale, v))
    # Un mattone ogni tanto manca di faccia: è un buco.
    gone = two < .035
    out = over(out, gone, shade(t, SOOT, .05 + .2 * (fy < joint * 2.4) + grain * .1))
    line = (fx < joint) | (fy < joint)
    return over(out, line, shade(t, MORTAR, .12 + t["lit"] * .45 + (grain - .5) * .6))


def plaster_on(t, out, a, y, bias, seed, scale=PLASTER, wide=1.0):
    """L'intonaco rimasto: dove si è staccato il suo bordo fa ombra sui mattoni."""
    p = t["p"]
    field = lambda dy, da: noise(np.stack([(a + da) * 1.55 * wide, (y + dy) * 1.25 * wide, a * 0 + seed], 1), seed) * .68 + noise(np.stack([(a + da) * 6.5, (y + dy) * 6.5, a * 0 + seed], 1), seed + 1) * .32
    on, above = field(0, 0) > bias, field(.022, -.016) > bias
    v = .30 + t["lit"] * .52 + (noise(p * 27, seed + 2) - .5) * .20 + (noise(p * 2.7, seed + 3) - .5) * .42
    crack = (np.abs(noise(np.stack([a * 2.2, y * 1.5, a * 0], 1), seed + 4) + (noise(p * 14, seed + 5) - .5) * .10 - .5) < .007) & (noise(p * 1.3, seed + 6) > .5)
    skin = shade(t, scale, v - crack * .34 + np.where(on & ~above, .16, 0))
    out = over(out, ~on & above, out * .42)
    return over(out, on, skin)


def paint_brick(t):
    a, y = lay(t)
    out = plaster_on(t, bricks(t), a, y, .60 + .10 * smooth(1.9, .7, y), 31, wide=.52)
    s = np.maximum(drips(t, a, y, 81, 3.0, 1.3), 0)[:, None]
    return dirty(t, out * (1 - s * np.array([.55, .62, .70])), a, y)


def paint_upper(t):
    a, y = lay(t)
    out = plaster_on(t, bricks(t, extra=-.03), a, y, .47, 35)
    s = np.maximum(drips(t, a, y, 82, 5.1, 1.0), drips(t, a, y, 83, 3.5, .5))[:, None]
    out = out * (1 - s * np.array([.50, .60, .70]))
    # Il legame, disegnato in ocra da qualcuno che non ci arrivava: due anelli, uno è colato.
    if abs(t["n"][:, 2].mean()) > .7 and t["p"][0, 2] > 0:
        pass
    return dirty(t, out, a, y, .66)


def paint_raw(t):
    a, y = lay(t)
    g = noise(t["p"] * 30, 63)
    one = noise(t["p"][:1] * 9 + 3, 64)[0]
    out = shade(t, BRICK, .30 + t["lit"] * .55 + (g - .5) * .5 + (one - .5) * .45)
    return over(out, noise(t["p"] * 5, 65) * .8 + g * .2 > .63, shade(t, MORTAR, .16 + t["lit"] * .55 + (g - .5) * .4))


def paint_tiles(t):
    a, y = lay(t)
    s, j = .152, .011
    c, r = np.floor(a / s), np.floor(y / s)
    fx, fy = a - c * s, y - r * s
    one = h2(r, c, 9)
    g = noise(t["p"] * 24, 66)
    v = .34 + t["lit"] * .50 + (one - .5) * .16 + (g - .5) * .12 + (noise(t["p"] * 2.0, 67) - .5) * .35 + np.where((fy > s - j * 1.2) | (fx < j * 2), .12, 0)
    out = shade(t, TILE, v)
    # Una fascia scura all'altezza degli occhi, e le crepe.
    out = over(out, (r == 13), shade(t, TEAL, .15 + t["lit"] * .6 + (g - .5) * .2))
    crack = (np.abs(noise(np.stack([a * 6, y * 6, a * 0], 1), 68) - .5) < .02) & (one > .55)
    out = over(out, crack | (fx < j) | (fy < j), shade(t, MORTAR, .10 + g * .3))
    lost = noise(np.stack([c * .73, r * .61, c * 0], 1), 69) * .75 + one * .25 > .635
    under = shade(t, CEMENT, .20 + t["lit"] * .5 + (g - .5) * .5 - .14 * ((fy > s - .02) | (fx < .02)))
    out = over(out, lost, under)
    w = np.maximum(drips(t, a, y, 84, 2.9, 1.8), drips(t, a, y, 85, 1.35, .8))[:, None]
    out = out * (1 - w * np.array([.35, .58, .78]))
    return dirty(t, out, a, y, .60)


def paint_paper(t):
    a, y = lay(t)
    g = noise(t["p"] * 26, 76)
    # Il disegno della carta: righe, e fra le righe una foglia che si ripete.
    s = .235
    u = (a / s) % 1 - .5
    w = ((y + np.floor(a / s) % 2 * s * .6) / (s * 1.2)) % 1 - .5
    leaf = (np.abs(u) < .27 * np.sqrt(np.clip(1 - (w / .40) ** 2, 0, 1)) * (.62 + .38 * np.cos(w * 25))) & (np.abs(u) > .035)
    stem = (np.abs(u - .06 * np.sin(w * 6.3)) < .03)
    line = np.abs(np.abs(u) - .47) < .028
    v = .40 + t["lit"] * .50 + (g - .5) * .16 + (noise(t["p"] * 1.8, 77) - .5) * .5
    out = shade(t, WALLPAPER, v)
    out = over(out, leaf | stem | line, shade(t, MOTIF, v * .92 + .06))
    # Il segno chiaro di un quadro che non c'è più, e le tacche di chi cresceva: sempre più alte.
    ghost = (np.abs(a - .70) < .115) & (np.abs(y - 3.62) < .16) & (t["n"][:, 0].mean() < -.7)
    out = over(out, ghost, out * 1.22 + 9)
    if t["n"][:, 0].mean() < -.7:
        for k in range(9):
            yy = 3.36 + .098 * k + .02 * (k % 3)
            long = .05 + .10 * (k == 8) + .02 * (k % 2)
            out = over(out, (np.abs(y - yy) < .0062) & (a > .375) & (a < .375 + long), np.array([26, 18, 14.]))
    # Strappata: sotto c'è l'intonaco, col bordo di carta arricciato.
    f = lambda d: noise(np.stack([a * 2.1, (y + d) * 1.3, a * 0 + 3], 1), 78) * .7 + noise(np.stack([a * 8, (y + d) * 8, a * 0], 1), 79) * .3 - .16 * np.clip((y - 4.3) / .7, 0, 1) - .10 * (np.abs(a) > .82)
    off, near = f(0) < .335, f(.024) < .335
    out = over(out, off, shade(t, PLASTER, .34 + t["lit"] * .45 + (g - .5) * .3 + (noise(t["p"] * 5, 80) - .5) * .4))
    out = over(out, ~off & near, shade(t, PAPER, .5 + t["lit"] * .5))
    out = over(out, off & ~near, out * .55)
    w = drips(t, a, y, 86, 5.0, 1.6)[:, None]
    return out * (1 - w * np.array([.40, .55, .72]))


def paint_cement(t, moss=.62):
    g, big = noise(t["p"] * 29, 91), noise(t["p"] * 4.2, 92)
    v = .22 + t["lit"] * .62 + (g - .5) * .32 + (big - .5) * .34
    out = shade(t, CEMENT, v)
    crack = (np.abs(noise(t["p"] * 2.6, 93) + (noise(t["p"] * 16, 97) - .5) * .12 - .5) < .008) & (noise(t["p"] * 1.7, 98) > .52)
    out = over(out, crack | (g > .84), shade(t, CEMENT, .08))
    a, y = lay(t)
    return dirty(t, out, a, y, moss)


def paint_rubble(t):
    g, big = noise(t["p"] * 25, 94), noise(t["p"] * 5, 95)
    out = shade(t, CEMENT, .10 + t["lit"] * .55 + (g - .5) * .4 + (big - .5) * .45)
    out = over(out, noise(t["p"] * 8, 96) > .66, shade(t, BRICK, .15 + t["lit"] * .5 + (g - .5) * .4))
    a, y = lay(t)
    return dirty(t, out, a, y, .47)


def rim(t, wide=.012):
    """Vicino al bordo della faccia: lo spigolo consumato."""
    return np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"]) < wide


def paint_wood(t):
    p = t["p"]
    long = t["w"] > t["h"]
    a, b = (t["v"] * t["h"], t["u"] * t["w"]) if long else (t["u"] * t["w"], t["v"] * t["h"])
    vein = noise(np.stack([a * 62, b * 4.5, p[:, 0] * 2 + p[:, 1] * 3], 1), 101)
    v = .16 + t["lit"] * .62 + (vein - .5) * .55 + (noise(p * 6, 102) - .5) * .3 + rim(t) * .12
    out = shade(t, WOOD, v)
    nail = (np.abs(b - .045) < .008) | (np.abs(b - (max(t["w"], t["h"]) - .045)) < .008)
    out = over(out, nail & (np.abs(a - min(t["w"], t["h"]) / 2) < .008) & (min(t["w"], t["h"]) > .06), IRON[4])
    return over(out, vein < .16, WOOD[0])


def painted(scale, base, wear, seed, under=RUST):
    """Legno o ferro verniciato: scrostato a chiazze e sugli spigoli, col bordo della vernice."""
    def go(t):
        p = t["p"]
        f = noise(p * 3.7, seed) * .78 + noise(p * 15, seed + 1) * .22
        bare = f + rim(t, .011) * .13 > wear
        lip = (f + rim(t, .011) * .13 > wear - .035) & ~bare
        g = noise(p * 38, seed + 2)
        out = shade(t, scale, base + t["lit"] * .60 + (g - .5) * .16 + (noise(p * 2.4, seed + 3) - .5) * .30 + lip * .14)
        return over(out, bare, shade(t, under, .14 + t["lit"] * .55 + (g - .5) * .5))
    return go


trim = painted(PLASTER, .22, .62, 111, WOOD)
sash = painted(TEAL, .06, .60, 115, WOOD)
teal = painted(TEAL, .04, .56, 131)
machine = painted(PLASTER, .14, .62, 135)
tin_red = painted(BRICK, .22, .54, 139)
dish = painted(PAPER, .02, .66, 143)
rusty_core = painted(RUST, .20, .60, 147, IRON)


def paint_iron(t):
    g = noise(t["p"] * 31, 151)
    out = shade(t, IRON, .14 + t["lit"] * .66 + (g - .5) * .40 + rim(t, .008) * .22)
    return over(out, noise(t["p"] * 6, 152) * .8 + g * .2 > .60, shade(t, RUST, .16 + t["lit"] * .6))


def paint_tin(t):
    p = t["p"]
    g, big = noise(p * 28, 161), noise(p * (1.6, 1.6, 1.1), 162) * .65 + noise(p * 8, 163) * .35
    out = shade(t, TIN, .20 + t["lit"] * .60 + (g - .5) * .24 + (noise(p * 3, 164) - .5) * .3)
    out = over(out, big > .515, shade(t, RUST, .22 + t["lit"] * .55 + (g - .5) * .5))
    return over(out, big > .665, shade(t, RUST, .04 + g * .2))


def paint_door(t):
    a, y = t["p"][:, 0], t["p"][:, 1]
    p = t["p"]
    out = painted(DOOR, .30, .640, 121)(t)
    g = noise(p * 40, 125)
    if "box" in t["part"]:
        u0, v0, u1, v1 = t["part"]["box"]
        x, h = a + W - u0, y - v0
        # In basso la vernice è andata, e ci sono i graffi: all'altezza di una creatura.
        low = noise(p * 7.5, 126) * .6 + g * .25 + np.clip((.52 - h) / .52, 0, 1) * .40
        out = over(out, low > .72, shade(t, RUST, .18 + t["lit"] * .55 + (g - .5) * .5))
        for cx, cy, tilt, long in ((.42, .56, .16, .34), (.60, .43, .10, .28), (.24, .38, -.12, .25), (.52, .86, .22, .26)):
            for k in range(4):
                d = np.abs((x - cx - .034 * k) - tilt * (h - cy) - .010 * np.sin((h - cy) * 14 + k))
                hit = (d < .0058) & (np.abs(h - cy + .02 * k) < long / 2 * (1 - .12 * (k == 3)))
                out = over(out, (d < .013) & (np.abs(h - cy + .02 * k) < long / 2), out * .72)
                out = over(out, hit, IRON[3] + 14)
        # I due anelli del legame, a gesso, quasi andati.
        for s in (-1, 1):
            r = np.hypot(x - (u1 - u0) / 2 - s * .052, h - 1.27)
            chalk = (np.abs(r - .085) < .0085) & (noise(p * 30, 127) > .30)
            out = over(out, chalk, shade(t, PAPER, .55 + t["lit"] * .3))
        wear = np.hypot((x - (u1 - u0) + .13) / .9, h - .99) < .10 + .05 * noise(p * 12, 128)
        out = over(out, wear & (g > .42), IRON[4])
        s = drips(t, a, y, 87, v1 - .05, .9)[:, None]
        out = out * (1 - s * np.array([.40, .55, .65]))
    return out


def paint_inner_door(t):
    u0, v0, u1, v1 = t["part"]["box"]
    x, h = t["p"][:, 2] + D - u0, t["p"][:, 1] - v0
    out = painted(PAPER, -.08, .66, 171, WOOD)(t) * np.array([.72, .74, .64])
    w, tall = u1 - u0, v1 - v0
    for a0, b0, a1, b1 in ((.10, .12, w - .10, .60), (.10, .72, w - .10, tall - .10)):
        inside = (x > a0) & (x < a1) & (h > b0) & (h < b1)
        core = (x > a0 + .018) & (x < a1 - .018) & (h > b0 + .018) & (h < b1 - .018)
        out = over(out, inside & ~core, out * np.where(((h > b1 - .018) | (x < a0 + .018)), .45, 1.35)[:, None])
    return out


def paint_room(t):
    """La stanza accesa: la stessa carta, bruciata dalla lampadina."""
    p = t["p"]
    a, y = lay(t)
    far = np.linalg.norm(p - (.43, 4.42, .15), axis=1)
    v = np.clip(1.12 - far * .58, .12, 1)
    s = .235
    u = (a / s) % 1 - .5
    w = ((y + np.floor(a / s) % 2 * s * .6) / (s * 1.2)) % 1 - .5
    leaf = np.abs(u) < .27 * np.sqrt(np.clip(1 - (w / .40) ** 2, 0, 1)) * (.62 + .38 * np.cos(w * 25))
    scale = hexes("2a1005 5a2508 96470e cf7a1c f2ab38 ffd46a")
    v = v - .13 * (leaf & (np.abs(t["n"][:, 1]) < .5)) + (noise(p * 9, 181) - .5) * .12
    from model_core import ramp
    return ramp(scale, v, t["rows"], t["cols"])


def paint_curtain(t):
    from model_core import ramp
    p = t["p"]
    v = .30 + (noise(p * (34, 3, 9), 182) - .5) * .5 + .25 * (t["n"][:, 0] > 0) + (noise(p * 6, 183) - .5) * .3
    return ramp(hexes("1a0a06 3a180b 67300f 9a5518 c67f2a"), v, t["rows"], t["cols"])


def paint_sick(t):
    from model_core import ramp
    p = t["p"]
    v = .35 + .5 * np.clip((p[:, 1] - GRATE[1]) / .6, 0, 1) + (noise(p * 12, 184) - .5) * .4
    return ramp(hexes("0c1a08 1f3f10 41761a 77ac2c b3dc58"), v, t["rows"], t["cols"])


def paint_slot(t):
    out = np.tile(np.array([10., 8, 8]), (len(t["p"]), 1))
    x, y = t["u"], t["v"]
    return over(out, noise(t["p"] * 20, 185) > .74, np.array([26., 15, 8]))


def paint_notice(t):
    """Un foglio: una creatura disegnata a carbone, due righe, e niente nome."""
    x, y = t["u"], 1 - t["v"]        # y dal basso
    k = t["part"]["seed"]
    g = noise(t["p"] * 36, 191 + k)
    out = shade(t, PAPER, .20 + t["lit"] * .50 + (g - .5) * .22 + (noise(t["p"] * 7, 192) - .5) * .5) * np.array([.92, .86, .70])
    ink = np.array([22., 19, 17])
    cx, cy = .5, .60
    ears = [lambda: (np.abs(x - .34) + np.abs(y - .80) * .5 < .09) | (np.abs(x - .66) + np.abs(y - .80) * .5 < .09),
            lambda: (np.hypot((x - .30) / .07, (y - .84) / .13) < 1) | (np.hypot((x - .62) / .06, (y - .87) / .15) < 1),
            lambda: (np.abs((y - .78) - np.abs(x - .5) * .9) < .025) & (np.abs(x - .5) < .30) & (y < .95),
            lambda: np.hypot((x - .5) / .05, (y - .86) / .10) < 1][k % 4]()
    body = (np.hypot((x - cx) / (.25 + .05 * (k % 3)), (y - cy) / .19) < 1) | ears | (np.hypot((x - .5) / .30, (y - .44) / .09) < 1)
    out = over(out, body & (g > .16), ink)
    eyes = (np.hypot(x - .41, (y - .63) * 1.3) < .045) | (np.hypot(x - .59, (y - .63) * 1.3) < .045)
    out = over(out, eyes, PAPER[4] * .95)
    lines = ((np.abs(y - .24) < .022) & (x > .15) & (x < .85)) | ((np.abs(y - .14) < .018) & (x > .15) & (x < .62))
    out = over(out, lines & (g > .3), ink + 20)
    if k in (2, 4):      # strappato: resta mezzo foglio
        out = over(out, y < .34 + .10 * noise(t["p"] * 22, 193), shade(t, PAPER, .30 + t["lit"] * .3))
        out = over(out, (y > .34) & (x > .60 + .2 * noise(t["p"] * 15, 194)), shade(t, PAPER, .22 + t["lit"] * .3))
    return over(out, (np.hypot((x - .5) * .8, y - .955) < .022), IRON[4])


def paint_portrait(t):
    """Il ritratto appeso: una figura con la sciarpa, e il viso grattato via."""
    x, y = t["u"], t["v"]
    x = x if t["part"]["w"] < t["part"]["h"] else x
    g = noise(t["p"] * 40, 195)
    out = shade(t, MOTIF, .18 + (g - .5) * .3 + .3 * (1 - np.hypot(x - .5, y - .6)))
    out = over(out, (np.hypot((x - .5) / .34, (y - .08) / .34) < 1), shade(t, CLOTH, .42 + (g - .5) * .3))
    out = over(out, np.hypot((x - .5) / .15, (y - .60) / .19) < 1, shade(t, CLOTH, .22))
    out = over(out, np.hypot((x - .5) / .19, (y - .40) / .075) < 1, shade(t, OCRA, .55 + (g - .5) * .4))
    scratch = (np.abs(((x - .5) * 1.0 + (y - .62) * .7) % .15 - .075) < .026) & (np.hypot(x - .5, y - .62) < .20)
    return over(out, scratch, PAPER[3])


def flat(scale, base, seed, amount=.35, size=24):
    return lambda t: shade(t, scale, base + t["lit"] * .62 + (noise(t["p"] * size, seed) - .5) * amount + (noise(t["p"] * 5, seed + 1) - .5) * amount)


def paint_ocra(t):
    weave = ((t["rows"] + t["cols"]) % 2) * .10
    out = shade(t, OCRA, .24 + t["lit"] * .55 + weave + (noise(t["p"] * 8, 197) - .5) * .4)
    return out


solid = lambda *c: (lambda t: np.tile(np.array(c, float), (len(t["p"]), 1)))
PAINTERS = dict(brick=paint_brick, upper=paint_upper, raw=paint_raw, tiles=paint_tiles, paper=paint_paper, jamb=lambda t: plaster_on(t, bricks(t), *lay(t), .42, 39) * .85,
                cement=paint_cement, rubble=paint_rubble, wood=paint_wood, trim=trim, sash=sash, shutter=teal, teal=teal, machine=machine, iron=paint_iron, rusty=rusty_core,
                tin=paint_tin, tin_red=tin_red, step=lambda t: paint_cement(t, .74), door=paint_door, inner_door=paint_inner_door, slot=paint_slot, seam=solid(255, 176, 74), room=paint_room, curtain=paint_curtain,
                sick=paint_sick, bulb=solid(*BULB[0]), dark=solid(7, 7, 8), notice=paint_notice, portrait=paint_portrait, china=flat(TILE, .30, 201), brass=flat(MOTIF, .25, 203),
                rubber=flat(CLOTH, .08, 205), cable=flat(CLOTH, .0, 207), dish=dish, sheet=flat(PAPER, .30, 209), ocra=paint_ocra, plank=lambda t: dirty(t, paint_wood(t), *lay(t), .66), rope=flat(MOTIF, .16, 215), vine=flat(WOOD, .10, 211), leaf=flat(MOSS, .20, 213, .6, 9))
SHINES = {"room", "curtain", "sick", "bulb", "seam"}


def bent(p):
    """Il cedimento: il piano di sopra gira e scivola, i muri si gonfiano, la base sprofonda da un lato."""
    q = p.copy()
    up = np.clip((q[:, 1] - .3) / 5, 0, 1.4)
    t = np.radians(3.4) * smooth(.35, 1.0, up)
    x, z = q[:, 0].copy(), q[:, 2].copy()
    q[:, 0], q[:, 2] = np.cos(t) * x + np.sin(t) * z, -np.sin(t) * x + np.cos(t) * z
    swell = 1 + .035 * np.sin(np.clip(up, 0, 1) * np.pi * 1.9) - .025 * up
    q[:, 0] *= swell
    q[:, 2] *= swell
    q[:, 0] += .10 * up ** 1.6 + .018 * np.sin(q[:, 1] * 2.3 + z)
    q[:, 1] -= .055 * np.clip(-x, -1.5, 1.5) * np.clip(up * 3, 0, 1) + .03 * np.sin(x * 2.2) * np.clip(up * 3, 0, 1)
    lean = rot(z=-1.8, x=-.6)
    return q @ lean.T


def main():
    m = build()
    print("triangoli %d, tessuto alto %d su %d" % (len(m.tris), m.used, ATLAS), flush=True)
    dirs = 24 if "--quick" in sys.argv else 48
    from functools import partial
    import model_core
    old = model_core.Texels.occlusion
    model_core.Texels.occlusion = lambda self, d: old(self, d, 420, .03)
    img = paint_model(m, PAINTERS, (), dirs)
    for part in m.parts:
        if part["paint"] in SHINES:
            x, y = part["at"]
            w, h = part["px"]
            img[y - 1:y + h + 1, x - 1:x + w + 1, 3] = 128
    m.pos = np.where((m.part_of < m.still)[:, None], bent(m.pos), m.pos)
    m._normals()
    png = io.BytesIO()
    Image.fromarray(img).save(png, "PNG")
    os.makedirs(OUT, exist_ok=True)
    open(os.path.join(OUT, "cabina.png"), "wb").write(png.getvalue())
    write_glb(os.path.join(OUT, "cabina.glb"), m, png.getvalue(), {}, 30, "Cabina")
    if "--preview" in sys.argv:
        shots = [snapshot(m, img, {}, turn, 10, 760, 1000, 7.9, 3.5, glow=True) for turn in (28, -28, 180)]
        Image.fromarray(np.concatenate(shots, 1)).save(os.path.join(OUT, "anteprima.png"))


if __name__ == "__main__":
    main()
