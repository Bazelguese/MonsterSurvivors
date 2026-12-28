"""LA TAVOLATA: e' pronto da anni. Le sedie sono le zampe, i coperchi si alzano da soli."""
from third import *
class Tavolata(Draft):
    ATLAS = 2300; DENSITY = 105.; REACH = 2.3; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def bare(t):
            c = ramp(PAL["oak"], t["base"] * .9 + .28 * (noise(t["p"] * V(26, 3, 26), 6) - .5), t["r"], t["c"]); return c
        return dict(seat=plain("wine", .0, 1., (40, 40, 40), .1), dark=plain("oak", -.10, .95, (26, 5, 26), .07, .05), bare=bare, plate=lambda t: ramp(PAL["porcelain"], t["base"] * .8 + .22, t["r"], t["c"]), waxc=lambda t: ramp(PAL["wax"], t["base"] * .8 + .25, t["r"], t["c"]), glass=lambda t: ramp(hexes("12202a 2a4450 5a8088 a8cfd0 e8ffff"), t["base"] * .7 + .3 * (t["n"][:, 0] > .4), t["r"], t["c"]))
    def moved(self, n0, f): self.m.pos[n0:] = [f(q) for q in self.m.pos[n0:]]
    def chair(self, c, R, k=1.0, legs=None, tall=1.0, w=.25):
        """c = centro del sedile. R @ z = dove guarda chi siede. legs: 4 coppie (ginocchio, piede) nel mondo, davanti sx/dx, dietro sx/dx."""
        Q = lambda x, y, z: V(*c) + R @ (V(x, y, z) * k); self.slab("seat", Q(0, 0, 0), R, (w * 2 * k, .06 * k, .46 * k), "dark"); self.ball("cushion", Q(0, .045, 0), .20 * k, "seat", 9, 5, (1.05, .30, 1.0), R)
        for s in (-1, 1): self.tube("post", curve([Q(s * w * .92, 0, -.22), Q(s * w * .94, .45, -.25), Q(s * w * .98, .90 * tall, -.31), Q(s * w * 1.02, 1.08 * tall, -.36)], 8), np.array([.032, .030, .028, .028, .027, .026, .024, .022]) * k, 6, "dark"); self.lathe("finial", Q(s * w * 1.02, 1.08 * tall, -.36), [(.022 * k, 0), (.045 * k, .04 * k), (.030 * k, .08 * k), (.036 * k, .11 * k), (.002, .22 * k)], 6, "dark", R)
        self.tube("crest", curve([Q(-w * .98, .90 * tall, -.31), Q(-w * .5, 1.04 * tall, -.33), Q(0, 1.16 * tall, -.34), Q(w * .5, 1.04 * tall, -.33), Q(w * .98, .90 * tall, -.31)], 9), np.array([.03, .036, .045, .052, .058, .052, .045, .036, .03]) * k, 6, "dark", flat=.6); self.tube("rail", [Q(-w * .93, .30, -.24), Q(w * .93, .30, -.24)], .022 * k, 5, "dark")
        for x in (-.45, 0, .45): self.tube("spindle", [Q(x * w, .30, -.24), Q(x * w, .62 * tall, -.27), Q(x * w, (1.10 - .2 * abs(x)) * tall, -.33)], np.array([.013, .024, .013]) * k, 5, "dark")
        for (kn, ft), (x, z) in zip(legs or [], ((-.85, .8), (.85, .8), (-.85, -.8), (.85, -.8))):
            a = Q(x * w, -.02, z * .23); kn, ft = V(*kn), V(*ft); self.tube("cleg", curve([a, a * .5 + kn * .5, kn], 5), np.array([.036, .034, .030, .030, .028]) * k, 6, "dark"); self.tube("cleg", curve([kn, kn * .5 + ft * .5, ft], 5), np.array([.030, .032, .026, .020, .014]) * k, 6, "dark"); self.ball("knee", kn, .048 * k, "dark", 7, 5)
    def cloche(self, c, r, up=.10, lean=0.0, eyes=True, face=(0, 0, 1), R=np.eye(3), seed=0, top=False):
        """Piatto, coperchio appena alzato, e dentro due occhi."""
        c = V(*c); rng = np.random.default_rng(seed); L = R @ axis_rot((1, 0, 0), -lean) @ axis_rot((0, 0, 1), rng.normal(0, 3)); hinge = c + R @ V(0, .03, -r * .9); o = hinge + L @ V(0, up * .25 * r / .3, r * .9)
        self.lathe("plate", c, [(.02, .0), (r * .8, .0), (r * 1.22, .035), (r * 1.24, .045), (r * .9, .03), (.02, .03)], 16, "plate", R)
        prof = [(r * 1.08, -.012), (r * 1.10, .012), (r, .03), (r * .98, r * .32), (r * .80, r * .68), (r * .48, r * .90), (r * .12, r * .99), (.03, r * 1.0), (.045, r * 1.06), (.055, r * 1.16), (.03, r * 1.24), (.001, r * 1.26)]; self.lathe("dome", o, prof, 16, "silver", L)
        self.lathe("inside", o, [(.001, r * .93), (r * .45, r * .84), (r * .9, r * .30), (r * .97, .03), (r * 1.05, -.01)], 16, "black", L)
        if eyes:
            e = c + R @ (V(0, r * .50, r * .02) if top else V(0, .045 + r * .17 + up * .22, r * .54))
            for s in (-1, 1): self.eye(e + R @ V(s * r * .30, 0, 0), R @ V(*face), r * (.20 if top else .155), .62, .16 * s, up=R @ (V(0, 0, -1) if top else V(0, 1, 0)))
            self.lathe("shadow", c, [(r * .96, .032), (r * .90, .05 + up * .3), (r * .55, r * .42), (.01, r * .50)], 14, "black", R)
    def branch(self, c, R=np.eye(3), k=1.0, lit=True):
        c = V(*c); self.lathe("cand", c, [(.02, 0), (.15 * k, 0), (.13 * k, .03 * k), (.035 * k, .07 * k), (.03 * k, .28 * k), (.055 * k, .33 * k), (.025 * k, .38 * k), (.025 * k, .62 * k), (.05 * k, .66 * k)], 8, "silver", R)
        for i, (x, y) in enumerate(((0, .66), (-.24, .56), (.24, .56), (-.44, .44), (.44, .44))):
            if x: self.tube("carm", curve([c + R @ V(0, .38 * k, 0), c + R @ V(x * .55 * k, .30 * k, 0), c + R @ V(x * k, (y - .06) * k, 0), c + R @ V(x * k, y * k, 0)], 8), .017 * k, 5, "silver")
            q = c + R @ V(x * k, y * k, 0); self.lathe("cup", q, [(.01, -.02), (.055 * k, 0), (.06 * k, .02), (.02, .02)], 7, "silver", R); h = (.24 - .05 * ((i * 7) % 3)) * k; self.tube("candle", [q, q + R @ V(0, h, 0), q + R @ V(0, h + .002, 0)], [.026 * k, .024 * k, .006], 6, "waxc")
            if lit: b = q + R @ V(0, h + .015, 0); s = .075 * k; self.tube("flame", [b, b + V(0, s * .5, 0), b + V(0, s * 1.1, 0), b + V(.01, s * 2.0, 0)], [s * .15, s * .40, s * .30, .002], 6, "flame")
    def table(self, bare=False, props=True):
        """Lunga sull'asse x, piano a quota zero, testa a -x."""
        L, D = 2.05, .62; self.slab("top", (0, -.05, 0), np.eye(3), (L * 2, .10, D * 2), "bare", 14.0)
        for s in (-1, 1): self.slab("apron", (0, -.17, s * (D - .10)), np.eye(3), (L * 1.85, .16, .05), "dark")
        if not bare:
            rim = []; n = 34
            for i in range(n): rim.append((-L + 2 * L * i / n, D))
            for i in range(10): rim.append((L, D - 2 * D * i / 10))
            for i in range(n): rim.append((L - 2 * L * i / n, -D))
            for i in range(10): rim.append((-L, -D + 2 * D * i / 10))
            rng = np.random.default_rng(8); N = len(rim); drop = .50 + .10 * np.sin(np.arange(N) * .9) + .05 * rng.random(N); rows = []
            for e, d, f in ((-.03, .012, 0), (.02, .010, 0), (.045, -.04, .2), (.055, -.20, .7), (.075, -.38, 1), (.10, -.62, 1.25)): rows.append([V(x + (e + .055 * f * np.sin(j * 1.75)) * np.sign(x) * (abs(x) > L - .01), d if d > -.5 else -drop[j], z + (e + .055 * f * np.sin(j * 1.75)) * np.sign(z) * (abs(z) > D - .01)) for j, (x, z) in enumerate(rim)])
            self.m.sheet("clothside", rows, ONE, closed=True, paint="linen", settled=True); self.m.sheet("clothside2", rows, ONE, closed=True, paint="linen", settled=True, flip=True); self.m.sheet("clothtop", [[V(x, .014, z) for x in np.linspace(-L - .02, L + .02, 5)] for z in (-D - .02, 0, D + .02)], ONE, paint="linen")
    def build(self):
        P = self.pose; Y = 1.42; n0 = len(self.m.pos); I = np.eye(3)
        spots = [(-.95, .30), (-.10, .32), (.72, .28), (1.50, .32), (-.62, -.30), (.28, -.32), (1.10, -.30)]
        if P in ("calm", "order"):
            self.table(); self.cloche((-1.50, .02, .08), .40, .42 if P == "calm" else .60, 24 if P == "calm" else 34, True, (-.35, .02, 1), rot(0, -16, 0), 1)
            for i, (x, z) in enumerate(spots): self.cloche((x, .02, z), .225 + .02 * (i % 3), .16 + .05 * ((i * 5) % 3), 12 + 5 * ((i * 3) % 3), z > 0 or i == 4, (-.3, .02, 1), rot(0, -10, 0), i + 3)
            self.branch((-.52, .02, .02), rot(0, 8, 2), 1.05); self.branch((1.12, .02, .02), rot(0, -6, -2), 1.05)
            for x, z in ((-1.02, .02), (-.25, -.02), (.35, .10), (.62, -.06), (1.72, .0)): self.lathe("glass", (x, .02, z), [(.055, 0), (.012, .012), (.010, .12), (.05, .17), (.055, .25), (.048, .25), (.01, .16)], 7, "glass")
            self.moved(n0, lambda q: q + V(0, Y, 0))
            rng = np.random.default_rng(2)
            def legs(x, z, s, out=.30): f = lambda a, b: V(x + a + rng.normal(0, .05), 0, z + b); return [(V(x - .34, .78, z + s * -.10), f(-.30, -s * .22)), (V(x + .34, .82, z + s * -.10), f(.34, -s * .22)), (V(x - .42, .92, z + s * (out + .22)), f(-.36, s * (out + .02))), (V(x + .42, .88, z + s * (out + .22)), f(.40, s * (out + .05)))]
            for x in (-1.30, -.42, .46, 1.34): self.chair((x, 1.02, -.92), I, 1.0, legs(x, -.92, -1), 1.10)
            for x in ((-1.32, .50, 1.40) if P == "calm" else (.50, 1.40)): self.chair((x, .98, .94), rot(0, 180, 0), 1.0, [legs(x, .94, 1)[i] for i in (1, 0, 3, 2)], .74)
            self.chair((2.42, 1.02, 0), rot(0, -90, 0), 1.05, [(V(2.25, .8, .35), V(2.2, 0, .28)), (V(2.25, .8, -.35), V(2.2, 0, -.30)), (V(2.85, .95, .38), V(2.75, 0, .34)), (V(2.85, .95, -.38), V(2.80, 0, -.34))], 1.15); self.chair((-2.40, 1.04, 0), rot(0, 90, 0), 1.18, [(V(-2.2, .8, -.38), V(-2.1, 0, -.30)), (V(-2.2, .8, .38), V(-2.15, 0, .30)), (V(-2.85, .95, -.42), V(-2.75, 0, -.36)), (V(-2.85, .95, .42), V(-2.80, 0, .36))], 1.42, .29)
            if P == "order":   # la sedia vuota viene a prendere uno dei tuoi, su zampe lunghissime
                self.chair((-1.55, .74, 2.55), rot(-6, -28, 5), 1.05, [(V(-1.95, .50, 2.95), V(-2.00, 0, 3.05)), (V(-1.10, .46, 2.98), V(-1.05, 0, 3.12)), (V(-1.75, 1.75, 1.75), V(-1.65, 1.15, .72)), (V(-1.05, 1.72, 1.80), V(-1.15, 1.15, .72))], 1.0)
        if P == "split":   # tolta la tovaglia, si alza in piedi
            self.table(True)
            for i, x in enumerate((-1.62, -.78, .06, .90, 1.62)):
                for s in ((0,) if i in (0, 4) else (-1, 1)): self.cloche((x, .0, s * .31), .36 if i == 0 else .235, .75 if i == 0 else .40, 62 if i == 0 else 48, True, (0, 1, .0), rot(0, 90, 0), i * 3 + s, True)
            for k in range(26): x = -1.2 + .115 * k; z = (.02 if k % 5 < 4 else 0); self.slab("score", (x, .004, .02), rot(0, 14 if k % 5 == 4 else 0, 0), (.014, .012, .11 if k % 5 < 4 else .5), "black")
            M = np.array([[0, 0, -1.], [-1, 0, 0], [0, 1, 0]]); T = rot(-6, 0, 3); self.moved(n0, lambda q: T @ (M @ q) + V(0, 2.40, .1))
            for i, y in enumerate((3.45, 2.65, 1.85, 1.10)):
                for s in (-1, 1): a = (38, 14, -8, -30)[i] + 4 * s; R = rot(0, 0, -s * (90 - a) * 1.0) @ rot(0, s * 14, 0); c = V(s * (.80 + .04 * (i % 2)), y + .1, -.05); tip = lambda u, v, w: V(s * u, y + v, w); hi = (.95, .55, .15, -.12)[i]; self.chair(c, R, .92, [(tip(1.75, hi, .55), tip(2.15 + .1 * i, hi - 1.05 if i < 3 else -y, 1.15)), (tip(1.60, hi + .25, .30), tip(2.45, hi - .75 if i < 3 else -y, .85)), (tip(1.55, hi, -.35), tip(2.2, hi - .9 if i < 3 else -y, -.75)), (tip(1.70, hi + .2, -.2), tip(2.5, hi - .7 if i < 3 else -y, -.45))], .95)
            self.chair((0, 4.42, -.02), rot(0, 0, 0), 1.25, None, 1.15, .30); self.chair((-.42, .52, .05), rot(0, 8, 0), .95, [(V(-.75, .38, .35), V(-.85, 0, .55)), (V(-.2, .35, .35), V(-.2, 0, .55)), (V(-.75, .4, -.35), V(-.85, 0, -.5)), (V(-.2, .4, -.35), V(-.2, 0, -.5))], .5); self.chair((.42, .52, .05), rot(0, -8, 0), .95, [(V(.2, .38, .35), V(.2, 0, .55)), (V(.75, .35, .35), V(.85, 0, .55)), (V(.2, .4, -.35), V(.2, 0, -.5)), (V(.75, .4, -.35), V(.85, 0, -.5))], .5)
            for q in (-1, 1): self.branch((q * .62, 4.36, -.02), rot(0, 0, -q * 9), 1.0)
            top = [V(x, 4.35, -.42) for x in np.linspace(-.75, .75, 26)]; low = [V(x * 1.9, .02, -1.0 - .25 * abs(np.sin(j))) for j, x in enumerate(np.linspace(-.75, .75, 26))]; self.cloth("cape", top, low, 12, .10, 3, "linen", fold=.12, bulge=.16, center=(0, 3))
        if P == "down":
            self.table(); self.cloche((-1.50, .02, .08), .40, .26, 16, True, (-.3, .02, 1), rot(0, -16, 0), 1); self.cloche((.72, .02, .28), .24, .12, 10, True, (-.3, .02, 1), I, 5); self.cloche((-.62, .02, .20), .24, .12, 10, True, (-.3, .02, 1), I, 6)
            T = rot(9, 0, -9); self.moved(n0, lambda q: T @ q + V(0, .98, 0))
            for i, (x, z, a, b, y) in enumerate(((-1.2, 1.25, 84, 20, .30), (.35, 1.45, -88, -60, .30), (1.75, 1.10, 86, 130, .30), (-.6, -1.2, -84, 60, .3), (1.0, -1.3, 85, 10, .3), (2.55, .1, -86, 80, .3))): R = rot(0, b, 0) @ rot(0, 0, a); c = V(x, y, z); F = lambda u, v, w: c + R @ V(u, v, w); self.chair(c, R, .95, [(F(-.3, -.35, .25), F(-.25, -.62, .5)), (F(.3, -.40, .25), F(.38, -.8, .25)), (F(-.28, -.42, -.25), F(-.36, -.8, -.3)), (F(.28, -.35, -.25), F(.2, -.6, -.5))], .9)
            self.chair((-2.45, .62, -.05), rot(0, 90, 0) @ rot(-14, 0, 0), 1.1, [(V(-2.2, .4, -.4), V(-2.0, 0, -.5)), (V(-2.2, .4, .4), V(-2.0, 0, .5)), (V(-2.9, .4, -.4), V(-3.1, 0, -.5)), (V(-2.9, .4, .4), V(-3.1, 0, .5))], 1.35, .29)
            for x, z, a in ((-.35, 1.75, 100), (1.0, 1.85, 70)): self.lathe("dome", (x, .22, z), [(.25, 0), (.24, .1), (.19, .18), (.03, .25), (.05, .28), (.001, .33)], 14, "silver", rot(0, a, 0) @ rot(78, 0, 0)); self.lathe("inside", (x, .22, z), [(.001, .22), (.17, .16), (.23, .08), (.245, .0)], 14, "black", rot(0, a, 0) @ rot(78, 0, 0))
if __name__ == "__main__": run(Tavolata, "tavolata")
