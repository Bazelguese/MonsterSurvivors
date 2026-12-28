"""IL PONTE: cammina a pancia in su per non perdere di vista chi lo segue. Finche' sta a testa in giu', il volto sembra normale."""
from wrong import *
AN = anatomy(chest=(.50, .90), ribs=.070, waste=.34, blades=0., groove=.05, hip=.26, count=7.5)
class Ponte(Draft):
    ATLAS = 2200; DENSITY = 120.; REACH = 2.5; POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def wrong(t, q, col):   # occhi e bocca dipinti al contrario del volto: a testa in giu' tornano dritti
            x, y, z = q.T; ax = np.abs(x); fr = z > 0; ey = (y - .024) + .30 * (ax - .034); lid = ((ax - .034) / .024) ** 2 + (ey / .0125) ** 2; col = np.where((fr & (lid < 1.9))[:, None], V(20, 12, 14), col); m = (np.abs((y + .060) - 7.5 * x * x) < .0055) & (ax < .043) & fr; col = np.where(m[:, None], V(20, 6, 8), col); brow = (np.abs(y - .002 - .34 * (ax - .02)) < .0035) & (ax > .012) & (ax < .055) & fr; return np.where(brow[:, None], V(26, 18, 18), col)
        return dict(capped=hide("ivory", .2, .10), face=self.face_paint("ivory", -.12, wrong), skin=fleshed("ivory", AN, 2.6, .0, .30), arm=arm("ivory", .40), hand=hide("ivory", .3, .16), finger=finger("ivory", .22), stole=worn("night", "night", -.02), neckp=hide("ivory", .4, .02, .18))
    def build(self):
        P = self.pose
        K = dict(calm=[(0, 1.95, -1.65), (0, 2.75, -1.35), (0, 3.30, -.55), (0, 3.35, .30), (0, 2.92, .95), (0, 2.62, 1.12)], order=[(0, 1.95, -1.55), (0, 2.75, -1.25), (0, 3.25, -.45), (0, 3.25, .40), (0, 2.85, 1.02), (0, 2.55, 1.20)],
            split=[(0, 3.35, -1.05), (0, 2.75, -1.30), (0, 2.02, -1.05), (0, 1.78, -.35), (0, 1.98, .28), (0, 2.18, .48)], down=[(0, .34, -1.35), (0, .48, -.95), (0, .80, -.30), (0, .90, .25), (0, .58, .78), (0, .38, 1.0)])[P]
        T = Trunk(K, [.40, .30, .40, .58, .50, .17], [.28, .22, .34, .42, .34, .15], (-1, 0, 0), 26); self.trunk(T, "skin", 40, AN, 72, density=1.5); self.spine(T, .08, .96, 14, .040, "bone", 1.0, .10)
        for s in (-1, 1): self.ball("hip", T.at(.10, s * 62, 1.0), .085, "bone", 7, 5, (1, 1, 1.6))
        e = T.c[-1]; Kh = 2.75
        # il volto
        if P in ("calm", "order"): hd = e + V(.02, -.62, .30); R = rot(8, 0, 180 - (6 if P == "calm" else -12))
        elif P == "split": hd = e + V(.0, .78, .62); R = rot(6, 0, -9)
        else: hd = V(.10, .36, 1.62); R = rot(22, 6, 164)
        back = hd - R @ V(0, 0, 1) * .16 + R @ V(0, -.10, 0) * Kh * .8; self.tube("neck", curve([e - unit(e - T.c[-3]) * .12, e * .7 + back * .3 + V(0, .02, .04), e * .3 + back * .7, back, hd - R @ V(0, 0, 1) * .10], 12), np.interp(np.linspace(0, 1, 12), [0, .3, 1], [.17, .125, .13]), 10, "neckp", bump=.05, density=1.3)
        self.head(hd, R, Kh, jaw=0 if P != "split" else 0, gaunt=1.2, hollow=.9, nose=.8)
        for s in (-1, 1): self.eye(self.P((s * .034, .024, .064)), R @ V(0, 0, 1), .0125 * Kh, .42, s * .30, up=R @ V(0, 1, 0))
        if P == "split":     # raddrizzato, la bocca si vede per quello che e': i denti stanno al contrario
            for i in range(11): x = (i - 5) / 5 * .040; y = -.060 + 7.5 * x * x; self.tooth(self.P((x, y - .004, .079 - 8 * x * x)), R @ V(0, 1, 0), R @ V(1, 0, -14 * x), .0085 * Kh, (.018 + .005 * (i % 3)) * Kh)
        rng = np.random.default_rng(5); dn = V(0, -1, 0)
        for k in range(44):   # capelli fino a terra
            a = rng.uniform(-np.pi, np.pi); f = rng.uniform(.055, .125); q = V(np.sin(a) * .080 * np.sqrt(max(1 - ((f - .02) / .13) ** 2, .05)), f, np.cos(a) * .10 * np.sqrt(max(1 - ((f - .02) / .13) ** 2, .05)) - .012)
            if q[2] > .02 and f < .098: continue
            o = self.P(q); z = V(o[0] * 1.2 + np.sin(a) * .16, max(.03, o[1] - rng.uniform(1.0, 1.55)), o[2] - .06 + .10 * np.cos(a)) if P in ("calm", "order") else V(o[0] * 1.6 + np.sin(a) * .14, o[1] - rng.uniform(.6, 1.15), o[2] - .14 + .06 * np.cos(a)) if P == "split" else V(o[0] + np.sin(a) * .7, .03, 1.7 + rng.random() * .95); self.hair([o], [z], w=.050, seed=k, wave=.045)
        # braccia dritte come colonne, gomiti girati
        A = dict(calm=[((.98, 1.80, 1.42), (1.02, .10, 1.10), (.35, 0, 1)), ((-1.00, 1.78, 1.40), (-1.06, .10, 1.02), (-.35, 0, 1))], order=[((1.0, 1.75, 1.45), (1.05, .10, 1.12), (.35, 0, 1)), ((-1.10, 2.95, 1.75), (-.72, 2.55, 2.95), (.06, -.10, 1))],
            split=[((1.18, 1.25, .98), (1.25, .10, .90), (.35, 0, 1)), ((-1.20, 1.25, .98), (-1.30, .10, .84), (-.35, 0, 1))], down=[((1.35, .70, 1.05), (1.80, .08, 1.70), (.4, 0, 1)), ((-1.30, .75, .80), (-1.95, .08, 1.10), (-.8, 0, .7))])[P]
        for s, (el, wr, f) in zip((1, -1), A):
            sh = T.at(.86, -s * 82, .95); self.ball("shoulder", sh, .165, "arm", 9, 6); self.limb(sh, el, wr, 1.65, thick=.95, spike=.09); g = wr[1] < .2; self.hand(wr, f, (0, 1, .1), 2.0, (12, -24, -34) if g else (10, -12, -20), floor=0 if g else None, thumb=s, spread=1.1, long=1.2)
        # gambe
        for s in (-1, 1):
            hip = T.at(.05, -s * 78, .8)
            if P == "split":   # le gambe scavalcano la testa, come la coda di uno scorpione
                kn = V(s * .92, 4.15, .05 - .1 * s); ft = V(s * .62, 3.55 - .12 * s, 1.55 + .15 * s); self.limb(hip, kn, ft, 1.85, spike=.12, thick=.95); self.hand(ft, (-s * .10, -.62, .8), (0, .8, .62), 2.15, (-6, -20, -34), thumb=.8, spread=1.0, long=1.1)
            elif P == "down": self.leg(hip, (s * .95, 1.05, -1.75), (s * 1.25, .10, -2.55), 1.8, way=(s * .4, 0, -1), size=1.9)
            else: self.leg(hip, (s * .78, 1.55, -2.35), (s * .92, .10, -1.98), 1.85, way=(s * .4, 0, -1), size=2.0)
        # la stola nera, che pende dall'arco
        if P != "split":
            vs = np.linspace(.20, .74, 13); lo = dict(calm=.95, order=.95, down=.05)[P]
            for s in (-1, 1): top = [T.at(v, s * 118, 1.04) for v in vs]; self.cloth("stole", top, [V(p[0] * .82, max(lo + .30 * np.sin(j * 1.3), .04), p[2]) for j, p in enumerate(top)], 9, .34, 7 + s, "stole", fold=.06, bulge=.05)
        else:
            vs = np.linspace(.16, .62, 13)
            for s in (-1, 1): top = [T.at(v, s * 100, 1.04) for v in vs]; self.cloth("stole", top, [V(p[0] * 1.15, max(p[1] - 1.5 - .25 * np.sin(j * 1.3), .06), p[2] - .25) for j, p in enumerate(top)], 9, .34, 7 + s, "stole", fold=.06, bulge=.05)
        for v in (.24, .44): self.strap([T.at(v, a, 1.05) for a in np.linspace(0, 360, 25)], .030, "stole")
if __name__ == "__main__": run(Ponte, "ponte")
