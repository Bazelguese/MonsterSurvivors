"""Attrezzi della quarta famiglia: corpi vivi e sbagliati. Busti con costole e vertebre, bocche, ciuffi, pelli."""
from third import *
PAL.update(ivory=hexes("0b0807 211a15 463a2e 7a6a55 b0a084 ddd0b2"), ash=hexes("050506 121214 26262a 45454a 737278 a9a6a6"), livid=hexes("060508 15121a 2b2630 4c4650 7a727a b0a8a8"),
    clay=hexes("060404 160c0a 2e1a15 4e2f26 7a5142 ad8269"), moldy=hexes("060605 151511 2c2b23 50503f 827f66 b8b294"), rustred=hexes("080303 1c0a08 3a1510 5f261b 8a4630 b87e58"), night=hexes("030306 090a10 13151e 20232f 333744 505564"), scarf=hexes("120a05 2f1c0b 5a3b13 8d611e b98a36 dcb765"))
def hide(pal, bruise=.35, dark=0., sinew=.10): return skin(pal, bruise, dark, sinew)
def worn(pal, hem=None, add=0.0, cut=.5):
    """Stoffa vecchia: pieghe, bordo sporco, fili chiari in fondo."""
    return cloth(pal, hem or pal, add)
COMMON.update(torn=lambda t: ramp(hexes("060304 170c0d 2e1a1a 4d3330 755750"), t["base"] * .9 + .2 * (t["fine"] - .5), t["r"], t["c"]), hairs=lambda t: ramp(PAL["night"], t["base"] * .7 + .55 * (noise(t["p"] * V(60, 3, 60), 6) - .5) - .02, t["r"], t["c"]), deep=lambda t: np.tile(V(6, 3, 7), (len(t["v"]), 1)) + 10 * t["ao"][:, None] * (1 - t["v"][:, None]),
    gum=lambda t: ramp(hexes("0a0306 1d0a10 38161d 5a2a30 804b4c"), t["base"] * .8, t["r"], t["c"]), rope=lambda t: ramp(PAL["scarf"], t["base"] * .8 - .30 * (np.abs(((t["v"] * 30 + t["u"] * 2) % 1) - .5) < .12), t["r"], t["c"]), scarfc=cloth("scarf", "mud", .02), nightc=cloth("night", "night", .02))
class Trunk:
    """Un busto: linea dei centri, larghezza e spessore. at(v, angolo): 0 = davanti, 90 = lato +, 180 = schiena."""
    def __init__(self, keys, w, d, side=(1, 0, 0), n=22):
        self.c = curve([V(*k) for k in keys], n); L = np.linspace(0, 1, n); self.n = n; f = np.linspace(0, 1, len(w)); self.w = np.interp(L, f, w); self.d = np.interp(L, np.linspace(0, 1, len(d)), d); self.s = []; self.f = []
        for i in range(n):
            t = unit(self.c[min(i + 1, n - 1)] - self.c[max(i - 1, 0)]); s = V(*(side(L[i]) if callable(side) else side)); s = unit(s - t * (s @ t)); self.s.append(s); self.f.append(np.cross(s, t))
        self.s, self.f = np.array(self.s), np.array(self.f)
    def pick(self, a, v): x = np.clip(v, 0, 1) * (self.n - 1); return np.array([np.interp(x, np.arange(self.n), a[:, k]) for k in range(3)])
    def way(self, v, a): a = np.radians(a); return unit(self.pick(self.f, v) * np.cos(a) + self.pick(self.s, v) * np.sin(a))
    def at(self, v, a, k=1.0):
        x = np.clip(v, 0, 1) * (self.n - 1); w, d = np.interp(x, np.arange(self.n), self.w), np.interp(x, np.arange(self.n), self.d); r = np.radians(a); return self.pick(self.c, v) + (self.pick(self.f, v) * np.cos(r) * d + self.pick(self.s, v) * np.sin(r) * w) * k
