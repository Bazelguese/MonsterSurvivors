#!/usr/bin/env python3
"""Il libro della mappa, low poly coi pop-up (docs/superpowers/specs/2026-12-27-mappa-libro-design.md).

    python3 tools/book_model.py            prende le costruzioni dalla brughiera vera e sforna tutto
    python3 tools/book_model.py --again    con le forme prese l'ultima volta (in .godot/moor_map)
    python3 tools/book_model.py --check    solo i controlli
    ... --wood                             il libro del Bosco vecchio (tools/book_wood.py)

Scrive art/book/ (book.glb: copertina, pagine, luoghi, pezzi di carta; page.png: la terra dipinta;
oak.png) e data/zones_spike/map_book.tres (altezze, sentieri, misure). Va rilanciato (e poi si
importa) se cambiano colline, luoghi, sentieri, tane o costruzioni della brughiera.

Misure del libro: UNIT unità della brughiera sono una del libro. X a destra, Z verso chi legge, la
pagina è a quota zero o poco sopra, il dorso è a x = 0. Nel modello ogni pezzo è un nodo; UV dice
come si colora: x = brilla da solo, y = non prende la tinta di chi lo usa.
"""
import argparse, json, os, re, struct, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from model_core import noise, smooth

HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(HOME, ".godot/moor_map")
UNIT = 100.0
WIDE, DEEP = 5.7, 5.25       # il libro aperto
PIXELS = 512                 # della pagina, per unità
HALF = 240.0                 # mezzo lato della brughiera
STEP = .05                   # la griglia delle altezze
RELIEF = 4.4                 # di quanto sono alzate le colline, perché si vedano
MAX_TRIANGLES = 90000
FOLD = .34                   # attorno a che quota girano le due metà quando il libro si chiude
# I luoghi nell'ordine di StrongholdData.Landmark: raggio del cartoncino, quanto è ingrandita la costruzione.
PLACES = [("stones", .47, 2.25), ("oak", .44, 2.25), ("springs", .43, 2.25), ("tower", .46, 2.25), ("ridge", .54, 1.5), ("mill", .46, 2.25), ("bog", .52, 2.25), ("nest", .46, 2.25)]
KNOWN = [p[0] for p in PLACES] + ["father"]   # tutti i luoghi, nell'ordine di Landmark
LAIR = (.60, 1.80)
TALLER = 1.35                # le costruzioni sono anche un po' più alte del vero
ROOM = 32.0                  # quanto attorno a un luogo è roba sua
PAINT = dict(moor_rocks=(108, 110, 108), moor_stone=(126, 128, 128), moor_wood=(112, 86, 58), moor_iron=(74, 76, 84), moor_shell=(178, 170, 150), moor_dead=(70, 56, 48), moor_reeds=(136, 122, 74))
LEATHER, LEAF, BRASS, EDGE = (72, 47, 36), (128, 116, 98), (122, 92, 46), (142, 132, 114)
rng = np.random.RandomState(7)


class Sheet:
    """Un pezzo di carta: triangoli con un colore ciascuno."""
    def __init__(self):
        self.tris, self.colors, self.flags, self.uv = [], [], [], None

    def add(self, tris, color, glow=0.0, keep=0.0, vary=.12):
        tris = np.asarray(tris, float).reshape(-1, 3, 3)
        flat = np.linalg.norm(np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]), axis=1) < 1e-9
        tris = tris[~flat]
        self.tris.append(tris)
        self.colors.append(np.clip(np.asarray(color, float) * (1 + vary * (rng.rand(len(tris), 1) - .5)), 0, 255))
        self.flags.append(np.tile((glow, keep), (len(tris), 1)))
        return self

    def moved(self, by):
        self.tris = [t + by for t in self.tris]
        return self

    def arrays(self):
        t, c, f = np.concatenate(self.tris), np.concatenate(self.colors) / 255, np.concatenate(self.flags)
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        uv = np.repeat(f, 3, 0) if self.uv is None else self.uv
        return t.reshape(-1, 3), np.repeat(n, 3, 0), np.repeat(c, 3, 0), uv


# --- La brughiera ------------------------------------------------------------------------------
def shapes(again, raw=RAW, scene="moor_map_bake"):
    if not again:
        os.makedirs(raw, exist_ok=True)
        run = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 640x360x24", os.path.join(HOME, "tools/godot.sh"), "--path", HOME, "--resolution", "640x360",
                              f"res://scenes/tests/{scene}.tscn", "--", f"--to={raw}", "--part=4"], capture_output=True, text=True)
        if "forme:" not in run.stdout or "SCRIPT ERROR" in run.stdout + run.stderr:
            sys.exit((run.stdout + run.stderr)[-3000:])
    told = json.load(open(os.path.join(raw, "shapes.json")))
    points = np.fromfile(os.path.join(raw, "shapes.bin"), np.float32).reshape(-1, 3).astype(float)
    parts, at = [], 0
    for kind, count, x, z in told["parts"]:
        parts.append((kind, points[at:at + count], x, z))
        at += count
    return told, parts


def hills():
    row = re.search(r"\nhills = .*", open(os.path.join(HOME, "data/terrain/moor.tres")).read()).group()
    return np.array([[float(v) for v in one.split(",")] for one in re.findall(r"Vector4\(([^)]*)\)", row)])


