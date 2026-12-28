"""La Bardatura, la bestia da sella (docs/superpowers/specs/2026-12-28-bardatura-design.md): quello che hanno in comune
lo spirito (bard_spirit.py), i finimenti (bard_armor.py) e i segni (bard_signs.py): ossa, attrezzi, tessuto.
La usa tools/bard_model.py.

La luce non ha un colore: nel tessuto c'è quanto è chiara (rosso), dove si trova lungo la corrente (verde) e un po' di
caso (blu); il colore lo mette lo shader con la scala dell'elemento. Alfa: LIT prende luce, GLOW è luce, VEIL è luce che
in punta si sfalda, EYES sono gli occhi.

Guarda verso +Z, la sua sinistra è +X, il terreno è a 0. La posa di riposo è in piedi, ferma.
"""
import numpy as np

from model_core import hexes, noise, ramp, smooth

LIT, VEIL, GLOW, EYES = 255, 176, 128, 64

IRON = hexes("07080a 111418 1e2227 31363c 4b5259 727b84 a3adb4")
LINING = hexes("050506 0a0b0d 121417 1c1f23")
LEATHER = hexes("090504 180e09 2a1b11 41291a 5c3d28 7d5a3e")
WOOL = hexes("08090b 121418 1d2025 2b2f36 3d424a")
OCHRE = hexes("1c1006 3d260e 68441b 98702c c0923f")

V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)

# --- Le ossa -------------------------------------------------------------------------------------
SEAT = V(0, 1.60, -.08)      # dove si siede il domatore
LEGS = dict(FL=[(.18, 1.36, .44), (.21, 1.00, .30), (.20, .57, .42), (.20, .17, .37)],
            BL=[(.16, 1.38, -.74), (.23, 1.00, -.54), (.21, .57, -.96), (.21, .17, -.86)])
NECK = [(0, 1.50, .54), (0, 1.66, .78), (0, 1.78, .96), (0, 1.88, 1.12)]
HEAD = 1.30                  # quanto è grande la testa rispetto a come è disegnata qui sotto
DRAWN = V(0, 2.08, 1.12)     # dove sta la sua giuntura nel disegno
TAIL = [(0, 1.44, -1.02), (0, 1.40, -1.26), (0, 1.34, -1.50), (0, 1.26, -1.74), (0, 1.18, -1.98)]


def H(x, y, z):
    """Un punto della testa: dal disegno al suo posto."""
    return V(*NECK[3]) + (V(x, y, z) - DRAWN) * HEAD


def bones():
    out = [("root", None, (0, 0, 0)), ("hips", "root", (0, 1.38, -.70)), ("spine", "hips", (0, 1.42, -.30)), ("chest", "spine", (0, 1.40, .16)),
           ("saddle", "spine", SEAT)]
    for k, p in enumerate(NECK[:3]):
        out.append(("neck%d" % k, "neck%d" % (k - 1) if k else "chest", p))
    out += [("head", "neck2", NECK[3]), ("earL", "head", H(.07, 2.19, 1.08)), ("earR", "head", H(-.07, 2.19, 1.08))]
    for leg, spots in LEGS.items():
        for side in "LR":
            s = 1 if side == "L" else -1
            name = leg[0] + side
            for k, p in enumerate(spots):
                out.append((name + "abch"[k], name + "abch"[k - 1] if k else ("chest" if leg[0] == "F" else "hips"), (p[0] * s, p[1], p[2])))
    # Le ossa del segno: crescono con lo stadio, e in movimento ondeggiano.
    out += [("crown", "head", H(0, 2.18, 1.08)), ("brow", "head", H(0, 2.05, 1.33)),
            ("mane0", "neck2", (0, 1.94, .92)), ("mane1", "neck1", (0, 1.86, .74)), ("mane2", "neck0", (0, 1.77, .54)),
            ("back", "hips", (0, 1.60, -.72)), ("sideL", "spine", (.24, 1.50, -.40)), ("sideR", "spine", (-.24, 1.50, -.40))]
    out += [("tail%d" % k, "tail%d" % (k - 1) if k else "hips", p) for k, p in enumerate(TAIL)]
    return out


SIGN_BONES = ["crown", "brow", "mane0", "mane1", "mane2", "back", "sideL", "sideR"] + ["tail%d" % k for k in range(len(TAIL))]


