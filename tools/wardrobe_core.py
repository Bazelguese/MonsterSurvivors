"""Gli attrezzi del guardaroba del domatore: forme e disegni che servono a più di un set.

I set stanno in un file per famiglia (wardrobe_beasts.py: Corvo, Palombaro, Cervo); li sforna
tools/tamer_wardrobe.py, dove sono scritti anche i confini fra un pezzo e l'altro.
"""
import numpy as np

import tamer_model as tm
from model_core import Model, axis_rot, hexes, noise, smooth, snapshot, write_glb
from tamer_model import BODY, COAT, FORE, INWARD, LEATHER, UPPER, blend, folds, leather, line, ring, shade, tube, wear
from tamer_moves import ARM, bones, learn_soles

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

# Sotto un mantello senza spacco, o se ci si veste sopra la coscia, la coscia è più magra: se no, correndo,
# in ginocchio e in sella, lo buca.
CLOSED_THIGH = .76


def underneath(m, thigh=1.0):
    """Quello che ogni cappotto ha sotto: gambe, camicia, cintura, maniche."""
    tm.legs(m, thigh)
    tm.trunk(m)
    for side in "LR":
        tm.sleeve(m, side, tm.SLEEVE + [(.38, .062, .066), (.440, .064, .068)])


def mixed(a, b, k):
    out = {bone: v * (1 - k) for bone, v in a.items()}
    for bone, v in b.items():
        out[bone] = out.get(bone, 0) + v * k
    return out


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


def hung(y, degrees, side):
    """I pesi di un punto che pende dal cappotto a quella quota: degrees da davanti (0) a dietro (180).
    In mezzo, dietro, il punto è di tutte e due le falde."""
    row = cloth_row(y)
    lo = min(int(row), len(tm.COAT_ROWS) - 2)
    k = row - lo

    def at(r):
        opening, slit = tm.COAT_ROWS[r][4:6]
        w = tm.coat_weights(r, float(np.clip((degrees - opening) / (180 - slit - opening), 0, 1)), side)
        if degrees <= 165:
            return w
        other = {b.replace("coat" + side, "coat" + "LR"[side == "L"]).replace("arm" + side, "arm" + "LR"[side == "L"]): v for b, v in w.items()}
        return mixed(other, w, .5 + .5 * (180 - degrees) / 15)

    return mixed(at(lo), at(lo + 1), k)


def skirt_at(y, degrees, side, fat=0.0):
    """Un punto della forma del cappotto a quella quota e in quel verso, più largo di fat."""
    ys = [-r[0] for r in tm.COAT_ROWS]
    rx, rz, cz = (float(np.interp(-y, ys, [r[k] for r in tm.COAT_ROWS])) for k in (1, 2, 3))
    a = np.radians(degrees)
    s, c = np.sin(a), np.cos(a)
    x = (rx + fat) * abs(s) ** .86
    return np.array((x if side == "L" else -x, y, cz + (rz + fat) * np.sign(c) * abs(c) ** .92))


def skirt(m, name, degrees, tops, fat, hem, paint, lining, rim, inset=.015):
    """Una falda: degrees = le colonne da davanti a dietro, tops = le quote delle righe dall'alto (l'ultima è
    l'orlo), fat(quota) = quanto è più larga del cappotto, hem(gradi, lato) = la quota dell'orlo lì.
    Davanti resta sempre aperta, da 30 gradi in su: un telo teso fra le due gambe, correndo e in sella, si buca."""
    grids = {}
    for side in "LR":
        left = side == "L"
        ys = np.array([[tops[0] + (y - tops[0]) * (hem(d, side) - tops[0]) / (tops[-1] - tops[0]) for d in degrees] for y in tops])
        out, inn = (np.array([[skirt_at(ys[r, c], d, side, fat(ys[r, c]) - less) for c, d in enumerate(degrees)] for r in range(len(tops))]) for less in (0, inset))
        weights = [[hung(ys[r, c], d, side) for c, d in enumerate(degrees)] for r in range(len(tops))]
        weigh = lambda r, c, w=weights: w[r][c]
        m.sheet("coat" + name + side, out, weigh, False, not left, paint=paint)
        m.sheet("lining" + side, inn, weigh, False, left, density=.6, paint=lining)
        who = [(len(tops) - 1, c) for c in range(len(degrees))] + [(r, len(degrees) - 1) for r in range(len(tops) - 2, -1, -1)]
        who = [(r, 0) for r in range(len(tops) - 1)] + who
        m.sheet("rim" + side, [[out[q] for q in who], [inn[q] for q in who]], lambda r, c, w=weights, who=who: w[who[c][0]][who[c][1]], False, not left, paint=rim)
        grids[side] = out
    return grids


