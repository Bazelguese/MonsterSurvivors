"""Gli attrezzi del forno degli habitat (tools/habitat_model.py): si scolpisce in una griglia (terra, roccia,
radici... ognuna una pelle sola), si riduce a pochi triangoli, e ogni faccia prende colore, ombra nelle pieghe e
luce propria. Le cose a spigoli vivi (cristalli, assi, foglie) si aggiungono triangolo per triangolo.
Y in alto, si guarda da +Z. Vuole: pip install numba scikit-image fast-simplification scipy
"""
import json, struct
import numpy as np
import fast_simplification
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes


def V(*a): return np.array(a, float)
def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def hexa(t): return np.array([int(t[i:i + 2], 16) / 255. for i in (0, 2, 4)])
def linear(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def curve(pts, n):
    """Una linea morbida che passa dai punti."""
    k = [np.array(p, float) for p in pts]; k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]; out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, n):
        i = int(s); f = s - i; a, b, c, d = k[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def hashed(i, seed):
    n = (i[0].astype(np.int64) * 374761393 + i[1].astype(np.int64) * 668265263 + i[2].astype(np.int64) * 2147483647 + seed * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.


def noise(p, freq, seed=0):
    """Rumore morbido fra -1 e 1 nei punti p (3, ...)."""
    q = p * np.reshape(np.broadcast_to(freq, 3), (3,) + (1,) * (p.ndim - 1)); i = np.floor(q); f = q - i; f = f * f * (3 - 2 * f); out = 0.
    for c in range(8):
        o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1]); w = 1.
        for a in range(3): w = w * (f[a] if o[a] else 1 - f[a])
        out = out + w * hashed([i[a] + o[a] for a in range(3)], seed)
    return out * 2 - 1


