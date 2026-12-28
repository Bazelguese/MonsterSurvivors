"""LA CARCASSA: davanti e' viva e sorride, dietro l'hanno gia' mangiata."""
from kit import *
Z = [1.52, 1.47, 1.34, 1.12, .84, .50, .15, -.20]
class Carcassa(Draft):
    ATLAS = 2000; DENSITY = 125.0; REACH = 2.9
    BASE = dict(jaw=3, R=(4, 0, 3), lift=(0, 1.42, 0), bend=.16, rise=.085, hand="calm", fin=0.)
    POSES = dict(calm={}, order=dict(jaw=13, R=(-9, 6, -5), lift=(0, 1.62, .1), hand="point", bend=.22), split=dict(jaw=50, R=(-14, 0, 0), lift=(0, 1.72, .1), bend=.02, rise=.02, fin=-.25, hand="open"),
                 down=dict(jaw=24, R=(5, 0, 27), lift=(0, .36, 0), bend=.12, rise=-.02, hand="limp", fin=.1))
    w = staticmethod(lambda z: lerp(z, Z[::-1], [.60, .635, .62, .545, .45, .34, .20, .05]))
    top = staticmethod(lambda z: lerp(z, Z[::-1], [.60, .63, .61, .55, .48, .37, .22, .05]))
    low = staticmethod(lambda z: lerp(z, Z[::-1], [.50, .44, .36, .30, .25, .19, .11, .03]))
    ym = staticmethod(lambda z: .02 - .085 * np.sin(np.clip((1.5 - z) / 1.35, 0, 1) * np.pi * .9) + .42 * smooth(1.0, .12, z))
    def after(self, q):
        o = self.o; z = min(q[2] + .3, 0); q = q + V(o["bend"] * z * z, o["rise"] * z * z, 0); q = rot(*o["R"]) @ q + V(*o["lift"]); return V(q[0], max(q[1], .012), q[2]) if self.pose == 'down' else q
    def materials(self):
        def hide(t):
            p = t["p"]; x = t["base"] * .92 + .16 * (noise(p * V(5, 12, 5), 41) - .5) - .02
            scar = np.abs(noise(p * V(7, 9, 7), 43) - .5) < .012; col = ramp(PAL["hide"], x, t["r"], t["c"])
            col = np.where(scar[:, None], ramp(PAL["bone"], t["base"] * .7, t["r"], t["c"]), col)
            spot = noise(p * 26, 47) > .80; return np.where(spot[:, None], col * 1.35 + 8, col)
        def belly(t):
            g = np.abs(((t["u"] * 26) % 1) - .5); x = t["base"] + .06 - .5 * (g < .12)
            return ramp(PAL["hide"], x, t["r"], t["c"]) * V(1.08, 1.0, .96)
        def fat(t): return ramp(hexes("2a1010 5c2a20 94604a c39a78 dcc3a0"), t["base"] + .10 - .3 * (t["mid"] > .66), t["r"], t["c"])
        def ribs(t):
            col = ramp(PAL["bone"], t["base"] * .92 - .02 - .2 * (np.abs(noise(t["p"] * V(40, 14, 40), 5) - .5) < .03), t["r"], t["c"]); m = (noise(t["p"] * 9, 19) - .25 * t["v"]) > .46
            return np.where(m[:, None], flesh(t) * .85, col)
        def head(t):
            col = hide(t); u, v = t["u"], t["v"]; q = np.stack([u * 9, v * 9, u * 0], 1); r = noise(q, 61) + .30 * (noise(q * 3.1, 62) - .5) + .34 * smooth(.35, 1., v) - .30 * smooth(.30, .05, np.minimum(u, 1 - u)) - .25 * smooth(.35, .1, v)
            col = np.where((r > .635)[:, None], ramp(hexes("2a1010 5c2a20 94604a c39a78"), t["base"], t["r"], t["c"]), col); col = np.where((r > .655)[:, None], flesh(t), col)
            return np.where((r > .86)[:, None], plain("bone", .0)(t), col)
        return dict(head=head, hide=hide, belly=belly, fat=fat, ribs=ribs, gum=lambda t: ramp(PAL["flesh"], t["base"] * .75 + .05, t["r"], t["c"]), callus=plain("bone", -.12), pal=lambda t: ramp(PAL["flesh"], t["base"] * .72 + .16 * np.abs(np.sin(t["v"] * 42)) - .05, t["r"], t["c"]), wood=plain("leather", -.12))
    def jawed(self, q):
        h = V(0, .10, .10); return h + axis_rot((1, 0, 0), self.o["jaw"]) @ (V(*q) - h)
    def build(self):
        o = self.o; w, top, low, ym = self.w, self.top, self.low, self.ym; zs = [1.52, 1.49, 1.42, 1.30, 1.12, .92, .72, .52, .30, .08, -.15, -.38]
        # --- mascella: dal labbro sinistro, sopra la testa, al labbro destro
        g = []
        for z in zs:
            row = []
            for a in np.linspace(0, np.pi, 15):
                c, s = np.cos(a), np.sin(a); x = w(z) * np.sign(c) * abs(c) ** .72; y = ym(z) + top(z) * s ** .80
                y += .05 * np.exp(-((abs(x) - .50) / .10) ** 2 - ((z - .62) / .20) ** 2) * s; x *= 1 + .07 * np.exp(-((z - .60) / .16) ** 2 - ((s - .35) / .25) ** 2)
                row.append(V(x, y, z + .05 * s * (z > 1.2)))
            g.append(row)
        self.m.sheet("upper", g, ONE, paint="head", settled=True)
        # --- mandibola
        g2 = []
        for z in zs[:-1] + [-.38]:
            g2.append([self.jawed((w(z) * .965 * np.sign(np.cos(a)) * abs(np.cos(a)) ** .66, ym(z) - .012 - low(z) * np.sin(a) ** .85, z - .03)) if z > .05 else V(w(z) * np.sign(np.cos(a)) * abs(np.cos(a)) ** .72, ym(z) - low(z) * np.sin(a) ** .85, z) for a in np.linspace(0, np.pi, 13)])
        self.m.sheet("lower", g2, ONE, paint="belly", settled=True, flip=True)
        # --- bocca: palato e pavimento, aperta in fondo
        self.m.sheet("palate", [[V(w(z) * .95 * k, ym(z) + .02 + .16 * (1 - k * k) * smooth(1.5, 1.0, z) + .12 * smooth(.2, -.4, z) * (1 - k * k), z) for k in np.linspace(-1, 1, 7)] for z in zs], ONE, paint="pal", settled=True)
        self.m.sheet("floor", [[self.jawed((w(z) * .93 * k, ym(z) - .03 - .12 * (1 - k * k) * smooth(1.5, 1., z), z - .03)) for k in np.linspace(-1, 1, 7)] for z in zs[:9]], ONE, paint="pal", settled=True, flip=True)
        tz = [.35, .6, .85, 1.05, 1.22, 1.32]; out = .55 if self.pose == "down" else 0.0; dr = V(.22, -.10, .10) if out else V(0, 0, 0)
        self.tube("tongue", [self.jawed((dr[0] * max(i - 3, 0) * .5, ym(z) + (-.04 if i < 5 else -.03) - out * .22 * max(i - 3, 0), z + out * .28 * max(i - 3, 0))) for i, z in enumerate(tz)], [.20, .23, .22, .19, .14, .05], 9, "tongue" if False else "gum", flat=.42, frame=(V(1, 0, 0), V(0, 1, 0)), bump=.05)
        # --- il sorriso: denti da persona tutto intorno
        path = [V(w(z), ym(z), z) for z in np.linspace(.26, 1.50, 60)]; path = path + [V(-p[0], p[1], p[2]) for p in path[::-1]]; path = np.array(path)
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]); n = 34; rng = np.random.default_rng(5)
        for i in range(n):
            s = (i + .5) / n * d[-1]; at = lambda q: V(*[np.interp(q, d, path[:, k]) for k in range(3)])
            c, side = at(s), unit(at(s + .02) - at(s - .02)); inn = unit(V(-c[0], 0, -.35 * (c[2] - .2))); far = abs(s / d[-1] - .5) * 2; tw = d[-1] / n * .92; h = lerp(far, [0, .5, 1], [.175, .140, .075]) * rng.uniform(.86, 1.08)
            if rng.random() > .07: self.tooth(c + inn * .035 + V(0, .015, 0), (rng.normal(0, .05), -1, 0), side, tw, h)
            c2 = self.jawed(c + inn * .055 + V(0, -.02, -.03)); J = axis_rot((1, 0, 0), o["jaw"])
            if rng.random() > .05: self.tooth(c2, J @ V(rng.normal(0, .05), 1, 0), J @ side, tw * .95, h * .92)
        lip = lambda f, r, p: self.tube("lip", [f(q) for q in path[::4]] + [f(path[-1])], r, 6, p)
        lip(lambda q: q * V(1.0, 1, 1) + V(0, .028, 0), .036, "hide"); lip(lambda q: self.jawed(q * V(.97, 1, 1) + V(0, -.036, -.03)), .034, "belly")
        lip(lambda q: q * V(.955, 1, .985) + V(0, .020, 0), .034, "gum"); lip(lambda q: self.jawed(q * V(.925, 1, .985) + V(0, -.036, -.03)), .034, "gum")
        # --- occhi piccoli, sopra gli angoli del sorriso
        for s in (-1, 1):
            c = V(s * .565, ym(.70) + .175, .70); way = V(s * .60, .02, .80)
            for k, (r, d) in enumerate(((.105, .012), (.088, .030))): self.tube("fold", [c + axis_rot(way, 0) @ (np.cross(unit(way), V(0, 1, 0)) * np.cos(q) * r + V(0, 1, 0) * np.sin(q) * r * .72) + unit(way) * d for q in np.linspace(-.5, np.pi + .5, 9)], [.012, .022, .028, .030, .032, .030, .028, .022, .012], 5, "hide")
            self.eye(c + unit(way) * .012, way, .042, .62, .30 * s, socket=1.55)
        for k in range(16):     # callosita'
            z = rng.uniform(.3, 1.35); a = rng.uniform(.9, 2.24); c = V(w(z) * np.cos(a), ym(z) + top(z) * np.sin(a) ** .8, z); nn = unit(V(np.cos(a), np.sin(a), .1)); r = rng.uniform(.018, .042)
            self.tube("callus", [c - nn * .02, c + nn * r * .7, c + nn * r * .9], [r * 1.25, r * .8, r * .3], 6, "callus", bump=.15, seed=k)
        # --- dove finisce la pelle
        def shell(z, k, a): return V(w(max(z, -.2)) * lerp(z, [-1.2, -.3], [.86, 1.]) * k * np.sign(np.cos(a)) * abs(np.cos(a)) ** .80, .20 + (top(-.2) * .97 * k if np.sin(a) > 0 else low(-.2) * 1.25 * k) * np.sign(np.sin(a)) * abs(np.sin(a)) ** .85 - .02, z)
        an = 2 * np.pi * np.arange(22) / 22
        for name, paint, k, z0, z1, rag, sd in (("skin2", "hide", 1.0, -.30, -.62, .34, 1), ("fat", "fat", .945, -.5, -.76, .34, 2), ("meat", "flesh", .885, -.55, -.95, .42, 3)):
            r = np.random.default_rng(sd).random(22) * rag; r[::2] *= .35
            rows = [[shell(z0 + (z1 - .0 - r[j] - z0) * f, k * (1 - .03 * f), a) for j, a in enumerate(an)] for f in (0, .35, .7, 1)]
            self.m.sheet(name, rows, ONE, closed=True, paint=paint, settled=True, flip=False)
            self.m.sheet(name, rows, ONE, closed=True, paint="flesh", settled=True, flip=True, density=.6)
        self.m.sheet("gullet", [[shell(z, .84, a) for a in an] for z in (-.05, -.45, -.8)], ONE, closed=True, paint="pal", settled=True, flip=True)
        for k in range(12):     # brandelli
            a = rng.uniform(0, 6.28); c = shell(-.72 - .2 * rng.random(), .95, a); L = rng.uniform(.15, .5)
            self.both("shred", [[c + V(-.04, 0, 0), c + V(.04, 0, .02)], [c + V(-.03, -L * .5, -.05), c + V(.04, -L * .5, -.04)], [c + V(0, -L, -.04), c + V(.012, -L, -.04)]], "flesh" if k % 3 else "hide", "flesh")
        # --- spina, coste, coda
        sp = lambda z: V(0, lerp(z, [-2.9, -2.2, -1.2, -.4], [.36, .44, .62, .68]), z); zz = np.linspace(-.35, -2.75, 33)
        self.tube("spine", [sp(z) for z in zz], [(.075 + .035 * (i % 2)) * lerp(i, [0, 32], [1.1, .42]) for i in range(33)], 7, "ribs")
        for i, z in enumerate(np.linspace(-.50, -2.45, 18)):
            h = lerp(z, [-2.5, -1.6, -.7, -.5], [.08, .26, .40, .30]); c = sp(z); self.tube("proc", [c, c + V(0, h * .6, -.06), c + V(0, h, -.13)], [.030, .024, .004], 5, "ribs", flat=.45, frame=(V(0, 0, 1), V(1, 0, 0)))
        for i, z in enumerate(np.linspace(-.66, -1.92, 10)):
            W = lerp(i, [0, 3, 9], [.52, .52, .20]); H = lerp(i, [0, 3, 9], [1.02, 1.0, .36]); c = sp(z)
            for s in (-1, 1):
                if i == 6 and s > 0: ks = np.linspace(0, .45, 6)
                else: ks = np.linspace(0, 1, 9)
                self.tube("rib", [c + V(s * W * np.sin(k * 2.55) ** .75, .06 * np.sin(k * 6) - H * k ** 1.25, -.10 * np.sin(k * 3.1)) for k in ks], np.interp(ks, [0, .3, 1], [.036, .040, .014]), 6, "ribs", flat=.6)
        for s in (-1, 1):       # la pinna della coda, bucata
            pts = lambda u, v: sp(-2.72) + V(s * (.05 + .92 * u), .06 * np.sin(u * 3) - .04, .12 - .50 * u ** 1.5 - (.42 - .30 * u) * v)
            g = [[pts(u, v) for v in np.linspace(0, 1, 5)] for u in np.linspace(0, 1, 7)]; r = np.random.default_rng(9 + s)
            for u in range(1, 7): g[u][-1] = g[u][-1] * .55 + g[u][-2] * .45 if r.random() > .5 else g[u][-1]
            self.both("fluke", g, "hide", "hide"); self.tube("flbone", [pts(u, .06) for u in np.linspace(0, .96, 6)], [.05, .045, .036, .028, .018, .006], 6, "ribs")
        self.fins(); self.harpoons(sp)
        self.bleed((0, .55, -.75), .62, 2.2, 1.1); self.bleed((.45, .1, -.70), .35, 3, 1.1); self.bleed((-.45, .1, -.75), .35, 3, 1.1); self.bleed((.16, .0, 1.36), .13, 2.0, .7)
        for s in (-1, 1): self.bleed((s * .60, .16, .33), .13, 3, .9)
    def fins(self):
        o = self.o; s = 1; a = V(.50, -.02, .10); f = o["fin"]
        tip = {"calm": V(1.50, -.62, .62), "order": V(1.45, -.35, .30), "split": V(1.62, .06, .45), "down": V(1.40, -.02, .70)}[self.pose]; mid = (a + tip) / 2 + V(.05, .16, -.02); sp = curve([a, mid, tip], 8)
        g = [[p + V(0, 0, 0) + unit(V(-.25, .1, -1)) * wd * (k - .35) + V(0, .05 * np.sin(k * 3.1), 0) for k in np.linspace(0, 1, 5)] for p, wd in zip(sp, [.36, .44, .46, .44, .40, .32, .20, .05])]
        self.both("fin", g, "hide", "belly"); self.tube("finedge", [r[0] for r in g], [.10, .085, .07, .055, .045, .035, .025, .01], 7, "hide")
        # l'altra e' solo ossa: ed e' una mano (le pinne delle balene lo sono davvero)
        E = dict(calm=((-.96, .02, .36), (-1.30, -.40, .72), (-.18, -.50, .9), (10, -8, -12)), order=((-.98, .22, .60), (-1.10, .34, 1.22), (.10, -.10, 1), (4, -6, -8)), split=((-1.02, .24, .30), (-1.50, .42, .74), (-.5, .15, .9), (-4, -14, -20)), down=((-.80, .52, .34), (-1.10, .34, .86), (-.45, -.42, .8), (14, -18, -30)))[self.pose]
        sh, el, wr = V(-.48, .02, .08), V(*E[0]), V(*E[1])
        self.tube("hum", curve([sh, (sh + el) / 2, el], 6), [.10, .066, .056, .058, .072, .080], 7, "ribs"); n = unit(np.cross(el - wr, V(0, 1, 0))) * .034
        for k in (-1, 1): self.tube("rad", curve([el + n * k, (el + wr) / 2 + n * k * 2.1, wr + n * k], 6), [.046, .034, .029, .029, .034, .040], 6, "ribs")
        self.hand(wr, E[2], (0, 1, .1), 2.5, E[3], paint="ribs", nails="ribs", thumb=-1, spread=1.25, long=1.15)
        self.tube("sleeve", [sh + V(.10, 0, 0), sh, sh * .72 + el * .28, sh * .55 + el * .45], [.16, .145, .115, .085], 9, "flesh", bump=.20, seed=4); self.bleed(sh, .30, 3, 1.1)
    def harpoons(self, sp):
        w, top, ym = self.w, self.top, self.ym
        for z, a, d, L in ((.35, 1.15, (.55, 1., -.35), .75), (.02, 1.95, (-.5, 1., -.75), 1.0), (-.28, 1.45, (.1, 1., -1.1), .62)):
            c = V(w(z) * np.cos(a), ym(z) + top(z) * np.sin(a) ** .8, z); u = unit(V(*d)); self.tube("shaft", [c - u * .1, c + u * L * .5, c + u * L], [.022, .020, .021], 6, "iron"); e = c + u * L * .34
            self.tube("cuff", [c + u * L * .30, c + u * L * .38], .034, 6, "iron"); s = 1 if u[0] > 0 else -1
            self.tube("hole", [c - u * .03, c + u * .025], [.075, .045], 8, "flesh", bump=.2); self.bleed(c, .13, 3.2, 1.1)
            self.chain(curve([e, e + V(s * .20, -.30, .05), e + V(s * .30, -.85, .0), e + V(s * .36, -1.35, -.12)], 12), .042)
if __name__ == "__main__": run(Carcassa, "carcassa")
