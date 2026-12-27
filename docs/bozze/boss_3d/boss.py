"""Bozza usa e getta del boss in 3D: corpo gia' in posa, tessuto a pixel, .glb per la foto."""
import sys, io, os, json
sys.path.insert(0, "/home/user/MonsterSurvivors/tools")
import numpy as np
from PIL import Image
from model_core import Model, Texels, axis_rot, hexes, noise, ramp, rot, smooth, snapshot, write_glb

SKIN = hexes("0a0809 1a1315 32282b 554a4b 82746e aea091 d6cbba")
CLAW = hexes("050404 0d0a0a 1b1615 332b28 574c44")
CLOTH = hexes("050607 0c0e10 16191c 24292c 383f42 525a5a")
MUD = hexes("080706 14110e 221d18 342c24 4a3f33")
OCHRE = hexes("120a05 2a1a0b 4a3012 6f4b1c 8f6a30")
MASK = hexes("2a211d 5c4e44 958674 c4b8a2 e2dac8")
FLESH = hexes("060202 160506 330a0b 5c1413 8a2a22")
IRON = hexes("060607 111213 1f2122 34373a 565a5c")
BEAST = hexes("08050e 140b20 241536 3a2456 5c3f80")
TEETH = hexes("3a2a1c 7b6847 b8a67c dccfa8")
V = lambda *a: np.array(a, float)
unit = lambda v: v / max(np.linalg.norm(v), 1e-9)
ONE = lambda r, c: {"root": 1.0}

def frames(pts):
    """Un riferimento per ogni punto, senza avvitarsi."""
    t = [unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]) for i in range(len(pts))]
    a = V(0, 0, 1) if abs(t[0][2]) < 0.8 else V(1, 0, 0)
    n = unit(a - t[0] * (a @ t[0])); out = []
    for k in t:
        n = unit(n - k * (n @ k)); out.append((n, np.cross(k, n)))
    return out

def curve(keys, count):
    """Catmull-Rom fra i punti chiave."""
    k = [np.array(x, float) for x in keys]; k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]
    out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s); f = s - i; a, b, c, d = k[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)

