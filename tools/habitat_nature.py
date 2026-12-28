"""L'habitat della Natura: il sottobosco visto dal basso, quando si è alti una spanna. Felci grandi come alberi,
funghi che fanno da tetto, un tronco caduto. Si dorme sotto il fungo più largo; la foglia grande è già mezza
mangiata; e per terra resta la bava, lucida, della strada di ogni giorno."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise, curve
from habitat_props import *

NEST, FOOD = V(4.6, 0, -3.3), V(-3.6, 0, -2.9)
WAY = [(-3.0, -2.2), (-1.6, -1.5), (.4, -2.0), (2.2, -1.6), (3.9, -2.6)]


def make():
    s = Set((-13, -1.4, -12), (13, 11, 5), .135, 41); p, g = s.p, s.rng; y = lambda x, z, t=2.2: s.floor(x, z, t)
    s.fill("soil", p[1] - .22 * noise(p, (.35, 0, .35), 3) - .06 * noise(p, (1.3, 0, 1.3), 4) - .16 * np.maximum(np.abs(p[0]) - 5, 0) - .13 * np.maximum(-5 - p[2], 0))
    s.ball("soil", (NEST[0], -.55, NEST[2] - .3), (2.0, .9, 1.6), .4, False, .06, 1.2); s.tube("soil", [(a, .58, b) for a, b in WAY], [.6] * 5, .25, True, .02, 1.5)
    # Il tronco caduto e i giganti dietro
    s.tube("bark", [(-9.5, .9, -5.2), (-4.6, 1.15, -5.7), (.6, 1.0, -6.0), (4.4, .75, -6.9)], [1.35, 1.25, 1.1, .85], .2, False, .1, (1.2, 2, 2), 10); s.tube("bark", [(-3.4, 2.0, -5.4), (-3.0, 3.2, -4.9), (-3.5, 4.1, -4.5)], [.3, .2, .08], .15, False, .04, 3.)
    for x, z, r in ((-7.4, -9.6, 1.5), (1.8, -10.4, 1.9), (8.6, -8.6, 1.6), (-11.4, -5.4, 1.3)): s.tube("bark", [(x, -1, z), (x + .3, 3, z), (x, 12, z)], [r * 1.7, r, r * .85], .3, False, .22, (1.1, .4, 1.1), 11); [s.tube("bark", [(x, .9, z), (x + np.cos(a) * r * 1.8, .35, z + np.sin(a) * r * 1.8), (x + np.cos(a) * r * 3, -.4, z + np.sin(a) * r * 3)], [r * .6, r * .35, r * .12], .3, False) for a in np.arange(5) * 1.26 + x]
    for at, r in (((-6.6, .2, -1.8), 1.0), ((7.4, .4, -3.9), 1.2), ((-.6, -.1, -4.5), .6), ((7.8, .2, .6), 1.0), ((-8.2, .3, .9), 1.1)): s.ball("stone", at, (r, r * .75, r * .9), .1, False, .2 * r, 1.4 / r)
    moss = [hexa(c) for c in ("6f8a5c", "5a7450", "84986a", "4c6650")]; green = [hexa(c) for c in ("5f8058", "4e7052", "789066", "688a5a")]
    # Felci giganti, e i germogli arrotolati
    for x, z, n, l in ((-7.6, -3.6, 8, 3.6), (7.4, -5.2, 8, 3.8), (-4.8, -7.4, 7, 3.4), (3.4, -7.8, 7, 3.2), (9.2, -1.4, 7, 3.4), (-9.6, -1.0, 7, 3.6), (-.8, -7.6, 6, 2.6)):
        h = y(x, z, 3.)
        for k in range(n): a = 2 * np.pi * k / n + g.uniform(-.3, .3); s.fern("leaf", (x, h, z), (np.cos(a), 0, np.sin(a)), l * g.uniform(.8, 1.1), green[k % 4] * g.uniform(.85, 1.1), 15, .24, .95, 1.9)
    def sprout(x, z, tall, r):
        h = y(x, z); stem = [V(x, h - .1, z), V(x + .1, h + tall * .5, z), V(x, h + tall, z)]; turns = [V(x + r - r * (1 - t) * np.cos(t * 13), h + tall + r * (1 - t) * np.sin(t * 13), z) - V(0, 0, 0) for t in np.linspace(0, .86, 22)]; pts = [stem[0], stem[1]] + turns; [rod(s, "sprout", a, b, r * .20 * (1 - .6 * i / len(pts)), green[2] * (1. if i % 2 else .85), 6, 0., r * .20 * (1 - .6 * (i + 1) / len(pts))) for i, (a, b) in enumerate(zip(pts[:-1], pts[1:]))]
    for x, z, t, r in ((-5.6, -3.4, 1.7, .5), (-5.0, -3.7, 1.1, .36), (6.4, -3.0, 1.5, .44), (1.7, -4.3, 1.2, .34), (-1.9, -4.4, 1.5, .4), (2.3, -4.7, .8, .26), (6.9, -.5, 1.2, .36)): sprout(x, z, t, r)
    # I funghi: il tetto di casa, e gli altri
    cream, tan, brick = hexa("c8b898"), hexa("a07a58"), hexa("a4604a"); b = y(NEST[0] + .9, NEST[2] - .9); mushroom(s, (NEST[0] + .9, b, NEST[2] - .9), 2.35, 2.15, hexa("a8634c"), cream, 0., -5, hexa("d8c8a8"), hexa("c0a888"), 14)
    for x, z, t, w, c in ((2.7, -4.9, 1.5, .85, brick), (6.7, -5.0, 1.5, .9, tan), (3.6, -5.4, .9, .5, brick), (-7.0, -4.2, 2.0, 1.0, tan), (-6.2, -4.6, 1.2, .6, brick)): mushroom(s, (x, y(x, z), z), t, w, c, cream, 0., g.uniform(-9, 9), hexa("d8c8a8") if c is brick else None)
    for i in range(16): x = -8 + i * .72 + g.uniform(-.2, .2); r = g.uniform(.12, .3); a = V(x, 1.0 + g.uniform(-.2, .9), -4.45 - .12 * abs(i - 8) * .3); lathe(s, "cap", a, [(0, -.03), (r, 0), (r * .8, .07), (0, .09)], [hexa("8a6e54"), hexa("b89a70"), tan], 8, rot(x=12))
    for x, z, t, w in ((-1.3, -4.0, .35, .16), (-1.05, -3.85, .24, .11), (-1.5, -3.8, .2, .09), (6.2, -1.9, .4, .18), (6.45, -1.7, .26, .12), (-5.4, -1.2, .36, .17), (-5.15, -1.0, .24, .1), (3.1, -4.2, .3, .14), (.9, -4.6, .3, .14)): mushroom(s, (x, y(x, z), z), t, w, hexa("8fe0b8"), hexa("d0dcc0"), .7, 0, None, hexa("c8ffe0"), 7)
    # Il letto: muschio sotto il cappello, una foglia arrotolata per coperta
    h = y(NEST[0], NEST[2]); n = NEST + V(-.15, 0, .15)
    for i in range(38): a = i * 2.4; r = .15 * np.sqrt(i); s.lump("moss", (n[0] + np.cos(a) * r, y(n[0], n[2]) + .02 + .16 * (r > .66), n[2] + np.sin(a) * r * .75), g.uniform(.15, .24), moss[i % 4], .6, seed=50 + i)
    for i in range(7): a = i * .9; s.leaf("leaf", (n[0] + np.cos(a) * .4, h + .12, n[2] + np.sin(a) * .3), (np.cos(a), .25, np.sin(a)), .8, .28, hexa("8a8a50" if i % 2 else "7a5f3c"), .35)
    # Da mangiare: la foglia grande coi morsi, fragole
    h = y(FOOD[0], FOOD[2]); o = V(FOOD[0] - 1.2, h + .35, FOOD[2] - .5); tip = V(FOOD[0] + 1.0, h + .5, FOOD[2] + .15); d = tip - o; m = 14; mid = [o + d * t + V(0, .55 * np.sin(np.pi * t), 0) for t in np.linspace(0, 1, m + 1)]; side = unit(np.cross(d, V(0, 1, 0))); wide = lambda t: .95 * np.sin(np.pi * min(1, t * .93 + .05)) ** .7
    for i in range(m):
        for sg in (1, -1):
            for lane in range(4):
                near = side[2] * sg > 0
                if near and ((i in (4, 5) and lane > 1) or (i == 6 and lane > 0) or (i == 7 and lane > 1) or (i in (10, 11) and lane > 1)) or (not near and i in (8, 9) and lane > 2): continue
                P = lambda k, l: mid[k] + side * sg * wide(k / m) * l / 4 + V(0, .12 * (l / 4) ** 1.5 - .34 * sg * side[2] * wide(k / m) * l / 4, 0); c = hexa("7f9a5c") * (1. if sg > 0 else .8) * (1.12 if lane == 0 else 1.) * g.uniform(.93, 1.05); s.tri("leaf", P(i, lane), P(i + 1, lane), P(i + 1, lane + 1), c, 0, True); s.tri("leaf", P(i, lane), P(i + 1, lane + 1), P(i, lane + 1), c, 0, True)
    for x, z in ((-4.7, -1.9), (-2.3, -3.6), (-5.2, -2.6)):
        q = V(x, y(x, z), z); [s.leaf("leaf", q, (np.cos(a), .8, np.sin(a)), .55, .2, green[1], .5) for a in np.arange(6) * 1.05]
        for k in range(3): a = k * 2.1 + x; f = q + V(np.cos(a) * .36, .28 + .1 * k, np.sin(a) * .3 + .1); rod(s, "leaf", q + V(0, .3, 0), f + V(0, .12, 0), .015, green[3], 4); lathe(s, "cap", f, [(0, -.14), (.09, -.05), (.12, .05), (.05, .11), (0, .11)], hexa("c8483c"), 7); [s.leaf("leaf", f + V(0, .1, 0), (np.cos(t), -.1, np.sin(t)), .12, .04, green[3]) for t in np.arange(5) * 1.26]
    # La bava della strada di ogni giorno: un nastro lucido
    q = curve([(a, 0, b2) for a, b2 in WAY], 60)
    for i in range(59):
        d = unit(q[i + 1] - q[i]); sd = np.cross(d, V(0, 1, 0)); w = .12 + .035 * np.sin(i * .9); w2 = .12 + .035 * np.sin((i + 1) * .9); P = lambda k, e, w0: V(q[k][0], 0, q[k][2]) + sd * e * w0; A, B, C, D = P(i, -1, w), P(i, 1, w), P(i + 1, 1, w2), P(i + 1, -1, w2); [e.__setitem__(1, y(e[0], e[2], 1.) + .035) for e in (A, B, C, D)]; c = hexa("9ab8a4") ; s.tri("glow", A, C, B, c, .03, True); s.tri("glow", A, D, C, c, .03, True)
    # Muschio, erba, trifogli, foglie cadute, gocce di rugiada
    for i in range(190):
        x, z = g.uniform(-10, 10), g.uniform(-7.5, 3.2); near = min(np.hypot(x - a, z - b2) for a, b2 in ((e[0], e[2]) for e in q[::4]))
        if near < .7 or np.hypot(x - NEST[0], z - NEST[2]) < 1.2: continue
        h = y(x, z, 3.); s.lump("moss", (x, h, z), g.uniform(.14, .42), moss[i % 4] * g.uniform(.75, 1.05), .35, seed=300 + i)
        if i % 2 and not (-4.2 < x < 4.6 and -2.6 < z < 1.6): tuft(s, (x, h, z), 5, g.uniform(.35, .95), green[i % 4], .03, .25)
        if i % 5 == 0 and not (-4.2 < x < 4.6 and -2.6 < z < 1.6):
            q2 = V(x + .3, h, z + .2); t = g.uniform(.3, .6); rod(s, "leaf", q2, q2 + V(0, t, 0), .012, green[0], 4); [s.leaf("leaf", q2 + V(0, t, 0), (np.cos(a), .1, np.sin(a)), .2, .11, green[3], .2) for a in np.arange(3) * 2.09 + x]
        if i % 6 == 0: s.lump("glow", (x - .15, h + .25, z + .1), .03, hexa("d8fff0"), 1., .9, seed=i)
    for i in range(50): x, z = g.uniform(-7, 7), g.uniform(-4, 3.2); a = g.uniform(0, 6.3); s.leaf("leaf", (x, y(x, z, 1.8) + .05, z), (np.cos(a), .05, np.sin(a)), g.uniform(.3, .55), .13, hexa(("8a6a42", "77583a", "96804e")[i % 3]), .1)
    # Il tetto di foglie sopra la testa, vicino a chi guarda
    for i in range(16): a = g.uniform(0, 6.3); s.leaf("leaf", (g.uniform(-9, 9), g.uniform(5.2, 7.2), g.uniform(-5, 1.5)), (np.cos(a), -.25, np.sin(a) * .6), g.uniform(1.8, 3.0), g.uniform(.5, .8), green[i % 4] * .8, .35)
    def soil(c, n, g): t = np.where(noise(c.T, .6, 8)[:, None] > 0., hexa("5e5a44"), hexa("4f5a42")); t[noise(c.T, .8, 9) > .35] = hexa("5a7250"); d = np.min([np.hypot(c[:, 0] - e[0], c[:, 2] - e[2]) for e in q[::3]], 0); t[d < .55] = hexa("776a50"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    def bark(c, n, g): t = hexa("6c6050") * (.8 + .3 * noise(c.T, (2.4, .8, 2.4), 62))[:, None]; t[(n[:, 1] > .35) & (noise(c.T, .9, 63) > -.35)] = hexa("647e54"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    def stone(c, n, g): t = np.tile(hexa("74797a"), (len(c), 1)); t[(n[:, 1] > .4)] = hexa("647e54"); return t * g.uniform(.88, 1.1, (len(c), 1)), 0.
    parts = {"soil": s.skin("soil", 6500, soil, (.7, .5)), "bark": s.skin("bark", 5200, bark), "stone": s.skin("stone", 700, stone)}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(among=("soil",), top=1.8), nest=[n[0], y(n[0], n[2], 1.8) + .14, n[2]])
