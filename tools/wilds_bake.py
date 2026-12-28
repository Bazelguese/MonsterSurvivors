"""Il forno della Terra intatta (passo T1): dalla forma della bozza al terreno vero del gioco.

    python3 tools/wilds_bake.py                    sforna tutto (circa un minuto e mezzo)
    python3 tools/wilds_bake.py --again            riusa la forma già calcolata da Godot
    python3 tools/wilds_bake.py --check            solo i controlli
    python3 tools/wilds_bake.py --preview <cartella>   anche una pianta dall'alto

La forma (tools/wilds_shape.gd) la calcola Godot, perché il rumore è il suo. Qui si addolcisce dove si
cammina, si trova fin dove si arriva dal falò, si cuociono ombre e pavimento dell'occhio e si piantano gli
alberi. In più il Bosco di notte: radure e sentieri di tools/wood_places.py, e la sua forma coi segni per l'orda.
Scrive art/wilds/*.png e data/wilds/*.tres: non si ritoccano a mano.
Un'unità della bozza = dieci del gioco. Assi: x verso est, z verso sud.
"""
import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import wood_places as wood

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art/wilds"
DATA = ROOT / "data/wilds"
RAW = Path(tempfile.gettempdir()) / "wilds_shape.bin"

COLUMNS, ROWS = 1321, 1031
CELL = 2.0
X0, Z0 = -1320.0, -1060.0
SCALE = 10.0
SEA = -85.0

COAST, WOODS = 0, 2            # le due regioni della prova
RED_WOODS = 10
EAST = (7, 8, 9, 10)
START = (-540.0, 660.0)        # il falò della Costa
CAMPS = [(-540, 660), (-400, -120)]
GATE = (-460.0, 380.0)         # il varco fra le due
FATHER = (-220.0, 60.0)        # l'Albero padre
LOOKOUT = (-186.0, -284.0)     # l'affaccio, dove la gola esce dal canyon
STEEPEST = 29.0                # gradi, dove si cammina
WALL = 33.0                    # più ripido di così non si sale
EYE_FALL = 2.0                 # la falda del pavimento dell'occhio, per unità
SUN = np.array([-9.0, 9.0, 5.0]) / np.linalg.norm([-9.0, 9.0, 5.0])

xs = X0 + np.arange(COLUMNS) * CELL
zs = Z0 + np.arange(ROWS) * CELL
GX, GZ = np.meshgrid(xs, zs)


def ramp(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def box(a, r):
    """Media su un quadrato di lato 2r+1 celle."""
    for axis in (0, 1):
        pad = np.concatenate([np.repeat(np.take(a, [0], axis), r + 1, axis), a, np.repeat(np.take(a, [-1], axis), r, axis)], axis)
        c = np.cumsum(pad, axis, dtype=np.float64)
        n = a.shape[axis]
        a = (np.take(c, range(2 * r + 1, 2 * r + 1 + n), axis) - np.take(c, range(0, n), axis)) / (2 * r + 1)
    return a


def soft(a, r):
    return box(box(a.astype(float), r), r)


def grow(m, times):
    """Allarga una macchia di tante celle (a croce e a quadrato, a turno: quasi un cerchio)."""
    for k in range(times):
        n = m.copy()
        n[1:] |= m[:-1]; n[:-1] |= m[1:]; n[:, 1:] |= m[:, :-1]; n[:, :-1] |= m[:, 1:]
        if k % 2:
            n[1:, 1:] |= m[:-1, :-1]; n[:-1, :-1] |= m[1:, 1:]; n[1:, :-1] |= m[:-1, 1:]; n[:-1, 1:] |= m[1:, :-1]
        m = n
    return m


def value_noise(size, seed):
    """Rumore morbido, da -1 a 1, con macchie larghe `size` unità."""
    r = np.random.default_rng(seed)
    w, h = int(COLUMNS * CELL / size) + 3, int(ROWS * CELL / size) + 3
    g = r.random((h, w)) * 2 - 1
    x, z = (GX - X0) / size, (GZ - Z0) / size
    i, j = x.astype(int), z.astype(int)
    u, v = x - i, z - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - v) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * v


def away(p):
    return np.hypot(GX - p[0], GZ - p[1])


def slope_of(h):
    gz, gx = np.gradient(h, CELL)
    return np.degrees(np.arctan(np.hypot(gx, gz)))


def cell_of(p):
    return int(round((p[1] - Z0) / CELL)), int(round((p[0] - X0) / CELL))


def height_at(h, x, z):
    u, v = (np.asarray(x) - X0) / CELL, (np.asarray(z) - Z0) / CELL
    i, j = np.clip(u.astype(int), 0, COLUMNS - 2), np.clip(v.astype(int), 0, ROWS - 2)
    u, v = u - i, v - j
    return (h[j, i] * (1 - u) + h[j, i + 1] * u) * (1 - v) + (h[j + 1, i] * (1 - u) + h[j + 1, i + 1] * u) * v


# ---------------------------------------------------------------------------- la terra

def read_shape(again):
    if not (again and RAW.exists()):
        subprocess.run([str(ROOT / "tools/godot.sh"), "--headless", "--path", str(ROOT), "--script", "res://tools/wilds_shape.gd", "--", str(RAW)],
                       check=True, stdout=subprocess.DEVNULL)
    a = np.fromfile(RAW, "<f4").reshape(ROWS, COLUMNS, 8).astype(float)
    names = ["high", "road", "who", "margin", "rim", "burnt", "inland", "pond"]
    f = {n: a[..., k] for k, n in enumerate(names)}
    f["who"] = f["who"].round().astype(int)
    for n in ("high", "road", "margin", "rim", "inland", "pond"):
        f[n] = f[n] * SCALE
    return f


def to_line(a, b, x=None, z=None):
    """Distanza di ogni punto dal tratto a-b."""
    x, z = (GX, GZ) if x is None else (x, z)
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