def anatomy(chest=(.40, .84), ribs=.055, waste=.30, blades=0., groove=.06, hip=.10, count=7.5, extra=None):
    """Quanto sporge la pelle: costole, ventre scavato, scapole, vertebre, ossa del bacino. v = 0 bacino, 1 collo; a = 0 davanti."""
    def f(v, a):
        b = np.abs((np.asarray(a, float) + 180) % 360 - 180); g = lambda x, m, w: np.exp(-((x - m) / w) ** 2); c = smooth(chest[0], chest[0] + .08, v) * (1 - smooth(chest[1] - .05, chest[1] + .03, v)); L = chest[1] - chest[0]
        ph = (v - chest[0] + .13 * (1 + np.cos(np.radians(b))) * .5) / L * count * 2 * np.pi; r = ribs * c * np.sin(ph) * smooth(8, 30, b) * (1 - .45 * smooth(140, 172, b)); r = np.where(r > 0, r * 1.25, r)
        out = r - waste * g(v, chest[0] - .08, .13) * np.maximum(np.cos(np.radians(b)), -.15) - .05 * g(b, 0, 14) * c
        out = out - groove * 1.4 * g(b, 180, 24) * smooth(.12, .3, v) + groove * 1.5 * g(b, 180, 6.5) * (.45 + .55 * np.sin(v * 86)) * smooth(.05, .15, v) + hip * g(v, .10, .07) * g(b, 62, 26)
        if blades: out = out + blades * (g(v, .73, .085) * g(b, 143, 13) + .5 * g(v, .80, .03) * g(b, 128, 22)) - blades * .5 * g(v, .60, .05) * g(b, 145, 20)
        return out + (extra(v, a) if extra else 0)
    return f
def fleshed(pal, A, gain=2.6, dark=.03, bruise=.35, extra=None):
    """La pelle del busto: scura nei solchi, chiara dove l'osso spinge."""
    def f(t):
        a = t["u"] * 360; v = t["v"]; l = A(v, a); l2 = A(np.clip(v - .012, 0, 1), a); q = dict(t); vein = np.abs(noise(t["p"] * V(9, 5, 9), 11) - .5) < .014
        q["base"] = t["base"] * .92 + np.clip(l * gain, -.34, .20) + np.clip((l - l2) * 7, -.16, .12) - dark - .10 * vein; col = ramp(PAL[pal], q["base"], t["r"], t["c"]); b = (smooth(.52, .8, t["big"]) * bruise)[:, None]; col = col * (1 - b) + col * V(.80, .50, .52) * b
        return extra(t, col) if extra else col
    return f
def trunk(self, T, paint, sides=30, A=None, rows=56, name="trunk", **k):
    ang = np.linspace(0, 360, sides, endpoint=False); g = [[T.at(v, a, 1 + (float(A(v, a)) if A else 0)) for a in ang] for v in np.linspace(0, 1, rows)]; self.m.sheet(name, g, ONE, closed=True, paint=paint, **k)
    for r, o in ((g[0], -1), (g[-1], 1)):   # i due capi non restano aperti
        c = np.mean(r, 0); t = unit(T.c[1] - T.c[0]) if o < 0 else unit(T.c[-1] - T.c[-2]); b = np.mean([np.linalg.norm(p - c) for p in r]); rows_ = [[c + (p - c) * k_ + t * o * b * np.sqrt(max(1 - k_ * k_, 0)) * .55 for p in r] for k_ in (1, .85, .55, .05)]
        for fl in (False, True): self.m.sheet("cap", rows_, ONE, closed=True, paint="capped", flip=fl)
def sinew(self, a, b, n, r, spread, paint, seed=0, sag=.0):
    """Tendini e pelle strappata: fili tesi fra due punti."""
    rng = np.random.default_rng(seed); a, b = V(*a), V(*b)
    for _ in range(n): o, q = rng.normal(0, spread, 3), rng.normal(0, spread, 3); self.tube("sinew", [a + o, (a + b) / 2 + (o + q) * .3 + V(0, -sag, 0), b + q], np.array([1, .45, 1]) * r * rng.uniform(.6, 1.4), 4, paint)
