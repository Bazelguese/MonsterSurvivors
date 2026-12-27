"""I colori del Padrone: per ogni pixel del tessuto, che materia è, quanto è riparata e quanto sporge. Colori a gradini col
retino ben visibile, come L'ultimo domatore. Nel tessuto l'alfa dice il resto: 0 = occhio che brilla, HOLE = qui non c'è niente."""
import numpy as np
from numba import njit, prange

from sculpt_core import V, fbm, unit

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.
HOLE = 230


def scale(text): return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in text.split()], float)


PAL = dict(
    ash=scale("0a0809 1a1315 32282b 554a4b 82746e aea091 d6cbba"),
    night=scale("050607 0c0e10 16191c 24292c 383f42 525a5a"),
    rosy=scale("0a0707 1c1413 342825 52433c 756358 9a8879"),
    gum=scale("080606 171010 2b1f1b 46362f 65513f"),
    tooth=scale("3a2a1c 7b6847 b8a67c dccfa8 efe6c6"),
    tongue=scale("0c0607 1e1012 351f22 523437"),
    strap=scale("120a05 2a1a0b 4a3012 6f4b1c"),
    scarf=scale("1a0f06 3a2410 6a4517 98681f b8842c cf9f45"),
    coat=scale("0a0807 17130f 28211a 3b3228 53473a 6a5c4b"),
    hood=scale("090807 17130f 28211a 3d3329 54483a 6b5d4c"),
    horn=scale("060505 14100e 2a231d 4a3f34 75674f 9c8d6e"),
    face=scale("1c110c 3e291f 6b4a39 9a7159 c0957a dab79b ead0b4"),
    flush=scale("1c0e0b 451f19 7a3f33 a86454 c98a76 dfac96"),
    dull=scale("16120f 352c27 5c4e46 85756a a8988a c4b6a6"),
    lip=scale("1a0c0a 41211c 6d3d35 935c50 b07c6e"),
    hair=scale("0b0807 1c1613 352b25 564a40 7d7063 a69a8a"),
    rind=scale("2a1a12 5a4030 8c6a52 b8977c d8bea2"),
    dark=scale("020103 050308"),
)


@njit(parallel=True, cache=True)
def fbs(p, fx, fy, fz, s):
    """Rumore a macchie in ogni punto, con una grana diversa per ogni verso."""
    o = np.empty(len(p))
    for i in prange(len(p)): o[i] = fbm(p[i, 0] * fx + s, p[i, 1] * fy + s, p[i, 2] * fz - s)
    return o


def ramp(name, v, r, c, dither=.95):
    P = PAL[name]; return P[np.clip(np.round(np.clip(v, 0, 1) * (len(P) - 1) + (BAYER[r % 4, c % 4] - .47) * dither), 0, len(P) - 1).astype(int)]


