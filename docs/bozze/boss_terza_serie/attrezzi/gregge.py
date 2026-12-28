"""IL GREGGE: il cane non ne ha persa nemmeno una. Le ha strette finche' non sono diventate una cosa sola."""
from third import *
class Gregge(Draft):
    ATLAS = 2300; DENSITY = 105.; REACH = 2.4; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def fleece(t):
            p = t["p"]; a, b = noise(p * 13, 51), noise(p * 27, 52); curl = np.abs(np.sin((a * 3.2 + b * 1.3) * np.pi)); x = t["base"] * 1.02 + .26 * (curl - .55) + .10 * (t["light"] - .5) + .02 - .22 * smooth(.62, .85, noise(p * 2.6, 53)) - .16 * smooth(.9, .2, p[:, 1]); return ramp(PAL["fleece"], x, t["r"], t["c"])
        def shorn(t): return ramp(hexes("0b0a0f 1d1a22 38323c 5c5259 85777a b3a49e"), t["base"] * .90 + .06 + .10 * np.abs(np.sin(t["v"] * 60)) - .12 * (noise(t["p"] * 20, 7) > .68), t["r"], t["c"])
        return dict(fleece=fleece, face=plain("jet", .04, 1., (30, 30, 30), .05), shorn=shorn, nose=plain("jet", -.06), dogface=two(plain("cream", -.05), plain("jet", .06), lambda t: np.abs(t["u"] - .25) < .09), collar=plain("wine", .1), bell=metal("brass", .2))
    def puff(self, c, r, seed, squash=(1, 1, 1)):
        """Un ciuffo: palla gonfia coi bozzi."""
        rng = np.random.default_rng(seed); ph = rng.random(6) * 6; g = []; c = V(*c)
        for t in np.linspace(.03, np.pi - .03, 8):
            g.append([c + V(np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)) * r * V(*squash) * (1 + .09 * np.sin(5 * a + ph[0]) * np.sin(4 * t + ph[1]) + .07 * np.sin(7 * t + 3 * a + ph[2])) for a in 2 * np.pi * np.arange(13) / 13])
        self.m.sheet("puff", g, ONE, closed=True, paint="fleece")
    def sheep(self, c, R, k=1.0, dog=False, tuft=True, mouth=0.):
        Q = lambda x, y, z: V(*c) + R @ (V(x, y, z) * k); r = lambda *a: np.array(a) * k; f = (R @ V(1, 0, 0), R @ V(0, 1, 0)); pt = "dogface" if dog else "face"
        if dog: self.tube("skull", [Q(0, .03, -.16), Q(0, .05, -.06), Q(0, .05, .06), Q(0, .0, .18), Q(0, -.03, .34), Q(0, -.04, .40)], r(.05, .14, .145, .10, .055, .015), 10, pt, flat=.95, frame=f)
        else: self.tube("skull", [Q(0, .05, -.18), Q(0, .055, -.08), Q(0, .05, .04), Q(0, .0, .17), Q(0, -.06, .30), Q(0, -.10, .37), Q(0, -.115, .39)], r(.05, .125, .130, .105, .080, .062, .02), 10, pt, flat=1.12, frame=f)
        for s in (-1, 1):
            if dog: self.tube("ear", [Q(s * .09, .13, -.05), Q(s * .13, .26, -.06), Q(s * .12, .36, -.02)], r(.05, .045, .004), 6, "face", flat=.4)
            else: self.tube("ear", curve([Q(s * .09, .09, -.06), Q(s * .20, .10, -.07), Q(s * .31, .05, -.05), Q(s * .38, -.01, -.02)], 6), r(.035, .055, .062, .055, .035, .004), 6, pt, flat=.35)
            self.eye(Q(s * .092, .098 if not dog else .105, .125), R @ V(s * .62, .34, 1), .040 * k, .66, .25 * s, up=R @ V(0, 1, 0), socket=1.35)
            if not dog: self.tube("nostril", [Q(s * .022, -.085, .375), Q(s * .030, -.070, .385)], .010 * k, 4, "nose")
        if tuft and not dog: self.puff(Q(0, .15, -.06), .115 * k, int(abs(c[0] * 97 + c[1] * 31) * 9), (1.05, .8, 1.0))
        if dog: self.tube("collar", [Q(np.sin(a) * .125, -.02 + np.cos(a) * .125, -.14) for a in np.linspace(0, 2 * np.pi, 13)], .028 * k, 5, "collar"); self.ball("bell", Q(0, -.19, -.10), .055 * k, "bell", 8, 6)
    def leg(self, hip, kn, ft, k=1.0): h, n, f = V(*hip), V(*kn), V(*ft); self.tube("leg", curve([h, h * .4 + n * .6, n], 6), np.linspace(.085, .045, 6) * k, 6, "face"); self.tube("leg", curve([n, n * .5 + f * .5, f + V(0, .10, 0)], 6), np.array([.046, .050, .036, .030, .030, .036]) * k, 6, "face"); self.tube("hoof", [f + V(0, .12, 0), f + V(0, .03, .01), f + V(0, .0, .015), f], np.array([.034, .052, .056, .01]) * k, 6, "nose")
    def cloud(self, c, size, n, r, seed, low=-.75):
        c, size = V(*c), V(*size); rng = np.random.default_rng(seed); self.ball("core", c, 1.0, "fleece", 14, 9, size * .92)
        for i in range(n):
            y = 1 - 2 * (i + .5) / n; a = i * 2.39996
            if y < low: continue
            q = V(np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)); self.puff(c + q * size * .93, r * rng.uniform(.82, 1.22), seed * 100 + i)
    def on(self, c, size, az, el): a, e = np.radians(az), np.radians(el); return V(*c) + V(np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)) * V(*size)
    HEADS = [(0, 4, 1.0), (-24, 14, .98), (25, 10, 1.02), (-47, 2, 1.0), (48, -4, .98), (-12, 34, .98), (15, 38, .92), (-38, 36, .95), (41, 32, .96), (-66, 22, .95), (68, 20, .98), (-14, -20, .95), (17, -20, .98), (-40, -20, .92), (-82, -4, .95), (86, -2, .92), (0, 62, .92), (-58, 54, .88), (52, 56, .88), (-6, 86, .85)]
    def build(self):
        P = self.pose; rng = np.random.default_rng(5)
        if P in ("calm", "order"):
            C, S = (0, 1.86, 0), (1.78, 1.10, 1.22); self.cloud(C, S, 92, .36, 3)
            for i, (az, el, k) in enumerate(self.HEADS):
                if P == "order" and i == 1: continue
                q = self.on(C, V(*S) * (1.26 if i == 0 else 1.18), az, el); self.sheep(q, rot(-6, np.clip(az * .32, -26, 26) - 4, rng.normal(0, 7)), k * (1.55 if i == 0 else 1.30), i == 0)
            q = self.on(C, V(*S) * 1.16, 168, 18); self.sheep(q, rot(0, 118, -8), 1.25)
            for i in range(24):
                a = i * 2.39996; r = np.sqrt((i + .5) / 24); h = V(np.cos(a) * r * 1.35, 1.15, np.sin(a) * r * .85); f = h * V(1.10, 0, 1.12) + V(rng.normal(0, .06), 0, rng.normal(0, .06)); self.leg(h, h * V(1.04, 0, 1.04) + V(rng.normal(0, .05), .52, rng.normal(.03, .05)), f)
            if P == "order":
                e = V(-1.55, 1.10, 3.0); nk = curve([V(-.62, 2.0, .9), V(-.95, 2.55, 1.75), V(-1.35, 2.15, 2.45), e + V(.02, .02, -.18)], 16); self.tube("neck", nk, np.linspace(.17, .115, 16), 9, "shorn"); self.sheep(e, rot(8, -16, 10), 1.32)
        if P == "split":   # la lana cade tutta insieme. Sotto non c'era quasi niente: colli e zampe
            for i in range(46):
                a = i * 2.39996; r = .55 + 1.55 * np.sqrt((i + .5) / 46); self.puff((np.cos(a) * r * 1.12, .14 + .16 * (1 - r / 2.2), np.sin(a) * r * .85 - .1), .34 * rng.uniform(.8, 1.2), 900 + i, (1.15, .62, 1.1))
            B = V(0, 1.72, -.05); self.tube("trunk", curve([B + V(0, -.30, -.42), B + V(0, .02, -.32), B + V(0, .10, 0), B + V(0, .02, .32), B + V(0, -.12, .48)], 10), np.interp(np.linspace(0, 1, 10), [0, .2, .5, .8, 1], [.10, .30, .24, .32, .12]), 11, "shorn", flat=1.05)
            for i, (a, r, h) in enumerate(((-62, 1.75, 2.55), (-28, 1.45, 2.45), (30, 1.50, 2.50), (64, 1.80, 2.45), (105, 1.75, 2.62), (142, 1.55, 2.5), (-140, 1.55, 2.55), (-104, 1.80, 2.60))): d = V(np.sin(np.radians(a)), 0, np.cos(np.radians(a))); self.leg(B + d * .18, B * 0 + d * r * .62 + V(0, h, 0), d * r * 1.12 + V(0, .16, 0), 1.05)
            NK = [(-1.95, 3.05, .75, 1.0), (-1.38, 3.72, .45, 1.0), (-.72, 4.20, .30, .98), (.02, 4.45, .20, 1.02), (.76, 4.15, .30, .98), (1.42, 3.66, .45, 1.0), (1.98, 2.98, .75, 1.0), (-1.05, 2.92, 1.15, .98), (-.30, 3.42, 1.0, 1.0), (.42, 3.30, 1.05, .98), (1.10, 2.80, 1.15, 1.0), (-.55, 2.35, 1.6, .95), (.50, 2.22, 1.6, .95)]
            for i, (x, y, z, k) in enumerate(NK):
                e = V(x, y, z); R = rot(4, -x * 9 - 3, rng.normal(0, 10)); b = B + V(x * .10, .10, .06 + z * .1); mid = V(x * .95 + .30 * np.sin(i * 2.1), B[1] + (y - B[1]) * .45, z * .3 - .15); up = V(x * .92 - .12 * np.sin(i * 2.1), y + .16, z - .52); nk = curve([b, mid, up, e + R @ V(0, .05, -.12)], 18); self.tube("neck", nk, np.interp(np.linspace(0, 1, 18), [0, .2, .8, 1], [.12, .085, .070, .095]), 8, "shorn", bump=.05, seed=i); self.sheep(e, R, k * 1.18, False, i % 3 == 0)
            e = V(0, 1.55, 1.05); self.tube("neck", curve([B + V(0, 0, .3), B + V(0, .05, .62), e + V(0, .05, -.1)], 8), .11, 8, "shorn"); self.sheep(e, rot(-4, -4, 0), 1.55, True)
        if P == "down":
            C, S = (0, .72, -.1), (2.05, .74, 1.35); self.cloud(C, S, 92, .36, 3, -.4)
            for i, (az, el, k) in enumerate(self.HEADS):
                q = self.on(C, V(*S) * 1.14, az * 1.06, el * .8 + 4); q[1] = max(q[1], .20); self.sheep(q, rot(22 + rng.normal(0, 6), np.clip(az * .45, -40, 40), rng.normal(0, 34)), k * 1.28, i == 0)
            for i in range(16): a = 2 * np.pi * i / 16 + .2; d = V(np.cos(a) * 1.0, 0, np.sin(a) * .75); s = rng.normal(0, .12); self.leg(d * 1.55 + V(0, .30, 0), d * 2.0 + V(0, .42, 0), d * 2.45 + V(s, .03, s), .95)
if __name__ == "__main__": run(Gregge, "gregge")
