"""Dalla scultura al modello leggero dipinto: python3 cuoci2.py p q [bozza]"""
import sys
from primo import *
from cuoci import tono, PAL, OUT, on_limb
from padrone_shape import geometry, corners, sheet_side, fill, richer
from padrone_paint import fbs, scale, BAYER
import model_core as mc
from PIL import Image
PAL["osso"] = scale("120e0a 33291c 5f4f37 8f7c59 b9a67d dccda4 f0e6c6"); PAL["ottone"] = scale("0f0a05 2e2010 58401f 846232 b18f51 dcc38a"); PAL["cuoio"] = scale("0b0605 1e0f0a 3a1d0f 592e17 784423 9a6638")
PAL["panno"] = scale("050709 0c1216 162127 22333a 32484e 4a6263 6c8078"); PAL["musi"] = scale("050308 0c0813 171021 251a33 362747")
CUOI = [scale(x) for x in ("0a0505 1f0f0d 3d1c17 5f2f27 7f4838 a06f55", "06080a 10181f 1e2d38 314552 4d636d 768a8e", "0a0804 211a0d 41331a 65502a 877045 ab966a", "060606 141314 262426 3d3a3b 5a5553 7d766f", "060806 121a10 243122 3b4a35 596850 818c70")]
TRI = dict(p=9300, q=9500)


def palla(p, r, M, squash=.7):
    """Un occhio: pochi triangoli."""
    v, f = [p + M @ V(0, 0, r * squash)], []
    for k, (a, b) in enumerate(((.72, .70), (1., 0.))):
        for i in range(7): t = 2 * np.pi * i / 7; v.append(p + M @ V(np.cos(t) * r * a, np.sin(t) * r * a, r * squash * b))
    f += [(0, 1 + i, 1 + (i + 1) % 7) for i in range(7)]; f += [t for i in range(7) for t in ((1 + i, 8 + i, 8 + (i + 1) % 7), (1 + i, 8 + (i + 1) % 7, 1 + (i + 1) % 7))]; return np.array(v), np.array(f)


def medaglia(p, r, M, h=.012):
    """Una medaglietta tonda: due facce e il bordo."""
    n = 9; g = np.arange(n) * 2 * np.pi / n; v = np.array([p + M @ V(np.cos(a) * r, np.sin(a) * r, z) for z in (h, -h) for a in g]); f = [(0, i, i + 1) for i in range(1, n - 1)] + [(n, n + i + 1, n + i) for i in range(1, n - 1)]
    return v, np.array(f + [t for i in range(n) for j in [(i + 1) % n] for t in ((i, n + i, n + j), (i, n + j, j))])