class Land:
    """La terra sulla pagina: dove sta ogni punto, e quanto è alto. Quella del Bosco è in book_wood.py."""
    unit, mid = UNIT, (0.0, 0.0)       # quante unità della terra fanno una del libro, e quale punto sta in mezzo
    cards, lair = PLACES, LAIR         # nell'ordine dei luoghi di ZonesConfig
    grid = (60, 54)                    # le faccette della pagina
    area = (-236.0, -236.0, 472.0, 472.0)   # dove può stare qualcosa (x, z, larga, alta)
    out, data = "art/book", "data/zones_spike/map_book.tres"
    sky = (-240.0, -240.0, 480.0, 480.0)    # fin dove può arrivare il temporale
    off_road = 1.5                     # quanto pesa lasciare i sentieri, per chi cerca la strada
    shape = ""                         # la MapShape che dice dove si può andare ("" = in tutto quel rettangolo)

    def __init__(self, told):
        self.hills = hills()
        self.take(told)

    def take(self, told):
        self.places = [(x, z) for x, z, _ in told["places"]]
        self.pools = [p for _, _, p in told["places"]]
        self.lairs = [tuple(v) for v in told["lairs"]]
        self.paths = told["paths"]

    def real(self, x, z):
        h = np.zeros(np.shape(x))
        for a, b, r, t in self.hills:
            q = np.clip(1 - ((x - a) ** 2 + (z - b) ** 2) / r ** 2, 0, 1)
            h = np.maximum(h, t * q * q * (3 - 2 * q))
        return h

    def height(self, X, Z):
        x, z = np.asarray(X, float) * UNIT, np.asarray(Z, float) * UNIT
        calm = np.ones(np.shape(x))
        for a, b in self.places:
            calm = np.minimum(calm, smooth(36, 60, np.hypot(x - a, z - b)))
        for a, b in self.lairs:
            calm = np.minimum(calm, smooth(52, 80, np.hypot(x - a, z - b)))
        inside = smooth(HALF, HALF - 25, np.maximum(abs(x), abs(z)))
        return leaf(X) + self.real(x, z) / UNIT * RELIEF * calm * inside

    def page(self, x, z):
        """Il posto sulla pagina di un punto della terra."""
        return (np.asarray(x) - self.mid[0]) / self.unit, (np.asarray(z) - self.mid[1]) / self.unit

    def road(self, k):
        """Un sentiero, punto per punto, in unità della brughiera: ondeggia appena."""
        a, b, c, e = self.paths[k]
        u = np.linspace(0, 1, max(8, int(np.hypot(c - a, e - b) / 5)))
        out = np.sin(u * np.pi) * np.sin(u * 9 + a) * 4
        length = np.hypot(c - a, e - b)
        return np.stack([a + (c - a) * u - (e - b) / length * out, b + (e - b) * u + (c - a) / length * out], 1)

    def spur(self, k):
        """La tana dove porta questo sentiero (-1 = nessuna)."""
        for n, (x, z) in enumerate(self.lairs):
            if min(np.hypot(self.paths[k][0] - x, self.paths[k][1] - z), np.hypot(self.paths[k][2] - x, self.paths[k][3] - z)) < 12:
                return n
        return -1

    def painted(self):
        return painted(self)

    def scatter(self, book, parts):
        scatter(self, book, parts)

    def open_spots(self):
        return open_spots(self)

    def one(self, X, Z):
        return float(self.height(np.array([X]), np.array([Z]))[0])


def leaf(X):
    """Una pagina di un libro aperto: scende nella piega, si gonfia, poi cala verso il bordo."""
    a = np.abs(X)
    return .20 * (1 - np.exp(-a / .10)) + .10 * np.exp(-((a - .55) / .55) ** 2) - .012 * a