class Boss:
    def __init__(self, pose):
        self.o = dict(DEFAULT, **pose)
        self.m = Model([("root", None, (0, 0, 0))], 150.0, 1400)
        self.build(); self.m.finish()

    def tube(self, name, pts, radii, sides=7, paint=None, density=1.0, flat=1.0, frame=None, tip=False):
        pts = np.array(pts); fr = frames(pts); rows = []
        for i, p in enumerate(pts):
            n, b = fr[i] if frame is None else frame
            r = radii[i]; f = flat if np.isscalar(flat) else flat[i]
            rows.append([p + (n * np.cos(a) + b * np.sin(a) * f) * r for a in 2 * np.pi * np.arange(sides) / sides])
        self.m.sheet(name, rows, ONE, closed=True, paint=paint, density=density)

    def limb(self, sh, el, wr, side, k=1.0):
        sh, el, wr = V(*sh), V(*el), V(*wr)
        out = unit(el - (sh + wr) / 2); a = unit(el - sh); b = unit(wr - el)
        up = curve([sh, sh * .62 + el * .38 + out * .035, sh * .25 + el * .75 - out * .012, el - a * .01], 6)[:-1]
        low = curve([el + b * .015, el * .80 + wr * .20 + out * .050, el * .45 + wr * .55 + out * .045, el * .15 + wr * .85 - out * .012, wr], 10)
        r = [.098, .082, .066, .044, .040] + [.056, .060, .066, .058, .046, .036, .029, .0245, .026, .034]
        self.tube("arm", np.concatenate([up, low]), np.array(r) * k, 8, "arm", flat=.80)
        # l'osso del gomito esce dalla pelle
        s = unit(a - b * .9)
        self.tube("spur", [el - s * .05, el + s * .015, el + s * .075, el + s * .15], np.array([.046, .044, .024, .002]) * k, 6, "spur")

    def hand(self, wrist, fwd, up, size=1.0, bends=(28, -34, -78), spread=1.0, ground=True, thumb=1.0, curls=None):
        w, f = V(*wrist), unit(V(*fwd)); u = V(*up); u = unit(u - f * (u @ f)); s = np.cross(u, f)
        palm = [w - f * .015 * size, w + f * .035 * size, w + f * .10 * size, w + f * .15 * size]
        self.tube("palm", palm, np.array([.030, .044, .062, .050]) * size, 7, "hand", flat=.5, frame=(s, u))
        for i in range(5):
            if i == 4:
                base, a, L = w + f * .05 * size + s * .045 * thumb * size, 62 * thumb, .80
            else:
                q = (i - 1.5) / 1.5
                base, a, L = w + f * (.135 - .02 * abs(q)) * size - s * .045 * q * thumb * size, -17 * q * thumb * spread, [1., 1.14, 1.08, .86][i]
            d = axis_rot(u, a) @ f; ax = np.cross(d, u); p = base; pts = [p]; ang = 0
            b = bends if curls is None else curls[i]
            for seg, (ln, bd) in enumerate(zip((.115, .10, .105), b)):
                step = axis_rot(ax, bd) @ d * ln * L * size
                pts.append(p + step * .5); p = p + step; pts.append(p)
            pts = np.array(pts)
            if ground:
                pts[:, 1] = np.maximum(pts[:, 1], .004)
            self.tube("finger", pts, np.array([.021, .0155, .0195, .0135, .0165, .010, .0015]) * size, 5, "finger", density=1.1)

    def cloth(self, name, top, drop, rows, tatter, seed, back=None, paint="cloth", sway=(0, 0, 0)):
        """Un lembo: top = punti in alto, drop(j) = punto in basso; l'orlo e' strappato."""
        top = np.array(top, float); n = len(top); rng = np.random.default_rng(seed); g = []
        low = np.array([drop(j) for j in range(n)], float)
        cut = 1 - tatter * rng.random(n)
        for r in range(rows):
            t = r / (rows - 1); row = []
            for j in range(n):
                s = t * cut[j]
                p = top[j] * (1 - s) + low[j] * s
                fold = .022 * np.sin(j * 2.1 + seed) * smooth(0, .5, s)
                out = unit(V(p[0], 0, p[2] + 1e-6))
                bulge = np.sin(np.pi * min(s, 1)) * .05
                row.append(p + out * (fold + bulge) + V(*sway) * s * s)
            g.append(row)
        g = np.array(g)
        self.m.sheet(name, g, ONE, paint=paint)
        self.m.sheet(name, g - .004 * V(0, 0, 0), ONE, paint=paint, flip=True)

    def build(self):
        o = self.o; L = V(*o["lift"]); H = axis_rot((1, 0, 0), o["hunch"]); C0 = V(0, 1.15, -.1); self.T = T = lambda *p: H @ (V(*p) - C0) + C0 + L
        # --- gabbia di costole -------------------------------------------------------------
        spine = curve([T(0, 1.60, -.10), T(0, 1.42, -.21), T(0, 1.20, -.235), T(0, .98, -.22), T(0, .82, -.13), T(0, .70, -.06), T(0, .56, -.09), T(0, .44, -.16)], 22)
        rad = [.042 + .016 * (i % 2) for i in range(22)]
        rad = np.array(rad) * np.interp(range(22), [0, 12, 21], [1.1, 1, .25])
        self.tube("spine", spine, rad, 6, "bone")
        op = o["open"]
        for side in (-1, 1):
            for i in range(7):
                t = i / 6; y = 1.45 - .60 * t; w = .335 * np.sin(np.pi * (.30 + .52 * t)) ** .6; d = .285 * np.sin(np.pi * (.30 + .5 * t)) ** .5
                pts = []; end = 170 - 12 * abs(t - .4) - 9 * ((i + (side > 0)) % 2)
                for k, a in enumerate(np.linspace(8, end, 9)):
                    r = np.radians(a); f = k / 8
                    p = V(side * w * np.sin(r), y + .035 - .10 * f + .04 * f * f, -d * np.cos(r) + .015)
                    if op > 0:
                        hinge = V(side * .06, y, -.2)
                        p = hinge + axis_rot((0, 1, 0), side * op * (34 + 16 * f)) @ (p - hinge) + V(0, op * .10 * f * (1 - 2 * t), 0)
                    pts.append(T(*p))
                self.tube("rib", pts, [.024, .029, .030, .029, .028, .025, .021, .015, .002], 5, "rib", flat=.7, density=1.1)
        # la parete di dietro, buia
        g = []
        for i in range(6):
            t = i / 5; y = 1.44 - .60 * t; w = .312 * np.sin(np.pi * (.30 + .52 * t)) ** .6; d = .262 * np.sin(np.pi * (.30 + .5 * t)) ** .5
            g.append([T(w * np.sin(a), y, -d * np.cos(a) + .0) for a in np.radians(np.linspace(-98, 98, 9))])
        self.m.sheet("wall", g, ONE, paint="void"); self.m.sheet("wall", g, ONE, paint="wall", flip=True)
        # --- chi c'e' dentro ----------------------------------------------------------------
        self.beast(T(*o["beast"]), o)
        # --- spalle e collo -------------------------------------------------------------------
        self.tube("hump", curve([T(0, 1.40, -.10), T(0, 1.50, -.075), T(0, 1.60, -.05), T(0, 1.665, -.01), T(0, 1.70, .02)], 6), [.15, .205, .185, .115, .06, .045], 9, "torso", flat=1.0, frame=(V(1, 0, 0), V(0, 0, .72)))
        for s in (-1, 1):
            self.tube("collar", curve([T(s * .02, 1.545, .075), T(s * .11, 1.565, .09), T(s * .20, 1.54, .02)], 5), [.012, .017, .017, .018, .02], 5, "bone")
        h = T(*o["head"])
        self.tube("neck", curve([T(0, 1.62, -.01), T(0, 1.70, .03) * .6 + (h + V(0, -.12, -.05)) * .4, h + V(0, -.09, -.05)], 6), [.058, .046, .041, .040, .043, .046], 7, "arm")
        self.head(h, rot(*o["look"]), o)
        # --- braccia che fanno da zampe --------------------------------------------------------
        for key, k in (("fl", 1.), ("fr", 1.), ("bl", 1.06), ("br", 1.06)):
            a = o[key]; self.limb(T(*a["s"]), a["e"], a["w"], 1, k)
            self.hand(a["w"], a["f"], a.get("u", (0, 1, 0)), a.get("size", 1.55), a.get("b", (26, -30, -74)), ground=a.get("g", True), thumb=1 if key[1] == "l" else -1, spread=a.get("sp", 1.25))
        # --- le due braccia piccole, da persona --------------------------------------------------
        for key in ("sl", "sr"):
            a = o[key]; s = 1 if key == "sl" else -1
            sh, el, wr = T(s * .15, 1.52, .06), T(*a["e"]), T(*a["w"])
            self.tube("small", np.concatenate([curve([sh, el], 4)[:-1], curve([el, wr], 5)]), [.032, .024, .021, .024, .020, .018, .014, .013], 6, "small", density=1.2)
            self.hand(T(*a["w"]), a["f"], a["u"], .58, a["b"], ground=False, thumb=s * a.get("th", 1), curls=a.get("curls"), spread=a.get("sp", 1.))
        # --- mantello -----------------------------------------------------------------------------
        def ring(a0, a1, n, r, y, z=0., squash=.8):
            return [T(r * np.sin(np.radians(a)), y, -r * squash * np.cos(np.radians(a)) + z) for a in np.linspace(a0, a1, n)]
        top = ring(-74, 74, 11, .15, 1.655, .0)
        self.cloth("train", top, lambda j: T(.42 * np.sin(np.radians(-74 + 14.8 * j)), .10 - L[1] * .8, -.30 - .34 * np.cos(np.radians(-74 + 14.8 * j))), 8, .42, 3, sway=o["sway"])
        for s in (-1, 1):
            ang = np.linspace(58, 138, 6) * s
            top = [T(.15 * np.sin(np.radians(a)), 1.655 - .03 * i / 5, -.12 * np.cos(np.radians(a))) for i, a in enumerate(ang)]
            self.cloth("cape", top if s > 0 else top[::-1], (lambda j, s=s, q=(ang if s > 0 else ang[::-1]): T(.37 * np.sin(np.radians(q[j])), 1.20, -.30 * np.cos(np.radians(q[j])))), 5, .40, 5 + s)
        # brandelli sotto la gabbia
        for k, (x, z, y1, w) in enumerate(((-.10, -.02, .34, .05), (.02, .05, .22, .055), (.12, -.03, .42, .045), (-.01, -.14, .30, .06))):
            top = [T(x + w * q, .97, z) for q in (-1.3, 0, 1.3)]
            self.cloth("strip", top, lambda j: T(x * 1.15 + w * .8 * (j - 1), y1, z + .02), 5, .3, 20 + k)
        # sciarpa: quel che resta
        c = h + V(0, -.125, -.035)
        for dy, r in ((.0, .078), (-.035, .088)):
            loop = [c + V(np.sin(a) * r, dy + .012 * np.sin(2 * a + dy * 60), np.cos(a) * r * .9) for a in np.linspace(0, 2 * np.pi, 11)[:-1]]
            rows = [[p + unit(p - c - V(0, dy, 0)) * ox + V(0, oy, 0) for p in loop] for ox, oy in ((0, .026), (.018, .012), (.018, -.012), (0, -.026))]
            self.m.sheet("scarf", rows, ONE, closed=True, paint="scarf")
        self.cloth("tail", [c + V(.055, -.02, .05), c + V(.09, -.02, .02)], lambda j: c + V(.085 + .05 * j, -.40, .12), 6, .2, 9, paint="scarf", sway=(.02, 0, .03))
        # --- l'anello spezzato dietro la testa -------------------------------------------------------
        hc = h + V(0, .07, -.17)
        for R, off, a0, a1, tl in ((.31, V(0, 0, 0), 38, 332, 0), (.17, V(.235, -.135, .0), -150, 95, 62)):
            M = axis_rot((0, 1, 0), tl) @ axis_rot((1, 0, 0), -8)
            pts = [hc + off + M @ V(np.sin(np.radians(a)) * R, np.cos(np.radians(a)) * R, 0) for a in np.linspace(a0, a1, 15 if R > .2 else 11)]
            rr = np.full(len(pts), .026 if R > .2 else .019); rr[0] = rr[-1] = .006
            self.tube("ring", pts, rr * 1.15, 4, "iron", flat=.42)

    def beast(self, c, o):
        k = o["bs"]
        pts = [c + V(0, y, 0) * k for y in (-.165, -.13, -.07, 0, .06, .105, .13)]
        self.tube("beast", pts, np.array([.05, .14, .165, .150, .118, .080, .012]) * k, 9, "beast", frame=(V(1, 0, 0), V(0, 0, .82)))
        for s in (-1, 1):
            self.tube("ear", [c + V(s * .075, .075, .0) * k, c + V(s * .125, .15, -.01) * k, c + V(s * .17, .235, -.03) * k], np.array([.05, .042, .003]) * k, 6, "beast", flat=.5)
            e = c + V(s * .055, .030, .126) * k; tilt = axis_rot((0, 0, 1), s * 20)
            ex, ey = tilt @ V(1, 0, 0), tilt @ V(0, .56, 0)
            self.tube("orb", [e + V(0, 0, -.02) * k, e, e + V(0, 0, .010) * k], np.array([.034, .029, .003]) * k, 8, "glow", frame=(ex, ey))
            p = self.T(*o["paw"][0 if s < 0 else 1])
            self.tube("paw", [p + V(-s * .02, -.03, -.06), p + V(0, 0, -.015), p + V(0, .008, .022), p + V(0, -.02, .032)], [.022, .030, .027, .006], 6, "beast")

    def head(self, h, R, o):
        K = o["hs"]; P = lambda *p: h + V(0, .02, 0) + R @ V(*p) * K; Q = (lambda x, y, z: P(-x, -y, z)) if o["flip"] else P
        # cappuccio: anelli dal volto all'indietro, con la punta alta e strappata
        prof = [(-.045, .0, .070, .098, 0), (.012, .0, .098, .128, 0), (.040, .004, .112, .146, .0), (.005, .012, .128, .165, .015), (-.06, .02, .128, .162, .03), (-.125, .012, .098, .122, .035), (-.170, -.01, .045, .055, .02), (-.18, -.02, .004, .004, .0)]
        rows = []
        for z, y, w, t, peak in prof:
            row = []
            for a in 2 * np.pi * np.arange(12) / 12:
                x, yy = np.sin(a) * w, np.cos(a) * t
                if yy > 0: yy += peak * np.cos(a) ** 4; x *= 1 - .22 * np.cos(a) ** 2
                row.append(P(x, y + yy, z - .035 * (1 - np.cos(a)) * (z > 0)))
            rows.append(row)
        self.m.sheet("hood", rows, ONE, closed=True, paint="hood", settled=True, flip=True)
        self.m.sheet("hood", rows[:4], ONE, closed=True, paint="inhood", settled=True)
        # la maschera, in due meta': split le apre come ante
        sp = o["split"]
        for s in (-1, 1):
            g = []
            for r in range(11):
                v = r / 10; y = .098 - .205 * v; half = .074 * np.sqrt(max(0, 1 - ((v - .44) / .585) ** 2)) ** .8
                row = []
                for k in range(6):
                    q = k / 5; x = q * half
                    z = .052 * np.sqrt(max(0, 1 - q * q * .93)) - .03 * (v - .4) ** 2
                    if k <= 1: z += (.016 if k == 0 else .003) * smooth(.36, .60, v) * (1 - smooth(.60, .66, v))     # naso
                    z -= .010 * np.exp(-((q - .45) / .22) ** 2 - ((v - .43) / .09) ** 2)                                # orbite
                    z += .005 * np.exp(-(q / .35) ** 2 - ((v - .76) / .04) ** 2)                                        # labbra
                    p = V(s * x, y, z)
                    if sp > 0:
                        hinge = V(s * .072, 0, -.005); p = hinge + axis_rot((0, 1, 0), s * 30 * sp) @ (p - hinge) + V(s * .050 * sp, -.006 * s, .040 * sp)
                    row.append(Q(*p))
                g.append(row)
            self.m.sheet("maskL" if s > 0 else "maskR", g, ONE, density=3.2, paint="maskL" if s > 0 else "maskR", flip=s < 0)
            self.m.sheet("maskback", g, ONE, density=1., paint="flesh", flip=s > 0)
        if sp > 0:
            g = [[P(.078 * np.sin(a) * np.sin(np.pi * (.12 + .76 * v)), .095 - .20 * v, .012 - .055 * np.cos(a)) for a in np.radians(np.linspace(-90, 90, 7))] for v in np.linspace(0, 1, 8)]
            self.m.sheet("gum", g, ONE, paint="throat", density=1.5); self.m.sheet("gum", g, ONE, paint="throat", density=1.5, flip=True)
            for s in (-1, 1):
                for i in range(8):
                    v = (i + .5) / 8; y = .088 - .180 * v; w = .064 * np.sin(np.pi * (.14 + .72 * v)); b = .0135 * (1 - .3 * abs(v - .5))
                    self.tube("tooth", [P(s * w, y, .018), P(s * (w - .018), y, .034), P(s * (w - .034), y, .036)], np.array([b, b * .95, b * .55]) * K, 5, "tooth", density=1.6)
        if sp > 0:
            return

    # ------------------------------------------------------------------ tessuto
    def paint(self):
        m = self.m; tx = Texels(m); tx.occlusion(60, 220, .010)
        n = m.atlas; img = np.zeros((n, n, 3)); glow = np.zeros((n, n))
        kinds = np.array([p["paint"] for p in m.parts] + ["-"])[tx.part]
        ys, xs = np.mgrid[0:n, 0:n]; self.tx = tx
        for kind in set(kinds.flat) - {"-"}:
            q = kinds == kind; r, c = ys[q], xs[q]; p, nn, u, v, ao = tx.p[q], tx.n[q], tx.u[q], tx.v[q], tx.ao[q]
            fine, mid, big = noise(p * 90, 1), noise(p * 28, 2), noise(p * 9, 3)
            light = .5 + .5 * nn[:, 1]
            base = .16 + .62 * ao ** 1.2 + .14 * (light - .5) + .16 * (mid - .5) + .10 * (fine - .5)
            if kind in ("arm", "small", "torso"):
                sinew = np.abs(np.sin(u * 2 * np.pi * 3 + 3 * noise(np.stack([u * 0, v * 9, u * 0], 1), 7)))
                vein = np.abs(noise(p * V(16, 7, 16), 11) - .5) < .022
                x = base + .11 * sinew - .10 - .16 * vein
                if kind == "arm":
                    x -= .46 * smooth(.45, .95, v) + .10 * (big > .55); x += .10 * np.exp(-((v - .29) / .04) ** 2) - .12 * smooth(.12, 0, v)
                col = ramp(SKIN, x, r, c)
                bruise = smooth(.55, .8, big) * .5
                col = col * (1 - bruise[:, None]) + col * V(.86, .52, .56) * bruise[:, None]
            elif kind == "hand": col = ramp(SKIN, base - .34 + .1 * np.abs(np.sin(u * 14)), r, c)
            elif kind == "finger":
                x = base - .30 + .14 * np.exp(-((v - .36) / .05) ** 2) + .10 * np.exp(-((v - .68) / .04) ** 2)
                col = np.where((v < .70)[:, None], ramp(SKIN, x - .10 * v, r, c), ramp(CLAW, base + .35 * np.exp(-((u - .3) / .1) ** 2), r, c))
            elif kind in ("bone", "rib"): col = ramp(SKIN, base + .10 - (.30 * smooth(.86, 1, v) if kind == "rib" else 0) - .22 * (np.abs(noise(p * V(60, 14, 60), 5) - .5) < .03), r, c)
            elif kind == "wall": col = ramp(SKIN, base - .22 - .15 * (np.sin(v * 44) > .4), r, c)
            elif kind == "inhood": col = ramp(CLOTH, .22 * ao, r, c)
            elif kind == "spur": col = ramp(SKIN, base + .22 - .1 * (fine > .6), r, c)
            elif kind == "void": col = ramp(FLESH, .30 * ao + .10 * mid, r, c)
            elif kind in ("cloth", "hood"):
                fold = noise(p * V(22, 3.5, 22), 8) - .5
                x = base * .92 + .42 * fold - .03
                inside = kind == "hood"
                if inside: x -= .7 * (1 - smooth(.06, .16, v)); x += .14 * np.exp(-((v - .20) / .02) ** 2)
                col = ramp(CLOTH, x, r, c)
                if not inside:
                    dirt = smooth(.45, 1., v + .4 * (mid - .5)); d = ramp(MUD, base, r, c); hit = dirt > .5
                    col = np.where(hit[:, None], d, col)
                    hem = v > .975; col = np.where(hem[:, None], col * 1.35 + 6, col)
            elif kind == "scarf": col = ramp(OCHRE, base - .06 + .22 * (noise(p * V(18, 60, 18), 4) - .5) - .2 * smooth(.6, 1, v), r, c)
            elif kind == "iron": col = ramp(IRON, base + .1 + .25 * (mid > .72), r, c); rust = smooth(.42, .7, .6 * big + .4 * mid)[:, None]; col = col * (1 - rust) + col * V(1.35, .82, .58) * rust
            elif kind == "beast": col = ramp(BEAST, .06 + .50 * ao * smooth(.0, .5, ao) + .22 * (light - .4) + .22 * (noise(p * V(70, 20, 70), 6) - .5), r, c)
            elif kind == "glow":
                col = np.tile(V(255, 40, 24), (len(r), 1)); core = v > .80; col = np.where(core[:, None], V(255, 96, 54), col); glow[q] = 1
            elif kind == "tooth": col = ramp(TEETH, base + .15 - .35 * (1 - smooth(0, .4, v)), r, c)
            elif kind in ("flesh", "throat"):
                col = ramp(FLESH, base * .8 + .25 * np.abs(np.sin(v * 40)) - .1, r, c)
                if kind == "throat": col = ramp(FLESH, .15 + .5 * np.abs(u - .5) + .12 * np.sin(v * 60), r, c)
            elif kind.startswith("mask"):
                s = 1 if kind == "maskL" else -1
                x = .62 + .30 * ao + .10 * (light - .5) + .10 * (big - .5) - .34 * smooth(.55, 1., u)
                x -= .16 * smooth(.35, .75, noise(p * 40, 21)) * smooth(.3, 1, v)
                eye = ((u - .50) / .25) ** 2 + ((v - .44) / .058) ** 2
                x -= .42 * np.exp(-np.maximum(eye - 1, 0) * .55)
                x -= .22 * np.exp(-((v - .325 - .10 * (u - .4) ** 2) / .012) ** 2) * (u > .16) * (u < .8)
                x -= .28 * np.exp(-((u - .10) / .05) ** 2 - ((v - .625) / .012) ** 2)
                col = ramp(MASK, x, r, c, .7)
                col = np.where((eye < 1)[:, None], V(9, 5, 6), col)
                iris = ((u - .47) / .095) ** 2 + ((v - .442) / .026) ** 2
                col = np.where((iris < 1)[:, None], V(255, 46, 28), col); glow[r[iris < 1], c[iris < 1]] = 1
                lip = np.abs(v - .765 - .012 * np.cos(u * 6)) < .008 + .010 * (1 - u / .36)
                col = np.where((lip & (u < .36))[:, None], V(38, 20, 18), col)
                low = (np.abs(v - .800) < .010) & (u < .20); col = np.where(low[:, None], col * V(.86, .52, .56), col)
                tear = (np.abs(u - .44 - .03 * np.sin(v * 30)) < .018) & (v > .47) & (v < (.90 if s > 0 else .66)); col = np.where(tear[:, None], col * V(.55, .30, .28), col)
                crack = np.abs(u - .012 - .035 * np.abs(np.sin(v * 21 + 1)) * (noise(np.stack([v * 30, v * 0, v * 0], 1), 3))) < .006
                col = np.where((crack)[:, None], V(24, 16, 14), col)
                if s > 0:
                    for a0, sl in ((.17, .28), (.30, -.16)):
                        k = (np.abs(v - a0 - sl * u - .03 * np.sin(u * 17)) < .006) & (u < .75); col = np.where(k[:, None], V(40, 30, 26), col)
            else: raise SystemExit(kind)
            img[r, c] = col
        self.img, self.glow = np.clip(img, 0, 255), glow
        return self

    def save(self, name):
        rgba = np.dstack([self.img, 255 * (1 - self.glow)]).astype(np.uint8)   # alfa 0 = acceso
        b = io.BytesIO(); Image.fromarray(self.img.astype(np.uint8)).save(b, "PNG")
        write_glb(name + ".glb", self.m, b.getvalue(), {}, 24); Image.fromarray(rgba).save(name + ".png")