class Set:
    """Un posto: la griglia dove si scolpisce, le materie, e i triangoli sciolti."""
    def __init__(self, low, high, step=.1, seed=1):
        self.low, self.high, self.step = V(*low), V(*high), step; self.rng = np.random.default_rng(seed)
        ax = [np.arange(l, h + step * .5, step) for l, h in zip(self.low, self.high)]
        self.shape = tuple(len(a) for a in ax); self.p = np.array(np.meshgrid(*ax, indexing="ij"), np.float32); self.field = {}; self.loose = {}

    # --- Scolpire: ogni forma si fonde (k) nella sua materia, o si scava (cut)
    def _window(self, lo, hi):
        a = np.clip(np.floor((np.asarray(lo) - self.low) / self.step).astype(int), 0, self.shape); b = np.clip(np.ceil((np.asarray(hi) - self.low) / self.step).astype(int) + 1, 0, self.shape)
        return tuple(slice(i, j) for i, j in zip(a, b))
    def _mix(self, group, w, d, k, cut):
        f = self.field.setdefault(group, np.full(self.shape, 9., np.float32)); a = f[w]
        if d.size == 0: return
        if cut: h = np.maximum(k - np.abs(a + d), 0) / k; f[w] = np.maximum(a, -d) + h * h * k * .25
        else: h = np.maximum(k - np.abs(a - d), 0) / k; f[w] = np.minimum(a, d) - h * h * k * .25
    def ball(self, group, c, r, k=.25, cut=False, wild=0., freq=1.2, seed=3):
        r = np.broadcast_to(np.array(r, float), 3); reach = r + k + wild * 2 + .8; w = self._window(V(*c) - reach, V(*c) + reach); p = self.p[(slice(None),) + w]
        q = p - np.reshape(c, (3, 1, 1, 1)); s = np.reshape(r, (3, 1, 1, 1)); n = np.sqrt(((q / s) ** 2).sum(0)); m = np.sqrt(((q / (s * s)) ** 2).sum(0)); d = n * (n - 1) / np.maximum(m, 1e-6)
        if wild: d = d + wild * noise(p, freq, seed)
        self._mix(group, w, d, k, cut)
    def tube(self, group, pts, radii, k=.2, cut=False, wild=0., freq=2., seed=5, n=None, flat=1.):
        q = curve(pts, n or 6 * (len(pts) - 1) + 1); r = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(radii)), radii); reach = r.max() + k + wild * 2 + .5
        w = self._window(q.min(0) - reach, q.max(0) + reach); p = self.p[(slice(None),) + w]; best = np.full(p.shape[1:], 9., np.float32); squash = np.reshape([1, 1 / flat, 1], (3, 1, 1, 1))
        for a, b, ra, rb in zip(q[:-1], q[1:], r[:-1], r[1:]):
            e = p - a[:, None, None, None]; ab = b - a; t = np.clip(np.tensordot(ab, e, 1) / max(ab @ ab, 1e-9), 0, 1)
            best = np.minimum(best, np.sqrt((((e - ab[:, None, None, None] * t) * squash) ** 2).sum(0)) - (ra + (rb - ra) * t))
        if wild: best = best + wild * noise(p, freq, seed)
        self._mix(group, w, best, k, cut)
    def fill(self, group, d): self.field[group] = d.astype(np.float32)
    def rough(self, group, much, freq, seed=0, where=None):
        a = much * noise(self.p, freq, seed); self.field[group] = (self.field[group] + (a if where is None else a * where)).astype(np.float32)

    def solid(self, among=None):
        """Quanto manca a qualcosa di pieno: serve a ombre e a dove si poggiano i piedi."""
        return np.minimum.reduce([f for g, f in self.field.items() if among is None or g in among])
    def at(self, field, pts): return map_coordinates(field, ((np.asarray(pts) - self.low) / self.step).T, order=1, mode="nearest")
    def floor(self, x, z, top=1.6, among=None):
        """La quota di dove si poggia lì, cercata da top in giù."""
        f = self.solid(among); ys = np.arange(top, self.low[1], -.02); d = self.at(f, np.array([[x, y, z] for y in ys])); hit = np.nonzero(d < 0)[0]
        return float(ys[hit[0]]) if len(hit) else self.low[1]

    def ground(self, step=.2, top=1.5, among=None):
        """Il pavimento per chi ci cammina: una griglia di quote."""
        f = self.solid(among); xs, zs = np.arange(self.low[0] + .5, self.high[0] - .5, step), np.arange(self.low[2] + .5, self.high[2] - .5, step); ys = np.arange(top, self.low[1] + .1, -.03); h = np.full((len(zs), len(xs)), np.nan); X, Z = np.meshgrid(xs, zs)
        for y in ys: d = self.at(f, np.stack([X.ravel(), np.full(X.size, y), Z.ravel()], 1)).reshape(X.shape); h[np.isnan(h) & (d < 0)] = y
        h = np.nan_to_num(h, nan=float(self.low[1])); return dict(at=[float(xs[0]), float(zs[0])], step=step, wide=len(xs), rows=[round(float(v), 3) for v in h.ravel()])

    # --- Triangoli sciolti: (a, b, c), colore, luce propria, visti da tutt'e due le parti se both
    def tri(self, group, a, b, c, color, glow=0., both=False):
        L = self.loose.setdefault(group, []); L.append((a, b, c, color, glow))
        if both: L.append((a, c, b, color, glow))
    def prism(self, group, base, tip, r, color, glow=0., sides=6, point=.35, dark=.7, top=None):
        """Un cristallo: colonna a spigoli con la punta."""
        base, tip = V(*base), V(*tip); w = unit(tip - base); x = unit(np.cross(w, V(0, 0, 1) if abs(w[2]) < .9 else V(1, 0, 0))); y = np.cross(w, x); neck = base + (tip - base) * (1 - point); turn = self.rng.uniform(0, 6)
        ring = [(x * np.cos(turn + np.pi * 2 * i / sides) + y * np.sin(turn + np.pi * 2 * i / sides)) * r * self.rng.uniform(.85, 1.1) for i in range(sides)]
        for i in range(sides):
            u, v = ring[i], ring[(i + 1) % sides]; c = color * (dark + (1 - dark) * (i % 3) / 2.); t = c if top is None else top * (dark + (1 - dark) * (i % 3) / 2.)
            for q in ((base + u * .8, base + v * .8, neck + v), (base + u * .8, neck + v, neck + u)): self.tri(group, *q, c, glow)
            self.tri(group, neck + u, neck + v, tip, np.minimum(t * 1.25, 1), glow)
    def blade(self, group, at, to, width, color, bend=0., both=True, glow=0., tip=None):
        """Un filo d'erba o una paglia: due triangoli con la piega."""
        at, to = V(*at), V(*to); side = unit(np.cross(to - at, V(0, .2, 1))) * width; mid = (at + to) * .5 + V(0, bend, 0); c2 = color * 1.15 if tip is None else tip
        self.tri(group, at - side, at + side, mid + side * .7, color, glow, both); self.tri(group, at - side, mid + side * .7, mid - side * .7, color, glow, both); self.tri(group, mid - side * .7, mid + side * .7, to, c2, glow, both)
    def leaf(self, group, at, way, long, wide, color, droop=.3, up=(0, 1, 0), glow=0.):
        """Una foglia larga con la nervatura in mezzo."""
        way = unit(way); side = unit(np.cross(way, V(*up))); n = np.cross(side, way); P = [V(*at) + way * long * t - V(0, 1, 0) * droop * long * t * t for t in (0, .3, .7, 1.)]; w = (0.05, 1., .7, 0.)
        for i in range(3):
            for s, tone in ((1, 1.), (-1, .78)):
                a, b = P[i], P[i + 1]; c, d = b + side * s * wide * w[i + 1] + n * wide * .25 * (w[i + 1] > 0), a + side * s * wide * w[i] + n * wide * .25 * (w[i] > .1)
                self.tri(group, a, b, c, color * tone, glow, True); self.tri(group, a, c, d, color * tone, glow, True)
    def fern(self, group, at, way, long, color, pairs=8, wide=.4, droop=.5, lift=.6):
        """Una fronda: tante foglioline lungo un arco."""
        way = unit(way); side = unit(np.cross(way, V(0, 1, 0))); arc = lambda t: V(*at) + way * long * t + V(0, 1, 0) * (lift * long * t - droop * long * t * t * 1.6)
        for i in range(pairs):
            t, u = (i + .4) / pairs, (i + 1.3) / pairs; a, b = arc(t), arc(min(u, 1)); w = wide * long * np.sin(np.pi * (.12 + .86 * t)) ** .8; ahead = unit(b - a)
            for s in (1, -1): self.tri(group, a, b, a + side * s * w + ahead * w * .5 - V(0, w * .3, 0), color * (1. if s > 0 else .74) * (.8 + .4 * t), 0., True)
    def slab(self, group, c, half, turn, color, glow=0.):
        P = [V(*c) + turn @ (V(*half) * V(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)) for i in range(8)]
        for f, tone in (((6, 7, 5, 4), 1.), ((3, 2, 0, 1), .7), ((7, 3, 1, 5), .85), ((2, 6, 4, 0), .85), ((2, 3, 7, 6), 1.1), ((4, 5, 1, 0), .6)):
            a, b, c2, d = (P[i] for i in f); self.tri(group, a, c2, b, color * tone, glow); self.tri(group, a, d, c2, color * tone, glow)
    def lump(self, group, c, r, color, squash=.8, glow=0., seed=0, detail=1):
        """Un sasso, un bulbo, una bacca: una palla sfaccettata."""
        g = np.random.default_rng(seed); t = (1 + 5 ** .5) / 2; P = [unit(p) for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
        F = ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1))
        w = g.uniform(.82, 1.12, 12); r3 = np.broadcast_to(np.array(r, float), 3) * V(1, squash, 1); Q = [V(*c) + p * k * r3 for p, k in zip(P, w)]
        for f in F: n = P[f[0]] + P[f[1]] + P[f[2]]; self.tri(group, *(Q[i] for i in f), color * (.82 + .1 * n[1] / 2 + g.uniform(-.05, .05)), glow)

    # --- In triangoli
    def skin(self, group, faces, paint, ao=(.9, .55)):
        """La pelle di una materia, ridotta a tanti triangoli: paint(centri, normali, rng) dà colore e luce propria."""
        f = self.field[group].copy()
        v, t, _, _ = marching_cubes(f, 0., spacing=(self.step,) * 3); v = v + self.low
        if len(t) > faces: v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=faces, agg=4)
        T = v[t]; n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); area = np.linalg.norm(n, axis=1); keep = area > 1e-7; T, n = T[keep], n[keep] / area[keep, None]
        c = T.mean(1); out = self.at(f, c + n * self.step) < self.at(f, c - n * self.step)
        T[out] = T[out][:, ::-1]; n[out] *= -1
        color, glow = paint(c, n, self.rng); return self._closed(T, n, color, glow, ao)
    def pieces(self, group, ao=(.5, .5)):
        L = self.loose[group]; T = np.array([[a, b, c] for a, b, c, _, _ in L], float); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        return self._closed(T, n, np.array([x[3] for x in L], float), np.array([x[4] for x in L], float), ao)
    def _closed(self, T, n, color, glow, ao):
        """L'ombra dove è stretto: si guarda quanto spazio c'è davanti a ogni punta."""
        solid = self._solid = getattr(self, "_solid", None) if getattr(self, "_solid", None) is not None else self.solid(); P = T.reshape(-1, 3); N = np.repeat(n, 3, 0); s = np.zeros(len(P))
        for h, w in ((.15, .34), (.35, .28), (.7, .22), (1.3, .16)): s += w * np.clip(self.at(solid, P + N * h) / h, 0, 1)
        shade = np.clip(1 - ao[0] * (1 - s), 1 - ao[1] - .25, 1.); return T, n, np.clip(color, 0, 1), glow, shade.reshape(-1, 3)


