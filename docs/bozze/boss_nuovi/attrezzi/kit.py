"""Attrezzi comuni alle bozze dei boss (usa e getta): forme, mani, denti, occhi, materiali, sangue."""
import sys, io
sys.path.insert(0, "/home/user/MonsterSurvivors/tools")
import numpy as np
from PIL import Image
from model_core import Model, Texels, axis_rot, hexes, noise, ramp, rot, smooth, snapshot, write_glb

V = lambda *a: np.array(a, float)
unit = lambda v: np.asarray(v, float) / max(np.linalg.norm(v), 1e-9)
ONE = lambda r, c: {"root": 1.0}
PAL = dict(
    skin=hexes("0a0809 1a1315 32282b 554a4b 82746e aea091 d6cbba"), claw=hexes("050404 0d0a0a 1b1615 332b28 574c44"),
    cloth=hexes("050607 0c0e10 16191c 24292c 383f42 525a5a"), shroud=hexes("0b0a0b 1d1a1a 39332f 5f564c 8b7f6e b5a992 d3cab4"),
    mud=hexes("080706 14110e 221d18 342c24 4a3f33"), ochre=hexes("120a05 2a1a0b 4a3012 6f4b1c 8f6a30"),
    mask=hexes("2a211d 5c4e44 958674 c4b8a2 e2dac8"), flesh=hexes("0a0203 200608 420c0c 6e1712 9c2a1f c4503a"),
    iron=hexes("060607 111213 1f2122 34373a 565a5c 80858a"), gold=hexes("0d0905 241809 45300f 73541d a37f35 cfae5e"),
    teeth=hexes("3a2a1c 7b6847 b8a67c dccfa8"), blood=hexes("100102 260304 460506 6a0a09 94170f"),
    bone=hexes("17110f 352a24 5f5044 93826d c3b398 e6dcc4"), hide=hexes("050708 0c1113 171f21 263133 3a4849 566564 7d8a84"),
    wool=hexes("040405 0a0a0c 131317 1e1e24 2e2e36 45454e"), horn=hexes("0b0806 211813 40312a 6b5645 9a836a c8b496"),
    pale=hexes("141013 2c2529 4d4448 786c6c a59a94 cfc6bc ece6da"), leather=hexes("0c0604 23130c 43261a 6c4129 94613e b98a5e"))

def frames(pts):
    t = [unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]) for i in range(len(pts))]
    a = V(0, 0, 1) if abs(t[0][2]) < 0.8 else V(1, 0, 0)
    n = unit(a - t[0] * (a @ t[0])); out = []
    for k in t:
        n = unit(n - k * (n @ k)); out.append((n, np.cross(k, n)))
    return out

def curve(keys, count):
    k = [np.array(x, float) for x in keys]; k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]
    out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s); f = s - i; a, b, c, d = k[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)

lerp = lambda x, xs, ys: np.interp(x, xs, ys)