leg = lambda s, e, w, f, **k: dict(s=s, e=e, w=w, f=f, **k)
DEFAULT = dict(
    lift=(0, 0, 0), hunch=13, flip=0, hs=1.34, open=0., split=0., head=(0, 1.90, .24), look=(8, 0, 0), sway=(0, 0, -.05), beast=(0, 1.15, -.04), bs=1.12,
    paw=((-.16, 1.12, .24), (.16, 1.12, .24)),
    fl=leg((.17, 1.53, .00), (.66, 1.86, .34), (.50, .21, .84), (.25, -.42, 1)), fr=leg((-.17, 1.53, .00), (-.74, 1.64, .36), (-.80, .21, .70), (-.45, -.42, 1)),
    bl=leg((.15, 1.52, -.10), (.94, 1.98, -.40), (1.16, .21, -.22), (.9, -.42, .5)), br=leg((-.15, 1.52, -.10), (-.86, 2.10, -.40), (-1.24, .21, -.36), (-1, -.42, .35)),
    sl=dict(e=(.40, 1.22, .16), w=(.17, 1.015, .335), f=(-1, .12, .10), u=(0, .15, 1), b=(-8, -22, -30), th=-1),
    sr=dict(e=(-.40, 1.16, .16), w=(-.15, .915, .325), f=(1, .02, .06), u=(0, .15, 1), b=(-8, -22, -30), th=-1))