def shell(m, name, levels, paint, n=12):
    """Un busto attorno a quello di sempre: levels = (quota, larghezza, profondità, centro in z)."""
    m.sheet(name, [ring((0, y, cz), rx, rz, n, 180 / n) for y, rx, rz, cz in levels], lambda r, c: blend(BODY, levels[r][0]), True, paint=paint)


def loop(m, name, center, u, v, radius, weights, paint, n=14, sides=5, density=1.0):
    """Un anello: di corda, di filo. u e v = i suoi due mezzi assi, weights(punto) = a cosa è legato."""
    center, u, v = (np.asarray(q, float) for q in (center, u, v))
    a = np.arange(n + 1) * 2 * np.pi / n
    path = center + np.outer(np.cos(a), u) + np.outer(np.sin(a), v)
    flat = np.cross(u, v)
    flat /= np.linalg.norm(flat)
    rows = []
    for t, p in zip(a, path):
        away = p - center
        away = away / np.linalg.norm(away)
        rows.append([p + radius * (away * np.cos(q) + flat * np.sin(q)) for q in np.arange(sides) * 2 * np.pi / sides])
    m.sheet(name, rows, lambda r, c: weights(path[r]), True, density=density, paint=paint)


def slab(m, name, out, inn, weights, paint, lining, rim, flip=False, density=1.2):
    """Una lastra con il suo spessore: out e inn sono le due facce (righe dall'alto, colonne verso sinistra
    di chi la porta), l'orlo le unisce tutto attorno. weights(riga, colonna)."""
    out, inn = np.asarray(out, float), np.asarray(inn, float)
    rows, cols = out.shape[:2]
    m.sheet(name, out, weights, False, flip, density=density, paint=paint)
    m.sheet(name + "in", inn, weights, False, not flip, density=.5, paint=lining)
    who = [(r, 0) for r in range(rows)] + [(rows - 1, c) for c in range(1, cols)] + [(r, cols - 1) for r in range(rows - 2, -1, -1)] + [(0, c) for c in range(cols - 2, -1, -1)]
    m.sheet(name + "rim", [[out[q] for q in who], [inn[q] for q in who]], lambda r, c: weights(*who[c]), False, flip, density=density, paint=rim)


def outside(m, name, side, spots, half, weights, paint, lining, rim, n=6, thick=.012, density=1.1):
    """Una lama d'armatura sul lato di fuori del braccio: spots = (quanto lontano dalla spalla, largo, spesso),
    half = quanti gradi copre da una parte e dall'altra."""
    f = tm.sided(side)
    a = np.radians(np.linspace(90 - half, 90 + half, n))
    grids = []
    for less in (0, thick):
        grids.append([[f(tm.along(d) - INWARD * (wide - less) * np.sin(t) + np.array((0, 0, 1)) * (deep - less) * np.cos(t)) for t in a] for d, wide, deep in spots])
    slab(m, name, grids[0], grids[1], lambda r, c: weights, paint, lining, rim, side == "R", density)


def own_head(m):
    """La testa di sempre, viso e capelli: un copricapo ci si appoggia sopra e la lascia vedere."""
    tm.face(m)
    tm.ears(m)
    tm.hair(m)


def bare_hand(m, side, skin="bareskin", palm=None, jewel=None):
    """La mano nuda, ogni dito per conto suo. palm = il disegno del palmo, se porta un mezzo guanto;
    jewel(quale dito, la sua strada, a specchio, pesi) = cosa ci sta infilato."""
    f, w, flip = tm.sided(side), {"hand" + side: 1}, side == "R"
    flesh = [(UPPER + FORE - .01, .028, .042, 0), (UPPER + FORE + .040, .028, .050, 0), (UPPER + FORE + .088, .026, .052, .004), (UPPER + FORE + .106, .018, .046, .008), (UPPER + FORE + .108, .003, .004, .008)]
    g = tube(ARM, [(tm.along(d) + INWARD * b, x, y) for d, x, y, b in flesh], 6, 30)
    m.sheet("hand" + side, [[f(p) for p in r] for r in g], lambda r, c: w, True, flip, density=1.6, paint=palm or skin)
    for k, z in enumerate((-.037, -.012, .013, .036)):
        long = (.080, .098, .102, .086)[k]
        root = tm.along(UPPER + FORE + .098) + (0, 0, z)
        path = [root + ARM * long * t + INWARD * .050 * t * t for t in (0, .40, .75, 1)]
        snake(m, "digit", [f(p) for p in path], [.0120, .0125, .0105, .005], 5, lambda q: w, skin, density=1.5)
        if jewel:
            jewel(k, path, f, w)
    way = ARM * .75 + np.array((0, 0, .60)) + INWARD * .35
    root = tm.along(UPPER + FORE + .016) + (0, 0, .034)
    snake(m, "thumb" + side, [f(root + way * t) for t in (0, .042, .080, .100)], [.015, .015, .012, .005], 5, lambda q: w, skin, density=1.5)


