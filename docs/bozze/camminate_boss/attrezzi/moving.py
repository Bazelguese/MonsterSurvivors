"""Muovere una bozza: si rifa' la forma a ogni fotogramma, con lo stesso numero di punti. Colori e tessuto vengono da una posa sola."""
import sys, json, time, os
import numpy as np
from multiprocessing import Pool
from wrong import *
OUT = "/tmp/claude-0/s/012365472080/scratchpad/w5/out/"
def raw(cls, pose, o):
    d = cls.__new__(cls); d.o = dict(o); d.pose = pose; d.m = Model([("root", None, (0, 0, 0))], cls.DENSITY, cls.ATLAS); d.m.reach = cls.REACH; d.blood = []; d.m.tris = _No(); d.build(); return np.array(d.m.pos, float)
class _No(list):   # i triangoli sono quelli della posa di riferimento
    def append(self, _): pass
def ids_of(m):
    keys = {}; return np.array([keys.setdefault((m.part_of[k],) + tuple(np.round(m.pos[k], 5)), len(keys)) for k in range(len(m.pos))])
def normals(pos, tris, ids):
    p = pos[tris]; f = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); s = np.zeros((ids.max() + 1, 3))
    for j in range(3): np.add.at(s, ids[tris[:, j]], f)
    n = s[ids]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def bake(cls, pose, o, name, dirs=40):
    """La posa di riferimento: colori, dove sta ogni punto nel tessuto, triangoli."""
    cls.POSES = {pose: o}; s = time.time(); d = cls(pose); d.paint(dirs); a = np.where(d.glow, 0, 255)
    Image.fromarray(np.dstack([d.img, a]).astype(np.uint8)).save(OUT + name + ".png"); np.savez(OUT + name + ".npz", uv=d.m.uv, tris=d.m.tris, ids=ids_of(d.m), n=len(d.m.pos)); print(name, len(d.m.pos), "punti", len(d.m.tris), "tri", d.m.used, "%.0fs" % (time.time() - s), flush=True)

# ---------------------------------------------------------------- tempo
def K(t, *v):
    """K(t, t0, v0, t1, v1, ...): va da un valore all'altro senza scatti. I valori possono essere vettori."""
    out = np.asarray(v[1], float)
    for i in range(2, len(v), 2):
        if t >= v[i - 2]: a, b = np.asarray(v[i - 1], float), np.asarray(v[i + 1], float); x = np.clip((t - v[i - 2]) / max(v[i] - v[i - 2], 1e-4), 0, 1); out = a + (b - a) * x * x * (3 - 2 * x)
    return out if out.ndim else float(out)
def wob(t, *f): return sum(np.sin(t * w + p) for w, p in f) / len(f)
class Steps:
    """Passi: ognuno comincia a t e dura d. I piedi a terra non scivolano: la strada la fanno i passi, non l'orologio."""
    def __init__(self, stride, steps, duty=.62, start=0.): self.S, self.steps, self.duty, self.start = stride, steps, duty, start
    def count(self, t):
        n = 0.
        for a, d in self.steps: x = np.clip((t - a) / d, 0, 1); n += x * x * (3 - 2 * x) * .55 + x * .45
        return n
    def way(self, t): return self.start + self.count(t) * self.S / 2
    def foot(self, t, k, lift=.18, off=None):
        """Dove sta il piede k rispetto al corpo: (avanti, alzata, a mezz'aria 0-1)."""
        p = (.06 + self.count(t) / 2 + (k * .5 if off is None else off)) % 1; D = self.duty
        if p < D: return self.S * (D / 2 - p), 0., 0.
        x = (p - D) / (1 - D); e = x * x * (3 - 2 * x); return self.S * D * (e - .5), lift * np.sin(np.pi * x) ** .8, np.sin(np.pi * x)
    def beat(self, t):   # 0 a piedi fermi, 1 a meta' passo; e da che parte e' il peso
        c = self.count(t); return np.sin(np.pi * (c % 1)), np.cos(np.pi * c)
def ik(a, b, l1, l2, pole):
    a, b, pole = V(*a), V(*b), V(*pole); d = b - a; D = np.clip(np.linalg.norm(d), abs(l1 - l2) + .02, l1 + l2 - .02); u = unit(d); x = (l1 * l1 - l2 * l2 + D * D) / (2 * D); h = np.sqrt(max(l1 * l1 - x * x, 0)); return a + u * x + unit(pole - u * (pole @ u)) * h
FPS = 24
def one(job):
    film, i = job; F = film(); t = i / FPS; q = F.at(t); pose, o = q["pose"], q["o"]; z = np.load(OUT + "%s_%s.npz" % (F.name, pose)); p = raw(F.cls, pose, o)
    if len(p) != int(z["n"]): raise SystemExit("%s %d: %d punti invece di %d" % (F.name, i, len(p), int(z["n"])))
    p = p @ rot(0, q.get("turn", 0), 0).T + V(*q["go"]); n = normals(p, z["tris"], z["ids"]); np.concatenate([p, n]).astype("<f4").tofile(OUT + "%s_%05d.bin" % (F.name, i)); c = F.cam(t); return i, dict(m="%s_%s" % (F.name, pose), n=len(p), **c)
def shotline(t, v):
    """Tappe della camera; due allo stesso istante = stacco."""
    a = b = v[0]
    for i in range(len(v)):
        if t >= v[i][0]: a, b = v[i], v[min(i + 1, len(v) - 1)]
    x = np.clip((t - a[0]) / max(b[0] - a[0], 1e-4), 0, 1) if b[0] > a[0] else 0; x = x * x * (3 - 2 * x); return [float(p + (q - p) * x) for p, q in zip(a[1:], b[1:])]
def make(film, argv):
    F = film(); os.makedirs(OUT, exist_ok=True)
    if argv and argv[0] == "bake":
        for pose, o in F.ref.items():
            if len(argv) < 2 or argv[1] == pose: bake(F.cls, pose, o, "%s_%s" % (F.name, pose), 14 if "q" in argv else 40)
        return
    for pose in F.ref:
        z = np.load(OUT + "%s_%s.npz" % (F.name, pose)); z["uv"].astype("<f4").tofile(OUT + "%s_%s.uv" % (F.name, pose)); z["tris"].reshape(-1).astype("<i4").tofile(OUT + "%s_%s.tri" % (F.name, pose))
    n = int(F.LONG * FPS); want = range(n) if not argv else [int(round(float(x) * FPS)) for x in argv]; s = time.time()
    with Pool(4) as p: got = dict(p.imap_unordered(one, [(film, i) for i in want], 4))
    old = json.load(open(OUT + F.name + ".json")) if argv and os.path.exists(OUT + F.name + ".json") and os.environ.get("AGGIUNGI") else {}; got = {**{int(k): v for k, v in old.items()}, **got}
    json.dump({str(k): got[k] for k in sorted(got)}, open(OUT + F.name + ".json", "w")); print(F.name, len(got), "fotogrammi %.0fs" % (time.time() - s))
