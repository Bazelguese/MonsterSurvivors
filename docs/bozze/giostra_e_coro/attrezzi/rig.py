"""Rifa' Coro e Giostra a pezzi, con le ossa, per farli muovere (usa e getta).
python3 rig.py coro|maschere|giostra [q]"""
from quiet import *
import giostra, coro, json
class Rigged(Draft):
    """Come Draft, ma ogni pezzo e' attaccato a un osso (self.bone), o a piu' ossa (weigh)."""
    BONES = {}
    def __init__(self):
        self.o = {}; self.pose = "calm"; self.bone = None; self.weigh = None
        self.m = Model([(n, None, p) for n, p in self.BONES.items()], self.DENSITY, self.ATLAS); self.m.reach = self.REACH; self.blood = []
        sheet = self.m.sheet
        def tied(name, points, weights, **k):
            first = len(self.m.pos); out = sheet(name, points, weights, **k)
            for i in range(first, len(self.m.pos)): self.m.weights[i] = self.weigh(self.m.pos[i]) if self.weigh else {self.bone: 1.0}
            return out
        self.m.sheet = tied; self.build(); self.m.finish()
    def save(self, name):
        b = io.BytesIO(); Image.fromarray(self.img.astype(np.uint8)).save(b, "PNG"); clip = {"rest": ([{}, {}], True)}
        write_glb(name + ".glb", self.m, b.getvalue(), clip, 24)
        Image.fromarray(np.dstack([self.img, np.where(self.glow, 0, 255)]).astype(np.uint8)).save(name + ".png")
# ---- il corpo del Coro: un tubo dritto lungo z, NB ossa
NB = 30; LEN = 9.0
class Sheath(Rigged):
    ATLAS = 1500; DENSITY = 100.; REACH = 2.2; BONES = {"b%02d" % i: (0, 0, LEN * i / (NB - 1)) for i in range(NB)}
    materials = coro.Coro.materials; rags = coro.Coro.rags
    def build(self):
        def w(p):
            x = np.clip(p[2] / LEN * (NB - 1), 0, NB - 1); i = int(x); f = x - i
            return {"b%02d" % i: 1 - f + 1e-6, "b%02d" % min(i + 1, NB - 1): f + 1e-6} if i < NB - 1 else {"b%02d" % i: 1.0}
        self.weigh = w; n = 72; sp = np.stack([np.zeros(n), np.zeros(n), np.linspace(0, LEN, n)], 1); r = np.interp(np.linspace(0, 1, n), [0, .10, .5, .8, .95, 1], [.04, .24, .34, .32, .25, .10])
        self.tube("sheath", sp, r, 12, "sheath", bump=.09); rng = np.random.default_rng(3)
        for k in range(250):
            i = int(rng.uniform(1, n - 2)); a = rng.uniform(0, 6.283); d = V(np.cos(a), np.sin(a), 0); c = sp[i] + d * r[i] * .95; w_ = V(-np.sin(a), np.cos(a), 0) * rng.uniform(.05, .10); L = rng.uniform(.18, .42); f = unit(V(0, 0, -1) + d * .55)
            self.both("rag", [[c - w_, c + w_], [c + d * .05 + f * L * .5 - w_, c + d * .05 + f * L * .5 + w_], [c + f * L - w_ * .1, c + f * L + w_ * .1]], "rag")
class OneMask(Draft):
    ATLAS = 700; DENSITY = 200.; REACH = 1.; POSES = dict(a={})
    def build(self): self.mask((0, 0, 0), np.eye(3), 1.0, "m")
    def materials(self): return dict(m=self.look)
def mouth_paint(o):
    """La faccia, con la bocca aperta da 0 a 1."""
    shut, base = mask_paint("shut"), mask_paint("shut")
    def f(t):
        t = dict(t); t["part"] = np.zeros_like(t["part"]); col, lit = base(t); u, v = t["u"] - .5, t["v"]
        if o > 0:
            clean = ramp(PAL["porcelain"], t["base"] * .60 + .27 + .10 * smooth(.3, 0, np.abs(u)), t["r"], t["c"]); old = (np.abs(v - .755 + .9 * u * u) < .03) & (np.abs(u) < .15); col = np.where(old[:, None], clean, col)
            w, h = .10 + .02 * (1 - o), .018 + .117 * o; m = (u / w) ** 2 + ((v - .755 - .03 * o) / h) ** 2 < 1; rim = ((u / (w * 1.3)) ** 2 + ((v - .755 - .03 * o) / (h * 1.25)) ** 2 < 1) & ~m; col = np.where(rim[:, None], col * .72, col); col = np.where(m[:, None], V(9, 6, 10), col)
        return col, lit
    return f
