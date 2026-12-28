"""L'habitat della Terra: una casa scavata. Una sala grande, gallerie che ci arrivano, un pozzo da cui scendono la
luna e le radici, la parete di cristalli, il nido di paglia nella nicchia, la dispensa, e il pezzo di muro che si
sta ancora scavando. Il pavimento è consumato dove si passa ogni giorno."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise, curve

TRACK = [(-9.5, -3.3), (-6.2, -2.0), (-3.6, -2.5), (-1.0, -2.0), (1.6, -1.6), (3.6, -2.4), (4.9, -3.6)]
SIDE = [(1.2, -1.6), (3.4, -.6), (5.4, -.3)]
NEST, STORE, GEODE, FACE = V(4.9, .5, -4.1), V(-.6, 0, -5.0), V(-4.3, 1.9, -5.6), V(6.6, .9, -.2)


def make():
    s = Set((-13, -1.2, -10), (13, 8.4, 4.2), .1, 7); p = s.p
    s.fill("soil", np.full(s.shape, -3.))
    # La sala e le gallerie
    s.ball("soil", (0, 1.7, -1.6), (6.6, 3.0, 4.4), .6, True, .35, .5, 11); s.ball("soil", (0, 1.8, 3.4), (8.2, 3.8, 4.6), .8, True, .3, .4, 12)
    s.tube("soil", [(-5, 1.1, -2.4), (-8.4, 1.3, -3.2), (-11, 1.9, -5.4), (-13.5, 3, -7)], [1.5, 1.2, 1.1, 1.1], .5, True, .16, .9, 13)
    s.tube("soil", [(4.8, 1.3, -1.6), (8, 1.8, -2.6), (10.4, 3.4, -4.4), (12, 6, -5.4), (12.4, 9, -5.6)], [1.5, 1.15, 1.05, 1.0, 1.1], .5, True, .16, .9, 14)
    s.tube("soil", [(.9, 1.0, -5.0), (1.9, 1.1, -7.4), (1.0, 1.0, -10.5)], [1.25, .95, .9], .4, True, .12, 1., 15)
    s.tube("soil", [(-1.9, 3.4, -2.6), (-1.6, 5.4, -3.0), (-1.9, 9, -3.3)], [1.35, .85, 1.0], .6, True, .16, 1., 16)
    s.ball("soil", NEST + V(.1, .75, -.2), (1.75, 1.45, 1.5), .4, True, .12, 1., 17); s.ball("soil", GEODE, (1.95, 1.75, 1.7), .35, True, .18, .9, 18)
    s.ball("soil", STORE + V(0, .7, -.3), (1.2, .95, 1.0), .3, True, .08, 1.1, 19); s.ball("soil", FACE + V(.7, .3, -.1), (1.3, 1.25, 1.2), .3, True, .2, 1.4, 20)
    # Il pavimento: piano ma vivo, con la mensola del nido e il solco dei passi
    ground = p[1] - .06 * noise(p, (.8, 0, .8), 31) - .10 * noise(p, (.33, 0, .33), 32) - .07 * np.maximum(np.abs(p[0]) - 5, 0); shelf = np.sqrt(((p[0] - NEST[0]) / 1.55) ** 2 + ((p[2] - NEST[2]) / 1.35) ** 2)
    s.fill("soil", np.minimum(s.field["soil"], ground)); s.ball("soil", NEST + V(0, -.72, 0), (1.9, 1.15, 1.6), .25, False, .05, 1.5, 33)
    y = lambda q, h: [(a, h, b) for a, b in q]
    s.tube("soil", y(TRACK[:-1], .55), [.72, .66, .62, .66, .66, .5], .25, True, .03, 1.5, 34, flat=.95); s.tube("soil", y(SIDE, .52), [.5, .55, .6], .25, True, .03, 1.5, 35)
    # Le zampate: a due a due, lungo la strada
    way = curve([(a, 0, b) for a, b in TRACK], 44)
    for i in range(1, 35):
        d = unit(way[i + 1] - way[i - 1]); side = np.cross(d, V(0, 1, 0)); at = way[i] + side * (.19 if i % 2 else -.19); s.ball("soil", (at[0], s.floor(at[0], at[2], .8) + .05, at[2]), (.11, .1, .11), .05, True)
    # Terra smossa davanti al muro che si scava, e le unghiate
    s.ball("soil", (6.0, -.1, .75), (1.0, .55, .6), .3, False, .08, 2., 36); s.ball("soil", (5.1, -.1, 1.25), (.55, .3, .4), .3, False, .08, 2., 37)
    for i in range(9): s.tube("soil", [(7.0 + .12 * np.sin(i), 1.95 - .05 * i, -.95 + .2 * i), (7.35, 1.35 - .04 * i, -.85 + .2 * i), (7.05, .6, -.75 + .2 * i)], [.05, .11, .05], .06, True)
    for i in range(6): s.tube("soil", [(-6.1 + .2 * i, 2.5, -4.1 - .14 * i), (-6.15 + .2 * i, 1.4, -4.35 - .14 * i)], [.05, .13, .04][:2], .06, True)
    s.rough("soil", .07, 2.4, 40, np.clip((p[1] - .5) * 2, 0, 1)); s.rough("soil", .16, .9, 41, np.clip((p[1] - .8) * 1.2, 0, 1))
    # Le pietre dentro i muri
    g = s.rng
    for at, r in (((-6.4, 1.0, -.6), 1.0), ((-7.0, 2.5, -1.4), .8), ((-2.2, .1, -5.6), .55), ((2.9, 3.6, -4.7), .9), ((3.3, 1.9, -5.6), .6), ((-2.4, 3.9, -4.9), .8), ((7.2, 3.0, -1.0), .9), ((.6, 3.9, -4.6), .55), ((6.4, .1, -2.0), .5), ((-5.2, .05, -.4), .45), ((-7.4, .1, 1.3), .9), ((8.0, .2, 1.8), 1.0)):
        s.ball("stone", at, V(r, r * .8, r * .85) * g.uniform(.9, 1.1), .1, False, .22 * r, 1.3 / r, int(at[0] * 10))
    for i in range(26):
        a = g.uniform(-6.5, 6.8); b = g.uniform(-3.8, 2.0)
        if min(np.hypot(a - q[0], b - q[2]) for q in way) > .75: r = g.uniform(.07, .2); s.lump("bits", (a, s.floor(a, b, 1.2) + r * .3, b), r, hexa("6a5a4c") * g.uniform(.8, 1.15), .75, seed=i)
    # Radici: scendono dal pozzo e dal soffitto, si dividono, una entra a terra
    def root(pts, r, twigs=2):
        s.tube("root", pts, [r, r * .8, r * .55, r * .18], .1, False, .03, 3., 50, n=16); q = curve(pts, 16)
        for t in range(twigs):
            i = 5 + 4 * t; a = q[i]; o = V(g.uniform(-1, 1), g.uniform(-1.3, -.5), g.uniform(-.5, .8)); s.tube("root", [a, a + o * .5 + V(.1, 0, 0), a + o * V(.8, 1.1, .8)], [r * .45, r * .3, r * .1], .06, False, .02, 3., 51)
    root([(-1.0, 8.4, -3.3), (-.75, 5.6, -2.9), (-.2, 3.6, -3.4), (-.5, 1.9, -3.9)], .2, 3); root([(-2.6, 8.4, -3.2), (-2.6, 5.4, -3.2), (-3.1, 3.8, -2.6), (-2.7, 2.7, -2.2)], .16, 2); root([(-1.9, 8.4, -4.0), (-1.9, 5.0, -3.8), (-1.6, 3.4, -4.4), (-1.9, 2.4, -4.6)], .11, 1)
    root([(-7.6, 5.6, .6), (-5.6, 4.4, .9), (-4.4, 3.1, .4), (-4.6, 2.0, .3)], .24, 3); root([(3.0, 5.6, -2.2), (3.4, 4.2, -2.4), (4.4, 3.4, -2.2), (5.0, 2.7, -2.6)], .15, 2); root([(6.0, 5.4, .4), (5.6, 4.2, .8), (6.4, 3.0, .6), (6.0, 2.2, .7)], .17, 2)
    root([(1.2, 5.2, -4.6), (1.7, 3.8, -4.2), (2.6, 2.2, -4.7), (2.9, -.3, -4.9)], .2, 1); root([(-9.4, 3.6, 2.6), (-7.2, 2.6, 2.7), (-6.6, 1.2, 2.3), (-6.0, -.4, 2.2)], .3, 1)
    # Cristalli: la parete della geode, e quelli scappati fuori
    lilac, deep, amber = hexa("b48cf0"), hexa("6a3fc0"), hexa("ffb04a")
    for i in range(64):
        a, b = g.uniform(0, 2 * np.pi), np.arccos(g.uniform(-.15, 1)); d = V(np.cos(a) * np.sin(b), np.sin(a) * np.sin(b), -np.cos(b)); wall = GEODE + d * V(1.9, 1.7, 1.65)
        if wall[1] < .1: continue
        long = g.uniform(.45, .95) * (1.35 if i % 7 == 0 else 1); tip = wall - unit(d + g.normal(0, .22, 3)) * long; s.prism("crystal", wall + d * .15, tip, g.uniform(.09, .19), lilac * g.uniform(.75, 1.1) if i % 3 else deep * 1.1, .10 + .14 * (i % 4 == 0), top=hexa("e8d4ff"))
    for at, n, k in (((-5.9, .05, -3.7), 6, 1.), ((-2.7, .0, -4.7), 5, .8), ((-7.3, .2, -3.9), 4, .7), ((3.6, 3.6, -4.9), 4, -.7), ((7.3, .1, -3.0), 4, .75), ((-6.6, .1, 1.7), 5, 1.1)):
        for i in range(n): o = V(g.uniform(-.35, .35), 0, g.uniform(-.25, .25)); h = V(o[0] * 1.6, g.uniform(.5, 1.15), o[2] * 1.4) * V(abs(k), k, abs(k)); s.prism("crystal", V(*at) + o - h * .15, V(*at) + o + h, .09 * abs(k) + .05, lilac * g.uniform(.7, 1.05), .08, top=hexa("e8d4ff"))
    # Il nido: paglia intrecciata, foglie, un ciuffo del suo pelo
    straw = [hexa(c) for c in ("b09a6c", "93805a", "75664a", "c4b088", "68704a")]
    base = s.floor(NEST[0], NEST[2], 1.4)
    for i in range(420):
        a = g.uniform(0, 2 * np.pi); inside = i > 300; r = g.uniform(0, .8) if inside else g.normal(1.0, .13); lift = .06 if inside else .1 + .3 * max(0, 1 - abs(r - 1.02) * 4) * g.uniform(.3, 1); c = NEST * V(1, 0, 1) + V(np.cos(a) * r, base + lift, np.sin(a) * r * .82); w = V(-np.sin(a), g.uniform(-.25, .3), np.cos(a) * .82) + g.normal(0, .3, 3) * V(1, .3, 1); l = g.uniform(.25, .5)
        s.blade("straw", c - w * l * .5, c + w * l * .5, g.uniform(.012, .028), straw[int(g.integers(5))] * g.uniform(.8, 1.1), .03)
    for i in range(9): a = i * .7; s.leaf("leaf", NEST * V(1, 0, 1) + V(np.cos(a) * .6, base + .1, np.sin(a) * .45), (np.cos(a + 1), .1, np.sin(a + 1)), .5, .15, hexa("7d6a34" if i % 2 else "5f7034"), .2)
    # La dispensa: tuberi e bulbi, uno mangiato a metà
    b = s.floor(STORE[0], STORE[2], .9)
    for i in range(17):
        a = i * 2.4; r = .16 * np.sqrt(i % 9 + .4); up = .13 if i < 9 else .36 if i < 14 else .56; s.lump("bits", STORE + V(np.cos(a) * r * 1.9 * (1 - up * .6), b + up, np.sin(a) * r * 1.4 * (1 - up * .6)), V(.2, .17, .17) * g.uniform(.85, 1.2), hexa(("c98a4a", "a8623a", "d9a868", "8a4a5c")[i % 4]), .85, seed=90 + i)
        if i % 3 == 0: q = STORE + V(np.cos(a) * r * 1.9, b + up + .15, np.sin(a) * r * 1.4); s.blade("leaf", q, q + V(g.uniform(-.15, .15), .26, .05), .03, hexa("6f8a3a"))
    for i, (x, z) in enumerate(((.75, -4.0), (-1.55, -3.9), (.2, -3.75))): s.lump("bits", (x, s.floor(x, z, .9) + .1, z), .14, hexa("e8d2a0" if i == 0 else "b8784a"), .7, seed=120 + i)
    # La mensola dei sassi belli: li raccoglie e li mette in fila
    for i in range(6):
        at = V(5.9 + .02 * i, 0, -3.2 + .27 * i) if False else V(2.3 + .24 * i, 0, -3.95 - .05 * i); at[1] = s.floor(at[0], at[2], 1.4) + .08; (s.prism("crystal", at, at + V(.03, .26 + .05 * (i % 3), 0), .07, (lilac, amber, hexa("7fd0c0"))[i % 3], .3, 5) if i % 2 == 0 else s.lump("bits", at, .1, hexa("9aa0a8"), .8, seed=140 + i))
    # Funghi che fanno luce
    for i, (x, h, z, r) in enumerate(((-6.9, .3, -.9, .2), (-6.6, .3, -.55, .13), (-7.1, .3, -.5, .1), (2.75, .3, -4.5, .16), (3.05, .3, -4.35, .11), (-3.4, .3, -4.2, .12), (6.9, .3, -2.3, .17), (6.65, .3, -2.6, .1), (-5.3, .3, 1.8, .22), (-5.0, .3, 2.05, .14))):
        q = V(x, s.floor(x, z, 1.5), z); s.prism("bits", q, q + V(.02, r * 2.2, 0), r * .22, hexa("cfd8b8"), .1, 5, .01); top = q + V(0, r * 2.1, 0); m = 7; R = [top + V(np.cos(2 * np.pi * k / m) * r, 0, np.sin(2 * np.pi * k / m) * r) for k in range(m)]; R2 = [top + V(np.cos(2 * np.pi * k / m) * r * .62, r * .42, np.sin(2 * np.pi * k / m) * r * .62) for k in range(m)]
        for k in range(m):
            j = (k + 1) % m; c = hexa("58d8c0") * (.8 + .2 * (k % 2)); s.tri("glow", R[k], R2[j], R[j], c, .8); s.tri("glow", R[k], R2[k], R2[j], c, .8); s.tri("glow", R2[k], top + V(0, r * .6, 0), R2[j], c * 1.1, .8); s.tri("glow", R[k], R[j], top + V(0, .02, 0), hexa("a8fff0"), 1.)
    # Erba che pende dal bordo del pozzo
    for i in range(40): a = g.uniform(0, 2 * np.pi); q = V(-1.75 + np.cos(a) * .95, g.uniform(4.2, 6.4), -3.0 + np.sin(a) * .95); s.blade("leaf", q, q + V(g.uniform(-.2, .2), -g.uniform(.4, .9), g.uniform(-.1, .2)), .03, hexa("4f7434") * g.uniform(.7, 1.2))

    path = np.array(TRACK); band = [hexa(c) for c in ("5a4d42", "6a5a4c", "7b6a58", "604f45", "857260")]
    def soil(c, n, g):
        layer = c[:, 1] * 1.15 + .35 * noise(c.T, .45, 60) + .1 * c[:, 0] * .3; col = np.array([band[int(k) % 5] for k in np.floor(layer * 1.4 + 20)]); d = np.min([np.hypot(c[:, 0] - q[0], c[:, 2] - q[2]) for q in curve([(a, 0, b) for a, b in TRACK], 40)] + [np.hypot(c[:, 0] - q[0], c[:, 2] - q[2]) for q in curve([(a, 0, b) for a, b in SIDE], 14)], 0)
        low = (n[:, 1] > .55) & (c[:, 1] < 1.1); col[low] = hexa("66574a"); worn = low & (d < .72 + .1 * noise(c.T, 2., 61)); col[worn] = hexa("94836c"); fresh = np.hypot(c[:, 0] - 5.3, c[:, 2] - .8) < 1.25; col[fresh & (c[:, 1] < 1)] = hexa("4c3f36"); return col * g.uniform(.9, 1.1, (len(c), 1)), 0.
    grey = lambda c, n, g: (hexa("7d7f82") * (.8 + .25 * np.clip(n[:, 1:2], -1, 1)) * g.uniform(.88, 1.1, (len(c), 1)), 0.); bark = lambda c, n, g: (hexa("8d7a66") * (.8 + .3 * noise(c.T, (6., 2., 6.), 62))[:, None] * g.uniform(.9, 1.1, (len(c), 1)), 0.)
    parts = {"soil": s.skin("soil", 15000, soil, (.75, .5)), "stone": s.skin("stone", 1500, grey), "root": s.skin("root", 5200, bark)}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(among=("soil", "stone")), track=[[float(q[0]), s.floor(q[0], q[2], 1.3 if i < 60 else 1.6, ("soil",)), float(q[2])] for i, q in enumerate(curve([(a, 0, b) for a, b in TRACK], 80))], side=[[float(q[0]), s.floor(q[0], q[2], 1.2, ("soil",)), float(q[2])] for q in curve([(a, 0, b) for a, b in SIDE], 30)], nest=[NEST[0], base + .12, NEST[2] + .1])
