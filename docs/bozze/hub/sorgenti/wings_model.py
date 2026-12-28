"""Le due ali dell'hub, ai lati del cortile: bozza (docs/bozze/hub/).

    python3 wings_model.py <radice del progetto> <cartella> <pezzo> [--quick] [--count]

A ovest la via delle botteghe (v), a est i bagni (b). Pezzi: vn, vw, vs, ve e bn, bw, bs, be = i
quattro muri (nord, ovest, sud, est); vf, bf = pavimento e cose; va, ba = quello che sta sopra.
Attrezzi, stanze e materiali sono quelli del cortile (yard_model.py). I muri si costruiscono
dritti nel piano z = 0 e poi vanno al loro posto. Le saracinesche chiuse sono botteghe che
possono aprire più avanti.
"""
import sys

import numpy as np

if __name__ == "__main__":
    sys.modules["wings_model"] = sys.modules["__main__"]
import yard_model as ym
from yard_model import *          # noqa

L, D, TALL = 12.0, 6.0, 2 * H
X0 = {"v": -16.8, "b": 4.8}
Z0, Z1 = -2.0, 4.0
AMBER = (1.0, .55, .18)

# Ogni muro: da dove parte, come è girato, quanto è lungo, e cosa c'è in ogni vano (in basso, in alto).
WALLS = {
    "vn": ((X0["v"], 0, Z0), 0, L, "cloth s relics soup s files", "W d w b W d", "paper tin brick tiles plaster paper", "brick plaster brick tiles brick plaster"),
    "vw": ((X0["v"], 0, Z1), 90, D, "s x s", "W b w", "brick plaster brick", "plaster brick plaster"),
    "vs": ((X0["v"] + L, 0, Z1), 180, L, "s w x s w s", "b W d w b W", "brick plaster tiles brick plaster brick", "plaster brick brick tiles brick plaster"),
    "ve": ((X0["v"] + L, 0, Z0), -90, D, ". x arch", "w W b", "plaster brick plaster", "brick plaster brick"),
    "bn": ((X0["b"], 0, Z0), 0, L, "stall stall x stall locker bath", "g g b g g k", "green " * 6, "green " * 6),
    "bw": ((X0["b"], 0, Z1), 90, D, "arch . .", "k g b", "green " * 3, "green " * 3),
    "bs": ((X0["b"] + L, 0, Z1), 180, L, "locker . stall stall . x", "g b g g k g", "green " * 6, "green " * 6),
    "be": ((X0["b"] + L, 0, Z0), -90, D, "x . x", ". . .", "green " * 3, "green " * 3),
}
POOL = (8.6, 14.4, -.35, 2.75)       # x0, x1, z0, z1
FAN = (X0["b"] + L, 3.25, 1.0)


def set_down(p, name):
    o, a, *_ = WALLS[name]
    return (np.asarray(p, float) + (R, 0, 0)) @ rot(y=a).T + o


def lean(w):
    """Le ali sono basse: si storcono appena."""
    q = np.array(w, float)
    y = np.clip(q[:, 1], 0, None)
    q[:, 0] += .030 * np.sin(y * 1.1 + w[:, 2]) + .012 * y * np.sin(w[:, 0] * .5)
    q[:, 2] += .030 * np.sin(y * .9 + w[:, 0] * .7) + .020 * y
    q[:, 1] += np.clip(y / 3, 0, 1) * (.05 * np.sin(w[:, 0] * .8) + .03 * np.sin(w[:, 2] * 1.3))
    return q


# --- Le luci ---------------------------------------------------------------------------------
LANTERNS = [(-15.2, 3.05, .3), (-13.0, 2.75, .9), (-10.8, 2.95, .2), (-8.6, 2.70, 1.0), (-6.4, 3.05, .4),
            (-14.4, 2.95, 2.7), (-11.8, 2.70, 3.1), (-9.4, 2.95, 2.6), (-6.9, 2.80, 3.0)]
BATH_LAMPS = [(7.0, 3.5, 1.2), (11.5, 3.7, 1.2), (15.2, 3.4, 1.6)]
TELLY = (-15.9, .0, 3.0)


def wing_lights(z):
    out = []
    for name, (o, a, long, low, high, *_) in WALLS.items():
        if name[0] != z:
            continue
        add = lambda u, y, d, c, e, far: out.append((set_down([[u - R, y, d]], name)[0], np.array(c), e, far))
        for f, row in enumerate((low.split(), high.split())):
            for b, code in enumerate(row):
                u, y = b * BAY + 1, f * H
                if code in ("w", "W"):
                    add(u, y + 1.45, .55, WARM, .85, 2.5)
                elif code == "g":
                    add(u, y + 1.45, .6, (.52, 1.0, .50), 1.3, 3.6)
                elif code in SHOPS:
                    add(u, y + 1.98, -.45, WARM if code != "files" else (1.0, .80, .42), 3.6, 3.9)
                    add(u, y + 1.7, .9, WARM, 1.3, 3.2)
                elif code in ("stall", "bath"):
                    add(u, y + 2.0, -.45, (.62, 1.0, .40), 1.7, 3.0)
                elif code == "arch":
                    add(u, y + 1.6, .3, (.80, 1.0, .40), 1.1, 3.0)
    if z == "v":
        out += [(np.array(p), np.array(AMBER), 1.75, 4.2) for p in LANTERNS]
        out.append((np.array(TELLY) + (.75, .8, -.35), np.array((.55, .95, .85)), 1.7, 3.2))
    else:
        out += [(np.array(p) - (0, .15, 0), np.array((.92, 1.0, .72)), 2.5, 5.6) for p in BATH_LAMPS]
        for x in (9.6, 11.5, 13.4):       # la vasca fa luce da sotto
            out.append((np.array([x, .10, 1.2]), np.array((.16, .90, .72)), 1.2, 3.2))
        out.append((np.array(FAN) - (1.2, 0, 0), np.array((1.0, .66, .28)), 3.4, 6.6))
    return out


def lit_by(z):
    lamps = wing_lights(z)

    def go(p, n, ao, rows, cols):
        total = np.zeros((len(p), 3))
        for at_, color, power, far in lamps:
            v = at_ - p
            d = np.linalg.norm(v, axis=1)
            near = d < far
            if near.any():
                w, m = v[near], d[near]
                fall = (1 - (m / far) ** 2) ** 2 / (1 + m * m * .55)
                lam = np.clip(np.einsum("ij,ij->i", n[near], w) / np.maximum(m, 1e-3) * .8 + .2, 0, 1)
                total[near] += color * (power * fall * lam)[:, None]
        total += np.array((.190, .150, .095) if z == "v" else (.095, .125, .110))
        total *= np.clip(ao * 1.25, .20, 1)[:, None]
        level = total.max(axis=1, keepdims=True) + 1e-6
        step = np.round(np.sqrt(level) * 9 + BAYER[rows % 4, cols % 4][:, None] * .95) / 9
        return total / level * step ** 2
    return go