# ---- la Giostra, un osso per ogni cosa che si muove
def beast_rest(i): a = 2 * np.pi * i / 8; return a, V(np.sin(a) * 1.04, 1.25, np.cos(a) * 1.04)
B = dict(base=(0, 0, 0), roof=(0, 2.30, 0))
for i in range(8):
    a, c = beast_rest(i); Rb = rot(0, np.degrees(a) + 90, 0)
    B["beast%d" % i] = tuple(c); B["head%d" % i] = tuple(c + Rb @ V(0, .40, .42)); B["pole%d" % i] = tuple(c)
for i in range(3): B["on%d" % i] = B["off%d" % i] = (np.sin(np.radians((-26, 0, 26)[i])) * 1.20, 2.74, np.cos(np.radians((-26, 0, 26)[i])) * 1.20)
LEG = []
for k in range(10):
    a = 2 * np.pi * k / 10 + .31; o = V(np.sin(a), 0, np.cos(a)); s = .10 * np.sin(k * 2.3); hip, kn, ft = o * 1.18 + V(0, .66, 0), o * 1.62 + V(0, .52, 0), o * (1.42 + s) + V(0, .0, 0)
    B["thigh%d" % k] = tuple(hip); B["shin%d" % k] = tuple(kn); LEG.append([list(hip), list(kn), list(ft)])
