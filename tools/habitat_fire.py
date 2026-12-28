"""L'habitat del Fuoco: una vecchia fornace crollata, con le braci che non si sono mai spente. Si dorme nel crogiolo
rovesciato, pieno di cenere tiepida; si arrostiscono le castagne sulla pietra vicino al fuoco."""
import numpy as np
from habitat_core import Set, V, unit, hexa, noise
from habitat_props import *

NEST, FOOD, FIRE = V(4.5, 0, -2.9), V(-2.7, 0, -2.7), V(.2, 0, -5.6)
R = 6.9; MID = V(0, 0, -1.2)


def make():
    s = Set((-13, -1.4, -10.5), (13, 8.4, 5), .115, 21); p, g = s.p, s.rng; ang = np.arctan2(p[2] - MID[2], p[0]); far = np.hypot(p[0], p[2] - MID[2])
    high = lambda a: 4.5 + 1.5 * np.sin(a * 2.2 + 1.) + .7 * np.sin(a * 5.1) + .35 * np.sin(a * 13.)
    ground = p[1] - .08 * noise(p, (.6, 0, .6), 3) - .05 * noise(p, (1.6, 0, 1.6), 4); wall = np.maximum(R + .22 - far, p[1] - high(ang) + .25); wall = np.where(p[2] > 2.6, 9, wall)
    s.fill("ash", ground); s.fill("rock", np.maximum(wall, -(R + 2.2 - far)))
    s.ball("rock", (-9.5, 1.5, -6), (3.4, 4.8, 3), .6, False, .5, .5, 5); s.ball("rock", (9.8, 1.2, -5.5), (3.2, 5.4, 3), .6, False, .5, .5, 6)
    doors = [(-np.pi / 2, 1.35, 2.3), (np.radians(-163), 1.15, 2.4), (np.radians(-28), 1.0, 2.1)]
    for a, w, h in doors: c = MID + V(np.cos(a), 0, np.sin(a)) * R; d = V(np.cos(a), 0, np.sin(a)); s.tube("rock", [c - d * 1.2 + V(0, h * .42, 0), c + d * 3 + V(0, h * .42, 0)], [w * 1.0, w], .15, True, flat=h / w * .62)
    s.ball("ash", FIRE + V(0, -.15, 1.1), (1.9, .42, 1.9), .25, True, .05, 2.); s.ball("ash", NEST + V(.6, -.3, -.7), (1.9, .7, 1.4), .4, False, .06, 1.5); s.ball("ash", (-5.4, -.4, -3.4), (1.9, 1.3, 1.5), .4, False, .15, 1.2); s.tube("ash", [(-5.5, .55, -.4), (-2.6, .52, -1.7), (.4, .5, -1.9), (3.4, .52, -1.7), (5, .55, -.6)], [.6, .6, .6, .6, .6], .25, True, .03, 1.5)
    s.ball("rock", (FIRE[0], 1.4, -11.2), (3.2, 3.2, 1.5), .3, False, .2, 1.); s.rough("rock", .14, 1.6, 7)
    # Mattone per mattone, con le bocche ad arco e il bordo rotto
    clay = [hexa(c) for c in ("7c6058", "8a6c60", "6c5450", "927a6c", "5e4c4a")]
    for row in range(26):
        y = .13 + row * .262; n = int(np.pi * 2 * R / .56)
        for k in range(n):
            a = 2 * np.pi * (k + .5 * (row % 2)) / n - np.pi; z = MID[2] + np.sin(a) * R
            if z > 2.3 or y > high(a) + g.uniform(-.25, .2) or g.random() < .03: continue
            if any(abs((a - b + np.pi) % (2 * np.pi) - np.pi) * R < w + .12 and y < h * .5 + np.sqrt(max(0, 1 - (abs((a - b + np.pi) % (2 * np.pi) - np.pi) * R / (w + .12)) ** 2)) * h * .62 for b, w, h in doors): continue
            soot = np.clip(1.25 - np.hypot((a + np.pi / 2) * R, (y - 2.2) * .7) / 3.2, 0, .75); c = clay[int(g.integers(5))] * g.uniform(.85, 1.1) * (1 - soot); out = g.uniform(-.05, .06) + (.12 if g.random() < .04 else 0)
            s.slab("brick", (np.cos(a) * (R - out), y, z), (.125, .12, .262), rot(y=-np.degrees(a) + g.normal(0, 1.5), z=g.normal(0, 1.2)), c)
    for b, w, h in doors:
        for k in range(13):
            t = np.pi * (k / 12.); u = np.cos(t) * (w + .22); y = h * .5 + np.sin(t) * h * .62 + .06; a = b + u / R; s.slab("brick", (np.cos(a) * (R - .14), y, MID[2] + np.sin(a) * (R - .14)), (.16, .20, .11), rot(y=-np.degrees(a)) @ rot(x=np.degrees(t) - 90), hexa("a08066") * g.uniform(.75, 1.05))
    # Il letto di braci, dalla bocca fino a fuori
    for i in range(210):
        t = g.random(); x = FIRE[0] + g.normal(0, .72 + .25 * t); z = FIRE[2] - 1.3 + 3.6 * t
        if abs(x - FIRE[0]) > 1.75: continue
        r = g.uniform(.08, .21); hot = g.random() < .62 - .25 * t; s.lump("glow" if hot else "bits", (x, s.floor(x, z, .6) + r * .4, z), r, hexa(("ff6a24", "ff9a40", "f04a14")[i % 3]) if hot else hexa("2c2422"), .75, .95 if hot else 0., 40 + i)
    for i in range(16): a = i * .39; q = FIRE + V(np.cos(a) * 1.95, 0, 1.1 + np.sin(a) * 1.75); (q[2] > -6.6) and s.lump("bits", (q[0], s.floor(q[0], q[2], .8) + .1, q[2]), g.uniform(.2, .34), hexa("6e625c") * g.uniform(.8, 1.1), .75, seed=260 + i)
    # Carbone, attrezzi, l'incudine, la trave con le catene e il paiolo
    for i in range(80): a = g.uniform(0, 6.3); q = g.uniform(0, 1.6); x, z = -5.5 + np.cos(a) * q, -3.6 + np.sin(a) * q * .8; r = g.uniform(.1, .24); s.lump("bits", (x, s.floor(x, z, 1.6) + r * .3, z), r, hexa("3a3638") * g.uniform(.7, 1.3), .85, seed=300 + i)
    rust, iron = hexa("7a4e3a"), hexa("5c5c62"); by = s.floor(5.6, -.6, .8); lathe(s, "bits", (5.9, by - .05, -.9), [(.46, 0), (.42, .5), (.44, .62), (0, .62)], hexa("6f5a48"), 9); s.slab("iron", (5.9, by + .68, -.9), (.3, .1, .2), rot(y=20), iron); s.slab("iron", (5.9, by + .88, -.9), (.46, .12, .22), rot(y=20), iron * 1.15); rod(s, "iron", (6.25, by + .88, -1.03), (6.85, by + .92, -1.25), .13, iron, 6, 0., .02)
    rod(s, "iron", (-6.4, 4.0, -3.2), (6.2, 4.35, -3.7), .13, rust, 6); [chain(s, "iron", (x, 4.1 + .02 * x, -3.45), (x + d, y, -3.45), 0., .2, iron) for x, d, y in ((-3.2, .1, 2.3), (2.6, -.1, 2.7), (3.3, 0., 1.9), (.3, -.1, 2.35))]
    pot = V(.2, 1.55, -3.45); lathe(s, "iron", pot, [(0, 0), (.36, .06), (.52, .32), (.46, .62), (.54, .7), (.44, .68), (.40, .4), (0, .3)], iron * .9, 10); wire(s, "iron", pot + V(-.48, .66, 0), pot + V(.48, .66, 0), -.42, .025, rust)
    for a, b in (((-3.4, .02, -.9), (-2.1, .1, -.35)), ((-3.5, .02, -.7), (-2.15, .1, -.5))): rod(s, "iron", V(*a) + V(0, .1, 0), V(*b) + V(0, .1, 0), .03, rust, 5)
    # Il crogiolo rovesciato, con cenere e stracci
    b = s.floor(NEST[0], NEST[2], 1.4); c = NEST * V(1, 0, 1) + V(.15, b + .62, -.35); M = rot(y=-28) @ rot(x=72); lathe(s, "iron", c - M @ V(0, .85, 0), [(0, 0), (.72, .05), (1.02, .5), (1.12, 1.15), (1.24, 1.42), (1.27, 1.6)], [hexa(x) for x in ("77625a", "8a7468", "9c8476", "8e7c74", "94847a")], 13, M); lathe(s, "iron", c - M @ V(0, .85, 0), [(1.27, 1.6), (1.12, 1.62), (.98, 1.1), (.86, .5), (0, .3)], [hexa(x) for x in ("8a7a70", "74625a", "5e4c48", "463836")], 13, M)
    mouth = c + M @ V(0, .55, 0); n = NEST * V(1, 0, 1) + V(-.12, 0, .55); h = s.floor(n[0], n[2], 1.); nest(s, n + V(0, h, 0), .82, [hexa(x) for x in ("9a8c7c", "7d6f64", "b0a08c", "8a4a34")], 260, .7, .26); rag(s, n + V(.1, h + .06, -.15), 1.5, 1.1, hexa("8c4434"), 20, 5)
    # La ciminiera ancora in piedi, lontana, col suo filo di brace
    for row in range(34):
        y, r = .2 + row * .3, 1.25 - row * .014; [s.slab("brick", (5.9 + np.cos(a) * r, y, -9.4 + np.sin(a) * r), (.16, .14, .36), rot(y=-np.degrees(a)), clay[(row + int(a * 3)) % 5] * .8) for a in np.arange(11) * 2 * np.pi / 11 + (row % 2) * .28 if row < 28 + 5 * np.sin(a)]
    # Castagne sulla pietra piatta, e le bucce
    f = s.floor(FOOD[0], FOOD[2], .8); lathe(s, "bits", (FOOD[0], f - .05, FOOD[2]), [(.62, 0), (.66, .16), (.5, .22), (0, .22)], hexa("7c7068"), 9)
    for i in range(13): a = i * 2.4; q = .13 * np.sqrt(i); at = FOOD + V(np.cos(a) * q, f + .27 + (.12 if i < 4 else 0), np.sin(a) * q * .8); s.lump("bits", at, (.12, .10, .11), hexa("7a3f22" if i % 4 else "e0b878"), .9, seed=420 + i)
    for i in range(18): x, z = FOOD[0] + g.normal(0, .8), FOOD[2] + .4 + g.normal(0, .4); s.blade("straw", (x, s.floor(x, z, .5) + .03, z), (x + .12, s.floor(x, z, .5) + .07, z + .04), .05, hexa("6a3a22"))
    # Mattoni caduti, erba secca dove entra il cielo
    for i in range(44):
        a = g.uniform(-3.0, -.1); q = R - g.uniform(.5, 1.6); x, z = np.cos(a) * q, MID[2] + np.sin(a) * q
        if abs(x - FIRE[0]) < 2.2 or np.hypot(x - NEST[0], z - NEST[2]) < 1.7: continue
        s.slab("brick", (x, s.floor(x, z, 1.4) + .1, z), (.125, .12, .262), rot(g.uniform(-30, 30), g.uniform(0, 180), g.uniform(-40, 40)), clay[i % 5] * .9)
    scatter(s, 40, (-7, 7, -3, 3.4), [(FIRE[0], -3.6, 2.2), (NEST[0], NEST[2], 1.4)], (.05, .16), hexa("5a504c"))
    for i in range(26): a = g.uniform(-3.0, -.2); x, z = np.cos(a) * R, MID[2] + np.sin(a) * R; tuft(s, (x, high(a) - .05, z), 4, .5, hexa("8a7a50"))
    def ash(c, n, g): d = np.hypot(c[:, 0] - FIRE[0], (c[:, 2] + 3.9) * .8); t = np.where(noise(c.T, .7, 8)[:, None] > .1, hexa("77706c"), hexa("66605e")); t[d < 2.7] = hexa("4c4240"); t[d < 1.9] = hexa("3a2622"); t[(np.abs(c[:, 2] + 1.7 - .06 * c[:, 0] ** 2 * .5) < .55) & (np.abs(c[:, 0]) < 5.6)] = hexa("918880"); return t * g.uniform(.9, 1.1, (len(c), 1)), 0.
    rock = lambda c, n, g: (hexa("55494a") * g.uniform(.8, 1.1, (len(c), 1)), 0.)
    parts = {"ash": s.skin("ash", 5200, ash, (.7, .5)), "rock": s.skin("rock", 5200, rock)}; parts.update({k: s.pieces(k) for k in s.loose})
    return s, parts, dict(ground=s.ground(among=("ash",)), nest=[n[0], h + .1, n[2]], food=[FOOD[0] + .9, 0, FOOD[2] + .15])
