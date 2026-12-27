"""Il modo di scolpire: una pelle sola e continua, senza pezzi infilati uno nell'altro.

Un corpo è un elenco di forme morbide che si fondono (o si scavano) dentro una "materia" (pelle, denti,
occhi...). Da lì:  mesh() la superficie fine  ->  light() pochi triangoli  ->  unwrap() il foglio  ->
bake() per ogni pixel del foglio rilievo, ombre nelle pieghe e curvatura, presi dalla superficie fine.
Y in alto, davanti +Z.
"""
import numpy as np
from numba import njit, prange

BALL, CONE, BOX, PLANE, SHELL, NOISE, WAVES, VEINS, PLEAT = range(9)
W = 32


def V(*a): return np.array(a, float)
def unit(v): return np.asarray(v, float) / max(np.linalg.norm(v), 1e-9)


def rot(x=0., y=0., z=0.):
    x, y, z = np.radians((x, y, z)); c, s = np.cos, np.sin
    return np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]) @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])


def curve(keys, count):
    k = [np.atleast_1d(np.array(x, float)) for x in keys]; k = [2 * k[0] - k[1]] + k + [2 * k[-1] - k[-2]]; out = []
    for s in np.linspace(0, len(k) - 3 - 1e-6, count):
        i = int(s); f = s - i; a, b, c, d = k[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


class Clay:
    """L'elenco delle forme. at/turn spostano tutto quello che si aggiunge dopo (un pezzo che si apre, una testa piegata)."""
    def __init__(self, groups): self.groups = list(groups); self.ops = []; self.turn = np.eye(3); self.at = V(0, 0, 0); self.size = 1.; self.blend = {}
    def place(self, at=(0, 0, 0), turn=None, size=1.): self.at = np.array(at, float); self.turn = np.eye(3) if turn is None else turn; self.size = size
    def P(self, p): return self.at + self.turn @ (np.array(p, float) * self.size)
    def rest(self, group, pts, lift=0.):
        """Appoggia dei punti sulla superficie che c'è già (stoffa sul corpo, lacci sulla testa)."""
        ops, bl = self.done(); i = self.groups.index(group); G = len(self.groups); p = np.array(pts, float); e = .004; k = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1.]]); d = lambda q: many(q, ops, bl, 0, G)[1][:, i]
        for _ in range(14): g = sum(a * d(p + e * a)[:, None] for a in k); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); p = p - g * (d(p) - lift)[:, None] * .8
        return p
    def _op(self, kind, group, cut, k, *rest, link=0, fine=0):
        o = np.zeros(W); o[:6] = kind, self.groups.index(group), cut, k * self.size, link, fine; r = np.concatenate([np.ravel(x) for x in rest]); o[6:6 + len(r)] = r; self.ops.append(o)
    def ball(self, group, c, r, turn=None, k=.03, cut=0, both=False):
        for s in ((1, -1) if both else (1,)):
            M = np.eye(3) if turn is None else turn
            if s < 0: F = np.diag([-1., 1, 1]); M = F @ M @ F
            self._op(BALL, group, cut, k, self.P(V(c[0] * s, c[1], c[2])), (self.turn @ M).T, V(*(r if np.ndim(r) else (r, r, r))) * self.size)
    def tube(self, group, pts, radii, k=.03, cut=0, both=False, flat=None, count=None):
        """Un cordone morbido; flat = (direzione, quanto è schiacciato lì)."""
        n = count or 6 * (len(pts) - 1) + 1; q = curve(pts, n); r = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii) if len(radii) != len(pts) else curve([[x] for x in radii], n)[:, 0]
        for s in ((1, -1) if both else (1,)):
            f = V(s, 1, 1); ax, am = (V(1, 0, 0), 1.) if flat is None else (self.turn @ (unit(flat[0]) * f), flat[1])
            for i in range(n - 1): self._op(CONE, group, cut, k, self.P(q[i] * f), self.P(q[i + 1] * f), max(r[i], 1e-3) * self.size, max(r[i + 1], 1e-3) * self.size, ax, am, link=1 if i < n - 2 else 2)
    def box(self, group, c, half, turn=None, round_=.01, taper=0., k=.005, cut=0):
        """Un blocchetto smussato che si stringe verso +Y (un dente)."""
        M = np.eye(3) if turn is None else turn; self._op(BOX, group, cut, k, self.P(c), (self.turn @ M).T, V(*half) * self.size, round_ * self.size, taper)
    def plane(self, group, p, n, k=.02): n = self.turn @ unit(n); self._op(PLANE, group, 1, k, self.P(p), n)          # toglie quello che sta dalla parte di n
    def pleat(self, group, axis, count, amp, y0, y1, phase=0., along=False):
        """Le canne di una stoffa che cade: niente a y0, tutte a y1. count pieghe attorno all'asse, o per unità lungo z (along)."""
        self._op(PLEAT, group, 0, 0, self.P(axis), count, amp * self.size, y0, y1, phase, 1. if along else 0.)
    def shell(self, group, thick): self._op(SHELL, group, 0, 0, thick * self.size)                                   # solo la buccia
    def noise(self, group, amp, freq, c=(0, 0, 0), reach=99., soft=.5, fine=0, seed=0.): self._op(NOISE, group, 0, 0, amp * self.size, V(*(freq if np.ndim(freq) else (freq,) * 3)) / self.size, self.P(c), reach * self.size, soft, seed, self.turn.T, fine=fine)
    def waves(self, group, amp, direction, length, c, reach, warp=.3, soft=.5, fine=0): self._op(WAVES, group, 0, 0, amp * self.size, self.turn @ unit(direction), 2 * np.pi / (length * self.size), self.P(c), reach * self.size, soft, warp, fine=fine)
    def veins(self, group, amp, freq, c=(0, 0, 0), reach=99., soft=.5, sharp=12., fine=1, seed=0.): self._op(VEINS, group, 0, 0, amp * self.size, V(*(freq if np.ndim(freq) else (freq,) * 3)) / self.size, self.P(c), reach * self.size, soft, seed, self.turn.T, sharp, fine=fine)
    def done(self):
        """Prima di ogni forma, la palla che la contiene: chi è lontano la salta senza fare conti."""
        O = np.array(self.ops); i = 0
        while i < len(O):
            j = i
            if O[i, 0] == CONE:
                while O[j, 4] == 1: j += 1
                P = np.r_[O[i:j + 1, 6:9], O[i:j + 1, 9:12]]; r = O[i:j + 1, 12:14].max() * max(1., 1.)
            elif O[i, 0] == BALL: P = O[i:i + 1, 6:9]; r = O[i, 18:21].max()
            elif O[i, 0] == BOX: P = O[i:i + 1, 6:9]; r = np.linalg.norm(O[i, 18:21])
            else: O[i, 27] = -1; i += 1; continue
            c = (P.min(0) + P.max(0)) / 2; O[i, 27] = np.linalg.norm(P - c, axis=1).max() + r; O[i, 28:31] = c; O[i, 31] = j - i + 1; i = j + 1
        return O, np.array([self.blend.get(g, .004) for g in self.groups])


