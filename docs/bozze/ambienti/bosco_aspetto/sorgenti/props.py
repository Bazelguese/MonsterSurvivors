# Le cose a terra delle bozze: tronco caduto, ceppo, sassi, funghi, radici, cespuglio di rami.
import sys; sys.path.insert(0, "/home/user/MonsterSurvivors/tools")
from pathlib import Path
import numpy as np, wilds_models as w
w.OUT = Path("."); CAP, CUT = 0.25, 0.75
def shroom(s, at, h, r, seed=0):
    at = np.array(at, float); n = 6; a = np.arange(n) * 2 * np.pi / n + seed
    w.pipe(s, [at, at + [0.03, h, 0]], [r * 0.26, r * 0.2], 5, CUT)
    ring = lambda q, y: at + np.column_stack([np.cos(a) * q, np.full(n, h + y), np.sin(a) * q])
    p = np.vstack([ring(r, -0.02), ring(r * 0.72, r * 0.42), [at + [0, h + r * 0.62, 0]], [at + [0, h + r * 0.08, 0]]])
    f = []
    for i in range(n):
        j = (i + 1) % n; f += [(i, i + n, j), (j, i + n, j + n), (i + n, 2 * n, j + n), (i, j, 2 * n + 1)]
    s.add(p, f, CAP, np.r_[np.full(n, 0.6), np.full(n, 0.85), 1.0, 0.4])
def log():
    s = w.Shape()
    w.pipe(s, [(-3.4, 0.42, 0.1), (-1.6, 0.46, 0), (0.6, 0.42, 0.12), (2.7, 0.34, 0)], [0.62, 0.56, 0.5, 0.42], 8, knots=0.4, seed=3, low=0.8)
    for x, r, side in ((-3.4, 0.62, 1), (2.7, 0.42, -1)):
        a = np.arange(8) * 2 * np.pi / 8
        s.add(np.vstack([np.column_stack([np.full(8, x + side * 0.02), 0.4 + np.sin(a) * r * 0.92, np.cos(a) * r * 0.92]), [[x + side * 0.4, 0.36, 0.1]]]), [(i, (i + 1) % 8, 8) for i in range(8)], CUT, np.r_[np.full(8, 1.0), 0.35])
    w.pipe(s, [(0.2, 0.7, 0), (0.5, 1.4, 0.3), (0.4, 1.9, 0.5)], [0.2, 0.13, 0.03], 5)
    w.pipe(s, [(1.6, 0.4, 0.2), (2.1, 0.7, 1.0), (2.2, 0.5, 1.8)], [0.17, 0.11, 0.03], 5)
    for x, z, h, r in ((-2.2, 0.35, 0.95, 0.2), (-1.9, 0.5, 0.8, 0.14), (-0.6, -0.38, 0.85, 0.17)): shroom(s, (x, 0.0, z * 1.3), h * 0.4 + 0.1, r)
    return s
def stump():
    s = w.Shape(); w.pipe(s, [(0, -0.3, 0), (0, 0.4, 0), (0.05, 1.0, 0)], [0.95, 0.68, 0.6], 8, knots=0.4, seed=5); w.roots(s, 5, 0.6, 1.7, 9)
    a = np.arange(8) * 2 * np.pi / 8 + 0.5; r = np.random.default_rng(3)
    s.add(np.vstack([np.column_stack([np.cos(a) * 0.56 + 0.05, 0.95 + r.uniform(0, 0.3, 8), np.sin(a) * 0.56]), [[0.05, 0.86, 0]]]), [(i, 8, (i + 1) % 8) for i in range(8)], CUT, np.r_[np.full(8, 1.0), 0.4])
    for k in range(4): shroom(s, (0.75 * np.cos(k * 0.7 + 1), 0, 0.75 * np.sin(k * 0.7 + 1)), 0.3 + 0.1 * (k % 2), 0.17)
    return s
def stones():
    s = w.Shape()
    for k, (x, z, q) in enumerate(((0, 0, 1.2), (1.5, 0.5, 0.75), (-1.0, 1.0, 0.6), (0.9, -1.1, 0.45), (2.3, -0.3, 0.3), (-1.5, -0.6, 0.35))):
        w.clump(s, (x, q * 0.22, z), (q, q * 0.72, q * 0.9), 500 + k * 7, 1, 0, 0, w.ROCK, 0.5)
    return s
def shrooms():
    s = w.Shape(); r = np.random.default_rng(4)
    for k in range(9):
        a = k * 2.4; q = np.sqrt(k) * 0.32; h = r.uniform(0.25, 0.85) * (1.1 - q * 0.5)
        shroom(s, (np.cos(a) * q, -0.05, np.sin(a) * q), h, h * 0.42 + 0.06, k)
    return s
def bramble():
    """Il cespuglio nuovo: rami ad arco, foglie a lame, si vede attraverso."""
    s = w.Shape(); r = np.random.default_rng(8)
    for k in range(15):
        a = k * 2.4; d = np.array([np.cos(a), 0, np.sin(a)]); l = r.uniform(1.3, 2.2); h = r.uniform(0.9, 1.9)
        line = [d * 0.2, d * l * 0.45 + [0, h, 0], d * l * 0.85 + [0, h * 0.8, 0], d * l * 1.15 + [0, h * 0.3, 0]]
        w.pipe(s, line, [0.07, 0.055, 0.04, 0.01], 3)
        for j in range(15):
            t = 0.25 + 0.75 * j / 15; q = t * 3; i = min(int(q), 2); o = np.array(line[i]) * (1 - q + i) + np.array(line[i + 1]) * (q - i)
            e = r.normal(size=3); e[1] = abs(e[1]) * 0.8; e /= np.linalg.norm(e); side = np.cross(e, r.normal(size=3)); side /= np.linalg.norm(side)
            z = r.uniform(0.3, 0.5)
            s.add([o, o + e * z * 0.5 + side * z * 0.3, o + e * z, o + e * z * 0.5 - side * z * 0.3], [(0, 1, 2), (0, 2, 3)], w.LEAF, 0.45 + 0.5 * o[1] / 1.9 + r.uniform(-0.1, 0.1), 0.5)
    return s
for n, f in dict(log=log, stump=stump, stones=stones, shrooms=shrooms, bramble=bramble).items(): f().write(n)
