"""La terra del Bosco vecchio per il libro della mappa: python3 tools/book_model.py --wood

Legge quello che ha già sfornato la Terra intatta (tools/wilds_bake.py: quote, sentieri, alberi, bordo della notte), quindi
va rilanciato dopo di lui, o se cambiano i luoghi (tools/wood_places.py) e le costruzioni. Scrive art/wood/book/ e
data/wood/map_book.tres. Sulla pagina ogni albero sta dov'è davvero; fuori dal Bosco la terra vicina è solo a china.
"""
import os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import wood_places as wood
from book_model import HOME, WIDE, DEEP, PIXELS, Land, Sheet, blank, bush, leaf, margins, rng, tube
from model_core import smooth

X0, Z0, CELL = -1320.0, -1060.0, 2.0      # la griglia della Terra intatta
SEA = -85.0
SUN = np.array([-9.0, 9.0, 5.0]) / np.linalg.norm([-9.0, 9.0, 5.0])
GATE = (-460.0, 380.0)                    # il varco, che di notte una frana chiude
# Le quote sulla pagina: le gobbe del Bosco si vedono, le pareti attorno non escono dal libro.
TALLEST, SOFTENS = .42, 60.0
DEEPEST = .16
TREES = {0: "column_far", 1: "oak_far", 2: "crooked_far", 3: "pine_far", 4: "bush_far"}
LEAVES = [((40, 60, 40), (86, 112, 58)), ((52, 68, 36), (116, 124, 58)), ((34, 58, 50), (72, 104, 74))]
BARK = (66, 50, 38)
TREE_WIDE, TREE_TALL = 1.4, 1.2           # più grandi del vero, perché da lassù sembri un bosco


def picture(name):
    return np.asarray(Image.open(os.path.join(HOME, "art/wilds", name + ".png"))).astype(float)


def model(name):
    """Un .obj della Terra intatta: triangoli, e quali sono foglie (il rosso dei vertici)."""
    points, reds, faces = [], [], []
    for line in open(os.path.join(HOME, "art/wilds", name + ".obj")):
        v = line.split()
        if v and v[0] == "v":
            points.append([float(a) for a in v[1:4]])
            reds.append(float(v[4]))
        elif v and v[0] == "f":
            faces.append([int(a.split("/")[0]) - 1 for a in v[1:4]])
    faces = np.array(faces)
    return np.array(points)[faces], np.array(reds)[faces].mean(1) > .5