def trails():
    """Quanto è lontano il sentiero più vicino fra quelli della notte: stretti, e serpeggiano."""
    x, z = GX + 8.0 * value_noise(33, 31), GZ + 8.0 * value_noise(33, 32)
    near = np.minimum.reduce([to_line(a, b, x, z) for a, b in wood.ROADS])
    # Ai capi il sentiero arriva dritto.
    return near + 1.6


def make_land(f):
    """Le quote: quelle della bozza, più dolci dove si cammina, con le gobbe piccole che da lontano non si vedono."""
    h = np.maximum(f["high"], -140.0)
    ours = (f["who"] == COAST) | (f["who"] == WOODS)
    # Dentro le due regioni, lontano da orlo, mare e crinali (ma lungo la strada il crinale è aperto).
    open_way = ramp(46, 24, f["road"])
    inner = ours * ramp(4, 26, -f["rim"]) * ramp(14, 40, f["inland"]) * np.maximum(ramp(30, 62, f["margin"]), open_way)
    # Una macchia larga di strada, piana di traverso.
    way = ramp(16, 3, f["road"])
    h = h * (1 - inner) + soft(h, 5) * inner
    # Il varco: fra le due regioni il crinale arriva fin quasi alla strada, da una parte e dall'altra.
    pair = grow(f["who"] == COAST, 14) & grow(f["who"] == WOODS, 14)
    crest = ramp(0, 1, soft(pair, 4) * 1.5) * ramp(27, 44, f["road"]) * ramp(230, 150, away(GATE))
    h = h + crest * (17.0 + 7.0 * value_noise(26, 7) + 3.0 * value_noise(11, 8)) * np.clip(1.4 - h / 40.0, 0, 1)
    inner = inner * (1 - np.clip(crest * 1.6, 0, 1))
    knoll = 7.0 * ramp(36, 8, away(LOOKOUT))
    h = h + knoll
    # Davanti all'affaccio niente alture: fino all'orlo il terreno resta più basso di chi guarda.
    far = away(LOOKOUT)
    ahead = ((GX - LOOKOUT[0]) * 0.75 - (GZ - LOOKOUT[1]) * 0.66) / np.maximum(far, 1)
    view = ramp(-0.75, -0.45, ahead) * ramp(210, 150, far) * ramp(8, 16, far)
    top = h[cell_of(LOOKOUT)] - 1.0 - far * 0.07
    h = h - np.maximum(h - top, 0) * view
    bumps = value_noise(46, 1) * 1.5 + value_noise(21, 2) * 0.55 + value_noise(9, 3) * 0.16
    flat = np.minimum.reduce([ramp(9, 26, away(c)) for c in CAMPS] + [ramp(5, 14, away(LOOKOUT))])
    everywhere = ramp(-2, 14, -f["rim"]) * ramp(4, 30, f["inland"]) * ramp(-4, -20, f["pond"])
    h = h + bumps * everywhere * (1 - 0.65 * way) * flat
    h = h * (1 - way * inner) + soft(h, 4) * way * inner
    # Le radure della notte: quasi piane.
    for x, z, r in wood.glades():
        far = away((x, z))
        g = ramp(r + 32, r - 2, far) * inner
        # Su un fianco si fa un terrazzo: resta poco più di metà della pendenza.
        calm = soft(h, 20) * 0.8 + soft(h, 7) * 0.2
        middle = calm[far < r].mean()
        h = h * (1 - g) + (middle + (calm - middle) * 0.5) * g
    # Le pendenze troppo forti franano, solo lì.
    most = np.tan(np.radians(STEEPEST - 3.0)) * CELL
    j0, i0 = cell_of((-1000, -480)); j1, i1 = cell_of((180, 980))
    w = inner[j0:j1, i0:i1] > 0.6
    part = h[j0:j1, i0:i1].copy()
    for _ in range(260):
        move = np.zeros_like(part)
        for axis in (0, 1):
            d = np.diff(part, axis=axis)
            over = np.sign(d) * np.maximum(np.abs(d) - most * 0.8, 0) * 0.24
            if axis == 0:
                move[:-1] += over; move[1:] -= over
            else:
                move[:, :-1] += over; move[:, 1:] -= over
        part += move * w
    h[j0:j1, i0:i1] = part
    f["inner"] = inner
    return h


def walkable(f, h):
    """Fin dove si arriva a piedi dal falò senza lasciare le due regioni."""
    ours = (f["who"] == COAST) | (f["who"] == WOODS)
    good = ours & (soft(slope_of(h), 1) < WALL) & (slope_of(h) < WALL + 7) & (f["rim"] < -7) & (f["inland"] > 14) & (f["pond"] < -10)
    # Dove i due confini si toccano con un'altra regione ci si ferma un po' prima.
    other = grow(~ours, 5)
    good &= ~other
    good &= away(FATHER) > 17.0
    # Niente cunicoli più stretti di così, né scogli in mezzo.
    small = ~grow(~good, 4)
    j0, i0 = cell_of((-1040, -520)); j1, i1 = cell_of((260, 1000))
    small = small[j0:j1, i0:i1]
    seen = np.zeros_like(small)
    a, b = cell_of(START)
    seen[a - j0, b - i0] = True
    while True:
        n = seen.copy()
        for _ in range(12):
            m = n.copy()
            m[1:] |= n[:-1]; m[:-1] |= n[1:]; m[:, 1:] |= n[:, :-1]; m[:, :-1] |= n[:, 1:]
            n = m & small
        if (n == seen).all():
            break
        seen = n
    full = np.zeros_like(good)
    full[j0:j1, i0:i1] = seen
    return grow(full, 3) & good