@njit(cache=True, inline="always")
def _hash(x, y, z):
    h = (x * 374761393 + y * 668265263 + z * 1274126177) & 0xffffffff; h = ((h ^ (h >> 13)) * 1103515245) & 0xffffffff; return ((h ^ (h >> 16)) & 0xffffff) / 16777215.


@njit(cache=True)
def value(x, y, z):
    i, j, k = int(np.floor(x)), int(np.floor(y)), int(np.floor(z)); u, v, w = x - i, y - j, z - k; u, v, w = u * u * (3 - 2 * u), v * v * (3 - 2 * v), w * w * (3 - 2 * w); t = 0.
    for a in range(2):
        for b in range(2):
            for c in range(2): t += _hash(i + a, j + b, k + c) * (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w)
    return t


@njit(cache=True)
def fbm(x, y, z): return .55 * value(x, y, z) + .29 * value(2.03 * x + 7, 2.03 * y, 2.03 * z) + .16 * value(4.1 * x, 4.1 * y + 3, 4.1 * z) - .5


@njit(cache=True, inline="always")
def smin(a, b, k):
    if k <= 1e-6: return min(a, b)
    h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25


@njit(cache=True)
def field(px, py, pz, ops, blend, fine, g):
    """La distanza dalla superficie; in g quella da ogni materia."""
    for i in range(len(g)): g[i] = 9.
    link = 9.; n = -1; N = ops.shape[0]
    while n < N - 1:
        n += 1; o = ops[n]; kind = int(o[0])
        if o[31] > 0.:
            far = np.sqrt((px - o[28]) ** 2 + (py - o[29]) ** 2 + (pz - o[30]) ** 2) - o[27]; now = g[int(o[1])]
            if far > (-now if o[2] == 1. else now) + o[3]: n += int(o[31]) - 1; continue
        if o[5] > fine: continue
        gi = int(o[1]); d = 9.; x, y, z = px, py, pz
        if kind == 0 or kind == 2:
            x -= o[6]; y -= o[7]; z -= o[8]; a = o[9] * x + o[10] * y + o[11] * z; b = o[12] * x + o[13] * y + o[14] * z; c = o[15] * x + o[16] * y + o[17] * z
            if kind == 0:
                rx, ry, rz = o[18], o[19], o[20]; k0 = np.sqrt((a / rx) ** 2 + (b / ry) ** 2 + (c / rz) ** 2); k1 = np.sqrt((a / rx / rx) ** 2 + (b / ry / ry) ** 2 + (c / rz / rz) ** 2); d = k0 * (k0 - 1) / k1 if k1 > 1e-9 else -min(rx, ry, rz)
            else:
                s = 1. - o[22] * (.5 + .5 * min(max(b / o[19], -1.), 1.)); r = o[21]; qx, qy, qz = abs(a) - o[18] * s + r, abs(b) - o[19] + r, abs(c) - o[20] * s + r
                d = np.sqrt(max(qx, 0.) ** 2 + max(qy, 0.) ** 2 + max(qz, 0.) ** 2) + min(max(qx, qy, qz), 0.) - r
        elif kind == 1:
            m = o[17] - 1.; ax, ay, az = o[14], o[15], o[16]; e = (x - o[6]) * ax + (y - o[7]) * ay + (z - o[8]) * az; ux, uy, uz = x - o[6] + m * e * ax, y - o[7] + m * e * ay, z - o[8] + m * e * az
            bx, by, bz = o[9] - o[6], o[10] - o[7], o[11] - o[8]; e = bx * ax + by * ay + bz * az; bx += m * e * ax; by += m * e * ay; bz += m * e * az
            t = min(max((ux * bx + uy * by + uz * bz) / max(bx * bx + by * by + bz * bz, 1e-12), 0.), 1.); ux -= t * bx; uy -= t * by; uz -= t * bz; L = np.sqrt(ux * ux + uy * uy + uz * uz); r = o[12] + (o[13] - o[12]) * t
            if L > 1e-9 and m != 0.: e = (ux * ax + uy * ay + uz * az) / L; d = (L - r) / np.sqrt(1. + (o[17] * o[17] - 1.) * e * e)
            else: d = L - r
            link = min(link, d)
            if o[4] == 1.: continue
            d = link; link = 9.
        elif kind == 3: d = -((x - o[6]) * o[9] + (y - o[7]) * o[10] + (z - o[8]) * o[11])
        elif kind == 4: g[gi] = abs(g[gi]) - o[6]; continue
        elif kind == 8:
            if g[gi] > .15: continue
            q = min(max((y - o[11]) / (o[12] - o[11]), 0.), 1.); q = q * q * (3 - 2 * q); e = 6.2832 * o[9] * z if o[14] == 1. else o[9] * np.arctan2(x - o[6], z - o[8])
            e += o[13] + 1.1 * np.sin(e * .37 + 2. * o[13]) + .5 * (y - o[11]); g[gi] -= o[10] * q * np.sin(e) * (.75 + .25 * np.sin(e * .61)); continue
        else:
            if g[gi] > .15: continue
            if kind == 6: cx, cy, cz, reach, soft = o[11], o[12], o[13], o[14], o[15]
            else: cx, cy, cz, reach, soft = o[10], o[11], o[12], o[13], o[14]
            q = np.sqrt((x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2) / reach
            if q >= 1.: continue
            q = min((1. - q) / soft, 1.); q = q * q * (3 - 2 * q)
            if kind == 6: e = o[7] * x + o[8] * y + o[9] * z; v = np.sin(o[10] * e + o[16] * 9. * fbm(3.1 * x, 3.1 * y, 3.1 * z) + 1.6 * np.sin(o[10] * e * .31)); g[gi] += o[6] * q * (.55 * v + .45 * v * abs(v)) * min(max(.75 + 2.4 * fbm(4.3 * x + 5, 4.3 * y, 4.3 * z), .05), 1.3); continue
            s = o[15]; a = (o[16] * x + o[17] * y + o[18] * z) * o[7]; b = (o[19] * x + o[20] * y + o[21] * z) * o[8]; c = (o[22] * x + o[23] * y + o[24] * z) * o[9]
            if kind == 5: g[gi] += o[6] * q * 2. * fbm(a + s, b + s * 1.7, c - s)
            else: e = abs(fbm(a + s, b + s, c - s)); g[gi] -= o[6] * q * np.exp(-e * o[25])
            continue
        if o[2] == 1.: g[gi] = -smin(-g[gi], d, o[3])
        else: g[gi] = smin(g[gi], d, o[3])
    d = g[0]
    for i in range(1, len(g)): d = smin(d, g[i], blend[i])
    return d


@njit(parallel=True, cache=True)
def _cells(p, order, start, center, ops, blend, fine, G, half, out, mat):
    """Punti raccolti a cubetti: ogni cubetto guarda solo le forme che lo toccano o quasi."""
    for c in prange(len(start) - 1):
        keep = np.zeros(ops.shape[0], np.bool_); ends = np.zeros(ops.shape[0], np.bool_); n = 0
        while n < ops.shape[0]:
            o = ops[n]; L = int(o[31]) if o[31] > 0. else 1
            if o[31] > 0.: near = np.sqrt((o[28] - center[c, 0]) ** 2 + (o[29] - center[c, 1]) ** 2 + (o[30] - center[c, 2]) ** 2) - o[27] < half + o[3]
            else: near = True
            if near and o[0] == 1.:      # di un cordone, solo i tratti vicini
                last = -1
                for m in range(n, n + L):
                    q = ops[m]; hx, hy, hz = (q[6] + q[9]) / 2 - center[c, 0], (q[7] + q[10]) / 2 - center[c, 1], (q[8] + q[11]) / 2 - center[c, 2]; R = np.sqrt((q[6] - q[9]) ** 2 + (q[7] - q[10]) ** 2 + (q[8] - q[11]) ** 2) / 2 + max(q[12], q[13])
                    if np.sqrt(hx * hx + hy * hy + hz * hz) - R < half + o[3]: keep[m] = True; last = m
                if last >= 0: ends[last] = True
            elif near: keep[n:n + L] = True; ends[n + L - 1] = True
            n += L
        mine = ops[keep]; e = ends[keep]
        for j in range(len(mine)):
            if mine[j, 0] == 1.: mine[j, 4] = 2. if e[j] else 1.
            if mine[j, 0] == 1.: mine[j, 31] = 0.
        for j in range(start[c], start[c + 1]): i = order[j]; g = np.empty(G); out[i] = field(p[i, 0], p[i, 1], p[i, 2], mine, blend, fine, g); mat[i] = g


def many(p, ops, blend, fine, G, cell=.05, margin=.13):
    """Distanza e materie di tanti punti. Oltre margin dalla superficie il numero non conta: dice solo "lontano"."""
    p = np.asarray(p, float); k = np.floor(p / cell).astype(np.int64) + 4096; key = (k[:, 0] << 28) | (k[:, 1] << 14) | k[:, 2]; order = np.argsort(key, kind="stable"); u, start = np.unique(key[order], return_index=True); start = np.r_[start, len(p)]; ctr = (k[order[start[:-1]]] - 4096 + .5) * cell; out = np.empty(len(p)); mat = np.empty((len(p), G)); _cells(p, order, start, ctr, ops, blend, float(fine), G, cell * .87 + margin, out, mat); return out, mat


def grads(p, ops, blend, fine, G, e=.002):
    k = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1.]]); g = sum(q * many(p + q * e, ops, blend, fine, G)[0][:, None] for q in k); return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9)