class Draft:
    POSES = {}; BASE = {}; ATLAS = 1600; DENSITY = 150.0; REACH = 1.9
    def __init__(self, pose):
        self.o = dict(self.BASE, **self.POSES[pose]); self.pose = pose
        self.m = Model([("root", None, (0, 0, 0))], self.DENSITY, self.ATLAS); self.m.reach = self.REACH
        self.blood = []; self.build()
        if hasattr(self, "after"): self.m.pos = [self.after(q) for q in self.m.pos]; self.blood = [(self.after(c), r, l, a) for c, r, l, a in self.blood]
        up = V(*self.o.get("shift", (0, 0, 0)))
        self.m.pos = [q + up for q in self.m.pos]; self.blood = [(c + up, r, l, a) for c, r, l, a in self.blood]
        if hasattr(self, "H"): self.H = (self.H[0] + up,) + self.H[1:]
        self.m.finish()
    # ---------------------------------------------------------------- forme
    def tube(self, name, pts, radii, sides=7, paint=None, density=1.0, flat=1.0, frame=None, power=2.0, bump=0.0, seed=0, **k):
        """Un tubo lungo dei punti. flat schiaccia il secondo lato; power > 2 = piu' squadrato; bump = bozzi."""
        pts = np.array(pts, float); fr = frames(pts); rows = []
        radii = np.broadcast_to(radii, len(pts)) if np.ndim(radii) == 0 else radii
        rng = np.random.default_rng(seed + 7)
        for i, p in enumerate(pts):
            n, b = fr[i] if frame is None else (frame[i] if isinstance(frame, list) else frame)
            r = radii[i]; f = flat if np.isscalar(flat) else flat[i]; row = []
            for a in 2 * np.pi * np.arange(sides) / sides:
                c, s = np.cos(a), np.sin(a); q = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
                q *= 1 + bump * (rng.random() - .5) * 2
                row.append(p + (n * c + b * s * f) * r * q)
            rows.append(row)
        return self.m.sheet(name, rows, ONE, closed=True, paint=paint, density=density, **k)

    def both(self, name, g, paint, inside=None, density=1.0):
        """Un telo che si vede da tutte e due le parti."""
        g = np.array(g, float)
        self.m.sheet(name, g, ONE, paint=paint, density=density, settled=True)
        self.m.sheet(name, g, ONE, paint=inside or paint, density=density, flip=True, settled=True)

    def ball(self, name, c, r, paint, sides=8, rows=6, squash=(1, 1, 1), R=np.eye(3), density=1.0, **k):
        g = []
        for t in np.linspace(.02, np.pi - .02, rows):
            g.append([V(*c) + R @ (V(np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a)) * r * V(*squash)) for a in 2 * np.pi * np.arange(sides) / sides])
        return self.m.sheet(name, g, ONE, closed=True, paint=paint, density=density, **k)

    def eye(self, c, way, r, tall=.6, tilt=0.0, up=(0, 1, 0), socket=None):
        """Un occhio rosso acceso: un disco bombato che guarda verso way."""
        w = unit(V(*way)); s = unit(np.cross(V(*up), w)); u = np.cross(w, s)
        s, u = s * np.cos(tilt) + u * np.sin(tilt), u * np.cos(tilt) - s * np.sin(tilt); c = V(*c)
        if socket:
            self.tube("socket", [c - w * r * .5, c - w * r * .05, c + w * r * .12], [r * socket * .8, r * socket, r * 1.02], 9, "void", frame=(s, u * tall * 1.15))
        self.tube("orb", [c - w * r * .5, c + w * r * .12, c + w * r * .42], [r * 1.1, r, r * .08], 9, "glow", frame=(s, u * tall))

    def limb(self, sh, el, wr, k=1.0, paint="arm", spur=True, thick=1.0, spike=.15):
        sh, el, wr = V(*sh), V(*el), V(*wr)
        out = unit(el - (sh + wr) / 2); a = unit(el - sh); b = unit(wr - el)
        up = curve([sh, sh * .62 + el * .38 + out * .035 * k, sh * .25 + el * .75 - out * .012 * k, el - a * .01], 6)[:-1]
        low = curve([el + b * .015, el * .80 + wr * .20 + out * .050 * k, el * .45 + wr * .55 + out * .045 * k, el * .15 + wr * .85 - out * .012 * k, wr], 9)
        r = np.array([.098, .082, .066, .044, .040] + [.056, .062, .066, .056, .044, .034, .027, .026, .034]) * k * thick
        self.tube("arm", np.concatenate([up, low]), r, 8, paint, flat=.82)
        if spur:
            s = unit(a - b * .9)
            self.tube("spur", [el - s * .05 * k, el + s * .015 * k, el + s * .075 * k, el + s * spike * k], np.array([.046, .044, .024, .002]) * k * thick, 6, "bone")

    def hand(self, wrist, fwd, up, size=1.0, bends=(28, -34, -78), spread=1.0, floor=None, thumb=1.0, curls=None, paint="hand", nails="finger", long=1.0):
        w, f = V(*wrist), unit(V(*fwd)); u = V(*up); u = unit(u - f * (u @ f)); s = np.cross(u, f)
        palm = [w - f * .015 * size, w + f * .035 * size, w + f * .10 * size, w + f * .15 * size]
        self.tube("palm", palm, np.array([.030, .044, .062, .050]) * size, 7, paint, flat=.5, frame=(s, u))
        for i in range(5):
            if i == 4: base, a, L = w + f * .05 * size + s * .045 * thumb * size, 62 * thumb, .80
            else:
                q = (i - 1.5) / 1.5
                base, a, L = w + f * (.135 - .02 * abs(q)) * size - s * .045 * q * thumb * size, -17 * q * thumb * spread, [1., 1.14, 1.08, .86][i]
            d = axis_rot(u, a) @ f; ax = np.cross(d, u); p = base; pts = [p]
            for ln, bd in zip((.115, .10, .105), bends if curls is None else curls[i]):
                step = axis_rot(ax, bd) @ d * ln * L * size * long; pts.append(p + step * .5); p = p + step; pts.append(p)
            pts = np.array(pts)
            if floor is not None: pts[:, 1] = np.maximum(pts[:, 1], floor + .004)
            self.tube("finger", pts, np.array([.021, .0155, .0195, .0135, .0165, .010, .0015]) * size, 5, nails, density=1.1)

    def cloth(self, name, top, low, rows, tatter, seed, paint="cloth", sway=(0, 0, 0), fold=.022, bulge=.05, inside=None, center=(0, 0), density=1.0):
        top = np.array(top, float); low = np.array(low, float); n = len(top); rng = np.random.default_rng(seed); g = []
        cut = 1 - tatter * rng.random(n)
        for r in range(rows):
            t = r / (rows - 1); row = []
            for j in range(n):
                s = t * cut[j]; p = top[j] * (1 - s) + low[j] * s
                out = unit(V(p[0] - center[0], 0, p[2] - center[1] + 1e-6))
                row.append(p + out * (fold * np.sin(j * 2.1 + seed) * smooth(0, .5, s) + np.sin(np.pi * min(s, 1)) * bulge) + V(*sway) * s * s)
            g.append(row)
        self.both(name, g, paint, inside, density)

    def chain(self, pts, size=.03, paint="iron"):
        """Una catena: anelli alternati lungo una linea."""
        pts = np.array(pts, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); step = size * 2.0
        n = max(2, int(d[-1] / step)); at = np.linspace(0, d[-1], n + 1); q = np.stack([np.interp(at, d, pts[:, k]) for k in range(3)], 1)
        for i in range(n):
            t = unit(q[i + 1] - q[i]); a = unit(np.cross(t, V(.3, .2, 1) if abs(t[1]) > .5 else V(0, 1, 0))); b = np.cross(t, a); s = a if i % 2 else b
            c = (q[i] + q[i + 1]) / 2; L = np.linalg.norm(q[i + 1] - q[i])
            loop = [c + t * np.cos(x) * L * .68 + s * np.sin(x) * size * .62 for x in np.linspace(0, 2 * np.pi, 7)]
            self.tube("link", loop, size * .20, 3, paint)

    def ring(self, c, R, rad, thick, a0=0, a1=360, n=28, paint="iron", sides=5, flat=.7, taper=False):
        """Un anello nel piano XY girato da R (R @ asse z = l'asse)."""
        pts = [V(*c) + R @ V(np.sin(np.radians(a)) * rad, np.cos(np.radians(a)) * rad, 0) for a in np.linspace(a0, a1, n)]
        r = np.full(n, thick)
        if taper: r[0] = r[-1] = thick * .25
        self.tube("ring", pts, r, sides, paint, flat=flat)

    def tooth(self, p, way, side, w, h, d=.6, paint="tooth"):
        """Un dente da persona: largo e piatto."""
        p, y, s = V(*p), unit(V(*way)), unit(V(*side)); b = np.cross(y, s)
        self.tube("tooth", [p - y * h * .25, p + y * h * .25, p + y * h * .85, p + y * h], np.array([.8, 1, .95, .6]) * w * .5, 6, paint, frame=(s, b * d), power=3.2, density=1.7)

    def fang(self, p, way, w, h, bend=(0, 0, 0)):
        p, y = V(*p), unit(V(*way))
        self.tube("fang", [p - y * h * .2, p + y * h * .3, p + y * h * .7 + V(*bend) * .5, p + y * h + V(*bend)], np.array([1, .9, .55, .05]) * w * .5, 5, "tooth", density=1.4)

    def bleed(self, c, r, long=3.0, amount=1.0): self.blood.append((V(*c), r, long, amount))

    # ---------------------------------------------------------------- materiali
    def materials(self): return {}
    def paint(self, dirs=40):
        m = self.m; tx = Texels(m); tx.occlusion(dirs, 220, .010); n = m.atlas; img = np.zeros((n, n, 3)); glow = np.zeros((n, n), bool)
        table = dict(COMMON, **self.materials()); ys, xs = np.mgrid[0:n, 0:n]
        kinds = sorted({p["paint"] for p in m.parts}); code = np.array([kinds.index(p["paint"]) for p in m.parts] + [-1])[tx.part]
        for k, kind in enumerate(kinds):
            q = code == k
            if not q.any(): continue
            t = dict(p=tx.p[q], n=tx.n[q], u=tx.u[q], v=tx.v[q], ao=tx.ao[q], r=ys[q], c=xs[q], part=tx.part[q])
            p = t["p"]; t["fine"], t["mid"], t["big"] = noise(p * 90, 1), noise(p * 28, 2), noise(p * 9, 3)
            t["light"] = .5 + .5 * t["n"][:, 1]
            t["base"] = .16 + .62 * t["ao"] ** 1.2 + .14 * (t["light"] - .5) + .16 * (t["mid"] - .5) + .10 * (t["fine"] - .5)
            out = table[kind](t)
            col, lit = out if isinstance(out, tuple) else (out, None)
            if kind not in ("glow", "void") and self.blood:
                wet = np.zeros(len(p))
                streak = noise(p * V(34, 3.0, 34), 31); rough = noise(p * 22, 33)
                for c, r, long, amount in self.blood:
                    d = p - c; dy = np.where(d[:, 1] < 0, d[:, 1] / long, d[:, 1])
                    e = np.sqrt(d[:, 0] ** 2 + d[:, 2] ** 2 + dy ** 2) / r
                    wet = np.maximum(wet, amount * (1.05 - e + 1.0 * (streak - .5) * smooth(.2, .9, e) + .35 * (rough - .5)))
                hit = wet > .30
                red = ramp(PAL["blood"], t["base"] * .85 + .20 * (wet - .3) + .5 * (t["fine"] > .86) - .02, t["r"], t["c"])
                keep = np.zeros(len(p), bool) if lit is None else lit
                col = np.where((hit & ~keep)[:, None], red, col)
                edge = (wet > .20) & ~hit & ~keep; col = np.where(edge[:, None], col * V(.72, .40, .38), col)
            img[t["r"], t["c"]] = col
            if lit is not None: glow[t["r"][lit], t["c"][lit]] = True
        self.img, self.glow = np.clip(img, 0, 255), glow
        return self

    def save(self, name):
        rgba = np.dstack([self.img, np.where(self.glow, 0, 255)]).astype(np.uint8); b = io.BytesIO(); Image.fromarray(self.img.astype(np.uint8)).save(b, "PNG")
        write_glb(name + ".glb", self.m, b.getvalue(), {}, 24); Image.fromarray(rgba).save(name + ".png")

