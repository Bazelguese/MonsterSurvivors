"""IL CERCATORE cammina alla cieca, tenendosi aperto. Poi tira fuori la testa."""
from moving import *
import cercatore as D
AN = D.AN
class Body(D.Cercatore):
    def build(self):
        o = self.o; g = o.get; big = self.pose == "split"; T = Trunk(o["K"], [.42, .34, .46, .70 + .02 * g("br", 0), .58, .21], [.36, .30, .42, .46 + .03 * g("br", 0), .36, .18], n=24); self.T = T; oo = g("open", .34 if not big else .56); bv = .30; self.trunk(T, "skin", 40, AN, 64, density=1.5); self.spine(T, .10, .97, 13, .040, "bone", 1.02, .12)
        c = T.at(bv, 0, 1.0); w = T.way(bv, 0); y = unit(T.pick(T.c, bv + .06) - T.pick(T.c, bv - .06)); y = unit(y - w * (w @ y)); s = np.cross(y, w); wd = g("wide", .40 if not big else .52); ring = lambda a: c + s * np.sin(np.radians(a)) * wd + y * np.cos(np.radians(a)) * oo * 1.35 + w * (.10 - .14 * np.sin(np.radians(a)) ** 2)
        ring = self.gash(c + w * .03, s, y, w, wd * .92, oo * 1.25, .42, n=30, lip=.042, prof=lambda a: .07 - .16 * np.sin(np.radians(a)) ** 2); rib = g("rib", 1. if big else 0.); wave = g("wave", 0.)
        for i in range(6):
            for sd in (-1, 1): f = .85 - i * .30; b0 = c + y * f * oo * 1.2 + s * sd * wd * (.98 - .3 * f * f) - w * .05; r = np.clip(rib + .35 * np.sin(wave - i * .8 + sd * .4), -.2, 1.3); k = (.20 + .16 * r) * (1 - .10 * i); self.tube("ribtooth", curve([b0 - w * .10, b0 + s * sd * .08 + w * k * .6, b0 + s * sd * (-.02 + .12 * r) + w * k * 1.1 - y * .05, b0 - s * sd * (.16 - .14 * r) + w * k * 1.35 - y * .10], 8), .034 * np.array([1.2, 1.1, 1., .95, .8, .6, .35, .06]), 6, "bone")
        lid = g("lid", [1.] * 5); lk = g("look", (0., 0.))
        for i, (x, q) in enumerate(((-.17, .16), (.17, .19)) if not big else ((-.24, .30), (.22, .34), (.02, .05), (-.16, -.25), (.20, -.20))):
            for e in (-1, 1): self.eye(c + s * (x + lk[0]) + y * (q * 1.2 + lk[1]) + w * .02 + s * e * .05, w, .038 * (.35 + .65 * lid[i]), .02 + .78 * lid[i], .2 * e)
        nk = T.c[-1]; ph = g("feed", 0.); amp = g("gulp", 1.); pull = g("pull", 0.)
        inn = [nk - V(0, .02, .15), nk + V(.02, .04, .22), nk + V(.10 + .04 * np.sin(ph), -.28, .50 + pull * .1), nk + V(.02 + .06 * np.sin(ph + .8), -.72, .52 + pull * .2), V(-.10 + .07 * np.sin(ph + 1.6), 1.62 - .10 * pull, .98 + .05 * np.sin(ph) + .28 * pull) + V(*g("loop", (0, 0, 0))), V(.02 + .05 * np.sin(ph + 2.4), 1.16, .66 + .16 * pull) + V(*g("loop", (0, 0, 0))), c + w * (.10 + .10 * pull), c - w * .25]
        if not big: pts = curve(inn, 34); rad = np.interp(np.linspace(0, 1, 34), [0, .12, .5, .85, 1], [.185, .13, .105, .115, .14])
        else:
            hp = g("out", 1.); hd = V(*g("hd", (-.12, 3.10, 1.62))); far = curve([nk - V(0, .12, .12), nk + V(0, .22, .16), nk + (hd - nk) * .15 + V(.26, .70, .24), nk + (hd - nk) * .55 + V(.14, .76, .12), hd + V(.05, .32, -.24), hd + V(0, .10, -.20)], 34); a_ = curve(inn, 34); f = np.linspace(0, 1, 34)[:, None]; mid = np.sin(np.pi * hp); pts = a_ * (1 - hp) + far * hp + V(0, .10, .75) * mid * f; rad = np.interp(np.linspace(0, 1, 34), [0, .12, .5, 1], [.185, .125, .10, .12]); rad = rad * (1 - .0 * hp)
        L = np.arange(34); rad = rad * (1 + .34 * amp * np.maximum(np.sin(L * .42 - ph * 2.2), 0) ** 6); self.tube("neck", pts, rad, 12, "neckp", density=1.2)
        if big:
            hd = pts[-1] if hp < 1 else hd; R = rot(*g("head", (16, -4, -6))); hd = pts[-1] + R @ V(0, -.04, .20); self.head(hd, R, 2.75, jaw=g("jaw", 30), gaunt=1.6, hollow=1.3, nose=.6); self.face_teeth(n=8, h=.016, w=.034); self.face_eyes(.0135, .10 + .85 * g("see", 1.), .15); q = self.P((0, -.085, .075)); sw = V(*g("tag", (0, 0, 0))); Ry = rot(8, 0, 10) @ rot(sw[2] * 60, 0, sw[0] * 60); self.ring(q + V(0, -.20, .03) + sw * .5, Ry, .26, .040, 0, 360, 20, "scarfc", flat=.45); self.ring(q + V(0, -.50, .05) + sw, Ry, .055, .014, 0, 360, 10, "gold")
            for j in range(9): a = self.P(((j - 4) * .013, -.13, .05)); self.tube("drool", [a, a + V(0, -.10 - .10 * (j % 3), 0) + sw * .3, a + V(.01, -.22 - .22 * ((j * 5) % 4) / 2, 0) + sw * .8], [.012, .007, .002], 4, "neckp")
        fr = frames(pts)
        for i in range(2, 31):
            if i % 2 == 0: kk = unit(pts[i] * 2 - pts[i - 2] - pts[i + 2] + V(0, 1e-3, -1e-3)); self.ball("vert", pts[i] + kk * rad[i] * .95, .042, "neckp", 6, 4)
        for sd, (_, ft, pitch) in zip((1, -1), o["feet"]):
            hip = T.at(.05, sd * 90, .75); ft = V(*ft); kn = ik(hip, ft, g("thigh", 1.52), g("shin", 1.72 if not big else 1.86), V(sd * .75, 1., .25)); self.leg(hip, kn, ft, 1.85, way=(sd * .35, -np.sin(np.radians(pitch)), np.cos(np.radians(pitch))), size=2.0, spur=True, thick=.9)
        for sd, a in zip((1, -1), o["arms"]):
            sh = T.at(.80, sd * 84, .95); self.ball("shoulder", sh, .20, "arm", 9, 6); q = ring(sd * 92); h = a.get("hold", 0.); wr, el, f, u, b = [V(*x) for x in (a["wr"], a["el"], a["f"], a["u"], a["b"])]; wh = q + V(sd * .50, .10, .34); wr = wr * (1 - h) + wh * h; el = el * (1 - h) + V(sd * 1.55, 1.72 + (T.c[0][1] - .62), .72) * h; f = unit(f * (1 - h) + unit(q + w * .02 - wh) * h); u = unit(u * (1 - h) + unit(V(0, .35, 1)) * h); b = b * (1 - h) + V(6, -30 + a.get("grip", 0.), -58 + a.get("grip", 0.)) * h
            if a.get("ik"): e2 = ik(sh, wr, 1.75, 2.35, el); m = a.get("mix", 1.); el = V(*a["from"]) * (1 - m) + e2 * m if m < 1 else e2
            self.limb(sh, el, wr, 1.75, spike=.13); self.hand(wr, f, u, 2.05, b, floor=a.get("floor"), thumb=sd * (1 - 2 * float(a.get("holds", not big))), long=1.15)
        n = 14; top = [T.at(.08, a, 1.08) for a in np.linspace(-75, 75, n)]; hx = g("hem", (0, 0)); low = [V(p[0] * 1.15 + hx[0], max(T.c[0][1] - .56, .04), p[2] + .30 + hx[1]) for p in top]; self.cloth("rag", top, low, 6, .4, 3, "rag", fold=.05, bulge=.05)
