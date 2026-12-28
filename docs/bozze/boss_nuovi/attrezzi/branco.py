"""IL BRANCO: cinque bestie, un nodo solo. In mezzo c'e' ancora il braccio che teneva i guinzagli."""
from kit import *
DOG = [hexes(x) for x in ("090504 1b0e0a 331a12 52291b 774130 a06850", "060506 110f10 201c1d 342e2f 504748 746a68", "0a0705 1d140e 382619 573d29 7d5b40 a88464", "050404 0d0a0a 181313 281f1e 3d302d 5b4a44", "0a0504 220f0b 40180f 622718 8a3f29 b26650")]
class Branco(Draft):
    ATLAS = 1900; DENSITY = 120.0; REACH = 2.3
    BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def pelt(p):
            def f(t):
                col = fur(DOG[p], .04, (26, 26, 26), .55)(t); q = t['p'] - V(0, .86, 0); d = np.hypot(q[:, 0], q[:, 2]); m = noise(t["p"] * 6.5 + p * 9, 71) * .62 + .16 + .50 * smooth(.95, .28, d) - .16 * smooth(.95, 1.2, d); col = np.where((m > .66)[:, None], skin("mask", .4, .15)(t), col); return np.where((m > .70)[:, None], flesh(t), col)
            return f
        d = {"p%d" % i: pelt(i) for i in range(5)}; d.update(tail=fur(DOG[3], .05, (30, 30, 30), .5), strap=lambda t: ramp(PAL["leather"], t["base"] * .95 + .05, t["r"], t["c"]), snout=lambda t: ramp(PAL["mask"], t["base"] * .75, t["r"], t["c"]) * V(.9, .72, .70), nose=lambda t: ramp(PAL["wool"], t["base"] + .2, t["r"], t["c"]), mouth=lambda t: ramp(PAL["flesh"], t["base"] * .55, t["r"], t["c"]), man=skin("pale", .7, .16), manf=finger("pale", .16), sleevec=cloth("cloth", "cloth", 0))
        return d
    def dog(self, k, hip, yaw, pitch=0.0, k_=1.0, jaw=20, turn=0, nod=0, roll=0, front=None, drop=None, hind=True, stretch=1.0, neck=1.0):
        """Una bestia: parte dal nodo (hip) e tira verso yaw."""
        Y = rot(0, yaw, 0) @ rot(-pitch, 0, 0) @ rot(0, 0, roll); T = lambda x, y, z: hip + Y @ (V(x, y, z) * k_); pt = "p%d" % k; r = lambda *a: np.array(a) * k_; fr = (Y @ V(1, 0, 0), Y @ V(0, 1, 0))
        body = curve([T(0, 0, -.05), T(0, .05, .22 * stretch), T(0, .02, .50 * stretch), T(0, -.02, .74 * stretch), T(0, .04, .94 * stretch)], 11); self.tube("body", body, r(.24, .24, .215, .180, .172, .195, .235, .262, .262, .22, .14), 10, pt, flat=1.22, frame=fr, bump=.06, seed=k)
        for i in range(8): z = .10 + .10 * i; c = T(0, .20 + .03 * np.sin(i), z * stretch); self.tube("spine", [c, c + Y @ V(0, .075, -.04) * k_], r(.034, .003), 4, "bone")
        for s in (-1, 1):
            for i in range(4): z = (.50 + .085 * i) * stretch; self.tube("rib", [T(s * .185, .12, z), T(s * .222, -.02, z + .02), T(s * .185, -.16, z + .03)], r(.010, .018, .008), 4, "snout")
        N = Y @ rot(0, turn, 0); hd = T(0, .30 * neck, (.94 + .30 * neck) * stretch) + (N - Y) @ V(0, .0, .22) * k_; H = N @ rot(nod, 0, roll * .3); Q = lambda x, y, z: hd + H @ (V(x, y, z) * k_)
        self.tube("neck", curve([T(0, .02, .78 * stretch), T(0, .16 * neck, .98 * stretch), Q(0, -.02, -.14), Q(0, .01, -.02)], 7), r(.20, .185, .165, .145, .125, .120, .11), 9, pt, bump=.07, seed=k + 5)
        for i in range(12):     # pelo ritto sul collo
            f = i / 11; c = T(0, .16, .72 * stretch) * (1 - f) + Q(0, .09, -.08) * f + Y @ V((i % 3 - 1) * .045, 0, 0) * k_; self.both("hackle", [[c - fr[0] * .035 * k_, c + fr[0] * .035 * k_], [c + Y @ V(0, .15, -.10) * k_, c + Y @ V(0, .15, -.10) * k_ + fr[0] * .004]], pt)
        ff = (H @ V(1, 0, 0), H @ V(0, 1, 0)); self.tube("skull", [Q(0, .0, -.13), Q(0, .03, -.06), Q(0, .04, .03), Q(0, .015, .12), Q(0, -.005, .20), Q(0, -.012, .32), Q(0, -.018, .41), Q(0, -.025, .435)], r(.05, .118, .128, .102, .070, .056, .048, .012), 10, pt, flat=.82, frame=ff)
        self.tube("lipline", [Q(0, -.035, .10), Q(0, -.040, .22), Q(0, -.040, .33), Q(0, -.035, .405)], r(.072, .062, .053, .035), 8, "snout", flat=.42, frame=ff); self.ball("nose", Q(0, .012, .425), .030 * k_, "nose", 7, 5)
        J = H @ rot(jaw, 0, 0); hj = Q(0, -.055, .02); U = lambda x, y, z: hj + J @ (V(x, y, z) * k_); jf = (J @ V(1, 0, 0), J @ V(0, 1, 0)); self.tube("jaw", [U(0, .01, -.06), U(0, -.012, .05), U(0, -.02, .18), U(0, -.012, .31), U(0, -.004, .36)], r(.060, .066, .050, .036, .010), 8, "snout", flat=.52, frame=jf); self.tube("tongue", [U(0, .02, .04), U(0, .022, .18), U(0, .015, .29), U(.02, -.02, .36)], r(.040, .036, .032, .008), 6, "mouth", flat=.32, frame=jf)
        for s in (-1, 1):
            for i in range(6):
                z = .15 + .046 * i; big = i == 5; self.fang(Q(s * (.054 - .003 * i), -.050, z), H @ V(0, -1, .05), .020 * k_, (.10 if big else .042 + .006 * (i % 2)) * k_, H @ V(0, 0, -.012)); self.fang(U(s * (.046 - .003 * i), .008, z - .01), J @ V(0, 1, .05), .018 * k_, (.085 if big else .038) * k_, J @ V(0, 0, -.01))
            self.eye(Q(s * .072, .058, .118), H @ V(s * .55, .22, 1), .036 * k_, .66, .45 * s, up=H @ V(0, 1, 0))
            e = Q(s * .085, .10, -.03); self.both("ear", [[e - H @ V(.035, 0, 0) * k_, e + H @ V(.035, 0, -.03) * k_], [e + H @ V(s * .06 - .02, .11, -.06) * k_, e + H @ V(s * .06 + .035, .10, -.09) * k_], [e + H @ V(s * .10, .19, -.13) * k_, e + H @ V(s * .105, .188, -.13) * k_]], pt)
        self.bleed(Q(0, -.05, .33), .10 * k_, 2.6, 1.0)
        # collare
        c0 = T(0, .16 * neck, 1.0 * stretch) * .45 + Q(0, .0, -.12) * .55; ax = unit(Q(0, 0, -.05) - T(0, .1, .86 * stretch)); a = unit(np.cross(ax, V(0, 1, .01))); b = np.cross(ax, a); self.tube("collar", [c0 + (a * np.cos(x) + b * np.sin(x)) * .162 * k_ for x in np.linspace(0, 2 * np.pi, 13)], .023 * k_, 5, "strap", flat=1.7); self.leash_at.append(c0 - ax * .02 + V(0, .15, 0) * k_)
        # zampe
        def leg(sh, foot, bend, big=1.0):
            sh, foot = V(*sh), V(*foot); foot[1] = max(foot[1], .05); mid = (sh + foot) / 2 + bend; an = foot + (mid - foot) * .34 + V(0, .02, 0); self.tube("leg", curve([sh, (sh + mid) / 2 + bend * .3, mid, (mid + an) / 2 - bend * .12, an, foot], 9), r(.115, .110, .080, .058, .050, .042, .038, .036, .040) * big, 7, pt, bump=.05); d = unit(V(foot[0] - hip[0], 0, foot[2] - hip[2])); sd = np.cross(V(0, 1, 0), d)
            for q in (-1, 0, 1): t0 = foot + sd * q * .030 * k_; self.tube("toe", [t0 + V(0, .012, 0), t0 + d * .07 * k_ + sd * q * .012 + V(0, .012, 0), t0 + d * .115 * k_ + sd * q * .016 + V(0, -.012, 0)], r(.030, .026, .006), 5, pt); self.tube("claw", [t0 + d * .10 * k_ + sd * q * .015 + V(0, .0, 0), t0 + d * .16 * k_ + sd * q * .02 + V(0, -.035, 0)], r(.013, .001), 4, "nose")
        F = front or [(.20, None, 1.02), (-.20, None, .84)]
        for x, y, z in F:
            s = 1 if x > 0 else -1; sh = T(s * .17, -.06, .82 * stretch); g = T(x, 0, z * stretch); ft = V(g[0], .05, g[2]) if y is None else T(x, y, z * stretch); leg(sh, ft, Y @ V(s * .05, .02, -.13) * k_)
        if hind:
            for s in (-1, 1): sh = T(s * .14, -.04, .04); g = T(s * .24, 0, .10 + .16 * (s > 0)); leg(sh, V(g[0], .05, g[2]), Y @ V(s * .06, .02, .17) * k_, 1.1)
        return hd
    def build(self):
        P = self.pose; self.leash_at = []; C = V(0, .86, 0)
        if P == "calm":
            self.dog(0, C, -4, -2, 1.12, 26, 6, 10); self.dog(1, C + V(.10, .02, -.02), 72, 4, 1.0, 14, -34, 4); self.dog(2, C + V(-.10, 0, -.02), -70, -2, 1.02, 34, 36, 14); self.dog(3, C + V(.06, .04, -.10), 142, 6, .95, 10, 30, 0); self.dog(4, C + V(-.06, .02, -.10), -140, 0, .98, 18, -28, 6)
        elif P == "order":      # quella davanti parte, le altre vengono trascinate
            self.dog(0, C + V(0, .10, .10), -2, 16, 1.16, 58, 0, 8, front=[(.24, -.20, 1.30), (-.26, -.02, 1.36)], stretch=1.16); self.dog(1, C + V(.12, .05, 0), 58, 6, 1.0, 40, -40, 6); self.dog(2, C + V(-.12, 0, 0), -58, 4, 1.02, 46, 42, 8); self.dog(3, C + V(.06, .04, -.10), 142, 10, .95, 24, 20, -10); self.dog(4, C + V(-.06, .02, -.10), -140, 8, .98, 30, -20, -10)
        elif P == "split":      # si azzannano fra loro
            self.dog(0, C + V(0, .14, .04), 10, 34, 1.12, 52, -20, -16, front=[(.26, -.20, 1.10), (-.24, .04, 1.18)]); self.dog(1, C + V(.10, .02, -.02), 62, 10, 1.02, 50, -88, 10); self.dog(2, C + V(-.10, 0, -.02), -62, 4, 1.04, 54, 92, 4); self.dog(3, C + V(.06, .10, -.10), 138, 30, .97, 46, 50, -10, front=[(.24, -.25, 1.0), (-.24, -.1, 1.1)]); self.dog(4, C + V(-.06, .02, -.10), -140, 6, .98, 50, -90, 6)
        else:
            C = V(0, .30, 0); self.dog(0, C, -6, -3, 1.12, 30, 20, 16, 14, front=[(.34, None, 1.30), (-.40, None, 1.20)], hind=False, neck=.1); self.dog(1, C, 72, -3, 1.0, 22, 20, 14, -30, front=[(.30, None, 1.2), (-.2, None, 1.3)], hind=False, neck=.1); self.dog(2, C, -74, -3, 1.02, 34, -26, 14, 26, front=[(.30, None, 1.2), (-.34, None, 1.22)], hind=False, neck=.1); self.dog(3, C, 142, -3, .95, 20, 10, 14, 20, front=[(.3, None, 1.2), (-.3, None, 1.1)], hind=False, neck=.1); self.dog(4, C, -140, -3, .98, 26, -10, 14, -20, front=[(.3, None, 1.2), (-.3, None, 1.1)], hind=False, neck=.1)
        # il nodo: groppe fuse, code e guinzagli
        top = C + V(0, .22 if P != "down" else .16, 0); self.ball("knot", C + V(0, .04, 0), (.34, .30, .34), "flesh", 12, 8); rng = np.random.default_rng(3)
        for i in range(9):
            a = i * 2.4; pts = [top + V(np.cos(a + q * 1.5) * (.40 - .035 * q), -.12 + .075 * q + .05 * np.sin(q * 2 + i), np.sin(a + q * 1.5) * (.40 - .035 * q)) for q in range(6)]; self.tube("tail", curve(pts, 12), np.linspace(.070, .026, 12), 6, "tail" if i % 3 else "p%d" % (i % 5), bump=.12, seed=i)
        # il braccio
        lean = dict(calm=V(.06, 0, .05), order=V(.02, -.04, .42), split=V(.10, .06, -.16), down=V(.30, -.24, .42))[P]; b = top + V(0, -.02, 0); el = b + V(0, .30, 0) + lean * .4; w = b + V(0, .72, 0) + lean; self.tube("arm", curve([b, el, (el + w) / 2 + lean * .12, w], 9), [.135, .125, .118, .115, .108, .094, .080, .066, .060], 9, "man", flat=.88, bump=.05); self.tube("bite", [b + V(0, .02, 0), b + V(0, .10, 0), b + V(0, .17, 0)], [.18, .165, .115], 10, "flesh", bump=.28, seed=4); self.bleed(b + V(0, .16, .05), .24, 2.5, 1.2)
        n = 11; self.both("cuffrag", [[el + V(np.cos(x), 0, np.sin(x)) * .135 + V(0, .10, 0) for x in np.linspace(0, 2 * np.pi, n)], [el + V(np.cos(x), 0, np.sin(x)) * .165 + V(0, -.10 - .16 * rng.random(), 0) for x in np.linspace(0, 2 * np.pi, n)]], "sleevec")
        d = unit(w - el); fist = P != "down"
        if P == "order": self.hand(w, d + V(0, .1, .7), V(0, 1, -.2), 1.75, curls=[(-4, -8, -10), (-75, -165, -235), (-75, -165, -235), (-75, -165, -235), (-35, -80, -110)], thumb=1, paint="man", nails="manf"); d = unit(d + V(0, .1, .7))
        elif fist: self.hand(w, d, V(.1, 0, 1), 1.75, curls=[(-72, -160, -235)] * 4 + [(-35, -85, -120)], thumb=1, paint="man", nails="manf")
        else: self.hand(w, d + V(.2, -.5, .3), V(0, -1, .5), 1.75, (10, 26, 44), thumb=1, paint="man", nails="manf", spread=1.4)
        g = w + d * .22 + (V(0, 0, .05) if fist else V(.05, -.1, .05))
        for i, q in enumerate(self.leash_at):
            tight = dict(calm=.10, order=.02, split=.16, down=.30)[P]; brk = P == "split" and i in (1, 4)
            if P == "down": q0 = V(w[0], .10, w[2]) + V(.10 * i - .2, 0, .15); pts = curve([q, q * .6 + q0 * .4 + V(0, -.10, 0), V(q0[0], .03, q0[2])], 9); pts[:, 1] = np.maximum(pts[:, 1], .02)
            elif brk: pts = curve([g, g * .75 + q * .25 + V(0, -.05, 0), g * .62 + q * .38 + V(0, -.32, 0)], 7)
            else: pts = curve([q, (q + g) / 2 + V(0, -tight, 0), g], 9)
            self.tube("leash", pts, .017, 5, "strap", flat=.6)
        if fist: self.tube("wrapped", [g + rot(0, 0, 0) @ (V(np.cos(x) * .115, (x / 12.6 - .5) * .10, np.sin(x) * .085)) for x in np.linspace(0, 12.6, 22)], .016, 4, "strap", flat=.6)
if __name__ == "__main__": run(Branco, "branco")