def mesh(clay, lo, hi, step):
    """La superficie fine: guarda a passi larghi dove passa, poi fitto solo lì."""
    from skimage.measure import marching_cubes
    ops, bl = clay.done(); G = len(clay.groups); lo, hi = np.array(lo, float), np.array(hi, float); B = 8; n = np.ceil((hi - lo) / step / B).astype(int); big = step * B
    c = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1).reshape(-1, 3); d, _ = many(lo + (c + .5) * big, ops, bl, 0, G, 1., 9.); keep = c[np.abs(d) < big * 1.25]
    vol = np.full(n * B + 1, 1., np.float32); cd = np.sign(d).reshape(n); vol[:-1, :-1, :-1] = np.repeat(np.repeat(np.repeat(cd, B, 0), B, 1), B, 2)
    off = np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), -1).reshape(-1, 3); idx = (keep[:, None] * B + off[None]).reshape(-1, 3); vol[tuple(idx.T)] = many(lo + idx * step, ops, bl, 0, G)[0]
    v, f, _, _ = marching_cubes(vol, 0., spacing=(step,) * 3, gradient_direction="ascent"); return v + lo, f[:, ::-1] if _outward(v, f) < 0 else f


def _outward(v, f): a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; return np.einsum("ij,ij->i", a, np.cross(b, c)).sum()


