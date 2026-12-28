"""IL CERCATORE: l'ha mangiata per non perderla. Poi e' entrato a cercarla."""
from wrong import *
AN = anatomy(chest=(.42, .86), ribs=.075, waste=.30, blades=.12, groove=.07, hip=.14, count=7)
class Cercatore(Draft):
    ATLAS = 2100; DENSITY = 120.; REACH = 2.5; POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def nk(t):   # il collo: tendini nel lungo, pelle che fa le pieghe dove si piega
            a = t["u"] * 2 * np.pi; ten = np.abs(np.sin(a * 2.5 + 2 * noise(t["p"] * 3, 4))); f = np.abs(np.sin(t["v"] * 74 + 2.2 * noise(t["p"] * 5, 6) + .8 * np.cos(a))); return ramp(PAL["moldy"], t["base"] * .95 + .20 * (ten - .6) - .02 * (f < .12) - .10, t["r"], t["c"])
        return dict(capped=hide("moldy", .2, .10), skin=fleshed("moldy", AN, 2.8, -.02), arm=arm("moldy", .36), hand=hide("moldy", .3, .14), finger=finger("moldy", .2), face=self.face_paint("moldy", -.04), neckp=nk, rag=worn("cloth", "mud", .0))
    def build(self):
        P = self.pose
        K = dict(calm=[(0, .62, -.72), (0, 1.05, -.86), (0, 1.85, -.80), (0, 2.62, -.45), (0, 2.98, .12), (0, 2.86, .52)], order=[(0, .62, -.72), (0, 1.05, -.84), (0, 1.80, -.74), (0, 2.50, -.32), (0, 2.80, .30), (0, 2.66, .72)], split=[(0, .72, -.72), (0, 1.15, -.88), (0, 1.95, -.98), (0, 2.75, -.86), (0, 3.25, -.45), (0, 3.38, -.10)], down=[(-.2, .34, -.9), (-.12, .50, -.55), (0, .66, .05), (.12, .72, .60), (.25, .56, 1.05), (.3, .40, 1.30)])[P]
        T = Trunk(K, [.42, .34, .46, .70, .58, .21], [.36, .30, .42, .46, .36, .18] if P != "down" else [.30, .32, .42, .44, .34, .18], n=24); self.T = T
        o = dict(calm=.34, order=.36, split=.56, down=.34)[P]; bv = .30 if P != "down" else .42; self.trunk(T, "skin", 40, AN, 64, density=1.5)
        self.spine(T, .10, .97, 13, .040, "bone", 1.02, .12)
        # il ventre aperto
        c = T.at(bv, 0, 1.0); w = T.way(bv, 0) if P != "down" else unit(V(-.75, .35, .5)); c = c if P != "down" else T.at(bv, -62, 1.0); y = unit(T.pick(T.c, bv + .06) - T.pick(T.c, bv - .06)); y = unit(y - w * (w @ y)); s = np.cross(y, w); wd = dict(calm=.40, order=.44, split=.52, down=.26)[P]; ring = lambda a: c + s * np.sin(np.radians(a)) * wd + y * np.cos(np.radians(a)) * o * 1.35 + w * (.10 - .14 * np.sin(np.radians(a)) ** 2)
        ring = self.gash(c + w * .03, s, y, w, wd * .92, o * 1.25, .42, n=30, lip=.042, prof=lambda a: .07 - .16 * np.sin(np.radians(a)) ** 2); big = P == "split"
        for i in range(6):   # le ultime costole, aperte come dita
            for sd in (-1, 1): f = .85 - i * .30; b0 = c + y * f * o * 1.2 + s * sd * wd * (.98 - .3 * f * f) - w * .05; k = (.36 if big else .20) * (1 - .10 * i); self.tube("ribtooth", curve([b0 - w * .10, b0 + s * sd * .08 + w * k * .6, b0 + s * sd * (.10 if big else -.02) + w * k * 1.1 - y * .05, b0 - s * sd * (.02 if big else .16) + w * k * 1.35 - y * .10], 8), .034 * np.array([1.2, 1.1, 1., .95, .8, .6, .35, .06]), 6, "bone")
        for i, (x, q) in enumerate(((-.17, .16), (.17, .19)) if P != "split" else ((-.24, .30), (.22, .34), (.02, .05), (-.16, -.25), (.20, -.20))):
            [self.eye(c + s * x + y * q * 1.2 + w * .02 + s * e * .05, w, .038, .8, .2 * e) for e in (-1, 1)]
        nk = T.c[-1]
        if P in ("calm", "order"):   # il collo gira e rientra nella pancia
            pts = curve([nk - V(0, .02, .15), nk + V(.02, .04, .22), nk + V(.10, -.28, .50), nk + V(.02, -.72, .52), V(-.10, 1.62, .98 if P == "calm" else 1.12), V(.02, 1.16, .66 if P == "calm" else .80), c + w * .10 + V(0, -.02, 0), c - w * .25], 34); self.tube("neck", pts, np.interp(np.linspace(0, 1, 34), [0, .12, .5, .85, 1], [.185, .13, .105, .115, .14]), 12, "neckp", density=1.2)
        else:
            if P == "split": hd = V(-.12, 3.10, 1.62); pts = curve([nk - V(0, .12, .12), nk + V(0, .22, .16), nk + V(.25, .68, .55), nk + V(.12, .62, 1.12), nk + V(-.06, .16, 1.42), hd + V(0, .10, -.20)], 34)
            else: hd = V(-1.15, .34, 2.1); pts = curve([nk - V(0, 0, .15), nk + V(.1, .02, .22), V(.62, .20, 1.95), V(.35, .15, 2.55), V(-.35, .15, 2.62), hd + V(.30, -.04, .10)], 34)
            self.tube("neck", pts, np.interp(np.linspace(0, 1, 34), [0, .12, .5, 1], [.185, .125, .10, .12]), 12, "neckp", density=1.2)
            R = rot(16, -4, -6) if P == "split" else rot(-4, -22, 62); self.head(hd, R, 2.75, jaw=30 if P == "split" else 22, gaunt=1.6, hollow=1.3, nose=.6); self.face_teeth(n=8, h=.016, w=.034); self.face_eyes(.0135, .95, .15)
            # tra i denti: il suo collare
            q = self.P((0, -.085, .075)); self.ring(q + R @ V(0, -.16, .06), R @ rot(18, 0, 10), .26, .040, 0, 360, 20, "scarfc", flat=.45); self.ring(q + R @ V(.0, -.44, .10), R, .055, .014, 0, 360, 10, "gold")
            for j in range(9): a = self.P(((j - 4) * .013, -.13, .05)); self.tube("drool", [a, a + V(0, -.10 - .10 * (j % 3), 0), a + V(.01, -.22 - .22 * ((j * 5) % 4) / 2, 0)], [.012, .007, .002], 4, "neckp")
        fr = frames(pts)
        for i in range(2, 31): n_, t_ = fr[i][0], unit(pts[i + 1] - pts[i - 1]); kk = unit(pts[i] * 2 - pts[i - 2] - pts[i + 2] + V(0, 1e-3, -1e-3)); rr = np.interp(i / 33, [0, .12, .5, 1], [.185, .125, .10, .125]); self.ball("vert", pts[i] + kk * rr * .95, .042, "neckp", 6, 4) if i % 2 == 0 else None
        # ginocchia alte, accovacciato
        for sd in (-1, 1):
            hip = T.at(.05, sd * 90, .75)
            if P == "down": self.leg(hip, (sd * 1.05 - .2, .62, -1.35), (sd * .85 - .1, .10, -2.05), 1.75, way=(sd * .5, 0, -1), size=1.9)
            else: self.leg(hip, (sd * (1.22 if P != "split" else 1.38), 1.78 if P != "split" else 1.95, .28), (sd * 1.12, .12, .42), 1.85, way=(sd * .35, 0, 1), size=2.0, spur=True, thick=.9)
        for sd in (-1, 1):   # le mani tengono aperto il ventre
            sh = T.at(.80, sd * 84, .95); self.ball("shoulder", sh, .20, "arm", 9, 6)
            if P == "down": e, wr, f, up, b, fl = V(sd * 1.55 + .2, .85, .9), V(sd * 1.65 + .1, .08, 1.75), V(sd * .3, 0, 1), V(0, 1, .1), (14, -26, -36), 0
            elif P == "order" and sd < 0: e, wr, f, up, b, fl = V(-1.70, 2.75, 1.05), V(-1.35, 2.05, 2.35), V(.15, -.15, 1), V(0, 1, .15), (12, -20, -34), None
            elif P == "split": e, wr, f, up, b, fl = V(sd * 1.85, 2.35, .35), V(sd * 1.95, .10, 1.25), V(sd * .2, 0, 1), V(0, 1, .1), (14, -26, -36), 0
            else: q = ring(sd * 92); e, wr = V(sd * 1.55, 1.72, .72), q + V(sd * .50, .10, .34); f, up, b, fl = unit(q + w * .02 - wr), unit(V(0, .35, 1)), (6, -30, -58), None
            self.limb(sh, e, wr, 1.75, spike=.13); self.hand(wr, f, up, 2.05, b, floor=fl, thumb=sd if not (P in ("calm", "order") and fl is None and wr[1] < 1.9) else -sd, long=1.15)
        n = 14; top = [T.at(.08, a, 1.08) for a in np.linspace(-75, 75, n)]; low = [p * V(1.15, 0, 1) + V(0, .06, .30) for p in top]
        if P != "down": self.cloth("rag", top, low, 6, .4, 3, "rag", fold=.05, bulge=.05)
if __name__ == "__main__": run(Cercatore, "cercatore")
