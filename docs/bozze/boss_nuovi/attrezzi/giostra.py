"""LA GIOSTRA: le ha rifatte di legno, cosi' non se ne va piu' nessuna. I corpi girano, le teste guardano te."""
from quiet import *
TONE = ["cream", "wine", "sage", "navy", "mustard", "rose", "cream", "sage"]
def aged(pal, much=.30):
    f = chipped(pal, much=much)
    def h(t): c = f(t); k = (.62 + .30 * noise(t['p'] * V(5, 1.4, 5), 77))[:, None]; m = c.mean(1, keepdims=True); return (c * .78 + m * .22) * k
    return h
class Giostra(Draft):
    ATLAS = 2100; DENSITY = 110.; REACH = 2.1; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self):
        A, B = aged("cream"), aged("wine"); d = dict(stripe=two(A, B, lambda t: (t["u"] * 12) % 1 < .5), stripein=lambda t: ramp(PAL["wood"], t["base"] * .55, t["r"], t["c"]), rimgold=two(plain("gold", -.10), B, lambda t: np.abs(((t["u"] * 24) % 1) - .5) < .30), deck=two(plain("wood", -.05), chipped("wine"), lambda t: (t["u"] * 24) % 1 < .5), brass=metal("gold", .5), bulb=lamp((255, 214, 140)), bulboff=plain("grey", -.1))
        for i, c in enumerate(TONE): d["w%d" % i] = aged(c, .36)
        d["glassy"] = lambda t: ramp(PAL["sage"], t["base"] * .5 + .5 * (np.abs(((t["u"] * 8) % 1) - .5) > .4), t["r"], t["c"]); return d
    def beast(self, i, c, Rb, look, k=1.0, pole=None):
        """Una bestia di legno: corpo girato come Rb, testa girata come look."""
        T = lambda x, y, z: V(*c) + Rb @ (V(x, y, z) * k); w = "w%d" % i; r = lambda *a: np.array(a) * k; f = (Rb @ V(1, 0, 0), Rb @ V(0, 1, 0)); kind = i % 4
        self.tube("body", [T(0, .02, -.36), T(0, .03, -.28), T(0, 0, -.10), T(0, -.01, .10), T(0, .03, .26), T(0, .05, .34)], r(.03, .135, .150, .145, .150, .06), 9, w, flat=1.12, frame=f)
        self.tube("saddle", [T(np.sin(a) * .165, .01 + np.cos(a) * .180, 0) for a in np.linspace(-2.1, 2.1, 9)], .05 * k, 5, "brass" if kind == 1 else "w%d" % ((i + 1) % 8), flat=.4)
        h = T(0, .40, .42); Q = lambda x, y, z: h + look @ (V(x, y, z) * k * 1.34); self.tube("neck", curve([T(0, .06, .22), T(0, .25, .34), Q(0, -.06, -.05), Q(0, .0, -.01)], 6), r(.14, .115, .098, .09, .085, .075), 8, w, flat=.8)
        g = (look @ V(1, 0, 0), look @ V(0, 1, 0)); snout = dict([(0, .30), (1, .24), (2, .16), (3, .27)])[kind]; self.tube("muzz", [Q(0, .01, -.11), Q(0, .03, -.05), Q(0, .025, .04), Q(0, .0, .12), Q(0, -.025, snout), Q(0, -.03, snout + .035)], r(.04, .131, .141, .104, .075, .016), 9, w, flat=.95, frame=g)
        self.tube("smile", [Q(s * x, y, z) for s, x, y, z in ((-1, .083, .012, .085), (-1, .066, -.030, .14), (-1, .040, -.048, snout * .92), (1, 0, -.052, snout + .025), (1, .040, -.048, snout * .92), (1, .066, -.030, .14), (1, .083, .012, .085))], .011 * k, 4, "void")
        for s in (-1, 1):
            self.eye(Q(s * .076, .060, .094), look @ V(s * .50, .20, 1), .0215 * k, .95, 0, up=look @ V(0, 1, 0), socket=1.75)
            if kind == 0: self.tube("ear", [Q(s * .055, .10, -.03), Q(s * .07, .18, -.03), Q(s * .06, .22, -.02)], r(.035, .03, .003), 5, w, flat=.5)
            if kind == 1: self.tube("horn", curve([Q(s * .06, .09, -.04), Q(s * .16, .17, -.08), Q(s * .20, .29, -.04), Q(s * .15, .36, .0)], 6), r(.03, .028, .024, .018, .011, .002), 5, "wood")
            if kind == 2: self.tube("ear", [Q(s * .05, .09, -.03), Q(s * .07, .26, -.05), Q(s * .10, .40, -.10)], r(.03, .045, .006), 6, w, flat=.4)
            if kind == 3: self.tube("ear", [Q(s * .075, .08, -.03), Q(s * .15, .12, -.03), Q(s * .19, .10, -.02)], r(.04, .05, .008), 6, w, flat=.4)
        for (x, z, kx, ky, kz, fx, fy, fz) in ((.09, .24, .10, -.22, .40, .10, -.36, .27), (-.09, .24, -.10, -.18, .44, -.10, -.36, .42), (.09, -.26, .10, -.22, -.30, .10, -.42, -.46), (-.09, -.26, -.10, -.24, -.20, -.10, -.44, -.32)):
            self.tube("leg", [T(x, -.04, z), T(kx, ky, kz), T(fx, fy, fz)], r(.066, .038, .028), 6, w); self.tube("hoof", [T(fx, fy, fz), T(fx, fy - .05, fz + .015), T(fx, fy - .055, fz + .015)], r(.03, .046, .004), 6, "void" if kind < 2 else "wood")
        self.tube("tail", curve([T(0, .06, -.34), T(0, .10, -.46), T(0, -.06, -.52), T(0, -.20, -.48)], 6), r(.02, .04, .05, .045, .03, .004), 6, "wood", flat=.7)
        if pole: a, b = V(*pole[0]), V(*pole[1]); self.tube("pole", [a, a * .5 + b * .5, b], .021, 6, "brass")
    def after(self, q):
        if self.pose == "down": q = rot(13, 0, 17) @ (q - V(0, .7, 0)) + V(.05, .42, 0)
        return q
    def build(self):
        P = self.pose; y0 = .74; lift = .32 if P == "split" else 0.; roof = 2.30 + lift; F = lambda y, *r: None
        self.tube("deck", [V(0, y0 - .10, 0), V(0, y0 - .10, 0), V(0, y0, 0), V(0, y0 + .005, 0)], [.05, 1.36, 1.42, .05], 24, "deck"); self.tube("deckrim", [V(np.sin(a) * 1.42, y0 - .04, np.cos(a) * 1.42) for a in np.linspace(0, 2 * np.pi, 33)], .055, 5, "brass")
        self.tube("column", [V(0, y0, 0), V(0, 1.2, 0), V(0, roof, 0)], [.30, .24, .28], 10, "glassy"); self.tube("ring", [V(0, 1.42, 0), V(0, 1.50, 0), V(0, 1.58, 0)], [.26, .32, .26], 10, "brass")
        self.tube("roof", [V(0, roof, 0), V(0, roof + .10, 0), V(0, roof + .42, 0), V(0, roof + .72, 0), V(0, roof + 1.0, 0)], [1.62, 1.55, .98, .50, .05], 24, "stripe"); self.tube("roofin", [V(0, roof + .55, 0), V(0, roof + .02, 0)], [.05, 1.58], 24, "stripein"); self.m.sheet("under", [[V(np.sin(a) * r, roof + .02 + (1.58 - r) * .15, np.cos(a) * r) for a in np.linspace(0, 2 * np.pi, 25)[:-1]] for r in (1.58, .8, .1)], ONE, closed=True, paint="stripein", settled=True, flip=False)
        n = 48; rng = np.random.default_rng(3); val = [[V(np.sin(a) * r, roof + dy - (0 if j < 2 else .10 * abs(np.sin(a * 12))) - (.0 if j < 2 else .05 * (rng.random() > .8)), np.cos(a) * r) for a in np.linspace(0, 2 * np.pi, n * 2 + 1)] for j, (r, dy) in enumerate(((1.63, .07), (1.645, -.08), (1.63, -.17)))]; self.both("valance", val, "stripe", "stripein")
        for k in range(24): a = 2 * np.pi * k / 24; self.ball("bulb", V(np.sin(a) * 1.67, roof + .05, np.cos(a) * 1.67), .036, "bulb" if (k * 7) % 5 and P != "down" else "bulboff", 6, 5)
        for k in range(3): a = np.radians((-26, 0, 26)[k]); c = V(np.sin(a) * 1.20, roof + .44, np.cos(a) * 1.20); self.ball("big", c, .115, "bulb" if P != "down" and (P != "calm" or k == 0) else "bulboff", 9, 7); self.tube("collar", [c - V(np.sin(a) * .07, .03, np.cos(a) * .07), c - V(np.sin(a) * .02, .0, np.cos(a) * .02)], [.13, .12], 9, "brass")
        self.tube("finial", [V(0, roof + .94, 0), V(0, roof + 1.06, 0), V(0, roof + 1.18, 0), V(0, roof + 1.38, 0)], [.06, .10, .05, .004], 8, "brass")
        # le bestie: il corpo gira in tondo, la testa no
        for i in range(8):
            a = 2 * np.pi * i / 8 + .20; out = V(np.sin(a), 0, np.cos(a)); yaw = np.degrees(a) + 90; y = 1.25 + .11 * np.sin(i * 2.4); r = 1.04; rl = np.random.default_rng(i).normal(0, 5)
            c = out * r + V(0, y, 0); face = rot(-2, -c[0] * 9, rl)
            if P == "split":    # gira cosi' forte che volano fuori
                c = out * 1.98 + V(0, 1.72 + .16 * np.sin(i * 2.4), 0); top = out * 1.30 + V(0, roof, 0); tl = axis_rot((np.cos(a), 0, -np.sin(a)), -44); self.beast(i, c, tl @ rot(0, yaw, 0), face, 1.12, (top, c + unit(c - top) * .30))
            elif P == "order" and i == 0:
                c = V(-.10, .95, 2.35); self.beast(i, c, rot(-8, -4, 4), rot(4, 0, 8), 1.35, (V(.0, 1.46, .30), c + V(0, .02, .20))); self.tube("arm", curve([V(0, 1.46, .1), V(-.05, 1.40, 1.0), c + V(0, .10, -.30)], 6), [.05, .045, .04, .04, .035, .03], 6, "brass")
            elif P == "down" and i in (0, 2, 7): c = out * 1.75 + V(0, .98 - .18 * (i == 2), 0); self.beast(i, c, rot(0, yaw, 80), face @ rot(0, 0, 50), 1.0, None)
            else: self.beast(i, c, rot(0, yaw, 0), face, 1.0, (out * r + V(0, y0, 0), out * r + V(0, roof + .05, 0)))
        # cammina su zampe di legno
        for k in range(10):
            a = 2 * np.pi * k / 10 + .31; o = V(np.sin(a), 0, np.cos(a)); s = .10 * np.sin(k * 2.3); w = "w%d" % (k % 8); kn = o * (1.62 if P != "down" else 1.75) + V(0, .52 if P != "down" else .30, 0); ft = o * (1.42 + s) + V(0, .06, 0); self.tube("leg", [o * 1.18 + V(0, y0 - .08, 0), kn, (kn + ft) / 2 - o * .03, ft], [.10, .075, .050, .045], 7, w); self.tube("hoof", [ft + V(0, .02, 0), ft - V(0, .045, 0), ft - V(0, .05, 0)], [.05, .078, .005], 7, "void"); self.ball("knee", kn, .078, "brass", 7, 5)
if __name__ == "__main__": run(Giostra, "giostra")
