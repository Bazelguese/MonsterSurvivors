"""Le cose che si trovano negli habitat: pezzi torniti, ingranaggi, funghi, nidi, mattoni, catene."""
import numpy as np
from habitat_core import V, unit, hexa


def rot(x=0., y=0., z=0.):
    x, y, z = np.radians((x, y, z)); c, s = np.cos, np.sin
    return np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]) @ np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])


def lathe(s, group, at, prof, color, sides=9, turn=None, glow=0., both=False, tone=.22):
    """Un pezzo tornito: prof = [(raggio, quota)...] dal basso. Un colore solo, o uno per giro."""
    M = np.eye(3) if turn is None else turn; at = V(*at); R = [[at + M @ V(np.cos(2 * np.pi * k / sides) * r, y, np.sin(2 * np.pi * k / sides) * r) for k in range(sides)] for r, y in prof]
    for i in range(len(prof) - 1):
        c0 = color[i] if isinstance(color, list) else color; g = glow[i] if isinstance(glow, (list, tuple)) else glow
        for k in range(sides):
            j = (k + 1) % sides; c = c0 * (1 - tone + tone * (.5 + .5 * np.sin(k * 2.1 + i)))
            if prof[i][0] > 1e-4: s.tri(group, R[i][k], R[i + 1][k], R[i][j], c, g, both)
            if prof[i + 1][0] > 1e-4: s.tri(group, R[i][j], R[i + 1][k], R[i + 1][j], c, g, both)


def rod(s, group, a, b, r, color, sides=6, glow=0., r2=None):
    a, b = V(*a), V(*b); w = unit(b - a); x = unit(np.cross(w, V(0, 0, 1) if abs(w[2]) < .9 else V(1, 0, 0))); z = np.cross(x, w); M = np.stack([x, w, z], 1); n = np.linalg.norm(b - a); q = r if r2 is None else r2
    lathe(s, group, a, [(0, 0), (r, 0), (q, n), (0, n)], color, sides, M, glow)


def wire(s, group, a, b, sag, r, color, n=10, glow=0.):
    a, b = V(*a), V(*b); P = [a + (b - a) * t - V(0, 4 * sag * t * (1 - t), 0) for t in np.linspace(0, 1, n)]
    for p, q in zip(P[:-1], P[1:]): rod(s, group, p, q, r, color, 4, glow)
    return P


def chain(s, group, a, b, sag, size, color):
    P = wire_points(a, b, sag, max(3, int(np.linalg.norm(V(*b) - V(*a)) / (size * 1.5))))
    for i, (p, q) in enumerate(zip(P[:-1], P[1:])):
        d = unit(q - p); x = unit(np.cross(d, V(0, 0, 1) if i % 2 else V(1, 0, .3))); m = (p + q) / 2; l = np.linalg.norm(q - p) * .62; w = size * .42; t = size * .13
        for sgn in (1, -1): rod(s, group, m + x * w * sgn - d * l, m + x * w * sgn + d * l, t, color, 4)
        for sgn in (1, -1): rod(s, group, m - x * w + d * l * sgn, m + x * w + d * l * sgn, t, color, 4)


def wire_points(a, b, sag, n): a, b = V(*a), V(*b); return [a + (b - a) * t - V(0, 4 * sag * t * (1 - t), 0) for t in np.linspace(0, 1, n)]


def gear(s, group, at, r, turn, color, teeth=10, thick=.09, hole=.3):
    at = V(*at); P = lambda a, q, h: at + turn @ V(np.cos(a) * q, h, np.sin(a) * q); n = teeth * 2
    for i in range(n):
        a, b = 2 * np.pi * i / n, 2 * np.pi * (i + 1) / n; q = r if i % 2 else r * 1.2; c = color * (.85 + .2 * (i % 2)); I = r * hole
        for h, up in ((thick * r / .5, 1), (-thick * r / .5, -1)):
            A, B, C, D = P(a, I, h), P(b, I, h), P(b, q, h), P(a, q, h); (s.tri(group, A, D, C, c), s.tri(group, A, C, B, c)) if up > 0 else (s.tri(group, A, C, D, c), s.tri(group, A, B, C, c))
        h = thick * r / .5; A, B, C, D = P(a, q, h), P(b, q, h), P(b, q, -h), P(a, q, -h); s.tri(group, A, D, C, c * .7); s.tri(group, A, C, B, c * .7); A, B, C, D = P(a, I, h), P(b, I, h), P(b, I, -h), P(a, I, -h); s.tri(group, A, C, D, c * .55); s.tri(group, A, B, C, c * .55)
        o = r * 1.2 if (i + 1) % 2 == 0 else r; A, B = P(b, q, h), P(b, o, h); C, D = P(b, o, -h), P(b, q, -h); s.tri(group, A, B, C, c * .7, 0, True); s.tri(group, A, C, D, c * .7, 0, True)


