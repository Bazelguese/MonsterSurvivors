"""Dalla scultura al modello del gioco: pochi triangoli, un foglio dipinto e il rilievo. python3 cuoci.py calma|aperta"""
import sys, time, json
from PIL import Image
from testa import *
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16. - .47
H = lambda s: np.array([[int(x[i:i + 2], 16) for i in (0, 2, 4)] for x in s.split()], float)
PAL = dict(ash=H("0d0a0e 211a1d 3a2f30 584a47 786760 99867a baa694 d6c6b2"), night=H("060609 0d0d13 171820 24262f 343740 494d56 646870"), rosy=H("100a0a 241918 3e2c28 5c443d 7c6156 9a7f71 b69c8c"), gum=H("0e0909 1c1211 32221f 4d3730 6b5147 8c7164"), tooth=H("2a1a10 573e24 886840 b19268 ceb58c e4d3b0 f1e7cf"), tongue=H("120a0c 241418 3c2428 573a3c 755554"),
    face=H("1e1512 3d2c24 62493b 876b57 a98d75 c6ad94 dccab2 efe3d0"), strap=H("120a05 2a1a0b 4a3012 6f4b1c 8f6a30"), scarf=H("180c05 341d0c 583510 835318 ab7426 c99240 deb264"), coat=H("0a0807 15100d 221a15 32271f 45372b 5b4a3a 756150"), dark=H("020103 050308"))


def fb(p, f, s=0.): return np.array([fbm(*(q * f + s)) for q in p])
@njit(parallel=True, cache=True)
def fbs(p, fx, fy, fz, s):
    o = np.empty(len(p))
    for i in prange(len(p)): o[i] = fbm(p[i, 0] * fx + s, p[i, 1] * fy + s, p[i, 2] * fz - s)
    return o


def ramp(P, v, r, c, d=.55): P = PAL[P]; return P[np.clip(np.round(np.clip(v, 0, 1) * (len(P) - 1) + BAYER[r % 4, c % 4] * d), 0, len(P) - 1).astype(int)]


