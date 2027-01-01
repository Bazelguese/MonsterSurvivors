"""I pezzi del Cercatore fatti triangolo per triangolo, senza scolpirli: costole, speroni, spine, collari con le medagliette, occhi,
musi, denti, guinzaglio. Ognuno torna in un Piece, coi suoi pesi: un osso, o quanto sta fra un osso e il prossimo."""
import numpy as np

import seeker_body as body
from sculpt_core import V, curve, rot, unit

# I collari: su quale tratto del collo (0-1), e di che cuoio sono.
COLLARS = [(.19, 1), (.255, 2), (.34, 0), (.43, 3), (.52, 4), (.61, 1), (.70, 2), (.80, 0)]
# Il guinzaglio: quanto è lungo oltre ai giri attorno al polso, e quante ossa ha.
LEASH_LONG, LEASH_BONES = 1.75, 12
LEASH_FROM = V(-3.2, 3.4, 1.0)      # dove sta steso nella posa di lavoro: lontano da tutto
# Com'è girata la testa dopo metà vita, nella tavola approvata: il collare di lei pende dritto quando la testa sta così.
HEAD_AFTER = rot(12, -6, -15)


class Piece:
    """kind: la materia, per chi dipinge; part: 1 = collo, testa e guinzaglio (spariscono nel buio della pancia), 0 = il resto;
    weights: [(osso, peso di ogni punto)]; tag: quello che serve a dipingerlo."""
    def __init__(self, kind, v, f, weights, part=0, tag=None):
        self.kind, self.v, self.f, self.part, self.tag = kind, np.asarray(v, float), np.asarray(f, int), part, tag
        self.weights = [(weights, np.ones(len(self.v)))] if isinstance(weights, str) else weights


def outward(v, f):
    """Gira i triangoli di una forma chiusa (o quasi) perché guardino in fuori."""
    a, b, c = (v[f[:, k]] - v.mean(0) for k in range(3))
    return f if np.einsum("ij,ij->i", a, np.cross(b, c)).sum() > 0 else f[:, ::-1]


def cord(pts, radii, sides, flat=None, closed=False, tip=False, cap=True, side=None):
    """Un cordone a sezione semplice lungo dei punti. flat: (direzione, quanto è schiacciato lì); tip: finisce a punta.
    Torna punti, triangoli e di quale anello è ogni punto."""
    pts = np.asarray(pts, float)
    n = len(pts)
    t = np.gradient(pts, axis=0) if not closed else np.roll(pts, -1, 0) - np.roll(pts, 1, 0)
    w = np.array(side if side is not None else (flat[0] if flat else V(.3, 1, .2)), float)
    v, f, ring = [], [], []
    for i in range(n):
        d = unit(t[i])
        w = unit(w - d * (w @ d))
        u = np.cross(d, w)
        for k in range(sides):
            a = 2 * np.pi * (k + .5) / sides
            v.append(pts[i] + (w * np.cos(a) * (flat[1] if flat else 1.) + u * np.sin(a)) * radii[i])
            ring.append(i)
    last = n if closed else n - 1
    if tip:
        v[-sides:] = [pts[-1]]
        ring[-sides:] = [n - 1]
        last -= 1
    for i in range(last):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            c, e = ((i + 1) % n) * sides + k, ((i + 1) % n) * sides + (k + 1) % sides
            f += [(a, b, e), (a, e, c)]
    if tip:
        f += [((n - 2) * sides + k, (n - 2) * sides + (k + 1) % sides, (n - 1) * sides) for k in range(sides)]
    elif cap and not closed:
        f += [(0, k + 1, k) for k in range(1, sides - 1)] + [((n - 1) * sides, (n - 1) * sides + k, (n - 1) * sides + k + 1) for k in range(1, sides - 1)]
    v, f = np.array(v), np.array(f)
    return v, outward(v, f), np.array(ring)