def save(path, parts):
    """Un .glb coi colori sulle punte (rgb = colore, alfa = luce propria) e un pezzo per materiale."""
    blob = b""; views, acc, prims, mats = [], [], [], []
    def put(a, kind, comp, size, norm=False, edge=False):
        nonlocal blob; views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": 34962}); d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": kind}
        if norm: d["normalized"] = True
        if edge: d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(d); blob += a.tobytes(); blob += b"\0" * (-len(blob) % 4); return len(acc) - 1
    for name, (T, n, c, g, s) in parts.items():
        P = T.reshape(-1, 3).astype(np.float32); N = np.repeat(n, 3, 0).astype(np.float32); C = np.concatenate([linear(np.repeat(c, 3, 0)) * s.reshape(-1, 1), np.repeat(np.broadcast_to(g, len(T)), 3)[:, None]], 1)
        prims.append({"attributes": {"POSITION": put(P, "VEC3", 5126, 3, edge=True), "NORMAL": put(N, "VEC3", 5126, 3), "COLOR_0": put((np.clip(C, 0, 1) * 65535).astype(np.uint16), "VEC4", 5123, 4, True)}, "material": len(mats)}); mats.append({"name": name})
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "habitat"}], "meshes": [{"primitives": prims}], "materials": mats, "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    j = json.dumps(doc).encode(); j += b" " * (-len(j) % 4)
    with open(path, "wb") as o: o.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x4E4942) + blob)
    return sum(len(p[0]) for p in parts.values())
