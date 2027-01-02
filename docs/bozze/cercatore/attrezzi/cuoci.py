"""Dalla scultura al modello leggero dipinto: python3 cuoci.py a b c [bozza]"""
import sys
from corpo import *
from padrone_shape import geometry, corners, sheet_side, fill, richer
from padrone_paint import fbs, scale, BAYER, PAL as OLD
import model_core as mc
from PIL import Image
OUT = "/tmp/claude-0/s/012365472080/scratchpad/cer/"
PAL = dict(
    pelle=scale("0b0b09 1c1c17 37372c 5a5a47 838068 aaa386 d0c6a6"),
    tesa=scale("100e0f 2b2422 564a44 83766a aa9d88 c6bca0 dcd6bb"),
    terra=scale("070706 131310 25241c 3b392d 575240 777058"),
    rossa=scale("0e0807 2a1512 54302a 7f5045 a87565 c59c86"),
    viola=scale("0a080b 1e1720 3b2f3c 5f4e5b 877480 ab9a9d"),
    rag=scale("060608 101116 1d1f27 2e313b 444853 626671"), belt=OLD["strap"], nail=OLD["horn"], tooth=OLD["tooth"], buio=scale("020203 040305 080609 0e0a0d"))
SOTTO = 6800


def tono(n, v, r, c, d=.26): P = PAL[n]; return P[np.clip(np.round(np.clip(v, 0, 1) * (len(P) - 1) + (BAYER[r % 4, c % 4] - .47) * d), 0, len(P) - 1).astype(int)]