def mushroom(s, at, tall, wide, cap, stem, glow=0., lean=0., spots=None, under=None, sides=10):
    M = rot(z=lean); at = V(*at); st = [(wide * .20, 0), (wide * .13, tall * .3), (wide * .12, tall * .8), (wide * .2, tall)]; lathe(s, "bits", at - V(0, .1, 0), st, stem, 7, M); top = at + M @ V(0, tall - .1, 0)
    lathe(s, "glow" if glow else "cap", top, [(wide * .16, 0), (wide * .98, -wide * .06)], under if under is not None else stem * .8, sides, M, glow * 1.2); lathe(s, "glow" if glow else "cap", top, [(wide * .98, -wide * .06), (wide * .86, wide * .2), (wide * .5, wide * .42), (0, wide * .52)], cap, sides, M, glow)
    if spots is not None:
        for i in range(7): a = i * 2.4; q = wide * (.25 + .09 * i); h = wide * (.5 - .32 * (q / wide) ** 2); s.lump("cap", top + M @ V(np.cos(a) * q, h, np.sin(a) * q), wide * .09, spots, .45, seed=i)


def nest(s, at, r, colors, count=360, squash=.85, high=.32, thick=1., long=(.25, .5)):
    """Un nido intrecciato: fili messi di traverso attorno a una conca."""
    g = s.rng; at = V(*at)
    for i in range(count):
        a = g.uniform(0, 2 * np.pi); inside = i > count * .72; q = r * (g.uniform(0, .8) if inside else g.normal(1., .12)); lift = .05 if inside else .06 + high * max(0, 1 - abs(q / r - 1.) * 4) * g.uniform(.2, 1)
        c = at + V(np.cos(a) * q, lift, np.sin(a) * q * squash); w = V(-np.sin(a), g.uniform(-.25, .3), np.cos(a) * squash) + g.normal(0, .3, 3) * V(1, .3, 1); l = g.uniform(*long)
        s.blade("straw", c - w * l * .5, c + w * l * .5, g.uniform(.014, .03) * thick, colors[int(g.integers(len(colors)))] * g.uniform(.8, 1.1), .03)


def rag(s, at, w, d, color, turn=0., seed=0, n=5, puff=.12):
    """Uno straccio buttato lì, a pieghe."""
    g = np.random.default_rng(seed); M = rot(y=turn); P = [[V(*at) + M @ V((i / n - .5) * w, g.uniform(0, puff) + .02, (j / n - .5) * d) + g.normal(0, .03, 3) * V(1, 0, 1) for j in range(n + 1)] for i in range(n + 1)]
    for i in range(n):
        for j in range(n): c = color * g.uniform(.75, 1.1); s.tri("cloth", P[i][j], P[i][j + 1], P[i + 1][j + 1], c, 0, True); s.tri("cloth", P[i][j], P[i + 1][j + 1], P[i + 1][j], c * .92, 0, True)


def tuft(s, at, n, tall, color, wide=.03, spread=.2):
    for k in range(n): a = s.rng.uniform(0, 6.3); s.blade("leaf", at, V(*at) + V(np.cos(a) * spread, tall * s.rng.uniform(.6, 1.1), np.sin(a) * spread), wide, color * s.rng.uniform(.8, 1.15), .04)


def scatter(s, count, box, avoid, radius, color, group="bits", flat=.75, top=1.4, seed=700):
    g = s.rng
    for i in range(count):
        x, z = g.uniform(box[0], box[1]), g.uniform(box[2], box[3]); r = g.uniform(*radius)
        if all(np.hypot(x - a, z - b) > c for a, b, c in avoid): s.lump(group, (x, s.floor(x, z, top) + r * .3, z), r, color * g.uniform(.8, 1.15), flat, seed=seed + i)


def bolt(s, group, pts, r, color, glow, sides=4):
    for a, b in zip(pts[:-1], pts[1:]): rod(s, group, a, b, r, color, sides, glow)