def paint(clay, b):
    """La bestia e i vestiti: tono dalle pieghe e dagli spigoli, poi sporco, macchie e punte."""
    p, r, c = b["p"], b["r"], b["c"]; at, R, size = clay.frame; q = (p - at) @ R / size; ao, cv = b["ao"], np.clip(b["cv"] / 60, -1, 1); out = np.zeros((len(p), 4)); out[:, 3] = 255; big, mid = fbs(q, 3., 3., 3., 1.), fbs(q, 11., 11., 11., 5.); v0 = .56 + .16 * big + .14 * mid + .30 * np.clip(cv, -.8, .6) - .62 * (1 - ao)
    for g, name in enumerate(clay.groups):
        k = b["mat"] == g
        if not k.any(): continue
        v, x, rr, cc = v0[k].copy(), q[k], r[k], c[k]
        if name == "skin":
            back = np.clip((-.02 - x[:, 2] + .30 * big[k] + .35 * np.clip(x[:, 1] - .02, -.2, .2)) / .22, 0, 1); col = ramp("ash", v + .06, rr, cc); n = ramp("night", v - .02 + .10 * fbs(x, 40., 6., 8., 3.), rr, cc); m = back > BAYER[rr % 4, cc % 4] * .9 + .05; col[m] = n[m]
            gd = np.minimum(b["g"][k][:, 1], b["g"][k][:, 2]) / size; e = np.min([np.linalg.norm(p[k] - o, axis=1) for o, _, _ in clay.eyes], 0) / size; red = np.clip(1 - gd / .030, 0, 1) + .9 * np.clip(1 - abs(e - .052) / .020, 0, 1); m = red > .30 + BAYER[rr % 4, cc % 4] * .6; ro = ramp("rosy", v - .06, rr, cc); col[m] = ro[m]
            tip = (x[:, 2] > 1.045 + .02 * mid[k]) & (x[:, 1] > -.105); nn = ramp("night", v + .02 + .10 * fbs(x, 70., 70., 70., 0.), rr, cc); col[tip] = nn[tip]
        elif name == "tooth": gd = b["g"][k][:, 1] / size; col = ramp("tooth", v + .22 - .42 * np.clip(1 - gd / .030, 0, 1) - .14 * np.clip((.55 - x[:, 2]) / .5, 0, 1) + .12 * fbs(x, 50., 8., 50., 2.), rr, cc)
        elif name == "eye":
            col = np.zeros((k.sum(), 3)); w = p[k]; ds = np.array([np.linalg.norm(w - o, axis=1) for o, _, _ in clay.eyes]).argmin(0); ang = np.empty(len(w))
            for i, (o, ax, _) in enumerate(clay.eyes): s = ds == i; u = w[s] - o; ang[s] = np.degrees(np.arccos(np.clip(u @ unit(ax) / np.maximum(np.linalg.norm(u, axis=1), 1e-9), -1, 1)))
            kk = np.clip(ang / 60 + .10 * mid[k], 0, 1)[:, None]; col[:] = (1 - kk) * [255, 70, 36] + kk * [120, 8, 10]; col[(ang > 25) & (ang < 29)] = (120, 10, 10); col[ang < 10] = (24, 0, 3)
            out[k, 3] = 0
        elif name == "scarf": col = ramp("scarf", v + .04 - .30 * np.clip(big[k] * 2.2, 0, 1), rr, cc); dirt = ramp("coat", v, rr, cc); m = fbs(x, 5., 5., 5., 9.) > .17; col[m] = .5 * col[m] + .5 * dirt[m]
        elif name == "hood": col = ramp("hood", v + .02 + .10 * fbs(x, 5., 1.5, 5., 4.), rr, cc)
        elif name == "coat": col = ramp("coat", v + .02 + .10 * fbs(x, 6., 1.5, 6., 7.), rr, cc)
        else: col = ramp(name, v, rr, cc)
        out[k, :3] = col
    return out


def limb_paint(clay, b):
    """Pelle pelata: grigia, scura sul dorso e in punta, consumata sulle nocche e sui gomiti."""
    p, r, c = b["p"], b["r"], b["c"]; ao, cv = b["ao"], np.clip(b["cv"] / 60, -1, 1); out = np.zeros((len(p), 4)); out[:, 3] = 255; big, mid = fbs(p, 3., 3., 3., 1.), fbs(p, 11., 11., 11., 5.); v = .56 + .16 * big + .14 * mid + .34 * np.clip(cv, -.8, .6) - .62 * (1 - ao); by = BAYER[r % 4, c % 4]
    out[:, :3] = ramp("ash", v + .02, r, c); f = clay.dark(p) + .30 * big + .12 * mid; m = f > .25 + .5 * by; out[m, :3] = ramp("night", v[m] + .06 + .10 * fbs(p[m], 40., 9., 40., 3.), r[m], c[m]); m = (np.clip(cv, 0, 1) + .5 * mid > .42 + .5 * by) & (f < .7); out[m, :3] = ramp("rosy", v[m] + .04, r[m], c[m]); m = b["mat"] == 1; out[m, :3] = ramp("horn", v[m] + .10 + .16 * fbs(p[m], 60., 14., 60., 3.), r[m], c[m]); return out


def fill(img, ok, steps=6):
    img = img.copy(); ok = ok.copy()
    for _ in range(steps):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): s = np.roll(np.roll(ok, dy, 0), dx, 1) & ~ok; img[s] = np.roll(np.roll(img, dy, 0), dx, 1)[s]; ok |= s
    return img