def paint(clay, b):
    p, r, c = b["p"], b["r"], b["c"]; at, R, size = clay.frame; q = (p - at) @ R / size; ao, cv = b["ao"], np.clip(b["cv"] / 60, -1, 1); out = np.zeros((len(p), 4)); out[:, 3] = 255; big, mid = fbs(q, 3., 3., 3., 1.), fbs(q, 11., 11., 11., 5.); v0 = .56 + .16 * big + .14 * mid + .30 * np.clip(cv, -.8, .6) - .62 * (1 - ao)
    for g, name in enumerate(clay.groups):
        k = b["mat"] == g
        if not k.any(): continue
        v, x, rr, cc = v0[k].copy(), q[k], r[k], c[k]
        if name == "skin":
            back = np.clip((-.02 - x[:, 2] + .30 * big[k] + .35 * np.clip(x[:, 1] - .02, -.2, .2)) / .22, 0, 1); col = ramp("ash", v + .06, rr, cc); n = ramp("night", v - .02 + .10 * fbs(x, 40., 6., 8., 3.), rr, cc); m = back > (BAYER[rr % 4, cc % 4] + .47) * .9 + .05; col[m] = n[m]
            gd = np.minimum(b["g"][k][:, 1], b["g"][k][:, 2]) / size; e = np.min([np.linalg.norm(p[k] - o, axis=1) for o, _, _ in clay.eyes], 0) / size; red = np.clip(1 - gd / .030, 0, 1) + .9 * np.clip(1 - abs(e - .052) / .020, 0, 1); m = red > .30 + (BAYER[rr % 4, cc % 4] + .47) * .6; ro = ramp("rosy", v - .06, rr, cc); col[m] = ro[m]
            tip = (x[:, 2] > 1.045 + .02 * mid[k]) & (x[:, 1] > -.105); nn = ramp("night", v + .02 + .10 * fbs(x, 70., 70., 70., 0.), rr, cc); col[tip] = nn[tip]
        elif name == "tooth": gd = b["g"][k][:, 1] / size; col = ramp("tooth", v + .22 - .42 * np.clip(1 - gd / .030, 0, 1) - .14 * np.clip((.55 - x[:, 2]) / .5, 0, 1) + .12 * fbs(x, 50., 8., 50., 2.), rr, cc, .45)
        elif name == "eye":
            col = np.zeros((k.sum(), 3)); w = p[k]; ds = np.array([np.linalg.norm(w - o, axis=1) for o, _, _ in clay.eyes]).argmin(0); a = np.array([np.degrees(np.arccos(np.clip(((w - clay.eyes[i][0]) / clay.eyes[i][2] @ unit(clay.eyes[i][1])), -1, 1))) if False else 0 for i in ()]); ang = np.empty(len(w))
            for i, (o, ax, _) in enumerate(clay.eyes): s = ds == i; u = w[s] - o; ang[s] = np.degrees(np.arccos(np.clip(u @ unit(ax) / np.maximum(np.linalg.norm(u, axis=1), 1e-9), -1, 1)))
            kk = np.clip(ang / 60 + .10 * mid[k], 0, 1)[:, None]; col[:] = (1 - kk) * [255, 70, 36] + kk * [120, 8, 10]; col[(ang > 25) & (ang < 29)] = (120, 10, 10); col[ang < 10] = (24, 0, 3)
            if len(clay.groups) == 4: kk = np.clip(ang / 55, 0, 1)[:, None] ** 2; col[:] = (1 - kk) * [255, 78, 40] + kk * [96, 4, 8]
            out[k, 3] = 0
        elif name == "face": col = ramp("face", v + .14 + .10 * np.clip(x[:, 2] / .2, 0, 1) - .10 * np.clip((.03 - x[:, 2]) / .05, 0, 1), rr, cc, .5); lip = np.abs(x[:, 1] + .163 - 2.6 * x[:, 0] ** 2) - .023 * np.sqrt(np.clip(1 - (x[:, 0] / .068) ** 2, 0, 1)) + .006 * mid[k]; m = (lip < 0) & (x[:, 2] > .15); l2 = ramp("rosy", v + .22, rr, cc, .5); col[m] = .45 * col[m] + .55 * l2[m]
        elif name == "scarf": col = ramp("scarf", v + .04 - .30 * np.clip(big[k] * 2.2, 0, 1), rr, cc); dirt = ramp("coat", v, rr, cc); m = fbs(x, 5., 5., 5., 9.) > .17; col[m] = .5 * col[m] + .5 * dirt[m]
        elif name == "hood": col = ramp("hood", v + .02 + .10 * fbs(x, 5., 1.5, 5., 4.), rr, cc)
        elif name == "coat": col = ramp("coat", v + .02 + .10 * fbs(x, 6., 1.5, 6., 7.), rr, cc)
        elif name == "dark": m = b["n"][k] @ (R @ V(0, 0, 1)) < .15; col = ramp("dark", v, rr, cc); l2 = ramp("face", v - .10, rr, cc); col[m] = l2[m]
        else: col = ramp(name, v, rr, cc)
        out[k, :3] = col
    return out


def fill(img, ok, steps=6):
    img = img.copy(); ok = ok.copy()
    for _ in range(steps):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): s = np.roll(np.roll(ok, dy, 0), dx, 1) & ~ok; img[s] = np.roll(np.roll(img, dy, 0), dx, 1)[s]; ok |= s
    return img


