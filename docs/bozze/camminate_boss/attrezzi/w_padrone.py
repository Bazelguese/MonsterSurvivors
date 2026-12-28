"""IL PADRONE cammina come un cane sulle zampe di dietro. Poi smette di fingere."""
from moving import *
import padrone as D
AN = D.AN
class Body(D.Padrone):
    def build(self):
        o = self.o; g = o.get; up = self.pose == "calm"; T = Trunk(o["K"], [.34, .33, .46, .66, .48, .22], [.32, .30, .42, .48, .36, .20], (1, 0, 0) if up else (-1, 0, 0), 26); self.trunk(T, "body", 34, AN, 60, density=1.3)
        front = 0 if up else 180; back = 180 - front   # a quattro zampe la schiena e' lo 0 del busto
        if not up: front = 0 if T.way(.5, 0)[1] < 0 else 180; back = 180 - front
        self.tufts(T, .55, .97, 70 if not up else 34, .34, "pelt", back - 75, back + 75, 6, .55, .06); self.spine(T, .12, .60, 9, .045, "bone", 1.0, .10, a=back) if not up else None
        e = T.c[-1]; rb = g("head", (26, 0, 0)); swing = V(*g("swing", (0, 0, 0)))
        if up:
            Rb = rot(*rb); h = e + V(0, .10, .16); self.beast(h + V(0, -.10, .02), Rb, .92, g("gape", 21), eyes=False, part=6); Rm = rot(*g("mask", (4, 0, 11))); mh = h + V(0, .06, .20) + V(*g("slip", (0, 0, 0))); self.persona(mh, Rm, 3.0, .9)
            for y in (.055, -.02): self.strap([self.P((.080 * np.sin(a), y, .082 * np.cos(a) - .055 if abs(a) > 1.6 else .012)) for a in np.linspace(1.55, 2 * np.pi - 1.55, 13)], .018, "rope")
            for s in (-1, 1): self.hair([mh + Rm @ V(s * .05 * k, .30, -.12) for k in (1, 2, 3, 4)], [mh + V(s * (.16 + .05 * k), -.35 - .12 * k, -.14) + swing * .3 for k in (1, 2, 3, 4)], "pelt", .06, 4 + s)
            self.scarf(e + V(0, -.26, .06), rot(20, 0, 0), .40, .085, [(e + V(.26, -.26, .36), e + V(.42, -1.45, .40) + swing, .11), (e + V(.12, -.26, .40), e + V(.10, -1.05, .52) + swing * .7, .09)], "wrapc")
            n = 30; A = np.linspace(8, 352, n); top = [T.at(.86, a, 1.16) for a in A]; c0 = V(*o["K"][0]); low = [V(-np.sin(np.radians(a)) * .74 * -1, .42 + .10 * np.sin(a / 23), np.cos(np.radians(a)) * .52 - .30) for a in A]; low = [V(np.sign(T.way(.5, a)[0]) * abs(p[0]) + c0[0], p[1] + c0[1] - 1.55, p[2] + c0[2] + .42) + V(*g("hem", (0, 0, 0))) for a, p in zip(A, low)]; lo2 = []
            for p in low:
                for f in o["feet"]: k = f[1]; d = p - V(k[0], p[1], 0); p = p + V(0, 0, max(k[2] + .30, 0) * .8 if p[2] > -.3 else min(k[2] + .45, 0) * .8) * np.exp(-(d[0] / .32) ** 2)
                lo2.append(p)
            self.cloth("coat", top, lo2, 13, .26, 6, "coat", fold=.05, bulge=.09, inside="lining", center=(0, -.3), density=1.2)
            for i in range(4): p = T.at(.78 - .15 * i, 6, 1.20) + V(0, 0, .03); self.ball("button", p, .032, "brass", 7, 4)
        else:
            vs = np.linspace(.16, .80, 15); fl = g("flap", 0.)
            for s in (-1, 1): top = [T.at(v, back + s * (14 + 22 * abs(np.sin(j * 1.7))), 1.10) for j, v in enumerate(vs)]; self.cloth("coat", top, [V(p[0] + np.sign(T.at(.5, back + s * 90)[0]) * (.70 + .25 * fl), max(p[1] - 1.25 - .28 * np.sin(j * 1.3) + .45 * fl, .05), p[2] - .06 - .35 * fl) for j, p in enumerate(top)], 9, .42, 8 + s, "coat", fold=.05, bulge=.24, inside="lining", density=1.2)
            h = e + V(*g("neck", (0, .52, .34))); Rb = rot(*rb); self.tube("neck", curve([e - unit(e - T.c[-4]) * .15, (e + h) / 2 + V(0, .10, -.10), h - Rb @ V(0, 0, .22)], 8), [.25, .24, .23, .22, .22, .22, .22, .20], 12, "neckp", bump=.06); self.beast(h, Rb, 1.15, g("gape", 34), part=g("part", 15))
            N = Trunk([e - unit(e - T.c[-4]) * .25, (e + h) / 2, h], [.25, .24, .2], [.25, .24, .2], (-1, 0, 0)); self.tufts(N, .0, .9, 34, .32, "pelt", back - 100, back + 100, 9, .3, .05)
            self.scarf(e + V(0, .02, .04), rot(48, 0, 0), .33, .08, [(e + V(.26, -.12, .10), e + V(.50, -1.35, -.05) + swing * 1.3, .10)], "wrapc"); fr = g("mask", (14, 8, -24)); self.persona(e + V(-.05, -.62, .42) + swing, rot(*fr), 2.7, 0); a = self.P((-.05, .09, .0)); self.strap(curve([e + V(-.24, .02, .12), (e + a) / 2 + V(-.12, .0, .1), a], 8), .018, "rope")
        for s, (el, wr, f, u, bd, fl, sp) in zip((1, -1), o["arms"]):
            sh = T.at(.80, -s * 84 if T.at(.8, -84)[0] > 0 else s * 84, .95); self.ball("shoulder", sh, .235, "coat" if up else "pelt", 10, 7); wr = V(*wr); el = ik(sh, wr, *g("arm"), el) if g("ik") else V(*el); self.limb(sh, el, wr, 1.95, thick=1.1, spike=.10)
            if up: c = el * .45 + wr * .55; self.tube("sleeve", curve([sh, sh * .5 + el * .5 + V(0, .02, 0), el, c], 12), np.interp(np.linspace(0, 1, 12), [0, .3, .65, 1], [.235, .20, .185, .215]), 12, "coat", bump=.10, seed=s + 3)
            else: c = sh * .55 + el * .45; self.tube("sleeve", [sh, (sh + c) / 2, c, sh * .4 + el * .6], [.245, .225, .215, .23], 12, "coat", bump=.14, seed=s + 3)
            self.hand(wr, f, u, 2.35, bd, floor=fl, thumb=s, spread=sp, long=1.25)
        for s, (kn, ft, pitch) in zip((1, -1), [(None, f[1], f[2]) for f in o["feet"]]):   # zampe di dietro: il garretto va indietro
            hip = T.at(.06, 90 if (T.at(.06, 90)[0] > 0) == (s > 0) else -90, .8); ft = V(*ft); hk = ft + V(-s * .01, .50 - .10 * np.sin(np.radians(pitch)), -.42 + .16 * np.sin(np.radians(pitch))); kn = ik(hip, hk, .78 if up else .80, .92 if up else 1.08, V(s * .35, .15, 1)); self.tube("thigh", curve([hip, (V(*hip) + V(*kn)) / 2, V(*kn)], 7), [.24, .25, .22, .18, .15, .13, .12], 10, "arm", bump=.05); self.limb(kn, hk, ft, 1.7, thick=.9, spike=.08); self.hand(ft, (s * .15, -np.sin(np.radians(pitch)), np.cos(np.radians(pitch))), (0, 1, .1), 1.9, (10 - pitch * .2, -22, -30), floor=0, thumb=.8, spread=.8, long=1.0)