def dipingi(c, b, name):
    p, r, cc = b["p"], b["r"], b["c"]; ao, cv = b["ao"], np.clip(b["cv"] / 60, -1, 1); by = BAYER[r % 4, cc % 4]; big, mid, small = fbs(p, 2.2, 2.2, 2.2, 1.), fbs(p, 9., 9., 9., 5.), fbs(p, 30., 30., 30., 3.)
    out = np.zeros((len(p), 4)); out[:, 3] = 255; v = .60 + .18 * big + .12 * mid + .30 * np.clip(cv, -.8, .7) - .66 * (1 - ao)
    # le fibre sotto la pelle, per il lungo di ogni osso
    for a, e, w in c.bones:
        if np.linalg.norm(e - a) < .3: continue
        ax = unit(e - a); s = (p - a) @ ax; t = s / np.linalg.norm(e - a); off = p - a - s[:, None] * ax; m = (t > .02) & (t < .98) & (np.linalg.norm(off, axis=1) < w * 1.15); x = unit(np.cross(ax, V(.2, .1, 1))); y = np.cross(ax, x); g = np.arctan2(off @ y, off @ x)
        line = np.abs(np.sin(g * 2.5 + 1.6 * fbs(p, 2., 2., 2., w * 40) * 3 + t * 1.1)); v += m * np.sin(np.pi * np.clip(t, 0, 1)) ** .5 * (.10 * (line > .55) - .20 * (line < .16))
    col = tono("pelle", v, r, cc)
    def mescola(m, n, dv=0.): k = m > by * .16 + .42; col[k] = tono(n, v[k] + dv, r[k], cc[k])
    mescola(np.clip((.42 - big * .9) * 0 + (-b["n"][:, 2] * .30 + .55 * big + .20 * (b["n"][:, 1] < -.2)), 0, 1), "viola", .0)
    j = np.min([np.linalg.norm(p - q, axis=1) / w for q, w in c.joints], 0); mescola(np.clip(1.15 - j, 0, 1) * (.75 + .5 * mid) * np.clip(cv * 1.5 + .75, 0, 1), "rossa", .05)
    knob = np.min([np.linalg.norm(p - q, axis=1) / w for q, w in c.knobs], 0); m = (knob < .95) & (b["mat"] == 0); col[m] = tono("pelle", v[m] + .20, r[m], cc[m]); m = (knob >= .95) & (knob < 1.35) & (b["mat"] == 0); col[m] = tono("viola", v[m] - .10, r[m], cc[m])
    ends = np.min([np.clip(((p - a) @ unit(e - a)) / np.linalg.norm(e - a), 0, 1.3) * (np.linalg.norm(p - a, axis=1) < 1.35 * np.linalg.norm(e - a)) * -1 for a, e in c.limbs], 0); mescola(np.clip((-ends - .42) * 1.15 + .35 * mid, 0, .97), "terra", .08)      # mani e piedi sporchi di terra
    if name == "b":
        f, F, K = c.face_at; u = (p - f) @ F / K; fd = np.sqrt((u[:, 0] / .30) ** 2 + ((u[:, 1] + .10) / .50) ** 2); lit = np.clip(1.5 - fd, 0, 1)
        belly = np.minimum(np.clip((p[:, 2] + .12 - .25 * (p[:, 1] > 1.5) + .10 * mid) / .3, 0, 1), np.clip((1.78 - p[:, 1] + .12 * big) / .15, 0, 1)); k = (belly > by * .16 + .42) & ~on_limb(c, p) & (b["mat"] == 0)
        low = np.clip((.62 - p[:, 1] + .30 * big) / .5, 0, 1); t = v + .06 + .12 * lit * np.clip(cv + .4, 0, 1) - .14 * np.clip(fd - 1.5, 0, 1) - .30 * low; col[k] = tono("tesa", t[k], r[k], cc[k]); m = k & (low + .25 * mid > by * .2 + .62); col[m] = tono("terra", v[m] + .05, r[m], cc[m])
        # niente buchi: la pelle passa sopra. Nelle orbite traspare il rosso, sulla bocca il telo si tende e fa pieghe
        e = np.min([np.linalg.norm(((p - q) @ F)[:, :2] / [1.45, 1.], axis=1) for q in c.eyes], 0); fr = u[:, 2] > .05; near = np.clip(1 - e / .135, 0, 1); m = k & fr & (near > 0); w = v + .02 - .75 * near; col[m] = tono("tesa", w[m], r[m], cc[m]); red = scale("2a0c0a 5c140e 96200f d23416"); g = np.clip((.088 - e) / .088, 0, 1); m = k & fr & (g > by * .25 + .08); col[m] = red[np.clip((g[m] * 4 + by[m] * .7 - .35).astype(int), 0, 3)]
        mx, my = u[:, 0] / .082, (u[:, 1] + .262) / .135; mo = np.sqrt(mx ** 2 + my ** 2); m = k & fr & (mo < 1.12); pull = np.abs(np.sin(mx * 5.5 + 1.3 * np.sin(my * 2.2) + 1.2 * mid)); w = .40 + .10 * (pull > .75) - .07 * (pull < .26) - .12 * np.clip(1 - mo, 0, 1) - .22 * np.exp(-((mo - .95) / .16) ** 2) * (my > -.2); col[m] = tono("tesa", w[m], r[m], cc[m])
        ray = np.abs(np.sin(np.arctan2(u[:, 0], u[:, 1] + .10) * 9 + 2.5 * big)); m = k & (fd > 1.05) & (fd < 2.1) & (ray < .13 * np.clip(2.2 - fd, 0, 1)); w = v - .26; col[m] = tono("tesa", w[m], r[m], cc[m])
        vein = np.abs(fbs(p, 3.2, 3.2, 3.2, 11.)); m = k & (vein < .010 + .006 * by) & (fd > 1.02); col[m] = col[m] * [.62, .60, .78]
    else:
        vein = np.abs(fbs(p, 4., 4., 4., 11.)); m = (vein < .007) & (ao > .75) & (b["mat"] == 0) & (big > 0); col[m] = col[m] * [.74, .74, .86]
    for at, R, M in c.hollow:      # dentro è buio, e il bordo è pelle secca più scura
        d = np.linalg.norm(((p - at) @ M) / R, axis=1); m = (d < 1.0 - .10 * by) & (b["sn"] @ np.array([0, 0, 1.]) > -2); neckd = np.min([np.min(np.linalg.norm(p[:, None] - q[None, -14:], axis=2) - Rr[None, -14:], 1) for q, Rr in c.necks], 0) if m.any() else 0
        inside = m & (neckd > .012); col[inside] = tono("buio", v[inside] - .1, r[inside], cc[inside]); m2 = m & ~inside; col[m2] = tono("viola", v[m2] - .40 * np.clip(1.15 - d[m2], 0, 1), r[m2], cc[m2]); m3 = (d >= .9) & (d < 1.32) & (np.random.default_rng(1).random(len(p)) < 2) & ~inside & (d < 1.12 + .2 * mid); k3 = m3 & (by < .55); col[k3] = tono("rossa", v[k3] - .06, r[k3], cc[k3])
    for g, n in ((1, "nail"), (2, "rag"), (3, "belt"), (5, "tooth")):
        k = b["mat"] == g; w = v[k] + (.10 * fbs(p[k], 40., 6., 40., 2.) if g != 2 else -.02 + .16 * fbs(p[k], 14., 1.5, 14., 2.)); col[k] = tono(n, w, r[k], cc[k])
    out[:, :3] = col; k = b["mat"] == 4; e = np.min([np.linalg.norm(p - q, axis=1) for q in c.eyes], 0)
    if name == "b": f, F, K = c.face_at; e = np.min([np.linalg.norm(((p - q) @ F)[:, :2] / [1.35, 1.], axis=1) for q in c.eyes], 0); out[k, :3] = (150, 32, 15); k = (e < .026) & (((p - f) @ F)[:, 2] > 0)
    out[k, :3] = np.where((e[k] < .5)[:, None], (255, 58, 30), (150, 10, 10)); out[k, 3] = 0; return out


