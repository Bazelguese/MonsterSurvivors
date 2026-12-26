"""IL CORONATO: le corna non hanno smesso di crescere. Gli sono rientrate in faccia."""
from kit import *
class Coronato(Draft):
    ATLAS = 1900; DENSITY = 130.0; REACH = 2.3
    BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    # la spirale, vista di lato: (x in fuori, y, z) attorno alla testa
    PATH = [(.155, .20, -.06), (.30, .56, -.14), (.44, .86, -.34), (.66, .84, -.82), (.84, .42, -1.10), (.96, -.12, -.92), (1.00, -.44, -.40), (.98, -.46, .18), (.92, -.14, .58), (.84, .28, .60), (.76, .52, .30), (.68, .48, -.06), (.62, .20, -.22), (.58, -.10, -.08), (.52, -.22, .20), (.44, -.16, .38), (.30, -.04, .36), (.098, .065, .185)]
    def materials(self):
        def horn(t):
            v = t["v"]; w = v * 46 + .55 * (noise(t["p"] * 7, 13) - .5); ring = np.abs((w % 1) - .5) * 2; streak = noise(np.stack([t["u"] * 46, v * 9, v * 0], 1), 14); x = t["base"] * .80 - .02 - .24 * smooth(.35, .0, ring) + .30 * (streak - .5) - .22 * smooth(.45, .75, t["big"]); col = ramp(PAL["horn"], x, t["r"], t["c"]); grime = (smooth(.62, .80, noise(t["p"] * 5, 15)) * .5)[:, None]; col = col * (1 - grime) + grime * V(40, 34, 30) * (.4 + t["base"][:, None]); dark = smooth(.70, 1.0, v)[:, None]; return col * (1 - .55 * dark)
        def weep(t, q, col):
            x, y, z = q.T; swell = (np.exp(-((np.abs(x) - .040) / .022) ** 2 - ((y + .004) / .018) ** 2) * .55)[:, None]; col = col * (1 - swell) + swell * V(122, 52, 60) * (.3 + t["base"][:, None])
            for s in (-1, 1): k = (np.abs(x - s * (.037 + .005 * np.sin(y * 130 + s))) < .005) & (y < .016) & (y > -.13) & (z > 0); col = np.where(k[:, None], V(84, 12, 10), col)
            return col
        return dict(horncore=horn, face=self.face_paint("pale", .02, weep), wool=fur(hexes("050506 0d0d0f 18181b 27272c 3a3a41 565660"), -.02, (46, 7, 46), .75), ashwool=fur(hexes("0a0a0b 1b1b1d 303034 4a4a50 6d6d73"), 0, (40, 7, 40), .7), marrow=lambda t: np.where((t["v"] < .55)[:, None], ramp(PAL["bone"], t["base"], t["r"], t["c"]), flesh(t)), strap=lambda t: ramp(PAL["leather"], t["base"] * .85, t["r"], t["c"]), arm=arm("pale", .30), hand=skin("pale", .6, .16), finger=finger("pale", .22), neck=skin("pale", .8, .12, .3))
    def way(self, s): return self.PATH if s > 0 else self.PATH[:-2] + [(.33, -.22, .34), (.128, -.095, .150)]
    def horn(self, h, R, K, s, cut=None):
        P = lambda q: h + R @ (V(q[0] * s, q[1], q[2]) * 1.0); pts = curve([P(q) for q in self.way(s)], 74); L = np.linspace(0, 1, len(pts)); rad = np.interp(L, [0, .08, .30, .60, .85, 1], [.125, .165, .162, .112, .055, .012]); rad = rad * (1 + .075 * np.cos(L * 46 * 2 * np.pi))
        # serve una linea piu' fitta delle tacche
        pts2 = curve(pts, 185); L2 = np.linspace(0, 1, 185); rad2 = np.interp(L2, [0, .08, .30, .60, .85, 1], [.125, .165, .162, .112, .055, .012]) * (1 + .085 * np.abs(np.sin(L2 * 46 * np.pi)))
        n = 185 if cut is None else int(185 * cut); self.tube("horn", pts2[:n], rad2[:n], 8, "horncore", flat=.80, density=.8)
        if cut is not None:
            e, d = pts2[n - 1], unit(pts2[n - 1] - pts2[n - 3]); r = rad2[n - 1]; self.tube("break", [e - d * .03, e + d * .05, e + d * .15], [r * .92, r * .72, .02], 7, "marrow", bump=.35, seed=4); self.bleed(e, .09, 6, 1.0)
        self.horn_pts = pts2; return pts2
    def build(self):
        P = self.pose; K = 2.75
        h = dict(calm=V(0, .60, .62), order=V(.02, .74, .66), split=V(-.04, 1.72, .56), down=V(.10, .40, .84))[P]; R = dict(calm=rot(8, 0, 9), order=rot(-4, -14, -13), split=rot(-6, 8, -10), down=rot(34, 8, 24))[P]
        self.head(h, R, K, jaw=dict(calm=14, order=26, split=44, down=20)[P], fat=1.35, gaunt=-.7, nose=1.15, hollow=1.1); self.face_teeth(n=7, h=.013)
        for s in (1,): self.bleed(self.P((s * .036, -.02, .07)), .03, 4, .5)
        # l'occhio sano; l'altro e' dove rientra il corno
        self.eye(self.P((-.036, .027, .0745)), R @ V(-.1, -.05, 1), .0135 * K, .66, .25, up=R @ V(0, 1, 0))
        for s in (-1, 1):
            cut = .47 if (P == "split" and s > 0) else None; pts = self.horn(h, R, K, s, cut)
            root = pts[0]; self.tube("rootflesh", [pts[0] - (pts[6] - pts[0]) * .2, pts[1], pts[7]], [.10, .150, .172], 10, "neck", bump=.10, seed=s + 2)
            if cut is None:
                e, d = pts[-1], unit(pts[-1] - pts[-6]); q = e - d * .035; self.tube("wound", [q - d * .035, q + d * .01, q + d * .05], [.030, .056, .045], 9, "flesh", bump=.22, seed=8); self.bleed(e + V(0, -.02, 0), .055, 5, 1.0)
            else:   # il buco lasciato dalla punta: dentro si accende l'altro occhio
                c = self.P((.036, .026, .058)); w = R @ V(.15, 0, 1); self.tube("wound", [c - w * .02, c + w * .030, c + w * .018], [.075, .070, .040], 10, "flesh", bump=.22, seed=8); self.eye(c + w * .014, w, .030, .9, 0); self.bleed(c, .07, 5, 1.1)
        for s in (-1, 1):       # collari infilati nelle corna: uno per ogni creatura
            for f, r in ((.27, .185), (.335, .180), (.52, .150), (.66, .118)):
                if P == "split" and s > 0 and f > .45: continue
                pts = curve([h + R @ V(q[0] * s, q[1], q[2]) for q in self.way(s)], 185); i = int(f * 185); t = unit(pts[i + 1] - pts[i - 1]); a = unit(np.cross(t, V(0, 1, .1))); b = np.cross(t, a); fl = lambda x: pts[i] + (a * np.cos(x) + b * np.sin(x)) * r; self.tube("collar", [fl(x) for x in np.linspace(0, 2 * np.pi, 13)], .020, 5, "strap", flat=1.6); low = min((fl(x) for x in np.linspace(0, 6.28, 13)), key=lambda q: q[1]); self.ball("bell", low + V(0, -.035, 0), .030, "gold", 7, 5)
        # il pezzo di corno caduto
        if P == "split":
            base = [V(q[0], q[1], q[2]) for q in self.PATH[8:]]; M = rot(78, 20, 0); q0 = np.mean(base, axis=0); pts = curve([M @ (q - q0) + V(1.35, .14, .95) for q in base], 90); L2 = np.linspace(.47, 1, 90); rad2 = np.interp(L2, [0, .08, .30, .60, .85, 1], [.125, .165, .162, .112, .055, .012]) * (1 + .085 * np.abs(np.sin(L2 * 46 * np.pi))); pts[:, 1] = np.maximum(pts[:, 1], rad2 * .8); self.tube("horn", pts, rad2, 8, "horncore", flat=.8, density=.8); self.ball("break", pts[0], .12, "marrow", 8, 5); self.bleed(pts[0], .1, 2, 1.0)
        # corpo: una gobba di lana che si trascina
        top = dict(calm=[(0, .62, .34), (0, .98, .02), (0, 1.16, -.46), (0, .92, -1.00), (0, .50, -1.46), (0, .20, -1.95), (0, .06, -2.40)], order=[(0, .78, .40), (0, 1.08, .06), (0, 1.22, -.42), (0, .94, -.98), (0, .50, -1.46), (0, .20, -1.95), (0, .06, -2.40)], split=[(-.02, 1.40, .36), (0, 1.32, .06), (0, 1.22, -.42), (0, .92, -.98), (0, .50, -1.46), (0, .20, -1.95), (0, .06, -2.40)], down=[(.05, .42, .52), (0, .56, .12), (0, .62, -.42), (0, .50, -.98), (0, .30, -1.46), (0, .14, -1.95), (0, .05, -2.40)])[P]
        spine = curve([V(*q) for q in top], 19); r = np.interp(np.linspace(0, 1, 19), [0, .12, .30, .48, .66, .84, 1], [.17, .33, .56, .50, .33, .16, .03]); r = np.minimum(r, spine[:, 1] * 1.02 + .02) if P == "down" else r
        self.tube("body", spine, r, 13, "wool", bump=.13, seed=3); 
        if P == "split":        # il collo che nessuno vedeva da anni
            self.tube("neck", curve([h + R @ V(0, -.16, -.10), h * .55 + V(0, 1.42, .38) * .45 + V(0, -.05, .02), V(0, 1.30, .22), V(0, 1.18, .02)], 8), [.13, .115, .12, .135, .16, .19, .22, .24], 10, "neck", bump=.07); self.bleed(V(0, 1.42, .48), .16, 3, .8)
        rng = np.random.default_rng(6)
        for k in range(150):     # ciocche di lana
            i = int(rng.uniform(1.2, 15)); a = rng.uniform(-2.5, 2.5); t = unit(spine[i + 1] - spine[i]); up = unit(V(0, 1, 0) - t * t[1]); sd = np.cross(t, up); d = up * np.cos(a) + sd * np.sin(a); c = spine[i] + (spine[i + 1] - spine[i]) * rng.random() + d * r[i] * .93; w = unit(np.cross(d, t * .4 + V(0, 1, .01)) ) * rng.uniform(.05, .10); L = rng.uniform(.20, .46); f = unit(V(0, -1, 0) + d * .42 + t * .35)
            g = [[c - w, c + w], [c + d * .07 + f * L * .45 - w * .9, c + d * .07 + f * L * .45 + w * .9], [c + f * L + d * .02 - w * .12, c + f * L + d * .02 + w * .12]]; g = [[V(q[0], max(q[1], .012), q[2]) for q in row] for row in g]; self.both("lock", g, "ashwool" if k % 6 == 0 else "wool")
        # braccia: lunghissime, i gomiti piu' alti della testa
        A = dict(calm=[((.98, 1.18, .10), (1.18, .07, 1.18), (.1, -.05, 1)), ((-1.00, 1.10, .16), (-1.30, .07, .98), (-.25, -.05, 1))], order=[((.98, 1.22, .06), (1.24, .07, .98), (.1, -.05, 1)), ((-1.02, 1.70, .52), (-.92, 1.62, 1.50), (.10, -.22, 1))], split=[((1.10, .98, .10), (1.42, .07, 1.05), (.3, -.05, 1)), ((-1.02, 1.12, .10), (-1.30, .07, .98), (-.2, -.05, 1))], down=[((1.00, .60, .30), (1.62, .07, .86), (.6, -.05, .8)), ((-.92, .66, .20), (-1.42, .07, 1.00), (-.45, -.05, .9))])[P]
        for s, (e, w, f) in zip((1, -1), A):
            sh = spine[4] + V(s * .40, .0, .10); wr = V(*w); free = wr[1] > .3; self.limb(sh, e, wr, 1.75, thick=1.0, spike=.10); self.hand(wr, f, (0, 1, .1), 2.15, (12, -24, -34) if not free else (20, -34, -52) if P == "order" else (-12, -26, -38), floor=None if free else 0, thumb=s, spread=1.2, long=1.15)
            self.tube("sleeve", [sh - V(s * .15, 0, 0), sh, sh * .72 + V(*e) * .28, sh * .55 + V(*e) * .45], [.24, .22, .16, .10], 9, "wool", bump=.22, seed=5)
if __name__ == "__main__": run(Coronato, "coronato")