def skin(pal="skin", bruise=.5, dark=0.0, sinew=.11):
    def f(t):
        p, u, v = t["p"], t["u"], t["v"]
        s = np.abs(np.sin(u * 2 * np.pi * 3 + 3 * noise(np.stack([u * 0, v * 9, u * 0], 1), 7)))
        vein = np.abs(noise(p * V(16, 7, 16), 11) - .5) < .022
        col = ramp(PAL[pal], t["base"] + sinew * s - .10 - .16 * vein - dark, t["r"], t["c"])
        b = (smooth(.55, .8, t["big"]) * bruise)[:, None]
        return col * (1 - b) + col * V(.86, .50, .54) * b
    return f
def arm(pal="skin", dark=.46):
    s = skin(pal)
    def f(t):
        q = dict(t); q["base"] = t["base"] - dark * smooth(.45, .95, t["v"]) + .10 * np.exp(-((t["v"] - .29) / .04) ** 2)
        return s(q)
    return f
def finger(pal="skin", dark=.30, nail="claw"):
    def f(t):
        v = t["v"]; x = t["base"] - dark + .14 * np.exp(-((v - .36) / .05) ** 2) + .10 * np.exp(-((v - .68) / .04) ** 2)
        return np.where((v < .72)[:, None], ramp(PAL[pal], x - .10 * v, t["r"], t["c"]), ramp(PAL[nail], t["base"] + .35 * np.exp(-((t["u"] - .3) / .1) ** 2), t["r"], t["c"]))
    return f