# --- La pagina dipinta ---------------------------------------------------------------------------
def blank():
    """La carta: grigia, consumata ai bordi, scura nella piega. Un punto ogni tre: colori, posti, rumore."""
    w, h, s = int(WIDE * PIXELS), int(DEEP * PIXELS), 3
    yy, xx = np.mgrid[0:h // s, 0:w // s]
    X, Z = xx * s / PIXELS - WIDE / 2, yy * s / PIXELS - DEEP / 2
    p = np.stack([X.ravel(), Z.ravel(), 0 * X.ravel()], 1)
    nz = lambda f, seed: noise(p * f + seed * 17.3, seed).reshape(X.shape)
    grain = nz(60, 1) * .5 + nz(150, 2) * .5
    img = np.array([140, 132, 118.]) * (1.06 - .22 * np.clip((nz(1.3, 3) * .6 + nz(3.7, 4) * .4) * .9 + .12 * (grain - .5), 0, 1)[..., None])
    worn = smooth(.42, 0, np.minimum(WIDE / 2 - abs(X), DEEP / 2 - abs(Z)) + .22 * (nz(6, 5) - .5))[..., None]
    img = img * (1 - .55 * worn) + np.array([78, 72, 64.]) * .6 * worn
    img *= 1 - .5 * np.exp(-(abs(X) / .12) ** 1.2)[..., None]
    return img, X, Z, nz


def painted(land):
    w, h = int(WIDE * PIXELS), int(DEEP * PIXELS)
    img, X, Z, nz = blank()
    # La terra: acquerello torbido, più chiaro sulle colline.
    x, z = X * UNIT, Z * UNIT
    out = np.maximum(abs(x), abs(z)) + 9 * (nz(5, 6) - .5)
    wash = smooth(.35, .65, nz(2.2, 7) * .6 + nz(7, 8) * .4)[..., None]
    hue = np.array([86, 84, 76.]) * (1 - wash) + np.array([82, 98, 84.]) * wash
    heath = smooth(.56, .74, nz(1.7, 9) * .7 + nz(9, 10) * .3)[..., None] * .55
    hue = hue * (1 - heath) + np.array([104, 88, 100.]) * heath
    hue = hue * (.80 + .34 * nz(26, 11)[..., None]) + (land.real(x, z) / 4)[..., None] * np.array([34, 32, 26])
    share = .80 * smooth(238, 226, out)[..., None]
    img = (img * (1 - share) + hue * share) * (1 - .55 * np.exp(-((out - 232) / 2.2) ** 2)[..., None])
    page = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
    pen = ImageDraw.Draw(page, "RGBA")
    px = lambda a, b: ((a / UNIT + WIDE / 2) * PIXELS, (b / UNIT + DEEP / 2) * PIXELS)
    for a, b, r, _ in land.hills:  # tratteggio a china dalla parte in ombra
        for _ in range(int(r * 2.2)):
            turn, near = rng.uniform(-.5, 2.2), r * rng.uniform(.45, .95)
            pen.line([px(a + np.cos(turn) * near, b + np.sin(turn) * near), px(a + np.cos(turn) * (near + r * .22), b + np.sin(turn) * (near + r * .22))], fill=(24, 20, 18, 110), width=3)
    for k in range(len(land.paths)):
        if land.spur(k) < 0:
            line = [px(*q) for q in land.road(k)]
            pen.line(line, fill=(30, 25, 20, 150), width=26, joint="curve")
            pen.line(line, fill=(166, 158, 140, 240), width=18, joint="curve")
            for a, b in zip(line[:-1], line[1:]):
                pen.line([a, (a[0] * .45 + b[0] * .55, a[1] * .45 + b[1] * .55)], fill=(98, 82, 62, 200), width=4)
    margins(pen)
    return page.filter(ImageFilter.GaussianBlur(.6))


def margins(pen, sides=(-1, 1)):
    """Ai margini: appunti (segni, non parole) e la rosa dei venti."""
    for side in sides:
        for r in range(9):
            y, x0 = (-1.9 if side < 0 else 1.0) + r * .13, side * (WIDE / 2 - .23) - .16
            xs = np.linspace(x0, x0 + rng.uniform(.20, .32), 24)
            ys = y + .012 * np.sin(xs * 150 + r) + .008 * rng.randn(24)
            pen.line([((a + WIDE / 2) * PIXELS, (b + DEEP / 2) * PIXELS) for a, b in zip(xs, ys)], fill=(40, 32, 28, 170), width=4)
    cx, cy = (WIDE - .23) * PIXELS, (DEEP / 2 - 1.85) * PIXELS
    for k in range(8):
        a = k * np.pi / 4 - np.pi / 2
        tip = (cx + np.cos(a) * (98 if k % 2 == 0 else 54), cy + np.sin(a) * (98 if k % 2 == 0 else 54))
        for sign, color in ((1, (34, 27, 24, 230)), (-1, (120, 104, 82, 230))):
            pen.polygon([(cx, cy), (cx + np.cos(a + sign * .39) * 23, cy + np.sin(a + sign * .39) * 23), tip], fill=color, outline=(34, 27, 24, 230))


def oak():
    """La Quercia ritagliata: nel gioco il foglio dice solo dove c'è legno e dove la ferita del fulmine."""
    raw = np.array(Image.open(os.path.join(HOME, "art/moor/oak.png")).convert("RGBA")).astype(float)
    wound = (raw[..., 1] > 150) & (raw[..., 2] < 90)
    out = np.where(wound[..., None], (232, 204, 128), np.array([36, 28, 28]) + raw[..., :1] * .11)
    return Image.fromarray(np.concatenate([out, raw[..., 3:]], -1).clip(0, 255).astype(np.uint8))


# --- Il libro ------------------------------------------------------------------------------------
def quads(rows):
    out = []
    for a, b, c, d in rows:
        out += [(a, b, c), (a, c, d)]
    return out


def box(a, b):
    v = np.array([[(a, b)[i >> k & 1][k] for k in range(3)] for i in range(8)], float)
    f = [(0, 2, 3), (0, 3, 1), (4, 5, 7), (4, 7, 6), (0, 1, 5), (0, 5, 4), (2, 6, 7), (2, 7, 3), (0, 4, 6), (0, 6, 2), (1, 3, 7), (1, 7, 5)]
    return v[np.array(f)]


def tube(points, radii, sides=7, flat=1.0, up=(0, 1, 0)):
    points, rows, out = np.array(points, float), [], []
    for k in range(len(points)):
        t = points[min(k + 1, len(points) - 1)] - points[max(k - 1, 0)]
        t /= np.linalg.norm(t)
        side = np.cross(t, up)
        side /= np.linalg.norm(side)
        a = np.arange(sides) * 2 * np.pi / sides + np.pi / sides
        rows.append(points[k] + radii[k] * (np.cos(a)[:, None] * side + flat * np.sin(a)[:, None] * np.cross(side, t)))
    for a, b in zip(rows[:-1], rows[1:]):
        for j in range(sides):
            k = (j + 1) % sides
            out += [(a[j], a[k], b[k]), (a[j], b[k], b[j])]
    for row, sign in ((rows[0], 1), (rows[-1], -1)):
        for j in range(sides):
            out.append((row.mean(0), row[(j + 1) % sides], row[j])[::sign] if sign > 0 else (row.mean(0), row[j], row[(j + 1) % sides]))
    return outward(np.array(out), points.mean(0))


def outward(tris, middle=None):
    """Le facce di un pezzo chiuso, girate verso fuori."""
    n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    if np.einsum("ij,ij->i", tris[:, 0] - tris.reshape(-1, 3).mean(0), n).sum() < 0:
        tris = tris[:, ::-1]
    return tris


def binding(side):
    """Metà della copertina, coi fogli sotto e gli angoli d'ottone."""
    s, x1 = Sheet(), WIDE / 2 + .12
    s.add(box((min(0, side * x1), -.10, -DEEP / 2 - .12), (max(0, side * x1), -.01, DEEP / 2 + .12)), LEATHER)
    for u in range(7):
        xs = np.linspace(0, WIDE / 2 - .02 * u + .012 * rng.rand(), 14) * side
        y = leaf(xs) * (1 - u / 7.5) - .012
        tone = np.array(LEAF) * (.98 - .10 * (u % 2))
        for z, turn in ((DEEP / 2 - .012 * u, side), (-DEEP / 2 + .012 * u, -side)):
            s.add([t[::int(turn)] for t in quads([[(xs[a], -.01, z), (xs[a + 1], -.01, z), (xs[a + 1], y[a + 1], z), (xs[a], y[a], z)] for a in range(13)])], tone)
        x = xs[-1]
        s.add([t[::side] for t in quads([[(x, -.01, DEEP / 2), (x, -.01, -DEEP / 2), (x, y[-1], -DEEP / 2), (x, y[-1], DEEP / 2)]])], tone)
    for sz in (-1, 1):
        cx, cz = side * (x1 + .01), sz * (DEEP / 2 + .13)
        s.add([[(cx, .0, cz), (cx - side * .42, .0, cz), (cx, .0, cz - sz * .42)][::-side * sz]], BRASS)
    return s


def pages(land):
    """Le due pagine, piegate a faccette come carta."""
    gx = np.linspace(-WIDE / 2, WIDE / 2, land.grid[0])
    if land.grid[0] > 60:  # con una griglia fitta le colonne finirebbero addosso a quelle della piega
        gx = gx[abs(gx) > .2]
    gx = np.unique(np.concatenate([gx, [-.03, 0, .03, -.09, .09, -.18, .18]]))
    gz = np.linspace(-DEEP / 2, DEEP / 2, land.grid[1])
    A, B = np.meshgrid(gx, gz)
    free = (abs(A) > .2) & (abs(A) < WIDE / 2 - .01) & (abs(B) < DEEP / 2 - .01)
    loose = .06 if land.grid[0] <= 60 else .026
    A, B = A + free * (rng.rand(*A.shape) - .5) * loose, B + free * (rng.rand(*A.shape) - .5) * loose
    v = np.stack([A, land.height(A, B), B], -1)
    halves = {-1: [], 1: []}
    for i in range(len(gz) - 1):
        for j in range(len(gx) - 1):
            a, b, c, d = v[i, j], v[i, j + 1], v[i + 1, j], v[i + 1, j + 1]
            halves[-1 if gx[j] < -1e-9 else 1] += [(a, c, b), (b, c, d)] if (i + j) % 2 else [(a, d, b), (a, c, d)]
    out = {}
    for side, tris in halves.items():
        s = Sheet().add(tris, (255, 255, 255), vary=0)
        flat = np.concatenate(s.tris).reshape(-1, 3)
        s.uv = np.stack([(flat[:, 0] + WIDE / 2) / WIDE, (flat[:, 2] + DEEP / 2) / DEEP], 1)
        out[side] = s
    return out


def card(radius, seed, thick=.07, count=26):
    """Il cartoncino di un luogo, tagliato a mano: il sopra prende la tinta, il taglio no."""
    q, s = np.random.RandomState(seed), Sheet()
    a = np.arange(count) * 2 * np.pi / count
    r = radius * (1 + .09 * (q.rand(count) - .5))
    P = np.stack([np.cos(a) * r, 0 * a, np.sin(a) * r], 1)
    k = np.roll(np.arange(count), -1)
    s.add([((0, 0, 0), P[k[j]] * .955, P[j] * .955) for j in range(count)], (255, 255, 255), vary=.05)
    down = np.array([0, thick, 0])
    s.add(quads([(P[k[j]] * .955, P[k[j]], P[j], P[j] * .955) for j in range(count)]) + quads([(P[j], P[k[j]], P[k[j]] - down, P[j] - down) for j in range(count)]), EDGE, keep=1)
    return s


def disc(at, radius, count=9, y=0.0):
    a = np.arange(count) * 2 * np.pi / count
    P = np.array(at) + np.stack([np.cos(a) * radius, 0 * a + y, np.sin(a) * radius], 1)
    return [(np.array(at) + (0, y, 0), P[(j + 1) % count], P[j]) for j in range(count)]


def bush(at, r, low, top, sheet):
    x, y, z = at
    a = np.arange(5) * 2 * np.pi / 5 + rng.rand() * 6
    b = np.stack([x + np.cos(a) * r, np.full(5, y - .01), z + np.sin(a) * r], 1)
    m = np.stack([x + np.cos(a + .6) * r * .8, np.full(5, y + r * .9), z + np.sin(a + .6) * r * .8], 1)
    sides, crown = [], []
    for j in range(5):
        k = (j + 1) % 5
        sides += [(b[j], m[j], b[k]), (b[k], m[j], m[k])]
        crown.append((m[j], (x, y + r * 1.6, z), m[k]))
    sheet.add(sides, low)
    sheet.add(crown, top)


def props(book):
    """I pezzi che il gioco sparge o muove: ginestra, fiamma, onda, rovo, nuvola, fulmine, anello, sguardo."""
    both = lambda t: list(t) + [q[::-1] for q in t]
    s = Sheet()
    bush((0, 0, 0), 1.0, (64, 78, 44), (158, 122, 44), s)
    book["bush"] = s
    s = Sheet()
    for k in range(3):
        c, d = np.cos(k * np.pi / 3), np.sin(k * np.pi / 3)
        for size, color, glow in ((1.0, (120, 40, 26), .25), (.62, (206, 104, 34), .7)):
            line = np.array([(-.6, 0), (-.72, .7), (-.3, 1.3), (-.34, 1.9), (.06, 1.25), (.2, 2.6), (.52, 1.5), (.7, .6), (.5, 0)]) * size
            P = np.stack([line[:, 0] * c, line[:, 1], line[:, 0] * d], 1) + np.array([-d, 0, c]) * (.02 if size < 1 else 0)
            s.add(both([((0, .1, 0), P[j], P[j + 1]) for j in range(len(P) - 1)]), color, glow=glow)
    book["flame"] = s
    s = Sheet()
    s.add(disc((0, 0, 0), 1.0, 8), (52, 82, 98))
    s.add(disc((0, 0, 0), .6, 7, .03), (74, 112, 128))
    for k in range(3):
        x, z = (k - 1) * .55, (k % 2) * .5 - .2
        s.add(both([((x - .25, .03, z), (x, .42, z), (x + .1, .03, z)), ((x, .42, z), (x + .26, .30, z), (x + .1, .03, z))]), (150, 172, 176))
    book["wave"] = s
    s = Sheet()
    for k in range(6):
        a = k * np.pi / 3 + .3
        c, d = np.cos(a), np.sin(a)
        s.add(tube([(0, -.05, 0), (c * .45, .9, d * .45), (c * 1.1, 1.25 + .25 * (k % 2), d * 1.1), (c * 1.55, .75, d * 1.55)], [.17, .13, .09, .015], 4), (62, 43, 67))
    for x in (-.17, .17):
        s.add(both(disc((0, 0, 0), .11, 6)), (255, 34, 48), glow=1.0)
        s.tris[-1] = np.stack([s.tris[-1][..., 0] + x, s.tris[-1][..., 2] + .95, s.tris[-1][..., 1] + .62], -1)
    book["thorn"] = s
    s = Sheet()
    for n, (dy, dz, size) in enumerate(((0, .08, 1.0), (.10, 0, .84), (.20, -.08, .64))):
        a = np.arange(40) * np.pi / 20
        k = (1 + .16 * abs(np.sin(a * 3.5 + n))) * size
        P = np.stack([np.cos(a) * k + .08 * n - .08, np.sin(a) * .30 * k + dy, np.full(40, dz)], 1)
        s.add(both([(P.mean(0), P[j], P[(j + 1) % 40]) for j in range(40)]), np.array([84, 98, 128]) * (1 - .16 * n), vary=.02)
    book["cloud"] = s
    line = np.array([(.03, 0), (-.05, -.20), (.0, -.19), (-.05, -.42), (.07, -.14), (.015, -.15), (.09, 0)])
    P = np.concatenate([line, np.zeros((7, 1))], 1)
    book["bolt"] = Sheet().add(both([(P[0], P[1], P[5]), (P[0], P[5], P[6]), (P[1], P[2], P[5]), (P[2], P[4], P[5]), (P[2], P[3], P[4])]), (255, 214, 110), glow=.9, vary=0)
    # L'anello di stoffa attorno a ciò che si guarda, coi punti di cucito.
    s, count = Sheet(), 48
    a = np.arange(count + 1) * 2 * np.pi / count
    ring = lambda r, y: np.stack([np.cos(a) * r, np.full(count + 1, y), np.sin(a) * r], 1)
    A, B, C, D = ring(1.0, 0), ring(1.02, .05), ring(1.09, .05), ring(1.11, 0)
    for j in range(count):
        s.add(quads([(P[j + 1], Q[j + 1], Q[j], P[j]) for P, Q in ((A, B), (B, C), (C, D))]), (138, 70, 16) if j % 2 else (224, 138, 34), vary=.05)
    book["ring"] = s
    # Da che parte si guarda: una punta di freccia di stoffa, stesa davanti ai piedi (verso -z).
    s = Sheet()
    s.add([((0, .02, -.36), (-.15, .02, -.10), (0, .035, -.15)), ((0, .02, -.36), (0, .035, -.15), (.15, .02, -.10))], (224, 138, 34), glow=.35)
    book["look"] = s


def flag(book):
    """La bandierina del segno, alta uno: un'asta di legno e un drappo di stoffa ocra a coda di rondine, con due pieghe."""
    both = lambda t: list(t) + [q[::-1] for q in t]
    s = Sheet()
    s.add(tube([(0, -.04, 0), (.004, .5, .003), (0, 1.0, 0)], [.028, .022, .017], 5, up=(1, 0, 0)), (96, 72, 50))
    s.add(tube([(0, 1.0, 0), (0, 1.045, 0), (0, 1.075, 0)], [.018, .040, .008], 6, up=(1, 0, 0)), (196, 164, 98), glow=.1)
    s.add(disc((0, 0, 0), .085, 7, .012), (58, 42, 32))
    xs, zs = (.015, .22, .42, .66), (0, .055, -.035, .03)
    tops, lows = (.98, .965, .94, .95), (.54, .545, .56, .53)
    for j in range(3):
        a, b = (xs[j], tops[j], zs[j]), (xs[j + 1], tops[j + 1], zs[j + 1])
        c, d = (xs[j + 1], lows[j + 1], zs[j + 1]), (xs[j], lows[j], zs[j])
        tone = np.array((228, 140, 34)) * (1.0, .84, 1.06)[j]
        if j < 2:
            s.add(both(quads([(a, b, c, d)])), tone, glow=.22, vary=.02)
        else:  # la coda di rondine
            m = (xs[2] + .10, (tops[2] + lows[2]) / 2, zs[2] + .02)
            s.add(both([(a, b, m), (a, m, d), (d, m, c)]), tone, glow=.22, vary=.02)
    book["flag"] = s


def on_card(land, book, k, name, radius, size, parts):
    """La costruzione vera di un luogo, in piedi sul suo cartoncino; l'origine è il centro del cartoncino."""
    x, z = land.places[k]
    s, scale = Sheet(), size / land.unit
    for kind, points, a, b in parts:
        if np.hypot(a - x, b - z) < ROOM + (12 if name == "ridge" else 0):
            low = land.real(np.array([a]), np.array([b]))[0]
            s.add(np.stack([(points[:, 0] - x) * scale, (points[:, 1] - low) * scale * TALLER, (points[:, 2] - z) * scale], 1), PAINT[kind])
    for a, b, wide in land.pools[k]:
        r = wide * scale * 1.05
        if name == "springs":
            s.add(disc((a * scale, 0, b * scale), r, 9, .012), (150, 146, 132), keep=1)
            s.add(disc((a * scale, 0, b * scale), r * .74, 9, .02), (52, 112, 116), glow=.12, keep=1)
        else:
            s.add(disc((a * scale, 0, b * scale), r * .9, 9, .012), (44, 32, 28), keep=1)
    if not s.tris:
        return
    book["place_" + name] = s


def build(land, parts):
    book = {}
    for side, tail in ((-1, "l"), (1, "r")):
        book["cover_" + tail] = binding(side)
    for side, half in pages(land).items():
        book["land_" + ("l" if side < 0 else "r")] = half
    for k, (name, radius, size) in enumerate(land.cards):
        book["card_" + name] = card(radius, k)
        on_card(land, book, k, name, radius, size, parts)
    # La tana: una sola, che il gioco mette dov'è stata sorteggiata. Il ferro di cavallo si apre verso il centro della mappa.
    x, z = land.lairs[0]
    s, scale = Sheet(), land.lair[1] / land.unit
    for kind, points, a, b in parts:
        if np.hypot(a - x, b - z) < 36:
            low = land.real(np.array([a]), np.array([b]))[0]
            s.add(np.stack([(points[:, 0] - x) * scale, (points[:, 1] - low) * scale * TALLER, (points[:, 2] - z) * scale], 1), PAINT[kind])
    book["place_lair"] = s
    book["card_lair"] = card(land.lair[0], 9)
    s = Sheet()
    for radius, color, y, glow in ((.42, (46, 20, 36), .008, 0), (.31, (120, 30, 72), .014, .55), (.17, (232, 70, 140), .02, 1.0)):
        s.add(disc((0, 0, 0), radius, 20, y), color, glow=glow, keep=1)
    book["hole_lair"] = s
    # Il sentiero che porta a ogni tana: se ne vede uno solo.
    for k in range(len(land.paths)):
        n = land.spur(k)
        if n >= 0:
            line = np.stack(land.page(*land.road(k).T), 1)
            way = np.gradient(line, axis=0)
            aside = np.stack([-way[:, 1], way[:, 0]], 1) / np.linalg.norm(way, axis=1, keepdims=True)
            s = Sheet()
            rim = [np.stack([q[:, 0], land.height(q[:, 0], q[:, 1]) + .016, q[:, 1]], 1) for q in (line - aside * .026, line - aside * .018, line + aside * .018, line + aside * .026)]
            for c, (P, Q) in enumerate(zip(rim[:-1], rim[1:])):
                s.add(quads([(P[j], P[j + 1], Q[j + 1], Q[j]) for j in range(len(line) - 1)]), (118, 110, 96) if c == 1 else (52, 46, 40), vary=.04)
            t = s.tris
            s.tris = [np.where((np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, 1] < 0)[:, None, None], q[:, ::-1], q) for q in t]
            book["spur_%d" % n] = s
    land.scatter(book, parts)
    props(book)
    # Il dorso, largo 1: il gioco lo stira fra le due copertine mentre il libro si apre.
    book["spine"] = Sheet().add(box((-.5, -.045, -DEEP / 2 - .12), (.5, .045, DEEP / 2 + .12)), LEATHER)
    flag(book)
    return book


