"""IL TELO: un lenzuolo, una lanterna e due mani che facevano le ombre. Poi le mani si sono tolte."""
from third import *
from PIL import ImageDraw, ImageFilter
SP = "/home/user/MonsterSurvivors/art/sprites/"
W2, H0, H1 = 1.95, .42, 2.98          # mezza larghezza del telo, orlo sotto, orlo sopra
PX = 400
def to(x, y): return ((x + W2) * PX, (H1 - y) * PX)
def stroke(d, pts, ws, c=255):
    k = curve([V(*p, 0) for p in pts], 40); w = np.interp(np.linspace(0, 1, 40), np.linspace(0, 1, len(ws)), ws)
    for p, r in zip(k, w): x, y = to(p[0], p[1]); r = r * PX; d.ellipse((x - r, y - r, x + r, y + r), fill=c)
def dog(d, ox=0, oy=0, k=1.0, mouth=.10):
    S = lambda pts, ws: stroke(d, [(ox + x * k, oy + y * k) for x, y in pts], [w * k for w in ws])
    S([(.75, -1.35), (.62, -.8), (.45, -.2), (.25, .15)], [.30, .24, .20, .30]); S([(.30, -1.4), (.35, -.8), (.30, -.2), (.15, .1)], [.22, .20, .18, .28])   # due avambracci: il collo
    S([(.30, .15), (.0, .20), (-.25, .16)], [.34, .33, .22])
    S([(-.10, .30), (-.55, .30), (-.95, .22), (-1.18, .13)], [.15, .115, .105, .07]); S([(-.10, .16), (-.55, .16), (-.92, .09), (-1.10, .01)], [.15, .11, .10, .065])  # muso: indice e medio
    S([(-.05, .0), (-.45, -.06 - mouth), (-.78, -.12 - mouth * 2.0), (-.95, -.14 - mouth * 2.2)], [.14, .10, .085, .05])   # mascella: anulare e mignolo
    S([(.22, .35), (.16, .66), (.02, .92)], [.13, .095, .045]); S([(.40, .30), (.46, .64), (.40, .94)], [.13, .095, .045])  # orecchie: i pollici
def shadow(pose):
    im = Image.new("L", (int(W2 * 2 * PX), int((H1 - H0) * PX)), 0); d = ImageDraw.Draw(im)
    if pose == "calm": dog(d, .05, 1.72, 1.02)
    if pose == "split":   # la macchia da cui esce
        S = lambda pts, ws: stroke(d, pts, ws); S([(-1.15, 1.05), (-.4, 1.12), (.55, 1.35), (1.25, 1.20)], [.22, .34, .56, .34]); S([(.55, 1.4), (.45, .9), (.35, .3)], [.55, .72, .90]); S([(.75, 1.5), (.95, 2.05)], [.42, .30])
    if pose == "order":
        s = Image.open(SP + "furetto_3.png" if __import__("os").path.exists(SP + "furetto_3.png") else SP + "agnello_3.png").convert("RGBA").split()[3]; k = 1.35; s = s.resize((int(k * PX), int(k * PX)), Image.BICUBIC); im.paste(255, (int(to(-1.25, 0)[0]), int(to(0, 1.80)[1])), s)
        S = lambda pts, ws: stroke(d, pts, ws); S([(1.9, 2.95), (1.3, 2.72), (.75, 2.45)], [.26, .22, .22]); S([(.75, 2.45), (.45, 2.42)], [.25, .24])
        for a in (((.35, 2.55), (-.35, 2.78), (-1.0, 2.62), (-1.28, 2.22)), ((.30, 2.45), (-.25, 2.55), (-.72, 2.36), (-.90, 1.98)), ((.35, 2.35), (-.05, 2.30), (-.38, 2.08), (-.50, 1.76)), ((.45, 2.25), (.22, 2.05), (.02, 1.82), (-.04, 1.56)), ((.75, 2.30), (.72, 1.95), (.55, 1.62), (.38, 1.40))): S(a, [.13, .095, .085, .03])
    return np.asarray(im.filter(ImageFilter.GaussianBlur(5)), float) / 255
