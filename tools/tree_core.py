"""Quello che gli alberi dei tipi hanno in comune: forme e materiali. Le ricette sono in
tree_model.py; colori, disegni e riccioli sono quelli dei frutti (fruit_core.py)."""
import numpy as np

from fruit_core import GLOW, HUSK, SCALE, TYPES, curl, design, glowing, out_of, put, ring, skin, woody
from model_core import hexes, noise, smooth
from relic_core import capped, curve, lathe, pipe
from tamer_model import line, shade

BARK = hexes("0b0908 1d1814 352c25 544739 7a6a55")
# La chioma: il colore del tipo, più cupo dei frutti, che così si trovano.
CROWN = {k: np.array([s[0] * .8, s[1] * .85, s[2] * .82, s[3] * .80, s[4] * .86, s[5] * .82]) for k, s in SCALE.items()}
CROWN["metal"] = SCALE["metal"] * .92  # il grigio, più scuro di così, sparisce


# --- Forme -----------------------------------------------------------------------------------
def trunk(m, points, radii, kind, n=7, count=8, start=0.0, **more):
    """Il tronco: storto, con le costole; ritorna la sua strada."""
    way = curve(points, count)
    r = np.interp(np.linspace(0, 1, count), np.linspace(0, 1, len(radii)), radii)
    rows = pipe(way, r, n, start)
    for k in range(count):  # un lato sporge, uno rientra
        for j in range(n):
            rows[k, j] = way[k] + (rows[k, j] - way[k]) * (1 + .15 * np.sin(j * 2.6 + k * .5) + .07 * np.sin(j * 5.1 - k))
    put(m, "trunk", capped(rows), kind + "_bark", **more)
    return way


def bough(m, points, thick, thin, kind, n=5, count=5, **more):
    way = curve(points, count)
    put(m, "bough", pipe(way, np.linspace(thick, thin, count), n), kind + "_bough", density=.7, **more)
    return way


def roots(m, kind, count, reach, thick, start=0.0, seed=1):
    rng = np.random.default_rng(seed)
    for a in ring(count, start):
        o, long = out_of(a + rng.uniform(-.25, .25)), reach * rng.uniform(.8, 1.2)
        side = np.cross(o, (0, 1, 0)) * rng.uniform(-.25, .25)
        bough(m, [o * thick * .3 + (0, thick * 1.9, 0), o * long * .45 + (0, thick * .62, 0), (o + side) * long * .8 + (0, thick * .10, 0), (o + side * 1.6) * long + (0, -thick * .5, 0)], thick, thick * .22, kind, 4, 4)


def clump(m, at, size, kind, seed, n=9, rows=6, leaves=9, long=.30, hang=.35, **more):
    """Un ciuffo della chioma: una massa a spigoli, dipinta a foglie, con foglie vere che sporgono."""
    rng = np.random.default_rng(seed)
    size, at = np.broadcast_to(size, 3) * 1.0, np.asarray(at, float)
    a = np.linspace(0, np.pi, rows)
    ball = lathe([(np.cos(x), np.sin(x)) for x in a], n)
    for r in range(1, rows - 1):
        # Ogni punto va un po' per conto suo, anche in alto e in basso: se no si vede un orlo dritto.
        ball[r] = ball[r] * rng.uniform(.84, 1.14, (n, 1)) + rng.uniform(-1, 1, (n, 3)) * (.10, .17, .10)
    ball[..., 1] = np.where(ball[..., 1] < 0, ball[..., 1] * .80, ball[..., 1])  # sotto è più piatto
    turn = rng.uniform(0, 6.3)
    c, s = np.cos(turn), np.sin(turn)
    ball = ball @ np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    put(m, "clump", ball * size + at, kind + "_crown", hard=True, seed=seed, **more)
    for k in range(leaves):
        y = 1 - 1.75 * (k + .5) / leaves
        g = k * 2.39996 + turn
        v = np.array([np.sqrt(1 - y * y) * np.cos(g), y * (1 if y > 0 else .72), np.sqrt(1 - y * y) * np.sin(g)])
        way = v / size + (0, -hang, 0) + rng.uniform(-.45, .45, 3)
        blade(m, at + v * size * .90, way, v, long * rng.uniform(.85, 1.25), kind)