def plain(pal, add=0.0, gain=1.0, grain=(60, 14, 60), lines=.22, width=.03):
    return lambda t: ramp(PAL[pal], t["base"] * gain + add - lines * (np.abs(noise(t["p"] * V(*grain), 5) - .5) < width), t["r"], t["c"])
def flesh(t):
    """Carne viva: fibre che corrono nel verso del pezzo, lucida, con grasso chiaro."""
    fib = np.abs(np.sin(t["u"] * 46 + 5 * noise(t["p"] * 12, 14)))
    x = t["base"] * .95 + .26 * (fib - .5) - .04
    col = ramp(PAL["flesh"], x, t["r"], t["c"])
    fat = noise(t["p"] * V(14, 14, 14), 17) > .74
    col = np.where((fat & (fib > .55))[:, None], ramp(PAL["shroud"], t["base"] * .8 + .1, t["r"], t["c"]) * V(1, .86, .72), col)
    return np.where(((t["fine"] > .88) & (t["ao"] > .5))[:, None], V(214, 120, 104), col)
def cloth(pal="cloth", hem="mud", add=-.03):
    def f(t):
        fold = noise(t["p"] * V(22, 3.5, 22), 8) - .5
        col = ramp(PAL[pal], t["base"] * .92 + .42 * fold + add, t["r"], t["c"])
        dirt = smooth(.45, 1., t["v"] + .4 * (t["mid"] - .5)) > .5
        col = np.where(dirt[:, None], ramp(PAL[hem], t["base"], t["r"], t["c"]), col)
        return np.where((t["v"] > .975)[:, None], col * 1.35 + 6, col)
    return f