def clear(land, x, z, room=6.0):
    """Lontano da luoghi, tane e sentieri (in unità della brughiera)."""
    if any(np.hypot(x - a, z - b) < PLACES[k][1] * UNIT + room for k, (a, b) in enumerate(land.places)) or any(np.hypot(x - a, z - b) < LAIR[0] * UNIT + room for a, b in land.lairs):
        return False
    for a, b, c, e in land.paths:
        A, way = np.array([a, b]), np.array([c - a, e - b])
        u = np.clip(np.dot((x - a, z - b), way) / np.dot(way, way), 0, 1)
        if np.hypot(*(A + way * u - (x, z))) < 8.0:
            return False
    return True


def open_spots(land, count=2600):
    """Dove il gioco può spargere cose sulla pagina (il quarto che cambia): fuori da luoghi e sentieri, non troppo vicini fra loro."""
    q, out = np.random.RandomState(12), []
    lines = np.concatenate([land.road(k) for k in range(len(land.paths)) if land.spur(k) < 0])
    middles, rooms = np.array(land.places), np.array([p[1] * UNIT + 5 for p in PLACES])
    for x, z in q.uniform(-234, 234, (count * 8, 2)):
        if len(out) == count:
            break
        if (np.hypot(*(middles - (x, z)).T) < rooms).any() or np.hypot(*(lines - (x, z)).T).min() < 6.5 or (out and np.hypot(*(np.array(out) - (x, z)).T).min() < 5.2):
            continue
        out.append((x, z))
    return np.array(out)


