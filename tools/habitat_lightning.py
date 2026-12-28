"""L'habitat del Fulmine: la chioma di un albero enorme colpito tante volte. Il cuore del tronco è aperto, nero, e
dentro la corrente gira ancora; attorno si vive sui rami. Le lampadine raccolte e appese si accendono da sole."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise, curve
from habitat_props import *

NEST, FOOD = V(4.7, 0, -3.0), V(-3.9, 0, -2.7)


def make():
    s = Set((-13, -6, -10), (13, 11, 5), .14, 61); p, g = s.p, s.rng; y = lambda x, z, t=1.5: s.floor(x, z, t)
    # Il tronco, che si apre in due
    s.tube("bark", [(0, -7, -6.2), (0, -2.5, -6.0), (0, 1.0, -6.2)], [3.4, 2.7, 2.6], .4, False, .22, (1.4, .35, 1.4), 3); s.tube("bark", [(-1.3, .4, -6.2), (-2.6, 3.6, -6.6), (-4.4, 7.2, -6.4), (-6.4, 11.5, -6.8)], [1.75, 1.35, 1.05, .8], .5, False, .18, (1.4, .4, 1.4), 4); s.tube("bark", [(1.4, .4, -6.2), (2.5, 3.2, -6.8), (3.9, 6.8, -7.2), (5.2, 11.5, -7.8)], [1.7, 1.3, 1.0, .75], .5, False, .18, (1.4, .4, 1.4), 5)
    s.tube("bark", [(0, -1.6, -3.4), (-.1, 1.0, -4.0), (0, 3.6, -5.0), (0, 6, -6)], [.35, .95, .95, .6], .25, True, .12, 1.4, 6)
    # I rami dove si cammina: larghi, spianati
    def bough(pts, r): s.tube("bark", pts, r, .5, False, .1, (1., 2., 1.), 7, n=22)
    bough([(-1.2, -.95, -4.6), (-3.6, -.72, -3.2), (-6.2, -.55, -2.4), (-9.4, .3, -2.2), (-13, 1.6, -3)], [1.25, 1.05, .85, .6, .4]); bough([(1.2, -.95, -4.6), (3.8, -.75, -3.3), (6.2, -.55, -2.7), (9.2, .1, -3.2), (13, 1.2, -4)], [1.25, 1.15, .95, .6, .4]); bough([(0, -1.0, -4.8), (.2, -.85, -2.6), (-.4, -.9, -.4), (-1.2, -.8, 2.2), (-1.6, -.7, 5)], [1.3, 1.0, .75, .6, .5]); s.ball("bark", (0, -.95, -3.3), (3.4, .95, 1.6), .5, False, .08, 1.5, 8)
    f = s.field["bark"]; walk = (p[1] > -.12) & (p[1] < .9) & (p[2] > -4.6) & (np.abs(p[0]) < 7.4); f[walk] = np.maximum(f, p[1] - .03 - .04 * noise(p, (1.6, 0, 1.6), 9))[walk]
    for pts, r in (([(-4.8, 6.6, -6.2), (-3.0, 6.9, -4.4), (-.6, 6.4, -3.0), (2.2, 6.7, -2.4)], [.5, .38, .26, .1]), ([(3.6, 6, -7), (5.2, 5.8, -5.2), (7.0, 5.0, -4.0), (9.4, 5.2, -3.2)], [.48, .36, .25, .1]), ([(-6.2, -.3, -2.4), (-7.0, 1.2, -2.8), (-7.2, 2.8, -2.6), (-8.0, 4.2, -2.4)], [.42, .3, .2, .08]), ([(6.6, -.3, -2.9), (7.4, 1.4, -3.4), (7.2, 3.0, -3.6)], [.4, .26, .1]), ([(-2.7, 3.8, -6.2), (-4.4, 4.2, -4.8), (-6.4, 3.8, -4.2)], [.4, .28, .1])): s.tube("bark", pts, r, .2, False, .05, 2., 10)
    # Le vene accese dentro il cuore bruciato, e quelle che scappano sulla corteccia
    def vein(a, b, n, r, wild, glow=1., branch=True):
        a, b = V(*a), V(*b); P = [a + (b - a) * t + (g.normal(0, wild, 3) if 0 < t < 1 else 0) for t in np.linspace(0, 1, n)]; bolt(s, "glow", P, r, hexa("ffe45a"), glow)
        if branch: [bolt(s, "glow", [P[i], P[i] + g.normal(0, .25, 3) + V(0, .1, .1), P[i] + g.normal(0, .5, 3) + V(0, .1, .15)], r * .55, hexa("ffd040"), glow) for i in range(1, n - 1, 2)]
    for x, t in ((-.35, 3.6), (.1, 4.4), (.45, 3.2)): vein((x, -.1, -4.75 - abs(x) * .3), (x * .6, t, -5.75), 11, .05, .13)
    for a, b in (((-1.0, 3.9, -5.6), (-3.4, 7.8, -5.7)), ((.9, 3.6, -5.8), (3.3, 7.4, -6.3)), ((-.7, .05, -4.2), (-4.6, .12, -2.2)), ((.8, .05, -4.2), (3.4, .16, -2.35))): vein(a, b, 9, .026, .1, .8, False)
    # Le lampadine appese
    cap, wires = hexa("8a7a5c"), hexa("2e2c30")
    def bulb(at, on, r=.17):
        at = V(*at); lathe(s, "iron", at, [(r * .4, 0), (r * .45, r * .7), (0, r * .75)], cap, 7); lathe(s, "glow" if on else "bits", at, [(0, -r * 2.1), (r * .62, -r * 1.75), (r, -r * 1.05), (r * .62, -r * .35), (r * .38, 0)], hexa("fff0a0") if on else hexa("a8b0a8"), 8, None, 1. if on else 0.)
    for a, b, sag, m, k0 in (((-7.2, 2.9, -2.6), (-1.6, 3.4, -4.9), .7, 6, 0), ((1.5, 3.3, -5.0), (7.2, 3.0, -3.5), .8, 6, 1), ((-.6, 6.4, -3.0), (7.0, 5.0, -4.0), 1.1, 6, 0)):
        P = wire(s, "iron", a, b, sag, .018, wires, 14)
        for k in range(m): q = P[1 + 2 * k] if 1 + 2 * k < 14 else P[-2]; d = .16 + .12 * (k % 3); rod(s, "iron", q, q - V(0, d, 0), .014, wires, 4); bulb(q - V(0, d + .12, 0), (k + k0) % 3 != 2)
    # Il letto: foglie e peli, in un ricciolo di ramo
    h = y(NEST[0], NEST[2]); nest(s, NEST + V(0, h, 0), 1.05, [hexa(c) for c in ("8a8a6a", "a89c78", "6c7458", "c8c0b0", "4a4648")], 420, .8, .36, 1.2)
    for i in range(18): a = i * .9; q = .75 * (i % 3) / 2; s.leaf("leaf", NEST + V(np.cos(a) * q, h + .1, np.sin(a) * q * .75), (np.cos(a + 1), .15, np.sin(a + 1)), .5, .17, hexa(("7a8454", "9a8a50", "646e48")[i % 3]), .2)
    # Frutti: in mucchio e ancora sul ramo; tre bucce
    h2 = y(FOOD[0], FOOD[2]); star = [hexa(c) for c in ("d8a040", "c8783c", "b85a3c")]
    for i in range(12): a = i * 2.4; q = .17 * np.sqrt(i); s.lump("bits", FOOD + V(np.cos(a) * q * 1.2, h2 + .15 + (.24 if i < 4 else 0), np.sin(a) * q * .8), (.17, .17, .17), star[i % 3], .92, seed=30 + i); s.leaf("leaf", FOOD + V(np.cos(a) * q * 1.2, h2 + .3 + (.24 if i < 4 else 0), np.sin(a) * q * .8), (np.cos(a), .5, .3), .16, .06, hexa("6a7c50"))
    for i in range(5): q = V(-5.4 + .28 * i, y(-5.4 + .28 * i, -2.75) + .05, -2.75 + .1 * (i % 2)); [s.leaf("bits", q, (np.cos(a), .35, np.sin(a)), .17, .06, star[i % 3] * 1.1, .8) for a in np.arange(4) * 1.57 + i]
    for x, t, z in ((-6.6, 3.5, -4.2), (-6.1, 3.65, -4.3), (-7.5, 3.6, -2.5), (-5.6, 3.8, -4.4)): rod(s, "leaf", (x, t, z), (x, t - .3, z), .012, hexa("6a7c50"), 3); s.lump("bits", (x, t - .45, z), .16, star[int(-x) % 3], .95, seed=int(-x * 10))
    # Il fogliame, a cuscini
    green = [hexa(c) for c in ("66704c", "56623f", "7c8258", "4a563a")]
    def crown(c, r, n):
        for i in range(n): d = unit(g.normal(0, 1, 3) * V(1, .75, 1)); o = V(*c) + d * r * V(1, .62, .8) * g.uniform(.75, 1.05); w = unit(np.cross(d, g.normal(0, 1, 3))); s.leaf("leaf", o, w + V(0, -.15, 0), g.uniform(.45, .8), g.uniform(.15, .24), green[i % 4] * g.uniform(.75, 1.1), .3, tuple(d))
    for c, r, n in (((-8.6, 5.0, -2.8), 1.7, 110), ((-7.4, 3.6, -4.8), 1.1, 60), ((9.6, 5.7, -3.4), 1.8, 110), ((7.4, 3.7, -3.8), 1.0, 60), ((2.6, 7.4, -2.6), 1.5, 80), ((-1.2, 7.7, -3.4), 1.3, 60), ((-9.8, 1.6, -2.4), 1.2, 60), ((10.2, 1.4, -3.6), 1.2, 60), ((-6.0, 8.6, -5.6), 1.8, 80), ((6.4, 8.8, -6.6), 1.9, 80), ((-3.4, -2.6, -.6), 1.1, 50), ((5.8, -2.4, -1.0), 1.2, 50)): crown(c, r, n)
    # Muschio secco, schegge di vetro dove il fulmine ha toccato, unghiate
    for i in range(60):
        x = g.uniform(-7, 7); z = -2.9 + .25 * abs(x) * .4 + g.uniform(-1.2, .8); t = y(x, z)
        if t < -.4 or np.hypot(x - NEST[0], z - NEST[2]) < 1.3 or np.hypot(x - FOOD[0], z - FOOD[2]) < .9: continue
        (s.lump("moss", (x, t, z), g.uniform(.1, .26), hexa("6e7a50") * g.uniform(.8, 1.1), .35, seed=i), tuft(s, (x, t, z), 3, .3, green[2])) if i % 3 else s.prism("crystal", (x, t - .05, z), V(x, t, z) + V(g.normal(0, .12), g.uniform(.2, .45), g.normal(0, .1)), .045, hexa("e8dca0"), .25)
    # Le nuvole basse e altri alberi lontani
    for x, z, r in ((-16, -26, 2.2), (13, -30, 2.6), (24, -24, 2), (-4, -36, 3)):
        rod(s, "far", (x, -14, z), (x + 1, 7, z), r, hexa("3c4050"), 8, 0., r * .5); [lathe(s, "far", (x + dx, 5 + dy, z + 1), [(0, -1.6), (q, -.6), (q * .8, .8), (0, 1.7)], hexa("444a58"), 9) for dx, dy, q in ((0, 2, 5), (-4, 0, 3.4), (4.4, .6, 3.8))]
    def bark(c, n, g):
        t = hexa("7a6c60") * (.8 + .32 * noise(c.T, (2.2, .5, 2.2), 62))[:, None]; heart = np.hypot(c[:, 0] * 1.15, (c[:, 2] + 4.9) * .8) < 1.25; heart &= (c[:, 1] > -.3) & (c[:, 1] < 4.6); t[heart] = hexa("2a2224"); near = (np.hypot(c[:, 0], (c[:, 2] + 4.9)) < 2.1) & ~heart & (noise(c.T, 1.1, 63) > -.1); t[near] = hexa("463a38"); worn = (n[:, 1] > .7) & (np.abs(c[:, 1]) < .3) & (np.abs(c[:, 0]) < 6.4); t[worn] = hexa("a49078"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    parts = {"bark": s.skin("bark", 12000, bark, (.75, .5))}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(top=1.0), nest=[NEST[0], h + .14, NEST[2] + .1])