CROUCH = [(0, .62, -.72), (0, 1.05, -.86), (0, 1.85, -.80), (0, 2.62, -.45), (0, 2.98, .12), (0, 2.86, .52)]
RISE = [(0, .72, -.72), (0, 1.15, -.88), (0, 1.95, -.98), (0, 2.75, -.86), (0, 3.25, -.45), (0, 3.38, -.10)]
HOLD = lambda grip=0.: dict(hold=1., wr=(0, 0, 0), el=(0, 0, 0), f=(0, 0, 1), u=(0, 1, 0), b=(0, 0, 0), grip=grip)
class Film:
    name = "cercatore"; cls = Body; LONG = 25.
    ref = dict(calm=dict(K=CROUCH, feet=[(0, (1.12, .12, .42), 0), (0, (-1.12, .12, .42), 0)], arms=[HOLD(), HOLD()]), split=dict(K=RISE, feet=[(0, (1.12, .12, .42), 0), (0, (-1.12, .12, .42), 0)], arms=[dict(wr=(s * 1.95, .10, 1.25), el=(s, .5, -.1), f=(s * .2, 0, 1), u=(0, 1, .1), b=(14, -26, -36), floor=0, ik=1) for s in (1, -1)]))
    #            tasta, appoggia, si ferma ad ascoltare
    walk = Steps(1.0, [(3.4, 1.25), (4.9, 1.15), (6.25, 1.3), (7.8, 1.1), (9.05, 1.2)], duty=.66, start=-2.4)
    crawl = Steps(1.7, [(18.9, .72), (19.65, .62), (20.3, .54), (20.86, .48), (21.36, .46)], duty=.60, start=-2.9)
    CUT = 15.2
    def at(self, t): return self.calm(t) if t < self.CUT else self.split(t)
    def calm(self, t):
        W = self.walk; mid, side = W.beat(t); go = V(0, 0, W.way(t)); lag = W.beat(t - .25); mv = K(t, 3.2, 0, 3.7, 1, 10.1, 1, 10.7, 0); stop = K(t, 13.35, 0, 13.42, 1); live = 1 - stop; br = np.sin(t * 1.3) * live; feel = K(t, 10.4, 0, 11.3, 1); pn = K(t, 13.85, 0, 14.2, 1); yank = K(t, 14.2, 0, 14.35, .8, 14.5, .35, 14.7, 1.3, 14.85, .7, 15.2, 2.6)
        sx = .20 * side * mv; dy = .07 * mid * mv + .03 * br; fz = .10 * mid * mv + .16 * feel * (1 - pn) - .30 * K(t, 14.2, 0, 15.2, 1); KK = [V(*p) + V(sx * (.8 + .25 * a), dy, fz * a) for p, a in zip(CROUCH, (0, .2, .6, 1, 1.1, 1.1))]; ph = min(t, 13.4) * 1.75 + (max(t - 14.2, 0)) * 9
        feet = []
        for k, s in ((0, 1), (1, -1)):   # il piede cerca prima di appoggiarsi: trema nell'aria
            f, l, a = W.foot(t, k, .55); tap = .10 * np.sin(t * 15) * a * a; feet.append((0, (s * (1.12 + .16 * a), .12 + l + tap * .6, .42 + f + tap), 30 * a * np.sin(t * 6)))
        arms = [HOLD(4 * np.sin(t * 2.2) * live + 10 * yank)]
        x = feel; hold = 1 - x; sweep = np.sin((min(t, 13.4) - 10.4) * 2.3); down = K(t, 11.2, 0, 11.7, 1, 12.15, 1, 12.5, 0); tap = max(np.sin(t * 13), 0) * down; wv = np.sin(min(t, 13.4) * 7); pn = K(t, 13.85, 0, 14.2, 1); wr = V(-1.15 + .75 * sweep, 1.75 - 1.35 * down + .22 * tap, 2.15 + .12 * wv * .3); el = V(-1.80, 2.45 - .5 * down, .95)
        wr = wr * (1 - pn) + V(-2.15, .10, .15) * pn; el = el * (1 - pn) + V(-2.05, 2.05, -.25) * pn
        arms.append(dict(floor=0 if pn > .98 else None, hold=hold, wr=wr, el=el, f=unit(V((.15 + .5 * sweep) * (1 - pn) - .2 * pn, (-.15 - .5 * down) * (1 - pn), 1)), u=V(0, 1, .15), b=np.array((10 + 8 * wv, -14 + 14 * np.sin(min(t, 13.4) * 7 - 1), -26 + 16 * np.sin(min(t, 13.4) * 7 - 2))) * (1 - pn) + np.array((14, -26, -36)) * pn, grip=4 * np.sin(t * 2.2 + 1), holds=hold))
        blink = lambda q: 1 - np.exp(-((t - q) / .07) ** 2); lid = [K(t, .8, 0, 1.15, 1) * blink(5.6) * blink(8.4) * blink(12.6), K(t, 1.5, 0, 1.8, 1) * blink(5.72) * blink(9.7) * blink(12.6)]; lk = (.05 * np.sin(t * .9) * live * (1 - feel) + .07 * sweep * feel * live, .02 * np.sin(t * 1.7) * live)
        return dict(pose="calm", go=go, turn=6 * side * mv, o=dict(K=KK, br=br, open=.34 + .02 * br + .05 * yank, wide=.40 + .015 * br + .03 * yank, feed=ph, gulp=live + (t > 14.2), pull=yank + .25 * np.sin(ph) * live, lid=lid, look=lk, wave=t * 2.2 * live, feet=feet, arms=arms, hem=(-.12 * lag[1] * mv, 0)))
    def split(self, t):
        W = self.crawl; far = t >= 18.6; mid, side = W.beat(t); go = V(0, 0, (W.way(t) if far else self.walk.way(99)) + K(t, 22.5, 0, 22.8, .25)); mv = K(t, 18.7, 0, 19.1, 1, 21.7, 1, 22.1, 0) if far else 0.; lag = W.beat(t - .2); up = K(t, 15.2, 0, 16.5, 1); out = K(t, 15.2, .04, 15.9, .62, 16.5, 1); br = np.sin(t * 2.)
        sx = .20 * side * mv; dy = -.16 * mv + .10 * mid * mv; lunge = K(t, 22.15, 0, 22.4, -.35, 22.75, 1); KK = [V(*a) * (1 - up) + V(*b) * up + V(sx * (.6 + .4 * h), dy * (.4 + .6 * h), (.30 * mv + .10 * mid * mv + .45 * lunge) * h) for a, b, h in zip(CROUCH, RISE, (0, .2, .6, 1, 1.1, 1.1))]; feet = []; arms = []
        for k, s in ((1, 1), (0, -1)): f, l, a = W.foot(t, k, .40); feet.append((0, (s * (1.12 + .1 * a), .12 + l * mv, .42 + f * .8 * mv - .15 * mv), 24 * a * mv))
        pl = [K(t, 15.9, 0, 16.6, 1), K(t, 16.3, 0, 17.1, 1)]
        for k, s in ((0, 1), (1, -1)):
            f, l, a = W.foot(t, k, .55); d = pl[k]; h0 = 1. if s > 0 else .25; arc = np.sin(np.pi * d); wr0 = V(s * 1.0, 1.35, .9) if s > 0 else V(-2.15, .10, .15); wr1 = V(s * (1.80 + .15 * a), .10 + l * mv, 1.30 + f * mv); arms.append(dict(holds=1 - d if s > 0 else 0., mix=d if s > 0 else 1., **{'from': (1.55, 1.75, .72)}, wr=wr0 * (1 - d) + wr1 * d + V(s * .5, .8, .2) * arc * (1 if s > 0 else 0), el=(s * 1., .55, -.15), f=unit(V(s * .2, -.05 - .8 * a * mv - .5 * arc * (s > 0), 1)), u=(0, 1, .1), b=(14, -26 - 14 * a * mv, -36 - 18 * a * mv), floor=0 if d > .98 or s < 0 else None, ik=1))
        lk = K(t, 17.0, 0, 17.25, -28, 17.65, -28, 17.8, 30, 18.2, 30, 18.35, 0); snap = K(t, 18.32, 0, 18.42, 1); hd = V(-.12 + .30 * np.sin(t * 1.4) * up * (1 - .4 * lunge) + sx * 1.2 - .35 * lag[1] * mv, 3.10 + .10 * np.sin(t * 2.1) - .30 * mv + .12 * lag[0] * mv - .85 * max(lunge, 0) + .35 * max(-lunge, 0), 1.62 + .30 * mv + 1.15 * max(lunge, 0) + .5 * min(lunge, 0)); pitch = 168 * (1 - K(t, 15.3, 0, 16.55, 1)) + 12 + 6 * np.sin(t * 2.1) - 10 * max(lunge, 0); roll = -6 + 10 * np.sin(t * 1.4 + 1) + 34 * K(t, 17.3, 0, 17.5, 1, 18.3, 1, 18.42, 0); tg = V(.10 * np.cos(t * 1.4) + .16 * lag[1] * mv, 0, .08 * np.sin(t * 2.6) + .10 * mv)
        lid = [K(t, 15.6 + .22 * i, 0, 15.8 + .22 * i, 1) if i > 1 else 1. for i in range(5)]
        return dict(pose="split", go=go, turn=4 * side * mv, o=dict(K=KK, br=br, open=.36 + .20 * up + .02 * br, wide=.43 + .09 * up, rib=up, wave=t * 4, feed=t * 2.2, gulp=1 - .6 * up, pull=2.0, out=out, hd=hd, head=(pitch, -4 + lk - .5 * roll * 0, roll), jaw=14 + 5 * np.sin(t * 7) + 26 * max(lunge, 0), see=K(t, 16.5, 0, 16.75, 1), tag=tg, lid=lid, look=(.05 * np.sin(t * 3.1), .02 * np.sin(t * 2.3)), feet=feet, arms=arms, hem=(-.12 * lag[1] * mv, -.1 * mv)))
    def cam(self, t):
        z = float(self.at(t)["go"][2])
        v = [[0, 0, 1.6, -2.4, 16.0, 1, -50, 36, 34], [3.2, 0, 1.6, -2.4, 13.6, 1, -50, 36, 32],
             [3.2, 0, 1.6, z, 14.6, 1, -50, 38, 26], [6.2, 0, 1.6, z, 13.6, 1, -50, 38, 28],
             [6.2, 0, 1.45, z + .1, 15.0, 3, -50, 38, 98], [8.9, 0, 1.45, z + .1, 14.4, 3, -50, 38, 96],
             [8.9, 0, 1.45, z + .5, 7.4, 0, -50, 38, 38], [10.5, 0, 1.5, z + .5, 6.8, 0, -50, 38, 40],
             [10.5, -.2, 1.55, z + .8, 13.0, -1, -50, 40, 10], [13.4, -.2, 1.5, z + .8, 11.6, -1, -50, 40, 10], [14.2, -.2, 1.5, z + .8, 11.4, -1, -50, 40, 10],
             [14.2, 0, 1.75, z + .4, 13.6, 1, -50, 38, 88], [15.2, 0, 1.8, z + .4, 13.4, 1, -50, 38, 86], [16.4, 0, 2.2, z + .5, 15.6, 0, -50, 38, 78],
             [16.4, 0, 2.2, z + .7, 13.6, -3, -50, 40, 20], [18.0, 0, 2.7, z + 1.0, 9.0, -4, -50, 40, 20], [18.6, 0, 2.8, z + 1.0, 8.2, -4, -50, 40, 20],
             [18.6, 0, 1.9, z + .2, 17.0, 2, -50, 38, 62], [20.4, 0, 1.9, z + .3, 16.0, 2, -50, 38, 58],
             [20.4, 0, 2.0, z + .5, 15.5, -3, -50, 42, 20], [22.1, 0, 2.3, z + .8, 11.0, -4, -50, 44, 20], [22.75, 0, 2.45, z + 1.6, 6.0, -5, -50, 48, 20], [25, 0, 2.45, z + 1.6, 5.8, -5, -50, 48, 20]]
        c = shotline(t, v); sh = sum(.09 * np.exp(-(t - a) * 9) for a in [b + d for b, d in self.crawl.steps] + [16.6, 17.1] if 0 <= t - a < .5) + .15 * (22.7 < t < 22.9); return dict(cam=c[:7], yaw=c[7], shake=float(sh))
if __name__ == "__main__": make(Film, sys.argv[1:])
