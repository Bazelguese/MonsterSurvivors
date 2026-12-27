"""La versione del gioco, nello stile de L'ultimo domatore: pochi piani netti, nessun rilievo, dettagli disegnati a pixel."""
import sys, os, time
import testa; testa.LOW["on"] = True
from testa import *
import cuoci
from cuoci import *
PX = dict(bestia=165., lui=300., veste=120.)      # pixel di tessuto per unità: come L'ultimo domatore (il volto più fitto anche da lui)
cuoci.PAL.update(ash=H("0a0809 1a1315 32282b 554a4b 82746e aea091 d6cbba"), night=H("050607 0c0e10 16191c 24292c 383f42 525a5a"), rosy=H("0a0707 1c1413 342825 52433c 756358 9a8879"), gum=H("080606 171010 2b1f1b 46362f 65513f"), tooth=H("3a2a1c 7b6847 b8a67c dccfa8 efe6c6"), tongue=H("0c0607 1e1012 351f22 523437"), face=H("1e1512 47342a 7a6150 a88d75 c9b197 dfcdb3"), strap=H("120a05 2a1a0b 4a3012 6f4b1c"), scarf=H("1a0f06 3a2410 6a4517 98681f b8842c cf9f45"), coat=H("080706 14110e 221d18 342c24 4a3f33"), hood=H("090807 17130f 28211a 3d3329 54483a 6b5d4c"), dark=H("020103 050308"))
_r = cuoci.ramp
cuoci._r2 = lambda P, v, r, c: _r(P, v, r, c, .55)
cuoci.ramp = lambda P, v, r, c, d=.9: _r(P, v, r, c, .95)


def geometry(clay, skip):
    """La stessa scultura senza grinze, vene e buchi piccoli: quelli si disegnano. Denti e lacci si fanno a parte."""
    g = Clay(clay.groups); g.blend = clay.blend; no = [clay.groups.index(s) for s in skip]; h = getattr(clay, "holes", (0, 0)); g.ops = [o for i, o in enumerate(clay.ops) if o[0] not in (NOISE, WAVES, VEINS) and o[1] not in no and not h[0] <= i < h[1]]; return g


def tooth(p, M, w, h, t, point):
    """Dieci triangoli: quattro lati e la punta. La base sta nella gengiva."""
    a, d, o = M.T; low = p - d * h * .18; top = p + d * h * (.74 if point else .76); k0, k1 = ((.44, .10) if point else (.40, .47)); q = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; v = [low + a * w * k0 * x + o * t * .46 * y for x, y in q] + [top + a * w * k1 * x + o * t * (.10 if point else .34) * y for x, y in q]
    f = [(i, (i + 1) % 4, 4 + (i + 1) % 4) for i in range(4)] + [(i, 4 + (i + 1) % 4, 4 + i) for i in range(4)] + [(4, 5, 6), (4, 6, 7)]; return np.array(v), np.array(f)


def lace(pts, r, n):
    q = curve(pts, n); t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); u = np.cross(t, V(.1, 1, .2)); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(t, u); v = np.concatenate([[q[i] + (u[i] * x + w[i] * y) * r * 1.25 for x, y in ((1, 0), (0, 1), (-1, 0), (0, -1))] for i in range(n)]); f = [(4 * i + j, 4 * i + (j + 1) % 4, 4 * (i + 1) + (j + 1) % 4) for i in range(n - 1) for j in range(4)] + [(4 * i + j, 4 * (i + 1) + (j + 1) % 4, 4 * (i + 1) + j) for i in range(n - 1) for j in range(4)]; return v, np.array(f)


def outward(v, f):
    c = v.mean(0); n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); return n


def corners(v, f, limit):
    """Spigolo vivo dove due piani si girano di più di limit gradi, morbido se meno."""
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); ar = np.linalg.norm(fn, axis=1); un = fn / np.maximum(ar, 1e-12)[:, None]; at = [[] for _ in v]
    for i, t in enumerate(f): [at[j].append(i) for j in t]
    N = np.zeros((len(f), 3, 3)); c = np.cos(np.radians(limit))
    for i, t in enumerate(f):
        for k, j in enumerate(t): m = [x for x in at[j] if un[x] @ un[i] > c]; s = (un[m] * ar[m, None]).sum(0); N[i, k] = s / max(np.linalg.norm(s), 1e-12)
    P = v[f].reshape(-1, 3); Q = N.reshape(-1, 3); key = np.round(np.c_[P * 1e4, Q * 1e2]).astype(np.int64); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); return P[ix], Q[ix], inv.reshape(-1, 3)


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
    top = len(v); v = np.r_[v, [v[:nc].mean(0) * .4 + .6 * v[nc // 2]]]; F += [(top, b, b + 1) for b in range(nc - 1)] if False else []
    cols = [0, 2, 5, 9, 12, nc - 1]; inn = w(r - np.where(np.abs(np.tile(A, nr)) > 90, 0., .020)); base = len(v); v = np.r_[v, inn]; F += [t for a in range(nr - 1) for x, y in zip(cols, cols[1:]) for t in ((base + i(a, x), base + i(a + 1, y), base + i(a + 1, x)), (base + i(a, x), base + i(a, y), base + i(a + 1, y)))]
    F += [t for a in (0, nr - 1) for b in range(nc - 1) for t in ((i(a, b), i(a, b + 1), base + i(a, b + 1)), (i(a, b), base + i(a, b + 1), base + i(a, b)))] ; F = np.array(F)
    n = np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]]); c = v[F].mean(1); o = at + R @ V(0, 0, -.04) * size; m = 2 * (nr - 1) * (nc - 1); inside = np.zeros(len(F), bool); inside[m:m + 2 * (nr - 1) * (len(cols) - 1)] = True; s = (n * (c - o)).sum(1); flip = np.where(inside, s > 0, s < 0); F[flip] = F[flip][:, ::-1]; use, inv = np.unique(F, return_inverse=True); return v[use], inv.reshape(F.shape)


