"""IL PADRONE: il domatore e' morto. La sua creatura si e' messa il cappotto, la sciarpa e la faccia di lui, per non restare sola."""
from wrong import *
AN = anatomy(chest=(.34, .84), ribs=.055, waste=.26, blades=.10, groove=-.05, hip=.10, count=7)
class Padrone(Draft):
    ATLAS = 2300; DENSITY = 115.; REACH = 2.5; POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self): return dict(capped=hide("night", .1, .05), body=fleshed("night", AN, 2.2, -.06, .15), arm=arm("night", .34), hand=hide("night", .15, .02), finger=finger("night", .10), pelt=lambda t: ramp(PAL["night"], t["base"] * .75 + .5 * (noise(t["p"] * V(40, 4, 40), 6) - .5) + .02, t["r"], t["c"]), muzzle=hide("ash", .12, -.03, .20), face=self.face_paint("ivory", .02), coat=worn("mud", "char", -.04), lining=worn("char", "char", -.08), wrapc=worn("scarf", "mud", -.04), neckp=hide("night", .2))
    def beast(self, h, R, K, gape, eyes=True, part=0):
        """Il muso vero: lungo e spelato, denti da persona, e la mandibola e' in due pezzi."""
        q = lambda x, y, z: h + R @ V(x, y, z) * K; rng = np.random.default_rng(2); cr = lambda p, n: np.interp(np.linspace(0, 1, n), p[0], p[1]) * K
        self.tube("skull", curve([q(0, .02, -.34), q(0, .07, -.14), q(0, .06, .10), q(0, .02, .46), q(0, -.02, .86), q(0, -.09, 1.12), q(0, -.14, 1.18)], 16), cr(([0, .18, .34, .6, .82, .95, 1], [.10, .24, .22, .125, .105, .115, .05]), 16), 14, "muzzle", bump=.05, density=1.5)
        self.ball("tip", q(0, -.12, 1.13), .098 * K, "muzzle", 10, 7, (1, .85, .8))
        for s in (-1, 1): self.tube("cheekbone", curve([q(s * .13, .07, .42), q(s * .20, .08, .20), q(s * .21, .02, -.04)], 7), cr(([0, .5, 1], [.03, .055, .03]), 7), 6, "muzzle"); self.ball("nostril", q(s * .045, -.045, 1.13), .026 * K, "black", 6, 4)
        for s in (-1, 1):
            J = R @ rot(gape, 0, 0) @ rot(0, s * part, 0); b = q(s * .05, -.10, -.02); j = lambda x, y, z: b + J @ V(x, y, z) * K
            self.tube("jaw", curve([j(0, .05, -.10), j(s * .05, -.03, .10), j(s * .03, -.045, .50), j(-s * .015, -.02, .86), j(-s * .04, .02, 1.00)], 12), cr(([0, .25, .6, .92, 1], [.085, .085, .058, .055, .025]), 12), 8, "muzzle", bump=.06)
            for i in range(11): z = .22 + i * .076; w = np.interp(z, [.2, 1.0], [.135, .070]); r = rng.normal(size=4); self.tooth(q(s * w, -.075 - .05 * z, z), R @ V(-s * .10 + .1 * r[0], -1, .10 * r[1]), R @ V(0, 0, 1), .062 * K, (.085 + .03 * abs(r[2])) * K); self.tooth(j(s * np.interp(z, [.2, 1], [.045, -.02]), .010, z - .06), J @ V(-s * .15, 1, .10 * r[3]), J @ V(0, 0, 1), .056 * K, (.075 + .025 * abs(r[0])) * K)
            if eyes: self.ball("orbit", q(s * .150, .150, .20), .070 * K, "black", 8, 5); self.eye(q(s * .196, .190, .262), R @ V(s * .60, .30, 1), .046 * K, .7, s * -.3, up=R @ V(0, 1, 0)); self.eye(q(s * .165, .100, .42), R @ V(s * .9, .3, .7), .018 * K, .7, 0, up=R @ V(0, 1, 0))
            for i in range(4): self.sinew(q(s * .12, -.04, .02 + .06 * i), j(s * .05, .02, .04 + .07 * i), 2, .011 * K, .012, "torn", i + 7 * s + 9)
        if part: self.both("web", [[b_ + R @ rot(gape, 0, 0) @ rot(0, s * part * .9, 0) @ V(0, -.02 - .05 * np.sin(np.pi * z), z) * K for s in (-1, -.5, 0, .5, 1) for b_ in (q(s * .05, -.10, -.02),)] for z in np.linspace(.08, .62, 6)], "torn")
    def persona(self, h, R, K, light):
        """La faccia di lui: solo il davanti, come una maschera di cuoio chiaro."""
        self.head(h, R, K, jaw=0, gaunt=1.2, hollow=.8, nose=1.0, warp=lambda q: V(q[0] * 1.06, q[1], max(q[2], .012)))
        self.face_eyes(.0125, light, -.10) if light else [self.ball("socketb", self.P((s * .034, .024, .066)), .020 * K, "black", 8, 5, (1, .6, .5)) for s in (-1, 1)]
    def build(self):
        P = self.pose; up = P in ("calm", "order")
        K = dict(calm=[(0, 1.55, -.42), (0, 1.95, -.52), (0, 2.55, -.48), (0, 3.02, -.12), (0, 3.10, .26), (0, 2.98, .48)], order=[(0, 1.55, -.48), (0, 1.95, -.56), (.03, 2.60, -.46), (.05, 3.10, -.08), (.05, 3.22, .26), (.05, 3.14, .46)],
            split=[(0, 1.60, -1.75), (0, 1.98, -1.35), (0, 2.12, -.60), (0, 1.98, .15), (0, 2.02, .62), (0, 2.20, .95)], down=[(0, .36, -1.45), (0, .52, -1.05), (0, .78, -.40), (0, .80, .25), (0, .58, .72), (0, .46, 1.02)])[P]
        T = Trunk(K, [.34, .33, .46, .66, .48, .22], [.32, .30, .42, .48, .36, .20], (1, 0, 0) if up else (-1, 0, 0), 26); self.trunk(T, "body", 34, AN, 60, density=1.3)
        # -x come lato: 0 guarda avanti (in piedi) o in su? si chiede al busto
        front = 0 if up else (0 if T.way(.5, 0)[1] < 0 else 180); back = 180 - front
        self.tufts(T, .55, .97, 70 if not up else 34, .34, "pelt", back - 75, back + 75, 6, .55, .06); self.spine(T, .12, .60, 9, .045, "bone", 1.0, .10, a=back) if not up else None
        e = T.c[-1]
        if up:   # il muso e' piegato in giu', nella sciarpa; la faccia di lui e' legata sulla fronte
            Rb = rot(26, 5 if P == "calm" else -7, 3 if P == "calm" else -5); h = e + V(0, .10, .16); self.beast(h + V(0, -.10, .02), Rb, .92, 21, eyes=False, part=6); Kf = 3.0; Rm = rot(4, 0, 11 if P == "calm" else -14); mh = h + V(.0, .06, .20); self.persona(mh, Rm, Kf, .9)
            for y in (.055, -.02): self.strap([self.P((.080 * np.sin(a), y, .082 * np.cos(a) - .055 if abs(a) > 1.6 else .012)) for a in np.linspace(1.55, 2 * np.pi - 1.55, 13)], .018, "rope")
            for s in (-1, 1): self.hair([mh + Rm @ V(s * .05 * k, .30, -.12) for k in (1, 2, 3, 4)], [mh + V(s * (.16 + .05 * k), -.35 - .12 * k, -.14) for k in (1, 2, 3, 4)], "pelt", .06, 4 + s)
            self.scarf(e + V(0, -.26, .06), rot(20, 0, 0), .40, .085, [(e + V(.26, -.26, .36), e + V(.42, -1.45, .40), .11), (e + V(.12, -.26, .40), e + V(.10, -1.05, .52), .09)], "wrapc")
            # il cappotto, abbottonato storto, troppo piccolo
            n = 30; A = np.linspace(8, 352, n); top = [T.at(.86, a, 1.16) for a in A]; mid = .42 if P == "calm" else .46
            low = [V(-np.sin(np.radians(a)) * .74 * -1, mid + .10 * np.sin(a / 23), np.cos(np.radians(a)) * .52 - .30) for a in A]; low = [V(np.sign(T.way(.5, a)[0]) * abs(p[0]), p[1], p[2]) for a, p in zip(A, low)]; self.cloth("coat", top, low, 13, .26, 6, "coat", fold=.05, bulge=.09, inside="lining", center=(0, -.3), density=1.2)
            for i in range(4): p = T.at(.78 - .15 * i, 6, 1.20) + V(0, 0, .03); self.ball("button", p, .032, "brass", 7, 4)
        else:   # a quattro zampe: il cappotto resta sulla groppa, strappato
            vs = np.linspace(.16, .80, 15)
            for s in (-1, 1): top = [T.at(v, back + s * (14 + 22 * abs(np.sin(j * 1.7))), 1.10) for j, v in enumerate(vs)]; dr = 1.25 if P == "split" else .60; self.cloth("coat", top, [V(p[0] + np.sign(T.at(.5, back + s * 90)[0]) * .78, max(p[1] - dr - .28 * np.sin(j * 1.3), .05), p[2] - .06) for j, p in enumerate(top)], 9, .42, 8 + s, "coat", fold=.05, bulge=.24, inside="lining", density=1.2)
            if P == "split": h, Rb = e + V(0, .52, .34), rot(0, -9, 6)
            else: h, Rb = e + V(.06, .02, .34), rot(8, 16, 40)
            self.tube("neck", curve([e - unit(e - T.c[-4]) * .15, (e + h) / 2 + V(0, .10, -.10), h - Rb @ V(0, 0, .22)], 8), [.25, .24, .23, .22, .22, .22, .22, .20], 12, "neckp", bump=.06); self.beast(h, Rb, 1.15, 34 if P == "split" else 14, part=15 if P == "split" else 9)
            N = Trunk([e - unit(e - T.c[-4]) * .25, (e + h) / 2, h], [.25, .24, .2], [.25, .24, .2], (-1, 0, 0)); self.tufts(N, .0, .9, 34, .32, "pelt", back - 100, back + 100, 9, .3, .05)
            if P == "split": self.scarf(e + V(0, .02, .04), rot(48, 0, 0), .33, .08, [(e + V(.26, -.12, .10), e + V(.50, -1.35, -.05), .10)], "wrapc"); self.persona(e + V(-.05, -.62, .42), rot(14, 8, -24), 2.7, 0); a = self.P((-.05, .09, .0)); self.strap(curve([e + V(-.24, .02, .12), (e + a) / 2 + V(-.12, .0, .1), a], 8), .018, "rope")
            else: self.scarf(e, rot(70, 0, 0), .30, .07, [(e + V(-.2, -.1, .1), V(-1.0, .05, 1.3), .10)], "wrapc"); self.persona(V(-.95, .20, 1.95), rot(-58, -14, 22), 2.7, 0)
        A = dict(calm=[((1.02, 2.22, .12), (.86, 1.22, .62), (.0, -1, .28)), ((-1.02, 2.20, .10), (-.90, 1.18, .55), (.0, -1, .28))], order=[((1.02, 2.25, .10), (.88, 1.25, .60), (0, -1, .28)), ((-1.28, 2.75, .85), (-.90, 2.72, 2.05), (.10, .06, 1))],
            split=[((1.28, 1.35, .10), (1.10, .13, .95), (.15, 0, 1)), ((-1.30, 1.45, .45), (-1.18, .13, 1.50), (-.15, 0, 1))], down=[((1.35, .72, .75), (1.55, .10, 1.55), (.2, 0, 1)), ((-1.30, .70, .20), (-1.75, .10, .75), (-.7, 0, .8))])[P]
        for s, (el, wr, f) in zip((1, -1), A):
            sh = T.at(.80, -s * 84 if T.at(.8, -84)[0] > 0 else s * 84, .95); self.ball("shoulder", sh, .235, "coat" if up else "pelt", 10, 7); self.limb(sh, el, wr, 1.95, thick=1.1, spike=.10); g = wr[1] < .25; el, wr = V(*el), V(*wr)
            if up: c = el * .45 + wr * .55; self.tube("sleeve", curve([sh, sh * .5 + el * .5 + V(0, .02, 0), el, c], 12), np.interp(np.linspace(0, 1, 12), [0, .3, .65, 1], [.235, .20, .185, .215]), 12, "coat", bump=.10, seed=s + 3); [self.both("rag", [[c + V(np.cos(a) * .2, 0, np.sin(a) * .2), c + V(np.cos(a + .7) * .2, 0, np.sin(a + .7) * .2)], [c + V(np.cos(a + .2) * .22, -.18 - .1 * (k % 2), np.sin(a + .2) * .22), c + V(np.cos(a + .5) * .22, -.12, np.sin(a + .5) * .22)]], "coat") for k, a in enumerate(np.arange(0, 6.28, .8))] if P == "calm" or s > 0 else None
            else: c = sh * .55 + el * .45; self.tube("sleeve", [sh, (sh + c) / 2, c, sh * .4 + el * .6], [.245, .225, .215, .23], 12, "coat", bump=.14, seed=s + 3)
            self.hand(wr, f, (0, 1, .1) if g or P == "order" and s < 0 else (0, .28, 1), 2.35, (14, -28, -38) if g else (8, -20, -30) if f[1] < -.5 else (14, -16, -22), floor=0 if g else None, thumb=s, spread=1.0, long=1.25)
        for s in (-1, 1):   # zampe di dietro, da bestia: il garretto in fuori e indietro
            hip = T.at(.06, 90 if (T.at(.06, 90)[0] > 0) == (s > 0) else -90, .8)
            kn, hk, ft = dict(calm=((s * .52, 1.18, .30), (s * .50, .66, -.42), (s * .50, .10, -.02)), order=((s * .52, 1.18, .28), (s * .50, .66, -.46), (s * .50, .10, -.06)), split=((s * .86, 1.05, -1.10), (s * .82, .66, -2.05), (s * .78, .10, -1.72)), down=((s * 1.05, .62, -1.35), (s * 1.10, .30, -2.15), (s * 1.15, .10, -2.35)))[P]
            self.tube("thigh", curve([hip, (V(*hip) + V(*kn)) / 2, V(*kn)], 7), [.24, .25, .22, .18, .15, .13, .12], 10, "arm", bump=.05); self.limb(kn, hk, ft, 1.7, thick=.9, spike=.08); self.hand(ft, (s * .15, 0, 1), (0, 1, .1), 1.9, (10, -22, -30), floor=0, thumb=.8, spread=.8, long=1.0)
if __name__ == "__main__": run(Padrone, "padrone")