def dipingi(c, b, body, metal):
    b["mat"] = np.where(b["mat"] == 10, 0, b["mat"])
    p, r, cc = b["p"], b["r"], b["c"]; ao, cv = b["ao"], np.clip(b["cv"] / 60, -1, 1); by = BAYER[r % 4, cc % 4]; N = b["sn"]; big, mid = fbs(p, 2.2, 2.2, 2.2, 1.), fbs(p, 9., 9., 9., 5.); sk = b["mat"] == 0
    out = np.zeros((len(p), 4)); out[:, 3] = 255; v = .60 + .10 * big + .04 * mid + .34 * np.clip(cv, -.8, .8) - .72 * (1 - ao)
    for a, e, w in c.bones:      # le fibre, per il lungo di ogni osso
        if np.linalg.norm(e - a) < .3: continue
        ax = unit(e - a); s = (p - a) @ ax; t = s / np.linalg.norm(e - a); off = p - a - s[:, None] * ax; m = (t > .02) & (t < .98) & (np.linalg.norm(off, axis=1) < w * 1.15); x = unit(np.cross(ax, V(.2, .1, 1))); y = np.cross(ax, x); g = np.arctan2(off @ y, off @ x)
        line = np.abs(np.sin(g * 2.5 + 1.6 * fbs(p, 2., 2., 2., w * 40) * 3 + t * 1.1)); v += m * np.sin(np.pi * np.clip(t, 0, 1)) ** .5 * (.08 * (line > .55) - .20 * (line < .16))
    rib = np.zeros(len(p)); low = (p[:, 1] > 1.2) & (p[:, 2] < .5) & sk      # le costole prendono luce, in mezzo è scuro
    Q = np.concatenate([curve(q, 40) for q, _ in c.cage]); from_ = __import__("scipy.spatial", fromlist=["cKDTree"]).cKDTree(Q); d = np.full(len(p), 9.); d[low] = from_.query(p[low])[0]
    v += np.where(d < .052, .13 * np.clip(1 - (d / .052) ** 2, 0, 1), 0) - .20 * np.exp(-((d - .078) / .024) ** 2) * (d < .2)
    col = tono("pelle", v, r, cc)
    def mescola(m, n, dv=0., k_=sk): k = (m > by * .16 + .42) & k_; col[k] = tono(n, v[k] + dv, r[k], cc[k])
    mescola(np.clip(-N[:, 2] * .30 + .30 * big + .25 * np.clip(-N[:, 1], 0, 1), 0, 1), "viola")
    j = np.min([np.linalg.norm(p - q, axis=1) / w for q, w in c.joints], 0); mescola(np.clip(1.10 - j, 0, 1) * (.7 + .5 * mid) * np.clip(cv * 1.5 + .75, 0, 1), "rossa", .04)
    for q, w in c.spurs: k = np.linalg.norm(p - q, axis=1) / w; g = np.clip(1.15 - k + .25 * mid, 0, 1); m = sk & (g > .10 + .55 * by); col[m] = tono("rossa", v[m] - .10 - .30 * g[m], r[m], cc[m])      # la pelle strappata attorno all'osso
    ends = np.max([np.clip(((p - a) @ unit(e - a)) / np.linalg.norm(e - a), 0, 1.3) * (np.linalg.norm(p - a, axis=1) < 1.35 * np.linalg.norm(e - a)) * (on_limb_one(p, a, e)) for a, e in c.limbs], 0); mescola(np.clip((ends - .55) * 1.25 + .12 * mid, 0, .97), "terra", .10)
    vein = np.abs(fbs(p, 4., 4., 4., 11.)); m = (vein < .006) & (ao > .75) & sk & (big > 0); col[m] = col[m] * [.74, .74, .86]
    nq, nR = c.necks[0]; T = __import__("scipy.spatial", fromlist=["cKDTree"]).cKDTree(nq); dn, i = T.query(p); neckd = dn - nR[i]; near = sk & (neckd < .05); X = np.gradient(nq, axis=0); X /= np.linalg.norm(X, axis=1, keepdims=True); o = p - nq[i]; sx = unit(V(1, .02, .3)); g = np.arctan2((o * np.cross(X[i], sx)).sum(1), o @ sx); line = np.abs(np.sin(g * 3.5 + 1.8 * np.sin(i * .16) + .5 * mid)); w = v + .02 + .08 * (line > .6) - .22 * (line < .16) - .10 * (np.abs(np.sin(i * .9)) < .15); m = near & (neckd > -.05); col[m] = tono("pelle", w[m], r[m], cc[m])
    for at, R, M in c.hollow:      # dentro è buio
        d = np.linalg.norm(((p - at) @ M) / R, axis=1); m = sk & (d < 1.02 - .08 * by) & (neckd > .02); col[m] = tono("buio", v[m] - .15, r[m], cc[m]); l_ = (p - at) @ M; m = sk & (neckd <= .03) & (np.hypot(l_[:, 0] / R[0], l_[:, 1] / R[1]) < 1.15) & (l_[:, 2] < .84) & (i > len(nq) // 2); f = np.clip((.82 - l_[:, 2]) / .44, 0, 1); col[m] = tono("pelle", v[m] - .75 * f[m], r[m], cc[m]); m = m & (f > .45 + .5 * by); col[m] = tono("buio", v[m] - .15, r[m], cc[m])      # il collo sparisce nel buio
    for lip, at, M in c.lips:      # il bordo: secco, scuro, rossastro
        ring = np.array([lip(a) for a in np.linspace(0, 2 * np.pi, 60)]); d = np.min(np.linalg.norm(p[:, None] - ring[None], axis=2), 1) if len(p) < 3e5 else __import__("scipy.spatial", fromlist=["cKDTree"]).cKDTree(ring).query(p)[0]; m = sk & (d < .075 + .02 * mid) & (neckd > .02); w = v[m] - .10 - .15 * (np.abs(np.sin(np.arctan2(*(((p[m] - at) @ M)[:, :2].T)) * 26 + 3 * mid[m])) < .28); col[m] = tono("rossa", w, r[m], cc[m])
        # ricucito e riaperto tante volte: i buchi dei punti attorno al bordo, i segni vecchi, e giù una cucitura che tiene ancora
        l_ = (p - at) @ M; th = np.arctan2(l_[:, 0], l_[:, 1]); far = __import__("scipy.spatial", fromlist=["cKDTree"]).cKDTree(ring).query(p)[0]; k_ = th * 13 / np.pi; near_ = np.abs(k_ - np.round(k_)) * np.pi / 13 * .5; m = sk & (neckd > .02) & (far > .07) & (far < .17 + .05 * np.sin(np.round(k_) * 2.7)) & (near_ < .011) & (l_[:, 2] > -.25); col[m] = tono("rossa", v[m] - .42, r[m], cc[m]); m = sk & (neckd > .02) & (np.hypot(near_, far - .13) < .020) & (l_[:, 2] > -.25); col[m] = tono("buio", v[m] - .2, r[m], cc[m])
        yb = at[1] - np.max(np.abs(ring[:, 1] - at[1])); m0 = sk & (p[:, 1] < yb + .03) & (p[:, 1] > .9) & (p[:, 2] > -.75) & (np.abs(p[:, 0]) < .14); bend = .012 * np.sin(p[:, 1] * 30); m = m0 & (np.abs(p[:, 0] - bend) < .008); col[m] = tono("buio", v[m] - .1, r[m], cc[m]); yy = p[:, 1] * 17; m = m0 & (np.abs(p[:, 0] - bend) < .062) & (np.abs(yy - np.round(yy) + .25 * np.sign(p[:, 0]) * 0) < .13); col[m] = tono("cuoio", v[m] - .05, r[m], cc[m])
    if hasattr(c, "face_at"): volto(c, p, r, cc, v, col, sk, by, ao, mid)
    for g, n in ((1, "nail"), (2, "rag"), (3, "cuoio"), (5, "osso"), (6, "ottone"), (7, "panno"), (9, "musi")):
        k = b["mat"] == g; w = v[k] + (.10 * fbs(p[k], 40., 6., 40., 2.) if g != 2 else -.02 + .16 * fbs(p[k], 14., 1.5, 14., 2.)); w = w + (.16 if g == 5 else .06 if g == 6 else 0)
        if g == 7:      # il cappotto: panno pesante, orlo di fango, cuciture e un rammendo
            q = p[k]; w = .57 + .40 * np.clip(cv[k], -.9, .7) - .60 * (1 - ao[k]) + .05 * fbs(q, 3., 3., 3., 4.) + .05 * (np.sin((q[:, 0] + q[:, 1]) * 210) > .6) - .10 * np.clip((.9 - q[:, 1]) / .7, 0, 1); a_ = np.arctan2(q[:, 0], -q[:, 2] - .3); seam = np.min([np.abs(a_ - z) for z in (0., .85, -.85)], 0) < .012; w = w - .22 * seam + .16 * (np.min([np.abs(a_ - z - .035) for z in (0., .85, -.85)], 0) < .009) * (np.sin(q[:, 1] * 95) > 0)
            pa = (np.abs(q[:, 0] - .30) < .17) & (np.abs(q[:, 1] - 1.42) < .20) & (q[:, 2] < -.9); ed = pa & ((np.abs(np.abs(q[:, 0] - .30) - .15) < .012) | (np.abs(np.abs(q[:, 1] - 1.42) - .18) < .012)); w = w + .12 * pa - .25 * (ed & (np.sin((q[:, 0] + q[:, 1]) * 150) > 0)); col[k] = tono(n, w, r[k], cc[k]); mud = np.clip((1.00 - q[:, 1] + .30 * fbs(q, 6., 2., 6., 5.)) / .55, 0, 1); idx = np.flatnonzero(k)[mud > .30 + .65 * by[k]]; col[idx] = tono("terra", v[idx] * 0 + .40 + .2 * cv[idx] - .3 * (1 - ao[idx]), r[idx], cc[idx]); continue
        if g == 9: w = .30 + .40 * np.clip(cv[k], -.8, .9) + .30 * np.clip(N[k][:, 1], -1, 1) + .25 * np.clip(N[k][:, 2], 0, 1)
        if g == 5:      # l'osso: sporco alla radice, chiaro in punta
            root = np.min([np.linalg.norm(p[k] - q, axis=1) for q, _ in c.spurs], 0); lp = __import__("scipy.spatial", fromlist=["cKDTree"]).cKDTree(np.array([c.lips[0][0](a) for a in np.linspace(0, 6.28, 60)])).query(p[k])[0]; near = np.minimum(root / .16, lp / .16); w = w - .42 * np.clip(1 - near, 0, 1) + .06
            if hasattr(c, "maw"): m2 = np.linalg.norm(p[k] - c.maw[0], axis=1) < .28; w = np.where(m2, w + .10, w)
        col[k] = tono(n, w, r[k], cc[k])
    k = b["mat"] == 8      # ogni collare del suo colore
    if k.any(): who = np.argmin([np.linalg.norm(p[k] - q, axis=1) for q, _ in c.rings], 0); kk = np.array([z for _, z in c.rings])[who]; pal = np.array(CUOI)[kk]; w = np.clip(.56 + .30 * np.clip(cv[k], -.8, .8) - .55 * (1 - ao[k]) + .06 * fbs(p[k], 12., 12., 12., 2.), 0, 1); col[k] = pal[np.arange(k.sum()), np.clip(np.round(w * 5 + (by[k] - .47) * .3), 0, 5).astype(int)]
    T_ = b["tri"][r, cc]; k = T_ >= metal; p0 = b["p0"][k]
    if k.any():      # incise, consumate: un segno diverso per ognuna
        D_ = np.array([np.linalg.norm(p0 - q, axis=1) for q, _, _ in c.tags]); w_ = D_.argmin(0); u = np.zeros((k.sum(), 3)); R_ = np.array([x for _, x, _ in c.tags])[w_]
        for n, (q, x, M) in enumerate(c.tags): u[w_ == n] = (p0[w_ == n] - q) @ M / x
        rr = np.hypot(u[:, 0], u[:, 1]); mark = (np.abs(u[:, 1] + .25 * (w_ % 3) - .2) < .09) & (np.abs(u[:, 0]) < .55) | (np.abs(u[:, 1] + .45) < .08) & (np.abs(u[:, 0]) < .35); col[k] = tono("ottone", .66 + .10 * u[:, 1] - .30 * (rr > .84) - .34 * mark - .10 * fbs(p0, 20., 20., 20., 3.), r[k], cc[k])
    out[:, :3] = col; k = (T_ >= body) & (T_ < metal); out[k, :3] = (255, 58, 30); e = np.min([np.linalg.norm(p - q, axis=1) / R for q, R, _ in c.eyes], 0); m = k & (e > .92); out[m, :3] = (190, 22, 14); out[k, 3] = 0; return out


def on_limb_one(p, a, e): t = np.clip(((p - a) @ (e - a)) / ((e - a) @ (e - a)), 0, 1); return np.linalg.norm(p - a - t[:, None] * (e - a), axis=1) < .24


def volto(c, p, r, cc, v, col, sk, by, ao, mid):
    at, M, s = c.face_at; u = (p - at) @ M / s; x, y, z = u.T; ax = np.abs(x); near = sk & (np.linalg.norm(u - V(0, .02, 0), axis=1) < .36) & (y > -.30)
    set_ = lambda m, n, w: col.__setitem__(m, tono(n, w[m], r[m], cc[m])); set_(near, "tesa", v - .02); m = near & (z < -.05 + .10 * by); set_(m, "pelle", v + .05)
    soc = np.hypot((ax - .083) / .062, (y - .017) / .050); m = near & (z > .08) & (soc < 1.35 + .2 * mid); set_(m, "viola", v - .10); m = near & (z > .08) & (soc < .80); set_(m, "buio", v * 0 + .2)      # le occhiaie, e il buio attorno all'occhio
    red = np.exp(-((ax - .083) / .05) ** 2 - ((y + .035) / .016) ** 2) + .8 * np.exp(-(x / .03) ** 2 - ((y + .055) / .03) ** 2) * (z > .2); m = near & (red > .35 + .5 * by); set_(m, "rossa", v + .02)
    for cy, t in ((.135, .0045), (.165, .0045), (.195, .004)): m = near & (z > .02) & (np.abs(y - cy - .02 * np.cos(x * 26) + .010 * mid) < t) & (ax < .11); set_(m, "tesa", v - .30)      # le rughe della fronte
    m = near & (y < -.105) & (y > -.24) & (np.linalg.norm((u - V(0, -.17, .10)) / V(.082, .070, .115), axis=1) < 1.); set_(m, "buio", v * 0 + .15)
    for x0, x1, y1 in ((-.115, -.165, .02), (-.075, -.150, .07), (.10, .160, .05), (.135, .178, -.02)):      # poche ciocche, appiccicate alle tempie
        t = np.clip((.36 - y) / (.36 - y1), 0, 1); line = np.abs(x - (x0 + (x1 - x0) * t ** 1.3) - .005 * np.sin(y * 40)); m = near & (z > -.06) & (y > y1) & (line < .0060 * (1.1 - .7 * t)); set_(m, "terra", v * 0 + .22)


def gonfia(v, at, back=False, k=2.1, a=.50, b=1.9):
    d = v - at; r = np.linalg.norm(d, axis=1); x, y = [0, a, b, 99], [0, a * k, b, 99]; n = np.interp(r, y, x) if back else np.interp(r, x, y); return at + d * (n / np.maximum(r, 1e-9))[:, None]


def cuoci(name, quick=False):
    c = K0.BODIES[name](); v, f = mesh(geometry(c, []), (-2.5, -.15, -1.75), (2.5, 4.7, 2.4), .018 if quick else .0125); lab = islands(v, f); f = f[np.bincount(lab[f[:, 0]])[lab[f[:, 0]]] > 400]; use, inv = np.unique(f, return_inverse=True); v, f = v[use], inv.reshape(f.shape); A = getattr(c, 'face_at', (V(0, 1.84, -.2),))[0]; G_ = dict(k=2.1) if hasattr(c, 'face_at') else dict(k=1.25, a=.7, b=2.2); v, f = light(gonfia(v, A, **G_), f, TRI[name]); v = gonfia(v, A, True, **G_); body = len(f)
    for p, r, M in c.eyes: a, t = palla(p, r, M); f = np.r_[f, t + len(v)]; v = np.r_[v, a]
    metal = len(f)
    for p, r, M in c.tags: a, t = medaglia(p, r, M); f = np.r_[f, t + len(v)]; v = np.r_[v, a]
    v, n, f = corners(v, f, 40); side = sheet_side(v, f, 95 if quick else 140); m, f, uv, _ = unwrap(gonfia(v, A, **G_), f, side, n, 2); v, n = v[m], n[m]; b = bake(c, v, n, f, uv, side, side, .05); richer(b)
    sheet = np.zeros((side, side, 4)); sheet[b["r"], b["c"]] = dipingi(c, b, body, metal); sheet = np.clip(fill(sheet, b["tri"] >= 0), 0, 255).astype(np.uint8); q = object.__new__(mc.Model)
    q.pos, q.normal, q.uv, q.tris, q.names, q.parents, q.rest = v, n, uv, f, ["root"], [-1], np.zeros((1, 3)); q.joints = np.zeros((len(v), 4), int); q.amounts = np.tile([1., 0, 0, 0], (len(v), 1)); Image.fromarray(sheet).save(OUT + "corpo_%s.png" % name); mc.write_glb(OUT + "corpo_%s.glb" % name, q, open(OUT + "corpo_%s.png" % name, "rb").read(), {}, 30, skinned=False); print(name, len(f), "triangoli, foglio", side)


if __name__ == "__main__":
    for n in sys.argv[1:]:
        if n != "bozza": cuoci(n, "bozza" in sys.argv)
