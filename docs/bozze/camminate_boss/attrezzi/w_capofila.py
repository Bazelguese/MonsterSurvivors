"""IL CAPOFILA cammina all'indietro: verso di te vengono i talloni."""
from moving import *
import capofila as C
AN = C.AN
class Body(C.Capofila):
    def materials(self): return dict(super().materials(), foot=hide("ash", .3, .02))
    def build(self):
        P, o = self.pose, self.o; g = o.get; big = P == "split"; op = g("op", 1.); n = g("lean", 0.); sx = g("sx", 0.); br = g("br", 0.); tw = g("tw", 0.); dy = g("dy", 0.)
        T = Trunk([(0, 1.42 + dy, -.12), (sx * .25, 1.80 + dy, -.02), (sx * .65, 2.35 + dy, .10 + n * .35), (sx, 2.88 + dy - .10 * n * n, .12 + n), (sx * 1.05, 3.20 + dy - .30 * n * n, -.10 + n * 1.12), (sx * 1.05, 3.34 + dy - .42 * n * n, -.34 + n * 1.20)], [.36, .29, .50 + br * .02, .68 + br * .03, .44, .15], [.28, .23, .34 + br * .02, .36 + br * .03, .26, .13], lambda v: (-np.cos(np.radians(tw * v)), 0, np.sin(np.radians(tw * v))))
        self.trunk(T, "back", 40, AN, 64, density=1.7)
        fr = lambda v, a: (T.at(v, a, 1.0), T.way(v, a), -T.pick(T.s, v)); up = lambda v: unit(T.pick(T.c, v + .05) - T.pick(T.c, v - .05))
        if not big:
            for s in (-1, 1): p, w, x = fr(.655, 180 + s * 38); self.eye(p + w * (.055 if g("eye", 1.) > .05 else -.05), w, .074, .006 + .20 * g("eye", 1.), s * -.16, up=up(.655))
        else:
            v0 = .47; p, w, x = fr(v0, 180); y = up(v0); y = unit(y - w * (w @ y)); W, H = .05 + .29 * op, .52 + .28 * op; Cc = p + w * .02; bend = lambda a: -.10 * np.cos(np.radians(a)) ** 2; self.gash(Cc, x, y, w, W, H, .08 + .37 * op, n=34, lip=.030 + .010 * op, prof=bend)
            for i in range(9):
                f = (i / 8 - .5) * 1.72; hw = W * np.sqrt(max(1 - f * f, .06)); bite = 1 - g("bite", 0.) * np.exp(-((g("wave", 9.) - i / 8) / .35) ** 2) if g("wave", None) is not None else 1 - g("bite", 0.); q = op * bite
                for s in (-1, 1):
                    b0 = Cc + y * (f * H + .03 * s) + x * s * hw * 1.02 - w * .06; out = (.10 + .30 * op) * (1 - .4 * f * f); inw = hw * (.55 + .75 * (1 - bite)); self.tube("ribtooth", curve([b0 - x * s * .02 - w * .12, b0 + x * s * .10 * q + w * out * (.25 + .20 * q), b0 + x * s * (.02 - .06 * (1 - q)) + w * out * (.55 + .40 * q), b0 - x * s * inw + w * out * (.70 + .45 * q) - y * .05], 8), .034 * np.array([1.2, 1.15, 1.05, .95, .8, .6, .35, .06]), 6, "bone")
            for s in (-1, 1):   # le scapole: aperte ai lati, basse, come palpebre
                p2, w2, _ = fr(.70, 180 + s * 40); y2 = up(.70); oo = x * (1 if (p2 - Cc) @ x > 0 else -1); L = .10 + .34 * op
                a = p2 - w2 * .06 + y2 * .11; wf = unit(w * .8 + w2 * .3); L = .10 + .24 * op; inn = a - oo * .17 - y2 * .10; ext = a + oo * .22 - y2 * .02; base = [inn, inn * .6 + ext * .4 + y2 * .07, (inn + ext) / 2 + y2 * .10, inn * .3 + ext * .7 + y2 * .08, ext]; rim = [inn + wf * L * .75 - y2 * .06, base[1] + wf * L * 1.05 - y2 * .03, base[2] + wf * L * 1.1 - y2 * .01, base[3] + wf * L * .9, ext + wf * L * .35 + y2 * .02]
                self.both("plate", [[b * (1 - k) + r * k for b, r in zip(base, rim)] for k in (0, .5, 1)], "plate"); self.tube("plate", curve(rim, 14), .028, 5, "plate"); self.eye(p2 + w2 * .075 - y2 * .12 - oo * .05, unit(w2 + V(0, -.1, .3)), .080 + .028 * op, .20 + .24 * op, s * -.30, up=y2)
        # la testa penzola dall'altra parte
        e = T.c[-1]; lx, lz = g("loll", (0., 0.)); hd = e + V(lx * .5, .06 - .16 * n, -.30 + lz * .4); self.tube("neck", curve([e - V(0, .04, 0), (e + hd) / 2 + V(0, .05, 0), hd], 6), [.145, .12, .11, .11, .11, .10], 8, "neckp"); self.ball("skull", hd, .215, "hairs", 10, 7, (.9, 1.15, 1.05)); rng = np.random.default_rng(3)
        for k in range(46):
            a = rng.uniform(-np.pi, np.pi); r0 = V(np.sin(a) * .20, rng.uniform(-.05, .20), np.cos(a) * .21); fl = 2.15 + rng.uniform(-.35, .25); z = hd + V(np.sin(a) * .30 + lx * 1.5, -fl + (abs(lx) + abs(lz)) * .15, -.10 - abs(np.cos(a)) * .30 + lz * 1.5); self.hair([hd + r0], [z], w=.055, seed=k, wave=.05)
        for s, (el, wr, f, u, bd, fl, sp) in zip((1, -1), o["arms"]):
            sh = T.at(.815, 180 + s * 84, .96); self.ball("shoulder", sh, .155, "arm", 9, 6); el = ik(sh, wr, *g("arm", (1.05, 1.25)), el) if g("ik", False) else V(*el); self.limb(sh, el, wr, 1.6, thick=.92, spike=.10); self.hand(wr, f, u, 1.95, bd, floor=fl, thumb=s, spread=sp, long=1.25)
        # la veste, e sotto i piedi girati dall'altra parte
        n_ = 30; A_ = np.linspace(0, 360, n_); top = [T.at(.13, a, 1.10) for a in A_]; low = []; feet = o["feet"]; hx, hz = g("hem", (0., 0.))
        for a in A_:
            q = V(-np.sin(np.radians(a)) * .60 + hx, .46, -np.cos(np.radians(a)) * .56 + .02 + hz)
            for f in feet: d = q - V(f[0], .46, f[2]); q = q + V(0, .5 * f[1] + .10 * abs(f[2]), .75 * f[2]) * np.exp(-(d[0] / .34) ** 2) * (1 if d[2] * f[2] <= .1 or q[2] * f[2] > 0 else 0) * .8
            low.append(q)
        self.cloth("gown", top, low, 12, .16, 5, "gown", fold=.065, bulge=.03, density=1.1)
        for s, f in zip((1, -1), feet):
            h = V(f[0], .12 + f[1], f[2]); pitch = f[3]; way = V(.10 * s, -np.sin(np.radians(pitch)), -np.cos(np.radians(pitch))); kn = V(s * .19, .95 + dy, f[2] * .45 - .10); self.tube("shin", curve([V(s * .16, 1.38 + dy, -.10), kn, (kn + h) / 2 + V(0, 0, .03), h + V(0, .10, .02), h + V(0, 0, .07)], 10), [.13, .12, .12, .11, .10, .085, .075, .068, .070, .085], 8, "foot"); self.hand(h, way, V(0, 1, 0), 1.65, (6, -10, -14), floor=0, thumb=-s, spread=.7, long=.75, paint="foot")
        self.strap([T.at(.15, a, 1.12) for a in np.linspace(0, 360, 25)], .040); b = T.at(.15, 180, 1.12); go = V(*g("go", (0, 0, 0))); W_ = lambda x, y, z: V(x, y, z) - go
        gap = max(1.75 - go[2], .1); sl = np.clip(1 - gap / 3.2, 0, 1); k1 = b + V(.05 + .05 * sl, -.60, .30 + .08 * sl); far = [W_(.30, .05, 1.75), W_(-.05, .05, 2.25), W_(.35, .05, 2.8), W_(.10, .05, 3.25)]
        m1 = V(.18 + .55 * sl, .30 - .22 * sl, max(.20 + .30 * gap, .84)); m2 = V(-.10 - .35 * sl, .05, max(.10 + .66 * gap, .95)); rope = curve([b, k1, m1, m2] + far, 40); rope[:, 1] = np.maximum(rope[:, 1], .035); self.strap(rope, .030)
        for i in (27, 33, 39): self.ring(rope[i] + V(.19, .02, 0), rot(90, i * 31, 0) @ rot(0, 12, 0), .19, .030, 0, 360, 16, "iron")
