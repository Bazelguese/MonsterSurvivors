"""IL CAPOFILA: guidava la fila e non si e' mai voltato. Alla fine ha imparato a guardare la schiena."""
from wrong import *
AN = anatomy(chest=(.36, .80), ribs=.045, waste=.22, blades=.20, groove=.07, hip=.06)
class Capofila(Draft):
    ATLAS = 2200; DENSITY = 120.; REACH = 2.4; POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def crease(t, col):   # sotto le scapole due pieghe: palpebre chiuse
            a = t["u"] * 360; b = np.abs(180 - a); v = t["v"]; k = np.exp(-((v - .655 - .0009 * (b - 38)) / .016) ** 2) * np.exp(-((b - 38) / 17) ** 4); return col * (1 - .75 * k)[:, None]
        return dict(capped=hide("ash", .2, .10), back=fleshed("ash", AN, 2.8, -.02, .35, crease), arm=arm("ash", .34), hand=hide("ash", .3, .12), finger=finger("ash", .18), gown=worn("night", "night", .0), plate=plain("bone", -.10, 1., (30, 12, 30), .25), neckp=hide("ash", .3))
    def build(self):
        P = self.pose; n = dict(calm=0., order=.42, split=.30, down=0.)[P]
        if P == "down": T = Trunk([(0, .55, -.95), (0, .85, -.62), (0, 1.12, -.10), (0, 1.02, .50), (0, .72, .98), (0, .50, 1.22)], [.38, .30, .50, .66, .46, .15], [.30, .24, .34, .36, .26, .13], (1, 0, 0))
        else: T = Trunk([(0, 1.42, -.12), (0, 1.80, -.02), (0, 2.35, .10 + n * .35), (0, 2.88, .12 + n), (0, 3.20, -.10 + n), (0, 3.34, -.34 + n)], [.36, .29, .50, .68, .44, .15], [.28, .23, .34, .36, .26, .13], (-1, 0, 0))
        self.trunk(T, "back", 40, AN, 64, density=1.7)
        fr = lambda v, a: (T.at(v, a, 1.0), T.way(v, a), -T.pick(T.s, v)); up = lambda v: unit(T.pick(T.c, v + .05) - T.pick(T.c, v - .05))
        if P in ("calm", "order"):
            for s in (-1, 1): p, w, x = fr(.655, 180 + s * 38); self.eye(p + w * .055, w, .070, .16, s * -.16, up=up(.655))
        else:   # la schiena si apre lungo la spina: le costole erano denti
            big = P == "split"; v0 = .47; p, w, x = fr(v0, 180); y = up(v0); y = unit(y - w * (w @ y)); W, H = (.34, .80) if big else (.24, .56); C = p + w * .02; bend = lambda a: -.10 * np.cos(np.radians(a)) ** 2; self.gash(C, x, y, w, W, H, .45, n=34, lip=.040, prof=bend)
            for i in range(9):
                f = (i / 8 - .5) * 1.72; hw = W * np.sqrt(max(1 - f * f, .06)); 
                for s in (-1, 1):
                    o = C + y * (f * H + .03 * s) + x * s * hw * 1.02 - w * .06; out = .40 * (1 - .4 * f * f) if big else .26; self.tube("ribtooth", curve([o - x * s * .02 - w * .12, o + x * s * .10 + w * out * .45, o + x * s * .02 + w * out * .95, o - x * s * hw * .55 + w * out * 1.15 - y * .05], 8), .034 * np.array([1.2, 1.15, 1.05, .95, .8, .6, .35, .06]), 6, "bone")
            for s in (-1, 1):   # le scapole si alzano come ali
                p2, w2, _ = fr(.70, 180 + s * 40); y2 = up(.70); o = x * (1 if (p2 - C) @ x > 0 else -1); L = .74 if big else .46
                a = p2 - w2 * .05; tip = a + o * .36 * L / .74 + w2 * L * .75 + y2 * L * .55; lo = a - y2 * .34 + o * .12; hi = a + y2 * .22 + o * .10; rim = [lo, lo * .5 + tip * .5 + w2 * .08, tip, hi * .5 + tip * .5 + y2 * .06, hi]; base = [a - y2 * .20 - o * .05, a - y2 * .08, a, a + y2 * .06, a + y2 * .14 - o * .05]
                self.both("plate", [[b * (1 - k) + r * k for b, r in zip(base, rim)] for k in (0, .5, 1)], "plate"); self.tube("plate", curve(rim, 14), .028, 5, "plate"); self.eye(p2 + w2 * .075 - y2 * .12 - o * .05, unit(w2 + V(0, 0, .3 if P == "split" else .7)), .105, .42, s * -.35, up=y2)
        # la testa: un'ombra di capelli, china dall'altra parte. Non gli serve piu'
        e = T.c[-1]; hd = e + (V(0, .10, -.30) if P in ("calm", "order") else V(.26, -.10, -.36) if P == "split" else V(0, -.16, .34)); self.tube("neck", curve([e - V(0, .04, 0), (e + hd) / 2 + V(0, .05, 0), hd], 6), [.145, .12, .11, .11, .11, .10], 8, "neckp"); self.ball("skull", hd, .215, "hairs", 10, 7, (.9, 1.15, 1.05)); rng = np.random.default_rng(3); fl = dict(calm=1.05, order=1.15, split=1.2, down=.03)[P]
        for k in range(46):
            a = rng.uniform(-np.pi, np.pi); o = V(np.sin(a) * .20, rng.uniform(-.05, .20), np.cos(a) * .21); z = V(np.sin(a) * .30, fl + rng.uniform(-.25, .35), hd[2] - .10 - abs(np.cos(a)) * .30) if P != "down" else V(hd[0] + np.sin(a) * .7, .03, hd[2] + .1 + rng.random() * .8); self.hair([hd + o], [V(hd[0] + z[0], z[1], z[2]) if P != "down" else z], w=.055, seed=k, wave=.05)
        A = dict(calm=[((1.12, 2.28, .50), (1.04, 1.06, .50), (.03, -1, .12)), ((-1.10, 2.30, .48), (-1.12, 1.02, .42), (-.04, -1, .10))], order=[((1.05, 2.1, .75), (.98, .10, .95), (.1, -.1, 1)), ((-1.20, 2.75, 1.15), (-.80, 2.35, 2.55), (.10, .05, 1))],
            split=[((1.62, 2.45, .85), (1.70, .10, 1.45), (.25, -.05, 1)), ((-1.62, 2.50, .85), (-1.78, .10, 1.35), (-.25, -.05, 1))], down=[((1.35, .95, .80), (1.40, .08, 1.80), (.0, 0, 1)), ((-1.30, .85, .45), (-1.85, .08, 1.25), (-.6, 0, 1))])[P]
        for s, (el, wr, f) in zip((1, -1), A):
            sh = T.at(.815, 180 + s * (84 if P != "down" else -84), .96); self.ball("shoulder", sh, .155, "arm", 9, 6); self.limb(sh, el, wr, 1.6, thick=.92, spike=.10); gr = wr[1] < .2; self.hand(wr, f, (0, 1, .15) if P != "calm" else (0, .15, 1), 1.95, (14, -26, -36) if gr else (4, -12, -18) if P == "calm" else (22, -14, -20), floor=0 if gr else None, thumb=s, spread=1.0, long=1.25)
        n_ = 30
        if P != "down": A_ = np.linspace(0, 360, n_); top = [T.at(.13, a, 1.10) for a in A_]; low = [V(-np.sin(np.radians(a)) * .66, .02, -np.cos(np.radians(a)) * .62 + .02) for a in A_]; self.cloth("gown", top, low, 12, .14, 5, "gown", fold=.065, bulge=.03, density=1.1)
        else: top = [T.at(.16, a, 1.08) for a in np.linspace(60, 300, 18)]; low = [V((j / 17 - .5) * 2.1, .03, -2.0 + .3 * np.sin(j)) for j in range(18)]; self.cloth("gown", top, low, 9, .15, 5, "gown", fold=.06, bulge=.10)
        self.strap([T.at(.15, a, 1.12) for a in np.linspace(0, 360, 25)], .040); b = T.at(.15, 180, 1.12); y = .05
        rope = curve([b, b + V(.04, -.6, .22), V(.18, .35, .95), V(.30, y, 1.4), V(-.05, y, 1.9), V(.35, y, 2.45), V(.10, y, 2.9)] if P != "down" else [b, V(.6, .3, -.3), V(1.1, y, -.6), V(1.5, y, .0), V(1.2, y, .7)], 34); self.strap(rope, .030)
        for i in (19, 26, 33): self.ring(rope[i] + V(.19, .05, 0), rot(90, i * 31, 0) @ rot(0, 12, 0), .19, .030, 0, 360, 16, "iron")
if __name__ == "__main__": run(Capofila, "capofila")