class Ride(Rigged):
    ATLAS = 2100; DENSITY = 110.; REACH = 2.1; BONES = B; materials = giostra.Giostra.materials
    EMPTY = 4
    def build(self):
        G = giostra.Giostra; y0 = .74; roof = 2.30; self.bone = "base"
        self.tube("deck", [V(0, y0 - .10, 0), V(0, y0 - .10, 0), V(0, y0, 0), V(0, y0 + .005, 0)], [.05, 1.36, 1.42, .05], 24, "deck"); self.tube("deckrim", [V(np.sin(a) * 1.42, y0 - .04, np.cos(a) * 1.42) for a in np.linspace(0, 2 * np.pi, 33)], .055, 5, "brass")
        self.tube("column", [V(0, y0, 0), V(0, 1.2, 0), V(0, roof + .3, 0)], [.30, .24, .28], 10, "glassy"); self.tube("ring", [V(0, 1.42, 0), V(0, 1.50, 0), V(0, 1.58, 0)], [.26, .32, .26], 10, "brass"); self.bone = "roof"
        self.tube("roof", [V(0, roof, 0), V(0, roof + .10, 0), V(0, roof + .42, 0), V(0, roof + .72, 0), V(0, roof + 1.0, 0)], [1.62, 1.55, .98, .50, .05], 24, "stripe"); self.m.sheet("under", [[V(np.sin(a) * r, roof + .02 + (1.58 - r) * .15, np.cos(a) * r) for a in np.linspace(0, 2 * np.pi, 25)[:-1]] for r in (1.58, .8, .1)], ONE, closed=True, paint="stripein", settled=True, flip=False); self.tube("roofin", [V(0, roof + .55, 0), V(0, roof + .02, 0)], [.05, 1.58], 24, "stripein")
        n = 48; rng = np.random.default_rng(3); val = [[V(np.sin(a) * r, roof + dy - (0 if j < 2 else .10 * abs(np.sin(a * 12))) - (.0 if j < 2 else .05 * (rng.random() > .8)), np.cos(a) * r) for a in np.linspace(0, 2 * np.pi, n * 2 + 1)] for j, (r, dy) in enumerate(((1.63, .07), (1.645, -.08), (1.63, -.17)))]; self.both("valance", val, "stripe", "stripein")
        for k in range(24): a = 2 * np.pi * k / 24; self.ball("bulb", V(np.sin(a) * 1.67, roof + .05, np.cos(a) * 1.67), .036, "bulb" if (k * 7) % 5 else "bulboff", 6, 5)
        self.tube("finial", [V(0, roof + .94, 0), V(0, roof + 1.06, 0), V(0, roof + 1.18, 0), V(0, roof + 1.38, 0)], [.06, .10, .05, .004], 8, "brass")
        for k in range(3):
            a = np.radians((-26, 0, 26)[k]); c = V(*B["on%d" % k]); self.bone = "on%d" % k; self.ball("big", c, .115, "bulb", 9, 7); self.bone = "off%d" % k; self.ball("big", c, .114, "bulboff", 9, 7); self.bone = "roof"; self.tube("collar", [c - V(np.sin(a) * .07, .03, np.cos(a) * .07), c - V(np.sin(a) * .02, .0, np.cos(a) * .02)], [.13, .12], 9, "brass")
        for i in range(8):
            a, c = beast_rest(i); Rb = rot(0, np.degrees(a) + 90, 0); self.bone = "pole%d" % i; o = V(np.sin(a), 0, np.cos(a)) * 1.04; self.tube("pole", [o + V(0, y0 - .04, 0), o + V(0, 1.5, 0), o + V(0, 2.52, 0)], .021, 6, "brass")
            if i == self.EMPTY: self.tube("cap", [o + V(0, 1.02, 0), o + V(0, 1.06, 0), o + V(0, 1.10, 0)], [.05, .08, .05], 8, "brass"); continue
            head = [False]; tube, eye = self.tube, self.eye; HEAD = ("muzz", "smile", "ear", "horn", "orb", "socket"); outer = self
            def named(name, *p, **q): outer.bone = ("head%d" if name in HEAD else "beast%d") % i; return tube(name, *p, **q)
            self.tube = named; G.beast(self, i, c, Rb, Rb); h = V(*B["head%d" % i]); w = "w%d" % i
            named("neckring", [h + Rb @ V(0, -.115, -.075), h + Rb @ V(0, -.075, -.045)], [.108, .108], 9, "brass"); self.tube = tube
        for k, (hip, kn, ft) in enumerate(LEG):
            w = "w%d" % (k % 8); hip, kn, ft = V(*hip), V(*kn), V(*ft); self.bone = "thigh%d" % k; self.tube("leg", [hip, (hip + kn) / 2, kn], [.10, .088, .075], 7, w); self.ball("knee", kn, .080, "brass", 7, 5); self.bone = "shin%d" % k; an = ft + V(0, .06, 0); self.tube("leg", [kn, (kn + an) / 2, an], [.075, .050, .045], 7, w); self.tube("hoof", [an + V(0, .02, 0), an - V(0, .045, 0), an - V(0, .05, 0)], [.05, .078, .005], 7, "void")
def look(d, name, tall, mid):
    tex = np.dstack([d.img, np.where(d.glow, 128, 255)]).astype(np.uint8); d.m.pos = np.array(d.m.pos)
    Image.fromarray(np.hstack([snapshot(d.m, tex, {}, a, 8, 620, 620, tall, mid, glow=True) for a in (0, 40)])).save(name + "_look.png")
if __name__ == "__main__":
    dirs = 12 if "q" in sys.argv else 40; what = sys.argv[1]
    if what == "coro": d = Sheath(); d.paint(dirs).save("r_sheath"); print(len(d.m.tris), d.m.used)
    if what == "maschere":
        for k in range(5): d = OneMask("a"); d.look = mouth_paint(k / 4); Draft.materials = OneMask.materials; d.paint(dirs); d.save("r_mask%d" % k); look(d, "r_mask%d" % k, 1.2, 0)
        print(len(d.m.tris))
    if what == "giostra": d = Ride(); print(len(d.m.tris), d.m.used); d.paint(dirs).save("r_ride"); look(d, "r_ride", 4.2, 1.9)
    json.dump(dict(bones={k: list(map(float, v)) for k, v in B.items()}, leg=[[list(map(float, q)) for q in l] for l in LEG], nb=NB, len=LEN), open("rig.json", "w"))