def fin(m, name, base, tips, weights, paint, density=1.3, thick=.003):
    """Una pinna o un'ala di pelle: un telo teso fra una fila di radici e una di punte, che si vede dalle due
    parti. Fra una punta e l'altra l'orlo rientra. weights(colonna)."""
    base, tips = np.asarray(base, float), np.asarray(tips, float)
    low, high = [], []
    for k in range(len(base)):
        low.append(base[k])
        high.append(tips[k])
        if k < len(base) - 1:
            low.append((base[k] + base[k + 1]) / 2)
            high.append(low[-1] + ((tips[k] + tips[k + 1]) / 2 - low[-1]) * .70)
    low, high = np.array(low), np.array(high)
    away = np.cross(high[1] - low[1], low[-1] - low[0])
    away *= thick / np.linalg.norm(away)
    for flip in (False, True):
        rows = np.array([low, (low + high) / 2, high]) + away * (1 if flip else -1)
        m.sheet(name, rows, lambda r, c: weights(c / 2), False, not flip, density=density, paint=paint)


# Un sasso: venti facce, storte.
_G = (1 + 5 ** .5) / 2
_BALL = np.array([(-1, _G, 0), (1, _G, 0), (-1, -_G, 0), (1, -_G, 0), (0, -1, _G), (0, 1, _G), (0, -1, -_G), (0, 1, -_G), (_G, 0, -1), (_G, 0, 1), (-_G, 0, -1), (-_G, 0, 1)]) / np.hypot(1, _G)
_FACES = ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
          (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1))


def rock(m, name, center, half, weights, paint, seed, rough=.22, density=1.4):
    rng = np.random.default_rng(seed)
    p = _BALL * (1 + rng.uniform(-rough, rough, (12, 1))) * half @ axis_rot(rng.normal(size=3), rng.uniform(0, 90)).T + center
    for f in _FACES:
        a, b, c = p[list(f)]
        if np.cross(b - a, c - a) @ ((a + b + c) / 3 - center) < 0:
            b, c = c, b
        m.face(name, [a, b, c], weights, paint, density)


# --- Il tessuto ----------------------------------------------------------------------------------
def one(t, seed):
    """Un numero a caso, sempre lo stesso, per ogni lama: così due penne vicine non sono uguali."""
    return float(noise(t["p"].mean(axis=0)[None] * 97.0, seed)[0])


def paint_plain(scale, base, seed, along=(7, 7, 7), amount=.5, light=.75):
    along = np.array(along, float)
    return lambda t: shade(t, scale, base + t["lit"] * light + folds(t["p"], along, seed) * amount - wear(t) * .28)


def paint_strap(t):
    out = shade(t, LEATHER, leather(t, 371, .22))
    return line(LEATHER[0], out, (t["v"] < .16) | (t["v"] > .84), .6)


def paint_bareskin(t):
    out = shade(t, tm.SKIN, .22 + t["lit"] * .66 + (noise(t["p"] * 50, 965) - .5) * .22)
    if t["name"] == "digit":
        out = line(tm.SKIN[0], out, (np.abs(t["v"] - .42) < .03) | (np.abs(t["v"] - .70) < .03), .5)
        out = np.where((t["v"] > .90)[:, None], shade(t, tm.SKIN, .10 + t["lit"] * .3), out)
    return out


tm.PAINTERS.update(bareskin=paint_bareskin)


def dyed(painter, over=None, **scales):
    """Lo stesso disegno con altri colori, e magari qualcosa dipinto sopra: over(tessuto, com'è)."""
    def go(t):
        old = {k: getattr(tm, k) for k in scales}
        for k, scale in scales.items():
            setattr(tm, k, scale)
        out = tm.PAINTERS[painter](t)
        for k, scale in old.items():
            setattr(tm, k, scale)
        return over(t, out) if over else out
    return go


# Il cappotto, i calzoni e gli stivali di sempre: ogni set li tinge coi suoi colori (DYES).
WORN = ("coatL", "coatR", "lapel", "rim", "sleeve", "lining", "pants", "shirt", "boot", "foot", "sole", "toe", "belt", "pouch")
