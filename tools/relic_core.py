"""Quello che i cimeli in 3D hanno in comune: colori, forme e materiali (le ricette sono nei
relic_*.py, una famiglia per file; si sforna con tools/relic_model.py). Misure in unità del gioco,
Y in alto, il davanti è +Z."""
import numpy as np

from model_core import axis_rot, hexes, noise, rot, smooth
from tamer_model import BRASS, LEATHER, leather, line, shade, wear

# --- Colori: dal più scuro al più chiaro. Niente viola né rosa. ------------------------------
BRONZE = hexes("0b0805 21170b 41301a 6b5128 96753a")
GOLD = hexes("3a2508 7d5313 c08a24 f0bd4c ffe08a")
GREEN_RUST = hexes("0c1614 1b322d 30554b 55806f")
IRON = hexes("08090b 15181b 282d31 454c51 6f777a")
SHELL = hexes("0a0705 1d140d 38281a 5a432b 82653f")
KERNEL = hexes("1c120a 46311b 7d5c34 ae8a55")
SPROUT = hexes("12240e 2c4f1b 55852c 8cc044 c6ec7c")
ROOT = hexes("2a2114 6b5a3c a8946a")
METEOR = hexes("050608 0e1114 1c2126 31383f 525b63")
ICE = [(38, 104, 178), (92, 178, 244), (206, 240, 255)]


# --- Forme -----------------------------------------------------------------------------------
ONE = lambda r, c: {"root": 1}


def lathe(profile, n, bend=None):
    """Una forma al tornio: profile = (quota, raggio) dall'alto in basso; bend(p, k) la rovina."""
    a = np.arange(n) * 2 * np.pi / n
    rows = np.array([[(r * np.sin(t), y, r * np.cos(t)) for t in a] for y, r in profile])
    return rows if bend is None else np.array([[bend(p, c) for c, p in enumerate(row)] for row in rows])