def contours(m):
    """I bordi di una macchia, smussati: una lista di anelli (in unità), il più lungo per primo."""
    a = soft(m.astype(float), 1) - 0.5
    segs = {}
    js, is_ = np.nonzero((a[:-1, :-1] > 0) ^ (a[1:, 1:] > 0) | (a[:-1, 1:] > 0) ^ (a[1:, :-1] > 0))
    for j, i in zip(js.tolist(), is_.tolist()):
        v = [a[j, i], a[j, i + 1], a[j + 1, i + 1], a[j + 1, i]]
        key = [("h", j, i), ("v", j, i + 1), ("h", j + 1, i), ("v", j, i)]
        at = [(i + v[0] / (v[0] - v[1]) if v[0] != v[1] else i, j), (i + 1, j + v[1] / (v[1] - v[2]) if v[1] != v[2] else j),
              (i + v[3] / (v[3] - v[2]) if v[3] != v[2] else i, j + 1), (i, j + v[0] / (v[0] - v[3]) if v[0] != v[3] else j)]
        # Si gira tenendo il pieno a sinistra.
        ins, outs = [], []
        for e in range(4):
            p, q = v[e] > 0, v[(e + 1) % 4] > 0
            if p != q:
                (outs if p else ins).append(e)
        if len(outs) == 2:
            outs = outs if (outs[0] - ins[0]) % 4 == 1 else outs[::-1]
        for e, o in zip(ins, outs):
            segs[key[o]] = (key[e], at[o], at[e])
    rings = []
    while segs:
        first = next(iter(segs))
        k, ring = first, []
        while k in segs:
            nxt, p, _ = segs.pop(k)
            ring.append(p)
            k = nxt
        if k == first and len(ring) > 6:
            rings.append(np.array(ring) * CELL + [X0, Z0])
    return sorted(rings, key=lambda r: -len(r))


def thinner(p, tolerance):
    """Una spezzata chiusa coi soli punti che servono."""
    def cut(a):
        if len(a) < 3:
            return [a[0]]
        d = a[-1] - a[0]
        n = np.hypot(*d)
        off = np.abs(d[0] * (a[:, 1] - a[0, 1]) - d[1] * (a[:, 0] - a[0, 0])) / n if n > 1e-9 else np.hypot(*(a - a[0]).T)
        k = int(off.argmax())
        return [a[0]] if off[k] < tolerance else cut(a[:k + 1]) + cut(a[k:])
    sys.setrecursionlimit(20000)
    half = len(p) // 2
    return np.array(cut(p[:half + 1]) + cut(np.vstack([p[half:], p[:1]])))


def area(p):
    x, z = p[:, 0], p[:, 1]
    return 0.5 * np.sum(x * np.roll(z, -1) - np.roll(x, -1) * z)


def eye_floor(h):
    e = np.maximum(h, SEA)
    for k in range(70):
        n = e.copy()
        for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            drop = EYE_FALL * CELL * np.hypot(dj, di)
            to = (slice(max(dj, 0), ROWS + min(dj, 0)), slice(max(di, 0), COLUMNS + min(di, 0)))
            of = (slice(max(-dj, 0), ROWS + min(-dj, 0)), slice(max(-di, 0), COLUMNS + min(-di, 0)))
            n[to] = np.maximum(n[to], e[of] - drop)
        if np.abs(n - e).max() < 1e-6:
            break
        e = n
    return e


def sunlight(h):
    """Quanto un punto è al sole (0-1): le ombre lunghe di pareti e colline."""
    lit = np.maximum(h, SEA)
    way = SUN[[0, 2]] / np.hypot(SUN[0], SUN[2])
    rise = SUN[1] / np.hypot(SUN[0], SUN[2])
    worst = np.full_like(h, -99.0)
    s = 3.0
    while s < 300:
        di, dj = way * s / CELL
        i, j = int(np.floor(di)), int(np.floor(dj))
        moved = np.roll(np.roll(lit, -j, 0), -i, 1)
        worst = np.maximum(worst, moved - s * rise)
        s *= 1.045
        s += 0.6
    return ramp(2.2, -0.6, worst - lit)


# ---------------------------------------------------------------------------- gli alberi