def gash(self, C, sx, sy, w, W, H, depth, paint="deep", torn="torn", seed=2, n=30, lip=.035, prof=None):
    """Uno squarcio asciutto: bordo di pelle irregolare, dentro buio."""
    rng = np.random.default_rng(seed); A = np.linspace(0, 360, n, endpoint=False); k = 1 + .10 * rng.normal(size=n); k = (k + np.roll(k, 1)) / 2; prof = prof or (lambda a: 0.)
    rim = [C + sx * np.sin(np.radians(a)) * W * k[i] + sy * np.cos(np.radians(a)) * H * k[i] + w * prof(a) for i, a in enumerate(A)]; rows = [[p * (1 - t) + C * t - w * depth * t ** .8 for p in rim] for t in np.linspace(0, .94, 5)]
    for fl in (0, 1): self.m.sheet("throat", rows, ONE, closed=True, paint=paint, settled=True, flip=bool(fl))
    lipr = lip * (1 + .5 * rng.normal(size=n)); lipr = np.clip(lipr, lip * .4, lip * 1.8); self.tube("lip", rim + [rim[0]], np.append(lipr, lipr[0]), 6, torn, flat=.8); return lambda a: C + sx * np.sin(np.radians(a)) * W + sy * np.cos(np.radians(a)) * H + w * prof(a)
def ribs(self, T, v0, v1, n, a0=22, a1=165, r=.022, paint="bone", drop=.06, out=1.01, flare=0.0):
    for i in range(n):
        v = v0 + (v1 - v0) * i / max(n - 1, 1)
        for s in (-1, 1):
            A = np.linspace(a1, a0, 9); self.tube("rib", [T.at(v - drop * smooth(120, 20, a), s * a, out + flare * smooth(100, a0, a)) for a in A], r * np.interp(np.linspace(0, 1, 9), [0, .3, .8, 1], [.7, 1, .9, .35]), 5, paint)
def spine(self, T, v0, v1, n, r=.05, paint="bone", out=1.0, spike=.0, a=180):
    for i in range(n):
        v = v0 + (v1 - v0) * i / (n - 1); p = T.at(v, a, out); w = T.way(v, a); k = 1 + .25 * np.sin(np.pi * i / (n - 1))
        if spike: self.tube("knob", [p - w * r, p + w * r * .3, p + w * spike * k * .55, p + w * spike * k], [r * 1.1 * k, r * k, r * .5, .003], 6, paint)
        else: self.ball("knob", p, r * k, paint, 7, 5)
def tufts(self, T, v0, v1, n, L=.22, paint="hairs", a0=-180, a1=180, seed=6, fall=.6, w=.05):
    rng = np.random.default_rng(seed)
    for _ in range(n):
        v = rng.uniform(v0, v1); a = rng.uniform(a0, a1); p = T.at(v, a, .95); d = T.way(v, a); t = unit(T.pick(T.c, min(v + .05, 1)) - T.pick(T.c, max(v - .05, 0))); f = unit(-t * fall + d * .35 + V(0, -.35, 0) + rng.normal(0, .12, 3)); s = unit(np.cross(d, f)) * w * rng.uniform(.7, 1.3); l = L * rng.uniform(.6, 1.3); self.both("tuft", [[p - s, p + s], [p + d * .03 + f * l * .5 - s * .85, p + d * .03 + f * l * .5 + s * .85], [p + f * l - s * .1, p + f * l + s * .1]], paint)
def hair(self, roots, tips, paint="hairs", w=.06, seed=1, wave=.05):
    """Ciocche lunghe: da ogni radice alla sua punta."""
    rng = np.random.default_rng(seed)
    for a, b in zip(roots, tips):
        a, b = V(*a), V(*b); pts = [a * (1 - t) + b * t + rng.normal(0, wave, 3) * np.sin(np.pi * t) for t in np.linspace(0, 1, 6)]; self.tube("lock", pts, w * np.array([.6, 1, 1, .85, .55, .04]) * rng.uniform(.7, 1.25), 5, paint, flat=.45)
