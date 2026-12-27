"""La faccia di lui: pelle vera, strappata. Orecchie, attaccatura dei capelli, ciglia, rughe, rossori, grana. Niente sangue:
il bordo è secco. Le misure sono sulla testa intera (x di lato, y in alto, z avanti)."""
import numpy as np

from padrone_paint import BAYER, HOLE, fbs, ramp
from sculpt_core import NOISE, SHELL, VEINS, WAVES, Clay, V, curve, many, unit


def lace(pts, r, n):
    q = curve(pts, n); t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); u = np.cross(t, V(.1, 1, .2)); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(t, u); v = np.concatenate([[q[i] + (u[i] * x + w[i] * y) * r * 1.25 for x, y in ((1, 0), (0, 1), (-1, 0), (0, -1))] for i in range(n)]); f = [(4 * i + j, 4 * i + (j + 1) % 4, 4 * (i + 1) + (j + 1) % 4) for i in range(n - 1) for j in range(4)] + [(4 * i + j, 4 * (i + 1) + (j + 1) % 4, 4 * (i + 1) + j) for i in range(n - 1) for j in range(4)]; return v, np.array(f)


def visage(clay):
    """La faccia di lui su una griglia ordinata e simmetrica: le righe passano dove un volto gira (ciglia, occhi, naso, labbra, mento)."""
    at, R, size = clay.frame; k = [i for i, o in enumerate(clay.ops) if o[0] == SHELL][0]; g = Clay(clay.groups); g.ops = [o for o in clay.ops[:k] if o[0] not in (NOISE, WAVES, VEINS) and o[1] == 0]; ops, bl = g.done()
    A = [0, 5, 10, 17, 30, 46, 70, 96]; A = [-a for a in A[:0:-1]] + A; B_ = [(.13, 80), (.13, 48), (.13, 20), (.112, 0), (.072, 0), (.030, 0), (-.016, 0), (-.046, 0), (-.078, 0), (-.112, 0), (-.143, 0), (-.162, 0), (-.181, 0), (-.207, 0), (-.222, -14), (-.222, -42), (-.222, -74)]
    P_, D_ = [], []
    for y, e in B_:
        for a in A: a_, e_ = np.radians(a), np.radians(e); D_.append((np.sin(a_) * np.cos(e_), np.sin(e_), np.cos(a_) * np.cos(e_))); P_.append((0, y, -.035))
    P_, D_ = np.array(P_), np.array(D_); r = np.full(len(P_), .50); w = lambda r: at + (P_ + D_ * r[:, None]) @ R.T * size; done = np.zeros(len(P_), bool)
    for _ in range(260): d = many(w(r), ops, bl, 0, 4, .1, .5)[0] / size; done |= d < .0006; r = np.where(done, r, r - np.clip(d * .7, .0008, .05))
    nr, nc = len(B_), len(A); G_ = r.reshape(nr, nc)
    for _ in range(2):      # bocca e guance distese: il labbro si disegna
        S = G_.copy(); S[:, 1:-1] = (G_[:, :-2] + 2 * G_[:, 1:-1] + G_[:, 2:]) / 4; T_ = S.copy(); T_[1:-1] = (S[:-2] + 2 * S[1:-1] + S[2:]) / 4; ys = np.array([y for y, _ in B_])[:, None]; aa = np.abs(np.array(A))[None]; k = np.maximum((ys < -.10) * .85, np.clip((aa - 24) / 12, 0, 1) * .75); G_ = G_ * (1 - k) + T_ * k
    r = G_.reshape(-1); v = w(r); i = lambda a, b: a * nc + b; F = []
    for a in range(nr - 1):
        for b in range(nc - 1):
            q = i(a, b), i(a + 1, b), i(a + 1, b + 1), i(a, b + 1); F += [(q[0], q[1], q[2]), (q[0], q[2], q[3])] if b >= nc // 2 else [(q[0], q[1], q[3]), (q[1], q[2], q[3])]
    cols = [0, 2, 5, 9, 12, nc - 1]; inn = w(r - np.where(np.abs(np.tile(A, nr)) > 90, 0., .020)); base = len(v); v = np.r_[v, inn]; F += [t for a in range(nr - 1) for x, y in zip(cols, cols[1:]) for t in ((base + i(a, x), base + i(a + 1, y), base + i(a + 1, x)), (base + i(a, x), base + i(a, y), base + i(a + 1, y)))]
    F += [t for a in (0, nr - 1) for b in range(nc - 1) for t in ((i(a, b), i(a, b + 1), base + i(a, b + 1)), (i(a, b), base + i(a, b + 1), base + i(a, b)))] ; F = np.array(F)
    n = np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]]); c = v[F].mean(1); o = at + R @ V(0, 0, -.04) * size; m = 2 * (nr - 1) * (nc - 1); inside = np.zeros(len(F), bool); inside[m:m + 2 * (nr - 1) * (len(cols) - 1)] = True; s = (n * (c - o)).sum(1); flip = np.where(inside, s > 0, s < 0); F[flip] = F[flip][:, ::-1]; use, inv = np.unique(F, return_inverse=True); return v[use], inv.reshape(F.shape)


