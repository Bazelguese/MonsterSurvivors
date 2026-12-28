"""LA RUOTA: nessuno la guardava piu', e il pubblico se l'e' fatto crescere addosso."""
from third import *
class Ruota(Draft):
    ATLAS = 2400; DENSITY = 115.; REACH = 2.7; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def plume(core, back=False, white=False):
            def f(t):
                u, v = (t["u"] - .5) * 2, t["v"]; e = np.sqrt((u / .92) ** 2 + ((v - .44) / .47) ** 2); barb = np.abs(np.sin((np.abs(u) * .9 + v * 2.2) * 34)); b = t["base"] * .85 + .20 * (barb - .5)
                if white: c = ramp(PAL["linen"], b * .9 + .22 - .25 * (np.abs(u) < .05), t["r"], t["c"]); return np.where((e > .88)[:, None], c * .62, c)
                if back: return ramp(hexes("0b0a0e 1f1c22 3b353a 5e544f 8a7b6a b3a285"), b * .95 - .06 + .3 * (np.abs(u) < .05), t["r"], t["c"])
                fringe, gold, teal, ink = ramp(PAL["petrol"], b * .95 + .02, t["r"], t["c"]), ramp(PAL["bronze"], b + .24, t["r"], t["c"]), ramp(PAL["petrol"], b * .7 + .48, t["r"], t["c"]), V(6, 5, 14)
                c = np.where((e < .80)[:, None], gold, fringe); c = np.where((e < .66)[:, None], teal, c); c = np.where((e < .47)[:, None], ink, c); return c
            return f
        def disc(front):
            def f(t):
                a = np.arctan2(t["p"][:, 0], t["p"][:, 1] - self.hub[1]); s = np.abs(np.sin(a * 70 + 2 * noise(t["p"] * 5, 3))); r = np.hypot(t["p"][:, 0], t["p"][:, 1] - self.hub[1]); return ramp(PAL["petrol"] if front else hexes("0b0a0e 1b181e 322d32 51494a 786c62"), t["base"] * .55 + .30 * (s - .5) - .02 + .10 * np.sin(r * 14), t["r"], t["c"])
            return f
        def blind(t):
            c = ramp(PAL["porcelain"], t["base"] * .75 + .22, t["r"], t["c"]); k = np.abs(noise(t["p"] * 16, 21) - .5) < .012; return np.where(k[:, None], c * .5, c)
        def lid(t):
            u, v = (t["u"] - .5) * 2, t["v"]; e = np.sqrt((u / .92) ** 2 + ((v - .44) / .47) ** 2); c = plume(0)(t); l = ramp(PAL["petrol"], t["base"] * .5 + .20, t["r"], t["c"]); c = np.where((e < .47)[:, None], l, c); m = (np.abs((v - .47) - .10 * (1 - (u / .42) ** 2)) < .018) & (np.abs(u) < .42); return np.where(m[:, None], V(5, 4, 8), c)
        return dict(plume=plume(0), plumeback=plume(0, True), plumewhite=plume(0, False, True), lid=lid, disc=disc(True), discback=disc(False), quill=lambda t: ramp(PAL["bronze"], t["base"] + .06, t["r"], t["c"]), body=lambda t: ramp(PAL["ink"], t["base"] * .85 + .30 * (noise(t["p"] * V(40, 14, 40), 6) - .5) + .02, t["r"], t["c"]), blind=blind, shin=plain("grey", -.05), slit=lambda t: np.tile(V(12, 2, 4), (len(t["v"]), 1)))
    def feather(self, base, tip, way, w=.17, h=.25, kind="plume", eye=True, bend=(0, 0, 0), stem=.012, er=.062, squint=.72):
        """Asta da base a tip, foglia ovale in punta che guarda way."""
        b, e = V(*base), V(*tip); self.tube("quill", curve([b, (b + e) / 2 + V(*bend), e], 7), np.linspace(stem * 1.6, stem * .7, 7), 4, "quill"); up = unit(e - ((b + e) / 2 + V(*bend))); n = unit(V(*way) - up * (V(*way) @ up)); s = np.cross(up, n); g = []
        for v in np.linspace(1, -1, 9): y = v * h; hw = w * np.sqrt(max(1 - abs(v) ** 2.4, 0)) + .012; g.append([e + up * y + s * x * hw - n * (.03 * x * x + .04 * v * v) for x in np.linspace(-1, 1, 7)])
        g = [r[::-1] for r in g] if False else g; self.m.sheet("leaf", g, ONE, paint=kind, settled=True, density=1.25); self.m.sheet("leafb", g, ONE, paint="plumeback", settled=True, flip=True)
        if eye: q = e + up * h * .12 + n * .012; self.eye(q, n, er, squint, 0, up=up); self.tube("slit", [q + n * er * .30, q + n * er * .52], [er * .22, er * .06], 6, "slit", frame=(s, up * squint * 3.4))
    def bird(self, c, R=np.eye(3), k=1.0, neck=None, wings=True, mask=True, legs=True):
        Q = lambda x, y, z: V(*c) + R @ (V(x, y, z) * k); self.tube("bodyx", curve([Q(0, .05, -.47), Q(0, .05, -.45), Q(0, .02, -.25), Q(0, -.05, .05), Q(0, .10, .30), Q(0, .34, .38)], 10), np.interp(np.linspace(0, 1, 10), [0, .1, .3, .55, .8, 1], [.004, .12, .27, .31, .22, .13]) * k, 11, "body", flat=1.1)
        nk = neck or [(0, .28, .36), (0, .62, .46), (0, .95, .36), (0, 1.20, .40)]; self.tube("neckx", curve([Q(*p) for p in nk], 12), np.linspace(.135, .070, 12) * k, 9, "body"); h = Q(*nk[-1]); d = R if len(nk[-1]) == 3 else R
        if mask:   # testa di porcellana, senza occhi
            H = lambda x, y, z: h + self.look @ (V(x, y, z) * k); self.tube("headx", [H(0, .03, -.11), H(0, .05, -.03), H(0, .045, .06), H(0, .005, .15), H(0, -.045, .26), H(0, -.10, .345)], np.array([.03, .102, .098, .060, .030, .003]) * k, 10, "blind", frame=(self.look @ V(1, 0, 0), self.look @ V(0, 1, 0)))
            for i in range(7): a = (i - 3) * 15; t = H(np.sin(np.radians(a)) * .30, .10 + np.cos(np.radians(a)) * .30, -.10); self.tube("crest", [H(0, .10, -.05), t], .006 * k, 3, "quill"); self.ball("pip", t, .024 * k, "blind", 6, 4)
        if wings:
            for s in (-1, 1):
                top = [Q(s * (.20 + .10 * j / 9), .26 - .02 * j, .34 - .85 * j / 9) for j in range(10)]; low = [Q(s * (.62 + .10 * np.sin(j)), -.86 * 1.02, .62 - 1.35 * j / 9) for j in range(10)]; self.cloth("wing", top, low, 9, .22, 4 + s, "body", fold=.05, bulge=.12, center=(c[0], c[2]))
        if legs:
            for s in (-1, 1): self.tube("shin", [Q(s * .12, -.22, .0), Q(s * .14, -.50, -.08), Q(s * .15, -.86, .04)], np.array([.055, .030, .024]) * k, 6, "shin"); [self.tube("toe", [Q(s * .15, -.86, .04), Q(s * .15 + np.sin(a) * .12, -.86, .04 + np.cos(a) * .14), Q(s * .15 + np.sin(a) * .2, -.88, .04 + np.cos(a) * .24)], np.array([.022, .018, .003]) * k, 5, "shin") for a in (-.6, 0, .6, 3.1)]
    ROWS = ((2.36, 19, 1.12), (1.93, 20, 1.02), (1.51, 17, .94), (1.10, 13, .86), (.74, 9, .76))
    def fan(self, H, half, tilt=0., shut=0.):
        rng = np.random.default_rng(6); T = rot(tilt, 0, 0); at = lambda a, r, z=0.: H + T @ V(np.sin(a) * r, np.cos(a) * r, z - .10 * r * r * .35)
        n = 60; g = [[at(a, r * (1 + (.03 * np.sin(j * 2.2) if i == 0 else 0)), -.16) for j, a in enumerate(np.linspace(-half, half, n))] for i, r in enumerate((2.42, 1.9, 1.3, .7, .12))]; self.m.sheet("disc", g, ONE, paint="disc", settled=True); self.m.sheet("discb", g, ONE, paint="discback", settled=True, flip=True)
        for i, (r, m, k) in enumerate(self.ROWS):
            for j in range(m):
                a = (j / (m - 1) - .5) * 2 * (half - .06 - .03 * i); rr = r * (1 + .02 * np.sin(j * 3.1 + i)); z = .05 * (i + 1) - .1; closed = rng.random() < shut; self.feather(at(a, .10, z - .05), at(a, rr, z), T @ V(0, .05, 1), .185 * k, .265 * k, "lid" if closed else "plume", not closed, er=.066 * k)
    def build(self):
        P = self.pose; self.hub = V(0, 1.18, -.42); self.look = rot(4, -14, -8)
        if P == "calm": self.fan(self.hub, np.radians(112), 0, .10); self.bird((0, .90, .12))
        if P == "order":
            self.fan(self.hub, np.radians(112), 9, .55); self.look = rot(16, -20, 0); self.bird((0, .90, .12), neck=[(0, .28, .36), (0, .50, .60), (0, .72, .70), (0, .90, .86)])
            for i in range(7): x = -1.75 + .34 * i; e = V(x * 1.05 - .35, 1.05 + .55 * np.sin(i * 1.3 + .6) + .1 * i, 2.75 - .10 * i); b = V(x * .5, 3.1, .1); self.tube("quill", curve([self.hub, b, V(x * .9, 3.35, 1.3), e + V(0, .5, -.25)], 16), np.linspace(.03, .016, 16), 5, "quill"); self.feather(e + V(0, .5, -.25), e, (0, .15, 1), .27, .38, "plume", True, er=.10)
        if P == "split":   # la ruota si chiude in un occhio solo: il bianco e' il rovescio delle penne, la pupilla e' lei
            C = V(0, 2.12, -.30); self.hub = C; W, Hh = 2.75, 1.62; edge = lambda a: 1 / (abs(np.sin(a) / W) ** 1.55 + abs(np.cos(a) / Hh) ** 1.55) ** (1 / 1.55); at = lambda a, r, z: C + V(np.sin(a) * r, np.cos(a) * r, z - .06 * r * r)
            n = 90; A = np.linspace(-np.pi, np.pi, n); g = [[at(a, edge(a) * f, -.20) for a in A] for f in (1.0, .7, .4, .05)]; self.m.sheet("disc", g, ONE, paint="disc", settled=True); self.m.sheet("discb", g, ONE, paint="discback", settled=True, flip=True)
            for j in range(58): a = 2 * np.pi * j / 58; r = edge(a); self.feather(at(a, r * .6, -.14), at(a, r * 1.05 + .05 * (j % 2), -.12), (0, 0, 1), .105, .34, "plume", False)
            for f, m, z in ((.90, 40, -.04), (.72, 32, .02), (.55, 24, .06)):
                for j in range(m):
                    a = 2 * np.pi * (j + .5 * (f == .72)) / m; r = edge(a) * f
                    if r > 1.12: self.feather(at(a, .8, z - .04), at(a, r, z), (0, 0, 1), .20, .30, "plumewhite", False)
            for r, m, k, z in ((1.13, 26, .84, .12), (.84, 19, .82, .16), (.56, 12, .80, .20)):
                for j in range(m): a = 2 * np.pi * (j + .5 * (m == 19)) / m; self.feather(at(a, .2, z - .04), at(a, r, z), (0, 0, 1), .165 * k, .20 * k, "plume", True, er=.088 * k, squint=.95)
            self.lathe("disc", C + V(0, 0, .02), [(.42, 0), (.40, .02), (.001, .03)], 24, "body", rot(90, 0, 0))
            self.tube("pupil", curve([C + V(0, -1.22, .34), C + V(0, -.7, .42), C + V(0, 0, .46), C + V(0, .7, .42), C + V(0, 1.22, .34)], 14), .30 * np.sin(np.linspace(.04, np.pi - .04, 14)) ** .75 + .004, 11, "body", flat=.7)
            for s in (-1, 1): self.tube("shin", [C + V(s * .07, -1.05, .36), C + V(s * .10, -1.6, .30), V(s * .12, .05, .1)], [.045, .032, .026], 6, "shin"); [self.tube("toe", [V(s * .12, .05, .1), V(s * .12 + np.sin(a) * .13, .06, .1 + np.cos(a) * .15), V(s * .12 + np.sin(a) * .22, .02, .1 + np.cos(a) * .26)], [.026, .02, .003], 5, "shin") for a in (-.6, 0, .6, 3.1)]
        if P == "down":   # la ruota le cade addosso, di lato, e gli occhi si chiudono
            rng = np.random.default_rng(6); self.look = rot(30, -30, 24); H = V(.35, .42, -.55); T = rot(-58, 0, 0); at = lambda a, r, z=0.: H + rot(0, 0, -34) @ T @ V(np.sin(a) * r, np.cos(a) * r, z + .16 * r * r * .5)
            for i, (r, m, k) in enumerate(((2.75, 19, 1.2), (2.25, 18, 1.1), (1.75, 16, 1.02), (1.28, 12, .95), (.85, 8, .85))):
                for j in range(m):
                    a = (j / (m - 1) - .5) * 2 * np.radians(108 - 3 * i) + rng.normal(0, .05); e = at(a, r * (1 + rng.normal(0, .03)), .05 * i); e[1] = max(e[1], .07 + .05 * i); closed = rng.random() < .62; self.feather(at(a, .1, .0), e, unit(V(-.10, .75, .85)), .20 * k, .28 * k, "lid" if closed else "plume", not closed, (0, .10, 0), er=.072 * k)
            self.bird((.0, .42, .25), rot(0, -28, 0) @ rot(8, 0, 10), 1.05, [(0, .22, .36), (0, .30, .66), (0, .10, .98), (0, -.20, 1.25)], False, True, False)
            for s in (-1, 1): top = [V(s * .16, .62 - .02 * j, .62 - .11 * j) for j in range(9)]; low = [V(s * (1.05 + .1 * np.sin(j)), .04, 1.15 - .19 * j) for j in range(9)]; self.cloth("wing", top, low, 8, .2, 4 + s, "body", fold=.04, bulge=.12)
if __name__ == "__main__": run(Ruota, "ruota")
