"""L'habitat della Corruzione: la tana sotto un albero morto. Le radici fanno da muri e da sbarre; dentro c'è il
mucchio delle cose rubate, un letto di coperte altrui, la pentola del miele. Dalle radici qualcosa guarda: sono
funghi, con dentro un occhio."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise
from habitat_props import *

NEST, LOOT, FOOD = V(4.8, 0, -3.2), V(-3.9, 0, -4.0), V(.6, 0, -3.5)


def make():
    s = Set((-13, -1.3, -10), (13, 9.5, 5), .12, 71); p, g = s.p, s.rng; y = lambda x, z, t=1.5: s.floor(x, z, t)
    s.fill("soil", p[1] - .1 * noise(p, (.6, 0, .6), 3) - .05 * noise(p, (1.7, 0, 1.7), 4) - .16 * np.maximum(np.abs(p[0]) - 5.6, 0) ** 1.3 - .30 * np.maximum(-5.6 - p[2], 0)); s.tube("soil", [(-3.6, .56, -2.5), (-1.4, .55, -2.0), (1.2, .55, -2.2), (3.8, .56, -2.2)], [.62] * 4, .25, True, .03, 1.5); s.ball("soil", (NEST[0], -.5, NEST[2]), (1.9, .8, 1.5), .4, False, .06, 1.3)
    # Il tronco morto sopra, e le radici che scendono tutt'attorno
    s.tube("root", [(.4, 10.5, -5.0), (.2, 7.4, -4.8), (0, 5.6, -4.4)], [2.4, 2.6, 2.2], .5, False, .3, (1.3, .4, 1.3), 5); s.ball("root", (0, 5.4, -4.0), (5.4, 1.0, 3.0), .6, False, .3, .8, 6)
    def root(pts, r): s.tube("root", pts, [r, r * .9, r * .75, r * .55, r * .25], .3, False, .07, 2.2, int(pts[0][0] * 7) % 50 + 8, n=20)
    for a, b, r in ((-6.6, -4.4, .62), (-4.7, -6.3, .5), (-2.4, -7.0, .56), (-.3, -7.3, .42), (1.9, -6.9, .58), (4.1, -6.6, .46), (6.4, -5.2, .66), (-7.6, -1.9, .56), (7.8, -2.4, .58), (-6.9, .9, .46), (7.2, 1.1, .5)):
        k = .52; root([(a * .35, 5.2, -4.0 + (b + 4) * .35), (a * .72, 4.6 + .3 * np.sin(a), -4 + (b + 4) * .75), (a * .96, 2.8, b), (a * 1.02 + .3 * np.sin(b * 3), 1.1, b + .1), (a * 1.16, -.5, b * 1.05 - .1)], r)
        if r > .5 and a > -6.5: root([(a * .97, 2.3, b), (a * .9 + .5, 1.5, b + .5), (a * .86 + .8, .7, b + .7), (a * .84 + .9, .1, b + .8), (a * .8 + 1.0, -.4, b + .9)], r * .42)
    for x, z in ((-2.6, -2.4), (2.4, -3.0), (4.4, -1.6), (-4.6, -1.4), (.8, -1.6), (-.9, -4.6)): t = g.uniform(1.2, 2.3); s.tube("root", [(x, 4.9, z), (x + .15, 4.0, z), (x - .1, 4.6 - t, z + .1)], [.13, .08, .02], .08, False, .02, 3.)
    grey, brass, tin, rose = hexa("6e6a74"), hexa("a8904c"), hexa("8c9096"), hexa("d06a90")
    # Il letto: coperte a strati, un cuscino, il bordo di paglia
    h = y(NEST[0], NEST[2]); nest(s, NEST + V(0, h, 0), 1.2, [hexa(c) for c in ("8a7a5c", "6c5e4a", "a09070")], 300, .78, .3, 1.2)
    for i, (dx, dz, w, d, c, t) in enumerate(((0, 0, 2.1, 1.5, "5c6a7c", 12), (.25, .1, 1.7, 1.2, "8c4a4c", -16), (-.3, .2, 1.3, 1.0, "7c7448", 34))): rag(s, NEST + V(dx, h + .06 + .05 * i, dz), w, d, hexa(c), t, i, 6, .1)
    lathe(s, "cloth", NEST + V(.7, h + .2, -.45), [(0, -.12), (.42, -.06), (.48, .04), (.36, .13), (0, .17)], hexa("b8b0a0"), 9, rot(12, 0, -14))
    # Il mucchio: pentole, stivali, cappelli, campane, un quadro, uno specchio, un ombrello, libri, bottiglie
    base = lambda x, z: y(x, z, 1.8)
    for i in range(6): s.ball("soil", LOOT + V(-1.4 + .55 * i, -.15, -.5 + .2 * (i % 2)), (.7, .5 + .1 * (i % 3), .6), .2, False)
    s._solid = None
    def pot(x, z, r, up, c, t, sides=10): lathe(s, "iron", (x, base(x, z) + up, z), [(0, 0), (r * .8, .02), (r, r * .5), (r * .92, r), (r * 1.06, r * 1.06), (r * .84, r), (r * .8, r * .4), (0, r * .3)], c, sides, t)
    pot(-6.4, -3.3, .5, .02, tin, rot(0, 0, 24)); pot(-3.1, -3.5, .34, .02, brass, rot(70, 40, 0)); pot(-4.4, -4.5, .5, .02, hexa("7a5a48"), rot(0, 0, 0), 11)
    def boot(x, z, up, turn, c): q = V(x, base(x, z) + up, z); M = turn; lathe(s, "cloth", q, [(.15, .08), (.14, .3), (.16, .52), (.12, .5), (0, .3)], c, 8, M); s.slab("cloth", q + M @ V(.12, .08, 0), (.24, .085, .12), M, c * .9); s.slab("cloth", q + M @ V(.12, -.02, 0), (.27, .03, .135), M, c * .45)
    boot(-2.6, -3.0, .05, rot(0, 160, 0), hexa("6a4a3a")); boot(-3.75, -3.0, .06, rot(0, 30, 80), hexa("54484a")); boot(-5.0, -3.2, .06, rot(0, 80, 84), hexa("6a4a3a"))
    def hat(x, z, up, t, c, band): q = V(x, base(x, z) + up, z); lathe(s, "cloth", q, [(.5, 0), (.48, .05), (.26, .07), (.24, .32), (.16, .38), (0, .34)], [c, c, band, c, c], 11, t)
    hat(-4.1, -3.5, .42, rot(8, 0, -12), hexa("4c5a58"), hexa("a8904c")); hat(-2.2, -4.1, .1, rot(-20, 0, 16), hexa("7c6448"), hexa("703a3c"))
    def bell(x, z, up, r, t): q = V(x, base(x, z) + up, z); lathe(s, "iron", q, [(r, 0), (r * .92, r * .2), (r * .66, r * .8), (r * .5, r * 1.2), (r * .2, r * 1.36), (0, r * 1.36)], brass * 1.1, 10, t)
    bell(-4.75, -2.55, .02, .3, rot(0, 0, 18)); bell(-1.7, -3.5, .02, .2, rot(0, 0, -8))
    M = rot(68, 14, 0); q = V(-5.6, base(-5.6, -4.2) + .72, -4.35); [s.slab("bits", q + M @ V(*c), sz, M, brass * .9) for c, sz in (((0, 0, .72), (.62, .06, .08)), ((0, 0, -.72), (.62, .06, .08)), ((.58, 0, 0), (.08, .06, .8)), ((-.58, 0, 0), (.08, .06, .8)))]; s.slab("bits", q, (.54, .02, .68), M, hexa("4c5a50")); lathe(s, "bits", q + M @ V(0, .025, .12), [(.26, 0), (0, .02)], hexa("b8a088"), 9, M); s.slab("bits", q + M @ V(0, .03, -.32), (.36, .012, .24), M, hexa("5c3c3c"))
    q = V(-3.2, base(-3.2, -4.5) + .55, -4.6); M = rot(76, -8, 0); lathe(s, "iron", q, [(.46, -.03), (.52, .03), (.42, .06)], brass, 14, M); lathe(s, "glow", q, [(.43, .04), (0, .045)], hexa("8a98b8"), 14, M, .35)
    a, b = V(-2.0, base(-2, -4.6), -4.5), V(-1.55, base(-2, -4.6) + 1.5, -5.0); rod(s, "iron", a, b, .025, grey, 5); w = unit(b - a); x = unit(np.cross(w, V(0, 0, 1))); z = np.cross(x, w); lathe(s, "cloth", a, [(.05, .15), (.13, .5), (.17, .95), (.05, 1.2)], hexa("4c4a68"), 7, np.stack([x, w, z], 1))
    for i in range(7): s.slab("bits", V(-5.9, base(-5.9, -3.0) + .05 + .11 * i, -3.0), (.27, .05, .2), rot(y=g.uniform(-25, 25)), hexa(("7c4a44", "4c6460", "8a7448", "54506c")[i % 4]))
    for x, z, c, t in ((-2.9, -2.55, "5c8a74", 0), (-3.25, -2.7, "8a6a3c", 0), (-1.35, -4.0, "6a7c98", 84), (-4.6, -2.8, "5c8a74", 86)): lathe(s, "crystal", (x, base(x, z) + (.1 if t else 0), z), [(0, 0), (.11, 0), (.12, .26), (.05, .38), (.05, .5), (0, .5)], hexa(c), 7, rot(0, 20, t), .06)
    # La lanterna accesa, appesa a una radice; un mazzo di chiavi
    L = V(-1.6, 2.75, -3.0); rod(s, "iron", L + V(0, .4, 0), L + V(0, 1.7, 0), .012, grey, 4); lathe(s, "iron", L, [(.2, -.26), (.2, -.2), (0, -.2)], grey, 8); lathe(s, "iron", L, [(.19, .2), (.12, .32), (.04, .4), (0, .4)], grey, 8); lathe(s, "glow", L, [(0, -.18), (.13, -.14), (.14, .1), (0, .18)], hexa("ffd890"), 8, None, 1.); [rod(s, "iron", L + V(np.cos(t) * .18, -.22, np.sin(t) * .18), L + V(np.cos(t) * .18, .22, np.sin(t) * .18), .014, grey, 4) for t in np.arange(6) * 1.047]
    K = V(2.35, 2.2, -2.9); rod(s, "iron", K, K + V(0, 1.6, .05), .01, grey, 3); [(rod(s, "iron", K, K + V(.13 * np.sin(t), -.42, .13 * np.cos(t)), .018, brass, 4), s.lump("iron", K + V(.15 * np.sin(t), -.48, .15 * np.cos(t)), .05, brass, 1., seed=i)) for i, t in enumerate((0, 1.4, 2.9, 4.4))]
    # Il miele: la pentola rovesciata, la chiazza lucida, i favi
    f = y(FOOD[0], FOOD[2]); lathe(s, "bits", FOOD + V(-.25, f + .36, -.35), [(0, -.4), (.3, -.38), (.42, -.1), (.40, .18), (.26, .32), (.3, .4), (.22, .38), (.2, .1), (0, 0)], hexa("a86a44"), 11, rot(14, 0, -66)); honey = hexa("f0a020")
    for k in range(14): t, t2 = 2 * np.pi * k / 14, 2 * np.pi * (k + 1) / 14; rr = lambda e: .42 + .13 * np.sin(e * 3 + 1); c = FOOD + V(.45, f + .035, .12); s.tri("glow", c + V(0, .03, 0), c + V(np.cos(t2) * rr(t2) * 1.4, 0, np.sin(t2) * rr(t2) * .75), c + V(np.cos(t) * rr(t) * 1.4, 0, np.sin(t) * rr(t) * .75), honey, .22, True)
    for i in range(3): q = FOOD + V(-.9 + .25 * i, f + .12, .35 - .2 * i); M = rot(20 + 20 * i, 40 * i, 10); s.slab("bits", q, (.24, .07, .18), M, honey * .8); [lathe(s, "bits", q + M @ V(-.14 + .14 * (j % 3), .071, -.08 + .15 * (j // 3)), [(.055, 0), (0, .004)], hexa("6a3c14"), 6, M) for j in range(6)]
    # I funghi con l'occhio, sulle radici e per terra; e quelli rosa, che fanno luce
    def eye(at, r, way, shut=0.):
        at = V(*at); w = unit(V(*way)); x = unit(np.cross(V(0, 1, 0), w)); M = np.stack([x, w, np.cross(x, w)], 1); flesh = hexa("8a5068"); lathe(s, "cap", at - w * r * .8, [(r * .5, -r * .3), (r * 1.05, .35 * r), (r * 1.0, r), (r * .74, r * 1.35)], flesh, 9, M); lathe(s, "glow", at - w * r * .8, [(r * .80, r * 1.05), (r * .62, r * 1.42), (0, r * 1.62)], hexa("f0e4c0"), 9, M, .5); lathe(s, "glow", at - w * r * .8, [(r * .40, r * 1.56), (0, r * 1.70)], hexa("ff9a2c"), 8, M, 1.); s.slab("bits", at + w * r * .92, (r * .05, r * .03, r * .24), M, hexa("180c10"))
        if shut: lathe(s, "cap", at - w * r * .8 + V(0, r * .06, 0), [(r * 1.0, r * .9), (r * .72, r * 1.55), (r * .2, r * 1.76)], flesh * .85, 9, M @ rot(x=-26 * shut))
    for at, r, w in (((-6.05, 2.5, -3.9), .22, (.5, -.1, 1)), ((-6.2, 1.9, -3.75), .15, (.6, 0, 1)), ((-2.35, 3.3, -6.4), .24, (.2, -.2, 1)), ((2.0, 3.0, -6.2), .2, (-.1, -.2, 1)), ((2.2, 2.45, -6.25), .14, (-.2, 0, 1)), ((6.0, 3.1, -4.4), .26, (-.5, -.2, 1)), ((6.35, 2.4, -4.5), .16, (-.5, 0, 1)), ((-.2, 4.35, -2.5), .22, (0, -.5, 1)), ((3.0, 4.2, -2.6), .16, (-.2, -.5, 1)), ((-7.4, 1.4, -1.3), .2, (.8, 0, .7))): eye(at, r, w)
    for i in range(26):
        x, z = g.choice((-1, 1)) * g.uniform(.4, 7.6), g.uniform(-6.6, -4.9) if i % 2 else g.uniform(-1.4, 1.8)
        if abs(x) < 5 and z > -1.6 and z < -.8: continue
        t = g.uniform(.2, .6); mushroom(s, (x, y(x, z, 2.), z), t, t * .5, rose * g.uniform(.8, 1.1), hexa("a88a98"), .45, g.uniform(-14, 14), None, hexa("ffb0d0"), 7)
    # Ossa vecchie, foglie morte, sassi, unghiate chiare sulle radici
    for i in range(9): x, z = g.uniform(-1.5, 3.5), g.uniform(-1.2, 1.6); a = g.uniform(0, 3.1); o = V(x, y(x, z) + .05, z); e = V(np.cos(a), .05, np.sin(a)) * .24; rod(s, "bits", o - e, o + e, .03, hexa("c8bca8"), 5); [s.lump("bits", o + e * sg, .055, hexa("d0c4b0"), .9, seed=i) for sg in (1, -1)]
    for i in range(110): x, z = g.uniform(-8, 8), g.uniform(-6.5, 3.4); a = g.uniform(0, 6.3); s.leaf("leaf", (x, y(x, z, 2.) + .04, z), (np.cos(a), .06, np.sin(a)), g.uniform(.2, .36), .09, hexa(("5c4a44", "6c5648", "4c4048")[i % 3]), .1)
    scatter(s, 40, (-7, 7, -5, 3.2), [(NEST[0], NEST[2], 1.6), (FOOD[0], FOOD[2], 1.), (LOOT[0], LOOT[2], 2.2)], (.05, .15), hexa("5c5660"))
    # Fuori: altri alberi morti nella nebbia
    for x, z, r in ((-9, -17, .8), (-3, -20, 1.0), (4.5, -18, .7), (10, -22, 1.1), (15, -16, .8), (-15, -20, 1.0)): rod(s, "far", (x, -1, z), (x + .6, 11, z), r, hexa("4c4458"), 7, 0., r * .5); [rod(s, "far", (x + .3, t, z), (x + .3 + d, t + 2.4, z), r * .35, hexa("4c4458"), 5, 0., .04) for t, d in ((4, 2.6), (5.4, -2.8), (7, 2.0))]
    def soil(c, n, g): t = np.where(noise(c.T, .7, 8)[:, None] > 0., hexa("5c505a"), hexa("50464e")); path = (np.abs(c[:, 2] + 2.2) < .5) & (np.abs(c[:, 0]) < 4.2); t[path] = hexa("7c6a68"); t[(noise(c.T, .9, 9) > .4) & ~path] = hexa("74485e"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    def bark(c, n, g): t = hexa("6e6068") * (.8 + .34 * noise(c.T, (2.6, .7, 2.6), 62))[:, None]; t[noise(c.T, (6., .8, 6.), 63) > .5] *= .55; t[(noise(c.T, .8, 64) > .42)] = hexa("7c4c62"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    parts = {"soil": s.skin("soil", 6000, soil, (.7, .5)), "root": s.skin("root", 11000, bark, (.8, .5))}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(among=("soil",)), nest=[NEST[0], h + .2, NEST[2] + .1])