class Telo(Draft):
    ATLAS = 2300; DENSITY = 130.; REACH = 2.3; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        S = shadow(self.pose); hole = dict(calm=[(-.10, 2.02, .060)], order=[], split=[], down=[])[self.pose]
        def cloth_light(front):
            def f(t):
                x, y = t["p"][:, 0], t["p"][:, 1]; r = np.sqrt(((x - .1) / 1.75) ** 2 + ((y - 1.75) / 1.35) ** 2); w = noise(t["p"] * V(120, 5, 0), 3) * .5 + noise(t["p"] * V(5, 120, 0), 4) * .5; q = np.clip(1.10 - r * .80 + .12 * (w - .5) + .16 * (noise(t["p"] * V(3.1, 2.3, 0), 71) - .5), 0, 1)
                stops = np.array([[44, 18, 34], [98, 40, 40], [168, 84, 50], [224, 146, 78], [250, 208, 138], [255, 238, 194]], float); c = np.stack([np.interp(q, np.linspace(0, 1, 6), stops[:, i]) for i in range(3)], 1)
                seam = (np.abs(x + .62 + .02 * np.sin(y * 9)) < .012) | (np.abs(x - .88) < .012) | ((np.abs(y - 1.18 - .02 * np.sin(x * 7)) < .012) & (x > -.62)); c = np.where(seam[:, None], c * .55, c)
                stain = noise(t["p"] * V(2.4, 2.4, 0), 61) > .70; c = np.where(stain[:, None], c * V(.80, .70, .62), c)
                i = np.clip(((H1 - y) * PX).astype(int), 0, S.shape[0] - 1); j = np.clip(((x + W2) * PX).astype(int), 0, S.shape[1] - 1); s = S[i, j][:, None]; c = c * (1 - s) + V(15, 6, 14) * s
                return c
            return soft(f)
        def heap(t):
            y = t["p"][:, 1]; x, z = t["p"][:, 0], t["p"][:, 2]; e = np.exp(-((x + .5) ** 2 + (z - .5) ** 2) / .5); q = np.clip(t["ao"] * .62 - .10 + e * .30 + .10 * (t["mid"] - .5) + .22 * (t["light"] - .5), 0, 1); return ramp(hexes("120e18 2c2430 54444e 86706e b89c88 e8cfa4"), q, t["r"], t["c"])
        return dict(front=cloth_light(True), back=cloth_light(False), heap=heap, bark=plain("oak", -.02, 1., (40, 5, 40), .3, .06), rope=plain("shroud", -.12, 1., (60, 60, 60)), shade=lambda t: ramp(PAL["char"], t["base"] * .62 - .06, t["r"], t["c"]), lamp=soft(lambda t: np.tile(V(255, 226, 150), (len(t["v"]), 1))), coat=cloth("cloth", "cloth", .02), hand=skin("mask", .15, .10), finger=finger("mask", .16, "mask"), arm=skin("mask", .1, .12))
    def lantern(self, c, R=np.eye(3), k=1.0):
        self.lathe("lampbase", V(*c), [(.02, 0), (.15 * k, 0), (.16 * k, .04 * k), (.12 * k, .06 * k)], 8, "brass", R); self.lathe("lampglow", V(*c), [(.02, .06 * k), (.10 * k, .07 * k), (.115 * k, .2 * k), (.10 * k, .33 * k), (.02, .34 * k)], 8, "lamp", R); self.lathe("lampcap", V(*c), [(.13 * k, .33 * k), (.15 * k, .35 * k), (.06 * k, .45 * k), (.03 * k, .5 * k), (.001, .52 * k)], 8, "brass", R)
        for a in range(4): v = lambda y: V(*c) + R @ V(np.sin(a * 1.57 + .4) * .13 * k, y * k, np.cos(a * 1.57 + .4) * .13 * k); self.tube("bar", [v(.05), v(.34)], .010 * k, 4, "brass")
    def shape(self, x, y): return V(x + .03 * np.sin(y * 3), y, .10 * np.sin((x + W2) / (2 * W2) * np.pi) * np.sin((H1 - y) / (H1 - H0) * np.pi * .8) + .045 * np.sin(x * 7 + y * 1.5) * smooth(H1, H0, y))
    def beast_head(self, root, R, k, jaw=1.0):
        """Il cane fatto con le dita, ma vero: collo d'avambraccio, muso di dita, orecchie di pollici."""
        Q = lambda x, y, z: V(*root) + R @ (V(x, y, z) * k); d = lambda pts, rs: self.tube("sfinger", curve([Q(*p) for p in pts], 12), np.interp(np.linspace(0, 1, 12), np.linspace(0, 1, len(rs)), rs) * k * V(*([1.0, .98, .95, 1.0, 1.08, .98, .93, .97, 1.08, .95, .8, .35])), 8, "shade")
        self.ball("spalm", Q(0, .02, -.02), .33 * k, "shade", 12, 8, (.95, .82, 1.05), R)
        for s in (-.13, .13): d([(s, .14, .10), (s * 1.0, .20, .52), (s * .8, .13, .92), (s * .6, -.02, 1.16)], [.150, .120, .108, .08]); d([(s, -.08, .10), (s, -.20 * jaw, .46), (s * .8, -.36 * jaw, .76), (s * .6, -.40 * jaw, .94)], [.13, .10, .09, .06]); d([(s * 1.4, .20, -.04), (s * 1.9, .52, -.10), (s * 1.8, .86, .02), (s * 1.2, 1.02, .12)], [.13, .10, .085, .05])
        for s in (-1, 1): self.eye(Q(s * .27, .13, .17), R @ V(s * .75, .15, 1), .062 * k, .75, -.3 * s, up=R @ V(0, 1, 0))
    def build(self):
        P = self.pose; dn = P == "down"
        # pali storti, traversa, tiranti
        if not dn:
            for s in (-1, 1): self.tube("pole", curve([V(s * 2.13, -.05, 0), V(s * 2.07, .9, .05 * s), V(s * 2.16, 2.0, -.03), V(s * 2.05, 3.18, 0), V(s * 2.18, 3.52, .04)], 14), np.linspace(.105, .055, 14), 7, "bark", bump=.18, seed=s + 3); self.tube("fork", curve([V(s * 2.09, 2.9, 0), V(s * 2.36, 3.22, .06), V(s * 2.40, 3.66, .02)], 7), np.linspace(.055, .012, 7), 5, "bark"); self.tube("guy", curve([V(s * 2.08, 3.05, 0), V(s * 2.5, 1.5, -.55), V(s * 2.85, .02, -1.0)], 8), .014, 4, "rope"); self.tube("guy", curve([V(s * 2.08, 3.05, 0), V(s * 2.42, 1.5, .5), V(s * 2.7, .02, .9)], 8), .014, 4, "rope")
            self.tube("beam", curve([V(-2.35, 3.16, .03), V(-1, 3.10, .03), V(.6, 3.13, .03), V(2.4, 3.05, .03)], 14), .062, 7, "bark", bump=.15, seed=9)
            xs = np.linspace(-W2, W2, 41); ys = np.linspace(H1, H0, 22); rng = np.random.default_rng(4); frayed = .10 * rng.random(41) + .05 * np.sin(xs * 5)
            g = [[self.shape(x, y - (frayed[j] if i == 21 else 0)) for j, x in enumerate(xs)] for i, y in enumerate(ys)]; self.both("telo", g, "front", "back")
            for x in np.linspace(-W2 + .05, W2 - .05, 9): q = self.shape(x, H1); self.tube("tie", [q + V(0, -.03, .03), V(x + .02, 3.18, .10), V(x, 3.20, .0), V(x - .02, 3.14, -.06), q + V(0, -.03, -.03)], .016, 4, "rope"); self.ball("peg", q + V(0, -.02, .03), .035, "oak", 5, 4)
            self.slab("stool", (.1, .80, -1.75), np.eye(3), (.62, .06, .5), "oak"); [self.tube("sleg", [V(.1 + a, .78, -1.75 + b), V(.1 + a * 1.4, 0, -1.75 + b * 1.4)], .03, 5, "oak") for a in (-.22, .22) for b in (-.18, .18)]; self.lantern((.1, .83, -1.75), k=1.25)
        if P in ("calm", "order"):   # dietro: un cappotto appeso a un ramo, vuoto, con le mani
            c = V(1.25, 2.15, -1.25); self.tube("hang", curve([V(2.1, 2.9, -.1), V(1.8, 2.75, -.7), V(1.25, 2.55, -1.2)], 8), .05, 6, "bark"); self.tube("hang", [V(1.25, 2.6, -1.2), c], .02, 4, "rope")
            n = 15; top = [c + V(np.sin(a) * .16, .02, np.cos(a) * .10) for a in np.linspace(-np.pi, np.pi, n)]; low = [V(1.25 + np.sin(a) * .42, .62, -1.25 + np.cos(a) * .26) for a in np.linspace(-np.pi, np.pi, n)]; self.cloth("coat", top, low, 9, .22, 5, "coat", bulge=.09, center=(1.25, -1.25))
            for s, el, wr in ((-1, V(.75, 1.05, -1.35), V(.22, 1.42, -.92)), (1, V(1.05, 1.10, -.80), V(.45, 1.46, -.72))): sh = c + V(s * .20, -.12, .02); self.tube("sleeve", curve([sh, (sh + el) / 2 + V(.05, .02, 0), el, el * .55 + wr * .45], 9), np.linspace(.13, .10, 9), 8, "coat"); self.tube("arm", [el * .6 + wr * .4, el * .2 + wr * .8, wr], [.05, .04, .036], 7, "arm"); self.hand(wr, V(-1, .25, .1), V(0, .3, -s), 1.35, (8, -4, -16), .8, None, 1.0)
        if P == "split":   # la luce c'e', le mani no. L'ombra e' rimasta, ed esce
            R = rot(10, -66, 4); root = V(.05, 2.42, 1.15); self.tube("sneck", curve([V(.85, 1.55, -.12), V(1.05, 1.95, .35), V(.75, 2.36, .85), root + V(.14, -.06, -.04)], 12), [.40, .38, .34, .31, .29, .27, .26, .25, .245, .24, .22, .16], 10, "shade"); self.beast_head(root, R, .92)
            for s, el, wr in ((-1, V(-1.95, 1.75, .95), V(-1.75, .20, 1.75)), (1, V(1.75, 1.60, 1.10), V(1.55, .20, 2.0))): self.tube("sarm", curve([V(s * .85 + .15, 1.22, -.12), V(s * 1.30, 1.68, .45), el, el * .45 + wr * .55, wr], 13), np.interp(np.linspace(0, 1, 13), [0, .3, .5, .75, 1], [.22, .17, .14, .10, .085]), 9, "shade"); self.hand(wr, V(s * .1, -.25, 1), V(0, 1, .2), 3.0, (6, -14, -16), 1.35, .02, 1.0, paint="shade", nails="shade")
            self.tube("puddle", [V(0, .012, .1), V(0, .012, .1), V(0, .02, .1)], [2.0, 1.9, .05], 26, "black", frame=(V(1, 0, 0), V(0, 0, .75)))
        if P == "order": self.eye(self.shape(1.02, 2.62) + V(0, 0, .02), (0, 0, 1), .055, .7); self.eye(self.shape(1.30, 2.70) + V(0, 0, .02), (0, 0, 1), .055, .7)
        if P == "calm": self.eye(self.shape(-.12, 2.02) + V(0, 0, .02), (0, 0, 1), .062, .72, -.25)
        if dn:
            self.tube("pole", curve([V(2.13, -.05, -.5), V(2.05, .9, -.45), V(1.85, 1.75, -.5)], 9), np.linspace(.105, .07, 9), 7, "bark", bump=.18, seed=4); self.tube("pole", curve([V(-2.3, .10, -.3), V(-.9, .16, -.9), V(.7, .30, -1.1)], 9), np.linspace(.105, .055, 9), 7, "bark", bump=.18, seed=2); self.tube("beam", curve([V(1.95, 1.65, -.5), V(.6, 1.25, -.35), V(-1.2, .55, -.1), V(-2.2, .10, .3)], 10), .06, 7, "bark", bump=.15, seed=9)
            xs = np.linspace(-1, 1, 71); zs = np.linspace(-1, 1, 51); rng = np.random.default_rng(3); g = []
            TOP = ((-.92, .05, 1.30), (-.52, -.02, 1.22), (-.70, .30, .98), (-.80, .95, .58), (.70, -.15, .74), (1.25, .25, .42), (-1.6, .2, .34))
            def H(x, z):
                a = np.array([h - (1.25 + .20 * np.sin(9 * np.arctan2(z - q, x - p) + i)) * np.sqrt((x - p) ** 2 + (z - q) ** 2 + .004) ** .80 for i, (p, q, h) in enumerate(TOP)]); return np.log(np.exp(a * 14).sum(0) + 1) / 14
            for z in zs: g.append([V(x * 2.0 * (1 - .10 * z * z), 0, z * 1.35 * (1 - .12 * x * x) + .15) for x in xs])
            g = np.array(g); x, z = g[..., 0], g[..., 2]; g[..., 1] = H(x, z) + .02 + .02 * np.abs(np.sin(x * 9 - z * 7)); self.both("telo", g, "heap")
            for s in (-1, 1): q = V(-.74 + s * .17, 0, .52); q[1] = H(q[0], q[2]) + .03; self.eye(q + V(0, .03, .05), (-.1 + s * .3, .35, 1), .065, .6, -.2 * s)
            self.lantern((.55, .16, 1.25), axis_rot((1, 0, .4), 84), 1.2)
if __name__ == "__main__": run(Telo, "telo")