def ears(at, R, size):
    """Due orecchie: conca, bordo e lobo, attaccate alla pelle. Ventidue triangoli l'una, davanti e dietro."""
    V_, F_, L_ = [], [], []; rim = [(-.004, -.060), (.016, -.050), (.027, -.018), (.033, .020), (.026, .048), (.008, .058), (-.008, .044)]      # (indietro, su)
    for s in (1, -1):
        base = V(s * .196, -.012, -.030); back = unit(V(s * .52, .10, -1)); up = unit(V(s * .10, 1, -.12)); out_ = unit(np.cross(up, back)) * (1 if np.cross(up, back)[0] * s > 0 else -1)
        ring = [base + back * a + up * b + out_ * (.010 + .30 * max(a, 0)) for a, b in rim]; bowl = [base + back * a * .55 + up * b * .62 + out_ * .002 for a, b in rim]; dep = [base + back * .010 + up * .0 - out_ * .004]; hind = [p - out_ * .012 + back * .002 for p in ring]
        n = len(rim); v = np.array(ring + bowl + dep + hind); f = []
        for i in range(n - 1): f += [(i, i + 1, n + i + 1), (i, n + i + 1, n + i), (n + i, n + i + 1, 2 * n), (i, 2 * n + 1 + i, 2 * n + 2 + i), (i, 2 * n + 2 + i, i + 1)]
        f += [(2 * n + 1, 2 * n + 1 + i + 1, 2 * n + 1 + i) for i in range(1, n - 1)]
        f = np.array(f); nrm = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); want = np.where((np.arange(len(f)) >= 5 * (n - 1))[:, None], -out_, out_); k5 = np.arange(len(f)) % 5; edge_ = (np.arange(len(f)) < 5 * (n - 1)) & (k5 >= 3); want = np.where(edge_[:, None], v[f].mean(1) - (base + back * .008), want); w = (nrm * want).sum(1) < 0; f[w] = f[w][:, ::-1]
        V_.append(at + v @ R.T * size); F_.append(f)
    return V_, F_


def strands(at, R, size, worn):
    """Qualche ciocca vera, sottile, che scende dalla fronte."""
    out = []; rng = np.random.default_rng(12)
    for x0, x1, y1, w in ((-.110, -.158, .030, .016), (-.085, -.140, .085, .012), (.120, .166, .020, .015), (.145, .184, -.05, .014), (-.150, -.188, -.045, .014), (.095, .140, .095, .010)):
        y0 = .235 - 1.2 * x0 * x0 * 2; pts = curve([V(x0, y0, .13), V(x0 * .6 + x1 * .4 , y0 * .55 + y1 * .45, .215 - 2.6 * x0 * x0), V(x1, y1, .200 - 3.6 * x1 * x1)], 5); d = V(1, .1 * np.sign(x0), 0)
        v = np.array([p + d * w * (1 - .85 * (i / 4) ** 1.5) * e for i, p in enumerate(pts) for e in (-.5, .5)]); f = [(2 * i, 2 * i + 1, 2 * i + 3) for i in range(4)] + [(2 * i, 2 * i + 3, 2 * i + 2) for i in range(4)]; f = f + [t[::-1] for t in f]
        out.append((at + v @ R.T * size, np.array(f)))
    return out


def limp(p, at, R, size, amount=1.):
    """Senza testa sotto: la pelle si affloscia. Si schiaccia, cola ai lati, si piega di traverso."""
    q = (p - at) @ R / size; x, y, z = q.T; k = np.exp(-np.clip(np.linalg.norm(q / V(.24, .34, .30), axis=1) - 1, 0, 9) * 2.2) * amount; ax = np.abs(x)
    z2 = .045 + (z - .05) * .56 + .016 * np.sin(17 * y + 9 * x + 1.) * (.3 + ax / .2) + .012 * np.sin(31 * x - 8 * y); y2 = y - .062 * (ax / .2) ** 2 - .035 * np.clip(-y / .2, 0, 1) - .028 * np.clip(x / .2, 0, 1) * np.clip(-y / .1 + .6, 0, 1); x2 = x * (1 - .16 * np.clip((-y) / .2, 0, 1)) + .022 * np.sin(6 * y + .6)
    return p + ((np.c_[x2, y2, z2] - q) * k[:, None]) @ R.T * size


