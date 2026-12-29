"""Bozza usa e getta della bestia da sella: tre corpi, già in posa al galoppo, tessuto a pixel, .glb per la foto.
   python3 bestia.py <cartella tools> <corpo>:<segno> ...      corpo = veltro | mole | bardatura"""
import sys, io
sys.path.insert(0, sys.argv[1])
import numpy as np
from PIL import Image
from model_core import Model, Texels, axis_rot, hexes, noise, ramp, smooth, snapshot, write_glb

FUR = hexes("050507 0c0d10 16171b 23252a 34373d 4b4f56")
SHAG = hexes("070504 120d0a 1f1712 30251d 45372b 5e4d3d")
IRON = hexes("060708 101215 1d2024 31363b 4e555b 7d868c")
LEATHER = hexes("0a0605 1a0f0a 2e1c12 47301f 664931")
OCHRE = hexes("1a0f06 3a240e 65421a 94682a bd8e42")
BONE = hexes("2a211b 5a4b3e 8f7d68 bfae94 ded2ba")
CLAW = hexes("050404 100d0c 221c19 3c342e 5e544b")
ELEM = {"fuoco": "4a0a08 a81e12 e8501a ffa62e fff0a8", "acqua": "0c1c48 1d4a9c 3f86e0 86c4ff e4f7ff", "terra": "3a2208 7a4c14 bd842a e8bc58 fff0c0",
        "natura": "0c2a10 1f6426 48a838 94dc5a eaffb0", "aria": "2a4a5c 5c94b0 9ad0e8 d2f0fa ffffff", "fulmine": "4a3204 a87808 ecc01c ffe860 ffffe0",
        "metallo": "1c2024 474e54 7e888f b8c2c8 f2f8fb", "corruzione": "38081e 8a1448 e02c78 ff7cb0 ffdcec"}
V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
ONE = lambda r, c: {"root": 1.0}

def curve(keys, count):
    k = [np.array(x, float) for x in keys]; k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]
    out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s); f = s - i; a, b, c, d = k[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)