def blade(m, base, way, out, long, kind, wide=.27, droop=.25):
    """Una foglia sola: un rombo piegato lungo la costa, due facce."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    out = np.asarray(out, float) - way * (np.asarray(out, float) @ way)
    out = out / np.linalg.norm(out) if np.linalg.norm(out) > 1e-3 else np.cross(way, (1, 0, 0))
    across = np.cross(out, way) * wide * long
    base = np.asarray(base, float)
    mid = base + way * long * .45 + out * long * .06
    rows = np.array([[base] * 3, [mid - across, mid + out * long * .07, mid + across], [base + way * long - (0, long * droop, 0)] * 3])
    put(m, "blade", rows, kind + "_blade", False)
    put(m, "blade", rows - out * .008, kind + "_blade", False, flip=True, is_back=True)


def frond(m, points, wide, kind, count=9, teeth=.45, keel=.35, up=(0, 1, 0), swell=.8, tip=.06, paint="_frond", base=.25, density=.8):
    """Una foglia lunga lungo una strada: palma, banano, tralci. teeth = quanto è sfrangiata."""
    way = curve(points, count)
    along = np.gradient(way, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    rows, lift = [], []
    for k, (p, d) in enumerate(zip(way, along)):
        t = k / (count - 1)
        w = wide * max(tip, (base + (1 - base) * smooth(0, .35, t)) * (1 - smooth(.45, 1.0, t)) ** swell)
        w *= 1 - teeth * (k % 2) if 0 < k < count - 1 else 1
        side = np.cross(d, up)
        side = side / np.linalg.norm(side) if np.linalg.norm(side) > .05 else np.array([1., 0, 0])
        top = np.cross(side, d)
        back = d * wide * .35 * (0 if k % 2 or not teeth else 1)  # i denti guardano verso la punta
        rows.append([p - side * w - top * w * keel + back, p, p + side * w - top * w * keel + back])
        lift.append(top)
    rows = np.array(rows)
    put(m, "frond", rows, kind + paint, False, density=density)
    put(m, "frond", rows - np.array(lift)[:, None] * .012, kind + paint, False, flip=True, is_back=True, density=density)


# --- I frutti appesi, più semplici di quelli da raccogliere (fruit_model.py) ---------------------
def hung(m, at, size, profile, kind, drop=.10, n=7, ribs=None, lean=None, **more):
    """Un frutto al tornio, appeso al suo picciolo: at è dove il picciolo lascia il ramo."""
    at = np.asarray(at, float)
    rows = lathe(profile, n) * size
    if ribs:
        rows[:, ::2] *= (ribs, 1, ribs)
    if lean is not None:
        rows = rows @ lean.T
    put(m, "fruit", rows + at - (0, drop, 0), kind + "_fruit", **{"mark": 0, "tone": .12, "density": 1.2, **more})
    if drop > .02:
        put(m, "stalk", capped(pipe([at + (0, .05, 0), at - (0, drop * .4, 0), at - (0, drop + size * .06, 0)], [.018, .015, .020], 3)), "husk")


ROUND = [(.02, 0), (.05, .22), (-.12, .46), (-.45, .54), (-.80, .36), (-.95, 0)]
DROP = [(.05, 0), (.0, .10), (-.28, .20), (-.62, .44), (-.90, .36), (-1.02, 0)]
STAR = [(.03, 0), (0, .16), (-.35, .44), (-.95, .46), (-1.35, .20), (-1.45, 0)]
POD = [(.03, 0), (0, .12), (-.22, .33), (-.60, .36), (-.98, .20), (-1.20, 0)]


# --- Materiali -------------------------------------------------------------------------------
def scattered(p, spacing, seed, most=1600):
    """Punti sparsi sulla superficie, mai più vicini di spacing: dove nasce una foglia dipinta."""
    rng = np.random.default_rng(seed)
    out = np.zeros((0, 3))
    picks = []
    for k in rng.permutation(len(p))[:most * 6]:
        if len(out) and (((out - p[k]) ** 2).sum(1) < spacing ** 2).any():
            continue
        out = np.vstack([out, p[k]])
        picks.append(k)
        if len(picks) >= most:
            break
    return np.array(picks)


def crown(t, scale):
    """La massa della chioma: foglie una sull'altra, fra l'una e l'altra il buio."""
    q, p, n = t["part"], t["p"], t["n"]
    long = q.get("leaf", .20)
    picks = scattered(p, long * .40, q["seed"])
    rng = np.random.default_rng(q["seed"] + 7)
    at, up = p[picks], n[picks]
    way = np.array([0, -1., 0]) + rng.uniform(-.75, .75, (len(picks), 3))
    way -= up * (way * up).sum(1, keepdims=True)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    side = np.cross(up, way)
    rank, tint = rng.uniform(0, 1, len(picks)) + at[:, 1] * 1.5, rng.uniform(-.13, .13, len(picks))
    gap = -.05 if long < .3 else .16  # fra foglie grandi il buio farebbe un buco
    v = np.full(len(p), gap)
    for a in range(0, len(p), 4000):
        d = p[a:a + 4000, None] - at[None]
        x, y = np.einsum("ijk,jk->ij", d, way) / long + .5, np.einsum("ijk,jk->ij", d, side) / long
        half = q.get("slim", .30) * np.sin(np.clip(x, 0, 1) ** .8 * np.pi)
        inside = (np.abs(y) < half) & (np.abs(d).max(2) < long)
        order = np.where(inside, rank, -9)
        best = order.argmax(1)
        k = np.arange(len(best))
        bx, by, bh = x[k, best], y[k, best], half[k, best]
        tone = .40 + tint[best] + .26 * bx + np.where(np.abs(by) < .045, .16, 0) - np.where(np.abs(by) > bh - .05, .20, 0) + np.where(by > .05, .05, -.05)
        v[a:a + 4000] = np.where(order[k, best] > -9, tone, gap)
    # Il ciuffo prende luce in cima e sotto affonda nell'ombra.
    low, high = p[:, 1].min(), p[:, 1].max()
    fall = (p[:, 1] - low) / (high - low)
    v = np.where(v > gap, v + (t["lit"] - .5) * .75 + (fall - .62) * .52, v)
    return shade(t, scale, v + .02)