def line(q, pts, t, both=True):
    """Quanto un punto è dentro una riga disegnata (1 al centro, 0 al bordo)."""
    x = np.abs(q[:, 0]) if both else q[:, 0]; best = np.full(len(q), 9.); pts = curve([(a, b, 0) for a, b in pts], 10)[:, :2]; w = np.sin(np.linspace(.25, np.pi - .15, 10)) * t
    for i in range(9): a, b = pts[i], pts[i + 1]; d = b - a; u = np.clip(((x - a[0]) * d[0] + (q[:, 1] - a[1]) * d[1]) / (d @ d), 0, 1); best = np.minimum(best, np.hypot(x - a[0] - u * d[0], q[:, 1] - a[1] - u * d[1]) / np.maximum(w[i] * (1 - u) + w[i + 1] * u, 1e-6))
    return np.clip(1 - best, 0, 1)


def skin(clay, b, pc, worn):
    at, R, size = clay.frame; q = (b["p0"] - at) @ R / size; r, c = b["r"], b["c"]; x, y, z = q.T; ax = np.abs(x); ear = b["ear"]; lock = b["lock"]; S = (b["mat"] == 0) & ~ear & ~lock; fr = z > .03; out = fr & b["out"] & S; n3 = lambda f, s: fbs(q, f, f, f, s)
    v = .69 - .50 * (1 - b["ao"]) + .20 * np.clip(b["cv"] / 60, -1, .5) + .09 * n3(7., 2.) + .10 * n3(60., 5.)      # la grana
    g = lambda cx, cy, sx, sy: np.exp(-((ax - cx) / sx) ** 2 - ((y - cy) / sy) ** 2)
    e = np.hypot((ax - .080) / .037, (y - .030 - .10 * (ax - .080)) / .0185); red = 1.0 * g(0, -.075, .030, .030) + .75 * g(.115, -.050, .045, .035) + .55 * g(0, -.21, .05, .03) + .5 * g(.08, .03, .055, .030) + .30 * n3(16., 9.); dull = .75 * g(.082, -.004, .040, .014) + .55 * g(.175, .05, .04, .05) + .5 * g(.13, -.14, .05, .05) + .35 * n3(12., 4.); v -= .10 * g(.082, -.004, .040, .012)
    for pts, t, a in ((((.0, .128), (.05, .134), (.105, .126)), .0050, .26), (((.0, .158), (.05, .165), (.115, .154)), .0055, .30), (((.012, .188), (.05, .193), (.10, .184)), .0045, .22), (((.013, .095), (.010, .070), (.014, .048)), .0050, .30), (((.032, -.078), (.060, -.112), (.082, -.158)), .0070, .36), (((.046, .000), (.080, -.012), (.116, .006)), .0050, .24), (((.050, -.012), (.084, -.026), (.120, -.010)), .0040, .16), (((.124, .034), (.142, .046), (.158, .050)), .0034, .28), (((.126, .026), (.146, .026), (.164, .022)), .0034, .28), (((.124, .016), (.142, .006), (.156, -.006)), .0034, .26), (((.120, -.070), (.140, -.100), (.146, -.140)), .0050, .18), (((.040, .056), (.080, .066), (.122, .050)), .0040, .30)):
        L = line(q + np.c_[.004 * n3(9., 7.), .004 * n3(9., 8.), 0 * x], pts, t); v -= a * np.sqrt(L); v += .10 * line(q + V(0, .0075, 0), pts, t * .9)      # una ruga ha l'ombra e, sotto, la pelle in luce
    shade = np.zeros(len(q))
    if worn: shade = np.minimum(.58 * np.clip((y + .30 * ax - .070) / .14, 0, 1) + .36 * np.clip((ax - .11) / .08, 0, 1), .60)
    v = v - shade; set_ = lambda pal, w, val: pc.__setitem__((w, slice(0, 3)), ramp(pal, val[w] if np.ndim(val) else np.full(w.sum(), val), r[w], c[w], .55))
    set_("face", S, v); by = BAYER[r % 4, c % 4]; w = S & (red > .42 + .5 * by); set_("flush", w, v + .02); w = S & (dull > .46 + .5 * by) & ~w; set_("dull", w, v + .02)
    for mx, my, s_ in ((.118, -.088, .0052), (-.052, .110, .0040), (-.138, .004, .0044)): set_("hair", S & (np.hypot(x - mx, y - my) < s_), .45)      # nei
    # occhi: palpebre col loro bordo umido, ciglia, e in mezzo niente
    lid = out & (e > 1) & (e < 1.24); set_("flush", lid, .50 - .5 * shade); w = out & (e > 1.18) & (e < 1.36) & (y > .034); set_("face", w, .14); th = np.arctan2(y - .03, ax - .08); w = out & (e > 1.2) & (e < 1.75 - .25 * np.abs(np.sin(th * 2))) & (np.sin(th * 13 + .5) > .30) & (y > .040); set_("hair", w, .10)
    # sopracciglia: peli, non una macchia
    top = .058 + .020 * np.sin(np.clip((ax - .030) / .11, 0, 1) * 2.4) ; u = (ax - .030) / .105; th_ = .0165 * np.clip(1.15 - u, 0, 1) ** .6 * np.clip(u * 9, 0, 1); d = y - top - .004; comb = np.sin((ax * 1.0 - y * (.7 + .5 * u) * np.where(u < .8, 1, .4)) * 620 + 5 * n3(20., 3.)); w = out & (u > 0) & (u < 1.05) & (np.abs(d) < th_ * (.75 + .45 * n3(50., 6.))) & (comb > -.80); set_("hair", w, .30 + .10 * comb - .4 * shade)
    # naso e labbro
    w = out & (np.hypot((ax - .018) / .0100, (y + .097) / .0060) < 1); set_("flush", w, .06); m = y + .160 - 2.6 * x ** 2; arc = .0215 * np.sqrt(np.clip(1 - (ax / .066) ** 2, 0, 1)) * (1 - .30 * np.exp(-(ax / .012) ** 2)); lip = out & (ax < .066) & (m > -.004) & (m < arc); crack = np.sin(x * 420 + 6 * n3(22., 2.)); set_("lip", lip, .62 - .18 * (crack > .75) + .2 * (m / .02) - .25 * (m < .003)); v2 = line(q, ((.006, -.112), (.008, -.124), (.011, -.136)), .0035); w = out & (v2 > .2); set_("face", w, v - .22)
    # capelli: l'attaccatura vera, tirati indietro, radi
    hl = .222 - 1.9 * ax ** 2 + .012 * n3(24., 11.) - .13 * np.clip((ax - .135) / .04, 0, 1); a = np.arctan2(x, y - .05); strand = 1.5 * fbs(np.c_[a * 1.2, y * .16, 0 * x], 34., 1., 1., 3.) + .9 * fbs(np.c_[a * 1.2, y * .3, 0 * x], 90., 1., 1., 9.); h_ = y - hl; w = S & (h_ > .0) & (y > -.045) & ((h_ > .030) | (strand > .5 - h_ * 40)); set_("hair", w, .44 + .24 * strand - .35 * shade - .3 * (1 - b["ao"]))
    w = S & ~w & (h_ > -.012) & (h_ < .03) & (strand > .75); set_("dull", w, .30 - .4 * shade)
    set_("face", ear, .60 - .62 * (1 - b["ao"]) - .75 * shade * .6 + .10 * n3(30., 4.)); w = ear & (b["ao"] < .62 + .3 * by); set_("flush", w, .42 - .4 * shade); set_("hair", lock, .52 + .22 * np.sin(x * 900) - .4 * shade)
    # lo strappo: un labbro di pelle secca, chiaro, col suo orlo scuro. E due lembi che pendono
    x0 = np.c_[x, 0 * x, 0 * x]; rag = .018 * fbs(x0, 34., 1., 1., 3.) + .012 * fbs(x0, 90., 1., 1., 8.); edge = np.where(ax < .066, -.128 - 5. * x ** 2, np.interp(ax, [.066, .100, .125, .160, .22], [-.150, -.195, -.235, -.225, -.175])) + rag * (ax > .05); t = y - edge; rough = .004 * n3(40., 2.)
    w = out & (t < .018 + rough) & (ax > .045); set_("rind", w, .74 - .5 * shade); w = out & (t < .008 + rough) & (ax > .045); set_("rind", w, .10); pull = np.sin(np.arctan2(y + .30, x) * 70 + 4 * n3(14., 2.)); w = out & (t > .018) & (t < .055) & (pull > .86) & (ax > .05); set_("face", w, v - .20)
    for hx, hy in ((.196, .085), (.160, -.075)):      # dove passano i lacci la pelle tira
        dx, dy = ax - hx, y - hy; rr = np.hypot(dx, dy); th = np.arctan2(dy, dx) + .5 * n3(20., 4.); w = S & (not worn) & (rr < .030 + .012 * n3(30., 8.)) & (np.sin(th * 5) > .72); set_("face", w, v - .11); w = S & (not worn) & (rr < .010); set_("rind", w, .15)
    e_in = S & fr & (e <= 1); pc[e_in, :3] = (6, 4, 7); gone = S & fr & ((e_in & worn) | (y < edge)) | S & ~fr & (y < -.21); pc[gone, 3] = HOLE; return pc
