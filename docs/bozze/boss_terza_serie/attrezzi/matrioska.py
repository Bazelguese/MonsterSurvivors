"""LA MATRIOSKA: l'ha rimesso dentro, dove stava al sicuro. Poi ha rimesso dentro anche chi ce l'aveva messo."""
from third import *
class Matrioska(Draft):
    ATLAS = 2500; DENSITY = 125.; REACH = 2.5; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    SEAM = .47
    # profilo di una bambola alta 1: (altezza, raggio)
    YS = np.array([0, .012, .05, .14, .26, .38, .47, .55, .61, .655, .70, .76, .83, .90, .955, .985, 1.0]); RS = np.array([.20, .225, .245, .285, .310, .312, .300, .272, .236, .216, .216, .228, .226, .194, .135, .070, .001])
    def rad(self, y): return np.interp(y, self.YS, self.RS)
    def coat(self, hue, face, joy=1.0):
        """La lacca: fondo nero, fiori rossi e oro, il grembiule, e in alto il muso dipinto."""
        A = hexes(dict(red="070205 180509 380a0e 5e1113 841d17 a8432a", black="040306 0b080d 17121a 2a2230 42384a 6a5c74", gold="0e0704 291708 4f3110 7a5520 a27c38 c8a868", green="030706 091511 122820 1f4033 345a48 5f8070", blue="04050a 0b101e 151f36 263554 415273 6b7c98", rust="0c0503 241006 481f0e 703618 96562e ba8054")[hue]); B = hexes("120904 33200a 684616 94702c bc9648 dcc484"); K = hexes("030204 08060a 0f0c13 1a1620 2a2431 453d4c"); Rr = hexes("120305 340a0c 681512 982a1c bc4c30 d88860"); C = hexes("241a18 54453b 8a7a68 b4a48c d2c6ae e8dfcc")
        def f(t):
            u, y = t["U"], t["Y"]; x = np.sin(u); front = np.cos(u) > 0; s = u * self.rad(y); b = t["base"] * .76 + .10 + .26 * smooth(.55, .95, .5 + .5 * t["n"][:, 1]) * (t["mid"] > .3); R = lambda P, d=0.: ramp(P, b + d, t["r"], t["c"]); c = R(A)
            # corpo: fasce e fiori
            def flower(cx, cy, r, n=6, col=Rr, turn=0.):
                nonlocal c
                dx = np.angle(np.exp(1j * (u - cx))) * self.rad(np.full(1, cy))[0]; dy = y - cy; d = np.hypot(dx, dy); a = np.arctan2(dy, dx) + turn; pet = r * (.66 + .34 * np.abs(np.cos(a * n / 2))); c = np.where((d < pet)[:, None], R(col, .06), c); c = np.where(((d < pet) & (np.abs(np.sin(a * n / 2)) < .10))[:, None], R(col, -.25), c); c = np.where((d < r * .30)[:, None], R(B, .10), c)
            def leaf(cx, cy, l, w, ang, col=B):
                nonlocal c
                dx = np.angle(np.exp(1j * (u - cx))) * self.rad(np.full(1, cy))[0]; dy = y - cy; p = dx * np.cos(ang) + dy * np.sin(ang); q = -dx * np.sin(ang) + dy * np.cos(ang); m = (np.abs(p) < l) & (np.abs(q) < w * np.sqrt(np.maximum(1 - (p / l) ** 2, 0))); c = np.where(m[:, None], R(col, .02), c); c = np.where((m & (np.abs(q) < .0025))[:, None], R(col, -.3), c)
            body = y < .655; apron = body & front & ((s / .185) ** 2 + ((y - .30) / .30) ** 2 < 1); c = np.where(apron[:, None], R(K, .02), c); ring = body & front & (np.abs(np.sqrt((s / .185) ** 2 + ((y - .30) / .30) ** 2) - 1.0) < .035); c = np.where(ring[:, None], R(B, .05), c)
            sv = c.copy()
            for k in range(7): a = k * .9 - 2.7; leaf(a, .12 + .02 * (k % 2), .040, .012, .8); leaf(a + .25, .12, .040, .012, 2.3); flower(a + .12, .19 + .02 * (k % 2), .034, 5, B if k % 2 else Rr)
            c = np.where(apron[:, None], sv, c)
            for cx, cy, r in ((0, .285, .072), (-.30, .16, .044), (.30, .16, .044)): leaf(cx - .22, cy + .02, .052, .015, 2.5); leaf(cx + .22, cy + .02, .052, .015, .6); leaf(cx - .16, cy - .06, .045, .013, .9); leaf(cx + .16, cy - .06, .045, .013, 2.2); flower(cx, cy, r, 7 if cx == 0 else 5)
            # zampe dipinte, giunte sul grembiule
            for q in (-1, 1): d = np.hypot((s - q * .052) / .060, (y - .435) / .030); c = np.where((front & body & (d < 1))[:, None], R(C, .0), c); [c := np.where((front & (np.abs(s - q * (.022 + .020 * j)) < .0030) & (np.abs(y - .417 - .010 * (j == 1)) < .010))[:, None], V(30, 16, 14), c) for j in range(3)]
            for yy in (.035, .058, .642): c = np.where((np.abs(y - yy) < .005)[:, None], R(B, .05), c)
            # scialle e muso
            hood = y > .652; c = np.where(hood[:, None], R(K, .06), c); dots = (np.hypot(((u * 7 / np.pi) % 1 - .5) * .9, ((y * 22) % 1 - .5) * .7) < .20); c = np.where((hood & dots)[:, None], R(B, .0), c)
            oval = front & ((s / .158) ** 2 + ((y - .792) / .118) ** 2 < 1); rim = front & (np.abs(np.sqrt((s / .158) ** 2 + ((y - .792) / .118) ** 2) - 1.03) < .045); c = np.where(oval[:, None], R(C, .06), c); c = np.where(rim[:, None], R(B, .04), c)
            H = lambda cx, cy, rx, ry: front & (((np.abs(s) - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1)
            if face == 0:    # orsa: occhi chiusi, buona
                m = front & (np.abs(y - .815 + .9 * ((np.abs(s) - .062) ** 2) * 14) < .0052) & (np.abs(np.abs(s) - .062) < .034); c = np.where(m[:, None], V(24, 10, 12), c); [c := np.where((front & (np.abs(np.abs(s) - .062 - (j - 1) * .020 - (.806 - y) * (j - 1) * .4) < .0022) & (y < .808) & (y > .788 + .004 * abs(j - 1)))[:, None], V(24, 10, 12), c) for j in range(3)]
            else:
                c = np.where(H(.060, .815, .034, .024)[:, None], V(9, 4, 8), c)
            for cx in (.095,): e = ((np.abs(s) - cx) / .028) ** 2 + ((y - .765) / .022) ** 2; c = c * (1 - (.20 * np.exp(-e * .9) * front)[:, None] * V(.0, .62, .70))
            mz = front & ((s / .050) ** 2 + ((y - .765) / .034) ** 2 < 1); c = np.where(mz[:, None], R(C, .22), c); c = np.where((front & ((s / .019) ** 2 + ((y - .783) / .012) ** 2 < 1))[:, None], V(26, 10, 14), c); sm = front & (np.abs(y - .742 - 5.2 * joy * s * s) < .0040) & (np.abs(s) < .034 + .024 * abs(joy)); c = np.where((sm | (front & (np.abs(s) < .0022) & (y > .742) & (y < .775)))[:, None], V(40, 12, 14), c)
            crackle = (np.abs(noise(t["L"] * V(13, 9, 13) + t["part"][:, None] * 3.1, 21) - .5) < .007); c = np.where(crackle[:, None], c * .45, c); chip = noise(t["L"] * 10 + t["part"][:, None] * 1.7, 91) * .7 + noise(t["L"] * 30, 92) * .3 < .235; c = np.where(chip[:, None], ramp(PAL["wood"], t["base"] * .9 + .15, t["r"], t["c"]), c); return c
        return f
    HUES = ("red", "green", "gold", "blue", "rust", "red")
    def materials(self):
        d = dict(rawwood=plain("wood", .02, 1., (9, 60, 9), .25, .05), inside=lambda t: ramp(hexes("050306 0c070a 1a0f10 2c1a16 48301f"), t["base"] * .7, t["r"], t["c"]))
        for key, (hue, face, C, R, h, y0, joy) in self.dolls.items():
            def f(t, hue=hue, face=face, C=C, R=R, h=h, y0=y0, joy=joy):
                L = (t["p"] - C) @ R / h; q = dict(t); q["L"] = L; q["Y"] = L[:, 1] + y0; q["U"] = np.arctan2(L[:, 0], L[:, 2]); q["n"] = t["n"]; return self.coat(hue, face, joy)(q)
            d[key] = f
        for h in self.HUES: d["ear_" + h] = plain("jet", .04)
        d["earin"] = plain("rust" if "rust" in PAL else "rose", .1); return d
    def shell(self, C, R, h, hue, face, upper, tag, ears=True):
        """Meta' bambola. C = dove sta la cucitura (per la meta' di sopra) o il fondo (per quella di sotto)."""
        C = V(*C); y0 = self.SEAM if upper else 0.; key = "doll%s" % tag; self.dolls[key] = (hue, face, C, R, h, y0, self.joy); ys = np.concatenate([np.linspace(self.SEAM, .66, 7), np.linspace(.68, 1.0, 13)]) if upper else np.concatenate([[0, .012, .03], np.linspace(.07, self.SEAM, 11)])
        prof = [(self.rad(y) * h * (1.02 if upper and y < self.SEAM + .001 else 1.0), (y - y0) * h) for y in ys]; self.lathe("shell", C, prof, 26, key, R, density=1.15)
        if not upper: self.lathe("bottom", C, [(.001, .0), (self.rad(0) * h, .0)], 26, "rawwood", R @ np.diag([1, 1, 1.]))
        e = self.SEAM; rin = lambda y: (self.rad(y) - .022) * h; ys2 = np.linspace(e, .95, 7) if upper else np.linspace(e, .03, 7); pr = [(self.rad(e) * h * (1.02 if upper else 1.), (e - y0) * h)] + [(rin(y), (y - y0) * h) for y in ys2] + [(.001, (ys2[-1] - y0) * h)]; self.lathe("inner", C, pr[:2], 26, "rawwood", R); self.lathe("inner", C, pr[1:], 22, "inside", R)
        if upper and ears:
            for s in (-1, 1): q = C + R @ (V(s * .165, .945 - y0, -.02) * h); self.ball("ear", q, .058 * h, key, 10, 8, (1, 1, .55), R @ rot(0, 0, -s * 30)); self.ball("earin", q + R @ (V(0, .0, .022) * h), .036 * h, "earin", 8, 6, (1, 1, .45), R @ rot(0, 0, -s * 30))
    def pairs(self, C, R, h, n, gap, seed, spread=66, lean=0.):
        """Occhi nel buio della fessura."""
        rng = np.random.default_rng(seed); C = V(*C); self.lathe("dark", C, [(self.rad(.45) * h * .84, -.10 * h), (self.rad(.45) * h * .86, gap * .4 * h), (self.rad(.45) * h * .80, gap * h)], 24, "black", R)
        if n == 0: self.lathe("dark", C, [(.001, .035 * h), (self.rad(.45) * h * .92, .035 * h)], 24, "black", R); self.lathe("dark", C, [(self.rad(.45) * h * .92, .035 * h), (.001, .035 * h)], 24, "black", R)
        for i in range(n): a = np.radians((i / max(n - 1, 1) - .5) * 2 * spread); y = (rng.uniform(.18, .62)) * gap; r = self.rad(.45) * h * .90; w = V(np.sin(a), 0, np.cos(a)); k = rng.uniform(.8, 1.2); [self.eye(C + R @ (V(np.sin(a + q * .062 * k) * r, y * h, np.cos(a + q * .062 * k) * r)), R @ w, .0135 * h * k, .72, .2 * q, up=R @ V(0, 1, 0)) for q in (-1, 1)]
    def build(self):
        self.joy = 1.0; self.dolls = {}; P = self.pose; I = np.eye(3); S = self.SEAM
        if P == "calm":   # chiusa male: il coperchio e' alzato, e dalla fessura guardano in tanti
            h = 3.45; L = rot(2, -6, 0); self.shell((0, 0, 0), L, h, "red", 0, False, "a0"); top = V(0, S * h, 0); T = rot(-9, -6, 5); c = top + V(.03, .24, -.10); self.shell(c, T, h, "red", 0, True, "a1"); self.pairs(top + V(0, .0, 0), L @ rot(-3, 0, 2), h, 9, .115, 3)
        if P == "order":  # si allunga: una dentro l'altra, come un collo, e in cima resta la faccia grande
            h = 3.45; self.shell((0, 0, 0), rot(0, -10, 0), h, "red", 0, False, "a0"); c = V(0, S * h, 0); k = h; R = rot(0, -10, 0); path = [(10, -14, 6), (22, -20, 12), (32, -24, 14), (34, -26, 10)]
            c = c + V(0, -.34, .02)
            for i, (a, b, z) in enumerate(path): k *= .80; R = rot(a, b, z); self.shell(c, R, k * 1.02, self.HUES[i + 1], 1, False, "b%d" % i); c = c + R @ V(0, S * k * .80, 0)
            R = rot(24, -26, 8); c = c + R @ V(0, .10, .05); hh = 2.75; self.pairs(c - R @ V(0, .02, 0), R, hh, 7, .11, 5); self.shell(c + R @ V(0, .26, -.10), R @ rot(-12, 0, 0), hh, "red", 0, True, "a1")
        if P == "split":  # tutte fuori, tutte aperte. In mezzo la piu' piccola: intera, vera
            rng = np.random.default_rng(2)
            for i, (x, z, h, hue, ay) in enumerate(((-.95, -.95, 3.30, "red", 10), (1.02, -.80, 2.80, "green", -12), (-2.02, .10, 2.15, "gold", 24), (2.05, .28, 1.75, "blue", -26), (-1.28, 1.02, 1.30, "rust", 16), (1.22, 1.18, 1.02, "red", -16))):
                self.joy = (1.0, .75, .5, .25, 0., -.35)[i]; R = rot(0, -ay * .6 - 6, 0); self.shell((x, 0, z), R, h, hue, 1, False, "s%d" % i); up = .20 * h ** .5; T = R @ rot(-13, 0, (-1) ** i * 9); c = V(x, S * h + up, z - .05 * h); self.shell(c, T, h, hue, 1, True, "t%d" % i); self.pairs((x, S * h, z), R, h, (6, 5, 4, 3, 2, 2)[i], .10 + .02 * (i > 2), i + 1, 46)
                for q in (-1, 1): yy = .815; r = self.rad(yy) * h; a = q * .060 / self.rad(yy); self.eye(c + T @ V(np.sin(a) * r, (yy - S) * h, np.cos(a) * r), T @ V(np.sin(a), .05, np.cos(a)), .0125 * h, .9, .1 * q, up=T @ V(0, 1, 0))
            c = V(.0, .0, 1.55); h = .62; self.dolls["tiny"] = ("rust", 0, c, rot(0, -6, 0), h, 0., -1.1); self.lathe("shell", c, [(self.rad(y) * h * 1.05, y * h) for y in self.YS], 18, "tiny", rot(0, -6, 0), density=2.2)
            for s in (-1, 1): self.ball("ear", c + rot(0, -6, 0) @ (V(s * .165, .945, -.02) * h), .062 * h, "tiny", 8, 6, (1, 1, .55), density=2.)
        if P == "down":
            h = 3.45; R = rot(0, 24, 0) @ rot(0, 0, 90); self.shell((-.25, .98, -.75), rot(0, -28, 0) @ rot(62, 0, 14), h, "red", 0, True, "a1"); Rb = rot(0, 28, 0) @ rot(84, 0, 0); self.shell((1.30, 1.02, -1.35), Rb, h, "red", 0, False, "a0"); self.pairs(V(1.30, 1.02, -1.35) + Rb @ V(0, S * h * .93, 0), Rb, h, 0, .02, 3)
            for i, (rr, a, y, sz) in enumerate(((.0, 0, 0, .046), (.42, 60, 0, .030), (.45, 190, 0, .034), (.50, 300, 0, .028), (.62, 120, 0, .026), (.60, 245, 0, .026))): q = V(1.30, 1.02, -1.35) + Rb @ V(np.cos(np.radians(a)) * rr, S * h * .93 + .15, np.sin(np.radians(a)) * rr); [self.eye(q + V(s * sz * 2.1, 0, .0), Rb @ V(0, 1, 0), sz, .7, .2 * s) for s in (-1, 1)]
            for i, (x, z, hh, hue, a, b) in enumerate(((-1.95, .55, 1.9, "green", 86, 30), (.35, 1.45, 1.5, "gold", 88, -50), (-.75, 1.75, 1.1, "blue", 88, 70), (1.75, 1.35, .85, "rust", 88, 20))): R = rot(0, b, 0) @ rot(a, 0, 0); y = self.rad(.3) * hh; self.shell((x, y, z), R, hh, hue, 1, False, "d%d" % i); self.shell(V(x, y, z) + R @ V(0, S * hh + .02, 0), R @ rot(4, 0, 3), hh, hue, 1, True, "e%d" % i)
if __name__ == "__main__": run(Matrioska, "matrioska")