def cook(clay, name, budget, side, step=.008):
    t = time.time(); v, f = mesh(clay, LO, HI, step); lab = islands(v, f); cnt = np.bincount(lab[f[:, 0]]); f = f[cnt[lab[f[:, 0]]] > 60]; use, inv = np.unique(f, return_inverse=True); v, f = v[use], inv.reshape(f.shape); hi = len(f); ops, bl = clay.done(); G = len(clay.groups)
    v, f = light(v, f, budget); v = v - grads(v, ops, bl, 0, G, .003) * np.clip(many(v, ops, bl, 0, G)[0], -.012, .012)[:, None]; fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); an = np.zeros_like(v); [np.add.at(an, f[:, i], fn) for i in range(3)]; an /= np.maximum(np.linalg.norm(an, axis=1, keepdims=True), 1e-12); n = grads(v, ops, bl, 0, G, .006); n[(n * an).sum(1) < .3] = an[(n * an).sum(1) < .3]
    m, f, uv, _ = unwrap(v, f, side, n); v, n = v[m], n[m]; b = bake(clay, v, n, f, uv, side, side); ok = b["tri"] >= 0; col = np.zeros((side, side, 4)); col[b["r"], b["c"]] = paint(clay, b)
    e1, e2 = v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]; d1, d2 = uv[f[:, 1]] - uv[f[:, 0]], uv[f[:, 2]] - uv[f[:, 0]]; D = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; D[abs(D) < 1e-14] = 1e-14; ft = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) / D[:, None]; ft /= np.maximum(np.linalg.norm(ft, axis=1, keepdims=True), 1e-12); T = np.zeros_like(v); sg = np.zeros(len(v)); [(np.add.at(T, f[:, i], ft), np.add.at(sg, f[:, i], np.sign(D))) for i in range(3)]; T -= n * (T * n).sum(1, keepdims=True); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-12); sg = np.where(sg < 0, -1., 1.)
    tr = b["tri"][b["r"], b["c"]]; tt = T[f[tr, 0]]; sn = b["sn"]; tt = tt - sn * (tt * sn).sum(1, keepdims=True); 
    # la base giusta per pixel: quella mescolata dai tre vertici, come fa il motore
    from sculpt_core import _raster
    _, bar = _raster(uv * side, f, side, side); w = np.clip(bar[b["r"], b["c"]], 0, 1); w /= w.sum(1, keepdims=True); tt = np.einsum("ij,ijk->ik", w, T[f[tr]]); ss = sg[f[tr, 0]]; bb = np.cross(sn, tt) * ss[:, None]; M = np.stack([tt, bb, sn], 2); nm = np.linalg.solve(M + np.eye(3) * 1e-6, b["n"][..., None])[..., 0]; nm = np.nan_to_num(nm / np.maximum(np.linalg.norm(nm, axis=1, keepdims=True), 1e-9)); nm[:, 2] = np.maximum(nm[:, 2], .05); N = np.zeros((side, side, 3)); N[..., 2] = 1; N[b["r"], b["c"]] = nm; N = fill(N, ok)
    Image.fromarray(np.clip(fill(col, ok), 0, 255).astype(np.uint8), "RGBA").save("out/%s.png" % name); Image.fromarray(np.clip(N * 127.5 + 127.5, 0, 255).round().astype(np.uint8)).save("out/%s_n.png" % name)
    np.concatenate([v, n]).astype("<f4").tofile("out/%s.bin" % name); uv.astype("<f4").tofile("out/%s.uv" % name); np.c_[T, sg].astype("<f4").tofile("out/%s.tan" % name); f[:, [0, 2, 1]].astype("<i4").tofile("out/%s.tri" % name)
    print(name, "fine", hi, "-> gioco", len(f), "triangoli,", len(v), "punti, foglio", side, "pieno al", round(100 * ok.mean()), "%", round(time.time() - t), "s", flush=True); return len(v)


if __name__ == "__main__":
    import os; os.makedirs("out", exist_ok=True); n = sys.argv[1]; P = dict(calma=calma, aperta=aperta)[n](); only = sys.argv[2:] or "bestia lui veste".split()
    for c, k, b, s in zip(P, ("bestia", "lui", "veste"), (6500, 3000, 4200), (1024, 768, 1024)):
        if k in only: cook(c, n + "_" + k, b, s)