# --- Gli attrezzi --------------------------------------------------------------------------------
def curve(keys, count):
    """Una strada morbida che passa da questi punti (di qualunque dimensione)."""
    k = [np.array(x, float) for x in keys]
    k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]
    out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s)
        f = s - i
        a, b, c, d = k[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def chain(*stops):
    """Pesi lungo una strada: stops = (a che punto da 0 a 1, osso); fra uno e l'altro si passa piano."""
    at = [q[0] for q in stops]

    def of(s):
        if s <= at[0]:
            return {stops[0][1]: 1.0}
        for k in range(len(stops) - 1):
            if s <= at[k + 1]:
                f = float(smooth(0, 1, (s - at[k]) / (at[k + 1] - at[k])))
                a, b = stops[k][1], stops[k + 1][1]
                return {a: 1.0} if a == b else {a: 1 - f, b: f}
        return {stops[-1][1]: 1.0}
    return of


def tube(m, name, path, radii, weights, sides=6, flat=1.0, across=(1, 0, 0), paint=None, density=1.0, hard=False):
    """Un tubo lungo path. across = da che parte è largo, flat = quanto è sottile nell'altra. weights: un osso, o una
    funzione da 0 (inizio) a 1 (fine)."""
    path = np.array(path, float)
    radii = np.broadcast_to(np.array(radii, float), len(path))
    steps = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    steps = steps / steps[-1]
    rows = []
    for p, d, r in zip(path, np.gradient(path, axis=0), radii):
        d = unit(d)
        s = V(*across)
        s = unit(s - d * (s @ d))
        o = np.cross(d, s)
        rows.append([p + (s * np.cos(a) + o * np.sin(a) * flat) * max(r, .002) for a in 2 * np.pi * (np.arange(sides) + .5) / sides])
    who = (lambda r, c: {weights: 1.0}) if isinstance(weights, str) else (lambda r, c: weights(steps[r]))
    m.sheet(name, rows, who, closed=True, paint=paint or name, density=density, hard=hard)


def plate(m, name, out, inn, bone, paint="iron", density=1.35, lining="lining"):
    """Una piastra col suo spessore: out e inn sono le due facce, l'orlo le unisce. Un osso solo. Il verso delle
    facce lo trova da sé."""
    out, inn = np.asarray(out, float), np.asarray(inn, float)
    rows, cols = out.shape[:2]
    who = lambda r, c: {bone: 1.0}
    n = np.zeros(3)
    for r in range(rows - 1):
        for c in range(cols - 1):
            f = np.cross(out[r + 1, c] - out[r, c], out[r, c + 1] - out[r, c]) + np.cross(out[r + 1, c + 1] - out[r + 1, c], out[r, c + 1] - out[r + 1, c + 1])
            n[0] += f @ ((out - inn)[r, c] + (out - inn)[r + 1, c + 1])
    flip = n[0] < 0
    m.sheet(name, out, who, False, flip, density=density, paint=paint, hard=True)
    m.sheet(name + "_in", inn, who, False, not flip, density=.45, paint=lining, hard=True)
    ring = [(r, 0) for r in range(rows)] + [(rows - 1, c) for c in range(1, cols)] + [(r, cols - 1) for r in range(rows - 2, -1, -1)] + [(0, c) for c in range(cols - 2, -1, -1)]
    m.sheet(name + "_rim", [[out[q] for q in ring], [inn[q] for q in ring]], who, False, flip, density=.9, paint="rim", hard=True)


# --- Il tessuto ----------------------------------------------------------------------------------
def base_of(t):
    """Quanto è chiaro ogni punto: riparo e luce dall'alto."""
    return -.02 + .56 * t["ao"] ** 1.15 + .17 * t["n"][:, 1] + .05 * t["n"][:, 2]


def edge_of(t):
    """Quanto dista dall'orlo della piastra (unità)."""
    return np.minimum(np.minimum(t["u"], 1 - t["u"]) * t["w"], np.minimum(t["v"], 1 - t["v"]) * t["h"])


BRASS = hexes("0f0b06 231a0e 3b2c17 564124 735a36 957a50")
BRASSED = {"peytral", "shoulder", "haunch", "helm", "knee"}     # le piastre col bordo d'ottone


def paint_iron(t):
    """Ferro scuro a toni pieni: ogni piastra ha il suo; il bordo è una striscia d'ottone (o di ferro nudo) coi chiodi, e la
    ruggine scende da lì, mai a macchie in mezzo."""
    p, e = t["p"], edge_of(t)
    where = t["p"].mean(axis=0)
    own = np.modf(abs(np.sin(where @ V(12.9, 78.2, 37.7))) * 4375.8)[0] - .5
    x = base_of(t) + .07 * own + .06 * (noise(p * 7, 4) - .5)
    big = t["w"] > .15 and t["h"] > .06 and t["name"] != "hoof"
    band = .021 if big else .008
    x += .16 * (e < .005) - .20 * ((e > band) & (e < band + .009)) * big
    # Un filo inciso che segue la piastra, e graffi sottili.
    x -= .11 * (np.abs(e - band - .030) < .004) * (t["w"] > .24)
    x += .13 * (np.abs(noise(p * (5, 26, 5), 9) - .5) < .012)
    col = ramp(IRON, x, t["rows"], t["cols"], .45)
    if big and t["name"] in BRASSED:
        trim = ramp(BRASS, base_of(t) + .16 + .12 * (e < .006) + .22 * (noise(p * 14, 7) - .5), t["rows"], t["cols"], .45)
        col = np.where((e < band)[:, None], trim, col)
    if big and t["name"] in BRASSED:
        # I chiodi, a passo uguale lungo il bordo.
        u, v = t["u"] * t["w"], t["v"] * t["h"]
        a, b = np.minimum(u, t["w"] - u), np.minimum(v, t["h"] - v)
        run = np.where(a < b, v, u)
        long = np.where(a < b, t["h"], t["w"])
        many_ = np.maximum(np.round(long / .13), 1)
        off = (run / long * many_) % 1 - .5
        d = np.hypot(off * long / many_, e - .0115)
        col = np.where((d < .0072)[:, None], IRON[5], np.where((d < .0120)[:, None], IRON[1], col))
    drip = smooth(.52, .66, .55 * noise(p * (15, 4, 15), 3) + .45 * noise(p * 5, 2)) * smooth(.12, .02, e)
    return col * (1 - drip[:, None]) + col * V(1.16, .74, .52) * drip[:, None]


EYE = V(.098, 2.035, 1.315)


def eye_place(p):
    """Quanto un punto della testiera è dentro il foro dell'occhio (1 = sull'orlo): una mandorla inclinata verso il naso."""
    q = (p - V(*NECK[3])) / HEAD + DRAWN
    q = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1) - EYE
    along = q @ unit(V(0, -.50, .87))
    over = q @ unit(V(0, .87, .50))
    return along, over


