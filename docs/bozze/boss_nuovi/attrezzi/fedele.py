"""IL FEDELE: gli hanno detto di aspettare. Il guinzaglio e' ancora teso, e dall'altra parte non c'e' nessuno."""
from quiet import *
class Fedele(Draft):
    ATLAS = 1900; DENSITY = 125.; REACH = 2.1; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        f0 = fur(PAL["grey"], .0, (24, 7, 24), .55); coat = f0; return dict(coat=mossy(coat, .05), face_=mossy(coat, -.06), strand=two(fur(PAL["moss"], .0, (60, 6, 60), .5), coat, lambda t: noise(t["p"] * 3.0, 85) > .52), bark=plain("wood", -.02, 1., (60, 10, 60), .35, .06), leaf=plain("moss", .16, .9, (60, 60, 60), .2), old=two(plain("leather", .02), plain("moss", -.02), lambda t: noise(t["p"] * 14, 86) < .60), claw=plain("ink", .15), nose=plain("ink", .10), grass=plain("moss", .05, 1.0))
    def leg(self, pts, r, foot, d, k=1.0):
        self.tube("leg", curve([V(*p) for p in pts], 12), np.interp(np.linspace(0, 1, 12), np.linspace(0, 1, len(r)), r), 9, "coat", bump=.05); foot = V(*foot); d = unit(V(*d)); sd = unit(np.cross(V(0, 1, 0) if abs(d[1]) < .8 else V(0, 0, 1), d)); up = np.cross(d, sd)
        for q in (-1.5, -.5, .5, 1.5): b = foot + sd * q * .062 * k; self.tube("toe", [b - d * .05 * k, b + d * .06 * k + up * .012, b + d * .15 * k - up * .01], np.array([.05, .052, .025]) * k, 6, "coat"); self.tube("claw", [b + d * .13 * k, b + d * .22 * k - up * .03], [.017 * k, .002], 4, "claw")
    def build(self):
        P = self.pose
        # schiena: anche, reni, spalle, collo, testa
        S = dict(calm=[(0, .40, -.86), (0, .74, -.72), (0, 1.16, -.40), (0, 1.52, -.10), (0, 1.86, .06), (0, 2.26, .10), (0, 2.58, .14)], order=[(0, .40, -.86), (0, .76, -.70), (0, 1.18, -.36), (0, 1.50, .02), (-.02, 1.62, .56), (-.06, 1.52, 1.18), (-.10, 1.36, 1.74)],
                 split=[(0, 1.18, -.12), (0, 1.52, -.20), (0, 1.96, -.18), (0, 2.38, -.06), (0, 2.72, .04), (0, 3.02, .16), (.02, 3.22, .34)], down=[(0, .34, -1.10), (0, .46, -.82), (0, .48, -.40), (0, .50, .02), (0, .48, .36), (0, .40, .70), (.0, .30, 1.00)])[P]
        sp = curve([V(*q) for q in S], 25); L = np.linspace(0, 1, 25); r = np.interp(L, [0, .12, .33, .52, .68, .84, 1], [.20, .36, .32, .37, .24, .155, .145]); r = np.minimum(r, sp[:, 1] + .04) if P == "down" else r; self.tube("body", sp, r, 13, "coat", bump=.06, flat=.92, seed=2)
        head = sp[-1]; R = dict(calm=rot(14, 0, 13), order=rot(8, 2, -24), split=rot(34, 0, 9), down=rot(6, 0, 4))[P]; k = 1.42; Q = lambda x, y, z: head + R @ (V(x, y, z) * k); f = (R @ V(1, 0, 0), R @ V(0, 1, 0)); self.tube("skull", [Q(0, -.02, -.14), Q(0, .02, -.08), Q(0, .035, .03), Q(0, .01, .13), Q(0, -.02, .22), Q(0, -.045, .36), Q(0, -.055, .46), Q(0, -.06, .485)], np.array([.05, .125, .140, .115, .080, .062, .052, .012]) * k, 11, "face_", flat=.88, frame=f); self.ball("nose", Q(0, -.030, .475), .034 * k, "nose", 8, 6)
        self.tube("lips", [Q(s * x, y, z) for s, x, y, z in ((-1, .078, -.052, .17), (-1, .060, -.074, .26), (-1, .050, -.092, .38), (1, 0, -.098, .475), (1, .050, -.092, .38), (1, .060, -.074, .26), (1, .078, -.052, .17))], .010 * k, 4, "void")
        for s in (-1, 1):
            self.eye(Q(s * .088, .058, .142), R @ V(s * .45, .10, 1), .0135 * k, 1.0, 0, up=R @ V(0, 1, 0), socket=2.75)     # tondi, spalancati
            e = Q(s * .10, .10, -.05); self.both("ear", [[e - R @ V(.04, 0, .03) * k, e + R @ V(.05, 0, -.03) * k], [e + R @ V(s * .055 - .035, -.045, .015) * k, e + R @ V(s * .055 + .035, -.055, -.05) * k], [e + R @ V(s * .075 - .04, -.22, .02) * k, e + R @ V(s * .075 + .04, -.23, -.04) * k], [e + R @ V(s * .06, -.36, .01) * k, e + R @ V(s * .065, -.36, .0) * k]], "coat")
        # zampe
        if P in ("calm", "order"):
            for s in (-1, 1): x = s * .17; self.leg([(s * .22, 1.42, -.02), (s * .23, 1.05, .14), (x, .62, .20), (x, .22, .24), (x, .07, .28)], [.19, .155, .105, .085, .082], (x, .055, .36), (s * .08, 0, 1)); self.leg([(s * .30, .62, -.66), (s * .46, .60, -.24), (s * .44, .36, -.10), (s * .42, .10, -.26), (s * .43, .07, .02)], [.24, .27, .16, .085, .075], (s * .43, .055, .10), (s * .15, 0, 1))
        elif P == "split":      # si alza in piedi, come una persona
            for s in (-1, 1): self.leg([(s * .16, 1.30, -.12), (s * .22, .98, .10), (s * .22, .62, .20), (s * .20, .34, -.10), (s * .21, .07, .04)], [.26, .23, .125, .075, .075], (s * .21, .055, .14), (s * .12, 0, 1)); self.leg([(s * .26, 2.42, -.02), (s * .42, 2.12, .02), (s * .43, 1.72, .12), (s * .40, 1.36, .20), (s * .39, 1.18, .22)], [.17, .13, .095, .078, .070], (s * .39, 1.10, .23), (0, -1, .12))
        else:
            for s in (-1, 1): self.leg([(s * .30, .44, .10), (s * .46, .28, .30), (s * .34, .10, .80), (s * .24, .07, 1.30)], [.18, .14, .095, .08], (s * .24, .055, 1.38), (s * .04, 0, 1)); self.leg([(s * .30, .42, -.90), (s * .56, .38, -.58), (s * .58, .14, -.50), (s * .56, .07, -.20)], [.24, .25, .12, .075], (s * .56, .055, -.12), (s * .15, 0, 1))
        tail = dict(split=[(0, 1.2, -.3), (0, .7, -.62), (.10, .16, -.80), (.45, .07, -.9), (.8, .06, -.7)]).get(P, [(0, .30, -1.05), (.25, .12, -1.30), (.75, .09, -1.10), (1.02, .08, -.55), (.95, .07, -.05)]); self.tube("tail", curve([V(*q) for q in tail], 13), np.interp(np.linspace(0, 1, 13), [0, .5, 1], [.10, .10, .02]), 7, "coat", bump=.12)
        # pelo lungo come rampicanti, e l'erba che gli e' cresciuta addosso
        rng = np.random.default_rng(4)
        for j in range(210):
            i = int(rng.uniform(1, 23)); a = rng.uniform(-2.7, 2.7); t = unit(sp[i + 1] - sp[i]); up = V(0, 1, 0) - t * t[1]; up = unit(up) if np.linalg.norm(up) > .15 else unit(V(0, 0, -1) - t * -t[2]); sd = np.cross(t, up); d = up * np.cos(a) + sd * np.sin(a); c = sp[i] + d * r[i] * .93; w = unit(np.cross(d, V(.1, 1, .1))) * rng.uniform(.025, .055); LL = rng.uniform(.18, .55) * (1.25 if i < 17 else .8); ff = unit(V(0, -1, 0) + d * .30); g = [[c - w, c + w], [c + d * .05 + ff * LL * .5 - w, c + d * .05 + ff * LL * .5 + w], [c + ff * LL - w * .15, c + ff * LL + w * .15]]; self.both("strand", [[V(q[0], max(q[1], .01), q[2]) for q in b] for b in g], "strand")
        for j in range(120):
            i = int(rng.uniform(1, 19)); a = rng.normal(0, .7) if P != "split" else rng.normal(0, .9); t = unit(sp[i + 1] - sp[i]); up = unit(V(0, 1, -.5) - t * (t[1] - .5 * t[2])); sd = np.cross(t, up); d = up * np.cos(a) + sd * np.sin(a); c = sp[i] + d * r[i] * .96; w = V(rng.normal(), 0, rng.normal()); w = unit(w) * .013; h = rng.uniform(.08, .24); b = V(rng.normal(0, .05), h, rng.normal(0, .05)) + d * .03; self.both("grass", [[c - w, c + w], [c + b * .6 - w * .7, c + b * .6 + w * .7], [c + b + d * .03, c + b + d * .03]], "grass")
        if P != "split": 
            for j in range(90): a = rng.uniform(0, 6.283); q = rng.uniform(.75, 1.35); c = V(np.sin(a) * q * .8, 0, np.cos(a) * q - .25); w = unit(V(rng.normal(), 0, rng.normal())) * .015; h = rng.uniform(.10, .34); b = V(rng.normal(0, .06), h, rng.normal(0, .06)); self.both("grass", [[c - w, c + w], [c + b * .6 - w * .7, c + b * .6 + w * .7], [c + b, c + b]], "grass")
        # l'albero nato sulla schiena
        i = 8; base = sp[i] + V(0, r[i] * .55, -r[i] * .55); tl = dict(calm=V(-.10, 1, -.42), order=V(-.10, 1, -.42), split=V(-.42, .55, -1), down=V(-.30, 1, -.35))[P]; tl = unit(tl); H = 1.28
        def limb_(p, d, L, w, depth):
            e = p + d * L; m = (p + e) / 2 + V(rng.normal(0, .05), 0, rng.normal(0, .05)) * L; self.tube("bark", [p, m, e], [w, w * .82, w * .62], 6 if depth else 7, "bark", bump=.10)
            if depth >= 3:
                for q in range(5): c = e + V(*rng.normal(0, .07, 3)); u = unit(V(*rng.normal(0, 1, 3))) * .05; v = unit(np.cross(u, V(.3, 1, .2))) * .032; self.both("leaf", [[c - u, c - u], [c - v, c + v], [c + u, c + u]], "leaf")
                return
            for q in range(2 if depth else 3): a = unit(V(*rng.normal(0, 1, 3)) - d * 0); nd = unit(d * 1.05 + a * .75 + V(0, .30, 0)); limb_(e, nd, L * .68, w * .60, depth + 1)
        limb_(base - tl * .1, tl, H * .46, .075, 0)
        # collare, guinzaglio, e il cappio che nessuno tiene
        i = 18 if P != "down" else 17; t = unit(sp[i + 1] - sp[i - 1]); a = unit(np.cross(t, V(1, 0, .01))); b = np.cross(t, a); rr = r[i] * 1.08; self.tube("collar", [sp[i] + (a * np.cos(x) + b * np.sin(x)) * rr for x in np.linspace(0, 6.283, 17)], .042, 6, "old", flat=1.9); front = max((sp[i] + (a * np.cos(x) + b * np.sin(x)) * rr for x in np.linspace(0, 6.283, 33)), key=lambda q: q[2] - .3 * q[1]); self.ring(front + V(0, -.05, .03), rot(0, 70, 0), .055, .014, 0, 360, 11, "gold", 5)
        hold = V(-1.02, 1.62, 1.62) if P != "down" else V(-.95, .03, 1.75); q0 = front + V(0, -.08, .05); sag = dict(calm=.03, order=.55, split=.02, down=.0)[P]
        if P == "down": line = curve([q0, V(-.30, .06, 1.45), V(-.62, .03, 1.30), V(-.80, .03, 1.62), hold], 14); line[:, 1] = np.maximum(line[:, 1], .025)
        else: line = curve([q0, (q0 + hold) / 2 - V(0, sag, 0), hold], 12)
        self.tube("leash", line, .024, 6, "old", flat=.6); d = unit(line[-1] - line[-2]); u = unit(np.cross(d, V(0, 0, 1) if P != "down" else V(0, 1, 0))); u = u if P == "down" or u[1] > 0 else -u
        self.tube("loop", [hold + d * (.13 - .13 * np.cos(x)) + u * np.sin(x) * .095 for x in np.linspace(0, 6.283, 15)], .022, 6, "old", flat=.6); self.tube("knot", [hold - d * .06, hold, hold + d * .03], [.03, .042, .03], 6, "old")
if __name__ == "__main__": run(Fedele, "fedele")
