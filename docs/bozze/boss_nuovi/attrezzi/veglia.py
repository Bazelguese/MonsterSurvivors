"""LA VEGLIA: e' di cera. Una candela per ogni creatura. Per tenerle accese si sta sciogliendo."""
from quiet import *
class Veglia(Draft):
    ATLAS = 1900; DENSITY = 130.; REACH = 2.0; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def wax(t):
            p = t["p"]; run_ = noise(p * V(17, 2.2, 17), 41) - .5; warm = smooth(.6, 2.3, p[:, 1]); x = t["base"] * .80 + .05 + .34 * run_ + .13 * warm; col = ramp(PAL["wax"], x, t["r"], t["c"]) * V(.92, .91, .90); soot = smooth(.62, .8, noise(p * V(6, 3, 6), 43))[:, None] * .35; return col * (1 - soot) + V(38, 28, 24) * soot
        return dict(wax=wax, waxc=plain("wax", .05, .9, (40, 6, 40), .12), face=self.face_paint("wax", .0), hand=wax, arm=wax, finger=wax)
    def build(self):
        P = self.pose; dn = P == "down"; prof = dict(calm=[(0, 0, 1.30), (.10, 0, 1.02), (.45, -.02, .86), (.95, -.08, .80), (1.45, -.10, .74), (1.90, -.02, .60), (2.20, .16, .42), (2.38, .36, .26)], down=[(0, 0, 1.75), (.07, 0, 1.45), (.22, 0, 1.12), (.42, -.05, .85), (.62, -.05, .62), (.80, .05, .42), (.92, .2, .28), (.98, .34, .20)])
        prof["order"] = [(y, z + .18 * smooth(.8, 2.3, y), r) for y, z, r in prof["calm"]]; prof["split"] = [(y * .84, z, r * (1.10 + .06 * (y < .5))) for y, z, r in prof["calm"]]; prof = prof[P]
        pts = curve([V(0, y, z) for y, z, r in prof], 20); rr = np.interp(np.linspace(0, 1, 20), np.linspace(0, 1, 8), [q[2] for q in prof]); self.tube("body", pts, rr, 26, "wax", bump=.09, seed=3, frame=(V(1, 0, 0), V(0, 0, 1)), flat=.86)
        at = lambda f, a, k=1.0: (lambda c, r: c + V(np.sin(a) * r * k, 0, np.cos(a) * r * .86 * k))(V(*[np.interp(f * 19, range(20), pts[:, j]) for j in range(3)]), np.interp(f * 19, range(20), rr)); rng = np.random.default_rng(4)
        for k in range(86):     # colature
            a = rng.uniform(0, 6.283); f = rng.uniform(.30, .97); L = rng.uniform(.10, .38); q = [at(max(f - L * g, .02), a + .05 * np.sin(g * 5 + k), 1.0) for g in np.linspace(0, 1, 6)]; w = rng.uniform(.022, .05); self.tube("run", q, np.array([.4, .8, .9, .9, 1.15, .5]) * w, 6, "wax")
        # il cranio liscio con lo stoppino: anche lui e' una candela
        tip = pts[-1]; h = tip + (V(0, .16, .14) if not dn else V(.06, .10, .16)); self.tube("skull", [tip - V(0, .10, .10), tip + V(0, .02, .04), h, h + V(0, .20, .05), h + V(0, .31, .05), h + V(0, .33, .05)], [.22, .20, .235, .215, .13, .02], 12, "wax", bump=.05); c = h + V(0, .33, .05)
        self.tube("wick", curve([c, c + V(.01, .07, 0), c + V(.05, .13, .01)], 4), .013, 4, "void")
        if not dn: s = .085 if P != "split" else .19; b = c + V(.05, .10, .01); self.tube("flame", [b, b + V(0, s * .8, 0), b + V(0, s * 1.8, 0), b + V(s * .2, s * 3.6, 0)], [s * .25, s * .62, s * .46, .002], 8, "flame")
        # il volto, scivolato sul petto
        fy, fz, K, jw = dict(calm=(1.40, .50, 3.5, 9), order=(1.40, .62, 3.5, 20), split=(.92, .72, 4.1, 46), down=(.38, .84, 3.4, 12))[P]; H = V(.04, fy, fz); R = rot(-4 if not dn else -40, 5, -9 if P != "split" else -14); self.head(H, R, K, jaw=jw, gaunt=.6, nose=.9, hollow=1.15); self.face_eyes(r=.0064, tall=.62, tilt=-.30)
        for k in range(15):     # le righe che ha lasciato scendendo
            x = (k - 7) / 7; a = h + V(x * .19, -.02 - .05 * abs(x), .15 * (1 - x * x) + .03); b = H + R @ V(x * .072 * K, (.085 - .05 * x * x) * K, (.055 - .05 * x * x) * K); m = (a + b) / 2 + V(x * .05, 0, .05); self.tube("slip", curve([a, m, b], 6), np.array([.03, .034, .036, .04, .044, .02]) * (1 + .3 * (k % 2)), 6, "wax")
        for k in range(9): x = (k - 4) / 4 * .05; q = H + R @ V(x * K, -.105 * K, .062 * K); L = rng.uniform(.08, .32); self.tube("drop", [q, q + V(0, -L * .5, .01), q + V(0, -L * .9, .01), q + V(0, -L, .01)], [.022, .014, .024, .004], 6, "wax")
        # le candele
        n = 0
        for k in range(400):
            if n >= (74 if not dn else 46): break
            a = rng.uniform(0, 6.283); f = rng.uniform(.36, .93) if not dn else rng.uniform(.12, .85); q = at(f, a, .93)
            if np.cos(a) > .55 and q[1] < fy + .55: continue
            n += 1; hh = rng.uniform(.10, .40) * (1 if not dn else .6); self.candle(q, hh, rng.uniform(.028, .055), lit=(not dn) and (P == "split" or rng.random() < .9), lean=(np.sin(a) * .03, 0, np.cos(a) * .03), fl=1.0 if P != "split" else 1.7)
        for k in range(22): a = rng.uniform(0, 6.283); q = rng.uniform(1.15, 1.7); self.candle((np.sin(a) * q, 0, np.cos(a) * q), rng.uniform(.05, .22), rng.uniform(.03, .05), lit=not dn and k % 3 > 0)
        # le braccia: colano fino a terra; le mani proteggono una fiamma piccola
        A = dict(calm=[((.86, 1.18, .36), (.24, .86, .98), (-.75, .15, .55)), ((-.86, 1.14, .36), (-.22, .80, .98), (.75, .10, .55))], order=[((.88, 1.14, .36), (.80, .30, .98), (.1, -.5, .8)), ((-.78, 1.60, .82), (-.60, 1.56, 1.66), (.1, -.02, 1))], split=[((1.05, 1.20, .30), (1.35, 1.50, .92), (.3, .5, .8)), ((-1.05, 1.18, .30), (-1.38, 1.40, .92), (-.3, .5, .8))], down=[((.80, .40, .66), (.36, .14, 1.44), (-.8, .10, .4)), ((-.72, .40, .70), (-.16, .12, 1.50), (.8, .08, .3))])[P]
        for s, (e, w, f) in zip((1, -1), A):
            sh = at(.74 if not dn else .5, s * 1.35, .9); self.limb(sh, e, w, 1.35, "wax", False, 1.25); self.hand(w, f, (0, 1, -.3), 1.75, (6, 14, 18) if P in ("calm", "down") else (4, -8, -16), thumb=s, paint="wax", nails="wax", spread=.9)
            e, w = V(*e), V(*w)
            for k in range(9): g = rng.random(); q = e * (1 - g) + w * g; L = min(rng.uniform(.12, .55), q[1] - .02); self.tube("drop", [q + V(0, -.02, 0), q + V(0, -L * .6, 0), q + V(0, -L * .93, 0), q + V(0, -L, 0)], [.045, .016, .028, .004], 6, "wax")
        q = dict(calm=(.01, .86, 1.20), order=(-.56, 1.60, 1.90), down=(.10, .12, 1.62)).get(P)
        if q: self.candle(V(*q), .10, .040, True, fl=1.5)
if __name__ == "__main__": run(Veglia, "veglia")