def eyes_of(t):
    """Dove la testiera è accesa."""
    along, over = eye_place(t["p"])
    return (np.abs(t["p"][:, 0]) > .05) & ((np.abs(along) / .056) ** 1.2 + (np.abs(over) / .014) ** 1.2 < 1)


# I punti attorno a cui il ferro si è spaccato: le crepe corrono a metà strada fra due vicini, dritte e a spigoli.
SPLITS = np.random.default_rng(12).uniform((-.42, -.05, -1.5), (.42, 2.3, 1.75), (1500, 3))


def cracks_of(t):
    """Le crepe del ferro da cui esce la luce. Dà (dove, quanto è chiara)."""
    p = t["p"]
    gap, luck = np.empty(len(p)), np.empty(len(p))
    for a in range(0, len(p), 4000):
        d = np.sqrt(((p[a:a + 4000, None] - SPLITS[None]) ** 2).sum(axis=2))
        near = np.argpartition(d, 1, axis=1)[:, :2]
        two = np.sort(np.take_along_axis(d, near, 1), axis=1)
        gap[a:a + 4000] = two[:, 1] - two[:, 0]
        near = np.sort(near, axis=1)
        luck[a:a + 4000] = np.modf(np.abs(np.sin(near[:, 0] * 12.9898 + near[:, 1] * 78.233)) * 43758.5453)[0]
    # Larghe in mezzo alla zona rotta, poi si chiudono; un po' più di metà soltanto, se no è una rete.
    wide = .013 * smooth(.48, .74, noise(p * 3.1, 51)) * (luck < .56)
    return (gap < wide) & (edge_of(t) > .006) & (t["name"] != "hoof"), .95 - .45 * gap / np.maximum(wide, 1e-6)


def slits_of(t):
    """Le fessure del fiato sul muso della testiera, tre per parte, come in un elmo."""
    p = (t["p"] - V(*NECK[3])) / HEAD + DRAWN
    x, z = np.abs(p[:, 0]), p[:, 2]
    on = np.zeros(len(p), bool)
    for k in range(3):
        on |= (np.abs(z - (1.445 + .032 * k) - (x - .06) * .5) < .0058) & (x > .036) & (x < .078 - .006 * k)
    return on


def cloth_paint(scale, base, seed, weave, amount=.3):
    def paint(t):
        x = base_of(t) + base + amount * (noise(t["p"] * weave, seed) - .5) + .07 * (noise(t["p"] * 70, seed + 1) - .5)
        return ramp(scale, x, t["rows"], t["cols"], .7)
    return paint


def paint_wool(t):
    col = cloth_paint(WOOL, .06, 6, (30, 12, 30), .22)(t)
    y = t["p"][:, 1]
    band = (np.abs(y - 1.375) < .016) | (np.abs(y - 1.335) < .006)
    trim = ramp(OCHRE, base_of(t) - .08 + .3 * (noise(t["p"] * 24, 7) - .5), t["rows"], t["cols"], .7)
    worn = noise(t["p"] * 15, 8) > .34
    return np.where((band & worn)[:, None], trim, col)


def paint_leather(t):
    col = cloth_paint(LEATHER, .05, 11, (12, 12, 12), .24)(t)
    e = edge_of(t)
    stitch = (np.abs(e - .020) < .005) & ((t["rows"] + t["cols"]) % 4 < 2) & (t["w"] > .2)
    return np.where(stitch[:, None], OCHRE[3] * .8, col)