def claws(c):
    """Le ultime costole, che si chiudono sulla pancia come dita."""
    out, M = [], body.GUT_TURN
    for k, (b, s, l) in enumerate(c.claws):
        at, side, down, w = c.lip(b), M @ V(s, 0, 0), M @ V(0, -1, 0), M @ V(0, 0, 1)
        p = [at - w * .07 + side * .03, at + w * .10 * l + side * .045, at + w * .21 * l + down * .015, at + w * .27 * l - side * .11 * l + down * .05, at + w * .27 * l - side * .24 * l + down * .09]
        v, f, _ = cord(p, [.046, .044, .037, .028, 0], 4, tip=True, cap=False)
        out.append(Piece("bone", v, f, "claw%d%s" % (k // 2 + 1, "L" if s > 0 else "R"), tag=("lip", at)))
    return out


def horns(c):
    """Gli speroni a gomiti e ginocchia, e le vertebre che sfondano il cappotto."""
    out = []
    for (at, way, r, long), (up, low) in zip(c.spurs, (("armL", "foreL"), ("thighL", "shinL"), ("armR", "foreR"), ("thighR", "shinR"))):
        bend = V(0, -.05, 0)
        v, f, _ = cord([at - way * .04, at + way * long * .22 + bend * .1, at + way * long * .58 + bend * .4, at + way * long + bend], [r * 1.02, r * .80, r * .42, 0], 6, tip=True, cap=False)
        half = np.full(len(v), .5)
        out.append(Piece("bone", v, f, [(up, half), (low, half)], tag=("spur", at)))
    for at, way, r, long in c.thorns:
        v, f, _ = cord([at, at + way * long * .5 + V(0, .01, 0), at + way * long], [r, r * .62, 0], 5, tip=True, cap=False)
        out.append(Piece("bone", v, f, "chest" if at[1] < 2.75 else "upper", tag=("spur", at)))
    return out


def medal(p, r, M, n=8, h=.012):
    """Una medaglietta tonda: due facce e il bordo."""
    g = np.arange(n) * 2 * np.pi / n
    v = np.array([p + M @ V(np.cos(a) * r, np.sin(a) * r, z) for z in (h, -h) for a in g])
    f = [(0, i, i + 1) for i in range(1, n - 1)] + [(n, n + i + 1, n + i) for i in range(1, n - 1)]
    return v, np.array(f + [t for i in range(n) for j in [(i + 1) % n] for t in ((i, n + i, n + j), (i, n + j, j))])


def along_neck(v):
    """Le ossa del collo che tengono questi punti, e quanto: come la pelle lì sotto (seeker_bones.py), se no quando si piega
    affonderebbero."""
    here = np.clip((v - body.NECK_FROM) @ body.NECK_WAY / body.NECK_LONG * body.JOINTS - .5, 0, body.JOINTS - 1)
    return [("neck%d" % (k + 1), np.clip(1 - np.abs(here - k), 0, 1)) for k in range(body.JOINTS)]


def tags(c):
    """Le medagliette: a ogni collare che ce l'ha, il giro di cuoio, il mezzo del collo lì, e il punto più basso a cui è appesa.
    Ognuna ha il suo osso, perché penda sempre verso terra comunque giri il collo."""
    if not hasattr(c, "tags"):
        (q, _R, _x, up), c.tags, c.belts = c.neck, {}, []
        for n, (share, _leather) in enumerate(COLLARS):
            i = int(round(share * (len(q) - 1)))
            c.belts.append(belt_round(c, n, i))
            if n % 4 != 3:
                c.tags["tag%d" % (len(c.tags) + 1)] = n, q[i], c.belts[-1], c.belts[-1][np.argmin((c.belts[-1] - q[i]) @ up)]
    return c.tags


def belt_round(c, n, i):
    """Il giro di un collare, posato sul collo com'è, tendini compresi."""
    (q, R, x, up), t = c.neck, body.NECK_WAY
    lean = .035 * (1 if n % 2 else -1)
    spin = [n * 1.9 + a for a in np.linspace(0, 2 * np.pi, 10)[:-1]]
    return c.rest("skin", np.array([q[i] + (up * np.cos(a) + x * np.sin(a)) * R[i] * 1.15 + t * lean * np.sin(a + n) for a in spin]), .016)


def collars(c):
    """I collari delle creature in cui ha cercato: se li è messi lui, uno dopo l'altro. Ognuno con la sua medaglietta."""
    out, (q, R, x, up), t = [], c.neck, body.NECK_WAY
    hung = {one[0]: name for name, one in tags(c).items()}
    for n, (share, leather) in enumerate(COLLARS):
        i = int(round(share * (len(q) - 1)))
        ring = c.belts[n]
        v, f, _ = cord(ring, [.040] * 9, 4, flat=(t, 1.), closed=True)
        # da cordone quadrato a cinghia: larga lungo il collo, sottile verso la pelle
        o = np.repeat(ring, 4, 0)
        way = o - q[i]
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        v = o + t * ((v - o) @ t)[:, None] * 1.05 + way * np.clip(((v - o) * way).sum(1), -.014, .014)[:, None]
        out.append(Piece("collar", v, f, along_neck(v), 1, leather))
        if n not in hung:
            continue
        low = c.tags[hung[n]][3]
        down = -up
        v, f, _ = cord([low - down * .012, low + down * .062], [.017, .017], 3)
        out.append(Piece("brass", v, f, hung[n], 1))
        size, face = .046 if n % 3 == 0 else .056, np.stack([x, up, np.cross(x, up)], 1) @ rot(0, 25 * np.sin(n * 2.1), 12 * np.sin(n * 1.3))
        at = low + down * .102
        v, f = medal(at, size, face)
        out.append(Piece("medal", v, f, hung[n], 1, (at, size, face, n)))
    return out


def eyeball(p, r, M, n, squash=.7):
    """Un occhio: pochi triangoli."""
    v, f = [p + M @ V(0, 0, r * squash)], []
    for a, b in ((.72, .70), (1., 0.)):
        v += [p + M @ V(np.cos(t) * r * a, np.sin(t) * r * a, r * squash * b) for t in np.arange(n) * 2 * np.pi / n]
    f += [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    f += [t for i in range(n) for t in ((1 + i, 1 + n + i, 1 + n + (i + 1) % n), (1 + i, 1 + n + (i + 1) % n, 1 + (i + 1) % n))]
    return np.array(v), np.array(f)


def snout(o, M, h, ear):
    """Il muso di una creatura, appena un'ombra dietro i suoi occhi: cranio, muso e orecchie. h: mezza distanza fra gli occhi."""
    put = lambda p: o + M @ (np.array(p, float) * h)
    skull = [[(-.95, .1, -.5), (-.45, .95, -.5), (.45, .95, -.5), (.95, .1, -.5), (.55, -.75, -.45), (-.55, -.75, -.45)], [(-.72, .15, -.05), (-.35, .62, -.05), (.35, .62, -.05), (.72, .15, -.05), (.42, -.62, .12), (-.42, -.62, .12)], [(-.34, -.22, .40), (-.16, -.02, .45), (.16, -.02, .45), (.34, -.22, .40), (.24, -.66, .62), (-.24, -.66, .62)]]
    v = [put(p) for ring in skull for p in ring] + [put((0, -.36, .80))]
    f = [t for k in (0, 1) for i in range(6) for j in [(i + 1) % 6] for t in ((k * 6 + i, k * 6 + j, k * 6 + 6 + j), (k * 6 + i, k * 6 + 6 + j, k * 6 + 6 + i))] + [(12 + i, 12 + (i + 1) % 6, 18) for i in range(6)]
    v, f = np.array(v), np.array(f)
    parts = [(v, outward(v, f))]
    shapes = {0: [((.42, .70, -.5), (.95, .45, -.5), (.95, 1.80, -.62))], 1: [((.60, .80, -.45), (.95, .25, -.45), (1.42, -.50, -.15))], 2: [((.28, .85, -.5), (.62, .72, -.5), (.72, 2.30, -.6))]}[ear]
    for s in (1, -1):
        for a, b, e in shapes:
            m = [put(V(*p) * V(s, 1, 1)) for p in (a, b, e)] + [put((V(*a) + V(*b)) / 2 * V(s, 1, 1) + V(0, 0, -.3))]
            m = np.array(m)
            parts.append((m, outward(m, np.array([(0, 1, 2), (1, 3, 2), (3, 0, 2)]))))
    first = np.cumsum([0] + [len(a) for a, _ in parts])
    return np.concatenate([a for a, _ in parts]), np.concatenate([b + k for (_, b), k in zip(parts, first)])


def beasts(c):
    """Chi c'è dentro: occhi a coppie, e dietro i più grandi un muso che si indovina."""
    out, M = [], body.GUT_TURN
    for k, (x, y, z, wide, r, ear) in enumerate(body.BEASTS):
        o = body.GUT + M @ V(x * body.GUT_SIZE[0], y * body.GUT_SIZE[1], z)
        h, bone = wide * body.GUT_SIZE[0], "beast%d" % (k + 1)
        for s in (1, -1):
            p = o + M @ V(s * h, s * .008, 0)
            out.append(Piece("eye", *eyeball(p, r, M, 6 if r > .03 else 5), bone, tag=(p, r)))
        if ear >= 0:
            out.append(Piece("beast", *snout(o - M @ V(0, 0, .030), M, max(h, r * 1.35) * 1.05, ear), bone))
    return out


def tooth(p, M, half, taper):
    x, y, z = half
    v = np.array([p + M @ V(x * a * (1 if q < 0 else taper), y * q, z * b * (1 if q < 0 else taper)) for q in (-1, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    f = np.array([t for i in range(4) for j in [(i + 1) % 4] for t in ((i, j, 4 + j), (i, 4 + j, 4 + i))] + [(4, 5, 6), (4, 6, 7)])
    return v, outward(v, f)


def mouth(c):
    """I denti, gli occhi suoi, e quello che stringe: il collare di lei, con la fibbia e la medaglietta."""
    out, (at, M, size), (_hinge, j) = [], c.head, c.jaw
    hinge = V(0, -.05, -.02)
    q = lambda p: at + M @ np.asarray(p, float) * size
    for i in range(8):
        a = np.radians((i - 3.5) * 19)
        x, z, p = .070 * np.sin(a), .088 + .112 * np.cos(a), rot(0, np.degrees(a), 0)
        out.append(Piece("tooth", *tooth(q((x, -.137 - .004 * (i % 3 == 1), z)), M @ p @ rot(180, 0, 0), V(.0112, .026, .009) * size, .75), "head", 1))
        low = hinge + j @ (V(x * .95, -.146 + .003 * (i % 2), z - .014) - hinge)
        out.append(Piece("tooth", *tooth(q(low), M @ j @ p, V(.0105, .022, .009) * size, .75), "jaw", 1))
    for p, r, turned in c.sight:
        out.append(Piece("eye", *eyeball(p, r, turned, 7), "head", 1, (p, r)))
    # nella tavola pende dritto: qui è girato come la testa
    A = HEAD_AFTER
    Z = M @ A.T @ rot(0, np.degrees(np.arctan2(A[0, 2], A[2, 2])), 0) @ rot(0, 6, 0)
    k, r, n = q((0, -.176, .235)), .215 * size, 14
    ring = np.array([k + Z @ V(np.sin(a) * r, -r + np.cos(a) * r, .03 - .03 * np.cos(a)) for a in np.linspace(0, 2 * np.pi, n + 1)[:-1]])
    # due metà che si aprono dove lo tiene fra i denti, incernierate in basso, dove sta la medaglietta
    open_ = np.vstack([ring, ring[:1]])
    o = np.repeat(open_, 4, 0)
    v, f, _ = cord(open_, [.030 * size] * (n + 1), 4, flat=(Z @ V(0, 0, 1), 1.))
    half = np.repeat(np.clip(np.arange(n + 1) - n / 2 + .5, 0, 1), 4)
    way = o - (k + Z @ V(0, -r, .015))
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    face = Z @ V(0, 0, 1)
    v = o + face * ((v - o) @ face)[:, None] + way * np.clip(((v - o) * way).sum(1), -.014, .014)[:, None]
    out.append(Piece("hers", v, f, [("hersL", 1 - half), ("hersR", half)], 1))
    c.hers = k, Z, r
    c.hinge = ring[n // 2]
    low = ring[n // 2]
    v, f, _ = cord([low + Z @ V(np.sin(a) * .046, -.038 + np.cos(a) * .046, 0) for a in np.linspace(0, 2 * np.pi, 7)[:-1]], [.019] * 6, 3, closed=True)
    out.append(Piece("brass", v, f, "hers", 1))
    p = low + Z @ V(0, -.155, 0)
    out.append(Piece("medal", *medal(p, .085, Z, 9), "hers", 1, (p, .085, Z, 1)))
    b, turned = ring[int(n * .31)], Z @ rot(0, 0, -112)
    x, y, z = V(.012, .036, .050) * size
    v = np.array([b + turned @ V(x * a, y * e, z * g) for a in (-1, 1) for e, g in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    f = np.array([t for i in range(4) for m in [(i + 1) % 4] for t in ((i, m, 4 + m), (i, 4 + m, 4 + i))] + [(0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7)])
    out.append(Piece("brass", v, outward(v, f), "hersL", 1))
    return out


def leash(c):
    """Il guinzaglio: i giri attorno al polso destro, e poi il pezzo libero, che nella posa di lavoro sta steso in disparte."""
    el, wr = c.joints["foreR"], c.joints["handR"]
    a, b = el + (wr - el) * .60, el + (wr - el) * .93
    u = unit(b - a)
    x = unit(np.cross(u, V(.2, 1, .1)))
    y = np.cross(u, x)
    g = np.linspace(0, 4.5 * 2 * np.pi, 32)
    fat = np.interp(g / g[-1], (0, 1), (.083, .070))
    v, f, _ = cord([a + (b - a) * k / g[-1] + (x * np.cos(k) + y * np.sin(k)) * r for k, r in zip(g, fat)], [.023] * len(g), 3, side=u)
    c.leash_from = b + (x * np.cos(g[-1]) + y * np.sin(g[-1])) * fat[-1]      # da qui parte il pezzo libero, e segue l'avambraccio
    out = [Piece("leash", v, f, "foreR")]
    n = LEASH_BONES * 2
    s = np.linspace(0, 1, n + 1)
    v, f, ring = cord(LEASH_FROM + s[:, None] * V(1, 0, 0) * LEASH_LONG, [.022] * (n + 1), 3)
    at = s[ring] * LEASH_BONES
    weights = []
    for k in range(LEASH_BONES + 1):
        weights.append(("leash%d" % (k + 1), np.clip(1 - np.abs(at - k), 0, 1)))
    out.append(Piece("leash", v, f, weights, 1))
    return out


def belt(c):
    """La cintura e la sua fibbia."""
    o, n, mid = np.repeat(c.belt, 4, 0), len(c.belt), c.belt.mean(0)
    v, f, _ = cord(c.belt, [.075] * n, 4, flat=(V(0, 1, 0), 1.), closed=True)
    way = unit_rows((o - mid) * V(1, 0, 1))
    v = o + V(0, 1, 0) * ((v - o) @ V(0, 1, 0))[:, None] + way * np.clip(((v - o) * way).sum(1), -.022, .022)[:, None]
    front = c.belt[np.argmax(c.belt[:, 2])] + V(.05, 0, .024)
    b, g = tooth(front, np.eye(3), V(.062, .066, .014), 1.)
    return [Piece("belt", v, f, "hips"), Piece("brass", b, g, "hips")]


def unit_rows(a): return a / np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-9)


def pieces(c):
    return belt(c) + claws(c) + horns(c) + collars(c) + beasts(c) + mouth(c) + leash(c)
