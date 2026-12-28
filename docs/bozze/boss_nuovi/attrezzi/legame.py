"""IL LEGAME: due anelli di braccia che non si lasciano. Al centro un pugno che stringe un occhio."""
from kit import *
TONES = ["skin", "pale", "ash", "burnt", "drown"]
PAL["ash"] = hexes("08080a 17171b 2d2c33 4b4a53 706e78 9896a0 bdbbc2"); PAL["burnt"] = hexes("040303 0a0606 150b0a 25130f 3a1d16 5a2a1e 8a4630"); PAL["drown"] = hexes("07090a 121718 232b2b 3d4745 616b65 8b9188 b8b9a9")
class Legame(Draft):
    ATLAS = 1800; REACH = 2.0
    BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        d = dict(knot=skin("pale", .7, .05))
        for i, p in enumerate(TONES): d["a%d" % i] = skin(p, .5, .02); d["f%d" % i] = finger(p, .10)
        return d
    def link(self, c0, c1, bulge, r, tone, wrap=True, seed=0, eye=None, start=0.0):
        """Un avambraccio da c0 a c1 (curvo) che in fondo stringe chi viene dopo. Restituisce la linea."""
        pts = curve([c0, (c0 + c1) / 2 + bulge, c1], 11)
        rr = np.array([.80, 1.05, 1.22, 1.25, 1.18, 1.02, .86, .74, .66, .64, .70]) * r
        self.tube("arm", pts, rr, 8, "a%d" % tone, flat=.86, bump=.04, seed=seed, density=.9); return pts
    def grip(self, c, t, face, r, tone, seed=0):
        """Una mano chiusa attorno a un polso: c = centro del polso, t = verso del braccio preso, face = dove sta il dorso."""
        t = unit(t); a = unit(face - t * (face @ t)); b = np.cross(t, a); rng = np.random.default_rng(seed)
        self.tube("back", [c - t * r * 1.75 + a * r * .55, c - t * r * 1.0 + a * r * .92, c + t * r * .1 + a * r * 1.10, c + t * r * 1.0 + a * r * .95, c + t * r * 1.45 + a * r * .7], np.array([.80, 1.05, 1.15, 1.05, .75]) * r, 8, "a%d" % tone, flat=.55, frame=(b, a))
        for k in range(4):
            z = (-.95 + k * .68) * r; rad = r * 1.42; pts = []
            for q in np.linspace(38, 262 - 12 * abs(k - 1.4), 8):
                x = np.radians(q); pts.append(c + t * (z + .22 * r * np.sin(x) + rng.normal(0, .04) * r) + (a * np.cos(x) + b * np.sin(x)) * rad)
            self.tube("fing", pts, np.array([.36, .34, .33, .28, .30, .25, .22, .08]) * r, 5, "f%d" % tone, density=1.0)
        pts = [c + t * (-.7 + .5 * f) * r + (a * np.cos(x) + b * np.sin(x)) * r * 1.42 for f, x in zip(np.linspace(0, 1, 5), np.radians(np.linspace(-30, -168, 5)))]
        self.tube("fing", pts, np.array([.40, .37, .36, .28, .08]) * r, 5, "f%d" % tone)
        self.back = (c + a * r * 1.68 - t * r * .1, a, t)
    def circle(self, c, R, rad, n, r, tones, eyes=False, a0=0.0, gap=None, seed=0):
        at = lambda a: c + R @ V(np.sin(a) * rad, np.cos(a) * rad, 0); step = 2 * np.pi / n
        for i in range(n):
            if gap is not None and i == gap: continue
            a = a0 + i * step; tone = tones[i % len(tones)]
            p0, p1 = at(a - step * .18), at(a + step * 1.02); m = at(a + step * .42); self.link(p0, p1, (m - (p0 + p1) / 2) * 1.10, r, tone, seed=seed + i)
            if gap is not None and (i + 1) % n == gap: continue
            e = a + step * 1.06; tan = R @ V(np.cos(e), -np.sin(e), 0); out = R @ V(np.sin(e), np.cos(e), 0); face = out * .75 + R @ V(0, 0, 1) * (.75 if i % 2 else -.55)
            self.grip(at(e), tan, face, r * .92, tone, seed + i)
            if i % 3 == 0: self.bleed(at(e), .13, 2.0, .95)
            if eyes: q, w, t = self.back; self.eye(q + w * .012, w, r * .42, .58, 0, up=np.cross(w, t))
    def core(self, c, R, k, open_=0.0):
        """Il nodo: dieci dita di mani diverse strette attorno a un occhio."""
        T = lambda *p: c + R @ (V(*p) * k)
        self.ball("knot", c, .235 * k, "flesh", 12, 9, R=R, bump=0) if False else self.ball("knot", c, .22 * k, "flesh", 12, 9, R=R)
        self.tube("orb", [T(0, 0, .17), T(0, 0, .235), T(0, 0, .262)], [.135 * k, .115 * k, .012], 14, "glow" if False else "sclera", frame=(R @ V(1, 0, 0), R @ V(0, 1, 0)))
        self.tube("orb", [T(0, 0, .235), T(0, 0, .262), T(0, 0, .272)], [.082 * k, .066 * k, .004], 12, "glow", frame=(R @ V(1, 0, 0), R @ V(0, 1, 0)))
        self.tube("pupil", [T(0, 0, .262), T(0, 0, .280), T(0, 0, .282)], [.026 * k, .020 * k, .002], 8, "void", frame=(R @ V(.55, 0, 0), R @ V(0, 1.6, 0)))
        n = 11; rng = np.random.default_rng(3)
        for i in range(n):
            a = 2 * np.pi * i / n + rng.normal(0, .06); d = V(np.cos(a), np.sin(a), 0); tw = V(-np.sin(a), np.cos(a), 0) * .07; r = .285 + .02 * (i % 2); tone = i % 5; pts = []
            reach = [1.05, .80, .95, .72, 1.0, .85][i % 6]
            for q in np.linspace(-1.35, .98 * reach, 9):
                o = open_ * smooth(-.6, 1., q) * .42; pts.append(T(*(d * (np.cos(q) * r + o) + tw * (q + 1) + V(0, 0, np.sin(q) * r + o * .15))))
            self.tube("fing", pts, np.array([.080, .076, .064, .058, .064, .050, .054, .040, .010]) * k, 6, "f%d" % tone, density=1.0)
        for i in range(5):      # polsi mozzati dietro
            a = 2 * np.pi * i / 5 + .4; d = V(np.cos(a) * .75, np.sin(a) * .75, -.75); p = [T(*(d * f)) for f in (.18, .30, .40, .46)]
            self.tube("wrist", p, np.array([.085, .068, .066, .060]) * k, 7, "a%d" % i, bump=.05); self.tube("stump", [p[-1] - (p[-1] - p[-2]) * .2, p[-1] + (p[-1] - p[-2]) * .12, p[-1] + (p[-1] - p[-2]) * .5], np.array([.056, .046, .018]) * k, 7, "flesh", bump=.2)
        self.bleed(T(0, -.10, .20), .20 * k, 2.6, .9)
    def build(self):
        P = self.pose; A = [0, 1, 2, 3, 4]; r = .088
        self.materials_extra = 1
        if P == "calm":
            c = V(0, 1.66, 0); self.circle(c + V(-.10, .06, 0), rot(-12, 24, 14), 1.18, 11, r, [1, 0, 2, 1, 3]); self.circle(c + V(.12, -.10, 0), rot(68, -10, -22), 1.10, 10, r, [4, 2, 0, 3, 1], seed=40); self.core(c, rot(2, 6, 4), 1.42)
        elif P == "order":      # un anello si stacca e cade attorno alla preda
            c = V(-.05, 1.90, -.25); self.circle(c, rot(-8, 16, 40), 1.12, 11, r, [1, 0, 2, 1, 3]); self.circle(V(-.45, .62, 1.75), rot(76, 0, 10), .86, 10, r * .95, [4, 2, 0, 3, 1], seed=40); self.core(c, rot(18, -8, -6), 1.42)
            ps = curve([c + V(-.1, -.3, .2), V(-.30, 1.15, .75), V(-.42, .85, 1.0)], 4)
            for i in range(3): self.link(ps[i], ps[i + 1], V(0, .02, 0), r * .9, [1, 3, 0][i], seed=70 + i); self.grip(ps[i + 1], ps[i + 1] - ps[i], V(.3, .4, 1), r * .82, [1, 3, 0][i], 70 + i)
        elif P == "split":      # un anello si spezza: due catene di braccia che cercano
            c = V(0, 1.74, -.1); self.circle(c + V(0, .05, 0), rot(-10, -14, 8), 1.20, 11, r, [1, 0, 2, 1, 3], eyes=True); self.core(c, rot(4, 0, -4), 1.55, .55)
            for s, keys, tn in ((1, [V(.30, -.10, .10), V(.95, .25, .45), V(1.62, .55, .55), V(2.10, .20, .85), V(2.05, -.50, 1.15)], [4, 2, 0, 3, 1]), (-1, [V(-.30, -.15, .10), V(-.95, -.35, .50), V(-1.55, -.10, .85), V(-1.95, .45, .95), V(-1.75, 1.05, 1.15)], [2, 3, 4, 1, 0])):
                ps = curve([c + k for k in keys], 6)
                for i in range(5):
                    self.link(ps[i], ps[i + 1], V(0, .03, 0), r, tn[i], seed=80 + i)
                    if i < 4: self.grip(ps[i + 1], ps[i + 1] - ps[i], V(.2 * s, .6, .8), r * .92, tn[i], 80 + i); q, w, t = self.back; self.eye(q + w * .012, w, r * .42, .58, 0, up=np.cross(w, t)); self.bleed(ps[i + 1], .12, 2, .9)
                d = unit(ps[-1] - ps[-2]); self.hand(ps[-1], d + V(0, 0, .5), V(0, .5, .8) if s > 0 else V(0, -.2, 1), 1.75, (-12, -26, -36), paint="a%d" % tn[4], nails="f%d" % tn[4], thumb=-s, spread=1.5, long=1.2)
        else:                   # gli anelli crollano, il pugno si apre
            self.circle(V(-.30, .13, .15), rot(-86, 0, 4), 1.28, 11, r, [1, 0, 2, 1, 3]); self.circle(V(.42, .56, -.30), rot(-34, 26, 20), 1.02, 10, r, [4, 2, 0, 3, 1], seed=40, gap=7); self.core(V(-.15, .42, .30), rot(-28, 8, 14), 1.5, 1.0)
            self.m.pos = [V(q[0], max(q[1], .01), q[2]) for q in self.m.pos]
COMMON["sclera"] = lambda t: np.where((np.abs(noise(t["p"] * 30, 51) - .5) < .035)[:, None], V(120, 20, 18), ramp(hexes("4a2a26 8a6a60 b9a596 d8cbb8"), t["base"] + .25, t["r"], t["c"]))
if __name__ == "__main__": run(Legame, "legame")