def clump(at, wide, tall, sheet, low, top):
    """Un ciuffo della chioma dell'Albero padre: una palla a faccette, un po' storta."""
    g = (1 + 5 ** .5) / 2
    v = np.array([(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]) / np.hypot(1, g)
    f = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    v = v * (1 + .22 * (rng.rand(12, 1) - .5))
    tris = v[f]
    up = np.clip(tris[..., 1].mean(1) * .5 + .5, 0, 1)[:, None]
    sheet.add(tris * (wide, tall, wide) + at, np.array(low) * (1 - up) + np.array(top) * up)


class WoodLand(Land):
    unit, mid = 140.0, (-318.0, 61.0)
    # Nell'ordine di data/config/zones_wood.tres: più piccoli che nella brughiera, perché la terra è più grande.
    cards = [("oak", .38, 2.6), ("springs", .38, 2.6), ("ridge", .44, 1.7), ("bog", .43, 2.4), ("nest", .39, 2.6), ("stones", .39, 2.6), ("father", .40, 1.0)]
    lair = (.48, 1.95)
    grid = (96, 88)
    out, data = "art/wood/book", "data/wood/map_book.tres"
    off_road = 2.0
    shape = "data/wilds/wood_shape.tres"

    def __init__(self, told):
        shape = open(os.path.join(HOME, "data/wilds/wood_shape.tres")).read()
        low, high = (float(re.search(rf"^height_{n} = (.*)$", shape, re.M)[1]) for n in ("min", "max"))
        h = picture("height")
        self.high = low + (h[..., 0] * 256 + h[..., 1]) / 65535 * (high - low)
        self.walk = picture("wood_walk") != 1
        self.border = np.array([float(v) for v in re.search(r"points = PackedVector2Array\(([^)]*)\)", shape)[1].split(",")]).reshape(-1, 2)
        x, z, wide, deep = (float(v) for v in re.search(r"^field = Rect2\(([^)]*)\)", shape, re.M)[1].split(","))
        self.sky = (self.mid[0] - (WIDE / 2 - .3) * self.unit, self.mid[1] - (DEEP / 2 - .2) * self.unit, (WIDE - .6) * self.unit, (DEEP - .4) * self.unit)
        self.area = (x + 2, z + 2, wide - 4, deep - 4)
        rows = open(os.path.join(HOME, "data/wilds/land.tres")).read()
        self.trees = np.array([float(v) for v in re.search(r"trees = PackedFloat32Array\(([^)]*)", rows)[1].split(",")]).reshape(-1, 8)
        self.take(told)
        self.flats = [(a, b, r * self.unit, float(self.rise(self.real(a, b)))) for (a, b), (_, r, _) in zip(self.places, self.cards)] + [(a, b, self.lair[0] * self.unit, float(self.rise(self.real(a, b)))) for a, b in self.lairs]

    # --- Dove sta ogni punto -------------------------------------------------------------------
    def sample(self, grid, x, z):
        u = np.clip((np.asarray(x, float) - X0) / CELL, 0, grid.shape[1] - 1.001)
        v = np.clip((np.asarray(z, float) - Z0) / CELL, 0, grid.shape[0] - 1.001)
        i, j = u.astype(int), v.astype(int)
        u, v = u - i, v - j
        if grid.ndim == 3:
            u, v = u[..., None], v[..., None]
        return (grid[j, i] * (1 - u) + grid[j, i + 1] * u) * (1 - v) + (grid[j + 1, i] * (1 - u) + grid[j + 1, i + 1] * u) * v

    def real(self, x, z):
        return self.sample(self.high, x, z)

    def rise(self, h):
        h = np.asarray(h, float)
        return np.where(h > 0, TALLEST * (1 - np.exp(-np.maximum(h, 0) / SOFTENS)), -DEEPEST * (1 - np.exp(np.minimum(h, 0) / 40.0)))

    def height(self, X, Z):
        X, Z = np.asarray(X, float), np.asarray(Z, float)
        x, z = X * self.unit + self.mid[0], Z * self.unit + self.mid[1]
        up = self.rise(self.real(x, z))
        for a, b, r, level in self.flats:  # sotto un cartoncino la pagina è piana
            calm = smooth(r * .8, r + 26, np.hypot(x - a, z - b))
            up = level + (up - level) * calm
        # Al margine del libro è di nuovo carta.
        return leaf(X) + up * smooth(.02, .42, np.minimum(WIDE / 2 - abs(X), DEEP / 2 - abs(Z)))

    def road(self, k):
        """Il sentiero com'è davvero a terra: lo stesso serpeggiare del forno della Terra intatta (trails)."""
        from wilds_bake import value_noise
        if not hasattr(self, "waves"):
            self.waves = [8.0 * value_noise(33, seed) for seed in (31, 32)]
        a, b, c, e = self.paths[k]
        length = np.hypot(c - a, e - b)
        u = np.linspace(0, 1, max(8, int(length / 5)))
        line = np.stack([a + (c - a) * u, b + (e - b) * u], 1)
        out = line.copy()
        for _ in range(6):
            out = line - np.stack([self.sample(w, out[:, 0], out[:, 1]) for w in self.waves], 1)
        # Ai capi arriva proprio al luogo, dove i sentieri si incontrano.
        near = np.minimum(u, 1 - u) * length
        return line + (out - line) * smooth(0, 16, near)[:, None]

    def spur(self, k):
        """Qui i sentieri delle due tane ci sono tutti e due anche a terra: stanno sulla pagina."""
        return -1

    # --- La pagina dipinta -----------------------------------------------------------------------
    def painted(self):
        w, h = int(WIDE * PIXELS), int(DEEP * PIXELS)
        img, X, Z, nz = blank()
        x, z = X * self.unit + self.mid[0], Z * self.unit + self.mid[1]
        lands, ground, high = self.sample(picture("lands"), x, z) / 255, self.sample(picture("ground"), x, z) / 255, self.real(x, z)
        gz, gx = np.gradient(self.high, CELL)
        sun = (-gx * SUN[0] + SUN[1] - gz * SUN[2]) / np.sqrt(1 + gx ** 2 + gz ** 2)
        lit = np.clip(self.sample(sun, x, z) / SUN[1], .25, 1.5)
        soft = lambda m, r: np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(r))) / 255
        ours = self.sample(self.walk.astype(float), x, z)
        wash = smooth(.35, .65, nz(2.2, 7) * .6 + nz(7, 8) * .4)[..., None]
        mix = lambda a, b, t: np.array(a, float) * (1 - t) + np.array(b, float) * t
        # I vicini, appena acquerellati: prati, costa, canyon, acqua.
        far = mix((138, 128, 98), (120, 120, 90), wash)
        far = mix(far, mix((166, 150, 88), (150, 142, 98), wash), lands[..., 1:2])
        rock = smooth(.42, .6, ground[..., 1:2])
        far = mix(far, mix((150, 98, 72), (130, 84, 66), wash), rock)
        water = smooth(SEA + 6, SEA - 2, high)[..., None]
        far = mix(far, mix((66, 96, 106), (52, 82, 98), wash), water)
        # Il Bosco: sottobosco torbido, più chiaro dove gli alberi si aprono.
        im = Image.new("L", (X.shape[1], X.shape[0]))
        pen = ImageDraw.Draw(im)
        s = PIXELS / 3
        for tx, _, tz, size, _, kind, _, _ in self.trees:
            a, b, r = ((tx - self.mid[0]) / self.unit + WIDE / 2) * s, ((tz - self.mid[1]) / self.unit + DEEP / 2) * s, (3.0 if kind == 4 else 6.5) * size / self.unit * s
            if -9 < a < X.shape[1] + 9 and -9 < b < X.shape[0] + 9:
                pen.ellipse([a - r + 1.5, b - r + 1, a + r + 1.5, b + r + 1], fill=255)
        crowns = np.asarray(im.filter(ImageFilter.GaussianBlur(2.2))) / 255
        near = mix((70, 84, 52), (92, 98, 56), wash) + np.array([34, 30, 12]) * smooth(4, 36, high)[..., None]
        near = near * (1.16 - .50 * crowns[..., None])
        inside = soft(ours, 1.2)[..., None]
        hue = mix(far, near, inside) * (.80 + .34 * nz(26, 11)[..., None])
        hue *= np.where(ours[..., None] > .5, .55 + .45 * lit[..., None], .35 + .65 * lit[..., None])
        rag = np.minimum(WIDE / 2 - abs(X), DEEP / 2 - abs(Z)) + .16 * (nz(5, 6) - .5)
        share = smooth(.10, .34, rag)[..., None] * mix(.62, .90, inside)
        img = img * (1 - share) + hue * share
        # Attorno al Bosco della notte un'ombra: di lì non si passa.
        around = soft(ours, 9) * (1 - ours)
        img *= (1 - .75 * around)[..., None]
        # È notte: la lanterna schiarisce molto, e i vicini restano più in ombra del Bosco.
        img *= .66 + .18 * inside
        page = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)
        pen = ImageDraw.Draw(page, "RGBA")
        px = lambda p: tuple(map(tuple, np.stack([((p[:, 0] - self.mid[0]) / self.unit + WIDE / 2) * PIXELS, ((p[:, 1] - self.mid[1]) / self.unit + DEEP / 2) * PIXELS], 1)))
        # Le pareti a china: tratti giù per il pendio, tanto più fitti quanto è ripido.
        steep = np.hypot(gx, gz)
        half = (WIDE / 2 - .26) * self.unit, (DEEP / 2 - .24) * self.unit
        pts = np.stack([rng.uniform(self.mid[0] - half[0], self.mid[0] + half[0], 90000), rng.uniform(self.mid[1] - half[1], self.mid[1] + half[1], 90000)], 1)
        slope = self.sample(steep, pts[:, 0], pts[:, 1])
        keep = (rng.rand(len(pts)) < smooth(.35, 1.6, slope)) & (self.real(pts[:, 0], pts[:, 1]) > SEA)
        pts, slope = pts[keep], slope[keep]
        way = -np.stack([self.sample(gx, pts[:, 0], pts[:, 1]), self.sample(gz, pts[:, 0], pts[:, 1])], 1) / slope[:, None]
        ends = pts + way * rng.uniform(3, 9, len(pts))[:, None]
        for a, b, dark in zip(px(pts), px(ends), smooth(.35, 1.6, slope)):
            pen.line([a, b], fill=(26, 20, 17, int(70 + 80 * dark)), width=3)
        # Il fiume: increspature.
        for _ in range(260):
            a, b = rng.uniform(self.mid[0], self.mid[0] + half[0]), rng.uniform(self.mid[1] - half[1], self.mid[1] + half[1])
            if self.real(a, b) < SEA - 3:
                pen.line(px(np.array([[a - 4, b], [a, b - 1.2], [a + 4, b]])), fill=(196, 206, 200, 120), width=3)
        page = self.trail_ink(page, X, Z, x, z)
        pen = ImageDraw.Draw(page, "RGBA")
        # Il bordo della notte, a pennino.
        ring = np.vstack([self.border, self.border[:1]])
        pen.line(px(ring), fill=(22, 17, 15, 200), width=9, joint="curve")
        margins(pen, (-1,))
        return page.filter(ImageFilter.GaussianBlur(.6))

    def trail_ink(self, page, X, Z, x, z):
        """I sentieri veri, dalla stessa figura che li disegna a terra."""
        w, h = page.size
        path = self.sample(picture("ground")[..., 0] / 255 * 16, x, z)
        fine = lambda m: np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype("u1")).resize((w, h), Image.BICUBIC)).astype(float)[..., None] / 255
        rag = smooth(.16, .32, np.minimum(WIDE / 2 - abs(X), DEEP / 2 - abs(Z)))
        ours = .35 + .65 * self.sample(self.walk.astype(float), x, z)
        img = np.asarray(page).astype(float)
        rim, core = fine(smooth(5.4, 4.0, path) * rag * ours * .62), fine(smooth(3.7, 2.7, path) * rag * ours * .95)
        img = img * (1 - rim) + np.array([32, 26, 20.]) * rim
        img = img * (1 - core) + np.array([178, 164, 132.]) * core
        return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))

    # --- Quello che sta in piedi --------------------------------------------------------------------
    def scatter(self, book, parts):
        halves = {-1: Sheet(), 1: Sheet()}
        side = lambda x: halves[-1 if x < self.mid[0] else 1]
        shapes = {k: model(n) for k, n in TREES.items()}
        half = (WIDE / 2 - .24) * self.unit, (DEEP / 2 - .22) * self.unit
        middles = [(a, b, r) for a, b, r, _ in self.flats[:len(self.places)]] + [(*wood.FIRE, 13.0), (*wood.START, 9.0)]
        for x, _, z, size, turn, kind, _, who in self.trees:
            if abs(x - self.mid[0]) > half[0] or abs(z - self.mid[1]) > half[1]:
                continue
            # Attorno alla tana che stanotte non c'è il bosco è come sempre: quegli alberi sono un pezzo a parte.
            grove = next((n for n, (a, b) in enumerate(self.lairs) if np.hypot(x - a, z - b) < self.lair[0] * self.unit + 4), -1)
            if any(np.hypot(x - a, z - b) < r + 4 for a, b, r in middles) or np.hypot(x - wood.FATHER[0], z - wood.FATHER[1]) < 44:
                continue
            tris, leafy = shapes[int(kind)]
            c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
            k = size / self.unit
            wide = k * TREE_WIDE
            X, Z = self.page(x, z)
            t = np.stack([X + (tris[..., 0] * c + tris[..., 2] * s) * wide, self.one(X, Z) - .006 + np.maximum(tris[..., 1], -.2) * k * TREE_TALL, Z + (tris[..., 2] * c - tris[..., 0] * s) * wide], -1)
            low, top = (np.array(v) for v in LEAVES[rng.randint(3)])
            up = (t[leafy][..., 1].mean(1) - t[..., 1].min()) / max(np.ptp(t[..., 1]), 1e-6)
            colors = low + (top - low) * np.clip(up, 0, 1)[:, None]
            if who != 2 or not self.sample(self.walk.astype(float), x, z) > .3:  # fuori dal Bosco della notte: spenti
                colors = colors * .35 + np.array([96, 88, 70]) * .6
            sheet = side(x) if grove < 0 else book.setdefault("grove_%d" % grove, Sheet())
            sheet.add(t[leafy], colors)
            sheet.add(t[~leafy], BARK)
        # La frana che di notte chiude il varco.
        for k in range(15):
            a, b = GATE[0] + (k % 5 - 2) * 9 + rng.uniform(-3, 3), GATE[1] - 14 + (k // 5) * 8 + rng.uniform(-3, 3)
            X, Z = self.page(a, b)
            bush((X, self.one(X, Z) - .01, Z), rng.uniform(.026, .048), (74, 72, 68), (112, 108, 100), side(a))
        # Il falò da cui si parte: tre ceppi e la fiamma.
        X, Z = self.page(*wood.FIRE)
        y = self.one(X, Z)
        for k in range(3):
            a = k * np.pi / 3 + .3
            side(wood.FIRE[0]).add(tube([(X - np.cos(a) * .07, y + .012, Z - np.sin(a) * .07), (X + np.cos(a) * .07, y + .018, Z + np.sin(a) * .07)], [.016, .014], 5), (84, 58, 40))
        for wide, tall, color, glow in ((.045, .15, (206, 84, 26), .5), (.026, .10, (255, 190, 84), 1.0)):
            P = [(X + np.cos(a) * wide, y + .015, Z + np.sin(a) * wide) for a in np.arange(5) * 2 * np.pi / 5]
            side(wood.FIRE[0]).add([(P[(j + 1) % 5], P[j], (X + .01, y + tall, Z)) for j in range(5)], color, glow=glow, keep=1)
        book["wild_l"], book["wild_r"] = halves[-1], halves[1]
        self.stand_father(book)

    def stand_father(self, book):
        """L'Albero padre, in piedi in fondo al suo cartoncino: tronco, radici e chioma a ciuffi."""
        k = [c[0] for c in self.cards].index("father")
        s = book.get("place_father", Sheet())
        at = np.array([wood.FATHER[0] - self.places[k][0], 0, (wood.FATHER[1] - self.places[k][1]) * .72]) / self.unit
        s.add(tube([at, at + (.005, .10, 0), at + (-.01, .24, .01), at + (0, .42, 0)], [.115, .075, .062, .05], 8, up=(1, 0, 0)), (112, 84, 58), vary=.25)
        for n in range(8):  # le radici, e i rami che reggono la chioma
            c, d = np.cos(n * np.pi / 4 + .2), np.sin(n * np.pi / 4 + .2)
            s.add(tube([at + (c * .05, .085, d * .05), at + (c * .13, .035, d * .13), at + (c * (.22 + .04 * (n % 2)), -.02, d * (.22 + .04 * (n % 2)))], [.036, .026, .008], 5), (96, 72, 50), vary=.25)
            if n % 2:
                s.add(tube([at + (0, .24, 0), at + (c * .13, .36, d * .13), at + (c * .22, .43, d * .22)], [.034, .026, .014], 5), (104, 78, 54), vary=.25)
        for n in range(7):
            c, d = np.cos(n * 2 * np.pi / 7), np.sin(n * 2 * np.pi / 7)
            clump(at + (c * .22, .46 + .03 * (n % 2), d * .20), .135, .10, s, (34, 58, 36), (92, 116, 50))
        for n in range(4):
            c, d = np.cos(n * np.pi / 2 + .5), np.sin(n * np.pi / 2 + .5)
            clump(at + (c * .10, .57, d * .10), .15, .11, s, (46, 74, 40), (116, 134, 58))
        book["place_father"] = s

    def open_spots(self, count=2600):
        """Come nella brughiera, ma solo dove si può andare."""
        q, out = np.random.RandomState(12), []
        lines = np.concatenate([self.road(k) for k in range(len(self.paths))])
        flats = np.array([f[:3] for f in self.flats])
        for x, z in q.uniform(self.area[:2], np.array(self.area[:2]) + self.area[2:], (count * 8, 2)):
            if len(out) == count:
                break
            if self.sample(self.walk.astype(float), x, z) < .99 or (np.hypot(*(flats[:, :2] - (x, z)).T) < flats[:, 2] + 5).any() or np.hypot(*(lines - (x, z)).T).min() < 7 or (out and np.hypot(*(np.array(out) - (x, z)).T).min() < 6.5):
                continue
            out.append((x, z))
        return np.array(out)