def metal(pal="iron", rust=1.0):
    def f(t):
        col = ramp(PAL[pal], t["base"] + .08 + .25 * (t["mid"] > .72), t["r"], t["c"]); k = (rust * smooth(.42, .7, .6 * t["big"] + .4 * t["mid"]))[:, None]
        return col * (1 - k) + col * V(1.35, .80, .55) * k
    return f
def relic(t):
    """Oro vecchio e annerito, inciso a tacche."""
    v, u = t["v"], t["u"]; x = t["base"] * .82 - .06 - .30 * (np.abs(((v * 44) % 1) - .5) < .10) + .16 * (t["mid"] > .70) - .25 * smooth(.45, .75, t["big"])
    col = ramp(PAL["gold"], x, t["r"], t["c"]); g = (smooth(.60, .80, noise(t["p"] * 15, 23)) * .7)[:, None]
    return col * (1 - g) + g * ramp(hexes("060a09 12201d 21403a 3c665c"), t["base"], t["r"], t["c"])
def fur(pal="wool", add=0.0, grain=(70, 9, 70), depth=.55, sheen=None):
    def f(t):
        h = noise(t["p"] * V(*grain), 6); x = t["base"] * .85 + depth * (h - .5) + add
        return ramp(PAL[pal] if isinstance(pal, str) else pal, x, t["r"], t["c"])
    return f
def glow(t):
    d = t["v"]; col = np.tile(V(255, 40, 24), (len(d), 1)); col = np.where((d > .84)[:, None], V(255, 128, 84), col)
    return col, np.ones(len(d), bool)
COMMON = dict(
    skin=skin(), arm=arm(), hand=skin(dark=.24, bruise=.3), finger=finger(), bone=plain("bone", -.02), tooth=lambda t: ramp(PAL["teeth"], t["base"] + .15 - .40 * (1 - smooth(0, .45, t["v"])), t["r"], t["c"]),
    flesh=flesh, cloth=cloth(), shroud=cloth("shroud", "mud", .02), iron=metal(), gold=metal("gold", .7), glow=glow,
    relic=lambda t: relic(t), void=lambda t: np.tile(V(7, 4, 6), (len(t["v"]), 1)), throat=lambda t: ramp(PAL["flesh"], t["base"] * .55 + .10 * np.sin(t["v"] * 50) - .05, t["r"], t["c"]), wool=fur())