POSES = dict(
    calm={}, flip=dict(flip=1),
    order=dict(sr=dict(e=(-.44, 1.34, .30), w=(-.80, 1.42, .62), f=(-.75, .06, 1), u=(0, 1, 0), b=(-4, -4, -8), curls=[(3, 0, -3), (-60, -80, -50), (-65, -90, -60), (-70, -90, -60), (-20, -40, -40)], th=1), look=(4, -8, 0),
               fr=leg((-.17, 1.55, .0), (-.86, 2.06, .10), (-.78, 2.30, 1.02), (.25, -.55, .9), u=(0, .75, .6), b=(18, -26, -44), g=False, size=1.5, sp=1.7), lift=(.03, .03, .02)),
    split=dict(split=1., look=(10, -6, 0), lift=(0, -.04, .06), head=(0, 1.86, .22)),
    down=dict(open=1., lift=(0, -.66, .05), head=(.05, 1.84, .22), look=(24, 14, 18), sway=(0, 0, -.1), beast=(0, 1.15, .06), paw=((-.17, 1.03, .24), (.17, 1.03, .24)),
              fl=leg((.17, 1.53, .00), (.86, 1.30, .10), (.96, .12, .98), (.3, -.15, 1), b=(4, -8, -14)), fr=leg((-.17, 1.53, .00), (-.90, 1.22, .16), (-.80, .12, 1.10), (-.1, -.15, 1), b=(4, -8, -14)),
              bl=leg((.15, 1.52, -.10), (.98, 1.50, -.50), (1.45, .12, .25), (1, -.15, .3), b=(4, -8, -14)), br=leg((-.15, 1.52, -.10), (-1.02, 1.42, -.42), (-1.5, .12, .30), (-1, -.15, .4), b=(4, -8, -14)),
              sl=dict(e=(.40, 1.36, .20), w=(.50, 1.16, .34), f=(.2, -1, .3), u=(0, .2, 1), b=(-4, -14, -20)), sr=dict(e=(-.40, 1.36, .20), w=(-.52, 1.14, .34), f=(-.2, -1, .3), u=(0, .2, 1), b=(-4, -14, -20))))

if __name__ == "__main__":
    name = sys.argv[1]; b = Boss(POSES[name]).paint(); b.save(name)
    print(name, len(b.m.tris), "triangoli, atlante", b.m.used, "alto", b.m.pos[:, 1].max(), "girati", set(b.m.turned))
    shots = [snapshot(b.m, b.img, {}, t, tl, 620, 640, 2.7, 1.12) for t, tl in ((25, 6), (0, 6), (90, 6), (180, 14))]
    Image.fromarray(np.hstack(shots)).save(name + "_look.png")