STAND = [(0, 1.55, -.42), (0, 1.95, -.52), (0, 2.55, -.48), (0, 3.02, -.12), (0, 3.10, .26), (0, 2.98, .48)]
FOUR = [(0, 1.60, -1.75), (0, 1.98, -1.35), (0, 2.12, -.60), (0, 1.98, .15), (0, 2.02, .62), (0, 2.20, .95)]
HANG = [((1.02, 2.22, .12), (.86, 1.22, .62), (0, -1, .28), (0, .28, 1), (8, -20, -30), None, 1.), ((-1.02, 2.20, .10), (-.90, 1.18, .55), (0, -1, .28), (0, .28, 1), (8, -20, -30), None, 1.)]
FL = (14, -28, -38)
class Film:
    name = "padrone"; cls = Body; LONG = 24.
    ref = dict(calm=dict(K=STAND, head=(26, 5, 3), arms=HANG, feet=[(0, (.50, .10, -.02), 0), (0, (-.50, .10, -.02), 0)]), split=dict(K=FOUR, head=(0, -9, 6), arms=[((1.28, 1.35, .10), (1.10, .13, .95), (.15, 0, 1), (0, 1, .1), FL, 0, 1.), ((-1.30, 1.45, .45), (-1.18, .13, 1.50), (-.15, 0, 1), (0, 1, .1), FL, 0, 1.)], feet=[(0, (.78, .10, -1.72), 0), (0, (-.78, .10, -1.72), 0)]))
    #            passetti, uno troppo lungo, due per non cadere
    walk = Steps(.86, [(3.2, .80), (4.15, .70), (5.0, .62), (5.75, .95), (6.8, .34), (7.16, .30), (7.9, .80), (8.9, .75)], duty=.64, start=-2.5)
    trot = Steps(1.75, [(17.9, .50), (18.42, .44), (18.88, .40), (19.30, .38), (19.70, .36), (20.08, .36), (20.46, .40)], duty=.52, start=0.)
    CUT = 16.0
    def at(self, t): return self.calm(t) if t < self.CUT else self.split(t)
    def calm(self, t):
        W = self.walk; mid, side = W.beat(t); go = V(0, 0, W.way(t)); lag = W.beat(t - .20); mv = K(t, 3.0, 0, 3.5, 1, 9.5, 1, 10.2, 0); fall = K(t, 6.4, 0, 6.85, 1, 7.7, 0); wb = .035 * np.sin(t * 2.3) + .025 * np.sin(t * 3.7 + 1)   # non sta mai ferma: si bilancia
        order = K(t, 10.2, 0, 11.0, 1, 12.35, 1, 12.9, 0); tilt = K(t, 12.5, 0, 12.75, 1, 13.55, 1, 13.75, 0); scr = K(t, 13.5, 0, 14.0, 1, 15.0, 1, 15.45, 0); drop = K(t, 15.3, 0, 15.65, .22, 16.02, 1); sx = .13 * side * mv + wb; fz = .10 * mid * mv + .34 * fall + .30 * drop - .10 * order + .06 * np.sin(t * 1.3); dy = .05 * mid * mv - .03 - .10 * fall - .25 * drop
        KK = [np.array(p, float) for p in STAND]; h_ = [0, .12, .45, .85, 1.05, 1.15]; KK = [p + V(sx * (.3 + a), dy - .55 * (fz * a) ** 2 - .55 * drop * a, fz * a + .75 * drop * a) for p, a in zip(KK, h_)]
        look = K(t, 11.2, 0, 11.5, 34, 11.9, 34, 12.15, -30, 12.45, -26, 12.7, 0); pant = 3.5 * np.sin(t * 9.5) * (.4 + .6 * K(t, 9.0, 0, 9.8, 1)); gape = 15 + pant + 8 * fall + 22 * drop + 8 * scr
        rb = (26 - 14 * order + 10 * scr - 22 * drop - 16 * fz * .5, 5 + look - 4 * side * mv, 3 - 7 * lag[1] * mv + 30 * tilt + 16 * scr); jig = 5 * np.sin(t * 38) * scr; mk = (4 + 10 * fall, look * .85, 11 - 9 * lag[1] * mv + 27 * tilt + 14 * scr + jig + 34 * drop); feet = []
        for k, s in ((0, 1), (1, -1)): f, l, a = W.foot(t, k, .24); feet.append((0, (s * (.46 + .06 * a), .10 + l, -.16 + f), 34 * a))
        arms = []
        for s in (1, -1):
            b = HANG[0 if s > 0 else 1]; sw = s * lag[1] * mv; el = V(*b[0]) + V(sx * 1.1 + s * (.20 * fall + .02 * np.sin(t * 2)), .10 * fall + dy - .45 * drop, .10 * sw + fz * .9 + .55 * drop); wr = V(*b[1]) + V(sx * .7 + s * .55 * fall, .75 * fall + dy, .26 * sw + fz * .7 + .1 * fall); f = V(s * .5 * fall, -1 + .9 * fall, .28 + .25 * sw); u = V(*b[3]) + V(0, .9 * fall, 0); bd = np.array(b[4], float) + np.array([0, 12, 18]) * fall
            if s < 0:
                x = order; el = el * (1 - x) + V(-1.42, 2.50, .75) * x; wr = wr * (1 - x) + V(-1.02 + .03 * np.sin(t * 7), 2.34, 1.95) * x + V(-.4, 0, .2) * np.sin(np.pi * x); f = f * (1 - x) + V(.12, .02, 1) * x; u = u * (1 - x) + V(0, 1, .15) * x; bd = bd * (1 - x) + np.array([10, -12, -16]) * x
            else:
                x = scr; z = np.sin(t * 38); el = el * (1 - x) + V(1.52, 2.35, .62) * x; wr = wr * (1 - x) + (V(.90, 2.92 + .10 * z, .60 + .06 * z)) * x + V(.35, 0, .2) * np.sin(np.pi * x); f = f * (1 - x) + V(-1, .35 - .25 * z, -.10) * x; u = u * (1 - x) + V(.3, .4, 1) * x; bd = bd * (1 - x) + np.array([6, -38, -52]) * x
            x = drop; wr = wr * (1 - x) + V(s * 1.05, .35, 1.55) * x; f = f * (1 - x) + V(s * .1, -.35, 1) * x; u = u * (1 - x) + V(0, 1, .3) * x; bd = bd * (1 - x) + np.array(FL, float) * x; arms.append((el, wr, unit(f), unit(u), bd, 0 if x > 0 else None, 1. + .2 * fall))
        return dict(pose="calm", go=go, turn=3 * side * mv, o=dict(K=KK, head=rb, gape=gape, mask=mk, slip=(.02 * np.sin(t * 38) * scr, -.02 * scr, 0), swing=(-.16 * lag[1] * mv, 0, .10 * fall - .10 * mid * mv), hem=(sx * .3, 0, 0), feet=feet, arms=arms))
    def split(self, t):
        W = self.trot; mid, side = W.beat(t); go = V(0, 0, W.way(t) + (self.walk.way(99) + .55 if t < 17.75 else -4.3) + K(t, 21.35, 0, 21.7, .35)); lag = W.beat(t - .12); mv = K(t, 17.7, 0, 18.2, 1, 20.8, 1, 21.2, 0); land = np.exp(-(t - 16.) * 6) * np.cos((t - 16) * 15); shk = K(t, 16.35, 0, 16.5, 1, 17.0, 1, 17.25, 0); z = np.sin(t * 30); rear = K(t, 21.1, 0, 21.4, 1, 21.62, -.6, 23, -.5); br = np.sin(t * 5) * .02
        KK = []; h_ = [-1, -.7, -.1, .5, .8, 1.]
        for p, a in zip(FOUR, h_): KK.append(V(*p) + V(.10 * lag[1] * mv * a + .07 * z * shk * a, -.32 * land * (.4 + .6 * max(a, 0)) - .10 + .11 * mid * mv + .10 * mv * a * lag[1] * side + br - .10 * rear * a, .06 * rear))
        arms = []; feet = []
        for k, s in ((0, 1), (1, -1)): f, l, a = W.foot(t, k, .50); arms.append(((s * .9, -.05, -1), (s * (1.06 + .12 * a), .13 + l, 1.12 + f * .92 + (.25 if s < 0 else -.10) * (1 - mv)), (s * .15, -.75 * a, 1), (0, 1, .1 + .6 * a), (14, -28 - 14 * a, -38 - 20 * a), 0, 1.1))
        for k, s in ((1, 1), (0, -1)): f, l, a = W.foot(t, k, .40); feet.append((0, (s * .74, .10 + l, -1.62 + f * .85), 46 * a))
        roar = K(t, 16.9, 0, 17.2, 1, 17.6, .2) + K(t, 21.3, 0, 21.6, 1.15); gape = 20 + 5 * np.sin(t * 9) + 26 * roar + 8 * mid * mv; part = 8 + 14 * roar; rb = (6 * mv - 14 * roar * .6 + 9 * mid * mv + 8 * rear + 9 * K(t, 21.35, 0, 21.7, 1), -9 * (1 - mv) - 10 * lag[1] * mv + 26 * z * shk, 6 + 8 * lag[1] * mv + 20 * z * shk); nk = (.04 * z * shk, .48 - .22 * mv - .2 * K(t, 21.3, 0, 21.6, 1), .34 + .14 * mv + .34 * K(t, 21.3, 0, 21.6, 1)); l2 = W.beat(t - .26)
        return dict(pose="split", go=go, turn=2.5 * side * mv, o=dict(K=KK, head=rb, gape=gape, part=part, neck=nk, swing=(-.22 * l2[1] * mv + .25 * np.sin(t * 30 - 1.2) * shk, .06 * mid * mv + .1 * land, -.18 * mv + .10 * l2[0] * mv + .2 * shk), mask=(14 - 24 * mv + 12 * l2[0] * mv, 8 + 40 * l2[1] * mv + 60 * np.sin(t * 30 - 1.2) * shk, -24 + 14 * l2[1] * mv), flap=.55 * mv * mid + .3 * mv + .5 * abs(z) * shk, arms=arms, feet=feet, ik=True, arm=(1.18, 1.52)))
    def cam(self, t):
        z = float(self.at(t)["go"][2]); s0 = self.walk.way(99); d = np.array(self.split(max(t, 16))["go"])[2]
        v = [[0, 0, 2.0, -2.5, 17.5, 1, -50, 36, 20], [3.0, 0, 2.0, -2.5, 14.8, 1, -50, 36, 20],
             [3.0, 0, 1.85, z, 15.6, 1, -50, 38, 66], [5.6, 0, 1.85, z, 14.8, 1, -50, 38, 62],
             [5.6, 0, 1.95, z, 14.6, 0, -50, 38, 30], [8.6, 0, 1.95, z, 13.6, 0, -50, 38, 28],
             [8.6, 0, 2.75, z + .2, 8.8, -2, -50, 38, 34], [10.2, 0, 2.8, z + .3, 8.4, -2, -50, 38, 34],
             [10.2, 0, 2.3, z + .4, 12.6, -2, -50, 38, 12], [12.45, 0, 2.35, z + .4, 11.6, -2, -50, 38, 12],
             [12.45, 0, 2.85, z + .3, 8.0, -2, -50, 38, 34], [13.6, 0, 2.85, z + .3, 7.4, -2, -50, 38, 34],
             [13.6, .1, 2.3, z + .2, 12.0, 0, -50, 38, -14], [15.3, .1, 2.3, z + .2, 11.6, 0, -50, 38, -14],
             [15.3, 0, 1.8, z + .4, 14.0, 1, -50, 38, 56], [16.0, 0, 1.6, z + .5, 13.4, 1, -50, 38, 56],
             [16.0, 0, 1.55, d, 14.5, 2, -50, 38, 56], [17.75, -.1, 1.8, d + .3, 13.2, 0, -50, 38, 54],
             [17.75, 0, 1.4, d - .2, 15.5, 3, -50, 38, 98], [19.6, 0, 1.4, d, 15.0, 3, -50, 38, 94],
             [19.6, 0, 1.6, d + .4, 14.5, 1, -50, 42, 26], [21.1, 0, 1.9, d + .8, 10.5, -2, -50, 44, 24], [21.7, 0, 2.05, d + 1.5, 6.6, -4, -50, 48, 27], [24, 0, 2.05, d + 1.5, 6.2, -4, -50, 48, 27]]
        c = shotline(t, v); sh = .30 * np.exp(-(t - 16.0) * 6) * (t >= 16) + sum(.09 * np.exp(-(t - a) * 9) for a in [b + q for b, q in self.trot.steps] if 0 <= t - a < .5); return dict(cam=c[:7], yaw=c[7], shake=float(sh))
if __name__ == "__main__": make(Film, sys.argv[1:])