def leg(self, hip, knee, foot, k=1.0, paint="arm", way=(0, 0, 1), size=1.6, thick=1.0, floor=0, bends=(4, -18, -20), spur=False, foot_paint="hand", spread=.8, long=.8):
    self.limb(hip, knee, foot, k, paint, spur=spur, thick=thick); self.hand(foot, way, (0, 1, .1), size, bends, floor=floor, spread=spread, long=long, paint=foot_paint, thumb=.8)
def strap(self, pts, r, paint="rope", sides=5, **k): self.tube("strap", pts, r, sides, paint, **k)
def scarf(self, c, R, rad, thick, tails=(), paint="scarfc"):
    c = V(*c)
    for i in range(3): A = np.linspace(0, 2 * np.pi, 15); self.tube("wrap", [c + R @ V(np.sin(a) * rad * (1 + .06 * i), .055 * (i - 1) * thick / .05 + .02 * np.sin(a * 2 + i), np.cos(a) * rad * (1 + .06 * i)) for a in A], thick * (1 + .12 * np.sin(A * 3 + i)), 6, paint)
    for a, b, w in tails: a, b = V(*a), V(*b); s = V(w, 0, 0); self.both("tail", [[a * (1 - t) + b * t - s * (1 - .2 * t) + V(.04 * np.sin(5 * t), 0, .05 * np.sin(4 * t + 1)), a * (1 - t) + b * t + s * (1 - .2 * t) + V(.04 * np.sin(5 * t), 0, .02 * np.sin(4 * t))] for t in np.linspace(0, 1, 7)], paint)
def maw(self, C, ring, depth, way, lip, paint_out, back=None, teeth=0, tooth=(.10, .16), gap=(35, 145), lipr=.05, rows=5, throat="deep", n=26, skipout=False):
    """Una bocca: ring(a) = punto del labbro (a in gradi, 0 = in alto). Dentro scende per depth lungo -way; fuori torna a back."""
    C, w = V(*C), unit(V(*way)); A = np.linspace(0, 360, n, endpoint=False); L = [V(*ring(a)) for a in A]; inn = [[p * (1 - t) + C * t - w * depth * t ** .8 for p in L] for t in np.linspace(0, .92, rows)]; self.m.sheet("throat", inn, ONE, closed=True, paint=throat, settled=True, flip=True); self.m.sheet("throat", inn, ONE, closed=True, paint=throat, settled=True)
    rng = np.random.default_rng(8); q = np.clip(1 + .35 * rng.normal(size=len(L)), .5, 1.7); pts = L + [L[0]]; self.tube("lip", pts, lipr * np.append(q, q[0]), 6, lip, flat=.8)
    if back is not None: B = V(*back); self.m.sheet("cheek", [[p * (1 - t) + B * t + unit(p - C) * .18 * np.sin(np.pi * t) for p in L] for t in np.linspace(0, 1, 6)], ONE, closed=True, paint=paint_out)
    if teeth:
        for i in range(teeth):
            a = 360 * (i + .5) / teeth; m = a % 180
            if gap and gap[0] < m < gap[1]: continue
            p, q = V(*ring(a)), V(*ring(a + 3)); side = unit(q - p); d = unit(C - p); z = np.random.default_rng(i + 31).normal(size=4); self.tooth(p + d * lipr * .4 - w * (.03 + .02 * z[0]), unit(d + w * (.10 + .10 * z[1]) + side * .10 * z[2]), side, tooth[0] * (1 + .10 * z[3]), tooth[1] * (1 + .22 * z[0]))
for f in (sinew, gash, trunk, ribs, spine, tufts, hair, leg, strap, scarf, maw): setattr(Draft, f.__name__, f)