def run(cls, name):
    """python3 file.py posa [anteprima]: scrive nome_posa.glb/.png e una tavola veloce."""
    import time
    for pose in sys.argv[1].split(","):
        s = time.time(); d = cls(pose); quick = "q" in sys.argv[2:]; d.paint(16 if quick else 40)
        if not quick: d.save("%s_%s" % (name, pose))
        P = d.m.pos; tall = max(2.6, 1.12 * np.ptp(P[:, 1]), 1.05 * np.ptp(P[:, 0]), 1.0 * np.ptp(P[:, 2])); mid = (P[:, 1].max() + P[:, 1].min()) / 2
        tex = np.dstack([d.img, np.where(d.glow, 128, 255)]).astype(np.uint8)
        shots = [snapshot(d.m, tex, {}, a, b, 620, 620, tall, mid, glow=True) for a, b in ((25, 5), (0, 5), (80, 5), (180, 12))]
        Image.fromarray(np.vstack([np.hstack(shots[:2]), np.hstack(shots[2:])])).save("%s_%s_look.png" % (name, pose))
        print(name, pose, len(d.m.tris), "tri, atlante", d.m.used, "x", np.round([P[:, 0].min(), P[:, 0].max()], 2), "y", np.round([P[:, 1].min(), P[:, 1].max()], 2), "z", np.round([P[:, 2].min(), P[:, 2].max()], 2), "%.0fs" % (time.time() - s))

# ---------------------------------------------------------------- una testa da persona, coi lineamenti veri
ANG = np.radians([-180, -152, -122, -95, -72, -54, -39, -26, -14, -5, 5, 14, 26, 39, 54, 72, 95, 122, 152])
HY = [.130, .124, .106, .080, .056, .042, .030, .018, .002, -.014, -.030, -.044, -.054]
LY = [-.058, -.074, -.092, -.110, -.124, -.130]
def head_profile(y):
    ys = [-.13, -.11, -.08, -.05, -.02, .02, .05, .09, .12, .13]
    return (lerp(y, ys, [.014, .036, .050, .062, .074, .080, .082, .072, .042, .0004]), lerp(y, ys, [.052, .076, .080, .082, .080, .082, .088, .076, .046, .0004]), lerp(y, ys, [.0, .02, .04, .06, .09, .11, .115, .10, .055, .0004]))
def head(self, h, R, K, jaw=0.0, paint="face", nose=1.0, gaunt=1.0, hollow=1.0, warp=None, name="head", fat=1.0):
    """h = dove, R = come e' girata, K = quanto e' grande, jaw = gradi di bocca aperta."""
    h = V(*h); P = lambda q: h + R @ (V(*q) * K); hinge = V(0, -.012, -.028); J = axis_rot((1, 0, 0), jaw)
    def row(y, inner=0.0):
        w, zf, zb = head_profile(y); out = []
        for a in ANG:
            s, c = np.sin(a), np.cos(a); x = w * np.sign(s) * abs(s) ** .92 * (1 + (fat - 1) * smooth(.03, -.05, y)); z = zf * max(c, 0) ** .75 if c > 0 else zb * c
            if c > 0:
                ax = abs(x)
                z += nose * .030 * np.exp(-(x / .0125) ** 2) * smooth(.045, -.018, y) * (1 - smooth(-.020, -.034, y))
                z -= hollow * .026 * np.exp(-((ax - .034) / .018) ** 2 - ((y - .028) / .015) ** 2)
                z += .009 * np.exp(-((ax - .034) / .026) ** 2 - ((y - .053) / .010) ** 2) + .007 * np.exp(-((ax - .055) / .018) ** 2 - ((y + .002) / .013) ** 2)
                z -= gaunt * .013 * np.exp(-((ax - .050) / .018) ** 2 - ((y + .046) / .022) ** 2)
                z += .006 * np.exp(-(x / .022) ** 2 - ((abs(y + .056) - .010) / .008) ** 2)
                if inner: z -= inner * smooth(.050, .026, ax)
            out.append(V(x, y, z))
        return out
    top = [row(y) for y in HY]; low = [[hinge + J @ (q - hinge) for q in row(y)] for y in LY]
    lip = row(-.056, .055); lip2 = [hinge + J @ (q - hinge) for q in row(-.057, .055)]
    rows = top + [lip, lip2] + low
    if warp: rows = [[warp(q) for q in r] for r in rows]
    self.m.sheet(name, [[P(q) for q in r] for r in rows], ONE, closed=True, paint=paint, density=2.0)
    self.H = (h, R, K); self.jaw = (hinge, J)
    self.P = P; self.PJ = lambda q: P(hinge + J @ (V(*q) - hinge))