def scatter(land, book, parts):
    """Quello che c'è sempre: i massi veri, fuori dai luoghi, e ciuffi d'erica."""
    halves = {-1: Sheet(), 1: Sheet()}
    for kind, points, a, b in parts:
        far = max(abs(a), abs(b))
        near = min([np.hypot(a - x, b - z) - PLACES[k][1] * UNIT for k, (x, z) in enumerate(land.places)] + [np.hypot(a - x, b - z) - LAIR[0] * UNIT for x, z in land.lairs])
        if far > 246 or near < 3:
            continue
        s = (1.5 if far > 225 else 2.0) / UNIT
        y, low = land.one(a / UNIT, b / UNIT), land.real(np.array([a]), np.array([b]))[0]
        halves[-1 if a < 0 else 1].add(np.stack([a / UNIT + (points[:, 0] - a) * s, y + (points[:, 1] - low) * s * 1.5, b / UNIT + (points[:, 2] - b) * s], 1), np.array(PAINT[kind]) * .72)
    count = 0
    while count < 380:
        x, z = rng.uniform(-230, 230, 2)
        if clear(land, x, z) and noise(np.array([[x * .02, z * .02, 9.]]), 6)[0] > .5:
            bush((x / UNIT, land.one(x / UNIT, z / UNIT), z / UNIT), rng.uniform(.020, .038), (58, 64, 48), (104, 72, 92) if rng.rand() < .45 else (82, 90, 62), halves[-1 if x < 0 else 1])
            count += 1
    book["wild_l"], book["wild_r"] = halves[-1], halves[1]