def on_limb(c, p):
    o = np.zeros(len(p), bool)
    for a, e, w in c.bones: t = np.clip(((p - a) @ (e - a)) / ((e - a) @ (e - a)), 0, 1); o |= np.linalg.norm(p - a - t[:, None] * (e - a), axis=1) < w
    return o


def cuoci(name, quick=False):
    c = BODIES[name](); v, f = mesh(geometry(c, []), (-2, -.15, -1.7), (2, 4.3, 2.1), .020 if quick else .013)
    import scipy.sparse as sp
    lab = islands(v, f); f = f[np.bincount(lab[f[:, 0]])[lab[f[:, 0]]] > 300]; use, inv = np.unique(f, return_inverse=True); v, f = light(v[use], inv.reshape(f.shape), SOTTO); v, n, f = corners(v, f, 40)
    side = sheet_side(v, f, 95 if quick else 150); m, f, uv, _ = unwrap(v, f, side, n, 2); v, n = v[m], n[m]; b = bake(c, v, n, f, uv, side, side, .06); richer(b)
    sheet = np.zeros((side, side, 4)); sheet[b["r"], b["c"]] = dipingi(c, b, name); sheet = np.clip(fill(sheet, b["tri"] >= 0), 0, 255).astype(np.uint8); q = object.__new__(mc.Model)
    q.pos, q.normal, q.uv, q.tris, q.names, q.parents, q.rest = v, n, uv, f, ["root"], [-1], np.zeros((1, 3)); q.joints = np.zeros((len(v), 4), int); q.amounts = np.tile([1., 0, 0, 0], (len(v), 1)); Image.fromarray(sheet).save(OUT + "corpo_%s.png" % name); mc.write_glb(OUT + "corpo_%s.glb" % name, q, open(OUT + "corpo_%s.png" % name, "rb").read(), {}, 30, skinned=False)
    print(name, len(f), "triangoli, foglio", side)


if __name__ == "__main__":
    for n in sys.argv[1:]:
        if n != "bozza": cuoci(n, "bozza" in sys.argv)