# --- Le botteghe -----------------------------------------------------------------------------
def jar(m, o, s, paint, kind=0):
    """Un oggetto da scaffale: barattolo, bottiglia, vaso, campana."""
    shape = ([(.30, .05), (.27, .10), (.02, .11), (.0, .09)], [(.42, .03), (.28, .035), (.22, .08), (.0, .085)], [(.26, .10), (.20, .05), (.10, .13), (.0, .07)], [(.24, .02), (.20, .08), (.05, .10), (.0, .15)])[kind % 4]
    m.sheet(paint, capped(lathe(shape, 7)) * s + o, ONE, True, paint=paint, hard=True)


def lamp(m, o, s=1.0):
    rod(m, [o + (0, .5 * s, 0), o + (0, .08, 0)], .008, 3, "iron")
    m.sheet("iron", capped(lathe([(.10, .03), (.07, .10), (.0, .17), (-.01, .15)], 8)) * s + o, ONE, True, paint="iron", hard=True)
    m.sheet("bulb", capped(lathe([(.0, .05), (-.05, .055), (-.09, .02)], 7)) * s + o, ONE, True, paint="bulb", hard=True)


def shop(m, u, y, kind, seed):
    """Una bottega: una stanza bassa, il banco davanti, e chi ci lavora in mezzo."""
    (a, b, c, d), deep = opening(kind, u, y)
    r = np.random.default_rng(seed)
    P = face
    mid = P(u, (b + d) / 2, -deep / 2)
    skin = dict(cloth="paper", relics="plank", soup="tiles", files="plank", keys="plank")[kind]
    back = dict(files="drawers", keys="keys").get(kind, skin)
    poly(m, [P(a, b, -deep), P(c, b, -deep), P(c, d, -deep), P(a, d, -deep)], Z, back)
    for q in ([P(a, b, 0), P(a, b, -deep), P(a, d, -deep), P(a, d, 0)], [P(c, b, 0), P(c, b, -deep), P(c, d, -deep), P(c, d, 0)], [P(a, d, 0), P(c, d, 0), P(c, d, -deep), P(a, d, -deep)]):
        poly(m, q, mid - np.mean(q, axis=0), skin)
    poly(m, [P(a, b, 0), P(c, b, 0), P(c, b, -deep), P(a, b, -deep)], Y, "plank")
    jambs(m, (a, b, c, d), seed, "wood")
    # Il banco.
    top = y + .98
    for q in range(6):
        block(m, P(a + .15 + q * .30, y + .48, -.10), (.285, .92, .06), "wood", rot(z=r.uniform(-1.2, 1.2)), .010, seed + q)
    block(m, P(u, top, -.22), (1.86, .06, .50), "plank", rot(z=r.uniform(-.8, .8)), .014, seed + 9)
    lamp(m, P(u + (.45 if seed % 2 else -.45), y + 2.00, -.42))
    # L'insegna, inchiodata sopra: un disegno, mai parole.
    s = P(u, y + 2.40, .97 if kind == "keys" else .88)      # sul bordo del ballatoio, dove la vede chi gioca
    block(m, s, (1.10, .46, .05), "wood", rot(z=r.uniform(-3, 3)), .012, seed + 11)
    t = rot(z=0)
    poly(m, [s + t @ np.array(v) for v in ((-.50, -.19, .031), (.50, -.19, .031), (.50, .19, .031), (-.50, .19, .031))], Z, "sign", kind=kind)
    for q in (-.42, .42):
        rod(m, [s + (q, .22, 0), s + (q, .40, -.02)], .010, 3, "iron")
    if kind == "cloth":
        rod(m, [P(a, y + 2.02, -1.20), P(c, y + 2.02, -1.20)], .02, 5, "iron")
        for q, x in enumerate((-.66, -.30, .34, .70)):
            coat(m, P(u + x, y + 2.0, -1.20), (70, 84, 96, 78)[q], q)
        for q, (x, paint) in enumerate(((-.62, "ocra"), (-.45, "teal_door"), (-.53, "tin_red"), (.50, "bag"), (.68, "ocra"))):
            z = top + .09 + (.13 if q == 2 else 0)
            rod(m, [P(u + x, z, -.42), P(u + x + .02, z, -.02)], .068, 7, paint, cap=True)
        # Il manichino fuori, con la sciarpa.
        o = P(c + .28, y, .42)
        rod(m, [o, o + (0, .82, 0)], .022, 5, "iron")
        m.sheet("iron", capped(lathe([(.05, .02), (.0, .20)], 7)) + o, ONE, True, paint="iron", hard=True)
        m.sheet("toy", capped(lathe([(1.56, .05), (1.48, .055), (1.42, .15), (1.30, .185), (1.05, .145), (.92, .165), (.80, .13)], 9, lambda p, k: p * (1.12, 1, .72))) + o, ONE, True, paint="toy", hard=True)
        rod(m, [o + (np.sin(k * .9) * .10, 1.47 + .02 * np.cos(k * 1.8), np.cos(k * .9) * .09) for k in range(8)], .045, 5, "ocra")
        drape(m, [[o + (.05 + .05 * q, 1.45 - .16 * k, .11 + .02 * np.sin(k)) for q in (-1, 1)] for k in range(5)], "ocra")
    if kind in ("relics", "soup"):
        for q, h in enumerate((1.18, 1.62)):
            block(m, P(u, y + h, -1.34), (1.72, .035, .26), "plank", rot(z=(q - .5) * 1.6), .008, q)
            for j in range(7):
                x = -.72 + j * .24 + r.uniform(-.04, .04)
                if r.random() < .86:
                    paint = ("brass", "teal_door", "china", "rusty", "ocra", "iron", "toy")[int(r.integers(0, 7))] if kind == "relics" else ("china", "brass", "tin", "teal_door")[int(r.integers(0, 4))]
                    jar(m, P(u + x, y + h + .018, -1.34), r.uniform(.75, 1.05), paint, int(r.integers(0, 4)))
    if kind == "relics":
        o = P(u - .55, top + .03, -.20)       # l'orologio fermo, un corno, una gabbietta
        m.sheet("brass", capped(lathe([(.03, .19), (-.03, .20)], 12) @ rot(x=82).T) + o + (0, .22, 0), ONE, True, paint="clock", hard=True)
        rod(m, curve([P(u + .1, top + .05, -.10), P(u + .32, top + .08, -.12), P(u + .50, top + .26, -.16), P(u + .46, top + .42, -.18)], 7), [.075, .068, .055, .042, .030, .018, .004], 6, "china")
        for q in range(8):
            t = q * np.pi / 4
            k = P(u + .74 + np.cos(t) * .10, top + .03, -.24 + np.sin(t) * .10)
            rod(m, [k, k + (0, .22, 0), P(u + .74, top + .33, -.24)], .006, 3, "brass")
        for q, x in enumerate((-.72, -.18, .22, .58)):      # quello che pende
            h = y + 2.28 - .14 * (q % 3)
            rod(m, [P(u + x, y + 2.30, -.62), P(u + x, h - .10, -.62)], .006, 3, "rope")
            jar(m, P(u + x, h - .36, -.62), .9, ("brass", "ocra", "rusty", "china")[q], q + 1)
    if kind == "soup":
        o = P(u - .42, top + .03, -.24)
        m.sheet("iron", lathe([(.36, .24), (.34, .27), (.28, .255), (.06, .25), (.0, .19)], 10) + o, ONE, True, paint="iron", hard=True)
        m.sheet("soup", capped(lathe([(.305, .24), (.30, .235)], 10)) + o, ONE, True, paint="broth", hard=True)
        rod(m, [o + (.05, .30, .02), o + (.20, .62, .08)], .016, 4, "wood")
        for q in range(4):
            m.sheet("china", lathe([(.09, .10), (.02, .07), (.0, .04)], 8) + P(u + .12 + q % 2 * .02 + (q // 3) * .32, top + .03 + (q % 3) * .035, -.22), ONE, True, paint="china", hard=True)
        for q, x in enumerate((-.7, .05, .62)):       # gli sgabelli davanti
            o = P(u + x, y, .78 + .08 * (q % 2))
            m.sheet("plank", capped(lathe([(.58, .17), (.53, .17)], 9)) + o, ONE, True, paint="plank", hard=True)
            for k in range(4):
                t = k * np.pi / 2 + .6 + q
                rod(m, [o + (np.cos(t) * .11, .54, np.sin(t) * .11), o + (np.cos(t) * .19, .0, np.sin(t) * .19)], .018, 4, "iron")
        w = 11                                          # la tettoia di lamiera
        tin(m, P(a - .12, y + 2.34, .04), P(c + .12, y + 2.32, .04), P(c + .16, y + 2.16, .62), P(a - .10, y + 2.18, .64), w, amp=.022, rows=2, paint="tin_red")
    if kind == "files":
        for q in range(9):
            block(m, P(u - .60 + (q // 5) * .38 + r.uniform(-.02, .02), top + .045 + (q % 5) * .034, -.20), (.30, .030, .22), "sheet", rot(y=r.uniform(-14, 14)), .004, q)
        for q in range(7):
            note(m, a - .16 if q < 3 else (c + .16 if q < 5 else u - .3 + (q - 5) * .5), y + .75 + (q % 3) * .36 if q < 5 else y + .55, q % 6, r.uniform(-8, 8), .012 if q < 5 else -.055)
        o = P(u + .55, top + .03, -.22)
        block(m, o + (0, .10, 0), (.30, .16, .24), "teal_door", rot(y=-12), .02, 5)
    if kind == "keys":
        for q in range(9):      # le chiavi vere, grandi, appese davanti
            x = -.76 + q * .19
            h = y + 2.24
            l = .16 + .12 * ((q * 5) % 4) / 3
            k = P(u + x, h - l, -.16)
            rod(m, [P(u + x, h, -.16), k], .005, 3, "rope")
            ring_ = [k + (np.sin(t) * .034, -.034 - np.cos(t) * .034, 0) for t in np.linspace(0, 2 * np.pi, 7)]
            rod(m, ring_, .010, 4, "brass")
            rod(m, [k - (0, .068, 0), k - (0, .20, 0)], .010, 4, "brass")
            for g in (.16, .195):
                rod(m, [k - (0, g, 0), k + (.045, -g, 0)], .009, 3, "brass")
        jar(m, P(u + .45, top + .03, -.22), .75, "brass", 3)
        block(m, P(u - .45, top + .05, -.22), (.40, .05, .28), "tin_red", rot(y=8), .012, 3)
        block(m, P(u - .45, top + .08, -.22), (.36, .02, .25), "sheet", rot(y=8), .004, 4)


# --- I bagni ---------------------------------------------------------------------------------
def tub(m, o, turn):
    t = rot(y=turn)
    ring = [(np.sin(k * np.pi / 5) * .34, np.cos(k * np.pi / 5) * .66) for k in range(10)]
    rows = [[o + t @ np.array([x * s, v, z * q]) for x, z in ring] for v, s, q in ((.08, .72, .80), (.54, 1.0, 1.0), (.58, 1.10, 1.06), (.58, .92, .93), (.46, .86, .88))]
    m.sheet("china", np.array(rows), ONE, True, paint="china", hard=True)
    poly(m, [o + t @ np.array([x * .84, .49, z * .86]) for x, z in ring], Y, "black_water")
    for x in (-.22, .22):
        for z in (-.42, .42):
            rod(m, [o + t @ np.array([x, .16, z]), o + t @ np.array([x * 1.25, .0, z * 1.1])], [.045, .03], 5, "iron")


def stall(m, u, y, seed):
    a, b, c, d = u - .80, y + .0, u + .80, y + 2.30
    deep, P, r = .92, face, np.random.default_rng(seed)
    mid = P(u, (b + d) / 2, -deep / 2)
    for q in ([P(a, b, -deep), P(c, b, -deep), P(c, d, -deep), P(a, d, -deep)], [P(a, b, -.03), P(a, b, -deep), P(a, d, -deep), P(a, d, -.03)], [P(c, b, -.03), P(c, b, -deep), P(c, d, -deep), P(c, d, -.03)],
              [P(a, d, -.03), P(c, d, -.03), P(c, d, -deep), P(a, d, -deep)], [P(a, b, -.03), P(c, b, -.03), P(c, b, -deep), P(a, b, -deep)]):
        poly(m, q, mid - np.mean(q, axis=0), "greentile")
    rod(m, curve([P(u + .2, y + .9, -deep + .05), P(u + .2, y + 2.05, -deep + .05), P(u + .15, y + 2.12, -deep + .25), P(u + .05, y + 2.05, -deep + .40)], 9), .020, 5, "brass")
    m.sheet("brass", capped(lathe([(.05, .02), (.0, .09)], 7)) + P(u + .05, y + 1.98, -deep + .42), ONE, True, paint="brass", hard=True)
    block(m, P(u + .2, y + 1.05, -deep + .07), (.16, .05, .05), "brass", rot(), .01)
    rod(m, [P(a, y + 2.12, -.04), P(c, y + 2.12, -.04)], .016, 5, "iron")
    # La tenda, tirata a metà.
    w = r.uniform(.45, 1.05)
    s = a if seed % 2 else c - w
    n = 13
    rows = [[P(s + w * k / n, y + v, -.04 + (.05 + .02 * j) * (1 if k % 2 else -1)) for k in range(n + 1)] for j, v in enumerate((2.10, 1.4, .7, .10))]
    drape(m, rows, "bath_sheet")


def locker(m, u, y, seed):
    r = np.random.default_rng(seed)
    for q in range(4):
        x = u - .72 + q * .48
        block(m, face(x, y + .98, .20), (.465, 1.94, .40), "tin", rot(z=r.uniform(-.6, .6)), .012, seed + q)
        for h in (.52, 1.44):
            if q == seed % 4 and h > 1:
                quad(m, x - .19, y + h - .42, x + .19, y + h + .42, .406, "dark")
                door_leaf(m, face(x - .20, y + h - .43, .42), .40, .86, -112, "iron_door", seed)
                continue
            block(m, face(x, y + h, .41), (.42, .86, .03), "iron_door" if (q + int(h * 2)) % 3 else "tin_red", rot(z=r.uniform(-.8, .8)), .008, seed + q * 3)
            for k in range(3):
                quad(m, x - .11, y + h + .22 + k * .05, x + .11, y + h + .24 + k * .05, .428, "dark")
            block(m, face(x + .13, y + h - .05, .435), (.03, .10, .02), "iron", rot(), .004)


def fan_hole(m, y):
    """Il ventilatore: la luce arriva da dietro le pale."""
    o = np.array(face(3.0, FAN[1], 0))
    n = 16
    ring = lambda rad, d: np.array([o + (np.cos(t) * rad, np.sin(t) * rad, d) for t in np.arange(n) * 2 * np.pi / n])
    m.sheet("iron", np.array([ring(1.34, .02), ring(1.32, .14), ring(1.16, .14), ring(1.12, -.02)]), ONE, True, paint="iron", hard=True)
    m.sheet("glare", np.array([ring(.001, .010), ring(.55, .010), ring(1.14, .010)])[::-1], ONE, True, paint="glare", hard=True)
    for k in range(5):
        t = k * 2 * np.pi / 5 + .3
        e, f = np.array([np.cos(t), np.sin(t), 0]), np.array([-np.sin(t), np.cos(t), 0])
        p = [o + e * .10 + f * .06 + (0, 0, .06), o + e * .10 - f * .06 + (0, 0, .06), o + e * 1.05 - f * .10 + (0, 0, .09), o + e * 1.08 + f * .30 + (0, 0, .04), o + e * .5 + f * .26 + (0, 0, .04)]
        for i in range(1, 4):
            poly(m, [p[0], p[i], p[i + 1]], Z, "coal")
    m.sheet("iron", capped(lathe([(.10, .10), (.02, .16)], 8) @ rot(x=90).T) + o + (0, 0, .02), ONE, True, paint="iron", hard=True)
    for k in range(3):
        rod(m, [o + (-1.22, -.6 + k * .6, .15), o + (1.22, -.6 + k * .6, .15)], .018, 4, "rusty")


# --- I muri ----------------------------------------------------------------------------------
def build(name):
    ym.LOD = 0
    o, a, long, low, high, skin0, skin1 = WALLS[name]
    m = Model([("root", None, (0, 0, 0))], 70.0, 2560 if long > 6 else 2048)
    m.reach = 6
    r = np.random.default_rng(len(name) + ord(name[1]) + ord(name[0]))
    rooms, k = [low.split(), high.split()], 20 + list(WALLS).index(name)
    for f, (row, skins) in enumerate(zip(rooms, (skin0.split(), skin1.split()))):
        y0 = f * H
        for b, code in enumerate(row):
            u, seed = b * BAY + 1, k * 1000 + f * 100 + b * 17
            if code == "stall":
                h, d = (u - .80, y0, u + .80, y0 + 2.30), .03
            elif code == "arch":
                h, d = (u - .88, y0, u + .88, y0 + 2.42), .10
            else:
                h, d = opening(code, u, y0)
            cells(m, u - 1, u + 1, y0, y0 + H, [h] if h else [], [d], 1, .95, floor=f, skin=skins[b], wall=k)
            if code not in ("arch",) + SHOPS and code not in ("stall", "bath", "."):
                quad(m, u - 1, y0, u + 1, y0 + H, -.30, "dark", .05)
            if code in "wWgrbk":
                window(m, u, y0, code, seed)
            elif code in ("d", "x"):
                shut_door(m, u, y0, code, seed)
            elif code == "bath":
                sliced(m, u, y0, code, seed)
            elif code == "s":
                shutter(m, u, y0, seed)
            elif code in SHOPS:
                shop(m, u, y0, code, seed)
            elif code == "stall":
                stall(m, u, y0, seed)
            elif code == "locker":
                locker(m, u, y0, seed)
            elif code == "arch":
                broken(m, u, y0, seed)
            if name[0] == "v" and b and f == 0:       # i pilastri di ferro fra una bottega e l'altra
                block(m, face(b * BAY, H, .07), (.12, 2 * H, .14), "rusty", rot(z=r.uniform(-.3, .3)), .014, seed)
        if f:
            for b in range(len(row)):
                block(m, face(b * BAY + 1, y0, .03), (BAY - .02, .15, .16), "cement" if name[0] == "v" else "china", rot(z=np.sin(b * 7 + f) * .8), .02, f * 9 + b)
    if name == "vn":                                   # il ballatoio sopra le botteghe
        old, ym.R = ym.R, long / 2
        ym.HOLES[(k + k % 2, 1)] = (6.2, 7.9)
        keep, ym.WALK = ym.WALK, .80
        walkway(m, k + k % 2, 1)
        ym.R, ym.WALK = old, keep
    if name == "be":
        fan_hole(m, 0)
    # Tubi e neon.
    pipes = {"v": ("rusty", "iron", "teal"), "b": ("brass", "teal", "rusty")}[name[0]]
    for q, h in enumerate((5.05, 5.24, 2.62) if name[0] == "b" else (5.10, 5.28)):
        way = [face(x, h + .03 * np.sin(x * 1.7 + q), .12 + .03 * q) for x in np.arange(0, long + .1, 1.5)]
        rod(m, way, (.07, .05, .04)[q], 6, pipes[q])
        for x in np.arange(.8, long, 2.6):
            block(m, face(x, h, .10), (.05, .20, .24), "rusty", rot(), .008)
    if name[0] == "b":                                 # le valvole rosse, a ruota
        for x in np.arange(2.0, long, 4.0):
            c = face(x, 2.62, .26)
            rod(m, [c + (np.cos(t) * .12, np.sin(t) * .12, 0) for t in np.linspace(0, 2 * np.pi, 9)], .016, 4, "tin_red")
            for t in (0, np.pi / 2):
                rod(m, [c - (np.cos(t) * .12, np.sin(t) * .12, 0), c + (np.cos(t) * .12, np.sin(t) * .12, 0)], .010, 3, "tin_red")
    return m, lambda p: set_down(p, name)


# --- I pavimenti e le cose -------------------------------------------------------------------
def crate(m, x, z, y, s_, t):
    turn = rot(y=t)
    c = np.array([x, y + s_ / 2, z])
    block(m, c, (s_ * .94,) * 3, "wood", turn, .01, int(abs(x) * 50) + 500)
    for q in range(4):
        b = turn @ rot(y=90 * q)
        for sx in (-1, 1):
            block(m, c + b @ np.array([sx * s_ * .43, 0, s_ * .485]), (s_ * .13, s_, .035), "wood", b, .006, 9)
            block(m, c + b @ np.array([0, sx * s_ * .43, s_ * .485]), (s_, s_ * .13, .035), "wood", b, .006, 9)


def lantern(m, o, k):
    """Una lanterna di carta, macchiata."""
    m.sheet("lantern", capped(lathe([(.17, .06), (.13, .13), (.0, .175), (-.13, .14), (-.18, .07)], 8)) + o, ONE, True, paint="lantern", hard=True)
    for h in (.18, -.19):
        m.sheet("iron", capped(lathe([(h + .015, .07), (h - .015, .07)], 6)) + o, ONE, True, paint="iron", hard=True)
    rod(m, [o - (0, .20, 0), o - (.01, .36, 0)], .010, 3, "ocra")


def string(m, a, b, sag, paint="cable", thick=.012):
    a, b = np.array(a, float), np.array(b, float)
    s = np.linspace(0, 1, 9)[:, None]
    rod(m, a + (b - a) * s - Y * sag * 4 * s * (1 - s), thick, 4, paint, cap=False)


def street():
    m = Model([("root", None, (0, 0, 0))], 76.0, 2560)
    m.reach = 6
    r = np.random.default_rng(31)
    x0 = X0["v"]
    dip = lambda x, z: -.09 * np.exp(-((z - 1.9) / .9) ** 2) + .05 * (noise(np.array([[x * .9, 5, z * .9]]), 3)[0] - .5)
    xs, zs = np.linspace(x0 - .15, x0 + L + .15, 21), np.linspace(Z0 - .15, Z1 + .15, 11)
    for i in range(20):
        for j in range(10):
            poly(m, [(xs[i], dip(xs[i], zs[j]), zs[j]), (xs[i + 1], dip(xs[i + 1], zs[j]), zs[j]), (xs[i + 1], dip(xs[i + 1], zs[j + 1]), zs[j + 1]), (xs[i], dip(xs[i], zs[j + 1]), zs[j + 1])], Y, "floor")
    poly(m, [(x0 + L - .02, .005, 2.1), (x0 + L + 1.0, .005, 2.1), (x0 + L + 1.0, .005, 3.9), (x0 + L - .02, .005, 3.9)], Y, "floor")
    # Le lanterne, sui fili da un muro all'altro.
    for q, (x, y, z) in enumerate(LANTERNS):
        lantern(m, np.array([x, y, z]), q)
        rod(m, [(x, y + .18, z), (x + .01, y + .62, z)], .006, 3, "cable")
    for q, (x, y, z) in enumerate(LANTERNS):
        string(m, (x, y + .62, z), (x + .35 * np.sin(q), 5.0, Z0 + .1), .25)
        string(m, (x, y + .62, z), (x - .3 * np.cos(q), 5.1, Z1 - .1), .25)
    # La tavola lunga, con le panche: qui si mangia insieme.
    o = np.array([-10.9, 0, 2.35])
    for q in range(3):
        block(m, o + (0, .76, -.24 + q * .24), (3.0, .05, .225), "plank", rot(z=(q - 1) * .4), .012, q)
    for sx in (-1.25, 0, 1.25):
        block(m, o + (sx, .37, 0), (.09, .74, .52), "wood", rot(z=2), .012, 7)
    for sz in (-.72, .72):
        block(m, o + (0, .42, sz), (2.8, .05, .26), "plank", rot(z=.6 * sz), .012, 3)
        for sx in (-1.1, 1.1):
            block(m, o + (sx, .20, sz), (.07, .40, .22), "wood", rot(), .010, 8)
    for q, (x, z) in enumerate(((-1.2, -.1), (-.62, .16), (-.2, -.16), (.42, .12), (1.0, -.08), (1.28, .17))):
        m.sheet("china", lathe([(.09, .11), (.02, .075), (.0, .04)], 8) + o + (x, .79, z), ONE, True, paint="china", hard=True)
        if q % 2:
            jar(m, o + (x + .24, .79, z - .05), .62, ("teal_door", "brass", "rusty")[q // 2], q)
    lamp_ = o + (.1, .79, 0)
    m.sheet("lantern", capped(lathe([(.26, .05), (.22, .085), (.04, .085), (.0, .06)], 7)) + lamp_, ONE, True, paint="lantern", hard=True)
    # Casse, barili, sacchi, un carretto.
    for v in ((-13.0, -1.55, 0, .62, 8), (-13.55, -1.60, 0, .50, -20), (-13.1, -1.55, .62, .46, 30), (-7.75, -1.6, 0, .60, 14), (-7.15, -1.62, 0, .46, -9), (-5.4, .3, 0, .60, 5), (-5.35, .32, .6, .44, 28), (-8.1, 3.45, 0, .62, 12), (-8.75, 3.5, 0, .48, -16)):
        crate(m, *v)
    for q, (x, z, s_) in enumerate(((-12.35, -1.62, .34), (-5.55, -.45, .42), (-5.4, -1.1, .36), (-7.4, 3.5, .44), (-13.6, 3.55, .42), (-13.0, 3.6, .33))):
        bag = lathe([(1.15, .10), (.98, .14), (.92, .10), (.80, .42), (.45, .62), (.12, .58), (.0, .40)], 8, lambda p, k: p * (1 + .13 * np.sin(k * 2.1 + q), 1, 1 + .13 * np.cos(k * 1.7)))
        m.sheet("bag", capped(bag) * s_ + (x, 0, z), ONE, True, paint="bag", hard=True)
    for x, z in ((-16.3, -.4), (-16.25, .35)):
        can = lathe([(.86, .29), (.84, .31), (.58, .30), (.565, .32), (.54, .30), (.30, .30), (.285, .32), (.26, .30), (.02, .30)], 10)
        m.sheet("teal", capped(can) + (x, 0, z), ONE, True, paint="teal", hard=True)
    # I televisori: accesi, senza niente dentro.
    o = np.array(TELLY)
    for q, (x, y, z, s_, t) in enumerate(((0, .0, 0, .72, 118), (-.05, .0, -.82, .60, 98), (.05, .68, -.30, .62, 108), (.42, .0, .42, .52, 140), (0, 1.26, -.2, .46, 122))):
        turn = rot(y=t - 20, z=(-3, 2, 4, 0, -5)[q])
        c = o + (x, y + s_ * .47, z)
        block(m, c, (s_, s_ * .86, s_ * .8), "wood" if q % 2 else "machine", turn, .025, q)
        f = [c + turn @ np.array([sx * s_ * .36 - s_ * .06, sy * s_ * .32, s_ * .405]) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        poly(m, f, turn @ Z, "static", 1.0, seed=q)
        for k in range(2):
            block(m, c + turn @ np.array([s_ * .42, s_ * (.2 - k * .2), s_ * .40]), (s_ * .07, s_ * .07, .03), "brass", turn, .006)
    rod(m, [o + (0, 1.68, -.2), o + (-.22, 2.15, -.35)], .008, 3, "iron")
    rod(m, [o + (0, 1.68, -.2), o + (.20, 2.10, -.05)], .008, 3, "iron")
    papers(m, r, 34, x0 + .5, x0 + L - .4, -1.2, 3.7, dip)
    return m, lambda p: p


def papers(m, r, count, xa, xb, za, zb, dip, out=None):
    for q in range(count):
        x, z = r.uniform(xa, xb), r.uniform(za, zb)
        if out and out(x, z):
            continue
        t, w = rot(y=r.uniform(0, 360), x=r.uniform(-4, 4)), .105
        c = np.array([x, dip(x, z) + .014, z])
        g = [[c + t @ np.array([a * w, .03 * r.random() * (v == 1), (v - .5) * w * 2.7]) for a in (-1, 1)] for v in (0, .5, 1)]
        m.sheet("notice", np.array(g), ONE, paint="notice", hard=True)
        m.parts[-1]["seed"] = int(r.integers(0, 6))


def baths():
    m = Model([("root", None, (0, 0, 0))], 70.0, 2560)
    m.reach = 6
    r = np.random.default_rng(37)
    x0 = X0["b"]
    a, b, c, d = POOL
    xs = sorted({*np.linspace(x0, a, 5), *np.linspace(a, b, 7), *np.linspace(b, x0 + L, 4)})
    xs[0], xs[-1] = xs[0] - .15, xs[-1] + .15
    zs = sorted({*np.linspace(Z0 - .15, c, 3), *np.linspace(c, d, 5), *np.linspace(d, Z1 + .15, 3)})
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            if a <= xs[i] < b and c <= zs[j] < d:
                continue
            poly(m, [(xs[i], 0, zs[j]), (xs[i + 1], 0, zs[j]), (xs[i + 1], 0, zs[j + 1]), (xs[i], 0, zs[j + 1])], Y, "greentile")
    poly(m, [(x0 + .02, .005, 2.1), (x0 - 1.0, .005, 2.1), (x0 - 1.0, .005, 3.9), (x0 + .02, .005, 3.9)], Y, "floor")
    low = -.62
    mid = np.array([(a + b) / 2, 0, (c + d) / 2])
    for p, q in (((a, c), (b, c)), ((b, c), (b, d)), ((b, d), (a, d)), ((a, d), (a, c))):
        pts = [(p[0], 0, p[1]), (q[0], 0, q[1]), (q[0], low, q[1]), (p[0], low, p[1])]
        poly(m, pts, mid - np.mean(pts, axis=0), "greentile")
    poly(m, [(a, low, c), (b, low, c), (b, low, d), (a, low, d)], Y, "greentile")
    # Il bordo della vasca, a pezzi consumati.
    for x in np.arange(a - .12, b + .1, .74):
        for z in (c - .12, d + .12):
            block(m, (min(x + .37, b - .2), .05, z), (.72, .11, .26), "china", rot(z=r.uniform(-.8, .8), y=r.uniform(-1, 1)), .025, int(x * 9))
    for z in np.arange(c + .02, d - .1, .74):
        for x in (a - .12, b + .12):
            block(m, (x, .05, min(z + .37, d - .3)), (.26, .11, .72), "china", rot(x=r.uniform(-.8, .8)), .025, int(z * 9) + 60)
    # Le colonne.
    for x in (a - .55, (a + b) / 2, b + .55):
        for z in (c - .62, d + .62):
            if z > 3 and x == (a + b) / 2:
                continue
            m.sheet("greentile", lathe([(5.5, .25), (3.6, .25), (1.8, .25), (.35, .25)], 10) + (x, 0, z), ONE, True, paint="greentile", hard=True)
            m.sheet("china", capped(lathe([(.36, .25), (.33, .33), (.05, .34), (.0, .36)], 10)) + (x, 0, z), ONE, True, paint="china", hard=True)
            m.sheet("china", capped(lathe([(5.4, .36), (5.2, .34), (5.1, .25)], 10)) + (x, 0, z), ONE, True, paint="china", hard=True)
    # La scaletta per scendere.
    for z in (.85, 1.35):
        rod(m, curve([(a + .10, low, z), (a + .10, .55, z), (a - .10, .78, z), (a - .32, .60, z), (a - .32, .0, z)], 11), .026, 5, "brass")
    for k in range(3):
        rod(m, [(a + .10, -.12 - k * .2, .85), (a + .10, -.12 - k * .2, 1.35)], .02, 4, "brass")
    tub(m, np.array([6.0, 0, .35]), 12)
    tub(m, np.array([6.0, 0, -.95]), -6)
    # Panche, secchi, asciugamani, sgabelli.
    for x, z, t in ((11.6, 3.62, 0), (16.2, 1.0, 90)):
        turn = rot(y=t)
        for q in range(3):
            block(m, np.array([x, .44, z]) + turn @ np.array([0, 0, -.13 + q * .13]), (1.9, .045, .115), "plank", turn, .010, q)
        for s in (-.75, .75):
            block(m, np.array([x, .21, z]) + turn @ np.array([s, 0, 0]), (.06, .42, .34), "iron", turn, .008)
    for q in range(4):
        block(m, (11.2 + q % 2 * .05, .50 + q * .06, 3.62), (.42, .055, .30), ("pad", "ocra", "pad", "teal_door")[q], rot(y=r.uniform(-9, 9)), .02, q)
    for x, z, paint in ((7.3, 3.55, "tin"), (15.6, -.9, "tin"), (7.75, 3.4, "rusty")):
        m.sheet(paint, lathe([(.32, .17), (.31, .155), (.0, .12)], 9) + (x, 0, z), ONE, True, paint=paint, hard=True)
        poly(m, [(x + np.cos(-t) * .15, .26, z + np.sin(-t) * .15) for t in np.arange(9) * 2 * np.pi / 9], Y, "black_water")
    # Le lampade a piatto.
    for x, y, z in BATH_LAMPS:
        o = np.array([x, y, z])
        rod(m, [o + (0, 2.0, 0), o + (0, .15, 0)], .018, 4, "iron")
        m.sheet("iron", lathe([(.20, .06), (.12, .16), (.0, .42), (-.03, .43), (-.01, .38)], 11) + o, ONE, True, paint="teal", hard=True)
        m.sheet("bulb", capped(lathe([(.02, .10), (-.06, .11), (-.11, .04)], 8)) + o, ONE, True, paint="bulb", hard=True)
    papers(m, r, 12, x0 + .4, x0 + L - .3, Z0 + .3, Z1 - .2, lambda x, z: 0, lambda x, z: a - .3 < x < b + .3 and c - .3 < z < d + .3)
    return m, lambda p: p


def above(z):
    """Sopra: per la via una rete arrugginita coi tubi, per i bagni un soffitto con un lucernario rotto."""
    m = Model([("root", None, (0, 0, 0))], 56.0, 2048)
    m.reach = 6
    x0 = X0[z]
    if z == "v":
        xs, zs = np.linspace(x0, x0 + L, 15), np.linspace(Z0, Z1, 8)
        rows = [[(x, 5.42 - .20 * np.sin((x - x0) / 1.7) ** 2 - .10 * np.sin(q * 1.1), q) for x in xs] for q in zs]
        for flip in (False, True):
            m.sheet("net", np.array(rows), ONE, paint="net", hard=True, flip=flip)
            m.parts[-1]["torn"] = ((-9.0, 2.0, .9),)
        for x in np.arange(x0 + 1, x0 + L, 2.0):
            block(m, (x, 5.5, 1.0), (.14, .16, D), "rusty", rot(), .015, int(-x))
        for q, zz in enumerate((-.9, .2, 2.9)):
            rod(m, [(x0, 5.62 + .1 * q, zz), (x0 + L, 5.60 + .1 * q, zz + .1)], (.13, .07, .10)[q], 7, ("teal", "iron", "rusty")[q])
    else:
        for i in range(8):
            for j in range(4):
                xa, xb, za, zb = x0 + i * 1.5, x0 + i * 1.5 + 1.5, Z0 + j * 1.5, Z0 + j * 1.5 + 1.5
                if 2 <= i <= 5 and j in (1, 2):
                    if (i + j) % 3:
                        poly(m, [(xa, 5.55, za), (xb, 5.55, za), (xb, 5.55, zb), (xa, 5.55, zb)], -Y, "skylight")
                    block(m, ((xa + xb) / 2, 5.5, za), (1.5, .07, .06), "iron", rot(), .008)
                    block(m, (xa, 5.5, (za + zb) / 2), (.06, .07, 1.5), "iron", rot(), .008)
                else:
                    poly(m, [(xa, 5.5, za), (xb, 5.5, za), (xb, 5.5, zb), (xa, 5.5, zb)], -Y, "cement")
    shell(m, z)
    return m, lambda p: p


# --- I colori nuovi --------------------------------------------------------------------------
CURTAIN = hexes("12201c 2a4238 4b6d58 7f9c7c b9c79c dfe3bd")
LANTERN = hexes("7a2408 c2520e ee8a24 ffbe52 ffe6a0")


def paint_sign(t):
    """L'insegna: un disegno solo, pennellato chiaro sul legno scuro."""
    x, y, k = (t["u"] - .5) * 2.75, 1 - t["v"] - .5, t["part"]["kind"]
    y = (t["p"][:, 1] - t["p"][:, 1].min()) / max(np.ptp(t["p"][:, 1]), 1e-6) - .5
    g = noise(t["p"] * 40, 501)
    out = shade(t, WOOD, .10 + t["lit"] * .2 + (g - .5) * .2)
    arc = lambda cx, cy, rad, w: np.abs(np.hypot(x - cx, y - cy) - rad) < w
    dot = lambda cx, cy, rad: np.hypot(x - cx, y - cy) < rad
    box = lambda cx, cy, w, h: (np.abs(x - cx) < w) & (np.abs(y - cy) < h)
    if k == "cloth":        # ago e filo
        s = arc(-.35, .0, .24, .035) | arc(.10, .02, .20, .03) | (np.abs(y + .25 - (x - .2) * .55) < .030) & (x > -.2) & (x < .85) | dot(.88, .13, .07)
    elif k == "relics":     # una campanella
        s = (np.abs(x) < .16 + .12 * np.clip(-y + .1, 0, 1) * 2) & (y < .24) & (y > -.18) | dot(0, .22, .15) | box(0, -.20, .36, .035) | dot(0, -.30, .07)
    elif k == "soup":       # una ciotola che fuma
        s = (np.hypot(x / .55, (y - .02) / .36) < 1) & (y < .02) | box(0, -.35, .20, .03)
        for q in (-.22, 0, .22):
            s |= (np.abs(x - q - .05 * np.sin(y * 22)) < .03) & (y > .10) & (y < .38)
    elif k == "files":      # un'impronta
        s = (np.hypot(x / .24, (y + .12) / .20) < 1) | dot(-.30, .10, .09) | dot(-.11, .26, .09) | dot(.11, .26, .09) | dot(.30, .10, .09)
    else:                   # una chiave
        s = arc(-.48, 0, .17, .055) | box(.12, 0, .46, .045) | box(.40, -.12, .04, .12) | box(.54, -.10, .04, .10)
    return over(out, s & (g > .22), shade(t, PAPER, .62 + (g - .5) * .4) * np.array([1.0, .86, .58]))


def paint_drawers(t):
    """Lo schedario: cassettini fino al soffitto, un foglietto su ognuno, qualcuno aperto."""
    x, y = t["p"][:, 0], t["p"][:, 1]
    a, b = x / .20, y / .15
    fx, fy, cx, cy = a % 1, b % 1, np.floor(a), np.floor(b)
    g, one = noise(t["p"] * 30, 511), h2(cx, cy, 5)
    out = shade(t, WOOD, .26 + (one - .5) * .16 + (g - .5) * .2 + .12 * (fy > .86))
    out = over(out, (fx < .06) | (fy < .08), SOOT[0])
    out = over(out, (np.abs(fx - .5) < .22) & (np.abs(fy - .62) < .15) & (one > .12), shade(t, PAPER, .55 + (g - .5) * .3))
    out = over(out, (np.abs(fx - .5) < .06) & (np.abs(fy - .30) < .09), shade(t, OCRA, .75))
    return over(out, one < .05, SOOT[0])


def paint_keys(t):
    """La parete delle chiavi: un gancio per porta. Tanti sono vuoti."""
    x, y = t["p"][:, 0], t["p"][:, 1]
    a, b = x / .13, y / .20
    fx, fy, cx, cy = (a % 1 - .5) * .13, (b % 1 - .5) * .20, np.floor(a), np.floor(b)
    g, one = noise(t["p"] * 30, 521), h2(cx, cy, 8)
    out = shade(t, WOOD, .22 + (np.floor(y / .20) % 2) * .05 + (g - .5) * .24)
    out = over(out, np.abs(fy + .096) < .006, SOOT[0])
    key = (np.abs(np.hypot(fx, fy - .035) - .017) < .0075) | (np.abs(fx) < .0065) & (fy < .02) & (fy > -.065) | (np.abs(fx - .013) < .014) & ((np.abs(fy + .058) < .006) | (np.abs(fy + .038) < .005))
    out = over(out, key & (one > .34), shade(t, OCRA, .62 + (one - .5) * .6))
    return over(out, (np.hypot(fx, fy - .066) < .010), shade(t, IRON, .8))


def paint_static(t):
    """Uno schermo acceso sul niente. In uno, due occhi."""
    x, y, s = t["u"], t["v"], t["part"]["seed"]
    r = np.random.default_rng(s)
    n = r.random(len(x))
    v = .30 + n * .35 + .25 * np.sin(y * 70) * .3 + .22 * (np.abs(y - .35 - .1 * s) < .08)
    out = ramp(hexes("0c1a1a 1f4040 4c8078 94c4ac dcf0d0"), v, t["rows"], t["cols"])
    if s == 2:
        for e in (.36, .62):
            out = over(out, np.hypot(x - e, (y - .5) * .8) < .075, np.array([8., 12, 12]))
            out = over(out, np.hypot(x - e, (y - .5) * .8) < .022, np.array([232., 244, 214]))
    edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    return over(out * .9, edge < .05, SOOT[1])


def paint_glare(t):
    p = t["p"]
    v = 1.02 - np.hypot(p[:, 0] - (3.0 - R), p[:, 1] - FAN[1]) * .55 + (noise(p * 9, 531) - .5) * .25
    return ramp(hexes("5a2408 b05a18 e89a3c ffd284 fff0c4"), v, t["rows"], t["cols"])


def paint_clock(t):
    q = t["p"] - t["p"].mean(axis=0)
    d = np.linalg.norm(q, axis=1)
    out = shade(t, PAPER, .55 + (noise(t["p"] * 30, 541) - .5) * .4)
    out = over(out, d > .165, shade(t, OCRA, .45))
    return over(out, (np.abs(q[:, 0] - q[:, 1] * .3) < .010) & (q[:, 1] > 0) & (q[:, 1] < .13) | (np.abs(q[:, 1] + q[:, 0] * .4) < .010) & (q[:, 0] > 0) & (q[:, 0] < .09), SOOT[0])


def paint_bath_sheet(t):
    y = t["p"][:, 1]
    out = shade(t, CURTAIN, .32 + t["lit"] * .62 + (noise(t["p"] * (30, 3, 30), 551) - .5) * .35)
    low = np.clip((.9 - y % H) * 1.3, 0, 1) * np.clip((noise(t["p"] * (7, 3, 7), 552) - .3) * 2, 0, 1)
    return out * (1 - low[:, None] * np.array([.35, .55, .68]))


def shell(m, z):
    """Il buio attorno all'ala: dietro le fessure non c'è il cielo."""
    a, b, c, d, y0, y1 = X0[z] - .55, X0[z] + L + .55, Z0 - 1.72, Z1 + 1.72, -.3, 5.9
    for q, n in (([(a, y0, c), (b, y0, c), (b, y1, c), (a, y1, c)], Z), ([(a, y0, d), (b, y0, d), (b, y1, d), (a, y1, d)], -Z), ([(a, y0, c), (a, y0, d), (a, y1, d), (a, y1, c)], X), ([(b, y0, c), (b, y0, d), (b, y1, d), (b, y1, c)], -X),
                 ([(a, y0, c), (b, y0, c), (b, y0, d), (a, y0, d)], Y)):
        if not (n[0] > 0 and z == "b" or n[0] < 0 and z == "v"):      # verso il cortile c'è il passaggio
            poly(m, q, n, "dark", .04)


def paint_walls(t):
    """I muri del cortile, più le piastrelle verdi dei bagni."""
    if t["part"]["skin"] == "tin":
        return PAINTERS_BASE["tin"](t)
    if t["part"]["skin"] != "green":
        return paint_skin(t)
    q, f = shifted(t)
    a, y = lay(q)
    out = paint_greentile(t)
    # Sopra la fascia le piastrelle erano bianche.
    s, j = .125, .011
    one, g0 = h2(np.floor(y / s), np.floor(a / s), 9), noise(t["p"] * 24, 564)
    pale = shade(t, PLASTER, .34 + t["lit"] * .45 + (one - .5) * .20 + (g0 - .5) * .14 + (noise(t["p"] * 1.6, 565) - .5) * .45)
    pale = over(pale, (a % s < j) | (y % s < j), SOOT[2])
    pale = over(pale, one < .05, shade(t, GREENTILE, .4 + g0 * .2))
    w = drips(q, a, y, 566, H, 2.3)[:, None]
    out = np.where((((y > 1.42) | (f > 0)))[:, None], pale * (1 - w * np.array([.40, .58, .74])), out)
    band_ = (np.abs(y - 1.42) < .06) & (f == 0) | (np.abs(y - .12) < .10) & (f == 0)
    g = noise(t["p"] * 26, 561)
    out = over(out, band_, shade(t, OCRA, .30 + (g - .5) * .4) * np.array([.8, .9, .7]))
    miss = noise(q["p"] * 1.5, 562) * .8 + noise(q["p"] * 11, 563) * .2 > .66
    return over(out, miss, shade(t, CEMENT, .22 + t["lit"] * .2 + (g - .5) * .5) * np.array([.86, .95, .78]))


PAINTERS_BASE = ym.PAINTERS
EXTRA = dict(sign=paint_sign, drawers=paint_drawers, keys=paint_keys, static=paint_static, glare=paint_glare, clock=paint_clock, bath_sheet=paint_bath_sheet, skin=paint_walls,
             lantern=ym.glow_of(LANTERN, .60, 571, .9, (12, 12, 12)), broth=ym.glow_of(hexes("3a1806 7a3a0c b5651a dc9636"), .5, 573, 1.0, (18, 18, 18)), skylight=ym.glow_of(hexes("0f2a22 2a5a44 5f9a6c a8d08c"), .45, 575, 1.1, (3, 3, 3)))
ym.SHINES |= {"static", "glare", "lantern", "skylight"}


def main():
    name = sys.argv[3]
    m, where = build(name) if name in WALLS else {"vf": street, "bf": baths, "va": lambda: above("v"), "ba": lambda: above("b")}[name]()
    ym.bake(name, m, where, lit_by(name[0]), lean, name in WALLS)


if __name__ == "__main__":
    main()