def face_paint(clay, b, col, worn):
    """Quello che su un volto si disegna, e quello che gli manca: i buchi degli occhi e la bocca in giù, da dove esce il muso.
    Alfa 230 = lì non c'è niente."""
    at, R, size = clay.frame; q = (b["p0"] - at) @ R / size; r, c = b["r"], b["c"]; ax = np.abs(q[:, 0]); fr = q[:, 2] > .03; out = fr & b["out"]; T = lambda v, w: cuoci._r2("face", np.full(w.sum(), v), r[w], c[w]); mask = b["mat"] == 0
    e = np.hypot((ax - .080) / .037, (q[:, 1] - .030 - .10 * (ax - .080)) / .0185)
    for lo, hi, v in ((1.0, 1.30, .14), (1.30, 1.60, .42)): w = out & (e > lo) & (e < hi) & ((q[:, 1] > .026) | (hi < 1.5)); col[w, :3] = T(v, w)
    y = q[:, 1] + .160 - 2.6 * q[:, 0] ** 2; w = out & (np.hypot((ax - .018) / .0095, (q[:, 1] + .097) / .0055) < 1); col[w, :3] = T(.08, w)
    lp = out & (ax < .066) & (y > -.004) & (y < .0205 * np.sqrt(np.clip(1 - (ax / .066) ** 2, 0, 1)) * (1 - .25 * np.exp(-(ax / .012) ** 2))); col[lp, :3] = T(.47, lp)
    for x0, y0, x1, y1, t, v in ((.040, -.082, .080, -.150, .0035, .36), (.034, .060, .125, .080, .0060, .36)):
        d = V(x1 - x0, y1 - y0); u = np.clip(((ax - x0) * d[0] + (q[:, 1] - y0) * d[1]) / (d @ d), 0, 1); w = out & (np.hypot(ax - x0 - u * d[0], q[:, 1] - y0 - u * d[1] - .012 * np.sin(np.pi * u)) < t * (.5 + np.sin(np.pi * u))); col[w, :3] = T(v, w)
    rag = .016 * fbs(np.c_[q[:, 0], 0 * ax, 0 * ax], 34., 1., 1., 3.) + .010 * fbs(np.c_[q[:, 0], 0 * ax, 0 * ax], 90., 1., 1., 8.); edge = np.where(ax < .066, -.128 - 5. * q[:, 0] ** 2, np.interp(ax, [.066, .100, .125, .160, .22], [-.150, -.195, -.235, -.225, -.175])) + rag * (ax > .05); torn = out & (q[:, 1] < edge + .010) & (ax > .060); col[torn, :3] = T(.16, torn)
    col[mask & fr & (e <= 1), :3] = (6, 4, 7); gone = mask & fr & (((e <= 1) & worn) | (q[:, 1] < edge)) | mask & ~fr & (q[:, 1] < -.21); col[gone, 3] = 230; return col


