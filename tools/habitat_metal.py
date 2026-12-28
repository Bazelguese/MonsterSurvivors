"""L'habitat del Metallo: il ventre di un relitto mezzo sepolto. Si dorme in una caldaia imbottita di corda, si
mastica ferro, e tutto quello che si trova si mette in ordine: gli ingranaggi per misura, i bulloni a mucchi."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise, curve
from habitat_props import *

NEST, HOARD, CHEW = V(5.0, 0, -3.4), V(-3.9, 0, -3.7), V(.7, 0, -2.9)
HULL = [(-.8, -4.9), (.6, -5.75), (2.2, -6.0), (3.8, -5.4), (5.2, -4.0), (6.0, -2.0), (6.3, .2)]


def make():
    s = Set((-13, -1.4, -9), (13, 8, 5), .115, 31); p, g = s.p, s.rng
    s.fill("sand", p[1] - .1 * noise(p, (.45, 0, .45), 3) - .04 * noise(p, (1.5, 0, 1.5), 4) - .05 * np.maximum(np.abs(p[0]) - 4, 0) ** 1.4 - .5 * np.exp(-((p[2] + 6) / 1.2) ** 2) * (1 + .5 * noise(p, (.6, 0, .6), 5)))
    s.ball("sand", (-1.6, .0, .3), (2.1, .16, 1.), .25, True, .03, 1.); s.ball("sand", (-9, 0, 1), (3, 1.9, 3), .6, False, .2, .7); s.ball("sand", (9.4, 0, .4), (2.6, 1.7, 3), .6, False, .2, .7); s.tube("sand", [(-4.6, .56, -2.2), (-2, .56, -2.4), (.5, .54, -1.9), (3, .56, -2), (4.4, .56, -2.4)], [.6] * 5, .25, True, .03, 1.5)
    q = curve([(0, y, z) for y, z in HULL], 26); rust = [hexa(c) for c in ("6e4838", "7d5644", "5c5452", "84624c", "4f5458", "694a40")]
    holes = [(-1.7, 4.7, 1.9), (3.2, 5.4, 1.5), (-6.4, 2.6, 1.0), (7.0, 4.0, 1.2)]
    # Le lamiere, a corsi, coi chiodi; dove manca si vede la notte
    for i in range(0, 24, 2):
        a, b = q[i], q[i + 2]; mid = (a + b) / 2; d = unit(b - a); nrm = V(0, -d[2], d[1]) if d[1] > .1 else V(0, -d[2], d[1]); long = np.linalg.norm(b - a)
        for k in range(-9, 10):
            x = k * 1.3 + (.65 if i % 4 else 0)
            if any(np.hypot(x - hx, (mid[1] - hy) * 1.1) < hr for hx, hy, hr in holes) or g.random() < .02: continue
            M = np.stack([V(1, 0, 0), d, np.cross(V(1, 0, 0), d)], 1) @ rot(y=g.normal(0, 1.2), z=g.normal(0, .8)); c = V(x, mid[1], mid[2]) - M[:, 2] * (-.05 if (i // 2 + k) % 2 else .02); col = rust[int(g.integers(6))] * g.uniform(.85, 1.1); s.slab("sheet", c, (.67, long * .54, .035), M, col)
            for u in (-.55, 0, .55):
                e = c + M @ V(u, long * .44, .06); s.lump("sheet", e, .035, col * 1.25, 1., seed=int(abs(u * 9)))
    # Le coste
    for k in range(-5, 6):
        x = k * 2.35 + .3; top = 25 if k not in (-1, 0) else 15 + 3 * (k + 1)
        for i in range(0, top, 1): a, b = q[i], q[i + 1]; d = unit(b - a); M = np.stack([V(1, 0, 0), d, np.cross(V(1, 0, 0), d)], 1); s.slab("iron", V(x, *(a[1:] + b[1:]) / 2) + M[:, 2] * .18 * (1 if M[2, 2] > 0 else -1), (.10, np.linalg.norm(b - a) * .56, .15), M, hexa("5a4a46") * (.85 + .2 * (i % 2)))
    # L'oblò, e la lampada in gabbia che funziona ancora
    o = V(1.9, 2.75, -5.65); M = rot(x=88); lathe(s, "iron", o, [(.62, -.06), (.78, -.02), (.78, .12), (.60, .16), (.56, .04)], hexa("8c7a54"), 14, M); lathe(s, "glow", o, [(.6, .03), (0, .05)], hexa("7fb8c8"), 14, M, .55)
    for i in range(8): a = i * np.pi / 4; s.lump("iron", o + M @ V(np.cos(a) * .69, .16, np.sin(a) * .69), .05, hexa("b09a6a"), 1., seed=i)
    L = V(-1.3, 3.3, -2.6); wire(s, "iron", (-3.6, 5.6, -3.4), L + V(0, .42, 0), .5, .025, hexa("2c2a2c"), 8); lathe(s, "iron", L, [(.10, .42), (.24, .3), (.26, .22), (0, .22)], hexa("5c6a60"), 9, both=True); lathe(s, "glow", L, [(0, -.22), (.12, -.12), (.14, .08), (.08, .22)], hexa("ffe2a0"), 8, None, 1.)
    for i in range(6): a = i * np.pi / 3; rod(s, "iron", L + V(np.cos(a) * .2, .24, np.sin(a) * .2), L + V(np.cos(a) * .16, -.3, np.sin(a) * .16), .015, hexa("4a4a4c"), 4)
    # La caldaia dove dorme
    y = lambda x, z, t=1.6: s.floor(x, z, t); b = y(NEST[0], NEST[2]); M = rot(y=-34) @ rot(x=88); c = NEST + V(.5, b + .92, -1.0); long = 2.2; lathe(s, "sheet", c - M @ V(0, .9, 0), [(0, -.35), (.8, -.22), (1.18, .05), (1.2, .7), (1.26, .72), (1.26, .86), (1.2, .88), (1.2, long), (1.3, long + .02), (1.3, long + .16)], [rust[k] for k in (0, 1, 3, 2, 2, 2, 1, 2, 2)], 14, M); lathe(s, "sheet", c - M @ V(0, .9, 0), [(1.3, long + .16), (1.12, long + .16), (1.12, long - .5), (1.1, long - 1.2), (1.08, .2), (0, .1)], [hexa(x) for x in ("7c726c", "6e605a", "5c4e4a", "4a3e3c", "3a3030")], 14, M)
    for i in range(14): a = i * 2 * np.pi / 14; s.lump("sheet", c + M @ V(np.cos(a) * 1.25, long - .78, np.sin(a) * 1.25), .06, hexa("a08466"), 1., seed=i)
    rod(s, "sheet", c + V(.3, 1.0, -.2), c + V(.35, 2.3, -.3), .2, rust[1], 8); n = NEST + V(-.32, 0, .35); h = y(n[0], n[2], 1.); nest(s, n + V(0, h, 0), .85, [hexa(x) for x in ("a89878", "8c7c60", "6f7478", "9aa0a4")], 330, .75, .3, 1.2)
    # Il tesoro: ingranaggi in fila per misura contro la parete, bulloni, un bollitore, un orologio, cucchiai
    tin = [hexa(x) for x in ("8a8e92", "a08a5c", "7a5a48", "6c7076", "b08a4a")]
    for i, r in enumerate((.95, .72, .54, .4, .29, .2)): x = HOARD[0] - 2.0 + sum((1.9, 1.5, 1.15, .86, .64)[:i]) * .92 + .1; z = -4.75 + .05 * i; gear(s, "iron", (x, y(x, z, 1.4) + r * 1.12, z), r, rot(x=74, y=4), tin[i % 5], (14, 12, 11, 10, 9, 8)[i])
    for (cx, cz), m, col in (((-4.9, -3.3), 40, tin[0]), ((-3.9, -2.95), 30, tin[4])):
        for i in range(m): a = i * 2.4; q0 = .07 * np.sqrt(i); up = max(0, .3 - q0 * .7); at = V(cx + np.cos(a) * q0, y(cx, cz, 1.) + .05 + up * g.uniform(.6, 1), cz + np.sin(a) * q0 * .8); M2 = rot(*g.uniform(0, 180, 3)); lathe(s, "iron", at, [(0, 0), (.075, 0), (.075, .05), (0, .05)], col, 6, M2); lathe(s, "iron", at, [(.035, .05), (.035, .16), (0, .16)], col * .85, 5, M2)
    k = V(-2.6, y(-2.6, -3.7, 1.), -3.7); lathe(s, "iron", k, [(0, 0), (.3, .02), (.34, .2), (.22, .4), (.1, .44), (.06, .52), (0, .52)], hexa("7d9088"), 10); rod(s, "iron", k + V(.28, .16, 0), k + V(.52, .4, .05), .05, hexa("7d9088"), 6, 0., .03); wire(s, "iron", k + V(-.2, .38, 0), k + V(.2, .38, 0), -.26, .02, tin[2])
    k = V(-5.9, y(-5.9, -3.5, 1.4), -3.5); M2 = rot(x=66, y=16); lathe(s, "iron", k + V(0, .42, 0), [(0, -.05), (.44, -.05), (.46, .06), (.40, .08)], tin[1], 12, M2); lathe(s, "bits", k + V(0, .42, 0), [(.4, .06), (0, .065)], hexa("e6dcc0"), 12, M2); [rod(s, "iron", k + V(0, .42, 0) + M2 @ V(0, .09, 0), k + V(0, .42, 0) + M2 @ V(np.cos(a) * l, .09, np.sin(a) * l), .02, hexa("2a2624"), 4) for a, l in ((.6, .3), (2.4, .2))]
    for i in range(7): x = -1.95 + .16 * i; z = -4.2; h2 = y(x, z, 1.4); rod(s, "iron", (x, h2, z), (x + .02, h2 + .42, z - .14), .018, tin[0], 4); s.lump("iron", (x + .02, h2 + .5, z - .17), (.07, .1, .03), tin[0] * 1.1, 1., seed=i)
    # Quello che sta masticando
    h = y(CHEW[0], CHEW[2], 1.); rod(s, "iron", CHEW + V(-.75, h + .12, .1), CHEW + V(.55, h + .17, -.25), .13, tin[3], 8); gear(s, "iron", CHEW + V(.35, h + .07, .55), .34, rot(6, 0, -5), tin[2], 9)
    for i in range(16): at = CHEW + V(g.normal(0, .6), h + .04, g.normal(.2, .35)); s.lump("iron", at, g.uniform(.03, .08), tin[i % 5], .6, seed=i)
    # Catena dell'ancora, tubi, un barile, il timone
    chain(s, "iron", (-9.6, 5.6, .6), (-6.7, .3, 1.5), .5, .42, hexa("5e5450")); rod(s, "iron", (-8.4, 1.0, -4.7), (8.6, 1.35, -5.35), .12, rust[1], 7); rod(s, "iron", (-8.4, 4.5, -4.75), (3, 4.7, -4.65), .09, hexa("5f6f6c"), 6)
    k = V(-7.3, y(-7.3, -1.9, 1.6), -1.9); lathe(s, "sheet", k, [(0, 0), (.52, 0), (.58, .3), (.6, .32), (.6, .4), (.58, .42), (.58, .85), (.52, 1.15), (0, 1.12)], [rust[i] for i in (0, 1, 3, 3, 3, 2, 4, 0)], 11, rot(z=9)); W = V(7.6, y(7.6, -1.6, 2.) + .9, -1.7); M2 = rot(x=78, y=-30)
    ring = [W + M2 @ V(np.cos(a) * .7, 0, np.sin(a) * .7) for a in np.linspace(0, 2 * np.pi, 17)]; [rod(s, "bits", a, b2, .06, hexa("7a5a40"), 5) for a, b2 in zip(ring[:-1], ring[1:])]; [rod(s, "bits", W, W + M2 @ V(np.cos(a) * 1.0, 0, np.sin(a) * 1.0), .045, hexa("8a6a4c"), 5) for a in np.arange(8) * np.pi / 4]
    for i in range(12): x, z = g.uniform(-7, 7), g.uniform(-1.6, 3); s.slab("bits", (x, y(x, z, 1.4) + .03, z), (g.uniform(.5, .9), .04, .13), rot(g.uniform(-6, 6), g.uniform(0, 180), g.uniform(-6, 6)), hexa("6e5a48") * g.uniform(.75, 1.05))
    scatter(s, 60, (-7.5, 7.5, -4, 3.4), [(NEST[0], NEST[2], 1.5), (CHEW[0], CHEW[2], .8)], (.04, .14), hexa("6a6260"))
    for i in range(34):
        x, z = g.choice((-1, 1)) * g.uniform(4.5, 9), g.uniform(-4.6, 2.4); h2 = y(x, z, 2.2); tuft(s, (x, h2 - .02, z), 5, g.uniform(.4, .9), hexa(("6a7a5a", "7f8560", "55685a")[i % 3]))
    for i in range(24): x = -1.7 + g.normal(0, .9); t = 5.0 + g.uniform(-.2, .6); [s.leaf("leaf", (x + .05 * np.sin(k), t - .2 * k, -4.0 + .1 * k), (np.cos(k * 2.), -.4, np.sin(k * 2.) + .4), .2, .07, hexa("66785a") * g.uniform(.8, 1.1), .3) for k in range(int(g.integers(3, 9)))]
    def sand(c, n, g): t = np.where(noise(c.T, .6, 8)[:, None] > .05, hexa("726658"), hexa("645a50")); path = (np.abs(c[:, 2] + 2.15) < .5) & (np.abs(c[:, 0]) < 4.8); t[path] = hexa("8a7c68"); wet = np.hypot((c[:, 0] + 1.6) / 2.2, (c[:, 2] - .3) / 1.1) < 1.1; t[wet] = hexa("3c3e40"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    parts = {"sand": s.skin("sand", 6000, sand, (.7, .5))}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(), nest=[n[0], h, n[2]])
