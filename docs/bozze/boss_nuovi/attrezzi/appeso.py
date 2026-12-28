"""L'APPESO: l'anello del legame gli passa da tempia a tempia, e lo tiene appeso. Il corpo segue."""
from kit import *
class Appeso(Draft):
    ATLAS = 1700
    BASE = dict(shift=(0, .64, 0), ring=(0, 2.44, .02), rr=.60, rt=rot(6, 0, 0), look=rot(16, -8, 10), drop=0.0, jaw=20, lift=0., bodytilt=0., sway=(0, 0, -.10), arms=None, down=False)
    POSES = dict(calm={}, order={}, split=dict(shift=(0, .76, 0)), down=dict(shift=(0, 0, 0)))
    def materials(self):
        def stain(t, q, col):
            x, y, z = q.T
            for s in (-1, 1):   # pianto di sangue
                k = (np.abs(x - s * (.036 + .004 * np.sin(y * 160))) < .0038) & (y < .018) & (y > -.10) & (z > 0); col = np.where(k[:, None], V(92, 12, 10), col)
            return col
        return dict(capecloth=cloth("cloth", "cloth", -.02), strap=lambda t: ramp(PAL["leather"], t["base"] * .8, t["r"], t["c"]), face=self.face_paint("pale", 0, stain), robe=cloth("shroud", "mud", -.02), dark=lambda t: ramp(PAL["cloth"], t["base"] * .35, t["r"], t["c"]), neck=skin("pale", .8, .10, .3), arm=arm("pale", .30), hand=skin("pale", .5, .22), finger=finger("pale", .24), foot=skin("pale", .8, .22),
                    collar=lambda t: np.where((np.abs(t["v"] - .5) < 2)[:, None], ramp(PAL["leather"], t["base"], t["r"], t["c"]), 0))
    def build(self):
        o = self.o; pose = self.pose
        # dove sta la testa: in fondo all'anello, che la trapassa
        rc, R, rr = V(*o["ring"]), o["rt"], o["rr"]
        if pose == "order": R = rot(6, 0, -24) ; rc = V(-.06, 2.52, .06)
        if pose == "split": rc = V(0, 2.66, .06); R = rot(-6, 0, 9)
        if pose == "down": rc = V(.0, .98, -.02); R = rot(62, 0, 6); rr = .60
        h = rc + R @ V(0, -rr, 0); K = 2.05; look = o["look"]
        if pose == "order": look = rot(10, -10, -16)
        if pose == "split": look = rot(-4, 6, 14)
        if pose == "down": h = V(.0, .80, .55); look = rot(34, 14, 24)
        self.ring(rc if pose != "down" else h - (rot(62, 0, 6) @ V(0, -rr, 0)), R, rr, .044, 0, 360, 33, "relic", 6, .75)
        rc2 = rc if pose != "down" else h - (rot(62, 0, 6) @ V(0, -rr, 0))
        # il secondo anello, spezzato, infilato nel primo
        a2 = 62 if pose != "order" else 40
        c2 = rc2 + R @ V(np.sin(np.radians(a2)) * rr, np.cos(np.radians(a2)) * rr - .24, 0)
        self.ring(c2, R @ rot(0, 68, 0), .24, .024, 30, 318, 18, "relic", 5, .8, taper=True)
        jaw = dict(calm=16, order=24, split=40, down=30)[pose]
        self.head(h, look, K, jaw=jaw, gaunt=1.6, hollow=1.25)
        self.face_teeth(n=8, h=.014); self.face_eyes(r=.0098, tall=.8, tilt=-.15)
        for s in (-1, 1):       # le tempie strappate attorno al ferro
            p = h + R @ V(s * .172, .012, 0); self.tube("wound", [p - R @ V(s * .03, 0, 0), p, p + R @ V(s * .018, .004, 0)], [.060, .056, .040], 8, "flesh", bump=.18, seed=3)
            self.bleed(p + V(0, -.02, .02), .10, 4.2, 1.15)
        # pochi capelli lunghi
        rng = np.random.default_rng(4)
        for k in range(15):
            a = np.radians(rng.uniform(95, 265)); w = .172; q = h + look @ V(np.sin(a) * w * .86, .10 + .06 * rng.random(), np.cos(a) * .17); L = rng.uniform(.22, .55)
            side = unit(V(np.cos(a), 0, -np.sin(a))) * .016; self.both("hair", [[q - side * f + V(0, -L * g, 0) + V(np.sin(a), 0, np.cos(a)) * .05 * np.sin(g * 2.2) , q + side * f + V(0, -L * g, 0) + V(np.sin(a), 0, np.cos(a)) * .05 * np.sin(g * 2.2)] for g, f in ((0, 1), (.4, 1), (.75, .7), (1, .1))], "wool")
        # il corpo pende dal collo
        nl = dict(calm=.30, order=.32, split=.66, down=.24)[pose]
        top = h + look @ V(0, -.17, -.06)
        if pose == "down": sh = V(.05, .74, .18)
        else: sh = V(h[0] * .5 + (.12 if pose == "order" else 0.05), h[1] - .22 - nl, h[2] - .12)
        self.sh = sh
        if pose == "split":     # il collo si e' strappato: resta la spina
            vert = curve([top + V(0, .06, 0), top * .66 + sh * .34 + V(.05, 0, .03), top * .3 + sh * .7 + V(-.04, 0, .02), sh + V(0, .02, 0)], 21)
            self.tube("spine", vert, [.030 + .020 * (i % 2) for i in range(21)], 6, "bone")
            self.tube("stump", [top + V(0, .10, .0), top + V(0, .02, 0), top + V(0, -.05, .01)], [.085, .088, .060], 9, "flesh", bump=.25, seed=5)
            self.tube("stump", [sh + V(0, -.02, 0), sh + V(0, .07, 0), sh + V(0, .13, .01)], [.12, .088, .058], 9, "flesh", bump=.25, seed=6)
            for k in range(5):
                a = k * 1.3; e = V(np.cos(a), 0, np.sin(a)) * .06
                self.tube("sinew", curve([top + e, top + e * 1.5 + V(.02, -.12, 0), top + e * .8 + V(0, -.20 - .05 * k, .02)], 5), [.013, .010, .009, .007, .002], 4, "flesh")
                self.tube("sinew", curve([sh + e + V(0, .06, 0), sh + e * 1.7 + V(0, .15, 0), sh + e * 2.2 + V(0, .10, .02)], 5), [.013, .010, .008, .006, .002], 4, "flesh")
            self.bleed(top + V(0, .02, .03), .16, 2, 1.3); self.bleed(sh + V(0, .06, .05), .15, 5.5, 1.0)
        else:
            self.tube("neck", curve([top + V(0, .08, .01), top * .7 + sh * .3 + V(0, .0, .012), top * .3 + sh * .7, sh + V(0, -.04, 0)], 8), [.078, .062, .050, .046, .047, .055, .075, .11], 9, "neck", bump=.06)
            self.bleed(h + V(0, -.26, .09), .10, 3.5, .8)
        self.robe(sh); self.members(sh, rc2, R, rr)
        if pose == "down":      # sangue a terra non serve: lo fa la scena
            pass
    def robe(self, sh):
        pose = self.pose; n = 16
        prof = [(.02, .075, .07), (-.03, .18, .12), (-.09, .30, .16), (-.22, .275, .17), (-.45, .20, .145), (-.68, .175, .13), (-.95, .20, .16), (-1.22, .25, .20), (-1.44, .29, .23)]
        if pose == "down": prof = [(.03, .08, .07), (-.02, .17, .12), (-.09, .26, .16), (-.24, .28, .20), (-.40, .33, .27), (-.55, .46, .44), (-.68, .66, .66), (-.70, .84, .80)]
        rng = np.random.default_rng(8); cut = rng.random(n) * .55; rows = []
        for i, (y, w, d) in enumerate(prof):
            row = []; f = i / (len(prof) - 1)
            for j in range(n):
                a = 2 * np.pi * j / n; fold = 1 + (.13 * f) * np.sin(j * 2.6 + 1) + .05 * np.sin(j * 5.1)
                yy = y + (cut[j] if i == len(prof) - 1 and pose != "down" else 0)
                lean = V(-.02, 0, -.10) * f * f + (V(.16, 0, -.05) * f * f if pose == "order" else 0) + (V(0, 0, -.35) * f if pose == "down" else 0)
                q = sh + V(np.sin(a) * w * fold, yy + .10 * np.sin(a) * np.exp(-f * 5), np.cos(a) * d * fold) + lean; q[1] = max(q[1], .012 + .01 * (j % 2)); row.append(q)
            rows.append(row)
        self.m.sheet("robe", rows, ONE, closed=True, paint="robe", settled=True, flip=False); self.m.sheet("robe", rows, ONE, closed=True, paint="dark", settled=True, flip=True, density=.5)
        # stola: due strisce scure davanti
        self.bottom = rows[-1]
        for s in (-1, 1):
            g = []
            for i, (y, w, d) in enumerate(prof[1:-1]):
                a = s * (.34 if i else .55); f = (i + 1) / (len(prof) - 1); lean = V(-.02, 0, -.10) * f * f + (V(.16, 0, -.05) * f * f if pose == "order" else 0) + (V(0, 0, -.35) * f if pose == "down" else 0)
                g.append([sh + V(np.sin(b) * w * 1.13, y, np.cos(b) * d * 1.17) + lean for b in (a - .26, a, a + .26)])
            self.both("stole", g, "cloth")
    def members(self, sh, rc, R, rr):
        pose = self.pose; at = lambda a: rc + R @ V(np.sin(np.radians(a)) * rr, np.cos(np.radians(a)) * rr, 0)
        # braccia: catene dai polsi all'anello. Ferme pendono; l'anello gira e una sale.
        A = dict(calm=[((.40, -.52, -.02), (.40, -1.12, .16), (0, -1, .15), 108), ((-.40, -.50, .0), (-.46, -1.10, .10), (0, -1, .2), 252)],
                 order=[((.36, -.50, -.04), (.46, -1.08, .08), (0, -1, .1), 100), ((-.62, .22, .10), (-1.02, .62, .52), (-.35, -.45, 1), 262)],
                 split=[((.52, -.36, .10), (.78, -.20, .62), (.1, -.5, 1), 112), ((-.54, -.34, .10), (-.82, -.12, .60), (-.1, -.5, 1), 248)],
                 down=[((.52, -.34, .22), (.72, -.70, .62), (.2, -.05, 1), 118), ((-.50, -.36, .20), (-.80, -.70, .50), (-.3, -.05, 1), 240)])[pose]
        for s, (e, w, f, a) in zip((1, -1), A):
            el, wr = sh + V(*e), sh + V(*w)
            if pose == "down": wr[1] = .06
            self.limb(sh + V(s * .25, -.09 + s * .05, 0), el, wr, 1.02, spur=True, spike=.08)
            up = (0, .3, -1) if pose == "calm" or (pose == "order" and s > 0) else (0, 1, .2)
            self.hand(wr, f, up, 1.45, (12, -20, -30) if pose != "order" or s > 0 else (22, -30, -44), floor=0 if pose == "down" else None, thumb=s, spread=1.1, long=1.35)
            self.ring(wr + V(0, .02, 0), rot(90, 0, 0) if pose in ("calm",) else rot(60, 40 * s, 0), .062, .016, 0, 360, 11, "iron", 5)
            p, q = wr + V(0, .02, 0), at(a); sag = .30 if (pose == "calm") else (.04 if pose == "order" and s < 0 else .16)
            self.chain(curve([p, p * .66 + q * .34 + V(s * sag * .6, -sag * .5, .02), p * .3 + q * .7 + V(s * sag, -sag * .35, 0), q], 14), .030)
        # collari vuoti appesi all'anello
        for a, L, r in ((128, .20, .085), (226, .30, .070), (205, .16, .055), (300, .22, .075)):
            q = at(a); e = q + V(0, -L, .02)
            if pose == "down": continue
            self.chain([q, e], .020); self.ring(e + V(0, -r, 0), rot(0, 40 + a, 8), r, .017, 0, 360, 13, "strap", 5, 1.6)
            self.ball("bell", e + V(0, -2 * r - .012, 0), .020, "gold", 6, 4)
        # la mantellina strappata e i guinzagli vuoti alla cintura
        if pose != "down":
            for s in (-1, 1):
                an = np.radians(np.linspace(18, 172, 9)) * s; an = an if s > 0 else an[::-1]
                self.cloth("cape", [sh + V(np.sin(a) * .10, .05 + .03 * np.sin(a), np.cos(a) * .085) for a in an], [sh + V(np.sin(a) * .47, -.50 + .06 * np.sin(a), np.cos(a) * .30 - .02) for a in an], 6, .45, 11 + s, "capecloth", bulge=.10, fold=.03, center=(sh[0], sh[2]))
            rng = np.random.default_rng(12); belt = -.62; lean = V(.16, 0, -.05) if pose == "order" else V(0, 0, 0)
            self.tube("belt", [sh + V(np.sin(a) * .205, belt + .02 * np.sin(a), np.cos(a) * .165 - .03) + lean * .15 for a in np.linspace(0, 2 * np.pi, 17)], .024, 5, "strap", flat=1.6)
            for k in range(13):
                a = 2 * np.pi * (k + .4 * rng.random()) / 13; b = sh + V(np.sin(a) * .22, belt, np.cos(a) * .18 - .03) + lean * .15; L = rng.uniform(.75, 1.25)
                pts = curve([b, b + V(np.sin(a) * .06, -L * .35, np.cos(a) * .06), b + V(np.sin(a) * .10, -L * .7, np.cos(a) * .09 - .03) + lean * .4, b + V(np.sin(a) * .11, -L, np.cos(a) * .10 - .07) + lean * .8], 7)
                self.tube("leash", pts, .0115, 4, "strap", flat=.5)
                if k % 2 == 0: self.ring(pts[-1] + V(0, -.05, 0), rot(0, np.degrees(a) + 30, 0), .052, .013, 0, 360, 11, "strap", 5, 1.6)
        # piedi che non toccano terra
        if pose != "down":
            c = np.mean(self.bottom, axis=0)
            for s in (-1, 1):
                k = V(s * .075, .30, .0) + c; a = V(s * .085, -.02 - .05 * (s > 0), .02) + c; t = a + V(s * .01, -.17, .075)
                self.tube("shin", curve([k, k * .5 + a * .5 + V(0, 0, -.02), a], 5), [.052, .056, .046, .034, .034], 7, "foot")
                self.tube("foot", [a + V(0, .02, -.035), a + V(0, -.02, 0), (a + t) / 2, t, t + V(0, -.05, .02)], [.028, .040, .040, .036, .014], 7, "foot", flat=.8)
if __name__ == "__main__": run(Appeso, "appeso")
