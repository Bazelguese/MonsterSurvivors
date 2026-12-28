"""LA CONCIATRICE: una falena senza pelle. Le ali sono le pelli delle creature che ha tenuto."""
from kit import *
# i mantelli delle creature: gli otto elementi del gioco, spenti dalla concia
PELT = [hexes(x) for x in ("140604 34110a 5e2413 8a3d20 b0643a", "05090f 0f1c2b 1e3550 345272 587a94", "120b05 2d1d0d 54391b 7f5c30 a88653", "070b05 151f0d 293a19 455a2b 6d7f49", "0a0c0e 1c2327 38454b 5d6e74 8c9da0", "130e03 33270b 604b16 937529 bfa04d", "08080a 18181b 2f2f34 4e4e55 77777e", "12070c 2f1420 562639 814155 a86c7a")]
class Conciatrice(Draft):
    ATLAS = 2000; DENSITY = 135.0; REACH = 2.4
    BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        def pelt(t):
            """Pezze cucite: ogni pezza e' un mantello diverso."""
            u, v, part = t["u"], t["v"], t["part"]; big = t["p"] * 0; key = self.wing_seed[part]; rng = np.random.default_rng(5)
            q = np.stack([u * 3.6, v * 3.0], 1) + .10 * np.stack([noise(np.stack([u * 9, v * 9, key], 1), 3), noise(np.stack([u * 9, v * 9, key + 5.], 1), 4)], 1)
            pts = rng.random((26, 2)) * (4.4, 3.8) - .3 + 0; d = np.stack([np.hypot(*(q - c).T) for c in pts], 1); near = np.argsort(d, 1)[:, :2]; a = d[np.arange(len(q)), near[:, 0]]; b = d[np.arange(len(q)), near[:, 1]]; seam = b - a
            who = (near[:, 0] * 5 + key.astype(int) * 3) % 8; h = noise(np.stack([u * 90 + near[:, 0] * 7, v * 15, key], 1), 6); x = t["base"] * .62 + .46 * (h - .5) + .10
            col = np.zeros((len(u), 3))
            for k in range(8): m = who == k; col[m] = ramp(PELT[k], x[m], t["r"][m], t["c"][m])
            tan = ramp(hexes('0d0705 26160e 4a2d1c 74503a a07c5c'), x + .04, t['r'], t['c']); grey = col.mean(1, keepdims=True); col = tan * .66 + (col * .75 + grey * .25) * .34
            spots = (noise(np.stack([u * 22, v * 18, near[:, 0] * 3.], 1), 9) > .70) & (who % 3 == 0); col = np.where(spots[:, None], col * .45, col)
            raw = seam < .035; stitch = (seam < .11) & (((u * 60 + v * 60) % 2) < .75) ; col = np.where((stitch & ~raw)[:, None], V(196, 178, 146) * (.35 + .5 * t["base"][:, None]), col); col = np.where(raw[:, None], V(52, 10, 9), col)
            edge = np.minimum(np.minimum(u, 1 - u), 1 - v) < .015; return np.where(edge[:, None], ramp(PAL["leather"], t["base"], t["r"], t["c"]), col)
        def back(t):    # il rovescio: pelle conciata, coi segni della lama
            x = t["base"] * .85 - .18 * (np.abs(((t["u"] * 9 + 2 * noise(t["p"] * 5, 8)) % 1) - .5) < .05); return ramp(PAL["leather"], x, t["r"], t["c"]) * V(1, .84, .80)
        def fuzz(t): return fur(hexes("0d0806 241712 45302a 6e5348 9c7d6c c4a995"), .02, (60, 12, 60), .6)(t)
        def hood(t): return ramp(PAL["leather"], t["base"] * .9 - .3 * (np.abs(t["u"] - .5) < .012), t["r"], t["c"])
        def blade(t): return ramp(PAL["iron"], t["base"] + .15 + .35 * (t["u"] > .8), t["r"], t["c"])
        def face(t):
            q = (t["p"] - self.fc) @ self.fR / self.fk; x, y = np.abs(q[:, 0]), q[:, 1]; col = ramp(PAL["leather"], t["base"] * .80 + .12, t["r"], t["c"]) * V(1.02, .90, .84)
            seam = (np.abs(q[:, 0] - .004 * np.sin(y * 60)) < .003); st = (np.abs(((y * 42) % 1) - .5) < .14) & (np.abs(q[:, 0]) < .020); m = (np.abs(y + .085) < .006 + .002 * np.sin(x * 200)) & (x < .055); ms = (np.abs(((x * 60) % 1) - .5) < .16) & (np.abs(y + .085) < .024) & (x < .055)
            col = np.where((st | ms)[:, None], V(26, 16, 14), col); col = np.where((seam | m)[:, None], V(60, 10, 8), col); e = ((x - .052) / .036) ** 2 + ((y - .030) / .026) ** 2; return col * np.clip(.18 + .82 * smooth(.6, 2.4, e), 0, 1)[:, None]
        return dict(pelt=pelt, peltback=back, fuzz=fuzz, leatherface=face, blade=blade, frame=plain("bone", -.10), cord=plain("shroud", -.05), hood=hood, dark=lambda t: ramp(PAL["flesh"], t["base"] * .3, t["r"], t["c"]))
    def wing(self, s, c, keys, seed, cells, lift, holes, alive):
        """Un'ala: quattro angoli (radice alta, punta alta, punta bassa, radice bassa) tesi su stecche d'osso."""
        nu, nv = cells; a, b, d, e = [c + V(s, 1, 1) * V(*k) for k in keys]; rng = np.random.default_rng(seed)
        top = curve([a, (a + b) / 2 + V(0, lift, .02), b], nu); low = curve([e, (e + d) / 2 + V(0, -lift * .55, .02), d], nu); g = []
        for i in range(nu):
            u = i / (nu - 1); row = []
            for j in range(nv):
                v = j / (nv - 1); p = top[i] * (1 - v) + low[i] * v; p = p + V(0, 0, -.16 * np.sin(np.pi * v) * np.sin(np.pi * u) + .03 * np.sin(u * 14 + v * 5)); rag = (.34 * rng.random() * (i % 2)) if j == nv - 1 else 0; p = p + V(s * u ** 4 * (.17 * np.sin(np.pi * v) + (.10 * ((j % 2) * 2 - 1) if i == nu - 1 else 0) - .05), 0, 0)
                row.append(p * (1 - rag) + (top[i] * .3 + low[i] * .7) * rag)
            g.append(row)
        g = np.array(g).transpose(1, 0, 2)   # righe = v, colonne = u
        first = len(self.m.parts); self.both("wing", g if s < 0 else g, "peltback", "pelt", density=.95)
        if s > 0:       # a destra e a sinistra il davanti e' lo stesso
            self.m.parts[first]["paint"], self.m.parts[first + 1]["paint"] = "pelt", "peltback"
        for k in (first, first + 1): self.seeds[k] = seed
        # stecche: il telaio
        edge = lambda pts, r0, r1: self.tube("stick", pts, np.linspace(r0, r1, len(pts)), 5, "frame", bump=.08)
        ext = g[0][-1] + unit(g[0][-1] - g[0][-2]) * .16; edge(np.concatenate([g[0], [ext]]), .040, .014)
        for f in (.42, .80):
            i = int(round(f * (nu - 1))); pts = [g[j][i] + V(0, 0, -.02) for j in range(nv)]; pts[0] = pts[0] + V(0, .05, 0); pts.append(pts[-1] + unit(pts[-1] - pts[-2]) * .10); edge(pts, .024, .010)
        for i in range(1, nu - 1):     # legacci
            p = g[0][i]; self.tube("cord", [p + V(-.02, .045, .03), p + V(0, -.01, .05), p + V(.02, -.05, .02)], .010, 4, "cord")
        # i volti nella pelle: due buchi dove c'erano gli occhi, e il muso
        for (u, v, k) in holes:
            i, j = u * (nu - 1), v * (nv - 1); i0, j0 = int(i), int(j); fi, fj = i - i0, j - j0; P = lambda A, B: g[min(B, nv - 1)][min(A, nu - 1)]
            p = P(i0, j0) * (1 - fi) * (1 - fj) + P(i0 + 1, j0) * fi * (1 - fj) + P(i0, j0 + 1) * (1 - fi) * fj + P(i0 + 1, j0 + 1) * fi * fj; w = V(0, .04, 1); w = unit(w)
            for t in (-1, 1):
                q = p + V(t * .115 * k, .02 * k * t * s, 0); fr = (V(1, .18 * t, 0), V(-.18 * t, 1, 0)); self.tube("rim", [q + w * .012, q + w * .045, q + w * .040], [.092 * k, .074 * k, .058 * k], 10, "hood", frame=fr, bump=.08, seed=int(u * 90 + t)); self.tube("pit", [q + w * .020, q + w * .030], [.068 * k, .004], 9, "void", frame=fr)
                if alive: self.eye(q + w * .030, w + V(-s * .15, -.1, 0), .042 * k, .85, 0)
            self.tube("muzzle", [p + V(0, -.10 * k, .0), p + V(0, -.16 * k, .055 * k), p + V(0, -.225 * k, .035 * k), p + V(0, -.26 * k, .0)], [.055 * k, .068 * k, .050 * k, .015 * k], 7, "hood", flat=.6)
            for t in (-1, 1): self.both("earflap", [[p + V(t * .10 * k, .10 * k, .02), p + V(t * .21 * k, .08 * k, .02)], [p + V(t * .15 * k, .22 * k, .05), p + V(t * .25 * k, .17 * k, .04)], [p + V(t * .24 * k, .33 * k, .06), p + V(t * .25 * k, .32 * k, .06)]], "hood")
    def build(self):
        P = self.pose; self.seeds = {}; rnd = np.random.default_rng(2)
        alive = P == "split"
        c = dict(calm=V(0, 1.72, 0), order=V(.05, 1.80, .10), split=V(0, 1.86, .05), down=V(0, .62, .20))[P]; tilt = dict(calm=rot(8, 0, 0), order=rot(18, 0, -5), split=rot(-6, 0, 0), down=rot(58, 0, 6))[P]; T = lambda *p: c + tilt @ V(*p)
        # busto scorticato: un tronco secco, senza pelle, che finisce in un addome da falena
        self.tube("chest", curve([T(0, .30, -.03), T(0, .20, -.01), T(0, .05, .0), T(0, -.12, .0), T(0, -.28, -.02), T(0, -.38, -.03)], 9), [.10, .20, .235, .215, .185, .150, .125, .115, .12], 12, "flesh", frame=(tilt @ V(1, 0, 0), tilt @ V(0, 0, .70)), bump=.04)
        for s in (-1, 1):
            for i in range(5): y = .16 - .085 * i; self.tube("ribs", [T(s * .02, y - .03, .165 - .008 * i), T(s * .11, y + .0, .155 - .008 * i), T(s * .20 - s * .012 * i, y + .035, .06), T(s * .20 - s * .012 * i, y + .05, -.03)], [.010, .017, .017, .008], 5, "bone")
        ab = dict(calm=[(0, -.36, -.03), (0, -.62, .02), (0, -.92, .0), (0, -1.20, -.10), (0, -1.42, -.26)], order=[(0, -.36, -.03), (0, -.60, -.02), (0, -.88, -.10), (0, -1.12, -.26), (0, -1.28, -.48)], split=[(0, -.36, -.03), (0, -.62, .06), (0, -.92, .12), (0, -1.20, .08), (0, -1.45, -.06)], down=[(0, -.36, -.03), (0, -.60, -.05), (0, -.84, -.12), (0, -1.10, -.16), (0, -1.30, -.20)])[P]
        if P == "down": pts = [T(*k) for k in ab]; pts = [V(q[0], max(q[1], .17), q[2]) for q in pts]
        else: pts = [T(*k) for k in ab]
        pts = curve(pts, 15); r = np.interp(np.linspace(0, 1, 15), [0, .2, .45, .75, 1], [.12, .20, .215, .15, .02]) * np.array([1 + .10 * (i % 2) for i in range(15)]); self.tube("abdomen", pts, r, 11, "flesh", flat=.92)
        for i in range(2, 14, 2): self.tube("fuzzring", [pts[i] - (pts[i + 1] - pts[i]) * .35, pts[i], pts[i] + (pts[min(i + 1, 14)] - pts[i]) * .5], np.array([.80, 1.06, .85]) * r[i] * 1.03, 11, "fuzz", bump=.10, seed=i)
        # collare di pelo: la criniera della falena
        for k in range(3):
            n = 22; row0, row1 = [], []; rr = np.random.default_rng(k)
            for j in range(n):
                a = 2 * np.pi * j / n; d = V(np.sin(a), 0, np.cos(a) * .8); row0.append(T(*(d * .10 + V(0, .34 - .03 * k, -.01)))); L = (.24 + .05 * k) * (1 - .40 * rr.random() * (j % 2) - .2 * (j % 2)); row1.append(T(*(d * L + V(0, .30 - .10 * k - .10 * np.cos(a) * 0 + .06 * np.cos(a + np.pi) , -.02))))
            mid = [(p + q) / 2 + tilt @ V(0, .045, 0) for p, q in zip(row0, row1)]; self.both("ruff", [row0 + row0[:1], mid + mid[:1], row1 + row1[:1]], "fuzz")
        # testa: una maschera di cuoio cucita
        h = T(0, .56, .06) if P != "down" else T(0, .58, .02); look = tilt @ dict(calm=rot(4, 0, -7), order=rot(-8, -12, 6), split=rot(6, 0, 0), down=rot(-38, 14, 10))[P]; k = 1.55; self.fc, self.fR, self.fk = h, look, k; Q = lambda *p: h + look @ (V(*p) * k)
        prof = [(.150, .012, .012), (.142, .050, .052), (.110, .082, .084), (.060, .096, .096), (.015, .092, .096), (-.03, .080, .094), (-.075, .062, .084), (-.115, .044, .064), (-.145, .022, .030), (-.150, .004, .004)]
        rows = [[Q(w * np.sin(a) * (1 + .0), y, (d * (np.cos(a) if np.cos(a) > 0 else np.cos(a) * 1.15)) - .024 * np.exp(-((abs(w * np.sin(a)) - .052) / .022) ** 2 - ((y - .03) / .024) ** 2) * (np.cos(a) > 0)) for a in np.radians([-180, -140, -105, -75, -52, -34, -16, 0, 16, 34, 52, 75, 105, 140])] for y, w, d in prof]
        self.m.sheet("face", rows, ONE, closed=True, paint="leatherface", density=1.9); self.tube("neck", [Q(0, -.10, -.03), T(0, .40, .0), T(0, .28, -.02)], [.085, .078, .12], 8, "flesh")
        for s in (-1, 1): self.eye(Q(s * .046, .026, .070), look @ V(s * .10, 0, 1), .025 * k, .44, .42 * s, up=look @ V(0, 1, 0))
        for s in (-1, 1):       # antenne: due pettini d'osso
            base = Q(s * .035, .13, .03); an = curve([base, base + look @ V(s * .12, .22, .08), base + look @ V(s * .34, .42, .10), base + look @ V(s * .62, .46, .16)], 11); self.tube("antenna", an, np.linspace(.020, .006, 11), 5, "bone")
            for i in range(1, 11):
                t = unit(an[i] - an[i - 1]); nrm = unit(np.cross(t, look @ V(0, 0, 1))); L = .15 * np.sin(np.pi * (i + 1.5) / 13)
                for q in (-1, 1): self.tube("comb", [an[i], an[i] + nrm * q * L + t * L * .45], [.0075, .002], 3, "bone")
        # ali
        self.wing_all(T, c, tilt, P, alive)
        # braccia: due reggono i ferri, due piccole tengono il filo
        Arm = dict(calm=[((.42, -.10, .30), (.26, -.42, .62), (-.25, -.65, .7)), ((-.44, -.04, .28), (-.34, -.34, .66), (.15, -.5, .8))], order=[((.46, -.14, .26), (.36, -.46, .60), (-.1, -.8, .6)), ((-.62, .34, .22), (-.72, .78, .62), (.05, -.1, 1))], split=[((.56, .10, .30), (.74, .02, .82), (.0, -.2, 1)), ((-.56, .10, .30), (-.74, .02, .82), (.0, -.2, 1))], down=[((.44, .30, .20), (.62, .60, -.10), (.2, .9, -.2)), ((-.46, .28, .22), (-.56, .66, .02), (-.1, .9, -.1))])[P]
        for s, (e, w, f) in zip((1, -1), Arm):
            el, wr = T(*e), T(*w)
            if P == "down": wr[1] = .10; el[1] = max(el[1], .34); fw = V(s * .25, -.05, 1)
            else: fw = tilt @ V(*f)
            self.limb(T(s * .19, .20, .0), el, wr, .82, "flesh", True, .92, .10); up = V(0, 1, 0) if P in ("down", "split", "order") else V(0, .6, .6); self.hand(wr, fw, up, 1.05, (16, -30, -46) if P != "down" else (6, -10, -20), floor=0 if P == "down" else None, thumb=s, paint="flesh", nails="boneclaw", long=1.25)
            u = unit(fw); side = unit(np.cross(u, up)); kn = wr + u * .17 - unit(up) * .02
            if P == "down": continue
            if s < 0:   # la mezzaluna del conciatore
                n = 11; ang = np.linspace(-78, 78, n); cen = kn + u * .02; row = [[cen + (side * np.sin(np.radians(a)) + u * np.cos(np.radians(a))) * r + up * 0 for a in ang] for r in (.17, .24, .30)]; row[0] = [cen + (side * np.sin(np.radians(a)) * .30 + u * (.30 * np.cos(np.radians(78)) + (np.cos(np.radians(a)) - np.cos(np.radians(78))) * .17)) for a in ang]
                self.both("blade", row, "blade"); self.tube("grip", [kn - side * .10, kn + side * .10], .026, 6, "hood"); self.bleed(cen + u * .27, .16, 1.6, .9)
            else:       # l'ago, e il filo che va all'ala
                tip = kn + unit(u * .35 + side * .9) * .46; self.tube("needle", [kn - unit(u * .35 + side * .9) * .14, kn, tip], [.014, .013, .002], 5, "blade"); a = kn - unit(u * .35 + side * .9) * .13; b = self.anchor; self.tube("thread", curve([a, a * .6 + b * .4 + V(.05, -.26, .12), b], 8), .0055, 3, "cord")
        self.bleed(T(0, .0, .16), .24, 2.6, .85); self.bleed(Q(0, -.12, .07), .10, 3, .8)
        ws = np.zeros(max(self.seeds) + 40 + len(self.m.parts)); 
        for k_, v_ in self.seeds.items(): ws[k_] = v_
        self.wing_seed = ws
    def wing_all(self, T, c, tilt, P, alive):
        R = lambda p: tilt @ V(*p)
        sets = dict(calm=[((.10, .22, -.12), (1.62, 1.02, -.02), (1.50, -.28, .06), (.12, -.20, -.12), .16), ((.10, -.12, -.16), (1.20, -.34, -.04), (.86, -1.36, .02), (.08, -.62, -.16), .05)],
                    order=[((.10, .22, -.12), (1.70, .72, .20), (1.52, -.50, .22), (.12, -.20, -.12), .20), ((.10, -.12, -.16), (1.18, -.54, .0), (.80, -1.40, -.10), (.08, -.62, -.16), .05)],
                    split=[((.10, .22, -.12), (1.66, 1.42, .16), (1.86, .02, .22), (.12, -.20, -.12), .18), ((.10, -.12, -.16), (1.46, -.22, .10), (1.12, -1.30, .14), (.08, -.62, -.16), .05)])
        if P == "down":     # le ali cadono addosso alla terra come coperte
            for s in (-1, 1):
                self.wing(s, V(0, 0, 0), [(.12, .74, -.02), (1.60, .30, .75), (1.95, .035, -.35), (.14, .50, -.42)], 3 if s > 0 else 4, (9, 6), .10, [(.55, .45, .92)], False)
                self.wing(s, V(0, 0, 0), [(.10, .48, -.30), (1.25, .10, -.45), (.85, .03, -1.35), (.08, .30, -.95)], 6 if s > 0 else 7, (7, 5), .05, [], False)
            self.anchor = V(.6, .3, .3); return
        for s in (-1, 1):
            for k, (q, sd, cells) in enumerate(zip(sets[P], (3, 6), ((10, 7), (8, 6)))):
                *kk, lift = q
                if P == "order" and s < 0 and k == 0: kk = [(.10, .22, -.12), (1.60, 1.22, -.10), (1.60, -.10, .05), (.12, -.20, -.12)]
                self.wing(s, c + R((0, 0, 0)), kk, sd + (s < 0), cells, lift, [(.60, .46, 1.10)] if k == 0 else [(.62, .55, .66)], alive)
        self.anchor = c + V(.95, .20, -.02)
COMMON["boneclaw"] = lambda t: np.where((t["v"] < .55)[:, None], flesh(t), ramp(PAL["bone"], t["base"] - .1, t["r"], t["c"]))
if __name__ == "__main__": run(Conciatrice, "conciatrice")