Draft.head = head
def face_teeth(self, up=True, down=True, n=8, h=.013, gap=1.0, w=.036):
    """Denti da persona lungo le due labbra."""
    R = self.H[1]; K = self.H[2]; Rj = R @ self.jaw[1]
    for i in range(n):
        x = (i - (n - 1) / 2) / ((n - 1) / 2) * w; z = .073 - 9.0 * x * x; side = unit(V(1, 0, -18 * x)); tw = 2.15 * w / n * (1.15 - .3 * abs(x) / w)
        if up: self.tooth(self.P((x, -.050, z)), R @ V(0, -1, 0), R @ side, tw * K, h * K * gap)
        if down: self.tooth(self.PJ((x, -.066, z - .002)), Rj @ V(0, 1, 0), Rj @ side, tw * .92 * K, h * K * gap)
Draft.face_teeth = face_teeth
def face_eyes(self, r=.0105, tall=.62, tilt=.12, y=.028, z=.063, x=.034, look=(0, 0, 1)):
    R, K = self.H[1:]
    for s in (-1, 1): self.eye(self.P((s * x, y, z)), R @ V(*look), r * K, tall, tilt * s, up=R @ V(0, 1, 0))
Draft.face_eyes = face_eyes
def face_paint(self, pal="pale", dark=0.0, extra=None):
    """Pelle del volto: orbite nere, labbra, bocca buia."""
    def f(t):
        h, R, K = self.H; q = (t["p"] - h) @ R / K; x, y, z = q.T; ax = np.abs(x); front = z > .0
        val = t["base"] * .80 + .20 - dark - .10 * (np.abs(noise(t["p"] * V(20, 9, 20), 11) - .5) < .02)
        e = ((ax - .034) / .024) ** 2 + ((y - .028) / .017) ** 2; val -= .62 * np.exp(-np.maximum(e - .35, 0) * .9) * front
        val -= .20 * np.exp(-((ax - .012) / .005) ** 2 - ((y + .027) / .004) ** 2) * front
        val -= .10 * np.exp(-((ax - .046) / .012) ** 2 - ((y + .045) / .02) ** 2) * front
        col = ramp(PAL[pal], val, t["r"], t["c"])
        b = (smooth(.55, .8, t["big"]) * (.4 if pal != 'wax' else 0.))[:, None]; col = col * (1 - b) + col * V(.84, .56, .62) * b
        rowv = t["v"]; part = self.lip_v
        mouth = (rowv > part[0]) & (rowv < part[1]) & (ax < .047) & front
        col = np.where(mouth[:, None], V(16, 3, 4) + 26 * t["ao"][:, None] * V(1, .1, .1), col)
        if extra: col = extra(t, q, col)
        return col
    return f
Draft.face_paint = face_paint
_sheet = Model.sheet
def _keep(self, name, points, *a, **k):
    if name == "head":
        g = np.array(points, float); d = np.linalg.norm(np.diff(np.concatenate([g, g[:, :1]], 1), axis=0), axis=2).mean(1); v = np.concatenate([[0], np.cumsum(d)]) / d.sum(); n = len(HY); self.lip = (v[n - 1] + .3 * (v[n] - v[n - 1]), v[n + 2] - .3 * (v[n + 2] - v[n + 1]))
    return _sheet(self, name, points, *a, **k)
Model.sheet = _keep
Draft.lip_v = property(lambda self: self.m.lip)
