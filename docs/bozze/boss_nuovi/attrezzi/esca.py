"""L'ESCA: il tuo domatore ti saluta. Non e' il tuo domatore."""
from quiet import *
class Esca(Draft):
    ATLAS = 1900; DENSITY = 105.; REACH = 2.6; BASE = dict(jaw=2, R=(0, 0, 0), lift=(0, .0, 0)); POSES = dict(calm={}, order=dict(jaw=12), split=dict(jaw=44, R=(-7, 0, 0), lift=(0, .12, 0)), down=dict(jaw=20, R=(3, 0, 5), lift=(0, -.12, 0)))
    Z = [.95, .90, .76, .50, .15, -.35, -.95, -1.55, -2.1, -2.5]
    w = staticmethod(lambda z: lerp(z, Esca.Z[::-1], [.04, .30, .72, 1.18, 1.50, 1.58, 1.42, 1.08, .74, .56][::-1]))
    top = staticmethod(lambda z: lerp(z, Esca.Z[::-1], [.03, .22, .48, .78, .98, .98, .78, .52, .32, .24][::-1]))
    low = staticmethod(lambda z: lerp(z, Esca.Z[::-1], [.03, .12, .24, .36, .44, .46, .44, .38, .30, .24][::-1]))
    ym = staticmethod(lambda z: .50 + .10 * smooth(.9, -.2, z) + .10 * np.cos(np.clip(z, -2.5, 1) * 1.2))
    def materials(self):
        def abyss(t):
            p = t["p"]; x = t["base"] * .55 + .18 * (noise(p * V(6, 14, 6), 31) - .5) + .30 * smooth(.72, .9, noise(p * 30, 32)) * t["light"]; col = ramp(PAL["ink"], x, t["r"], t["c"]); return col
        def coat(pal): return lambda t: ramp(PAL[pal], t["base"] * .85 + .25 * (noise(t["p"] * V(40, 8, 40), 7) - .5) + .06, t["r"], t["c"])
        def drab(f, m, k): return lambda t: (lambda c: (c * (1 - m) + c.mean(1, keepdims=True) * m) * k)(f(t))
        d = dict(abyss=abyss, belly=lambda t: abyss(t) * 1.15 + V(6, 5, 9), gum=lambda t: ramp(PAL["ink"], t["base"] * .45, t["r"], t["c"]), needle=lambda t: ramp(PAL["porcelain"], t["base"] * .7 + .25 * t["v"], t["r"], t["c"]) * V(.88, .96, 1.0), photo=lamp((52, 190, 178)), face=lamp((255, 214, 150), .05), glowhand=lamp((255, 196, 120), .1), hair=fur(PAL["ink"], .0), boots=plain("wood", -.05), lure=plain("ink", .16))
        for i, c in enumerate(("navy", "sage", "wine", "grey", "rose", "wood", "moss")): d["c%d" % i] = drab(coat(c), .55, .62)
        for i, c in enumerate(("mustard", "wine", "cream", "rose", "mustard", "sage", "cream")): d["s%d" % i] = drab(coat(c), .30, .85)
        return d
    def after(self, q): return q
    def J(self, q): h = V(0, .55, -.45); return h + axis_rot((1, 0, 0), self.o["jaw"]) @ (V(*q) - h)
    def W(self, q): return rot(*self.o["R"]) @ V(*q) + V(*self.o["lift"])
    def build(self):
        P = self.pose; w, top, low, ym, J, W = self.w, self.top, self.low, self.ym, self.J, self.W; zs = [.95, .93, .86, .74, .56, .32, .05, -.3, -.7, -1.1, -1.5, -1.9, -2.2, -2.5]; F = lambda q: V(q[0], max(q[1], .012), q[2])
        g = []
        for z in zs:
            row = []
            for a in np.linspace(0, np.pi, 19):
                c, s = np.cos(a), np.sin(a); x = w(z) * np.sign(c) * abs(c) ** .80; y = ym(z) + top(z) * s ** .85 + .035 * np.sin(z * 7 + x * 5) * s + .13 * np.exp(-((abs(x) - .60) / .17) ** 2 - ((z - .28) / .24) ** 2) * s; row.append(F(W((x, y, z))))
            g.append(row)
        self.m.sheet("upper", g, ONE, paint="abyss", settled=True); g = []
        for z in zs:
            row = [V(w(z) * .97 * np.sign(np.cos(a)) * abs(np.cos(a)) ** .72, ym(z) - .012 - low(z) * np.sin(a) ** .85, z - .02) for a in np.linspace(0, np.pi, 15)]; k = smooth(-.9, -.2, z); g.append([F(W(q * (1 - k) + J(q) * k)) for q in row])
        self.m.sheet("lower", g, ONE, paint="belly", settled=True, flip=True)
        self.m.sheet("palate", [[W((w(z) * .95 * k, ym(z) + .02 + .18 * (1 - k * k) * smooth(.95, .3, z), z)) for k in np.linspace(-1, 1, 7)] for z in zs[:10]], ONE, paint="blackin", settled=True); self.m.sheet("floor", [[F(W(J((w(z) * .92 * k, ym(z) - .03 - .14 * (1 - k * k), z - .02)))) for k in np.linspace(-1, 1, 7)] for z in zs[:9]], ONE, paint="blackin", settled=True, flip=True)
        # aghi, non zanne
        path = [V(w(z), ym(z), z) for z in np.linspace(-.35, .945, 60)]; path = np.array(path + [V(-p[0], p[1], p[2]) for p in path[::-1]]); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]); at = lambda s: V(*[np.interp(s, d, path[:, k]) for k in range(3)]); rng = np.random.default_rng(5); n = 54
        for i in range(n):
            s = (i + .5) / n * d[-1]; c = at(s); inn = unit(V(-c[0], 0, -.5 * (c[2] + .3))); far = abs(s / d[-1] - .5) * 2; L = lerp(far, [0, .4, 1], [.30, .24, .07]) * rng.uniform(.55, 1.15); p = c + inn * .02 + V(0, .02, 0); self.tube("needle", [W(p), W(p + V(0, -L * .5, 0) + inn * .02), W(p + V(0, -L, 0) - inn * .02)], [.015, .010, .001], 4, "needle")
            if i % 2: p = J(c + inn * .05 + V(0, -.02, 0)); L *= .9; u = axis_rot((1, 0, 0), self.o["jaw"]) @ V(0, 1, 0); self.tube("needle", [W(p), W(p + u * L * .5), W(p + u * L - inn * .02)], [.015, .010, .001], 4, "needle")
        for f, r, pt in ((lambda q: W(q + V(0, .02, 0)), .034, "abyss"), (lambda q: F(W(J(q * V(.97, 1, 1) + V(0, -.03, -.02)))), .032, "belly")): self.tube("lip", [f(q) for q in path[::4]] + [f(path[-1])], r, 6, pt)
        for s in (-1, 1):       # occhi piccoli, lontanissimi fra loro
            zz = .40; cc = (.62 / w(zz)) ** 1.25; c = V(s * .62, ym(zz) + top(zz) * np.sqrt(1 - cc * cc) ** .85 + .11 * np.exp(-((zz - .28) / .24) ** 2), zz + .015); self.eye(W(c), V(s * .22, .12, 1), .040, .80, 0, socket=1.7)
        for k in range(64):     # lucine lungo i fianchi
            s = 1 if k % 2 else -1; z = .7 - 3.0 * (k // 2) / 32; a = .30 + .16 * np.sin(k * .7); c = V(s * w(z) * np.cos(a) ** .8, ym(z) + top(z) * np.sin(a) ** .85, z); self.ball("photo", W(c + V(s * .008, .004, .004)), .012 if k % 5 else .021, "photo", 5, 4)
        for s in (-1, 1):       # pinne che camminano, e una frangia sul dorso
            r0 = V(s * 1.38, .40, -.55); g = [[F(W(r0 + V(s * .72 * u, -.40 * u ** .7 + .10 * np.sin(u * 3), .10 - .30 * v + .34 * u - .20 * v * u + .03 * np.sin(v * 9)))) for v in np.linspace(-.6, 1.2, 7)] for u in np.linspace(0, 1, 6)]; self.both("fin", g, "abyss")
            for v in np.linspace(-.5, 1.1, 6): self.tube("ray", [F(W(r0 + V(s * .72 * u, -.40 * u ** .7 + .10 * np.sin(u * 3) + .012, .10 - .30 * v + .34 * u - .20 * v * u))) for u in np.linspace(0, 1.10, 6)], [.03, .026, .022, .018, .013, .004], 4, "lure")
        for k in range(15): z = -.35 - .13 * k; b = V(.05 * np.sin(k * 2), ym(z) + top(z) - .03, z); self.tube("spine", [W(b), W(b + V(0, .16 + .10 * np.sin(k * .22), -.12)), W(b + V(0, .30 + .16 * np.sin(k * .22), -.32))], [.024, .014, .002], 5, "lure")
        tl = curve([W(V(*q)) for q in [(0, .50, -2.35), (0, .50, -2.75), (.12, .42, -3.2), (.42, .26, -3.7), (.95, .14, -4.0)]], 14); self.tube('tail', [V(q[0], max(q[1], .05), q[2]) for q in tl], np.interp(np.linspace(0, 1, 14), [0, .25, .6, 1], [.62, .40, .18, .015]), 12, 'abyss', flat=.46, frame=None)
        # il filo e la figura che saluta
        root = W((0, ym(.1) + top(.1) - .02, .10))
        def line(foot, k, i, arm, hang=.0, top_=None, lean=0., face=0.):
            foot = V(*foot); hd = foot + V(0, 1.02 * k, -.03); tp = V(*top_) if top_ is not None else hd + V(-foot[0] * .15, .95, -.55); r0 = root + V(foot[0] * .22, -.04 * abs(foot[0]), -.18 * (i % 3)); self.tube("stalk", curve([r0, r0 * .55 + tp * .45 + V(0, .45, -.30), tp, tp * .35 + hd * .65 + V(0, .05, .06), hd + V(0, .02, -.05 * k)], 14), np.interp(np.linspace(0, 1, 14), [0, .5, 1], [.050, .026, .011]), 5, "lure"); self.puppet(foot, k, i, arm, lean, face)
        if P == "calm": line((.10, .02, 1.72), .86, 0, "wave")
        elif P == "order": line((-.05, .05, 2.45), .86, 0, "come", top_=(0, 1.95, 1.55), face=0.)
        elif P == "split":
            for i, (x, y, z, k) in enumerate(((0, .10, 2.05, .86), (-1.02, .42, 1.75, .80), (1.06, .36, 1.70, .82), (-1.85, .95, 1.05, .74), (1.90, .88, 1.00, .76), (-1.15, 1.70, .75, .66), (1.20, 1.78, .70, .66))): line((x, y, z), k, i, "wave", top_=(x * .80, y + 1.15 * k + .75, z - .55), face=-x * 8)
        else:
            tp = V(.35, 1.15, 1.35); self.tube("stalk", curve([root, root * .5 + tp * .5 + V(0, .35, 0), tp, V(.70, .45, 1.75), V(.72, .10, 1.95)], 14), np.interp(np.linspace(0, 1, 14), [0, .5, 1], [.05, .026, .011]), 5, "lure"); self.puppet((.62, .10, 2.75), .86, 0, "wave", flat=True)
    def puppet(self, foot, k, i, arm, lean=0., face=0., flat=False):
        """Un domatore grande come il tuo. Al posto della faccia, luce."""
        B = rot(-84, 12, 0) if flat else rot(0, face, 3); T = lambda x, y, z: V(*foot) + B @ (V(x, y, z) * k); r = lambda *a: np.array(a) * k; c, s_ = "c%d" % i, "s%d" % i; f = (B @ V(1, 0, 0), B @ V(0, 0, 1))
        for s in (-1, 1): self.tube("leg", [T(s * .06, .42, 0), T(s * .065, .22, .01), T(s * .06, .04, 0)], r(.055, .045, .038), 6, "boots"); self.tube("boot", [T(s * .06, .05, -.02), T(s * .06, .015, .03), T(s * .065, .0, .09)], r(.040, .042, .025), 6, "boots")
        self.tube("coat", [T(0, .20, 0), T(0, .36, 0), T(0, .52, 0), T(0, .68, 0), T(0, .78, 0), T(0, .83, 0)], r(.185, .150, .115, .135, .125, .05), 10, c, flat=.72, frame=f, bump=.05); self.tube("belt", [T(np.sin(a) * .125, .50, np.cos(a) * .092) for a in np.linspace(0, 6.283, 11)], .014 * k, 4, "boots", flat=1.5)
        self.tube("scarf", [T(np.sin(a) * .085, .835 + .012 * np.sin(a * 2), np.cos(a) * .075) for a in np.linspace(0, 6.283, 11)], .036 * k, 6, s_); self.both("scarf", [[T(.02, .82, -.08), T(.10, .82, -.07)], [T(.09, .66, -.17), T(.18, .67, -.15)], [T(.15, .46, -.21), T(.25, .49, -.19)]], s_)
        self.ball("skin", T(0, .955, .0), .098 * k, "face", 11, 9, squash=(.86, 1.10, .90), R=B); self.tube("hair", [T(0, 1.075, -.01), T(0, 1.05, -.012), T(0, .99, -.026), T(0, .88, -.035)], r(.03, .100, .112, .092), 9, "hair", frame=f, flat=.95, bump=.10)
        P2 = dict(wave=((.20, .74, .05), (.24, .98, .10), (.05, 1, .1)), come=((.17, .66, .12), (.10, .72, .34), (-.05, .25, 1)))[arm]; self.tube("sleeve", [T(.115, .755, 0), T(*P2[0]), T(*P2[1])], r(.052, .046, .034), 6, c); self.hand(T(*P2[1]), B @ V(*P2[2]), B @ V(0, .3, -1) if arm == "wave" else B @ V(0, 1, 0), .46 * k, (0, -2, -4) if arm == "wave" else (0, 6, 10), thumb=1, paint="glowhand", nails="glowhand", spread=1.3)
        self.tube("sleeve", [T(-.115, .755, 0), T(-.17, .60, .0), T(-.155, .44, .04)], r(.052, .046, .034), 6, c); self.hand(T(-.155, .44, .04), B @ V(0, -1, .1), B @ V(-1, 0, 0), .42 * k, (4, 8, 12), thumb=-1, paint="glowhand", nails="glowhand")
if __name__ == "__main__": run(Esca, "esca")
