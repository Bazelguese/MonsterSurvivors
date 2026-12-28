"""LA VOLIERA: ogni uccello ha imparato la voce di qualcuno che non c'e' piu'. Li tiene chiusi perche' non la scordino."""
from third import *
class Voliera(Draft):
    ATLAS = 2400; DENSITY = 105.; REACH = 2.5; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        old = lambda t: np.where((noise(t["p"] * 7, 23) * .6 + noise(t["p"] * 22, 24) * .4 > .58)[:, None], ramp(hexes('060a09 14211d 28423a 47675b 74907f a8bba8'), t["base"] * .85 + .02, t["r"], t["c"]), ramp(PAL["brass"], t["base"] * .95 + .10, t["r"], t["c"]))
        return dict(old=old, plumage=lambda t: ramp(PAL["jet"], t["base"] * .9 + .20 * (noise(t["p"] * V(40, 16, 40), 6) - .5) + .10, t["r"], t["c"]), beak=plain("bone", -.10), white=lambda t: ramp(PAL["linen"], t["base"] * .85 + .15, t["r"], t["c"]), claw=plain("brass", .02, 1., (30, 60, 30)), velvet=lambda t: ramp(PAL["wine"], t["base"] * .78 + .10 * (noise(t["p"] * V(7, 1.1, 7), 9) - .5) - .16, t["r"], t["c"]), velvetin=cloth("wine", "wine", -.26), wire=lambda t: ramp(PAL["brass"], t["base"] * .8 + .20, t["r"], t["c"]), floor=plain("oak", -.05))
    def bird(self, c, R=np.eye(3), k=1.0, tilt=0., look=None, white=False):
        """Un uccello che ripete: becco curvo, coda lunga, la testa piegata."""
        Q = lambda x, y, z: V(*c) + R @ (V(x, y, z) * k); r = lambda *a: np.array(a) * k; pt = "white" if white else "plumage"; self.tube("bod", [Q(0, -.10, -.14), Q(0, -.02, -.08), Q(0, .10, .0), Q(0, .20, .05), Q(0, .26, .06)], r(.02, .070, .092, .070, .05), 7, pt); self.tube("tailx", [Q(0, -.04, -.08), Q(0, -.22, -.15), Q(0, -.44, -.18)], r(.05, .042, .012), 5, pt, flat=.4)
        L = (look if look is not None else R) @ rot(0, 0, tilt); h = Q(0, .32, .07); H = lambda x, y, z: h + L @ (V(x, y, z) * k); self.ball("headb", h, .078 * k, pt, 8, 6, (1, .95, 1.08), L); self.tube("beakx", [H(0, .012, .05), H(0, .010, .105), H(0, -.022, .140), H(0, -.062, .135)], r(.036, .032, .018, .002), 5, "beak")
        for s in (-1, 1): self.eye(H(s * .052, .022, .052), L @ V(s * .7, .1, .8), .0225 * k, .95, 0, up=L @ V(0, 1, 0)); self.tube("wingx", [Q(s * .07, .17, .02), Q(s * .098, .04, -.05), Q(s * .055, -.16, -.13)], r(.022, .046, .005), 5, pt, flat=.5)
    def cage(self, C, r, h, dome, n, T, bars=True, door=None, hoops=3):
        """Gabbia a cupola. C = centro del pavimento, T = come e' girata."""
        C = V(*C); W = lambda x, y, z: C + T @ V(x, y, z); prof = lambda s: (r * np.interp(s, [0, .02, .12, .5, .60, .72, .84, .93, 1.0], [1, 1, 1, 1, .98, .84, .56, .27, .03]), np.interp(s, [0, .5, .60, .72, .84, .93, 1.0], [0, h, h + dome * .30, h + dome * .66, h + dome * .88, h + dome * .97, h + dome * 1.06]))
        self.lathe("floorx", C, [(.01, -.10), (r * .92, -.10), (r * 1.08, -.05), (r * 1.08, .02), (r * 1.0, .04), (.01, .04)], 24, "old", T)
        if bars:
            for i in range(n):
                a = 2 * np.pi * i / n
                if door and abs(np.angle(np.exp(1j * (a - np.radians(door[0]))))) < np.radians(door[1]): self.tube("bar", [W(np.sin(a) * prof(s)[0], prof(s)[1], np.cos(a) * prof(s)[0]) for s in np.linspace(.46, 1, 8)], .014, 4, "wire"); continue
                self.tube("bar", [W(np.sin(a) * prof(s)[0], prof(s)[1], np.cos(a) * prof(s)[0]) for s in (0, .25, .5, .60, .66, .72, .78, .84, .93, 1)], .015, 4, "wire")
            for y in np.linspace(h * .36, h, hoops): gap = door and y < h * .9; a0, a1 = (np.radians(door[0] + door[1]), np.radians(door[0] - door[1] + 360)) if gap else (0, 2 * np.pi); self.tube("hoop", [W(np.sin(a) * r * 1.005, y, np.cos(a) * r * 1.005) for a in np.linspace(a0, a1, 33)], .026 if y > h * .9 else .017, 5, "old")
            m = 16
            for i in range(m): a = 2 * np.pi * i / m; self.tube("curl", curve([W(np.sin(a) * r * 1.0, h, np.cos(a) * r * 1.0), W(np.sin(a) * r * 1.10, h + .09, np.cos(a) * r * 1.10), W(np.sin(a) * r * 1.16, h + .02, np.cos(a) * r * 1.16), W(np.sin(a) * r * 1.10, h - .02, np.cos(a) * r * 1.10)], 7), .013, 4, "wire")
            t = h + dome * 1.02; self.lathe("fin", W(0, t, 0), [(.10, 0), (.13, .03), (.05, .08), (.035, .16), (.075, .21), (.06, .27), (.02, .32), (.035, .37), (.002, .52)], 8, "old", T)
    def leg(self, a, kn, ft, k=1.0):
        """Zampa d'uccello, di ottone: ginocchio all'indietro e quattro dita."""
        a, n, f = V(*a), V(*kn), V(*ft); self.tube("thigh", curve([a, a * .5 + n * .5, n], 6), np.array([.085, .080, .065, .050, .044, .050]) * k, 7, "old"); self.tube("shank", curve([n, n * .5 + f * .5, f + V(0, .06, 0)], 7), np.array([.050, .040, .034, .032, .032, .036, .046]) * k, 6, "claw"); o = unit(V(f[0], 0, f[2] + 1e-6)); y = np.arctan2(o[0], o[2])
        for d in (-.55, 0, .55, np.pi): q = V(np.sin(y + d), 0, np.cos(y + d)); self.tube("toe", [f + V(0, .06, 0), f + q * .14 * k + V(0, .075, 0), f + q * .27 * k + V(0, .035, 0), f + q * .36 * k + V(0, .0, 0)], np.array([.036, .030, .024, .004]) * k, 5, "claw")
    def build(self):
        P = self.pose; rng = np.random.default_rng(4); I = np.eye(3); LK = rot(2, -10, 0); tl = lambda i: 38 if i % 7 else -34
        if P in ("calm", "order"):
            Y = 1.30; W5 = P == 'calm'; self.cage((0, Y, 0), 1.12, 1.42, .82, 34, I, True, (-14, 17) if P == "order" else None)
            for s in (-1, 1): self.cage((s * 1.62, Y - .02, -.05), .62, .92, .52, 22, I, hoops=2)
            slots = [(-.62, 1.0, .35), (-.18, 1.0, .35), (.26, 1.0, .35), (.68, 1.0, .35), (-.45, .52, .62), (.05, .52, .62), (.50, .52, .62), (-.75, .52, .05), (.80, .52, .05), (-.40, 1.42, .1), (.06, 1.42, .1), (.50, 1.42, .1), (-.2, .16, .5), (.36, .16, .5)]
            for y, z, w in ((1.0, .35, .98), (.52, .62, .85), (.52, .05, 1.05), (1.42, .1, 1.0)): self.tube("perch", [V(-w, Y + y - .10, z), V(w, Y + y - .10, z)], .022, 5, "floor")
            for i, (x, y, z) in enumerate(slots): self.bird((x, Y + y + .03, z), rot(0, -x * 14, 0), 1.12, tl(i), LK, W5 and i == 5)
            for s in (-1, 1):
                self.tube("perch", [V(s * 1.62 - .5, Y + .42, .10), V(s * 1.62 + .5, Y + .42, .10)], .02, 5, "floor"); self.tube("perch", [V(s * 1.62 - .5, Y + .86, .0), V(s * 1.62 + .5, Y + .86, .0)], .02, 5, "floor"); [self.bird((s * 1.62 + x, Y + y, z), rot(0, -s * 10, 0), 1.0, tl(j + 2), LK) for j, (x, y, z) in enumerate(((-.24, .53, .10), (.20, .53, .10), (0, .97, .0), (-.1, .16, .2)))]
            [self.bird((x, y, z), rot(0, -10, 0), 1.0, 38, LK) for x, y, z in ((-1.62, Y + 1.90, -.05),)]
            for (x, z, kx, kz, fx, fz) in ((-.75, .55, -1.05, 1.05, -.95, .95), (.75, .55, 1.05, 1.02, .92, 1.0), (-1.70, .25, -2.25, .55, -2.10, .60), (1.70, .25, 2.25, .55, 2.12, .55), (-1.0, -.7, -1.35, -1.15, -1.25, -1.05), (1.0, -.7, 1.35, -1.15, 1.25, -1.1)): self.leg((x, Y - .06, z), (kx, .72, kz * 1.0 - .28), (fx, 0, fz), 1.15)
            # il telo che la copre di notte, tirato via a meta'
            n = 30; A = np.radians(np.linspace(98, 262, n)); top = [V(np.sin(a) * .30, Y + 2.22, np.cos(a) * .30 - .02) for a in A]; g = []
            for q, y in ((.30, 2.24), (.72, 2.12), (1.05, 1.86), (1.22, 1.46), (1.24, 1.05), (1.28, .55), (1.32, .0), (1.38, -.45)): g.append([V(np.sin(a) * (q + .05 * np.sin(j * 1.9) * min(1, (2.3 - y))) * (1 + .75 * smooth(1.55, .6, y) * abs(np.sin(a)) ** 3 * .75), Y + y + (.12 * np.sin(j * 1.3) if y < -.3 else 0), np.cos(a) * (q + .05 * np.sin(j * 1.9) * min(1, (2.3 - y)))) for j, a in enumerate(A)])
            self.both("drape", g, "velvet", "velvetin")
            if P == "order":   # lo sportello si apre, e ne esce uno solo, sul trespolo
                d = [V(-1.06 - .42 * u, Y + v, 1.02 + .30 * u) for v in (0, 1.18) for u in (0, 1)]; [self.tube("dbar", [d[0] * (1 - u) + d[1] * u, d[2] * (1 - u) + d[3] * u], .015, 4, "wire") for u in np.linspace(0, 1, 6)]; self.tube("dframe", [d[0], d[1], d[3], d[2], d[0]], .024, 5, "old"); e = V(-1.25, 1.75, 3.05); self.tube("arm", curve([V(-.1, Y + .30, .1), V(-.35, Y + .35, 1.2), V(-.75, 2.15, 2.3), e + V(0, -.20, 0)], 14), np.linspace(.06, .034, 14), 6, "old"); self.tube("perch", [e + V(-.55, -.18, .0), e + V(.55, -.18, .0)], .034, 6, "floor"); self.bird(e, rot(6, -12, 0), 2.1, 40, rot(8, -14, 0), True); [self.bird(e + V(x, -.02, 0), rot(0, -12, 0), 1.15, 38, rot(4, -14, 0)) for x in (-.42, .42)]
        if P == "split":   # si apre come un ombrello: le sbarre sono zampe, e la gabbia adesso siete voi dentro
            T = V(0, 3.25, 0); self.lathe("cap", T, [(.01, -.16), (.50, -.12), (.56, -.02), (.48, .05), (.40, .20), (.20, .36), (.10, .40), (.13, .43), (.05, .48), (.035, .56), (.075, .61), (.06, .67), (.02, .72), (.035, .77), (.002, .95)], 20, "old"); n = 26; tips = []
            for i in range(n):
                a = 2 * np.pi * (i + .5) / n; o = V(np.sin(a), 0, np.cos(a)); s = 1 + .05 * np.sin(i * 2.7); f = V(o[0] * 2.72 * s, 0, o[2] * 2.35 * s); kn = V(o[0] * 1.75, 4.02 + .20 * np.sin(i * 1.7), o[2] * 1.45); el = V(o[0] * 2.62, 2.35, o[2] * 2.2); p = curve([T + o * .50, kn, el, f], 16); self.tube("rib", p, np.interp(np.linspace(0, 1, 16), [0, .33, .66, 1], [.034, .030, .024, .009]), 5, "wire"); self.ball("joint", p[5], .052, "old", 6, 5); self.ball("joint", p[10], .040, "old", 6, 5); tips.append(p)
            for j, w in ((5, .018), (8, .014), (11, .014)): self.tube("hoop", [tips[i % n][j] for i in range(n + 1)], w, 4, "old")
            k = 0
            for i, p in enumerate(tips):
                for j in ((5, 9) if i % 2 else (3, 7)):
                    if rng.random() < .80: q = p[j]; k += 1; self.bird(q + V(0, .16, 0), rot(0, -q[0] * 8, 0), 1.25, tl(k), rot(6, -q[0] * 6 - 6, 0))
            for x, a in ((-.7, 0), (0, 0), (.7, 0)): y = 1.75 + .35 * (x == 0); [self.tube("rope", [T + V(x * .5 + q * .10, -.12, .1), V(x + q * .22, y, .35)], .010, 3, "wire") for q in (-1, 1)]; self.tube("perch", [V(x - .28, y, .35), V(x + .28, y, .35)], .024, 5, "floor")
            self.bird((0, 2.27, .35), I, 1.7, 40, LK, True)
        if P == "down":
            T = rot(0, 0, 0) @ rot(0, -24, 0) @ rot(0, 0, 82); self.cage((.95, 1.12, -.2), 1.12, 1.42, .82, 34, T, True, (-100, 17)); self.cage((1.9, .62, 1.0), .62, .92, .52, 22, rot(0, 50, 0) @ rot(84, 0, 0), hoops=2)
            for i, (x, z) in enumerate(((.55, .15), (.05, .1), (-.35, .3), (-.75, .35))): self.bird((x, 2.38 - .10 * (i == 3), -.15 + z * .4), rot(0, -10, 0), 1.2, tl(i + 1), LK, i == 2)
            for i, (x, z) in enumerate(((-.55, 1.45), (.1, 1.75), (.62, 1.35), (-1.35, 1.15), (-.95, 1.9), (-2.0, .5), (2.75, 1.2))): self.bird((x, .20, z), rot(0, -x * 12, 0) @ rot(48, 0, 0), 1.25, tl(i + 2), LK)
            for (a, kn, f) in (((1.0, 1.4, -.9), (1.75, 1.9, -1.2), (2.35, 1.05, -1.0)), ((1.05, .7, .7), (1.6, .9, 1.4), (1.4, .06, 1.9)), ((1.1, 1.7, .2), (1.9, 2.3, .3), (2.5, 1.5, .6))): self.leg(a, kn, f, 1.1)
            n = 26; g = [[V(-.2 + 2.6 * u + .1 * np.sin(v * 9), .05 + .50 * np.exp(-((u - .45) / .3) ** 2 - ((v - .2) / .35) ** 2) + .05 * abs(np.sin(u * 17 + v * 8)), -2.0 + 1.5 * v + .08 * np.sin(u * 13)) for u in np.linspace(0, 1, n)] for v in np.linspace(0, 1, 14)]; self.both("drape", g, "velvet", "velvetin")
if __name__ == "__main__": run(Voliera, "voliera")
