"""Attrezzi della seconda famiglia: niente sangue, niente carne. Muschio, cera, porcellana, legno dipinto, stoffa."""
from kit import *
PAL.update(moss=hexes("0a0f0a 151e15 263124 3c4a36 5b6950 858f74"), grey=hexes("0b0c0d 1b1c1e 333335 535251 7d7a75 aca79e"), wax=hexes("2a231c 574b3b 8b7d68 b8aa8e d6caae ede4ce"), porcelain=hexes("26242b 4f4c56 85818a b8b3b6 dedad6 f5f2ea"),
    rose=hexes("150b0d 30191d 552e32 80494b a96f6c cc9d95"), ink=hexes("020204 07080c 0e1118 191f2a 2a3442 465667"), wood=hexes("130b06 2b1a0e 4c301b 75502f a27a4d caa678"), cream=hexes("2b2219 56473a 8d7a63 bba98a dccdac efe5cb"), wine=hexes("14060a 300c14 551622 7c2632 9d4146 bb6a66"),
    sage=hexes("0b100e 1b2622 33443c 53675a 7a8c7a a5b29d"), navy=hexes("080b12 141b2b 273349 41506a 66768e 95a2b2"), mustard=hexes("150f05 35280d 5e481a 8c6e2d b5954a d3ba7a"))
def two(paint_a, paint_b, test):
    def f(t): return np.where(test(t)[:, None], paint_a(t), paint_b(t))
    return f
def mossy(under, much=.0):
    """Muschio dove ci cade la luce."""
    m = plain("moss", .02, 1.0, (30, 30, 30), .25, .06)
    return lambda t: np.where((t["n"][:, 1] * .55 + noise(t["p"] * 6, 81) + .25 * (t["mid"] - .5) > .86 - much)[:, None], m(t), under(t))
def lamp(rgb, soft=.0):
    def f(t): v = t["v"][:, None]; return V(*rgb) * (1.0 - soft * v), np.ones(len(t["v"]), bool)
    return f
def flamep(t):
    v = t["v"][:, None]; col = np.where(v < .35, V(255, 226, 150), np.where(v < .72, V(255, 178, 74), V(236, 104, 40))); return col, np.ones(len(v), bool)
def chipped(pal, under="wood", much=.30):
    """Vernice vecchia che si scrosta sul legno."""
    def f(t):
        n = noise(t["p"] * 17, 91) * .7 + noise(t["p"] * 48, 92) * .3; col = ramp(PAL[pal], t["base"] * .95 + .04 - .15 * (np.abs(noise(t["p"] * V(9, 34, 9), 93) - .5) < .025), t["r"], t["c"]); w = ramp(PAL[under], t["base"] * .9 + .3 * (noise(t["p"] * V(50, 6, 50), 94) - .5), t["r"], t["c"]); return np.where((n < much)[:, None], w, col)
    return f
COMMON.update(flame=flamep, lampwarm=lamp((255, 196, 112)), wood=plain("wood", -.02, 1., (50, 7, 50), .25, .05), moss=plain("moss"), inkcloth=cloth("ink", "ink", .02), blackin=lambda t: np.tile(V(4, 4, 7), (len(t["v"]), 1)))
def mask_paint(mouth):
    """Un volto uguale per tutti: due orbite, un puntino rosso, la bocca."""
    def f(t):
        u, v = t["u"] - .5, t["v"]; col = ramp(PAL["porcelain"], t["base"] * .60 + .27 + .10 * smooth(.3, 0, np.abs(u)), t["r"], t["c"])
        crack = (np.abs(noise(np.stack([u * 9 + t["part"] * 3.1, v * 9, v * 0], 1), 21) - .5) < .006); col = np.where(crack[:, None], col * .45, col)
        eye = ((np.abs(u) - .185) / .098) ** 2 + ((v - .425) / .064) ** 2; brow = ((np.abs(u) - .185) / .15) ** 2 + ((v - .41) / .10) ** 2; col = col * (1 - .45 * np.exp(-brow * 1.1))[:, None]; col = np.where((eye < 1)[:, None], V(5, 4, 8), col)
        nose = np.exp(-(u / .05) ** 2 - ((v - .60) / .022) ** 2) * .35; col = col * (1 - nose)[:, None]
        if mouth == "shut": m = np.abs(v - .755 + .9 * u * u) < .009 + .010 * np.exp(-(u / .06) ** 2); m &= np.abs(u) < .135
        else: m = (u / .10) ** 2 + ((v - .785) / .135) ** 2 < 1
        col = np.where(m[:, None], V(9, 6, 10), col); lit = ((np.abs(u) - .185) / .021) ** 2 + ((v - .43) / .016) ** 2 < 1; col = np.where(lit[:, None], V(255, 44, 26), col); return col, lit
    return f
COMMON.update(mask_shut=mask_paint("shut"), mask_open=mask_paint("open"), maskin=lambda t: ramp(PAL["grey"], t["base"] * .5, t["r"], t["c"]))
def mask(self, c, R, k, paint="mask_shut"):
    """Maschera ovale, alta k: c = centro, R = come e' girata (guarda +z)."""
    g = []
    for v in [0, .035, .11, .22, .34, .46, .58, .70, .82, .92, 1]:
        w = np.sqrt(max(1 - ((v - .44) / (.445 if v < .44 else .57)) ** 2, 0)) * .37 * (1 - .20 * v ** 3) + .012; row = []
        for u in np.linspace(-1, 1, 9): x = u * w; z = .20 * (1 - u * u) ** .8 * np.sin(np.pi * np.clip(v * .92 + .05, 0, 1)) ** .7 + .050 * np.exp(-(u / .22) ** 2 - ((v - .53) / .10) ** 2) - .025 * np.exp(-((abs(u) - .42) / .2) ** 2 - ((v - .42) / .07) ** 2); row.append(V(*c) + R @ (V(x, .5 - v, z) * k))
        g.append(row)
    self.both("mask", g, paint, "maskin", density=1.15)
Draft.mask = mask
def candle(self, c, h, r, lit=True, lean=(0, 0, 0), paint="waxc", fl=1.0):
    c, top = V(*c), V(*c) + V(0, h, 0) + V(*lean); self.tube("candle", [c - V(0, .05, 0), (c + top) / 2, top, top + V(0, .001, 0)], [r * 1.25, r, r * 1.06, r * .3], 7, paint, bump=.12, seed=int(abs(c[0]) * 999)); self.tube("wick", [top, top + V(0, r * .9, 0)], r * .12, 4, "void")
    if lit: b = top + V(0, r * .7, 0); s = r * fl; self.tube("flame", [b, b + V(0, s * .8, 0), b + V(0, s * 1.8, 0), b + V(s * .15, s * 3.4, 0)], [s * .22, s * .48, s * .34, .002], 7, "flame")
Draft.candle = candle