def islands(v, f):
    """Tiene solo i pezzi grandi: via i granelli."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(v); _, lab = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(n, n)), directed=False); return lab


def light(v, f, target):
    import fast_simplification as fs
    v, f = fs.simplify(v.astype(np.float32), f.astype(np.int64), target_count=target, agg=4); return np.asarray(v, float), np.asarray(f)


def unwrap(v, f, size, normals, pad=3):
    import xatlas
    a = xatlas.Atlas(); a.add_mesh(v.astype(np.float32), f.astype(np.uint32), normals.astype(np.float32)); co = xatlas.ChartOptions(); co.max_cost = 4.; co.normal_deviation_weight = 1.2; po = xatlas.PackOptions(); po.resolution = size; po.padding = pad; po.bilinear = False; a.generate(co, po); m, f2, uv = a[0]; return m.astype(int), f2.astype(int), np.asarray(uv, float), a


@njit(cache=True)
def _raster(uv, f, w, h):
    tri = -np.ones((h, w), np.int32); bar = np.zeros((h, w, 3))
    for t in range(len(f)):
        a, b, c = uv[f[t, 0]], uv[f[t, 1]], uv[f[t, 2]]; D = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(D) < 1e-12: continue
        for y in range(max(int(min(a[1], b[1], c[1]) - 1), 0), min(int(max(a[1], b[1], c[1]) + 2), h)):
            for x in range(max(int(min(a[0], b[0], c[0]) - 1), 0), min(int(max(a[0], b[0], c[0]) + 2), w)):
                X, Y = x + .5, y + .5; u = ((b[0] - X) * (c[1] - Y) - (c[0] - X) * (b[1] - Y)) / D; v = ((c[0] - X) * (a[1] - Y) - (a[0] - X) * (c[1] - Y)) / D; q = 1 - u - v
                if min(u, v, q) > -.35 / max(1., 1.) * .02 or (min(u, v, q) > -.25 and tri[y, x] < 0): tri[y, x] = t; bar[y, x, 0] = u; bar[y, x, 1] = v; bar[y, x, 2] = q
    return tri, bar


def bake(clay, v, n, f, uv, w, h, reach=.05):
    ops, bl = clay.done(); G = len(clay.groups); tri, bar = _raster(uv * [w, h], f, w, h); r, c = np.nonzero(tri >= 0); t = f[tri[r, c]]; b = np.clip(bar[r, c], 0, 1); b /= b.sum(1, keepdims=True)
    p = np.einsum("ij,ijk->ik", b, v[t]); sn = np.einsum("ij,ijk->ik", b, n[t]); sn = np.nan_to_num(sn / np.maximum(np.linalg.norm(sn, axis=1, keepdims=True), 1e-9)); q = p.copy(); hold = grads(q, ops, bl, 0, G)
    for _ in range(3): d, _m = many(q, ops, bl, 1, G); q = q - hold * np.clip(d, -reach, reach)[:, None] * .9
    _, mat = many(q, ops, bl, 1, G); hn = grads(q, ops, bl, 1, G, .0022); ao = np.zeros(len(q)); tot = 0.
    for s, wt in ((.015, 1.), (.035, 1.), (.08, .9), (.16, .8), (.30, .6)): d, _m = many(q + hn * s, ops, bl, 0, G, .08, max(s, .06)); ao += wt * np.clip(1 - d / s, 0, 1); tot += wt
    e = .010; cv = sum(many(q + s * e * a, ops, bl, 1, G)[0] for a in np.eye(3) for s in (1, -1)) / e; return dict(r=r, c=c, p0=p, p=q, n=hn, sn=sn, mat=mat.argmin(1), g=mat, ao=1 - ao / tot, cv=cv, tri=tri)


@njit(cache=True)
def _depth(sx, sy, z, f, w, h):
    buf = np.full((h, w), 1e9); tri = -np.ones((h, w), np.int32)
    for t in range(len(f)):
        a, b, c = f[t]; 
        if min(z[a], z[b], z[c]) < .05: continue
        D = (sx[b] - sx[a]) * (sy[c] - sy[a]) - (sx[c] - sx[a]) * (sy[b] - sy[a])
        if abs(D) < 1e-12: continue
        for y in range(max(int(np.ceil(min(sy[a], sy[b], sy[c]) - .5)), 0), min(int(max(sy[a], sy[b], sy[c]) + .5), h - 1) + 1):
            for x in range(max(int(np.ceil(min(sx[a], sx[b], sx[c]) - .5)), 0), min(int(max(sx[a], sx[b], sx[c]) + .5), w - 1) + 1):
                X, Y = x + .5, y + .5; u = ((sx[b] - X) * (sy[c] - Y) - (sx[c] - X) * (sy[b] - Y)) / D; v = ((sx[c] - X) * (sy[a] - Y) - (sx[a] - X) * (sy[c] - Y)) / D; q = 1 - u - v
                if u < -1e-6 or v < -1e-6 or q < -1e-6: continue
                d = 1. / (u / z[a] + v / z[b] + q / z[c])
                if d < buf[y, x]: buf[y, x] = d; tri[y, x] = t
    return buf, tri


def camera(eye, at, w, h, fov):
    eye, at = np.array(eye, float), np.array(at, float); z = unit(at - eye); x = unit(np.cross(z, V(0, 1, 0))); y = np.cross(x, z); k = np.tan(np.radians(fov / 2)); return eye, x, y, z, k


def dressed(clay, form):
    """Quello che serve per le foto veloci, una volta per vertice: verso, ombra nelle pieghe, materia."""
    v, f = form; ops, bl = clay.done(); G = len(clay.groups); n = grads(v, ops, bl, 0, G, .004); ao = sum(np.clip(1 - many(v + n * s, ops, bl, 0, G, .05, max(s, .06))[0] / s, 0, 1) for s in (.03, .08, .2)) / 3; return v, f, n, ao, many(v, ops, bl, 0, G)[1].argmin(1)


def together(clays, forms, eye, at, w, h, fov, colors):
    """Più sculture nella stessa foto: per ogni pixel quella davanti."""
    out = np.tile(V(.13, .10, .20), (h, w, 1)); best = np.full((h, w), 1e9); eye, x, y, z, k = camera(eye, at, w, h, fov)
    for c, (v, f, n, ao, mt) in zip(clays, forms):
        q = v - eye; d = q @ z; sx, sy = (q @ x) / d / k * h / 2 + w / 2, -(q @ y) / d / k * h / 2 + h / 2; buf, tri = _depth(sx, sy, d, f, w, h); hit = (tri >= 0) & (buf < best); r, cc = np.nonzero(hit); t = f[tri[hit]]; X, Y = cc + .5, r + .5; A, B, C = t.T; D = (sx[B] - sx[A]) * (sy[C] - sy[A]) - (sx[C] - sx[A]) * (sy[B] - sy[A]); a = ((sx[B] - X) * (sy[C] - Y) - (sx[C] - X) * (sy[B] - Y)) / D; b = ((sx[C] - X) * (sy[A] - Y) - (sx[A] - X) * (sy[C] - Y)) / D; g = np.stack([a, b, 1 - a - b], 1)
        N = np.einsum("ij,ijk->ik", g, n[t]); N /= np.linalg.norm(N, axis=1, keepdims=True); o = (g * ao[t]).sum(1); rd = q[A] / np.linalg.norm(q[A], axis=1, keepdims=True); L = N @ unit(-.6 * x + .75 * y - .45 * z) * .5 + .5; rim = np.clip(N @ unit(.7 * x + .3 * y + .6 * z), 0, 1) * np.clip(1 + (N * rd).sum(1), 0, 1) ** 2; col = np.array([colors[j] for j in c.groups], float)[mt[t[np.arange(len(t)), g.argmax(1)]]] / 255
        out[hit] = col * ((.12 + 1.05 * L ** 1.5) * (1 - .85 * o))[:, None] + rim[:, None] * V(.4, .33, .75); best[hit] = buf[hit]
    return (np.clip(out, 0, 1) ** .8 * 255).astype(np.uint8)