def bladed(t, scale):
    side = np.abs(t["u"] - .5) * 2
    v = .40 + (t["lit"] - .5) * .7 + t["v"] * .22 + (noise(t["p"] * 20, 811) - .5) * .22 - (.16 if t["part"].get("is_back") else 0)
    return shade(t, scale, np.where(side < .16, v + .18, v))


def fringed(t, scale):
    """Palma e tralci: foglioline di traverso, una accanto all'altra."""
    side = np.abs(t["u"] - .5) * 2
    k = np.mod(t["v"] * t["h"] * 11 - side * 1.1, 1)
    v = .44 + (t["lit"] - .5) * .75 + (noise(t["p"] * 16, 821) - .5) * .22 - (.16 if t["part"].get("is_back") else 0)
    v = v + np.where(k < .24, -.34, 0) + np.where((k > .46) & (k < .66), .12, 0)
    return np.where((side < .10)[:, None], shade(t, scale, v + .30), shade(t, scale, v))


def broad(t, scale):
    """La foglia del banano: costa chiara, vene di traverso, orli secchi e strappati."""
    side = np.abs(t["u"] - .5) * 2
    k = np.mod(t["v"] * t["h"] * 9 - side * .5, 1)
    v = .46 + (t["lit"] - .5) * .75 + (noise(t["p"] * 12, 831) - .5) * .26 - (.16 if t["part"].get("is_back") else 0) + np.where(k < .16, -.16, 0) - .10 * side
    out = np.where((side < .10)[:, None], shade(t, scale, v + .34), shade(t, scale, v))
    return line(HUSK[2], out, (side > .86) & (noise(t["p"] * 11, 833) > .50), .8)


def barked(t, kind):
    """La corteccia: legno vero, scuro; nelle spaccature corre la linfa, col disegno del tipo."""
    q = t["part"]
    grain = noise(np.stack([t["u"] * t["w"] * 26, t["v"] * t["h"] * 4, t["p"][:, 1]], 1), 841)
    fine = noise(np.stack([t["u"] * t["w"] * 60, t["v"] * t["h"] * 9, t["p"][:, 0]], 1), 843)
    v = .16 + t["lit"] * .66 + (grain - .5) * .62 + (fine - .5) * .28
    if "rings" in q:      # palma e banano: gli anelli delle foglie cadute
        k = np.mod(t["v"] * t["h"] * q["rings"] + .10 * np.sin(t["u"] * 12.6), 1)
        v += np.where(k < .20, -.34, 0) + np.where(k > .84, .16, 0)
    out = shade(t, BARK, v)
    if kind not in TYPES:  # gli alberi generici: solo legno
        return out
    n = max(2, int(round(t["w"] * q.get("mark", 1.7))))
    dark, light = design(kind, t["u"] * n, t["v"] * t["h"] * n / t["w"] + q.get("shift", 0), n)
    # Il disegno sta in una fascia del tronco, coi bordi consumati (band: da terra, 0, alla cima, 1).
    high = 1 - t["v"] + (noise(t["p"] * 5, 847) - .5) * .16
    low, top = q.get("band", (.12, .80))
    here = (high > low) & (high < top) & (noise(t["p"] * 2.6, 849) > q.get("spare", .24))
    out = np.where((dark & here)[:, None], shade(t, SCALE[kind], .34 + t["lit"] * .44), out)
    return np.where((light & here)[:, None], shade(t, BARK, v - .22), out)


def boughs(t):
    grain = noise(np.stack([t["u"] * t["w"] * 30, t["v"] * t["h"] * 5, t["p"][:, 1]], 1), 851)
    return shade(t, BARK, .14 + t["lit"] * .70 + (grain - .5) * .55)


def painters(shades={}):
    """shades = le chiome degli alberi generici, oltre a quelle dei tipi."""
    out = {"husk": woody}
    for k, scale in {**CROWN, **shades}.items():
        out[k + "_bark"] = lambda t, k=k: barked(t, k)
        out[k + "_bough"] = boughs
        out[k + "_crown"] = lambda t, s=scale: crown(t, s)
        out[k + "_blade"] = lambda t, s=scale: bladed(t, s)
        out[k + "_frond"] = lambda t, s=scale: fringed(t, s)
        out[k + "_broad"] = lambda t, s=scale: broad(t, s)
    for k in TYPES:
        out[k + "_fruit"] = lambda t, s=SCALE[k], k=k: skin(t, s, k)
        out[k + "_glow"] = lambda t, g=GLOW[k]: glowing(t, g)
    return out