# Che albero è: 0 colonna, 1 quercia, 2 faggio storto, 3 pino a ombrello, 4 cespuglio.
def plant_trees(f, h, walk):
    r = np.random.default_rng(5)
    slope = slope_of(h)
    clear = np.minimum(value_noise(70, 21) + 0.35 * value_noise(24, 22), 9)
    trees = []
    taken = {}

    def free(x, z, gap):
        a, b = int(x // 12), int(z // 12)
        for q in range(a - 2, a + 3):
            for w in range(b - 2, b + 3):
                for (tx, tz, tg) in taken.get((q, w), ()):
                    if (tx - x) ** 2 + (tz - z) ** 2 < max(gap, tg) ** 2:
                        return False
        return True

    for k in range(110000):
        # Più tentativi nelle due regioni, dove il bosco deve venire fitto.
        x, z = (r.uniform(-1240, 1240), r.uniform(-380, 940)) if k % 3 == 0 else (r.uniform(-760, 40), r.uniform(-320, 940))
        j, i = cell_of((x, z))
        who = f["who"][j, i]
        if f["rim"][j, i] > -9 or f["inland"][j, i] < 14 or f["pond"][j, i] > -12 or slope[j, i] > 38 or f["road"][j, i] < 7.5 or f["burnt"][j, i] > 0.2:
            continue
        if min(np.hypot(x - c[0], z - c[1]) for c in CAMPS) < 26 or np.hypot(x - FATHER[0], z - FATHER[1]) < 46 or np.hypot(x - LOOKOUT[0], z - LOOKOUT[1]) < 24:
            continue
        # Davanti all'affaccio si deve vedere lontano.
        far = np.hypot(x - LOOKOUT[0], z - LOOKOUT[1])
        if far < 120 and (x - LOOKOUT[0]) * 0.75 - (z - LOOKOUT[1]) * 0.66 > -0.45 * far:
            continue
        glade = clear[j, i]
        if who in (WOODS, RED_WOODS):
            kind = int(r.choice([0, 1, 2, 4], p=[0.42, 0.30, 0.10, 0.18]))
            gap = {0: 11.0, 1: 14.0, 2: 11.0, 4: 7.0}[kind]
            if glade > 0.42 and r.random() < 0.93:
                continue
            size = r.uniform(0.82, 1.3)
        elif who == COAST:
            kind = int(r.choice([3, 4], p=[0.30, 0.70]))
            gap = {3: 26.0, 4: 13.0}[kind]
            if r.random() > 0.20 + 0.5 * max(glade, 0):
                continue
            size = r.uniform(0.8, 1.3)
        else:
            kind = int(r.choice([1, 2, 4]))
            gap = 22.0
            if r.random() > (0.03 if who == 7 else 0.10):
                continue
            size = r.uniform(0.8, 1.2)
        if not free(x, z, gap):
            continue
        taken.setdefault((int(x // 12), int(z // 12)), []).append((x, z, gap))
        trees.append((x, z, size, r.uniform(0, 360), kind, r.random(), who))
    t = np.array(trees)
    # Radure e sentieri della notte: si tolgono dopo, così gli altri alberi restano dov'erano.
    keep = np.ones(len(t), bool)
    for x, z, gap in wood.glades():
        keep &= np.hypot(t[:, 0] - x, t[:, 1] - z) > gap + 2.5
    keep &= f["trails"][np.round((t[:, 1] - Z0) / CELL).astype(int), np.round((t[:, 0] - X0) / CELL).astype(int)] > 6.0
    return t[keep]


def thing_discs():
    """I cerchi che fermano chi cammina, per ogni tipo di cosa a terra: gli stessi numeri del gioco."""
    text = (ROOT / "scripts/resources/wilds_land_data.gd").read_text()
    rows = re.search(r"THING_DISCS[^=]*= \[\n(.*?)\n\]", text, re.S)[1].splitlines()
    return [[(float(a), float(b)) for a, b in re.findall(r"Vector2\(([-\d.]+), ([-\d.]+)\)", row)] for row in rows]


def on_ground(thing, discs):
    """I cerchi di una cosa posata, nel mondo."""
    x, z, size, turn, kind, _ = thing
    a = -np.radians(turn)
    return [(x + np.cos(a) * d * size, z + np.sin(a) * d * size, r * size) for d, r in discs[int(kind)]]


def patches(x, z):
    """Dove i funghi crescono fitti: patches(p).y di wilds.gdshaderinc, coi numeri corti della scheda video."""
    h = lambda px, pz: (lambda a, b: (lambda c: np.float32((a + c) * (b + c)) % np.float32(1))(np.float32(a * (a + np.float32(45.32)) + b * (b + np.float32(45.32)))))(np.float32(px * 123.34) % np.float32(1), np.float32(pz * 456.21) % np.float32(1))
    px, pz = x * 0.12 + 71.0, z * 0.12 + 71.0
    i, j = np.floor(px), np.floor(pz); u, v = px - i, pz - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (h(i, j) * (1 - u) + h(i + 1, j) * u) * (1 - v) + (h(i, j + 1) * (1 - u) + h(i + 1, j + 1) * u) * v


# Quante cose a terra nella notte: tronchi caduti, ceppi, sassi, funghi; e quanto sono grandi.
LYING = ((0, 120, 0.8, 1.35), (1, 100, 0.8, 1.3), (2, 210, 0.6, 1.35), (3, 420, 0.55, 1.25))
STEP = 2.9   # quanto spazio resta sempre fra una cosa che ferma e l'altra


def lay_things(f, h, trees, night):
    """Le cose a terra del Bosco di notte: fra gli alberi, mai su strade, radure, falò e tane."""
    r = np.random.default_rng(31)
    discs = thing_discs()
    slope = slope_of(h)
    low, high = night.min(0) + 3, night.max(0) - 3
    stops = [(x, z, TRUNK * s) for x, z, s, _, kind, _, _ in trees if kind != 4 and low[0] - 20 < x < high[0] + 20 and low[1] - 20 < z < high[1] + 20]
    stops = np.array(stops)
    out = []
    for kind, count, small, big in LYING:
        done = tries = 0
        while done < count and tries < 60000:
            tries += 1
            x, z = r.uniform(low, high)
            size = r.uniform(small, big)
            j, i = cell_of((x, z))
            if f["who"][j, i] != WOODS or slope[j, i] > (16 if kind == 0 else 24) or min(f["road"][j, i], f["trails"][j, i]) < (8.5 if kind == 0 else 7.0):
                continue
            if any(np.hypot(x - a, z - b) < gap + 6 for a, b, gap in (*wood.glades(), (*wood.FIRE, 14), (*FATHER, 34), (*LOOKOUT, 14))):
                continue
            if not within(night, np.array([x]), np.array([z]))[0]:
                continue
            if kind == 3 and patches(x, z) < 0.62:
                continue
            thing = (round(x, 2), round(z, 2), round(size, 2), round(r.uniform(0, 360), 2), kind, r.random())
            mine = on_ground(thing, discs) or [(x, z, 0.4)]
            gap = STEP if kind != 3 else 0.6
            if any((np.hypot(stops[:, 0] - a, stops[:, 1] - b) - stops[:, 2] - c < gap).any() for a, b, c in mine):
                continue
            out.append(thing)
            stops = np.vstack([stops, mine])
            done += 1
    return out


CROWN = {0: (13.0, 4.3), 1: (9.5, 6.0), 2: (8.0, 4.0), 3: (10.0, 5.6), 4: (1.4, 2.2)}  # quota della chioma, raggio


def tree_shade(t):
    """L'ombra delle chiome a terra, stesa dalla parte opposta al sole."""
    s = np.zeros((ROWS, COLUMNS))
    way = -SUN[[0, 2]] / SUN[1]
    for x, z, size, _, kind, _, _ in t:
        up, wide = CROWN[int(kind)]
        # Il sole è alto quando si guarda sotto gli alberi: l'ombra resta vicina al suo.
        cx, cz = x + way[0] * up * size * 0.45, z + way[1] * up * size * 0.45
        j, i = cell_of((cx, cz)); r = int(wide * size / CELL) + 2
        if j < r or i < r or j >= ROWS - r or i >= COLUMNS - r:
            continue
        a = (slice(j - r, j + r + 1), slice(i - r, i + r + 1))
        d = np.hypot(GX[a] - cx, GZ[a] - cz)
        s[a] = np.maximum(s[a], ramp(wide * size * 1.15, wide * size * 0.55, d))
        near = np.hypot(GX[a] - x, GZ[a] - z)
        s[a] = np.maximum(s[a], 0.7 * ramp(wide * size, 0.5, near))
    return s


# ---------------------------------------------------------------------------- il Bosco di notte

TRUNK = float(re.search(r"trunk_radius = ([\d.]+)", (ROOT / "data/config/wilds.tres").read_text())[1])
ROCK_ROOM, BORDER_THICK = 0.4, 0.6
MARK_REACH = CELL * np.sqrt(0.5) + 0.02   # entro tanto un segno vale (come map_core.MARK_SLACK)
ROUTE = 1.0                               # il lato di una casella delle strade
OUTSIDE, NEAR_ROCK = 1, 2


def wood_walk(walk):
    """Dove si sta di notte: il Bosco solo, col varco chiuso."""
    m = flood(walk & (away(GATE) > 48), wood.FIRE)
    core = flood(~grow(~m, 4), wood.FIRE)
    return grow(core, 3) & m


def discs(ring):
    """Un'isola piena, fatta di cerchi: dentro un anello vuoto un nemico resterebbe chiuso."""
    low, high = ring.min(0), ring.max(0)
    x, z = np.meshgrid(np.arange(low[0], high[0] + 0.5, 0.5), np.arange(low[1], high[1] + 0.5, 0.5))
    deep = np.where(within(ring, x, z), ring_distance(ring, x, z), 0.0)
    left = deep > 0
    out = []
    while deep.max() > 0.8 and (left & (deep > 0.6)).any() and len(out) < 60:
        j, i = np.unravel_index(np.where(left, deep, 0).argmax(), deep.shape)
        r = float(deep[j, i])
        out.append((float(x[j, i]), float(z[j, i]), r))
        left &= np.hypot(x - x[j, i], z - z[j, i]) > r * 0.8
    return out


def within(ring, x, z):
    inside = np.zeros(x.shape, bool)
    for (ax, az), (bx, bz) in zip(ring, np.roll(ring, -1, 0)):
        if az != bz:
            inside ^= ((az > z) != (bz > z)) & (x < (bx - ax) * (z - az) / (bz - az) + ax)
    return inside


def ring_distance(ring, x, z):
    near = np.full(x.shape, 1e9)
    for a, b in zip(ring, np.roll(ring, -1, 0)):
        if (a != b).any():
            near = np.minimum(near, to_line(a, b, x, z))
    return near


def clearance(border, bodies, step, corner, shape):
    """Per ogni punto di una griglia: quanto spazio c'è fino a dove ci si ferma (sotto zero = dentro qualcosa),
    esatto vicino e troncato a 6 unità; e se è dentro il bordo."""
    rows, cols = shape
    x, z = corner[0] + np.arange(cols) * step, corner[1] + np.arange(rows) * step
    room = np.full(shape, 6.0)
    inside = np.zeros(shape, bool)
    a, b = border, np.roll(border, -1, 0)
    for row in range(rows):
        hit = (a[:, 1] > z[row]) != (b[:, 1] > z[row])
        if hit.any():
            cuts = np.sort((b[hit, 0] - a[hit, 0]) * (z[row] - a[hit, 1]) / (b[hit, 1] - a[hit, 1]) + a[hit, 0])
            inside[row] = np.searchsorted(cuts, x) % 2 == 1

    def window(x0, x1, z0, z1):
        i0, i1 = np.searchsorted(x, [x0 - 7, x1 + 7]); j0, j1 = np.searchsorted(z, [z0 - 7, z1 + 7])
        return slice(j0, j1), slice(i0, i1)
    for p, q in zip(a, b):
        w = window(*sorted((p[0], q[0])), *sorted((p[1], q[1])))
        gx, gz = np.meshgrid(x[w[1]], z[w[0]])
        room[w] = np.minimum(room[w], to_line(p, q, gx, gz) - BORDER_THICK)
    for bx, bz, r in bodies:
        w = window(bx - r, bx + r, bz - r, bz + r)
        gx, gz = np.meshgrid(x[w[1]], z[w[0]])
        room[w] = np.minimum(room[w], np.hypot(gx - bx, gz - bz) - r - ROCK_ROOM)
    return room, inside


def make_wood(walk, trees, f, h):
    """La forma del Bosco di notte: bordo, isole piene, segni e strade per l'orda, tronchi compresi."""
    m = wood_walk(walk)
    rings = [thinner(r, 0.35) for r in contours(m) if len(r) > 12]
    border = np.round(rings[0], 2)
    solid = [(FATHER[0], FATHER[1], 18.0)]
    for r in rings[1:]:
        if np.hypot(*(r.mean(0) - FATHER)) > 12:
            solid += discs(r)
    solid = [tuple(round(v, 2) for v in s) for s in solid]
    # Gli stessi tronchi, con gli stessi numeri, che WildsLandData.trunks aggiunge quando si apre la scena.
    low, high = border.min(0) - 4, border.max(0) + 4
    near = (trees[:, 4] != 4) & (trees[:, 0] >= low[0]) & (trees[:, 0] < high[0]) & (trees[:, 1] >= low[1]) & (trees[:, 1] < high[1])
    trunks = [(round(x, 2), round(z, 2), TRUNK * round(size, 2)) for x, z, size in trees[near][:, :3]]
    things = lay_things(f, h, trees, border)
    discs_ = thing_discs()
    trunks += [disc for thing in things for disc in on_ground(thing, discs_)]
    room, inside = clearance(border, solid + trunks, CELL, (X0, Z0), (ROWS, COLUMNS))
    marks = np.where(room <= MARK_REACH, NEAR_ROCK, 0)
    edge, _ = clearance(border, [], CELL, (X0, Z0), (ROWS, COLUMNS))
    marks = np.where(~inside | (edge <= 0), OUTSIDE, marks).astype("u1")
    side = (int((ROWS - 1) * CELL / ROUTE), int((COLUMNS - 1) * CELL / ROUTE))
    room, inside = clearance(border, solid + trunks, ROUTE, (X0 + ROUTE / 2, Z0 + ROUTE / 2), side)
    routes = np.where(inside & (room > 0), 0, 3).astype("u1")
    return {"walk": m, "border": border, "solid": solid, "trunks": trunks, "things": things, "marks": marks, "routes": routes}


def write_wood(w, low, high, elow, ehigh):
    subs = ['[sub_resource type="Resource" id="o0"]\nscript = ExtResource("2")\nkind = 2\npoints = PackedVector2Array(%s)\nradius = %s\nclosed = true\nstops_shots = true\n' % (nums(w["border"]), BORDER_THICK)]
    for k, (x, z, r) in enumerate(w["solid"]):
        subs.append('[sub_resource type="Resource" id="o%d"]\nscript = ExtResource("2")\nkind = 0\npoints = PackedVector2Array(%s, %s)\nradius = %s\nstops_shots = true\n' % (k + 1, x, z, r))
    size = w["border"].max(0) - w["border"].min(0)
    (DATA / "wood_shape.tres").write_text('''[gd_resource type="Resource" script_class="MapShape" format=3]

[ext_resource type="Script" path="res://scripts/resources/map_shape.gd" id="1"]
[ext_resource type="Script" path="res://scripts/resources/map_obstacle.gd" id="2"]
[ext_resource type="Texture2D" path="res://art/wilds/height.png" id="3"]
[ext_resource type="Texture2D" path="res://art/wilds/eye_floor.png" id="4"]
[ext_resource type="Texture2D" path="res://art/wilds/wood_walk.png" id="5"]
[ext_resource type="Texture2D" path="res://art/wilds/wood_routes.png" id="6"]

%s
[resource]
script = ExtResource("1")
rect = Rect2(%s)
cell = %s
field = Rect2(%s)
start = Vector2(%s)
height_image = ExtResource("3")
height_min = %.6f
height_max = %.6f
roof_image = ExtResource("3")
roof_min = %.6f
roof_max = %.6f
eye_floor_image = ExtResource("4")
eye_floor_min = %.6f
eye_floor_max = %.6f
walk_image = ExtResource("5")
route_image = ExtResource("6")
route_side = %s
obstacles = Array[ExtResource("2")]([%s])
rock_room = %s
''' % ("\n".join(subs), nums([X0, Z0, (COLUMNS - 1) * CELL, (ROWS - 1) * CELL]), CELL, nums([*w["border"].min(0), *size]), nums(wood.START),
       low, high, low, high, elow, ehigh, ROUTE, ", ".join('SubResource("o%d")' % k for k in range(len(subs))), ROCK_ROOM))
    (DATA / "wood_terrain.tres").write_text('''[gd_resource type="Resource" script_class="TerrainData" format=3]

[ext_resource type="Script" path="res://scripts/resources/terrain_data.gd" id="1"]
[ext_resource type="Resource" path="res://data/wilds/wood_shape.tres" id="2"]

[resource]
script = ExtResource("1")
shape = ExtResource("2")
''')


def check_wood(w, h):
    good = []

    def say(name, fine, text):
        good.append(fine)
        print("[%s] bosco, %s: %s" % ("si" if fine else "NO", name, text))
    room = int((w["marks"] != OUTSIDE).sum() * CELL * CELL)
    say("grandezza", room > 230000, "%d unità quadrate" % room)
    open_ = w["routes"] == 0
    cell = lambda p: (int((p[1] - Z0) / ROUTE), int((p[0] - X0) / ROUTE))
    seen = flood_grid(open_, cell(wood.START))
    spots = list(wood.AT.items()) + [("tana %d" % k, p) for k, p in enumerate(wood.LAIRS)]
    lost = [n for n, p in spots if not seen[cell(p)]]
    say("si arriva", not lost, "dal falò a ogni luogo e a ogni tana" if not lost else "irraggiungibili: " + ", ".join(lost))
    shut = int((open_ & ~seen).sum())
    say("niente tasche", shut < 60, "%d caselle aperte e chiuse fuori" % shut)
    for x, z, r in wood.glades():
        full = away((x, z)) < r
        near, usual = int((w["marks"][full] != 0).sum()), np.percentile(slope_of(h)[full], 90)
        if near or usual > 16 or slope_of(h)[full].max() > 25:
            say("radura", False, "(%d, %d): %d celle con qualcosa vicino, pendenza %.0f, al massimo %.0f" % (x, z, near, usual, slope_of(h)[full].max()))
    say("segni", (w["marks"] == NEAR_ROCK).sum() < 0.2 * (w["marks"] != OUTSIDE).sum(), "%.1f%% del Bosco è vicino a qualcosa che ferma, %d cerchi, %d cose a terra" % (100 * (w["marks"] == NEAR_ROCK).sum() / (w["marks"] != OUTSIDE).sum(), len(w["trunks"]), len(w["things"])))
    return all(good)


def flood_grid(m, at):
    """Come flood, su una griglia qualunque e in fretta: a strisce."""
    seen = np.zeros_like(m)
    seen[at] = True
    count = 0
    while True:
        for axis in (0, 1):
            for back in (False, True):
                a, b = (np.flip(seen, axis), np.flip(m, axis)) if back else (seen, m)
                a, b = (a, b) if axis == 0 else (a.T, b.T)
                a = a.copy()
                for k in range(1, len(a)):
                    a[k] |= a[k - 1] & b[k]
                a = a if axis == 0 else a.T
                seen = np.flip(a, axis) if back else a
        now = int(seen.sum())
        if now == count:
            return seen
        count = now


# ---------------------------------------------------------------------------- scrivere

def packed(a):
    low, high = float(a.min()), float(a.max())
    v = np.round((a - low) / (high - low) * 65535).astype(int)
    return np.stack([v >> 8, v & 255, np.zeros_like(v)], -1).astype("u1"), low, high


def save(name, a):
    ART.mkdir(parents=True, exist_ok=True)
    a = a if a.dtype == np.uint8 else (np.clip(a, 0, 1) * 255 + 0.5).astype("u1")
    Image.fromarray(a).save(ART / (name + ".png"), optimize=True)


def nums(a, d=2):
    return ", ".join(("%.*f" % (d, v)).rstrip("0").rstrip(".") or "0" for v in np.asarray(a, float).ravel())


def write_shape(rings, low, high, elow, ehigh):
    obstacles, subs = [], []
    border = rings[0]
    pieces = [("BORDER", border, 2, 0.6, True)] + [("ROCK", r, 0, 0.3, True) for r in rings[1:]]
    for k, (_, p, kind, radius, stops) in enumerate(pieces):
        subs.append('[sub_resource type="Resource" id="o%d"]\nscript = ExtResource("2")\nkind = %d\npoints = PackedVector2Array(%s)\nradius = %s\nclosed = true\nstops_shots = true\n' % (k, kind, nums(p), radius))
        obstacles.append('SubResource("o%d")' % k)
    (DATA / "shape.tres").write_text('''[gd_resource type="Resource" script_class="MapShape" format=3]

[ext_resource type="Script" path="res://scripts/resources/map_shape.gd" id="1"]
[ext_resource type="Script" path="res://scripts/resources/map_obstacle.gd" id="2"]
[ext_resource type="Texture2D" path="res://art/wilds/height.png" id="3"]
[ext_resource type="Texture2D" path="res://art/wilds/eye_floor.png" id="4"]

%s
[resource]
script = ExtResource("1")
rect = Rect2(%s)
cell = %s
field = Rect2(%s)
start = Vector2(%s)
height_image = ExtResource("3")
height_min = %.6f
height_max = %.6f
roof_image = ExtResource("3")
roof_min = %.6f
roof_max = %.6f
eye_floor_image = ExtResource("4")
eye_floor_min = %.6f
eye_floor_max = %.6f
obstacles = Array[ExtResource("2")]([%s])
rock_room = 0.4
''' % ("\n".join(subs), nums([X0, Z0, (COLUMNS - 1) * CELL, (ROWS - 1) * CELL]), CELL,
       nums([*border.min(0), *(border.max(0) - border.min(0))]), nums(START), low, high, low, high, elow, ehigh, ", ".join(obstacles)))
    (DATA / "terrain.tres").write_text('''[gd_resource type="Resource" script_class="TerrainData" format=3]

[ext_resource type="Script" path="res://scripts/resources/terrain_data.gd" id="1"]
[ext_resource type="Resource" path="res://data/wilds/shape.tres" id="2"]

[resource]
script = ExtResource("1")
shape = ExtResource("2")
''')


def write_land(t, slides, things, h):
    y = height_at(h, t[:, 0], t[:, 1])
    rows = np.column_stack([t[:, 0], y, t[:, 1], t[:, 2], t[:, 3], t[:, 4], t[:, 5], t[:, 6]])
    a = np.array(things)
    lying = np.column_stack([a[:, 0], height_at(h, a[:, 0], a[:, 1]), a[:, 1:]])
    (DATA / "land.tres").write_text('''[gd_resource type="Resource" script_class="WildsLandData" format=3]

[ext_resource type="Script" path="res://scripts/resources/wilds_land_data.gd" id="1"]

[resource]
script = ExtResource("1")
trees = PackedFloat32Array(%s)
slides = PackedFloat32Array(%s)
things = PackedFloat32Array(%s)
''' % (nums(rows), nums(slides), nums(lying)))


# ---------------------------------------------------------------------------- i controlli

def checks(f, h, walk, rings, trees, e):
    out = []

    def say(name, good, text):
        out.append(good)
        print("[%s] %s: %s" % ("si" if good else "NO", name, text))
    s = slope_of(h)
    inside = ~grow(~walk, 3)
    share = (s[inside] > 30).mean() * 100
    say("pendenze", share < 1.5 and s[inside].max() < 45, "sopra i 30 gradi lo %.2f%% di dove si cammina, al massimo %.0f" % (share, s[inside].max()))
    size = [(walk & (f["who"] == r)).sum() * CELL * CELL for r in (COAST, WOODS)]
    say("grandezza", min(size) > 120000, "Costa %d, Bosco %d unità quadrate (la brughiera ne ha 230400)" % tuple(size))
    j, i = cell_of(GATE)
    block = walk & (away(GATE) > 45)
    left = flood(block, START)
    say("un varco solo", not left[cell_of(CAMPS[1])], "chiuso il varco, dal falò della Costa a quello del Bosco non si passa" if not left[cell_of(CAMPS[1])] else "si passa anche da un'altra parte")
    say("si arriva", all(walk[cell_of(p)] for p in (*CAMPS, LOOKOUT)), "falò e affaccio si raggiungono")
    ours = np.isin(f["who"], (COAST, WOODS))
    say("chiuso", not (walk & ~ours).any(), "non si esce dalle due regioni")
    say("bordo", area(rings[0]) != 0 and len(rings[0]) < 4000, "%d punti, %d isole" % (len(rings[0]), len(rings) - 1))
    say("occhio", (e >= np.maximum(h, SEA) - 1e-6).all(), "il pavimento dell'occhio non va mai sotto la terra")
    say("alberi", 1200 < len(trees) < 9000, "%d in tutto, %d nel bosco, %d sulla costa" % (len(trees), (trees[:, 6] == WOODS).sum(), (trees[:, 6] == COAST).sum()))
    return all(out)


def flood(m, p):
    seen = np.zeros_like(m)
    seen[cell_of(p)] = True
    count = 0
    while True:
        for _ in range(20):
            n = seen.copy()
            n[1:] |= seen[:-1]; n[:-1] |= seen[1:]; n[:, 1:] |= seen[:, :-1]; n[:, :-1] |= seen[:, 1:]
            seen = n & m
        now = int(seen.sum())
        if now == count:
            return seen
        count = now


def landslides(f, walk, h):
    """Dove una strada esce dalle due regioni la chiude una frana: massi sul confine (x, y, z, grandezza, giro)."""
    r = np.random.default_rng(9)
    edge = grow(walk, 9) & ~grow(walk, 1) & (f["road"] < 26) & (f["rim"] < -10) & (f["inland"] > 20)
    out, seen = [], []
    js, is_ = np.nonzero(edge)
    order = r.permutation(len(js))
    for k in order:
        x, z = xs[is_[k]], zs[js[k]]
        size = r.uniform(1.6, 4.2)
        if any((x - a) ** 2 + (z - b) ** 2 < (0.75 * (size + c)) ** 2 for a, b, c in seen):
            continue
        seen.append((x, z, size))
        out.append((x, float(h[js[k], is_[k]]) - 0.25 * size, z, size, r.uniform(0, 360)))
    return np.array(out).reshape(-1, 5)


def preview(folder, f, h, walk, rings, t, light, shade):
    Path(folder).mkdir(parents=True, exist_ok=True)
    gz, gx = np.gradient(h, CELL)
    tone = np.clip(1 - (gx * 0.8 - gz * 0.5) * 0.8, 0.4, 1.4) * (0.45 + 0.55 * light) * (1 - 0.35 * shade)
    c = np.zeros((ROWS, COLUMNS, 3)) + [0.45, 0.42, 0.30]
    c[f["who"] == COAST] = [0.62, 0.60, 0.32]
    c[f["who"] == WOODS] = [0.30, 0.45, 0.25]
    c[f["rim"] > 0] = [0.62, 0.36, 0.26]
    c[np.minimum(f["road"], f["trails"]) < 4] = [0.75, 0.65, 0.48]
    c[h < SEA] = [0.2, 0.42, 0.48]
    im = Image.fromarray((np.clip(c * tone[..., None], 0, 1) * 255).astype("u1"))
    d = ImageDraw.Draw(im)
    for p in rings:
        d.line([tuple((q - [X0, Z0]) / CELL) for q in np.vstack([p, p[:1]])], fill=(255, 60, 60))
    for x, z, size, _, kind, _, _ in t:
        a, b = (x - X0) / CELL, (z - Z0) / CELL
        d.point((a, b), fill=[(20, 70, 30), (30, 90, 30), (60, 80, 20), (10, 60, 60), (90, 120, 50)][int(kind)])
    for x, z, r in wood.glades():
        a, b, r = (x - X0) / CELL, (z - Z0) / CELL, r / CELL
        d.ellipse([a - r, b - r, a + r, b + r], outline=(255, 230, 90))
    for p, q in ((START, "falo"), (CAMPS[1], "falo"), (FATHER, "padre"), (LOOKOUT, "affaccio"), (GATE, "varco")):
        d.text(((p[0] - X0) / CELL, (p[1] - Z0) / CELL), q, fill=(255, 255, 255))
    im.save(Path(folder) / "pianta.png")


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--again", action="store_true")
    a.add_argument("--check", action="store_true")
    a.add_argument("--preview")
    o = a.parse_args()
    f = read_shape(o.again)
    f["trails"] = trails()
    h = make_land(f)
    walk = walkable(f, h)
    rings = [thinner(r, 0.35) for r in contours(walk) if len(r) > 12]
    t = plant_trees(f, h, walk)
    e = eye_floor(h)
    light, shade = sunlight(h), tree_shade(t)
    night = make_wood(walk, t, f, h)
    if o.preview:
        preview(o.preview, f, h, walk, [*rings, night["border"]], t, light, shade)
    if not checks(f, h, walk, rings, t, e) & check_wood(night, h):
        sys.exit("Un controllo non passa: non scrivo niente.")
    if o.check:
        return
    DATA.mkdir(parents=True, exist_ok=True)
    image, low, high = packed(h); save("height", image)
    image, elow, ehigh = packed(e); save("eye_floor", image)
    ao = np.clip(1.0 - np.maximum(soft(np.maximum(h, SEA), 6) - np.maximum(h, SEA), 0) / 26.0, 0.35, 1)
    save("light", np.stack([light, ao, shade], -1))
    save("ground", np.stack([np.clip(np.minimum(f["road"], f["trails"]) / 16.0, 0, 1), np.clip(0.5 + f["rim"] / 60.0, 0, 1), f["burnt"]], -1))
    woods = soft(np.isin(f["who"], (WOODS,)) & (f["rim"] < 0), 3)
    red = soft(f["who"] == RED_WOODS, 3)
    coast = soft(f["who"] == COAST, 3)
    east = soft(np.isin(f["who"], EAST), 3)
    save("lands", np.stack([np.clip(woods, 0, 1), coast, np.maximum(east * 0.5, red)], -1))
    gz, gx = np.gradient(np.maximum(h, SEA - 6), CELL)
    n = np.stack([-gx, np.ones_like(h), -gz], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    save("normal", n * 0.5 + 0.5)
    write_shape(rings, low, high, elow, ehigh)
    save("wood_walk", night["marks"]); save("wood_routes", night["routes"])
    write_wood(night, low, high, elow, ehigh)
    write_land(t, landslides(f, walk, h), night["things"], h)
    print("Sfornata la Terra intatta: %d alberi, quote da %.0f a %.0f." % (len(t), low, high))


if __name__ == "__main__":
    main()