def pipe(way, radii, n, start=0.0):
    """Un tubo lungo una strada di punti, senza torcersi."""
    way = np.asarray(way, float)
    along = np.gradient(way, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    side = np.cross(along[0], (0, 0, 1) if abs(along[0][2]) < .8 else (1, 0, 0))
    rows = []
    for p, d, r in zip(way, along, np.broadcast_to(radii, len(way))):
        side = side - d * (side @ d)
        side /= np.linalg.norm(side)
        other = np.cross(d, side)
        a = np.radians(start) + np.arange(n) * 2 * np.pi / n
        rows.append([p + r * (np.cos(t) * side + np.sin(t) * other) for t in a])
    return np.array(rows)


def capped(rows):
    """Chiude un tubo coi suoi due tappi."""
    return np.concatenate([np.repeat(rows[:1].mean(axis=1, keepdims=True), rows.shape[1], 1), rows, np.repeat(rows[-1:].mean(axis=1, keepdims=True), rows.shape[1], 1)])


def hull(planes):
    """Il solido chiuso da questi piani, ognuno (verso di fuori, distanza dall'origine): le sue
    facce, come (numero del piano, punti in ordine)."""
    n = np.array([p[0] / np.linalg.norm(p[0]) for p in planes])
    d = np.array([p[1] for p in planes], float)
    found = [[] for _ in planes]
    for a in range(len(n)):
        for b in range(a + 1, len(n)):
            for c in range(b + 1, len(n)):
                m = n[[a, b, c]]
                if abs(np.linalg.det(m)) < 1e-4:
                    continue
                p = np.linalg.solve(m, d[[a, b, c]])
                if (n @ p <= d + 1e-7).all():
                    for k in (a, b, c):
                        if not any(np.linalg.norm(p - q) < 1e-4 for q in found[k]):
                            found[k].append(p)
    out = []
    for k, points in enumerate(found):
        if len(points) < 3:
            continue
        points = np.array(points)
        side = np.cross(n[k], (0, 1, 0) if abs(n[k][1]) < .9 else (1, 0, 0))
        q = points - points.mean(axis=0)
        out.append((k, points[np.argsort(np.arctan2(q @ np.cross(n[k], side), q @ side))]))
    return n, d, out


def stone(m, planes, paint, move=lambda p: p, hot=(), density=1.0):
    """Una pietra spaccata: facce piane. hot = i piani dove si è rotta."""
    n, d, faces = hull(planes)
    for k, points in faces:
        m.face("hot" if k in hot else "stone", move(points), {"root": 1}, "hot" if k in hot else paint, density, n=n, d=d, k=k, back=move)


def splinter(size, seed, count=9):
    """Piani a caso per una scheggia larga size (x, y, z)."""
    rng = np.random.default_rng(seed)
    out = []
    for k in range(count):
        y = 1 - 2 * (k + .5) / count
        a = k * 2.4 + rng.uniform(-.3, .3)
        v = np.array([np.cos(a) * np.sqrt(1 - y * y), y, np.sin(a) * np.sqrt(1 - y * y)])
        out.append((v / size, rng.uniform(.8, 1.0) / np.linalg.norm(v / size)))
    return out


def tilt(rows, turn, about=(0, 0, 0)):
    return (np.asarray(rows, float) - about) @ turn.T + about


def own(t, turn):
    """Il punto com'era prima di inclinare l'oggetto."""
    return t["p"] @ turn


# --- Altre forme -----------------------------------------------------------------------------
def curve(points, count):
    """Una strada morbida per questi punti."""
    p = np.asarray(points, float)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    out = []
    for x in np.linspace(0, len(p) - 3 - 1e-9, count):
        k, t = int(x), x % 1
        a, b, c, d = p[k:k + 4]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def beam(m, a, b, wide, deep, paint, name="beam", turn=0.0, steps=2, lean=0.0, seed=0):
    """Un'asse o un palo squadrato da a a b; lean = quanto è storto il legno."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    way = np.linspace(a, b, steps)
    if lean:
        way[1:-1] += (np.random.default_rng(seed).random((steps - 2, 3)) - .5) * lean
    along = (b - a) / np.linalg.norm(b - a)
    side = np.cross(along, (0, 0, 1) if abs(along[2]) < .8 else (1, 0, 0))
    side /= np.linalg.norm(side)
    side = axis_rot(along, turn) @ side
    other = np.cross(along, side)
    rows = np.array([[p + side * wide * x + other * deep * y for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in way])
    m.sheet(name, capped(rows), ONE, True, paint=paint, hard=True)


def cloth(m, points, paint, name="cloth", thick=.006, density=1.0):
    """Un telo a due facce: points[riga][colonna], righe in giù e colonne a destra di chi guarda."""
    p = np.asarray(points, float)
    down, across = np.gradient(p, axis=0), np.gradient(p, axis=1)
    out = np.cross(down, across)
    out /= np.maximum(np.linalg.norm(out, axis=2, keepdims=True), 1e-9)
    m.sheet(name, p, ONE, paint=paint, density=density)
    m.sheet(name + "_back", p - out * thick, ONE, flip=True, paint=paint, density=density)


# --- Materiali -------------------------------------------------------------------------------
WOOD = hexes("0a0705 1a110b 31221a 4c3727 6f533a")
BONE = hexes("1b150f 463a2a 7d6d55 b0a082 dccfb1")
CLOTH_DARK = hexes("08090a 131618 22282b 353d40 4f585a")


def end_of(t):
    """Quanto manca alla punta del telo, lungo la sua strada, in unità."""
    return np.minimum(t["v"], 1 - t["v"]) * t["h"]


def wood(t, base=.10, seed=601):
    """Legno vecchio: vene lungo il pezzo, qualche spacco, gli spigoli schiariti dall'uso."""
    grain = noise(np.stack([t["u"] * t["w"] * 62, t["v"] * t["h"] * 5.5, t["p"][:, 0] * 3], 1), seed)
    v = base + t["lit"] * .66 + (grain - .5) * .62 + (noise(t["p"] * 11, seed + 1) - .5) * .30
    return np.where((grain < .17)[:, None], WOOD[0], shade(t, WOOD, v))


def iron(t, base=.12, seed=611, rust=.62):
    out = shade(t, IRON, base + t["lit"] * .74 + (noise(t["p"] * 26, seed) - .5) * .42)
    old = noise(t["p"] * 13, seed + 1) * .7 + noise(t["p"] * 44, seed + 2) * .3
    return np.where((old > rust)[:, None], shade(t, RUST, .15 + t["lit"] * .7), out)


RUST = hexes("120804 2c150a 512a13 7c4520")


def bone(t, base=.16, seed=621):
    p = t["p"]
    v = base + t["lit"] * .74 + (noise(p * 9, seed) - .5) * .34 - (1 - t["dark"]) * .5
    out = shade(t, BONE, v)
    # I pori e le crepe sottili dell'osso secco.
    crack = np.abs(noise(np.stack([t["u"] * t["w"] * 22, t["v"] * t["h"] * 4, p[:, 1] * 2], 1), seed + 1) - .5) < .018
    return line(BONE[0], out, crack | (noise(p * 58, seed + 2) > .80), .6)


def strap(t):
    return shade(t, LEATHER, leather(t, 331, .30))


# I materiali di tutti; ogni famiglia aggiunge i suoi.
COMMON = {"wood": wood, "rusty": iron, "bone": bone, "leather": strap}
