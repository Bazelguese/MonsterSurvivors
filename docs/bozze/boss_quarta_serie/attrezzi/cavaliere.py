"""IL CAVALIERE: non e' mai sceso di sella. La sella e' una bocca, e lo sta ingoiando da anni."""
from wrong import *
AB = anatomy(chest=(.36, .84), ribs=.050, waste=.16, blades=.0, groove=.02, hip=.12, count=7)
AR = anatomy(chest=(.30, .84), ribs=.050, waste=.20, blades=.10, groove=.05, hip=.0, count=6)
class Cavaliere(Draft):
    ATLAS = 2300; DENSITY = 115.; REACH = 2.6; POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        return dict(capped=hide("clay", .2, .10), hide=fleshed("clay", AB, 2.6, .06, .2), arm=arm("clay", .40), hand=hide("clay", .2, .16), finger=finger("clay", .25), rider=fleshed("ivory", AR, 2.6, .02), rarm=arm("ivory", .30), rhand=hide("ivory", .3, .1), rfinger=finger("ivory", .15), face=self.face_paint("ivory", -.05), sack=worn("shroud", "mud", -.16), coat=worn("rustred", "mud", -.05), felt=worn("char", "char", -.05), neckp=hide("ivory", .3))
    def build(self):
        P = self.pose
        # la bestia: davanti alta, senza testa, un sacco legato sul collo
        K = dict(calm=[(0, 1.10, -1.75), (0, 1.45, -1.25), (0, 1.72, -.55), (0, 1.86, .20), (0, 1.66, .85), (0, 1.32, 1.22)], order=[(0, 1.10, -1.75), (0, 1.45, -1.25), (0, 1.76, -.55), (0, 1.96, .20), (0, 1.80, .85), (0, 1.46, 1.22)],
            split=[(0, 1.70, -1.75), (0, 1.88, -1.25), (0, 1.80, -.55), (0, 1.48, .20), (0, 1.02, .78), (0, .66, 1.08)], down=[(0, .40, -1.75), (0, .52, -1.25), (0, .72, -.55), (0, .80, .20), (0, .60, .85), (0, .38, 1.22)])[P]
        T = Trunk(K, [.46, .52, .62, .82, .70, .30], [.42, .46, .56, .66, .56, .28] if P != "down" else [.30, .38, .52, .60, .46, .24], (-1, 0, 0), 26)
        self.trunk(T, "hide", 40, AB, 60, density=1.4)
        # davanti (0) = in su, perche' il lato e' -x: la schiena guarda il cielo
        c = T.at(.56, 0, .98); y = unit(T.pick(T.c, .62) - T.pick(T.c, .50)); w = T.way(.56, 0); x = unit(np.cross(y, w)); W, H = dict(calm=(.34, .56), order=(.36, .58), split=(.56, 1.02), down=(.40, .66))[P]; c = c + (y * -.12 if P == "split" else 0); prof = lambda a: -.16 * np.cos(np.radians(a)) ** 2 * (H / .6) + .03
        ring = self.gash(c, x, y, w, W, H, .55, n=36, lip=.050, prof=prof, seed=5); N = 34 if P == "split" else 26
        for i in range(N):   # denti da persona tutto attorno alla sella
            a = 360 * (i + .5) / N; p, q = ring(a), ring(a + 3); d = unit(c + y * np.cos(np.radians(a)) * H * .6 - p); z = np.random.default_rng(i + 7).normal(size=3); op = dict(calm=.55, order=.6, split=1.5, down=.9)[P]; self.tooth(p + d * .01 - w * .02, unit(d + w * op + unit(q - p) * .1 * z[1]), unit(q - p), (.115 if P != "split" else .140) * (1 + .1 * z[2]), (.20 if P != "split" else .30) * (1 + .22 * z[0]))
        # il cavaliere, dentro fino alla vita: e' la lingua
        b = c - w * .35
        if P in ("calm", "order"): R_ = [b, c + V(0, .12, -.02), c + V(.0, .62, -.10), c + V(.02, 1.08, -.06), c + V(.02, 1.36, .06), c + V(.02, 1.50, .12)]
        elif P == "split": R_ = [b, c + w * .25 + V(0, .05, -.05), c + V(0, .95, -.12), c + V(0, 1.55, .25), c + V(0, 1.62, .85), c + V(0, 1.46, 1.15)]
        else: R_ = [b, c + V(0, .12, .05), c + V(.10, .42, .30), c + V(.22, .55, .70), c + V(.32, .42, 1.02), c + V(.36, .30, 1.16)]
        U = Trunk(R_, [.24, .22, .25, .34, .30, .11] if P != "split" else [.26, .22, .20, .30, .28, .11], [.18, .16, .18, .22, .19, .10], (1, 0, 0), 24); self.trunk(U, "coat" if P != "split" else "rider", 28, AR if P == "split" else None, 48 if P == "split" else 16, name="rider", density=1.4)
        if P == "split": self.spine(U, .15, .95, 12, .030, "rider", 1.02, .08)
        e = U.c[-1]; hd, R = dict(calm=(e + V(0, .30, .10), rot(10, 0, 7)), order=(e + V(0, .30, .10), rot(2, -12, -4)), split=(e + V(0, .02, .36), rot(12, 0, 16)), down=(e + V(.04, .02, .26), rot(42, 10, 26)))[P]; Kh = 1.95; self.tube("neck", curve([e - V(0, .02, 0), (e + hd) / 2 - R @ V(0, 0, .05), hd - R @ V(0, .06, .06)], 6), [.105, .085, .08, .08, .085, .085], 8, "neckp", bump=.04)
        self.head(hd, R, Kh, jaw=0 if P != "split" else 38, gaunt=1.6, hollow=1.3); self.face_eyes(.0120, .62 if P != "split" else 1.0, -.18)
        if P == "split": self.face_teeth(n=8, h=.012)
        if P != "split":   # il cappello
            tp = self.P((0, .075, -.005)); self.lathe("hat", tp, [(.001, .02), (.26, .015), (.44, -.035), (.46, -.020), (.27, .045), (.205, .07), (.185, .27), (.12, .315), (.001, .30)], 20, "felt", R, (1, 1.05))
            for k in (0,): top = [U.at(.80, a, 1.12) for a in np.linspace(0, 360, 18)]; low = [c + x * np.sin(np.radians(a)) * W * 1.0 - y * np.cos(np.radians(a)) * H * .55 * (1 if P != "down" else .6) + w * .12 for a in np.linspace(0, 360, 18)]; self.cloth("coat", top, low, 9, .22, 4, "coat", fold=.04, bulge=.03, center=(c[0], c[2]))
        nk = T.c[-1]; hf = nk + dict(calm=V(0, -.18, .26), order=V(-.05, -.12, .28), split=V(0, -.02, .28), down=V(0, .02, .32))[P]
        # il sacco sulla testa della bestia
        self.tube("sack", curve([nk - V(0, 0, .14), nk * .6 + hf * .4 + V(0, .06, 0), hf, hf + V(0, -.20, .16), hf + V(0, -.36 if P != "down" else -.14, .22)], 12), np.interp(np.linspace(0, 1, 12), [0, .25, .55, .85, 1], [.34, .27, .33, .24, .02]), 14, "sack", bump=.10, seed=3, density=1.4)
        self.ball("knot", hf + V(0, -.36 if P != "down" else -.14, .22), .16 if P == "down" else .10, "sack", 9, 6)
        for q in (0, 1, 2): self.ring(nk * .62 + hf * .38 + V(0, .02 - .035 * q, -.01 + .03 * q), rot(62 if P != "split" else 30, 0, 4 * q), .285, .026, 0, 360, 18, "rope")
        for s in (-1, 1): self.eye(hf + V(s * .15, -.02 if P != "down" else .10, .335 if P != "down" else .28), V(s * .35, -.05 if P != "down" else .3, 1), .055, .45, s * -.2)
        # braccia della bestia
        A = dict(calm=[((1.45, 1.62, .95), (1.18, .13, 1.45), (.15, 0, 1)), ((-1.45, 1.60, .85), (-1.25, .13, 1.25), (-.15, 0, 1))], order=[((1.45, 1.62, .95), (1.18, .13, 1.45), (.15, 0, 1)), ((-1.55, 2.30, 1.20), (-1.15, 1.95, 2.45), (.12, -.15, 1))],
            split=[((1.70, 1.05, .35), (1.55, .13, 1.40), (.2, 0, 1)), ((-1.70, 1.05, .35), (-1.60, .13, 1.30), (-.2, 0, 1))], down=[((1.55, .70, .75), (1.55, .12, 1.75), (.1, 0, 1)), ((-1.45, .75, .55), (-1.85, .12, 1.30), (-.5, 0, 1))])[P]
        for s, (el, wr, f) in zip((1, -1), A):
            sh = T.at(.76, -s * 88, .92); self.ball("shoulder", sh, .30, "hide", 10, 7); self.limb(sh, el, wr, 2.15, thick=1.35, spike=.13); g = wr[1] < .3; self.hand(wr, f, (0, 1, .1), 2.6, (12, -26, -36) if g else (18, -24, -36), floor=0 if g else None, thumb=s, spread=1.1, long=1.05)
        for s in (-1, 1):
            hip = T.at(.08, -s * 88, .85); kn, ft = ((s * .98, .98, -1.35), (s * .86, .12, -1.75)) if P not in ("down", "split") else ((s * 1.05, 1.15, -1.30), (s * .92, .12, -1.70)) if P == "split" else ((s * 1.20, .62, -1.55), (s * 1.10, .10, -2.20)); self.leg(hip, kn, ft, 1.9, way=(s * .2, 0, 1), size=2.1, thick=1.25)
        # braccia del cavaliere e redini
        rein = "rope"
        for s in (-1, 1):
            sh = U.at(.80, s * 86, .95); self.ball("shoulder", sh, .095, "coat" if P != "split" else "rarm", 8, 5)
            if P == "split": el, wr, f = V(s * .78, sh[1] - .10, sh[2] + .30), V(s * .72, sh[1] - .55, sh[2] + 1.05), (0, -.35, 1)
            elif P == "order" and s < 0: el, wr, f = sh + V(-.52, .02, .22), sh + V(-.62, .10, .92), (0, 0, 1)
            elif P == "down": el, wr, f = sh + V(s * .30, -.10, .28), sh + V(s * .22, -.42, .62), (0, -.6, 1)
            else: el, wr, f = sh + V(s * .40, -.40, .02), sh + V(s * .16, -.44, .56), (-s * .1, -.1, 1)
            self.limb(sh, el, wr, .95, "rarm", spike=.07, thick=.95); self.hand(wr, f, (0, 1, .1), 1.25, (8, -56, -66) if P == "calm" or (P == "order" and s > 0) else (6, -14, -20), thumb=s, paint="rhand", nails="rfinger", long=1.15)
            if P in ("calm", "order") and not (P == "order" and s < 0): t = nk * .62 + hf * .38 + V(s * .27, .05, .05); self.strap(curve([V(*wr) + V(0, 0, .16), V(*wr) * .5 + t * .5 + V(s * .10, .02, .12), t], 10), .022, rein)
if __name__ == "__main__": run(Cavaliere, "cavaliere")