class Film:
    name = "capofila"; cls = Body; LONG = 21.
    ref = dict(calm=dict(eye=1., feet=[(.24, 0, -.05, 0), (-.24, 0, .12, 0)], arms=[((1.12, 2.28, .50), (1.04, 1.06, .50), (.03, -1, .12), (0, .15, 1), (4, -12, -18), None, 1.0), ((-1.10, 2.30, .48), (-1.12, 1.02, .42), (-.04, -1, .10), (0, .15, 1), (4, -12, -18), None, 1.0)]),
        split=dict(op=1., lean=.30, feet=[(.24, 0, -.05, 0), (-.24, 0, .12, 0)], arms=[((1.62, 2.45, .85), (1.70, .10, 1.45), (.25, -.05, 1), (0, 1, .15), (14, -26, -36), 0, 1.), ((-1.62, 2.50, .85), (-1.78, .10, 1.35), (-.25, -.05, 1), (0, 1, .15), (14, -26, -36), 0, 1.)]))
    walk = Steps(.95, [(4.6, 1.15), (5.9, 1.05), (7.05, 1.0), (8.1, .95), (9.1, .95), (10.05, 1.0)], start=-2.55)
    crawl = Steps(1.35, [(16.2, .62), (16.85, .58), (17.45, .52), (17.98, .48), (18.46, .44), (18.9, .42)], duty=.58, start=.30)
    CUT = 13.55
    def at(self, t):
        q = self.calm(t) if t < self.CUT else self.split(t); q["o"]["go"] = q["go"]; return q
    def calm(self, t):
        W = self.walk; mid, side = W.beat(t); go = V(0, 0, W.way(t)); br = np.sin(t * 1.5); moving = K(t, 4.4, 0, 5.2, 1, 10.7, 1, 11.4, 0); lag = W.beat(t - .22); jolt = sum(np.exp(-max(t - a - d, 0) * 7) * np.sin(max(t - a - d, 0) * 26) for a, d in W.steps if t > a + d)
        lean = K(t, 11.5, 0, 13.5, .50) + .015 * br + .03 * moving * mid; pt = K(t, 11.7, 0, 13.0, 1); sx = .085 * side * moving + .010 * np.sin(t * .8)
        feet = []
        for k, s in ((0, 1), (1, -1)): f, l, a = W.foot(t, k, .17); feet.append((s * .24, l, f, -34 * a * (1 if l > 0 else 0)))
        arms = []
        for s in (1, -1):
            sw = -s * lag[1] * moving; tws = 3 * np.sin(t * 5.1 + s) * (np.sin(t * .9 + s * 2) > .55); el = V(s * (1.11 + .02 * br), 2.29 - .03 * mid * moving, .50 + .10 * sw + lean * .5) + V(sx * .7, 0, 0); wr = V(s * 1.08, 1.04 + .03 * abs(sw), .48 + .34 * sw + lean * .45) + V(sx * .4 + .02 * jolt, 0, 0); f = V(s * .035, -1, .11 + .24 * sw); u = V(0, .15, 1); bd = np.array([4. + tws, -12 - tws * 2, -18 - tws * 2])
            if s < 0 and pt > 0:   # il braccio passa dalla parte sbagliata e indica te
                x = pt; up_ = np.sin(np.pi * x) * .35; el = el * (1 - x) + V(-1.22, 2.80, 1.15) * x + V(-up_, .1 * up_, 0); wr = wr * (1 - x) + V(-.62, 2.42, 2.40) * x + V(-up_ * 1.6, up_ * .2, .1 * up_); f = unit(f * (1 - x) + V(.10, -.02, 1) * x); u = unit(u * (1 - x) + V(0, 1, .15) * x); cl = K(t, 12.9, 0, 13.3, 1); bd = bd * (1 - x) + np.array([18, -22, -34]) * x
            arms.append((el, wr, f, u, bd, None, 1.0))
        return dict(pose="calm", go=go, turn=1.6 * side * moving, o=dict(eye=K(t, 2.6, 0, 3.0, .62, 3.1, .5, 3.35, 1.0) * (1 - K(t, 9.55, 0, 9.63, 1, 9.66, 1, 9.78, 0)), lean=lean, br=br, sx=sx, dy=.035 * mid * moving - .02 * moving, tw=7 * lag[1] * moving, loll=(-.18 * lag[1] * moving + .03 * jolt - .02 * np.sin(t * .8), -.10 * mid * moving), hem=(-.05 * lag[1] * moving, -.05 * moving), feet=feet, arms=arms))
    def split(self, t):
        W = self.crawl; go = V(0, 0, W.way(t) + K(t, 13.5, 0, 13.6, 0) + K(t, 19.35, 0, 19.75, .9)); go[2] += self.walk.way(99) - W.start; mid, side = W.beat(t); mv = K(t, 16.0, 0, 16.5, 1, 19.2, 1, 19.5, .3); op = K(t, 13.8, .0, 14.9, 1.0) * .97 + .03 * np.sin(t * 3) * K(t, 14.9, 0, 15.2, 1); lunge = K(t, 19.3, 0, 19.7, 1)
        lean = K(t, 13.55, .50, 14.6, .20, 15.9, .38) + .10 * mid * mv + .42 * lunge; hands = K(t, 14.6, 0, 15.5, 1); bite = K(t, 15.0, 0, 15.12, 1, 15.3, 0) + .75 * mv * max(np.sin(t * 11), 0) + K(t, 19.72, 0, 19.86, 1); dy = -.22 * hands + .10 * mid * mv - .25 * lunge
        arms = []; H0 = self.calm(self.CUT)["o"]["arms"]
        for k, s in ((0, 1), (1, -1)):
            f, l, a = W.foot(t, k, .55); d = hands if s > 0 else K(t, 14.8, 0, 15.8, 1); arc = np.sin(np.pi * np.clip(d, 0, 1)) * .5; g = V(s * (1.62 + .22 * a), .10 + l, 1.30 + f + .20 * lunge); wr = V(*H0[k][1]) * (1 - d) + g * d + V(s * arc, arc * .6, 0); fw = unit(V(*H0[k][2]) * (1 - d) + V(s * .22, -.05 - .9 * a, 1) * d); bd = np.array(H0[k][4]) * (1 - d) + np.array([14, -26 - 14 * a, -36 - 16 * a]) * d; arms.append((V(s * 1., .42, -.15 - .3 * (1 - d)), wr, fw, unit(V(0, 1, .15 + .85 * (1 - d) * (s > 0))), bd, 0 if d > .98 else None, 1.0 + .25 * d))
        feet = [(s * .24, .06 * a, .45 * f - .05, -30) for s, (f, l, a) in ((1, W.foot(t, 1, .1)), (-1, W.foot(t, 0, .1)))]
        lg = W.beat(t - .14); return dict(pose="split", go=go, turn=3.5 * side * mv, o=dict(op=op, lean=lean, dy=dy, br=np.sin(t * 2.2), sx=.16 * side * mv, tw=12 * lg[1] * mv, bite=bite, loll=(-.4 * lg[1] * mv, -.25 * mid * mv), hem=(-.10 * lg[1] * mv, -.18 * mv), feet=feet, arms=arms, ik=True, arm=(1.28 + .10 * hands, 1.55 + .85 * hands)))
    def cam(self, t):
        z = float(self.at(t)["go"][2])
        # quando, x y z guardati (davanti al boss), distanza, inclinazione, giro, fov, quanto e' girata la strada
        v = [[0, 0, 1.75, -2.55, 15.0, 1, -50, 36, 14], [4.3, 0, 1.8, -2.55, 11.8, 1, -50, 36, 14],
             [4.3, 0, 1.75, z, 13.0, -1, -50, 38, 24], [6.95, 0, 1.75, z, 11.6, -1, -50, 38, 22],
             [6.95, 0, 1.75, z, 13.5, 2, -50, 36, 100], [9.0, 0, 1.75, z, 12.8, 2, -50, 36, 100],
             [9.0, 0, .55, z + .1, 6.2, 5, -50, 38, 36], [11.1, 0, .60, z + .1, 5.4, 4, -50, 38, 36],
             [11.1, 0, 2.3, z, 10.4, -3, -50, 38, 20], [13.55, -.1, 2.35, z + .9, 9.4, -5, -50, 40, 32],
             [13.55, 0, 2.25, z + .2, 10.6, -4, -50, 38, 20], [16.1, 0, 2.0, z + .2, 11.8, -3, -50, 38, 20],
             [16.1, 0, 1.5, z + .6, 13.5, 2, -50, 38, 66], [17.7, 0, 1.5, z + .8, 12.5, 2, -50, 38, 60],
             [17.7, 0, 1.75, z + .6, 13.0, -5, -50, 42, 20], [19.3, 0, 2.0, z + .5, 9.0, -6, -50, 44, 20], [19.8, 0, 2.3, z + .9, 4.6, -8, -50, 48, 19], [21, 0, 2.3, z + .9, 4.6, -8, -50, 48, 19]]
        c = shotline(t, v); sh = sum(.10 * np.exp(-(t - a) * 9) for a in [b + d for b, d in self.crawl.steps] if 0 <= t - a < .5) + (.16 if 14.0 < t < 14.8 else 0) * .4; return dict(cam=c[:7], yaw=c[7], shake=sh)
if __name__ == "__main__": make(Film, sys.argv[1:])