class Beast:
    def __init__(self, body, sign):
        self.kind, self.sign = body, sign
        self.m = Model([("root", None, (0, 0, 0))], 105.0, 2048); self.m.reach = 2.4
        self.rng = np.random.default_rng(5)
        getattr(self, body)(); self.m.finish()

    # --- forme
    def tube(self, name, pts, radii, sides=6, paint=None, flat=1.0, ref=(1, 0, 0), density=1.0, hard=False):
        """Un tubo; ref = la direzione del lato pieno, flat = quanto è schiacciato nell'altra."""
        pts = np.array(pts, float); radii = np.broadcast_to(radii, len(pts)); rows = []
        t = np.gradient(pts, axis=0)
        for p, d, r in zip(pts, t, radii):
            d = unit(d); s = V(*ref); s = unit(s - d * (s @ d)); o = np.cross(d, s)
            rows.append([p + (s * np.cos(a) + o * np.sin(a) * flat) * max(r, .002) for a in 2 * np.pi * (np.arange(sides) + .5) / sides])
        self.m.sheet(name, rows, ONE, closed=True, paint=paint or name, density=density, hard=hard)

    def trunk(self, name, keys, sides=10, paint=None, count=None, square=.0, **more):
        """Il corpo: (z, y, largo, su, giù) lungo la schiena; ogni anello sta di traverso alla strada."""
        k = np.array(keys, float)
        if count: k = np.stack([curve(k[:, [i]], count)[:, 0] for i in range(5)], 1)
        mid = np.stack([np.zeros(len(k)), k[:, 1], k[:, 0]], 1); t = np.gradient(mid, axis=0); rows = []
        for p, d, (z, y, w, hu, hd) in zip(mid, t, k):
            up = np.cross(unit(d), V(1, 0, 0)); up = up if up[1] > 0 or abs(up[1]) < .2 and up[2] < 0 else -up
            row = []
            for a in 2 * np.pi * np.arange(sides) / sides:
                s, c = np.sin(a), np.cos(a); f = 1 / max(abs(s), abs(c)) * square + (1 - square)
                row.append(p + V(1, 0, 0) * s * w * f + up * c * (hu if c > 0 else hd) * f)
            rows.append(row)
        rows = [[np.mean(rows[0], 0)] * sides] + rows + [[np.mean(rows[-1], 0)] * sides]
        self.m.sheet(name, rows, ONE, closed=True, paint=paint or name, **more)

    def leg(self, joints, radii, paint, flat=.8, paw=.075, claws=True, count=9):
        j = [V(*q) for q in joints]
        self.tube("leg", curve(j, count), np.interp(np.linspace(0, 1, count), np.linspace(0, 1, len(radii)), radii), 7, paint, flat=1.25, ref=(1, 0, 0))
        a, b = j[-2], j[-1]; d = unit(b - a)
        fore = unit(V(0, d[1] * .45, max(abs(d[2]), .55)))
        self.tube("paw", [b - d * .05, b + fore * .02, b + fore * paw * 1.1, b + fore * paw * 1.9], [paw * .72, paw * 1.0, paw * .95, paw * .35], 6, paint, flat=.72)
        if claws:
            for s in (-1, 0, 1):
                c = b + fore * paw * 1.45 + V(s * paw * .6, 0, 0)
                self.tube("claw", [c, c + fore * paw * .55 + V(0, .1 * paw, 0), c + fore * paw * 1.1 - V(0, .4 * paw, 0)], [paw * .24, paw * .18, .001], 4, "claw")

    def tongue(self, at, way, long, wide, lift=.5, paint="elem", sides=4, bend=0.0, flat=.45, ref=(1, 0, 0), wave=.0):
        """Una lingua: parte da at, va lungo way e si piega in su."""
        w = unit(V(*way)); at = V(*at); pts = []
        for s in np.linspace(0, 1, 6):
            pts.append(at + w * long * s + V(bend * s * s, lift * s * s * long + wave * np.sin(s * 7) * long, 0))
        self.tube("tongue", pts, np.array([.55, 1.0, .92, .66, .34, .0]) * wide, sides, paint, flat=flat, ref=ref, hard=True)

    def crystal(self, at, way, long, wide, turn=0):
        w = unit(V(*way)); at = V(*at)
        ref = axis_rot(w, turn) @ (np.cross(w, V(0, 0, 1)) if abs(w[2]) < .9 else V(1, 0, 0))
        self.tube("crystal", [at - w * .05, at + w * long * .68, at + w * long], [wide * .8, wide, .0], 5, "gem", ref=ref, hard=True)

    # --- il segno del mostro: criniera, dorso, coda. mane = punti del collo, tail = attacco della coda
    def marks(self, mane, tail, k=1.0, spine=()):
        s, r = self.sign, self.rng
        n = len(mane)
        if s == "fuoco":
            for i, p in enumerate(mane):
                for x in (-1, -.4, .4, 1):
                    self.tongue(V(*p) + (x * .055, -.04 * abs(x), r.uniform(-.05, .05)), (x * .42 + r.uniform(-.08, .08), .42 - .25 * abs(x) + r.uniform(-.1, .15), -1), (.72 - .22 * abs(x)) * k * r.uniform(.75, 1.25), .075 * k, .22, bend=x * .10, wave=.03, flat=.8)
            for x, h, l in ((0, .10, 1.35), (.8, .25, .95), (-.8, .20, 1.05), (.3, .45, .8), (-.35, -.10, .9), (.5, -.12, .7)):
                self.tongue(V(*tail) + (0, 0, .06), (x * .30, h, -1), l * k, .125 * k, .22, bend=x * .14, wave=.05, flat=.8)
        elif s == "acqua":
            for i, p in enumerate(mane):
                for x in (-1, 1):
                    self.tongue(V(*p) + (x * .05, -.02, 0), (x * .6, .10, -1), .72 * k * r.uniform(.8, 1.15), .050 * k, -.42, sides=5, flat=1., wave=.06)
                self.tube("bead", [V(*p) + (0, -.03, 0), V(*p) + (0, .05, -.02), V(*p) + (0, .11, -.05)], [.05, .085, .01], 7, "elem")
            for x in (-1, -.35, .35, 1):
                self.tongue(tail, (x * .28, .05, -1), 1.15 * k * r.uniform(.85, 1.1), .058 * k, -.12, sides=5, flat=1., wave=.08)
        elif s == "terra":
            for i, p in enumerate(list(mane) + list(spine)):
                for x in (-1, 0, 1):
                    self.crystal(V(*p) + (x * .07, -.04, 0), (x * .55 + r.uniform(-.1, .1), 1, -.55), (.40 - .14 * abs(x)) * k * r.uniform(.8, 1.25), .070 * k, r.uniform(0, 90))
            w = curve([tail, V(*tail) + (0, .08, -.35), V(*tail) + (0, .05, -.70)], 5)
            self.tube("tail", w, np.array([.07, .06, .055, .05, .05]) * k, 6, self.skin)
            for a in range(6):
                self.crystal(w[-1], (np.sin(a * 1.05) * .7, np.cos(a * 1.05) * .7, -1), .30 * k, .06 * k, a * 20)
        elif s == "natura":
            for i, p in enumerate(mane):
                for x in (-1, 1):
                    self.leaf(V(*p) + (x * .03, 0, 0), (x * .75, .55, -.8), .52 * k * r.uniform(.8, 1.15), .10 * k)
            w = [V(*tail) + (0, .25 * a, -.42 * a) for a in np.linspace(0, 1, 4)]; c = w[-1] + (0, .24, -.10)
            w += [c + V(0, np.sin(np.radians(a)), np.cos(np.radians(a))) * q for a, q in zip(np.linspace(-150, -640, 15), np.linspace(.27, .05, 15))]
            self.tube("curl", w, np.linspace(.085, .03, len(w)) * k, 5, "elem")
            for q in w[1:9]:
                for x in (-1, 1): self.leaf(q, (x, .25, -.2), .20 * k, .05 * k)
        elif s == "aria":
            for i, p in enumerate(mane):
                for x in (-1, 0, 1):
                    self.leaf(V(*p) + (x * .03, 0, 0), (x * .45, .55, -1), (.58 - .1 * abs(x)) * k, .085 * k)
            for x in (-1, 1):  # ali chiuse, dietro la sella
                for f in range(5):
                    self.leaf((x * (.20 + .012 * f), self.top - .05 - .055 * f, -.30), (x * .50, .50 - .17 * f, -1), (1.05 - .09 * f) * k, .11 * k)
            for x in (-1, -.5, 0, .5, 1): self.leaf(tail, (x * .40, .25, -1), 1.0 * k * (1 - .15 * abs(x)), .085 * k)
        elif s == "fulmine":
            for i, p in enumerate(mane):
                for x in (-1, 0, 1): self.bolt(V(*p) + (x * .04, -.02, 0), (x * .6, 1, -.6), (.46 - .1 * abs(x)) * k * r.uniform(.8, 1.2), .05 * k)
            w = curve([tail, V(*tail) + (0, .22, -.38), V(*tail) + (0, .78, -.62), V(*tail) + (0, 1.25, -.42), V(*tail) + (0, 1.38, -.08)], 13)
            for a in range(12): self.tube("ringtail", [w[a], (w[a] + w[a + 1]) / 2, w[a + 1] + (w[a + 1] - w[a]) * .1], np.array([.085, .11, .085]) * k, 7, self.skin if a % 2 else "elem")
            for a in range(5): self.bolt(w[-1], (np.sin(a * 1.26), np.cos(a * 1.26) + .3, .5), .34 * k, .045 * k)
        elif s == "metallo":
            for i, p in enumerate(list(mane) + list(spine)):
                self.tube("spike", [V(*p) + (0, -.06, .03), V(*p) + (0, .16 * k, -.03), V(*p) + (0, .38 * k, -.17)], np.array([.11, .075, .0]) * k, 5, "steel", flat=.6, hard=True)
                for x in (-1, 1): self.tube("plate", [V(*p) + (x * .03, .0, .08), V(*p) + (x * .13, -.08, -.02), V(*p) + (x * .19, -.20, -.12)], np.array([.05, .11, .02]) * k, 4, "steel", flat=.3, hard=True, ref=(0, 0, 1))
            w = curve([tail, V(*tail) + (0, .05, -.45), V(*tail) + (0, .20, -.95)], 7)
            for a in range(6): self.tube("tailplate", [w[a], w[a + 1] + (w[a + 1] - w[a]) * .15], [(.13 - .015 * a) * k, (.085 - .011 * a) * k], 6, "steel", hard=True)
            self.tube("spike", [w[-1], w[-1] + (0, .10, -.28)], [.05, .0], 5, "steel", hard=True)
        elif s == "corruzione":
            for i, p in enumerate(mane):
                for x in (-1, 0, 1): self.tongue(V(*p) + (x * .05, -.02, 0), (x * .35, .25, -1), (.55 - .1 * abs(x)) * k, .075 * k, -.10, paint="elem" if x == 0 else self.skin, bend=x * .05)
            for x in (-1, 0, 1): self.tongue(tail, (x * .22, -.02, -1), .95 * k, .10 * k, -.18, paint="elem" if x == 0 else self.skin)
            for z, y in ((.50, .02), (.18, .10), (-.62, .06), (-.86, .0)):
                for x in (-1, 1): self.eye((x * (self.side(z) - .004), self.mid(z) + y, z), (x, .12, .1), .062 * k)

    def leaf(self, at, way, long, wide):
        w = unit(V(*way)); at = V(*at); o = unit(np.cross(w, V(0, 1, 0.01))); up = np.cross(o, w)
        rows = [[at] * 3]
        for s, q in ((.25, .8), (.55, 1.), (.82, .62)):
            c = at + w * long * s - V(0, .16 * long * s * s, 0); rows.append([c - o * wide * q, c + up * wide * .28, c + o * wide * q])
        rows.append([at + w * long - V(0, .16 * long, 0)] * 3)
        self.m.sheet("leaf", rows, ONE, paint="elem", hard=True); self.m.sheet("leaf", rows, ONE, paint="elem", flip=True, hard=True)

    def bolt(self, at, way, long, wide):
        w = unit(V(*way)); at = V(*at); o = unit(np.cross(w, V(.2, .3, 1)))
        self.tube("bolt", [at + w * long * s + o * wide * z for s, z in ((0, 0), (.3, .9), (.34, -.5), (.64, .9), (.68, -.4), (1, .5))], np.array([.8, .8, .7, .55, .5, .0]) * wide, 4, "elem", hard=True)

    def eye(self, at, out, r):
        at, o = V(*at), unit(V(*out)); s = unit(np.cross(V(0, 1, 0), o)); u = np.cross(o, s)
        for name, a, k in (("lid", 1.35, .0), ("elem", 1.0, .012), ("pupil", .42, .022)):
            c = at + o * k; ring = [c + (s * np.cos(q) + u * np.sin(q) * .72) * r * a for q in 2 * np.pi * np.arange(8) / 8]
            self.m.sheet("eye", [[c + o * .012] * 8, ring, [c - o * .03] * 8], ONE, closed=True, paint=name if name != "elem" else "bright", density=1.6)

    def side(self, z): return float(np.interp(z, *self._w))
    def mid(self, z): return float(np.interp(z, *self._y))

    def tack(self, z, y, w, h, strap=True, long=.30):
        """Sella leggera del domatore: una coperta, il sottopancia e uno straccio ocra."""
        rows = []
        for zz in np.linspace(-long, long, 4):
            rows.append([V(np.sin(a) * (w + .025), y + np.cos(a) * (h + .03) + (.05 if abs(zz) > long * .9 else 0) * (np.cos(a) > .8), z + zz) for a in np.radians(np.linspace(-78, 78, 7))])
        self.m.sheet("saddle", rows, ONE, paint="leather"); self.m.sheet("saddle", rows, ONE, paint="leather", flip=True)

    # --- 1. Il Veltro: lungo, magro, fatto per correre
    def veltro(self):
        self.skin = "fur"
        k = [(-1.10, 1.40, .10, .09, .10), (-.92, 1.38, .21, .19, .24), (-.62, 1.41, .20, .18, .22), (-.32, 1.42, .18, .17, .17), (.05, 1.37, .24, .22, .33), (.42, 1.32, .26, .25, .42), (.66, 1.40, .20, .22, .33), (.88, 1.56, .135, .16, .22), (1.10, 1.76, .105, .13, .15), (1.24, 1.88, .09, .10, .11)]
        self._w = [q[0] for q in k], [q[2] for q in k]; self._y = [q[0] for q in k], [q[1] for q in k]; self.top = 1.60
        self.trunk("body", k, 10, "ribs", 17)
        # testa lunga, bassa in corsa, orecchie indietro
        self.trunk("skull", [(1.14, 1.93, .06, .05, .06), (1.24, 1.93, .115, .10, .12), (1.38, 1.90, .115, .085, .10), (1.52, 1.84, .082, .058, .070), (1.68, 1.78, .066, .050, .058), (1.80, 1.735, .054, .046, .044)], 8, "head", square=.12)
        self.trunk("jaw", [(1.30, 1.80, .070, .03, .035), (1.50, 1.725, .056, .02, .032), (1.66, 1.665, .044, .015, .026), (1.74, 1.645, .024, .01, .012)], 6, "fur")
        self.tube("nose", [(0, 1.755, 1.76), (0, 1.745, 1.825), (0, 1.735, 1.84)], [.042, .036, .004], 6, "claw")
        for x in (-1, 1):
            self.tube("ear", [(x * .075, 1.98, 1.24), (x * .13, 2.07, 1.08), (x * .15, 2.11, .86)], [.055, .058, .0], 5, "fur", flat=.45)
            self.eye((x * .098, 1.925, 1.44), (x, .25, .55), .034)
        self.leg([(.15, 1.32, .50), (.19, 1.03, .60), (.16, .84, 1.02), (.15, .70, 1.36), (.15, .66, 1.52)], [.15, .105, .062, .046, .048], "fur")
        self.leg([(-.15, 1.32, .46), (-.19, .98, .40), (-.16, .62, .66), (-.15, .26, .74), (-.15, .10, .84)], [.15, .105, .062, .046, .048], "fur")
        self.leg([(.12, 1.42, -.84), (.19, 1.08, -.66), (.17, .84, -1.14), (.15, .48, -1.44), (.15, .30, -1.54)], [.21, .15, .070, .048, .046], "fur")
        self.leg([(-.12, 1.42, -.88), (-.19, 1.02, -.76), (-.17, .62, -1.16), (-.15, .22, -1.26), (-.15, .08, -1.18)], [.21, .15, .070, .048, .046], "fur")
        self.tack(-.10, 1.40, .215, .20)
        for r, (y, z) in enumerate(((1.58, .84), (1.51, .77))):
            self.tube("rag", [V(np.sin(a) * .185, y + np.cos(a) * .235, z - np.cos(a) * .10) for a in np.radians(np.linspace(0, 340, 11))], .042, 5, "ochre")
        self.tube("rag", [(.10, 1.72, .74), (.20, 1.66, .50), (.26, 1.70, .20), (.27, 1.62, -.06)], [.03, .055, .06, .035], 4, "ochre", flat=.25)
        neck = [(0, y, z) for y, z in ((2.02, 1.22), (1.96, 1.09), (1.87, .97), (1.77, .87))]
        self.marks(neck, (0, 1.42, -1.08), 1.0, [(0, 1.60, -.60), (0, 1.58, -.84)])

    # --- 2. La Mole: bassa di testa, spalle enormi, fatta per sfondare
    def mole(self):
        self.skin = "shag"
        k = [(-1.25, 1.18, .16, .12, .16), (-1.02, 1.20, .33, .24, .38), (-.62, 1.26, .36, .24, .44), (-.15, 1.32, .40, .26, .50), (.32, 1.42, .50, .40, .62), (.70, 1.42, .52, .46, .66), (1.00, 1.28, .42, .38, .52), (1.24, 1.12, .30, .28, .34)]
        self._w = [q[0] for q in k], [q[2] for q in k]; self._y = [q[0] for q in k], [q[1] for q in k]; self.top = 1.56
        self.trunk("body", k, 11, "shag", 13)
        self.trunk("skull", [(1.12, 1.14, .22, .22, .22), (1.30, 1.10, .27, .22, .26), (1.52, 1.00, .235, .17, .22), (1.76, .88, .17, .12, .15), (1.94, .80, .145, .11, .12)], 8, "head", square=.20)
        self.trunk("plate", [(1.20, 1.20, .20, .16, .02), (1.42, 1.13, .22, .15, .02), (1.66, 1.00, .15, .11, .02), (1.84, .91, .07, .06, .01)], 8, "bone", square=.3, hard=True)
        for x in (-1, 1):
            self.tube("horn", curve([(x * .22, 1.24, 1.28), (x * .46, 1.24, 1.32), (x * .58, 1.16, 1.58), (x * .50, 1.22, 1.88)], 7), [.10, .095, .085, .07, .05, .028, .0], 6, "bone")
            self.tube("tusk", curve([(x * .13, .80, 1.78), (x * .22, .80, 1.94), (x * .24, .98, 2.02)], 5), [.045, .042, .034, .02, .0], 5, "bone")
            self.tube("ear", [(x * .25, 1.16, 1.20), (x * .40, 1.10, 1.08), (x * .48, 1.02, .98)], [.06, .07, .0], 5, "shag", flat=.45)
            self.eye((x * .238, 1.05, 1.52), (x, .15, .45), .040)
            for i in range(6):  # il pelo che pende da spalle e petto
                z = 1.00 - .22 * i; self.tongue((x * (.40 + .06 * np.sin(i * 1.2 + .8)), 1.02 - .03 * i, z), (x * .12, -1, -.45), .50 - .05 * i, .17, .0, "shag", flat=.35, ref=(0, 0, 1))
        for i in range(4): self.tongue(((i - 1.5) * .13, .92, 1.22), (0, -1, -.25), .42, .10, .0, "shag", flat=.6)
        self.leg([(.32, 1.20, .66), (.36, .86, .74), (.32, .56, 1.06), (.31, .36, 1.28)], [.26, .19, .13, .12], "shag", paw=.15)
        self.leg([(-.32, 1.20, .60), (-.36, .82, .46), (-.32, .42, .60), (-.31, .14, .66)], [.26, .19, .13, .12], "shag", paw=.15)
        self.leg([(.22, 1.20, -.90), (.30, .84, -.78), (.27, .54, -1.14), (.26, .28, -1.36)], [.28, .20, .11, .10], "shag", paw=.12)
        self.leg([(-.22, 1.20, -.94), (-.30, .78, -.90), (-.27, .38, -1.16), (-.26, .12, -1.12)], [.28, .20, .11, .10], "shag", paw=.12)
        self.tack(-.42, 1.30, .37, .25, long=.34)
        self.tube("rag", [V(np.sin(a) * .50, 1.24 + np.cos(a) * .56, .98 - np.cos(a) * .10) for a in np.radians(np.linspace(0, 340, 13))], .075, 5, "ochre")
        self.marks([(0, 1.88, .74), (0, 1.86, .44), (0, 1.70, .98)], (0, 1.26, -1.22), 1.25, [(.22, 1.70, .52), (-.24, 1.72, .60), (0, 1.40, -.98)])

    # --- 3. La Bardatura: finimenti vuoti; il corpo ce lo mette il mostro
    def bardatura(self):
        self.skin = "iron"; self.top = 1.66; self._w = [-1.1, -.6, 0., .5], [.285, .25, .29, .335]; self._y = [-1.1, .5], [1.40, 1.36]
        spine = curve([(0, 1.46, -1.05), (0, 1.52, -.6), (0, 1.52, -.1), (0, 1.52, .38), (0, 1.66, .74), (0, 1.92, 1.02), (0, 2.08, 1.22)], 15)
        # l'elemento dentro: magro, si vede fra una piastra e l'altra
        self.trunk("soul", [(-1.05, 1.36, .10, .08, .10), (-.80, 1.34, .16, .14, .20), (-.35, 1.36, .13, .12, .16), (.10, 1.32, .18, .15, .28), (.45, 1.32, .18, .16, .30), (.72, 1.50, .12, .13, .20), (.98, 1.76, .085, .10, .13), (1.20, 1.98, .07, .08, .08)], 8, "soul", 15)
        self.tube("spine", spine, .035, 5, "bone")
        for i, z in enumerate(np.linspace(-.42, .46, 6)):  # costole di cuoio e ferro
            w, h = .235 + .05 * np.sin(i / 5 * np.pi * .8), .30 + .12 * (i / 5)
            for x in (-1, 1):
                self.tube("rib", [V(x * np.sin(a) * w, 1.52 - (1 - np.cos(a)) * h, z + .06 * np.sin(a)) for a in np.radians(np.linspace(4, 158, 7))], np.linspace(.034, .016, 7), 4, "iron" if i % 2 else "leather", ref=(0, 0, 1), flat=.45)
        def shell(at, way, w, h, long, paint="iron", arc=95, n=7, lip=.0):
            at, d = V(*at), unit(V(*way)); up = unit(V(0, 1, 0) - d * d[1]); s = np.cross(up, d); rows = []
            for f, q in ((0, .82), (.35, 1.0), (.8, 1.02), (1, .9)):
                rows.append([at + d * long * f + (s * np.sin(a) * w + up * np.cos(a) * h) * q - up * lip * f for a in np.radians(np.linspace(-arc, arc, n))])
            self.m.sheet("shell", rows, ONE, paint=paint, hard=True); self.m.sheet("shell", rows, ONE, paint="leather", flip=True, hard=True)
        for i in range(6):  # il collo a scaglie
            p, q = spine[9 + i] if 9 + i < 15 else spine[14], spine[min(10 + i, 14)]
            if i < 5: shell(p + (0, -.10, 0), q - p, .19 - .017 * i, .19 - .014 * i, .17, arc=125, lip=.02)
        shell((0, 1.34, .40), (0, .12, 1), .32, .30, .30, arc=140, n=9)         # petto
        shell((0, 1.36, -1.12), (0, .10, 1), .27, .26, .34, arc=110)             # groppa
        shell((0, 1.38, -.84), (0, .10, 1), .24, .23, .26, arc=110)
        for x in (-1, 1): self.tube("boss", [(x * .30, 1.34, .52), (x * .36, 1.34, .52), (x * .39, 1.34, .52)], [.12, .10, .0], 6, "ochre", ref=(0, 1, 0), hard=True)
        # testiera: un teschio di ferro, vuoto, con un occhio solo dentro
        self.trunk("helm", [(1.16, 2.06, .07, .06, .05), (1.26, 2.06, .125, .12, .10), (1.44, 2.02, .125, .10, .10), (1.62, 1.95, .09, .07, .075), (1.84, 1.86, .070, .055, .055), (1.98, 1.79, .055, .045, .04)], 8, "iron", square=.3, hard=True)
        self.trunk("jaw", [(1.34, 1.92, .075, .03, .03), (1.60, 1.82, .055, .02, .028), (1.84, 1.73, .04, .015, .02)], 6, "bone")
        self.tube("crest", [(0, 2.14, 1.50), (0, 2.22, 1.34), (0, 2.26, 1.10)], [.02, .05, .0], 4, "ochre", flat=2.0, hard=True)
        for x in (-1, 1):
            self.eye((x * .118, 2.03, 1.50), (x, .2, .5), .046)
            self.tube("horn", curve([(x * .10, 2.14, 1.28), (x * .20, 2.30, 1.14), (x * .22, 2.42, .86)], 5), [.045, .04, .032, .02, .0], 5, "bone")
        def limb(j, r):  # sotto l'elemento, sopra le piastre: i nodi restano scoperti
            j = [V(*q) for q in j]
            self.tube("soul", curve(j, 9), np.interp(np.linspace(0, 1, 9), np.linspace(0, 1, len(r)), r) * .58, 6, "soul")
            for a in range(len(j) - 2):
                d = j[a + 1] - j[a]; self.tube("greave", [j[a] + d * .14, j[a] + d * .30, j[a] + d * .70, j[a] + d * .84], np.array([.8, 1.12, .98, .72]) * (r[a] + r[a + 1]) / 2 * 1.12, 6, "iron", hard=True, flat=1.2)
            b, d = j[-1], unit(j[-1] - j[-2]); f = unit(V(0, d[1] * .4, .8))
            self.tube("hoof", [b - d * .10, b, b + f * .10, b + f * .16], [.05, .075, .085, .03], 6, "iron", hard=True)
        limb([(.17, 1.36, .50), (.20, 1.06, .62), (.17, .88, 1.06), (.16, .72, 1.40), (.16, .66, 1.54)], [.15, .10, .07, .055, .05])
        limb([(-.17, 1.36, .46), (-.20, 1.00, .40), (-.17, .62, .68), (-.16, .26, .76), (-.16, .10, .84)], [.15, .10, .07, .055, .05])
        limb([(.14, 1.42, -.86), (.20, 1.08, -.66), (.18, .84, -1.16), (.16, .46, -1.46), (.16, .28, -1.56)], [.20, .14, .075, .055, .05])
        limb([(-.14, 1.42, -.90), (-.20, 1.02, -.76), (-.18, .62, -1.18), (-.16, .22, -1.28), (-.16, .08, -1.20)], [.20, .14, .075, .055, .05])
        self.tack(-.08, 1.40, .25, .19)
        for x in (-1, 1): self.tube("strap", [V(x * np.sin(a) * .29, 1.50 - (1 - np.cos(a)) * .36, -.08) for a in np.radians(np.linspace(20, 170, 7))], .03, 4, "ochre", ref=(0, 0, 1), flat=.4)
        self.marks([(0, 2.12, 1.10), (0, 1.98, .96), (0, 1.82, .82)], (0, 1.42, -1.10), .95, [(0, 1.62, -.70), (0, 1.60, -.94)])

    # --- tessuto: alfa 0 = parte dell'elemento, colorata dallo shader (o qui per la foto veloce)
    def paint(self):
        m = self.m; tx = Texels(m); tx.occlusion(48, 200, .012); n = m.atlas
        img = np.zeros((n, n, 3)); glow = np.zeros((n, n)); el = hexes(ELEM[self.sign])
        kinds = np.array([p["paint"] for p in m.parts] + ["-"])[tx.part]; ys, xs = np.mgrid[0:n, 0:n]
        for kind in set(kinds.flat) - {"-"}:
            q = kinds == kind; r, c = ys[q], xs[q]; p, nn, u, v, ao = tx.p[q], tx.n[q], tx.u[q], tx.v[q], tx.ao[q]
            fine, mid, big = noise(p * 42, 1), noise(p * 14, 2), noise(p * 4.5, 3); light = .5 + .5 * nn[:, 1]
            base = .10 + .62 * ao ** 1.2 + .22 * (light - .5) + .14 * (mid - .5)
            if kind in ("fur", "ribs", "head"):
                hair = noise(p * V(40, 40, 9), 5) - .5; x = base * .80 + .20 * hair
                if kind == "ribs":
                    z = p[:, 2]; on = (z > -.34) & (z < .46) & (np.abs(nn[:, 1]) < .75)
                    x += np.where(on, .13 * np.sin((z * 1.0 + (p[:, 1] - 1.35) * -.45) * 46), 0)
                col = ramp(FUR if self.kind != "mole" else SHAG, x, r, c, .6)
                if kind == "head":  # la maschera del mostro sul muso
                    y = np.abs(p[:, 0]); z = p[:, 2]
                    if self.kind == "veltro":
                        band = {"fuoco": (z > 1.34) & (z < 1.58) & (nn[:, 1] > -.45), "corruzione": (np.abs(y - .055) < .022) & (nn[:, 1] > 0)}.get(self.sign, (y < .024) & (nn[:, 1] > 0))
                        col = np.where(band[:, None], ramp(el, .30 + .45 * ao + .3 * (fine - .5), r, c, .8), col); glow[r[band], c[band]] = 1
            elif kind == "shag": col = ramp(SHAG, base * .85 + .34 * (noise(p * V(30, 6, 30), 6) - .5), r, c, .6)
            elif kind == "iron":
                col = ramp(IRON, base * .92 + .16 * (mid > .70) - .12 * (np.abs(noise(p * 11, 9) - .5) < .025), r, c, .6)
                rust = smooth(.50, .78, .6 * big + .4 * mid)[:, None]; col = col * (1 - rust) + col * V(1.45, .86, .60) * rust
            elif kind == "steel": col = ramp(el, .06 + .62 * ao + .30 * (light - .5) + .12 * (mid - .5), r, c, .6); glow[q] = .5
            elif kind == "leather": col = ramp(LEATHER, base * .8 + .15 * (fine - .5), r, c)
            elif kind == "ochre": col = ramp(OCHRE, base + .04 + .24 * (noise(p * V(16, 40, 16), 4) - .5), r, c)
            elif kind == "bone": col = ramp(BONE, base + .05 - .2 * (np.abs(noise(p * V(22, 7, 22), 5) - .5) < .03), r, c, .7)
            elif kind == "claw": col = ramp(CLAW, base, r, c)
            elif kind == "lid": col = np.tile(V(6, 5, 7), (len(r), 1))
            elif kind == "pupil": col = np.tile(V(10, 6, 8), (len(r), 1))
            elif kind == "bright": col = np.tile(el[3], (len(r), 1)); glow[q] = 1
            elif kind == "gem": col = ramp(el, -.04 + .60 * ao + .62 * (light - .5) + .18 * (v - .5) + .10 * (mid - .5), r, c, .5); glow[q] = 1
            elif kind == "elem":
                x = .30 + .50 * (noise(p * V(9, 9, 5), 8)) + .20 * ao + .20 * (light - .5)
                if self.sign == "fuoco": x = 1.02 - .85 * v + .30 * (mid - .5)
                col = ramp(el, x, r, c, .6); glow[q] = 1
            elif kind == "soul":
                x = .02 + .62 * smooth(.40, .72, noise(p * V(7, 7, 4), 8)) + .22 * ao * light
                col = ramp(el, x, r, c, .6); glow[q] = 1
            else: raise SystemExit(kind)
            img[r, c] = col
        self.img, self.glow = np.clip(img, 0, 255), glow
        return self

    def save(self, name):
        b = io.BytesIO(); Image.fromarray(self.img.astype(np.uint8)).save(b, "PNG")
        write_glb(name + ".glb", self.m, b.getvalue(), {}, 24)
        Image.fromarray(np.dstack([self.img, 255 * (1 - self.glow)]).astype(np.uint8)).save(name + ".png")

if __name__ == "__main__":
    for job in sys.argv[2:]:
        body, sign = job.split(":"); b = Beast(body, sign).paint(); name = body + "_" + sign; b.save(name)
        print(name, len(b.m.tris), "triangoli")
        rgba = np.dstack([b.img, 255 * (1 - b.glow)])
        shots = [snapshot(b.m, rgba, {}, t, tl, 640, 480, 3.0, 1.15, glow=True) for t, tl in ((-90, 8), (-35, 14), (180, 34), (215, 30))]
        Image.fromarray(np.vstack([np.hstack(shots[:2]), np.hstack(shots[2:])])).save(name + "_look.png")
