"""L'habitat dell'Aria: una mensola su una parete a picco, sopra le nuvole. Il nido grande sta al riparo, quelli
vecchi nei buchi della roccia; il pino piegato dal vento è il posatoio; sotto non c'è niente."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise
from habitat_props import *

NEST, FOOD, PERCH = V(-4.7, 0, -3.3), V(-.4, 0, -2.6), V(5.5, 2.32, -2.2)


def make():
    s = Set((-13, -7, -10), (13, 11, 5), .15, 51); p, g = s.p, s.rng; y = lambda x, z, t=1.6: s.floor(x, z, t)
    edge = -5.0 - .5 * np.maximum(p[0] - .5, 0) ** 1.35 + .9 * noise(p, (.35, .25, .35), 3) + .35 * noise(p, (.9, .5, .9), 4) - .10 * np.maximum(p[1] - 2, 0) + .5 * np.maximum(-p[0] - 7, 0)
    s.fill("rock", (p[2] - edge) * .8); s.rough("rock", .3, (.5, 2.2, .5), 5)
    # Le mensole: quella di casa, il gradino, lo sperone, e la guglia di fronte
    s.ball("rock", (-3.6, -1.2, -3.4), (5.2, 1.35, 3.0), .5, False, .25, .8, 6); s.ball("rock", (-3.2, -3.2, -4.4), (4.2, 2.4, 2.4), .8, False, .4, .7, 7); s.ball("rock", (2.2, -1.5, -4.6), (2.6, 1.3, 1.6), .5, False, .25, .9, 8)
    s.tube("rock", [(9.6, -8, -5.4), (9.2, -2, -5.2), (9.0, .6, -5.0)], [2.2, 1.5, .9], .3, False, .35, .9, 9); s.tube("rock", [(4.4, -8, -8.6), (4.2, -3, -8.4), (4.4, 1.2, -8.4), (4.2, 3.4, -8.4)], [2.4, 1.6, 1.1, .5], .3, False, .35, .8, 10); s.ball("rock", (-11, 1, -.4), (3, 8, 2.8), .8, False, .6, .5, 11)
    home = (p[2] > -5.6) & (p[1] > -.1) & (p[1] < 1.3) & (p[0] < 1.6) & (p[0] > -7.6); f = s.field["rock"]; f[home] = np.maximum(f, p[1] - .02 - .05 * noise(p, (1.1, 0, 1.1), 12) - .35 * np.maximum(-4.3 - p[2], 0) ** .5)[home]
    s.ball("rock", (-5.0, 1.2, -4.9), (2.3, 1.6, 1.3), .4, True, .15, .9, 13)
    for c, r in (((-1.5, 3.2, -4.9), .7), ((-2.9, 4.5, -5.2), .55), ((.4, 4.6, -5.6), .6), ((-6.6, 4.0, -4.6), .5), ((1.0, 2.4, -5.2), .5)): s.ball("rock", c, (r, r * .8, .9), .2, True, .06, 1.5)
    # Il pino piegato
    s.tube("bark", [(1.6, -.6, -4.9), (2.2, .5, -4.2), (3.4, 1.5, -3.2), (5.0, 1.95, -2.4), (6.6, 2.35, -2.1), (7.9, 3.1, -2.4)], [.55, .42, .34, .26, .17, .06], .12, False, .06, 2., 14); s.tube("bark", [(3.6, 1.55, -3.1), (4.2, 2.7, -3.2), (5.4, 3.5, -3.3), (6.4, 3.8, -3.5)], [.22, .16, .11, .04], .1, False, .04, 2.5, 15); s.tube("bark", [(1.7, -.3, -4.8), (.7, -.3, -4.2), (-.2, -.15, -4.0)], [.26, .17, .06], .1, False, .03, 3.); s.tube("bark", [(1.8, -.4, -4.7), (2.1, -1.4, -4.0), (1.7, -2.4, -3.6)], [.26, .15, .05], .1, False, .03, 3.)
    needle = [hexa(c) for c in ("5c7a68", "4c6a5c", "6f8c74", "547264")]
    def pad(c, r, n):
        c = V(*c)
        for i in range(n): a = g.uniform(0, 6.3); q = r * np.sqrt(g.random()); o = c + V(np.cos(a) * q, .10 * r * (1 - (q / r) ** 2) + g.uniform(-.04, .06), np.sin(a) * q * .62); s.blade("leaf", o, o + V(np.cos(a) * .2 + .30, g.uniform(.12, .34), np.sin(a) * .16), .05, needle[i % 4] * g.uniform(.75, 1.15), .03)
        lathe(s, "leaf", c - V(0, .1, 0), [(r * .35, 0), (r * .9, .05), (r * .8, .12), (0, .2)], needle[1] * .8, 9)
    for c, r, n in (((6.9, 2.75, -2.2), .95, 130), ((8.1, 3.3, -2.5), .8, 100), ((5.9, 4.0, -3.5), 1.05, 140), ((4.5, 3.15, -3.3), .7, 80), ((7.3, 4.2, -3.6), .7, 80), ((3.0, 2.0, -3.8), .6, 60)): pad(c, r, n)
    # Il nido, con le piume e due uova
    straw = [hexa(c) for c in ("9c8a6a", "7c6a50", "b4a480", "6a5c48")]; h = y(NEST[0], NEST[2]); nest(s, NEST + V(0, h, 0), 1.15, straw, 520, .85, .42, 1.1, (.35, .75)); nest(s, NEST + V(0, h + .12, 0), 1.0, [hexa("c8bca0"), hexa("b0a484")], 160, .85, .34)
    def feather(at, way, l, c): way = unit(way); s.leaf("petal", at, way, l, l * .13, c, .15); rod(s, "petal", V(*at) - way * l * .3, V(*at) + way * l * .1, .01, hexa("d8d0c0"), 3)
    for i in range(26): a = g.uniform(0, 6.3); q = g.uniform(.2, 1.35); feather(NEST + V(np.cos(a) * q, h + .14 + .3 * (q > .8), np.sin(a) * q * .8), (np.cos(a + 1), g.uniform(0, .5), np.sin(a + 1)), g.uniform(.25, .5), hexa(("e8eef2", "b8ccd8", "8fb0c4")[i % 3]))
    for x, z in ((-.62, -.28), (-.36, -.42)): s.lump("petal", NEST + V(x, h + .26, z), (.15, .2, .15), hexa("c8dce0"), 1.1, seed=int(x * 50) % 90)
    for c, r in (((-1.5, 2.95, -4.75), .42), ((-2.9, 4.25, -5.0), .34), ((.4, 4.35, -5.4), .36), ((1.0, 2.2, -5.0), .3)): nest(s, V(*c), r, straw, 70, .8, .2, .8, (.18, .36)); feather(V(*c) + V(.2, .15, .25), (.5, .1, .6), .3, hexa("b8ccd8"))
    # Semi, bacche, e il cespuglio da cui vengono
    f0 = y(FOOD[0], FOOD[2])
    for i in range(70): a = g.uniform(0, 6.3); q = .75 * np.sqrt(g.random()); s.lump("bits", (FOOD[0] + np.cos(a) * q, f0 + .04 + .14 * max(0, 1 - q * 1.6), FOOD[2] + np.sin(a) * q * .7), g.uniform(.035, .06), hexa(("d8b878", "b8945c", "a04848")[i % 3 if i % 7 else 2]), .8, seed=100 + i)
    for x, z in ((.7, -3.9), (-1.5, -4.2), (-7.2, -2.4)):
        q = V(x, y(x, z), z)
        for k in range(16): a = k * 2.4; t = q + V(np.cos(a) * .42, g.uniform(.3, .85), np.sin(a) * .34); rod(s, "leaf", q, t, .014, hexa("6a5644"), 3); [s.leaf("leaf", t, (np.cos(a + e), .3, np.sin(a + e)), .2, .07, needle[k % 4] * 1.1) for e in (0, 1.5, 3.4)]; (k % 2 == 0) and s.lump("bits", t + V(.03, .06, .06), .06, hexa("b84c4c"), 1., seed=k)
    # Fili legati al ramo: nastri di stoffa trovati, che il vento tira
    for i, (x, h2, z, c) in enumerate(((4.4, 1.95, -2.55, "c8d4d8"), (4.75, 2.02, -2.45, "a84c44"), (6.2, 2.4, -2.05, "d8b060"), (5.7, 3.62, -3.25, "7fa8b8"), (6.1, 3.75, -3.35, "c8d4d8"))):
        P = [V(x + .22 * k, h2 - .12 * k - .05 * np.sin(k * 1.4 + i), z + .05 * np.sin(k * 1.1)) for k in range(8)]
        for k in range(7): w = V(0, .055, 0); col = hexa(c) * (.8 + .2 * (k % 2)); s.tri("leaf", P[k] - w, P[k + 1] - w, P[k + 1] + w, col, 0, True); s.tri("leaf", P[k] - w, P[k + 1] + w, P[k] + w, col, 0, True)
    # Erba piegata dal vento, licheni, sassi
    for i in range(90):
        x, z = g.uniform(-8, 2.6), g.uniform(-4.6, -.6); h2 = y(x, z, 2.)
        if h2 < -.25 or np.hypot(x - NEST[0], z - NEST[2]) < 1.5 or np.hypot(x - FOOD[0], z - FOOD[2]) < .9: continue
        for k in range(5): s.blade("leaf", (x + .05 * k, h2, z), (x + .05 * k + g.uniform(.25, .5), h2 + g.uniform(.2, .45), z), .025, hexa(("8a9470", "788868", "a0a078")[i % 3]) * g.uniform(.8, 1.1), .08)
    scatter(s, 40, (-7.5, 2.5, -4.4, -.8), [(NEST[0], NEST[2], 1.5), (FOOD[0], FOOD[2], .9)], (.05, .18), hexa("8a94a0"))
    # Le cime lontane, che escono dalle nuvole
    for i, (x, z, r, t) in enumerate(((-3, -46, 9, 8), (9, -40, 7, 5), (21, -52, 11, 12), (30, -38, 7, 3), (15, -30, 3.5, 1), (-14, -56, 12, 13))): lathe(s, "far", (x, -13, z), [(r * 1.3, 0), (r * .9, 5), (r * .62, 9 + t * .3), (r * .3, 12 + t * .7), (0, 13 + t)], hexa("6d8098") * (.8 + .05 * i), 8, rot(y=i * 25.), 0., tone=.4)
    def rock(c, n, g): k = c[:, 1] * 1.1 + .7 * noise(c.T, .35, 60) + .16 * c[:, 0]; t = np.array([hexa(x) for x in ("707a86", "808a96", "646e7a", "8a929a", "767e8a")])[np.floor(k + 40).astype(int) % 5]; top = (n[:, 1] > .6) & (c[:, 1] > -1) & (noise(c.T, .7, 61) > -.05); t[top] = hexa("7c8a70"); home = (n[:, 1] > .5) & (np.abs(c[:, 1]) < .5) & (np.hypot((c[:, 0] + 2.6) / 3.4, (c[:, 2] + 2.7) / .75) < 1); t[home] = hexa("8c8a82"); t[(n[:, 1] > .3) & (np.abs(c[:, 1]) < 1.3) & ~top & ~home] *= .72; return t * g.uniform(.9, 1.08, (len(c), 1)), 0.
    bark = lambda c, n, g: (hexa("7d6a5c") * (.8 + .3 * noise(c.T, (5, 2, 5), 62))[:, None] * g.uniform(.9, 1.1, (len(c), 1)), 0.)
    parts = {"rock": s.skin("rock", 13000, rock, (.75, .5)), "bark": s.skin("bark", 1700, bark)}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(among=("rock",), top=1.2), nest=[NEST[0], h + .18, NEST[2] + .1], perch=[5.4, s.floor(5.4, -2.3, 2.8, ("bark",)), -2.3])
