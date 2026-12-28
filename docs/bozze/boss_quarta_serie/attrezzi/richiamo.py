"""IL RICHIAMO: l'ha chiamata cosi' a lungo che la bocca non si chiude piu'. Qualcuno, da dentro, ha risposto."""
from wrong import *
class Richiamo(Draft):
    ATLAS = 2100; DENSITY = 120.; REACH = 2.4; POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def cheek(t):   # pelle tirata: fibre che vanno dal labbro alla nuca, piu' sottile al centro
            f = np.abs(np.sin(t["u"] * 74 + 3 * noise(t["p"] * 6, 9))); x = t["base"] * .95 + .16 * (f - .5) - .02; return ramp(PAL["livid"], x - .10 * smooth(.5, 1, t["v"]) - .12 * (f < .25), t["r"], t["c"])
        return dict(capped=hide("char", .2, .10), cheek=cheek, face=self.face_paint("livid", -.02), arm=arm("livid", .34), hand=hide("livid", .3, .14), finger=finger("livid", .2), coat=worn("char", "mud", .03), pale=hide("ivory", .2, .0), palefinger=finger("ivory", .10), palearm=arm("ivory", .25), neckp=hide("livid", .4))
    def build(self):
        P = self.pose
        C, wy, W, H, tilt = dict(calm=(V(0, 2.16, .42), V(0, -.02, 1), .44, 1.18, 0), order=(V(-.05, 2.05, 1.30), V(-.05, -.10, 1), .62, .98, 0), split=(V(0, 2.25, .55), V(0, .05, 1), .86, 1.46, 0), down=(V(.0, .74, .95), V(0, .10, 1), .92, .66, 0))[P]
        w = unit(wy); u = unit(V(0, 1, 0) - w * w[1]); s = np.cross(u, w)
        def ring(a):
            r = np.radians(a); x, y = np.sin(r), np.cos(r); return C + s * (x * W * (1 - .30 * y) + .035 * np.sin(3 * r + 1) + .05 * (y < 0) * y) + u * y * H + w * (.10 * y * y - .10 * x * x - .05 * max(-y, 0))
        back = dict(calm=V(0, 2.95, -.40), order=V(0, 2.6, -.35), split=V(0, 2.95, -.55), down=V(0, .75, -.35))[P]
        self.maw(C, ring, .95, w, "torn", "cheek", back, 46, (.090, .15), (56, 124), .034, 6, n=34)
        # gengive e denti in seconda fila, piu' piccoli
        for i in range(26):
            a = 360 * (i + .5) / 26
            if 48 < a % 180 < 132: continue
            p = ring(a) * .86 + C * .14 - w * .16; self.tooth(p, unit(C - p), unit(ring(a + 3) - ring(a - 3)), .085, .12)
        for sd in (-1, 1):
            for j in range(5): a0, a1 = 52 + 7 * j, 128 - 6 * j; p, q = ring(sd * a0), ring(sd * a1); k = .10 + .09 * j; self.sinew(p * (1 - k * .5) + C * k * .5 - w * .03, q * (1 - k * .6) + C * k * .6 - w * .04, 2, .013, .018, "torn", j + 9 * sd + 20)
        # la testa, buttata indietro sopra il labbro
        K = 2.55 if P != "down" else 2.4; top = ring(0); R = np.stack([s, u, w], 1) @ rot(dict(calm=-20, order=-14, split=-38, down=-24)[P], 0, dict(calm=4, order=-5, split=-3, down=9)[P]); h = top + u * .036 * K - w * .074 * K; clip = lambda q: V(q[0], max(q[1], -.034), q[2])
        self.head(h, R, K, jaw=0, gaunt=1.5, hollow=1.4, nose=1.0, warp=clip); self.face_eyes(.0125, .8, .22)
        for sd in (-1, 1): self.hair([self.P((sd * x, .10 - .03 * abs(x) * 20, -.03 - .02 * j)) for j, x in enumerate((.02, .05, .07, .06, .05))], [self.P((sd * (x + .05), -.22 - .05 * j, -.14)) for j, x in enumerate((.02, .05, .07, .06, .05))], w=.055, seed=5 + sd)
        # corpo sottile, piegato indietro dal peso della bocca
        if P == "down": T = Trunk([(0, .25, -1.7), (0, .45, -1.3), (0, .70, -.8), (0, .85, -.4)], [.30, .32, .42, .36], [.24, .24, .28, .28])
        else: T = Trunk([(0, 1.55, -.30), (0, 1.95, -.42), (0, 2.45, -.55), (0, 2.85, -.48), (0, 3.05, -.30)], [.32, .30, .46, .52, .22], [.24, .22, .28, .28, .18])
        self.trunk(T, "coat", 18, None, 14); self.spine(T, .15, .95, 9, .040, "bone", 1.0, .10)
        if P != "down":
            n = 22; top_ = [T.at(.22, a, 1.12) for a in np.linspace(30, 330, n)]; low = [V(np.sin(np.radians(a)) * .85, .22, np.cos(np.radians(a)) * .62 - .30) for a in np.linspace(30, 330, n)]; self.cloth("coat", top_, low, 9, .30, 9, "coat", fold=.07, bulge=.05, center=(0, -.3))
            for sd in (-1, 1): self.leg(T.at(.03, sd * 90, .6), (sd * .52, .92, .16 if sd > 0 else .02), (sd * .42, .10, -.18 + .1 * sd), 1.45, way=(sd * .3, 0, 1), size=1.6)
        # le mani a imbuto ai lati della bocca
        for sd in (-1, 1):
            sh = T.at(.80 if P != "down" else .9, sd * 88, .95); self.ball("shoulder", sh, .16, "coat", 8, 6)
            if P == "order" and sd < 0: e, wr, f, up = V(-1.25, 2.6, .9), V(-1.25, 2.35, 2.05), V(.12, -.08, 1), V(0, 1, .1)
            elif P == "down": e, wr, f, up = V(sd * 1.55, 1.15, .1), V(sd * 1.62, .08, 1.0), V(sd * .25, 0, 1), V(0, 1, .1)
            else: a = 90; q = ring(sd * a); e = V(sd * (1.42 if P == "calm" else 1.72), 1.55 if P == "calm" else 1.9, .05); wr = q + V(sd * .34, -.50, .02); f, up = unit(V(-sd * .12, 1, .38)), unit(V(sd * 1, .1, -.45))
            self.limb(sh, e, wr, 1.45, spike=.12); fl = 0 if P == "down" else None; self.hand(wr, f, up, 2.15, (8, -16, -26) if P != "down" else (14, -26, -36), floor=fl, thumb=sd if P != "calm" else sd, spread=.9, long=1.15)
        # sotto meta' vita: da dentro escono le mani di chi ha risposto
        if P in ("split", "down"):
            deep0 = C - w * .7; AN = ((-74, 1.0, 0), (-52, .95, 1), (-14, .98, 1), (38, 1.0, 0), (84, 1.02, 1), (103, .96, 0), (158, 1.02, 1), (222, 1.02, 0), (262, 1.0, 1)) if P == "split" else ((-70, 1.0, 0), (75, 1.0, 1), (160, 1.0, 0), (205, 1.0, 1))
            for i, (a, k, z) in enumerate(AN):   # aggrappate al labbro
                deep = deep0 + s * .16 * np.sin(i * 2.4) + u * .30 * np.cos(i * 1.7); q = C + (ring(a) - C) * .80 + w * .10; o = unit(ring(a) - C); el = deep * .45 + (C + (ring(a) - C) * .55) * .55 + w * .05; self.limb(deep + o * .1, el, q - w * .02, .95, "palearm", spike=.08); self.hand(q - w * .02, unit(o + w * .42), unit(w - o * .4), 1.35, (6, -52, -62), thumb=1 if z else -1, paint="pale", nails="palefinger", long=1.1)
            if P == "split":
                for x, y, z, k in ((-.34, -.25, 1.15, 1.5), (.26, .10, 1.45, 1.6), (.02, -.62, 1.0, 1.4)): q = C + s * x + u * y + w * z; self.limb(deep0, C + s * x * .7 + u * (y + .18) + w * .40, q, 1.1, "palearm", spike=.10); self.hand(q, unit(w + s * x * .3 - u * .12), u, k, (10, -14, -22), thumb=1 if x > 0 else -1, paint="pale", nails="palefinger", spread=1.3, long=1.15)
            for i, (x, y) in enumerate(((-.30, .55), (.18, .62), (.42, .28), (-.48, .12), (.05, .30), (.30, -.42), (-.22, -.10)) if P == "split" else ((-.35, .15), (.30, .20), (.02, .02))): c = C + s * x + u * y - w * (.42 + .05 * (i % 3)); [self.eye(c + s * q * .055, w, .034, .75, .2 * q) for q in (-1, 1)]
        self.scarf(T.c[-2] if P == "down" else V(0, 2.92, -.42), rot(18, 0, 0), .30, .07, [((-.25, 2.85, -.62), (-.75, 1.55, -.85), .10)] if P != "down" else [])
if __name__ == "__main__": run(Richiamo, "richiamo")
