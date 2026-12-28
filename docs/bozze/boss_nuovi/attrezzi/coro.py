"""IL CORO: tante maschere, la stessa faccia. Si girano tutte insieme."""
from quiet import *
class Coro(Draft):
    ATLAS = 2300; DENSITY = 120.; REACH = 2.2; BASE = dict(shift=(0, 0, 0)); POSES = dict(calm={}, order={}, split={}, down={})
    def materials(self): return dict(sheath=fur(PAL["ink"], .02, (34, 6, 34), .6), rag=fur(PAL["ink"], .06, (50, 6, 50), .7))
    def rags(self, sp, r, n, seed, floor=True):
        rng = np.random.default_rng(seed)
        for k in range(n):
            i = int(rng.uniform(0, len(sp) - 2)); a = rng.uniform(0, 6.283); t = unit(sp[i + 1] - sp[i]); x = unit(np.cross(t, V(.13, 1, .2))); y = np.cross(t, x); d = x * np.cos(a) + y * np.sin(a); c = sp[i] + d * r[i] * .95; w = unit(np.cross(d, V(.1, 1, .1))) * rng.uniform(.05, .10); L = rng.uniform(.18, .42); f = unit(V(0, -1, 0) + d * .55)
            g = [[c - w, c + w], [c + d * .06 + f * L * .5 - w, c + d * .06 + f * L * .5 + w], [c + f * L - w * .1, c + f * L + w * .1]]; self.both("rag", [[V(q[0], max(q[1], .01), q[2]) for q in b] for b in g], "rag")
    def build(self):
        P = self.pose
        if P in ("calm", "order"):
            up = [(0, 2.55, .02), (.06, 3.02, .34)] if P == "calm" else [(-.05, 2.35, .55), (-.10, 2.52, 1.25)]
            sp = curve([V(*q) for q in [(.7, .10, -2.0), (-.6, .20, -1.7), (-1.25, .28, -.7), (-.75, .30, .45), (.45, .32, .60), (1.12, .42, -.25), (.62, .85, -.85), (-.05, 1.55, -.55)] + up], 46); r = np.interp(np.linspace(0, 1, 46), [0, .12, .5, .8, .95, 1], [.04, .22, .34, .33, .26, .14])
            self.tube("sheath", sp, r, 11, "sheath", bump=.08); self.rags(sp, r, 190, 3); m = "mask_shut" if P == "calm" else "mask_open"; rng = np.random.default_rng(5)
            def put(i, a, k=.50, out=1.0):
                t = unit(sp[min(i + 1, 45)] - sp[i - 1]); f = V(0, .25, 1); f = unit(f - t * (f @ t)); s = np.cross(t, f); a = np.radians(a); d = f * np.cos(a) + s * np.sin(a); c = sp[i] + d * (r[i] * out + .04); R = rot(rng.normal(0, 3) + (6 if c[1] > 1.4 else -6), np.degrees(np.arctan2(-c[0] * .10, 1)) + rng.normal(0, 3), rng.normal(0, 7)); self.tube("stem", [sp[i], c + R @ V(0, 0, .02)], [.10, .05], 5, "sheath"); self.mask(c, R, k, m)
            for i in (43, 39, 35, 31, 27): put(i, -48 if i % 8 < 4 else -58); put(i, 48); put(i - 2, 0)
            for i in range(4, 26, 3): put(i, 28); put(i + 1, -36)
            put(45, 0, .56, .2)
        elif P == "split":      # le maschere si staccano e fanno una faccia sola, enorme
            C = V(0, 2.0, .1); pts = []
            for k in range(17): a = 2 * np.pi * k / 17; pts.append((np.sin(a) * 1.22 * (1 - .12 * (np.cos(a) < 0)), np.cos(a) * 1.62, -.22, 0))
            for s in (-1, 1): pts += [(s * .30, .52, .02, 0), (s * .62, .56, -.02, 0), (s * .46, .26, .02, 0), (s * .48, .84, -.02, 0)]
            for k in range(8): a = 2 * np.pi * k / 8 + .39; pts.append((np.sin(a) * .40, -.72 + np.cos(a) * .44, .06, 1))
            rng = np.random.default_rng(2)
            for x, y, z, o in pts: self.mask(C + V(x, y, z), rot(rng.normal(-3, 4), -x * 9, rng.normal(0, 6)), .48, "mask_open")
            for k in range(26):  # fili di stoffa fra una maschera e l'altra
                i, j = rng.integers(0, len(pts), 2); a, b = C + V(*pts[i][:3]) + V(0, 0, -.06), C + V(*pts[j][:3]) + V(0, 0, -.06); self.tube("thread", curve([a, (a + b) / 2 + V(0, -.22, -.15), b], 7), .008, 3, "sheath")
            sp = curve([V(*q) for q in [(.7, .06, -1.9), (-.7, .08, -1.6), (-1.3, .10, -.6), (-.7, .10, .5), (.5, .10, .55), (1.0, .12, -.2), (.4, .35, -.8), (0, .8, -.5)]], 34); r = np.interp(np.linspace(0, 1, 34), [0, .2, .8, 1], [.05, .30, .28, .06]); self.tube("sheath", sp, np.minimum(r, .30), 10, "sheath", flat=.35, frame=None, bump=.12); self.rags(sp, r * .6, 90, 6)
        else:
            sp = curve([V(*q) for q in [(.7, .06, -1.7), (-.7, .10, -1.4), (-1.3, .12, -.5), (-.7, .14, .5), (.5, .14, .5), (1.0, .14, -.3), (.2, .22, -.5)]], 34); r = np.interp(np.linspace(0, 1, 34), [0, .2, .8, 1], [.05, .26, .26, .10]); self.tube("sheath", sp, r, 10, "sheath", flat=.5, bump=.14); self.rags(sp, r * .7, 110, 6); rng = np.random.default_rng(9)
            for k in range(33): a = rng.uniform(0, 6.283); q = np.sqrt(rng.random()); self.mask((np.sin(a) * 1.55 * q, .12 + .34 * (1 - q) + .1 * rng.random(), np.cos(a) * 1.25 * q + .15), rot(-52 + rng.normal(0, 24), rng.normal(0, 26), rng.normal(0, 50)), .50, "mask_shut")
if __name__ == "__main__": run(Coro, "coro")