def cook_low(clay, part, name, budget, limit=38):
    t = time.time(); skip = dict(bestia=["tooth"], lui=["strap", "dark", "eye"], veste=[])[part]; g = geometry(clay, skip); v, f = mesh(g, LO, HI, .011); lab = islands(v, f); cnt = np.bincount(lab[f[:, 0]]); f = f[cnt[lab[f[:, 0]]] > 200]; use, inv = np.unique(f, return_inverse=True); v, f = v[use], inv.reshape(f.shape); v, f = light(v, f, budget)
    n_old = len(v)
    if part == "lui": v, f = visage(clay); n_old = len(v)
    V_, F_ = [v], [f]; n0 = len(v)
    ex = [tooth(*x) for x in getattr(clay, "teeth", [])] + [lace(p, r, 9 if len(p) > 6 else 5) for p, r in getattr(clay, "laces", [])]
    for a, b in ex:
        fn = np.cross(a[b[:, 1]] - a[b[:, 0]], a[b[:, 2]] - a[b[:, 0]]); mid = a[b].mean(1); 
        if part == "bestia" and (fn * (mid - a.mean(0))).sum() < 0: b = b[:, ::-1]
        if part == "lui": 
            k = b[len(b) // 4]; ax = a[(k[0] // 4) * 4:(k[0] // 4) * 4 + 4].mean(0); b = b[:, ::-1] if np.cross(a[k[1]] - a[k[0]], a[k[2]] - a[k[0]]) @ (a[k].mean(0) - ax) < 0 else b
        V_.append(a); F_.append(b + n0); n0 += len(a)
    V_[0] = v; F_[0] = f; main = len(f); shift = len(v) - n_old if part == "lui" else 0; F_[1:] = [x + shift for x in F_[1:]]
    v, f = np.concatenate(V_), np.concatenate(F_); v, n, f = corners(v, f, 62 if part == "lui" else limit); area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1).sum() / 2; side = int(np.ceil(np.sqrt(area * PX[part] ** 2 / .58) / 64) * 64); m, f, uv, _ = unwrap(v, f, side, n, 2); v, n = v[m], n[m]
    src = clay
    if part == "lui":      # la pelle di lui si legge sulla testa intera, senza vene: è liscia, tenuta bene
        k = [i for i, o in enumerate(clay.ops) if o[0] == SHELL][0]; src = Clay(clay.groups); src.ops = [o for i, o in enumerate(clay.ops) if (i < k and o[1] == 0) or o[1] == 1]; src.blend = clay.blend
    b = bake(src, v, n, f, uv, side, side, .06); ok = b["tri"] >= 0; mine = b["tri"][b["r"], b["c"]] < main; x = 2 if part == "bestia" else 1
    if part != "veste": G_ = b["g"].copy(); G_[mine, x] = 9; b["mat"] = G_.argmin(1); b["mat"][~mine] = x      # denti solo sui denti, lacci solo sui lacci
    b["ao"] = np.clip(b["ao"] * 1.1 - .10, 0, 1); b["cv"] = b["cv"] * 1.35; col = np.zeros((side, side, 4)); pc = paint(clay, b)
    if part == "lui":
        w = b["mat"] == 0; z = (b["p0"] - clay.frame[0]) @ clay.frame[1] / clay.frame[2]; sh = (.62 * np.clip((z[:, 1] + .30 * np.abs(z[:, 0]) - .055) / .13, 0, 1) + .40 * np.clip((np.abs(z[:, 0]) - .10) / .08, 0, 1)) * name.startswith("calma")      # l'ombra del cappuccio
        pc[w, :3] = cuoci._r2("face", (-np.minimum(sh, .66) + .74 - .55 * (1 - b["ao"]) + .22 * np.clip(b["cv"] / 60, -1, .5) + .07 * fbs(b["p"], 5., 5., 5., 2.))[w], b["r"][w], b["c"][w]); b["out"] = (b["sn"] @ clay.frame[1])[:, 2] > -.2; b["n"] = b["sn"]; pc = face_paint(clay, b, pc, name.startswith("calma"))
    if part == "bestia" and name.startswith("calma"):      # dietro i buchi della maschera: buio, e i suoi occhi
        z = (b["p0"] - clay.frame[0]) @ clay.frame[1] / clay.frame[2]; z[:, 0] = np.abs(z[:, 0]); w = (b["mat"] == 0) & (np.linalg.norm(z - V(*testa.EYE), axis=1) < .105) & (pc[:, 3] > 250); w &= pc[:, 0] - pc[:, 2] < 90; pc[w, :3] = (7, 4, 8)
    col[b["r"], b["c"]] = pc; Image.fromarray(np.clip(fill(col, ok), 0, 255).astype(np.uint8), "RGBA").save("out/%s.png" % name); N = np.zeros((4, 4, 3), np.uint8); N[:] = (128, 128, 255); Image.fromarray(N).save("out/%s_n.png" % name)
    np.concatenate([v, n]).astype("<f4").tofile("out/%s.bin" % name); uv.astype("<f4").tofile("out/%s.uv" % name); np.c_[np.tile(V(1, 0, 0), (len(v), 1)), np.ones(len(v))].astype("<f4").tofile("out/%s.tan" % name); f[:, [0, 2, 1]].astype("<i4").tofile("out/%s.tri" % name); np.savetxt("out/%s.n" % name, [len(f)]); print(name, len(f), "triangoli, foglio", side, round(time.time() - t), "s", flush=True)


if __name__ == "__main__":
    n = sys.argv[1]; P = dict(calma=calma, aperta=aperta)[n](); only = sys.argv[2:] or "bestia lui veste".split()
    for c, k, b in zip(P, ("bestia", "lui", "veste"), (900, 420, 900)):
        if k in only: cook_low(c, k, n + "b_" + k, b)