# --- Scrivere --------------------------------------------------------------------------------------
def write_glb(path, book):
    blob, views, accessors, meshes, nodes = bytearray(), [], [], [], []
    for name, sheet in book.items():
        point, normal, color, uv = sheet.arrays()
        attributes = {}
        for key, data, kind in (("POSITION", point, "VEC3"), ("NORMAL", normal, "VEC3"), ("COLOR_0", color, "VEC3"), ("TEXCOORD_0", uv, "VEC2")):
            data = data.astype("<f4")
            views.append(dict(buffer=0, byteOffset=len(blob), byteLength=data.nbytes, target=34962))
            blob.extend(data.tobytes())
            accessors.append(dict(bufferView=len(views) - 1, componentType=5126, count=len(data), type=kind))
            if key == "POSITION":
                accessors[-1].update(min=data.min(0).tolist(), max=data.max(0).tolist())
            attributes[key] = len(accessors) - 1
        meshes.append(dict(name=name, primitives=[dict(attributes=attributes)]))
        nodes.append(dict(name=name, mesh=len(meshes) - 1))
    doc = dict(asset=dict(version="2.0", generator="Monster Survivors, forno del libro"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes,
               accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def tops(land):
    """A che quota sta il cartoncino di ogni luogo e di ogni tana: sopra la terra che ha sotto."""
    out = []
    for (x, z), radius in [(p, land.cards[k][1]) for k, p in enumerate(land.places)] + [(p, land.lair[0]) for p in land.lairs]:
        a, r = np.meshgrid(np.linspace(0, 6.28, 24), (0, radius * .5, radius))
        x, z = land.page(x, z)
        out.append(float(land.height(x + np.cos(a) * r, z + np.sin(a) * r).max()) + .022)
    return out


def write_data(land, book):
    cols, rows = int(round(WIDE / STEP)) + 1, int(round(DEEP / STEP)) + 1
    A, B = np.meshgrid(np.linspace(-WIDE / 2, WIDE / 2, cols), np.linspace(-DEEP / 2, DEEP / 2, rows))
    row = lambda values, digits=3: ", ".join(f"{v:.{digits}f}".rstrip("0").rstrip(".") for v in values)
    # I luoghi nell'ordine di Landmark, e la tana in fondo; chi in questa terra non c'è resta a zero.
    at = {p[0]: k for k, p in enumerate(land.cards)}
    names = KNOWN[:max(KNOWN.index(n) for n in at) + 1]
    tall = [max(float(np.concatenate(book["place_" + n].tris)[..., 1].max()) if "place_" + n in book else 0, .60 if n == "oak" else 0) for n in names + ["lair"]]
    high = tops(land)
    radii, high_of = [land.cards[at[n]][1] if n in at else 0 for n in names], [high[at[n]] if n in at else 0 for n in names]
    lines = ['[gd_resource type="Resource" script_class="ZonesMapBookData" format=3]\n',
             '[ext_resource type="Script" path="res://scripts/zones_spike/zones_map_book_data.gd" id="1"]', f'[ext_resource type="PackedScene" path="res://{land.out}/book.glb" id="2"]',
             f'[ext_resource type="Texture2D" path="res://{land.out}/page.png" id="3"]', '[ext_resource type="Texture2D" path="res://art/book/oak.png" id="4"]', *([f'[ext_resource type="Resource" path="res://{land.shape}" id="5"]'] if land.shape else []),
             '\n[resource]', 'script = ExtResource("1")', 'model = ExtResource("2")', 'page = ExtResource("3")', 'oak = ExtResource("4")', f"unit = {land.unit}", f"off_road = {land.off_road}", f"origin = Vector2({land.mid[0]}, {land.mid[1]})", "area = Rect2(%s, %s, %s, %s)" % land.area, "sky = Rect2(%s, %s, %s, %s)" % land.sky, *(['shape = ExtResource("5")'] if land.shape else []), f"size = Vector2({WIDE}, {DEEP})", f"fold = {FOLD}",
             "names = PackedStringArray(" + ", ".join(f'"{n}"' for n in names + ["lair"]) + ")",
             f"radii = PackedFloat32Array({row(radii + [land.lair[0]])})", f"talls = PackedFloat32Array({row(tall)})",
             f"tops = PackedFloat32Array({row(high_of)})", f"lair_tops = PackedFloat32Array({row(high[len(land.cards):])})",
             "spurs = PackedInt32Array(" + ", ".join(str(land.spur(k)) for k in range(len(land.paths))) + ")",
             "roads = Array[PackedVector2Array]([" + ", ".join("PackedVector2Array(" + row(land.road(k).reshape(-1), 1) + ")" for k in range(len(land.paths))) + "])",
             f"spots = PackedVector2Array({row(land.open_spots().reshape(-1), 1)})",
             f"columns = {cols}", f"heights = PackedFloat32Array({row(land.height(A, B).reshape(-1))})"]
    open(os.path.join(HOME, land.data), "w").write("\n".join(lines) + "\n")


def checks(land, book):
    wrong = []
    say = lambda good, what: (print("[ok]" if good else "[NO]", what), wrong.append(what) if not good else None)
    count = sum(len(np.concatenate(s.tris)) for s in book.values())
    say(count <= MAX_TRIANGLES, f"triangoli: {count} su {MAX_TRIANGLES}")
    say(all(np.isfinite(np.concatenate(s.tris)).all() for s in book.values()), "nessun punto perso")
    say({"place_" + n for n, _, _ in land.cards if n != "oak"} | {"spur_%d" % n for n in {land.spur(k) for k in range(len(land.paths))} - {-1}} | {"place_lair", "flag"} <= set(book), "ogni luogo ha la sua costruzione, ogni tana il suo sentiero, il segno la sua bandierina")
    cards = [(n, r, *land.page(*p)) for (n, r, _), p in zip(land.cards, land.places)] + [("tana", land.lair[0], *land.page(*p)) for p in land.lairs]
    say(all(abs(x) + r < WIDE / 2 and abs(z) + r < DEEP / 2 for _, r, x, z in cards), "nessun cartoncino esce dalla pagina")
    close = [(a[0], b[0]) for k, a in enumerate(cards) for b in cards[:k] if np.hypot(a[2] - b[2], a[3] - b[3]) < a[1] + b[1]]
    say(not close, f"i cartoncini non si toccano {close}")
    up = [np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])[:, 1].min() for t in (np.concatenate(book[n].tris) for n in ("land_l", "land_r"))]
    say(min(up) > 0, "le pagine guardano in su")
    say(abs(np.concatenate(book["land_l"].tris)[..., 0].max()) < 1e-6 and abs(np.concatenate(book["land_r"].tris)[..., 0].min()) < 1e-6, "la piega è fra le due pagine")
    return wrong


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("--again", action="store_true")
    ask.add_argument("--check", action="store_true")
    ask.add_argument("--wood", action="store_true")
    args = ask.parse_args()
    old = args.again or args.check
    if args.wood:
        from book_wood import WoodLand
        told, parts = shapes(old, os.path.join(HOME, ".godot/wood_map"), "wood_map_bake")
        land = WoodLand(told)
    else:
        told, parts = shapes(old)
        land = Land(told)
    page = None if args.check else land.painted()
    book = build(land, parts)
    if checks(land, book):
        sys.exit("Qualcosa non va: non scrivo niente.")
    if args.check:
        return
    out = os.path.join(HOME, land.out)
    os.makedirs(out, exist_ok=True)
    page.save(os.path.join(out, "page.png"), optimize=True)
    if not args.wood:  # la Quercia è la stessa in tutti e due
        oak().save(os.path.join(out, "oak.png"), optimize=True)
    write_glb(os.path.join(out, "book.glb"), book)
    write_data(land, book)
    print("scritti", ", ".join(f"{n} {os.path.getsize(os.path.join(out, n)) // 1024} KB" for n in sorted(os.listdir(out)) if not n.endswith(".import")))


if __name__ == "__main__":
    main()
