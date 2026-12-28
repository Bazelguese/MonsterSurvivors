"""L'habitat dell'Acqua: una grotta allagata col tetto crollato. Da lì entrano la luna e la cascata. Ci si muove
sulle pietre consumate; la casa è un tronco cavo mezzo sommerso, imbottito di muschio; sulla mensola a destra si
mangia (i gusci vuoti restano lì). Ninfee, canne e alghe che fanno luce. L'acqua è a quota zero."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise, curve

STONES = [(-3.7, -2.3, .85), (-1.9, -1.5, .7), (-.1, -2.5, .95), (1.75, -1.7, .7), (3.3, -2.6, .75)]
LOG, TABLE, FALL = V(-6.0, .35, -2.7), V(6.5, .42, -2.9), V(1.9, 0, -7.0)


def make():
    s = Set((-13, -2.2, -11), (13, 9.4, 5.2), .115, 9); p = s.p; g = s.rng
    s.fill("rock", np.full(s.shape, -3.))
    s.ball("rock", (0, 1.4, -2.4), (9.2, 4.7, 6.0), .9, True, .5, .42, 11); s.ball("rock", (0, 1.8, 5.0), (12, 5.6, 5.6), .9, True, .3, .4, 12)
    s.ball("rock", (1.6, 6.2, -5.0), (3.3, 3.6, 2.6), .8, True, .45, .6, 13); s.ball("rock", (1.2, 9.6, -4.6), (3.6, 3.0, 3.0), .8, True, .3, .6, 14)
    s.ball("rock", (1.9, 6.4, -8.0), (2.5, 4.2, 1.9), .6, True, .3, .7, 16)
    s.tube("rock", [(-8, .9, -4.6), (-10.4, 1.4, -6.6), (-12, 2.6, -9)], [1.4, 1.1, 1.0], .5, True, .2, .9, 15)
    # Le rive: mensole consumate, a gradini
    s.ball("rock", (-7.6, -.75, -2.6), (3.2, 1.15, 2.7), .3, False, .14, 1., 20); s.ball("rock", (6.9, -.62, -3.3), (2.7, 1.25, 2.1), .3, False, .14, 1., 21); s.ball("rock", (8.8, -.4, -.6), (2.3, 1.3, 2.4), .3, False, .2, .9, 22)
    s.ball("rock", (-9.4, -.3, .6), (2.5, 1.5, 2.2), .3, False, .2, .9, 23); s.ball("rock", (FALL[0], 2.6, -9.0), (2.9, 1.0, 1.7), .3, False, .2, 1., 24); s.ball("rock", (-2.6, -.8, -7.4), (2.8, 1.7, 1.5), .3, False, .25, .9, 25)
    top = np.minimum(p[1] - .34 - .05 * noise(p, (1.2, 0, 1.2), 26), 9); shore = (np.abs(p[0]) > 4.6) & (p[2] > -5.6) & (p[1] > .2) & (p[1] < 1.2) & (p[2] < 1.4); f = s.field["rock"]; f[shore & (p[1] < .8)] = np.maximum(f, top)[shore & (p[1] < .8)]
    for x, z, r in STONES: s.ball("rock", (x, -.42, z), (r * 1.15, .68, r), .12, False, .06, 1.6, int(x * 9) + 40)
    f = s.field["rock"]; flat = p[1] - .17 - .02 * noise(p, (2, 0, 2), 27); near = np.min([np.hypot(p[0] - x, p[2] - z) - r * 1.3 for x, z, r in STONES], 0) < 0; f[near & (p[1] < 1.)] = np.maximum(f, flat)[near & (p[1] < 1.)]
    layers = np.clip((p[1] - .5) * 1.5, 0, 1); s.rough("rock", .20, (.7, 2.6, .7), 30, layers); s.rough("rock", .10, 2.0, 31, layers)
    s.field["rock"] = np.maximum(s.field["rock"], -(p[1] + 1.6) - 0 * p[1] - 9)
    # Stalattiti e spuntoni
    for x, y, z, h in ((-4.6, 5.0, -4.4, 1.7), (-3.9, 5.2, -4.9, 1.0), (-6.6, 4.4, -2.2, 1.2), (5.6, 5.0, -4.4, 1.5), (6.4, 4.8, -3.6, .9), (-1.9, 5.4, -5.6, 1.1), (7.6, 4.2, -1.4, 1.3), (-8.0, 3.8, -.6, 1.0)): s.tube("rock", [(x, y + .8, z), (x, y - h * .5, z), (x + .05, y - h, z)], [.5, .22, .03], .3, False, .05, 2., 33)
    # Il tronco cavo, mezzo in acqua: qui dorme
    a, b = LOG + V(-2.2, .55, -2.0), LOG + V(.35, .42, .95); d = unit(b - a)
    s.tube("bark", [a, (a + b) / 2 + V(0, .1, 0), b], [1.12, 1.1, 1.2], .1, False, .07, (3, 3, 3), 50); s.tube("bark", [a + d * .5, (a + b) / 2 + V(0, .14, .05), b + d * .6], [.8, .84, .98], .08, True, .04, 3., 51)
    s.ball("bark", b + V(.35, .95, .75), (1.1, .95, .9), .1, True, .06, 2., 52)
    for q, r in (((-1.7, 1.45, -1.3), .3), ((-.9, 1.6, -.5), .2)): s.tube("bark", [LOG + V(*q), LOG + V(q[0] - .3, q[1] + .7, q[2] + .1), LOG + V(q[0] - .1, q[1] + 1.3, q[2] + .3)], [r, r * .7, r * .3], .1, False, .03, 3., 53)
    # Le radici del grande albero di sopra scendono fino all'acqua
    def root(pts, r): s.tube("bark", pts, [r, r * .85, r * .6, r * .3], .15, False, .05, 2.6, 54, n=16)
    root([(5.0, 9.6, -5.4), (5.6, 6.0, -5.2), (4.7, 3.0, -4.9), (4.2, -.8, -4.4)], .42); root([(5.4, 9.6, -4.8), (6.4, 5.8, -4.2), (6.9, 2.8, -4.0), (7.6, -.6, -4.4)], .36); root([(4.8, 9.6, -5.8), (4.0, 6.4, -6.2), (3.9, 3.0, -6.2), (3.5, -.8, -5.7)], .26); root([(-2.0, 9.6, -5.4), (-2.3, 6.6, -5.6), (-2.9, 3.6, -5.9), (-3.0, -.8, -5.6)], .24)
    root([(9.4, 7.2, 2.6), (8.2, 4.6, 2.4), (8.4, 2.2, 1.9), (7.4, -.6, 1.7)], .46)
    y = lambda x, z, t=1.7, a=None: s.floor(x, z, t, a)
    moss = [hexa(c) for c in ("68805a", "54694c", "7f9468", "465c4c")]
    # Il letto di muschio, con le uova di rana e le bolle
    bed = LOG + V(.35, 0, .95); base = y(bed[0], bed[2], .9)
    for i in range(34): a2 = i * 2.4; r = .13 * np.sqrt(i); c = bed + V(np.cos(a2) * r * 1.15, 0, np.sin(a2) * r * .8); s.lump("moss", (c[0], base + .1 + .1 * np.sin(i * 1.7) + .16 * (r > .6), c[2]), g.uniform(.15, .24), moss[i % 4], .7, seed=200 + i)
    for i in range(26): a2 = g.uniform(0, 6.3); c = bed + V(np.cos(a2) * .85, base + .2, np.sin(a2) * .62); s.blade("leaf", c, c + V(np.cos(a2) * .28, g.uniform(.2, .5), np.sin(a2) * .2), .035, moss[i % 4] * 1.15, .05)
    # Muschio, felci e canne
    for i in range(150):
        x, z = g.uniform(-9.5, 9.5), g.uniform(-6.6, 1.4); h = y(x, z, 2.4)
        if h < .16 or np.hypot(x - bed[0], z - bed[2]) < 1. or np.hypot(x - TABLE[0], z - TABLE[2]) < .9: continue
        s.lump("moss", (x, h, z), g.uniform(.12, .34), moss[i % 4] * g.uniform(.75, 1.05), .35, seed=300 + i)
        if i % 3 == 0:
            for k in range(4): a2 = g.uniform(0, 6.3); s.blade("leaf", (x, h, z), (x + np.cos(a2) * .25, h + g.uniform(.25, .55), z + np.sin(a2) * .25), .03, moss[i % 4] * 1.1, .06)
    for x, z, n, l in ((-8.6, -4.2, 7, 1.5), (-9.0, -1.0, 6, 1.3), (7.7, -4.9, 7, 1.5), (8.6, -2.2, 6, 1.3), (-3.6, -6.6, 6, 1.2), (8.9, .6, 6, 1.4), (-4.9, -4.9, 5, 1.0), (-9.6, 1.4, 6, 1.5)):
        h = y(x, z, 2.4)
        for k in range(n): a2 = 2 * np.pi * k / n + g.uniform(-.3, .3); s.fern("leaf", (x, h, z), (np.cos(a2), 0, np.sin(a2)), l * g.uniform(.75, 1.1), hexa(("56785a", "466654", "708c64")[k % 3]), 8, .32)
    for cx, cz, n in ((-7.9, 1.1, 22), (9.5, -.5, 24), (-1.2, -5.7, 14), (4.6, -5.3, 10)):
        for k in range(n):
            x, z = cx + g.normal(0, .55), cz + g.normal(0, .35); t = g.uniform(1.1, 2.3) * (1 if cz > -1 else .8); lean = g.normal(0, .16)
            s.blade("leaf", (x, -.3, z), (x + lean * t, t, z + g.normal(0, .1)), .045, hexa(("64755a", "50665a", "7f8862")[k % 3]) * g.uniform(.8, 1.1), .0)
            if k % 4 == 0: q = V(x + lean * t * .9, t * .98, z); s.prism("bits", q, q + V(lean * .3, .42, 0), .075, hexa("6b4630"), 0., 6, .1)
    # Ninfee, e i loro fiori accesi
    for i, (x, z, r) in enumerate(((-2.9, -.2, .5), (-2.2, .35, .34), (.9, -.3, .55), (1.7, .35, .36), (2.7, -.5, .42), (-.9, -3.9, .45), (1.4, -3.8, .5), (-4.7, -.9, .4), (4.5, -1.2, .45), (.1, .9, .4), (-1.0, .5, .3), (-.6, -.3, .3))):
        m = 11; turn = i * 1.3; P = [V(x + np.cos(turn + 5.7 * k / m) * r, .045 + .03 * (k % 2), z + np.sin(turn + 5.7 * k / m) * r) for k in range(m + 1)]
        for k in range(m): s.tri("leaf", V(x, .03, z), P[k + 1], P[k], hexa("4a7362" if k % 2 else "588470"), 0., True)
        if i % 3 == 0:
            for ring, (n, l, up, c) in enumerate(((7, .3, .10, "e8b8d8"), (6, .24, .22, "f8dcec"), (4, .15, .28, "fff2c0"))):
                for k in range(n): a2 = 2 * np.pi * k / n + ring * .4; w = V(np.cos(a2), 0, np.sin(a2)); o = V(x, .06, z); e = np.cross(w, V(0, 1, 0)) * l * .32; s.tri("petal", o, o + w * l * .6 + e + V(0, up * .7, 0), o + w * l + V(0, up, 0), hexa(c), .25, True); s.tri("petal", o, o + w * l + V(0, up, 0), o + w * l * .6 - e + V(0, up * .7, 0), hexa(c) * .9, .25, True)
    # Dove mangia: conchiglie aperte, una pila di gusci, una ancora chiusa
    h = y(TABLE[0], TABLE[2], 1.4)
    def shell(c, r, turn, tilt, color):
        ax, up = V(np.cos(turn), 0, np.sin(turn)), unit(V(np.sin(turn) * tilt, 1, -np.cos(turn) * tilt)); side = np.cross(up, ax); m = 7; rim = [c + (ax * np.cos(t) * r + side * np.sin(t) * r * .8) + up * (.10 * r + .05 * r * (k % 2)) for k, t in enumerate(np.linspace(-1.9, 1.9, m))]; deep = c + ax * r * .2 - up * r * .28; back = c - ax * r * .55
        for k in range(m - 1): s.tri("shell", deep, rim[k], rim[k + 1], hexa("f0e4ea") * (.72 + .12 * (k % 2)), 0., False); s.tri("shell", deep, rim[k + 1], rim[k], color * (.8 + .2 * (k % 2)), 0.)
        for q in (rim[0], rim[-1]): s.tri("shell", deep, back, q, color * .8, 0., True)
    for i in range(16): a2 = i * 2.4; r = .17 * np.sqrt(i); c = TABLE + V(np.cos(a2) * r * 1.5, 0, np.sin(a2) * r); shell(V(c[0], h + .1 + .12 * max(0, 3 - i // 3) * .5, c[2]), g.uniform(.17, .27), a2 * 1.7, g.uniform(-.7, .7), hexa(("5c7f96", "7a6a92", "4a8a8a")[i % 3]))
    s.lump("shell", TABLE + V(-.7, h - TABLE[1] + .14, .75), (.26, .2, .2), hexa("6a90a8"), .75, seed=400)
    # Alghe che fanno luce, sulla linea dell'acqua; e girini di luce sotto la cascata
    for i in range(130):
        a2 = g.uniform(0, 6.3); d2 = V(np.cos(a2), 0, np.sin(a2)); c0 = V(g.uniform(-7, 7), .12, g.uniform(-6.5, .5)); step = next((t for t in np.arange(.1, 5, .1) if s.at(s.field["rock"], [c0 + d2 * t])[0] < 0), None)
        if s.at(s.field["rock"], [c0])[0] < .1 or step is None: continue
        q = c0 + d2 * step; s.lump("glow", (q[0], g.uniform(.03, .22), q[2]), g.uniform(.03, .075), hexa("4fe0c8" if i % 3 else "8ff0ff"), .8, .7, seed=500 + i)
    # Rampicanti dal tetto
    for i in range(26):
        x = 1.5 + np.cos(i * .97) * g.uniform(2.4, 3.6); z = -4.7 + np.sin(i * .97) * g.uniform(1.4, 2.4); t = g.uniform(4.4, 6.2); l = g.uniform(1.0, 2.8); n = int(l / .22); col = hexa(("567455", "48604c", "68845e")[i % 3])
        for k in range(n): q = V(x + .06 * np.sin(k * .8 + i), t - k * .22, z); s.blade("leaf", q, q - V(.01, .24, 0), .012, col * .7); s.leaf("leaf", q, (np.cos(k * 2.1), -.5, np.sin(k * 2.1)), .2, .07, col * g.uniform(.85, 1.15), .3)
    # Ghiaia e sassi in acqua
    for i in range(30):
        x, z = g.uniform(-8.5, 8.5), g.uniform(-5.5, 1.6); r = g.uniform(.1, .26)
        if min(np.hypot(x - a3, z - b3) for a3, b3, _ in STONES) > 1.1 and abs(x) > 3.4: s.lump("bits", (x, max(y(x, z, 1.4), -.05) + r * .2, z), r, hexa("6c7678") * g.uniform(.8, 1.1), .7, seed=600 + i)

    def rock(c, n, g):
        k = c[:, 1] * 1.5 + .5 * noise(c.T, .5, 60); tone = np.array([hexa(x) for x in ("667078", "78828a", "59636b", "888f96")])[np.floor(k + 40).astype(int) % 4]; tone[c[:, 1] < .30] = hexa("3d4a4c"); green = (n[:, 1] > .5) & (c[:, 1] > .24) & (noise(c.T, .9, 61) > -.25); tone[green] = hexa("55744a"); worn = (n[:, 1] > .6) & (c[:, 1] < .4) & (np.min([np.hypot(c[:, 0] - x, c[:, 2] - z) - r for x, z, r in STONES], 0) < .2); tone[worn] = hexa("8a9490")
        return tone * g.uniform(.9, 1.1, (len(c), 1)), 0.
    def bark(c, n, g): t = hexa("76685a") * (.82 + .3 * noise(c.T, (3., 5., 3.), 62))[:, None]; green = (n[:, 1] > .45) & (noise(c.T, 1.4, 63) > -.1); t[green] = hexa("5a7a4a"); t[c[:, 1] < .15] *= .6; return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    parts = {"rock": s.skin("rock", 13000, rock, (.8, .5)), "bark": s.skin("bark", 5200, bark, (.8, .5))}; parts.update({k: s.pieces(k) for k in s.loose})
    hops = [[float(bed[0]), base + .2, float(bed[2])]] + [[x, y(x, z, 1.), z] for x, z, _ in STONES] + [[float(TABLE[0]) - .95, y(TABLE[0] - .95, TABLE[2] - .1, 1.4), float(TABLE[2]) - .1]]
    return s, parts, dict(ground=s.ground(top=1.4), hops=hops, nest=hops[0], swim=[.75, -.42, -.2], table=hops[-1])
