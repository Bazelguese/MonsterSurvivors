"""LA SOTTANA: tiene i piccoli al sicuro, qui sotto. Le zampe che si vedono non sono le sue."""
from quiet import *
class Sottana(Draft):
    ATLAS = 2100; DENSITY = 120.; REACH = 2.0; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    PROF = [(2.20, .17), (2.08, .22), (1.95, .40), (1.72, .66), (1.40, .88), (1.05, 1.06), (.72, 1.22), (.42, 1.36)]
    def materials(self):
        def silk(t):
            f = noise(t["p"] * V(15, 2.0, 15), 8) - .5; col = ramp(PAL["rose"], t["base"] * .92 + .34 * f - .02, t["r"], t["c"]); lace = t["v"] > .90; hole = (np.sin(t["u"] * 420) * np.sin(t["v"] * 260) > .25); col = np.where(lace[:, None], ramp(PAL["cream"], t["base"] * .85, t["r"], t["c"]), col); col = np.where((lace & hole)[:, None], col * .35, col); dirt = smooth(.55, .8, noise(t["p"] * 4, 12) + .25 * t["v"])[:, None] * .45; col = (col * .62 + col.mean(1, keepdims=True) * .38) * V(.90, .84, .94); return col * (1 - dirt) + V(38, 32, 36) * dirt
        return dict(silk=silk, lace=lambda t: np.where((np.sin(t["u"] * 260) * np.sin(t["v"] * 60) > .35)[:, None], ramp(PAL["cream"], t["base"] * .4, t["r"], t["c"]), ramp(PAL["cream"], t["base"] * .85, t["r"], t["c"])), veil=lambda t: ramp(PAL["cream"], t["base"] * .80 + .4 * (noise(t["p"] * V(30, 4, 30), 9) - .5), t["r"], t["c"]), glove=plain("cream", .0, .95, (60, 20, 60), .15), hand=plain("cream", .0, .95, (60, 20, 60), .15), finger=plain("cream", -.02, .95), arm=silk, ribbon=plain("ink", .06), pg=fur(PAL["grey"], .02, (40, 12, 40), .5), pb=(lambda f: lambda t: f(t) * .55 + f(t).mean(1, keepdims=True) * .35)(fur(PAL["wood"], .05, (40, 12, 40), .5)), ps=plain("sage", -.08), pm=fur(PAL["grey"], -.12, (30, 30, 30), .4), pk=fur(PAL["ink"], .08, (40, 12, 40), .5), dark=COMMON["blackin"])
    def paw(self, hip, foot, kind, k=1.0):
        """Una zampa che spunta: ogni volta di una bestia diversa."""
        hip, foot = V(*hip), V(*foot); d = unit(V(foot[0] - hip[0], 0, foot[2] - hip[2])); sd = np.cross(V(0, 1, 0), d); p = ("pg", "pb", "ps", "pm", "pk")[kind % 5]; kind %= 5; mid = (hip + foot) / 2 + d * .05 + V(0, .04, 0); R = dict([(0, (.10, .075, .070)), (1, (.075, .045, .042)), (2, (.05, .028, .024)), (3, (.14, .11, .115)), (4, (.06, .04, .036))])[kind]; self.tube("paw", curve([hip, mid, foot + V(0, .05, 0)], 6), np.interp(np.linspace(0, 1, 6), [0, .6, 1], R) * k, 7, p)
        if kind == 1: self.tube("hoof", [foot + V(0, .06, 0), foot + d * .01, foot + d * .01 - V(0, .01, 0)], np.array([.045, .066, .004]) * k, 7, "void"); return
        L, w, n = dict([(0, (.10, .040, 4)), (2, (.20, .014, 3)), (3, (.09, .050, 5)), (4, (.11, .026, 4))])[kind]; self.ball("pad", foot + V(0, .035, 0), R[2] * 1.15 * k, p, 8, 5, squash=(1, .55, 1))
        for i in range(n): a = np.radians((i - (n - 1) / 2) * 26); e = d * np.cos(a) + sd * np.sin(a); q = foot + e * R[2] * .6 * k; self.tube("toe", [q + V(0, .025, 0), q + e * L * .5 * k + V(0, .035, 0), q + e * L * k + V(0, .014, 0)], np.array([w, w * .95, w * .45]) * k, 5, p); self.tube("claw", [q + e * L * .92 * k + V(0, .018, 0), q + e * (L + .05) * k + V(0, .0, 0)], [w * .4 * k, .002], 4, "void")
    def build(self):
        P = self.pose; n = 44; rng = np.random.default_rng(6); an = 2 * np.pi * np.arange(n) / n; dn = P == "down"; prof = self.PROF if not dn else [(.98, .17), (.88, .24), (.78, .46), (.62, .80), (.44, 1.10), (.26, 1.36), (.10, 1.56), (.02, 1.72)]; tilt = (lambda y: V(0, 0, 0)) if P != "order" else (lambda y: V(.10, 0, -.16) * (y - .4) / 1.8)
        fold = lambda a, f: 1 + .085 * f * np.sin(a * 11 + .8 * np.sin(a * 3)) + .03 * f * np.sin(a * 23)
        def layer(k, f0, f1, ruff, seed):
            r2 = np.random.default_rng(seed); cut = r2.random(n) * .05; rows = []
            for j, f in enumerate(np.linspace(f0, f1, 7)):
                y, r = np.interp(f * 7, range(8), [q[0] for q in prof]), np.interp(f * 7, range(8), [q[1] for q in prof]); row = []
                for i, a in enumerate(an):
                    rr = r * k * fold(a, f) * (1 + ruff * (j == 6)); yy = y + (cut[i] if j == 6 else 0) + .025 * np.sin(a * 11) * (j == 6); q = V(np.sin(a) * rr, yy, np.cos(a) * rr)
                    if dn: q[1] = max(q[1] + .13 * f * max(0, np.sin(a * 4 + 1)) * (f < .95), .012)
                    if P == "split":        # la gonna si apre davanti, come un sipario
                        aa = (a + np.pi) % (2 * np.pi) - np.pi; open_ = np.exp(-(aa / .80) ** 4); up_ = 1.20 * open_ * f ** 1.6; q = V(np.sin(a) * rr * (1 + .05 * open_ * f), yy + up_ * (.90 + .10 * np.cos(a * 11)), np.cos(a) * rr * (1 + .05 * open_ * f))
                    if P == "order": aa = (a + np.pi) % (2 * np.pi) - np.pi; lift = np.exp(-((aa + .25) / .50) ** 2) * f ** 3; q = q + V(0, .34 * lift, .22 * lift)
                    row.append(q + tilt(yy))
                rows.append(row)
            self.m.sheet("skirt", rows, ONE, closed=True, paint="silk", settled=True, flip=False); self.m.sheet("skirt", rows, ONE, closed=True, paint="dark", settled=True, flip=True, density=.4)
        layer(1.0, .10, 1.0, .03, 1); layer(1.05, .06, .72, .08, 2); layer(1.10, .02, .42, .12, 3)
        # il buio sotto
        if not dn: self.tube("dark", [V(0, .16, -.10), V(0, .6, -.12), V(0, 1.2, -.12), V(0, 1.9, 0)], [1.02, .92, .66, .12], 14, "dark")
        # le zampe
        m = 19 if not dn else 9
        for k in range(m):
            a = 2 * np.pi * (k + .3 * rng.random()) / m; r0, r1 = (.86, 1.22 + .16 * rng.random()) if not dn else (1.3, 1.78 + .1 * rng.random()); h = .50 if not dn else .10
            if P == "split" and abs((a + np.pi) % (2 * np.pi) - np.pi) < .55: r1 -= .15
            self.paw((np.sin(a) * r0, h, np.cos(a) * r0), (np.sin(a) * r1, .02, np.cos(a) * r1), k * 3 + k // 5, rng.uniform(.95, 1.35))
        if P == "order":        # una, da sotto, molto piu' lunga del dovuto
            pts = curve([V(-.32, .50, .90), V(-.55, .95, 1.55), V(-.50, 1.10, 2.10), V(-.42, .62, 2.55)], 12); self.tube("reach", pts, np.linspace(.13, .062, 12), 8, "pk"); d = unit(pts[-1] - pts[-2]); self.hand(pts[-1], d + V(0, .1, .5), (0, 1, .5), 2.0, (12, -22, -36), thumb=-1, paint="pk", nails="pk", long=1.35)
            for s, x in ((1, .25), (1, .75), (-1, -.9)): self.tube("reach", curve([V(x * .7, .45, .95), V(x, .52, 1.4), V(x * 1.05, .10, 1.85)], 7), np.linspace(.09, .05, 7), 7, "pb" if x < .5 else "pg"); self.hand((x * 1.05, .10, 1.85), (0, -.05, 1), (0, 1, 0), 1.3, (6, -8, -14), floor=0, thumb=s, paint="pb" if x < .5 else "pg", nails="void")
        # gli occhi nel buio
        ey = dict(split=46, order=9, calm=5, down=0)[P]; pl = []
        for t in range(900):
            if len(pl) >= ey: break
            a = rng.uniform(-.62, .62) if P == "split" else rng.uniform(-.75, .4); y = rng.uniform(.28, 1.42) if P == "split" else rng.uniform(.30, .44); q = V(a, y, 0)
            if any(np.hypot(q[0] - z[0], q[1] - z[1]) < (.135 if P == "split" else .10) for z in pl): continue
            if P == "split" and abs(a) > .62 - .30 * max(0, y - .8): continue
            pl.append(q); r = np.interp(y, [.16, .6, 1.2, 1.9], [1.02, .92, .66, .12]) + .015; c = V(np.sin(a) * r, y, np.cos(a) * r - .11); w = V(np.sin(a) * .4, .02, 1); s = rng.uniform(.013, .026); g = s * rng.uniform(1.6, 2.3)
            for e in (-1, 1): self.eye(c + V(e * g, 0, 0), w, s, rng.uniform(.55, 1.0), 0)
        # la vita sottile, le maniche, il velo
        top = (2.20 if not dn else .98); T = lambda x, y, z: V(x, top + y, z) + tilt(top + y); self.tube("bodice", [T(0, -.10, 0), T(0, .04, 0), T(0, .20, .01), T(0, .36, .01), T(0, .44, 0), T(0, .52, .02)], [.19, .155, .175, .20, .13, .065], 12, "silk", flat=.80, frame=(V(1, 0, 0), V(0, 0, 1))); self.tube("sash", [T(np.sin(a) * .17, .02, np.cos(a) * .14) for a in np.linspace(0, 2 * np.pi, 13)], .026, 5, "ribbon", flat=1.5)
        for i in range(5): self.ball("button", T(0, .10 + .065 * i, .165 - .01 * i), .014, "ribbon", 6, 4)
        A = dict(calm=[((.36, .10, .16), (.07, -.08, .32), (-.55, -.75, .25)), ((-.36, .10, .16), (-.07, -.05, .34), (.55, -.80, .25))], order=[((.38, .12, .14), (.22, -.06, .36), (-.6, -.2, .5)), ((-.42, .24, .20), (-.17, .47, .36), (.28, .80, .02))], split=[((.52, .02, .22), (.86, -.42, .62), (.35, -.7, .5)), ((-.52, .02, .22), (-.86, -.42, .62), (-.35, -.7, .5))], down=[((.34, .10, .18), (.30, -.12, .52), (.0, -.35, 1)), ((-.34, .10, .18), (-.28, -.12, .54), (.0, -.35, 1))])[P]
        for s, (e, w, f) in zip((1, -1), A):
            sh = T(s * .17, .37, 0); el, wr = T(*e), T(*w); self.tube("puff", curve([sh, sh * .6 + el * .4 + V(s * .03, .03, 0), el], 6), [.08, .135, .15, .12, .07, .06], 9, "silk", bump=.10); self.tube("sleeve", curve([el, (el + wr) / 2, wr], 5), [.055, .048, .042, .036, .034], 7, "glove"); self.ring(wr, rot(70, s * 20, 0), .045, .018, 0, 360, 11, "lace", 5, 1.5); self.hand(wr, f, (0, .6, 1) if P == "calm" else (0, 1, .2), 1.0, (8, -14, -20), thumb=s, paint="hand", nails="finger", long=1.35)
        nod = dict(calm=rot(12, 0, -10), order=rot(6, -12, 20), split=rot(20, 0, 0), down=rot(30, 8, 14))[P]; h = T(0, .68, .03); Q = lambda x, y, z: h + nod @ V(x, y, z); self.ball("dome", h, .165, "dark", 10, 8, squash=(.88, 1.08, .95), R=nod)
        self.tube("bonnet", [Q(0, .03, -.19), Q(0, .04, -.12), Q(0, .035, .0), Q(0, .03, .09), Q(0, .03, .155)], [.002, .185, .205, .20, .245], 14, "lace", frame=(nod @ V(1, 0, 0), nod @ V(0, 1, 0)))
        vn = 13; va = np.linspace(-1.55, 1.55, vn); self.both("veil", [[Q(np.sin(a) * r, y - .05 * abs(np.cos(a * 5)) * (j == 4), np.cos(a) * r * .95 + z) for a in va] for j, (r, y, z) in enumerate(((.03, .215, .06), (.175, .15, .03), (.20, .0, .03), (.215, -.20, .02), (.27, -.42, -.02)))], "veil")
        for s in (-1, 1): self.eye(Q(s * .068, .0, .212), nod @ V(s * .1, 0, 1), .021, .50, .15 * s, up=nod @ V(0, 1, 0)); self.both("tie", [[Q(s * .10, -.16, .20), Q(s * .13, -.16, .19)], [Q(s * .12, -.40, .22), Q(s * .17, -.40, .20)], [Q(s * .10, -.62, .20), Q(s * .16, -.58, .19)]], "ribbon")
if __name__ == "__main__": run(Sottana, "sottana")
