"""I volti del Coro: calchi della stessa faccia, uno per espressione. La forma vera è una quota per ogni
punto (relief), fitta quanto si vuole: da lì vengono sia i pochi triangoli della maschera, sia ombre,
pieghe e sporco dipinti nel tessuto. Misure a grandezza 1: alta da -.5 a .5, larga .72, il naso verso +z."""
import json
import struct

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter
from scipy.spatial import Delaunay

from model_core import hexes, noise, ramp

# Ogni volto: quanto cambia dalla faccia ferma. brow = sopracciglia (dentro su, fuori su), lids = quanto sono aperte,
# corner = angoli della bocca (su), wide = quanto è larga, gape = quanto è già aperta, age = guance scavate, lift = zigomi su
CALM = dict(brow=(0, 0), lids=1., corner=-.004, wide=1., gape=0., age=.25, lift=0.)
FACES = [
    ("calmo", CALM),
    ("piange", {**CALM, "brow": (.050, -.030), "lids": .80, "corner": -.040, "wide": .92, "gape": .10, "age": .55}),
    ("canta", {**CALM, "brow": (.030, .020), "lids": 1.12, "corner": .0, "wide": .66, "gape": 1., "age": .60}),
    ("ride", {**CALM, "brow": (.026, .030), "lids": .60, "corner": .038, "wide": 1.36, "gape": .12, "age": .15, "lift": 1.}),
    ("vecchio", {**CALM, "brow": (-.022, -.016), "lids": .72, "corner": -.020, "wide": .96, "gape": 0., "age": 1.25}),
    ("rotto", {**CALM, "brow": (.012, .0), "lids": 1.05, "corner": -.012, "wide": 1., "gape": .05, "age": .45}),
]
EYE = (.152, .085)
EYE_HALF = (.082, .046)
MOUTH = -.262
LIP = .102


SIDE = PchipInterpolator([-.5, -.485, -.45, -.38, -.27, -.12, .05, .20, .33, .43, .485, .5],
                         [.02, .075, .130, .195, .262, .318, .350, .352, .318, .232, .110, .02])


def within(ring, points):
    """Quali punti stanno dentro il giro."""
    inside = np.zeros(len(points), bool)
    for a, b in zip(ring, np.roll(ring, -1, 0)):
        if a[1] != b[1]:
            inside ^= ((a[1] > points[:, 1]) != (b[1] > points[:, 1])) & (points[:, 0] < (b[0] - a[0]) * (points[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
    return inside


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def hill(x, y, cx, cy, sx, sy, turn=0.):
    c, s = np.cos(turn), np.sin(turn)
    a, b = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c
    return np.exp(-(a / sx) ** 2 - (b / sy) ** 2)


def width(y):
    """Mezza larghezza del volto a quest'altezza: tempie, zigomi, mandibola, mento."""
    return np.maximum(SIDE(np.clip(y, -.5, .5)), .02)


def lip_line(x, f):
    """Dove si toccano le labbra."""
    t = np.clip(np.abs(x) / (LIP * f["wide"]), 0, 1.3)
    return MOUTH + f["corner"] * t ** 2 + .008 * np.exp(-(x / .030) ** 2) * (1 - f["gape"])


def brow_line(x, f):
    a = np.abs(x)
    return .178 + .030 * np.sin(np.clip((a - .03) / .24, 0, 1) * np.pi * .75) + f["brow"][0] * np.exp(-((a - .05) / .07) ** 2) + f["brow"][1] * np.exp(-((a - .23) / .08) ** 2)


def relief(x, y, f):
    a = np.abs(x); age, up = f["age"], f["lift"]
    e = np.clip(np.sqrt(x * x + .0004) / np.maximum(width(y), .02), 0, 1)
    tall = np.clip(1 - np.abs(y / .5) ** 3.2, 0, 1)
    z = .235 * (1 - e ** 2.5) ** .72 * tall ** .55
    # fronte tonda, tempie scavate
    z += .020 * hill(a, y, .085, .335, .10, .09) - .022 * hill(a, y, .300, .24, .06, .10)
    # arcata: sporge, e sotto l'orbita affonda
    b = brow_line(x, f)
    z += .042 * np.exp(-((y - b) / .034) ** 2) * ease(.29, .20, a) * (.62 + .38 * ease(.0, .10, a))
    z -= (.088 + .018 * age) * hill(a, y, EYE[0] - .004, EYE[1] + .008, .088, .060)
    z -= .045 * hill(a, y, .062, .105, .028, .040)
    # palpebre: un bordo attorno al buco
    q = np.hypot((a - EYE[0]) / EYE_HALF[0], (y - EYE[1]) / (EYE_HALF[1] * f["lids"]))
    z += .020 * np.exp(-((q - 1.16) / .20) ** 2)
    # borse
    z -= .012 * (.4 + age) * np.exp(-((y - (.018 - .10 * (a - EYE[0]) ** 2)) / .010) ** 2) * ease(.05, .09, a) * ease(.25, .20, a)
    # naso: dorso dritto, punta, ali, base
    long = np.clip((.150 - y) / .255, 0, 1)
    ridge = (.028 + .098 * long ** 1.15) * ease(-.137, -.105, y) * ease(.215, .140, y)
    z += ridge * np.exp(-np.abs(x / (.027 + .020 * long)) ** 2.4)
    z += .020 * hill(x, y, 0, -.083, .032, .026) + .038 * hill(a, y, .053, -.096, .023, .027)
    z -= .030 * hill(a, y, .025, -.122, .013, .009)
    # zigomi e guance
    z += (.030 + .012 * up) * hill(a, y, .232, -.005 + .022 * up, .070, .045, -.5)
    z -= (.012 + .040 * age) * hill(a, y, .212, -.165, .060, .085, .35)
    z += .022 * up * hill(a, y, .165, -.075, .045, .05)
    # la piega dal naso alla bocca
    fold = .072 + (.066 + .030 * up) * ease(-.06, -.29, y) ** .8
    z -= (.007 + .011 * max(age, up)) * np.exp(-((a - fold) / .022) ** 2) * ease(-.31, -.24, y) * ease(-.075, -.11, y)
    # bocca: arco, labbro sopra e sotto, angoli
    z += .030 * hill(x, y, 0, MOUTH - .01, .13, .085)
    line = lip_line(x, f); w = LIP * f["wide"]; inside = ease(w * 1.06, w * .72, a); open_ = .036 * f["gape"]
    ring = np.sqrt(mouth_hole(x, y, f)) if f["gape"] > .5 else None
    if ring is not None:
        z += .028 * np.exp(-((ring - 1.24) / .22) ** 2); inside = inside * 0
    z += .022 * np.exp(-((y - line - .019 - open_) / .015) ** 2) * inside * (1 - .30 * np.exp(-(x / .011) ** 2))
    z += .026 * np.exp(-((y - line + .024 + open_ * 1.9) / .018) ** 2) * inside
    z -= .024 * np.exp(-((y - line) / .0065) ** 2) * ease(w * 1.16, w * .9, a) * (ring is None)
    z -= .012 * hill(a, y, w * 1.10, MOUTH + f["corner"], .018, .022)
    z -= .012 * np.exp(-(x / .012) ** 2) * ease(-.232, -.215, y) * ease(-.135, -.155, y)
    # mento e mandibola
    z -= .020 * hill(x, y, 0, -.345 - open_ * 1.5, .075, .018)
    z += .036 * hill(x, y, 0, -.415, .070, .048) + .014 * hill(a, y, .195, -.300, .05, .06, .8)
    return z


def eye_hole(x, y, f, grow=1.):
    """Meno di 1 dentro l'occhio: una mandorla, più bassa verso il naso."""
    a = np.abs(x); u = (a - EYE[0]) / (EYE_HALF[0] * grow); v = (y - EYE[1] - .010 * u) / (EYE_HALF[1] * grow * f["lids"])
    return np.where(v > 0, np.abs(u) ** 2.0 + np.abs(v) ** 1.7, np.abs(u) ** 1.8 + (np.abs(v) * 1.35) ** 2)


def mouth_hole(x, y, f, grow=1.):
    """Meno di 1 dentro la bocca di chi l'ha già aperta."""
    half = .036 * f["gape"] * 1.9 * grow + .004; w = LIP * f["wide"] * (.86 if f["gape"] < .5 else .80) * grow
    return (np.abs(x) / w) ** 2 + ((y - lip_line(x, f) + .036 * f["gape"] * .5) / half) ** 2


# --- I triangoli ------------------------------------------------------------------------------------
# Un quadrato di tessuto per volto (3 x 2), 400 pixel per unità; sotto, la striscia di buio, occhio e stoffa.
ATLAS = 1024
DENSITY = 400.
TILE = (320, 416)
STRIP = 840
# Nel secondo paio di coordinate: di quanto si sposta un punto a bocca spalancata; 100 = la mano, ferma con la
# maschera; da 200 a 201 = il braccio, dal polso alla spalla (lo piega lo shader), e poi da che parte sta.
HAND, ARM = 100., 200.
MOST = dict(near=230, hand=400, far=84)
# Il polso, dietro la maschera (come arm_wrist in ChoirModelConfig), e da che parte la prende ogni volto: di
# lato (1 a destra, -1 a sinistra) o da sopra la fronte.
WRIST = (.05, -.17, -.20)
GRIPS = [(1, "side"), (-1, "side"), (1, "side"), (-1, "side"), (1, "top"), (-1, "side")]


def tile_uv(k, x, y):
    return np.stack([(k % 3 * TILE[0] + TILE[0] / 2 + np.asarray(x) * DENSITY) / ATLAS, (k // 3 * TILE[1] + TILE[1] / 2 - np.asarray(y) * DENSITY) / ATLAS], -1)


def opened(x, y, f):
    """Di quanto si sposta un punto quando canta a bocca spalancata."""
    more = 1.1 - .55 * f["gape"]; line = lip_line(x, f)
    low = ease(.004, -.004, y - line)
    drop = low * (.050 + .055 * np.exp(-((y - line) / .10) ** 2) * np.exp(-(x / .10) ** 2)) * ease(.36, .16, np.abs(x))
    lift = (1 - low) * .016 * np.exp(-((y - line) / .05) ** 2) * np.exp(-(x / .09) ** 2)
    return -x * .30 * np.exp(-((y - line) / .075) ** 2) * ease(.20, .10, np.abs(x)) * more, (lift - drop) * more


def outline(fine):
    ys = [.5, .475, .40, .27, .10, -.08, -.25, -.39, -.475, -.5] if fine else [.5, .43, .26, .04, -.20, -.39, -.5]
    return [(0. if i in (0, len(ys) - 1) else float(width(y)), y) for i, y in enumerate(ys)]


def half_points(f, fine):
    """I punti di mezza faccia, sulle linee dove un volto gira. Torna anche i giri dei buchi."""
    L = lambda x: float(lip_line(x, f)); B = lambda x: float(brow_line(x, f)); w = LIP * f["wide"]; up = .022 * f["lift"]; g = .036 * f["gape"]
    eye = [(EYE[0] + EYE_HALF[0] * u, EYE[1] + EYE_HALF[1] * f["lids"] * v) for u, v in ((-1, -.06), (-.42, .88), (.45, .90), (1, .06), (.42, -.70), (-.40, -.70))]
    mouth = [(0., L(0) + g + .002), (w * .55, L(w * .55) + g * .8 + .002), (w, L(w)), (w * .55, L(w * .55) - g * 1.5 - .002), (0., L(0) - g * 1.9 - .002)]
    if not fine:
        mouth = [mouth[0], mouth[2], mouth[4]]
        pts = outline(False) + [(0, .33), (0, .175), (0, -.080), (0, -.130), (.072, B(.072)), (.235, B(.235)), (.062, .06), (.066, -.100), (.235, .03),
                                (.152, .060), (.225, -.02 + up), (.200, -.165), (0, L(0) + .038 + g), (w * 1.05 + .02, L(w) - .055), (0, L(0) - .055 - g * 2), (0, -.415), (.105, -.40)]
        return pts, [mouth]
    pts = outline(True) + [(0, .36), (.145, .345), (0, .215), (0, .130), (.050, B(.05)), (.150, B(.15)), (.252, B(.25)), (.030, .115), (0, .02), (.040, .015), (0, -.080), (0, -.128),
                           (.070, -.092), (.048, -.128), (.140, .010), (.238, .000 + up), (.155, -.085 + up), (.225, -.175), (0, L(0) + .034 + g), (.050 * f["wide"], L(.05) + .030 + g),
                           (0, L(0) - .040 - g * 2), (.055 * f["wide"], L(.05) - .036 - g * 2), (w + .050, L(w) - .005), (.095, -.345 - g), (0, -.350 - g), (0, -.430), (.105, -.430)]
    return pts, [eye, mouth]


def mesh_of(k, fine, hands):
    """La maschera k: punti, coordinate del tessuto, spostamenti, triangoli (coi piani separati, a tinta netta)."""
    f = FACES[k][1]
    pts, holes = half_points(f, fine)
    names = {}

    def put(p):
        key = (round(p[0], 5), round(p[1], 5))
        return names.setdefault(key, len(names))
    for p in pts:
        put(p)
    rings = [[put(p) for p in h] for h in holes]
    P = np.array(list(names), float)
    # Si triangola a bocca aperta, se no le labbra che si toccano fanno schegge.
    dx, dy = opened(P[:, 0], P[:, 1], f)
    wide = P + np.stack([dx, dy], 1)
    tri = Delaunay(wide).simplices
    middle = wide[tri].mean(1)
    keep = np.ones(len(tri), bool)
    for ring in rings:
        keep &= ~within(wide[ring], middle)
    cross = lambda a, b: a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]
    area = cross(wide[tri[:, 1]] - wide[tri[:, 0]], wide[tri[:, 2]] - wide[tri[:, 0]])
    tri = np.where((area > 0)[:, None], tri, tri[:, ::-1])[keep & (np.abs(area) > 1e-7)]
    edges = {frozenset(e) for t in tri for e in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}
    for ring in rings:
        for a, b in zip(ring, ring[1:] + ring[:1]):
            if frozenset((a, b)) not in edges and not (P[a, 0] == 0 and P[b, 0] == 0):
                raise SystemExit("%s: il bordo di un buco non torna %s %s" % (FACES[k][0], P[a], P[b]))
    V, T, M, F = [], [], [], []      # posto, tessuto, spostamento, triangoli

    def add(v, uv, move, tris):
        base = sum(len(q) for q in V); V.append(np.asarray(v, float)); T.append(np.asarray(uv, float)); M.append(np.asarray(move, float)); F.append(np.asarray(tris, int) + base)
    z = relief(P[:, 0], P[:, 1], f)
    rim = np.isclose(np.abs(P[:, 0]), np.where(np.abs(P[:, 1]) > .4999, 0, width(P[:, 1])), atol=1e-4)
    z = np.where(rim, 0., z)
    for s in (1, -1):
        way = tri if s > 0 else tri[:, ::-1]
        add(np.stack([P[:, 0] * s, P[:, 1], z], 1), tile_uv(k, P[:, 0] * s, P[:, 1]), np.stack([dx * s, dy], 1), way)
        # I buchi: pareti nere che vanno in fondo; in fondo all'occhio, il rosso.
        for n, ring in enumerate(rings):
            is_eye = fine and n == 0
            q = np.array(ring); r = P[q]; c = np.array([EYE[0], EYE[1]]) if is_eye else r.mean(0) * (0, 1)
            deep = np.concatenate([np.stack([r[:, 0] * s, r[:, 1], z[q]], 1), np.stack([(c + (r - c) * (1.12 if is_eye else .85))[:, 0] * s, (c + (r - c) * (1.12 if is_eye else .85))[:, 1], np.full(len(q), z[q].min() - (.070 if is_eye else .085))], 1)])
            m, move = len(q), np.tile(np.stack([dx[q] * s, dy[q]], 1), (2, 1))
            last = m if is_eye else m - 1
            walls = [t for a in range(last) for b in [(a + 1) % m] for t in ((a, b, m + b), (a, m + b, m + a))]
            floor = [(m, m + a, m + a + 1) for a in range(1, m - 1)]
            dark = np.tile([(24.) / ATLAS, (STRIP + 24.) / ATLAS], (2 * m, 1))
            shown = lambda ts, want: [t if np.cross(deep[t[1]] - deep[t[0]], deep[t[2]] - deep[t[0]]) @ want(t) > 0 else t[::-1] for t in ts]
            inward = shown(walls, lambda t: np.array([c[0] * s, c[1], 9.]) * 0 + np.array([c[0] * s, c[1], deep[list(t)].mean(0)[2]]) - deep[list(t)].mean(0))
            add(deep, dark, move, inward)
            back = shown(floor, lambda t: np.array([0, 0, 1.]))
            uv = dark if not is_eye else np.stack([(96 + (deep[:, 0] * s - c[0]) * s * 330) / ATLAS, (STRIP + 32 - (deep[:, 1] - c[1]) * 330) / ATLAS], 1)
            add(deep, uv, move, back)
    if hands:
        for v, uv, move, tris in held(k):
            add(v, uv, move, tris)
    V, T, M, F = np.concatenate(V), np.concatenate(T), np.concatenate(M), np.concatenate(F)
    # Piani netti, ma non del tutto: la luce sta a metà fra il piano e la curva.
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    good = (np.linalg.norm(n, axis=1) > 1e-9) | (M[F][:, :, 0].min(1) >= ARM - 1); F, n = F[good], n[good]
    key = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].reshape(-1)
    soft = np.zeros((key.max() + 1, 3))
    for c in range(3):
        np.add.at(soft, key[F[:, c]], n)
    flat = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); soft /= np.maximum(np.linalg.norm(soft, axis=1, keepdims=True), 1e-9)
    limb = np.where(M[F][:, :, 0].min(1) >= HAND - 1, .12, .42)[:, None, None]      # la pelle delle mani è tonda, i volti a piani
    N = flat[:, None] * limb + soft[key[F]] * (1 - limb); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
    bent = M[F][:, :, 0] >= ARM - 1; N[bent] = V[F][bent] / np.linalg.norm(V[F][bent], axis=1, keepdims=True)
    return V[F].reshape(-1, 3), N.reshape(-1, 3), T[F].reshape(-1, 2), M[F].reshape(-1, 2)


# --- La mano e il braccio ----------------------------------------------------------------------------
def skin_uv(h, n):
    """Un giro di pelle: h = 0 le dita, 1 la spalla. Il disegno va e torna, così non c'è cucitura."""
    return np.array([((8 + 40 * abs(w / n - .5) * 2) / ATLAS, (STRIP + 70 + 110 * h) / ATLAS) for w in range(n)])


def tube(points, radii, heights, n, flat=1.):
    """Un tubo a n lati lungo i punti, chiuso in punta. flat = quanto è schiacciato."""
    P = np.array(points, float); V, T, F = [], [], []
    side = None
    for q in range(len(P)):
        d = P[min(q + 1, len(P) - 1)] - P[max(q - 1, 0)]; d /= np.linalg.norm(d)
        if side is None:
            side = np.cross(d, [0, 0, 1.] if abs(d[2]) < .8 else [0, 1., 0])
        side = side - d * (side @ d); side /= np.linalg.norm(side); up = np.cross(d, side)
        a = 2 * np.pi * (np.arange(n) + .5) / n
        V.append(P[q] + (np.outer(np.cos(a), side) + np.outer(np.sin(a), up) * flat) * radii[q]); T.append(skin_uv(heights[q], n))
    for q in range(len(P) - 1):
        for a in range(n):
            b = (a + 1) % n; F += [(q * n + a, q * n + b, q * n + n + b), (q * n + a, q * n + n + b, q * n + n + a)]
    F += [(0, a + 1, a) for a in range(1, n - 1)]
    return np.concatenate(V), np.concatenate(T), np.array(F)


def edge_at(how, s):
    """Un punto del contorno, e da lì il verso verso l'interno: di lato s è l'altezza, da sopra è la distanza dal centro."""
    if how != "top":
        return np.array([float(width(s)), s]), np.array([-1., .10])
    y = np.linspace(.2, .5, 400); y = y[width(y) >= abs(s) + 1e-4].max()
    return np.array([s, y]), np.array([-s * .8, -1.])


def held(k):
    """La mano che regge il volto k da dietro, le dita girate sul bordo, e il braccio (diritto: lo piega lo shader)."""
    turn, how = GRIPS[k]; f = FACES[k][1]; out = []; rng = np.random.default_rng(70 + k)
    still = lambda v: np.tile([HAND, 0.], (len(v), 1))
    palm = np.array([.02, -.03, -.135]); wrist = np.array(WRIST)
    # Ogni dito: dove passa il bordo, quanto arriva sulla faccia, quanto è grosso, dove nasce sul palmo.
    if how == "side":
        fingers = [("side", .105, .085, .035, (.13, .085)), ("side", .018, .145, .037, (.14, .025)), ("side", -.070, .150, .036, (.135, -.035)), ("side", -.150, .110, .031, (.115, -.090)), ("thumb", -.105, .120, .043, (-.09, -.07))]
    else:
        fingers = [("top", -.120, .120, .034, (-.075, .10)), ("top", -.036, .165, .037, (-.02, .115)), ("top", .052, .170, .036, (.04, .11)), ("top", .134, .125, .032, (.09, .085)), ("thumb", .150, .075, .042, (-.10, .0))]
    for how_, s, reach, r, root in fingers:
        e, d = edge_at(how_, s + rng.uniform(-.006, .006)); reach *= rng.uniform(.93, 1.07)
        if how_ == "thumb":
            e = e * [-1, 1]; d = np.array([1., .32])
        d = d / np.linalg.norm(d); tip = e + d * reach; joint = e + d * reach * .42
        front = lambda q, up: np.array([q[0], q[1], float(relief(np.array(q[0]), np.array(q[1]), f)) + up])
        bow = max(front(joint, 0)[2], (front(tip, 0)[2] + .02) * .55)      # la nocca sta più alta della pelle: il dito fa arco
        pts = [front(tip, r * .45), np.r_[joint, bow + r * 1.5], np.r_[e - d * r * .9, .070], np.r_[e - d * r * 2.0, .012], np.r_[e - d * r * 1.75, -.070], [root[0], root[1], -.135]]
        v, uv, tri = tube(pts, [r * .52, r * .98, r * 1.04, r * 1.12, r * 1.05, r * 1.10], [0, .11, .18, .23, .28, .36], 5)
        out.append((v * [turn, 1, 1], uv, still(v), tri if turn > 0 else tri[:, ::-1]))
    # Il palmo: un ventaglio schiacciato dalle nocche al polso.
    v, uv, tri = tube([[.035, .10, -.128], palm + [0, .02, 0], palm + [.01, -.08, -.02], wrist + [0, -.02, 0]], [.085, .135, .100, .062], [.34, .40, .46, .52], 5, .36)
    out.append((v * [turn, 1, 1], uv, still(v), tri if turn > 0 else tri[:, ::-1]))
    # Il braccio: per ogni giro solo di quanto sta fuori dall'osso; dove sta l'osso lo sa lo shader.
    # Oltre la spalla c'è una testa tonda, come nei burattini: si vede solo quando il braccio si stacca.
    along = [(0., .058), (.26, .088), (.46, .066), (.53, .078), (.76, .092), (1., .105), (1.05, .092), (1.09, .02)]
    for rings, cloth in ((along, False), ([(.70, .125), (.80, .165), (1., .27)], True)):      # e l'orlo dello strappo da cui esce
        n = 6 if cloth else 5
        a = 2 * np.pi * np.arange(n) / n; V, T, M, F = [], [], [], []
        for q, (h, r) in enumerate(rings):
            rough = r * (1 + (.22 * (rng.random(n) - .5) if cloth else 0)); V.append(np.c_[np.cos(a) * rough, np.sin(a) * rough, np.zeros(n)])
            T.append(np.stack([(200 + 700 * np.abs(np.arange(n) / n - .5) * 2) / ATLAS, np.full(n, (STRIP + 20 + 60 * q) / ATLAS)], 1) if cloth else skin_uv(.50 + .5 * h, n)); M.append(np.c_[ARM + h + (rng.uniform(-.03, .03, n) if cloth and q == 0 else np.zeros(n)), np.full(n, float(turn))])
        for q in range(len(rings) - 1):
            for x in range(n):
                y = (x + 1) % n; F += [(q * n + x, q * n + y, q * n + n + y), (q * n + x, q * n + n + y, q * n + n + x)]
        out.append((np.concatenate(V), np.concatenate(T), np.concatenate(M), np.array(F)))
    return out


# --- Il tessuto --------------------------------------------------------------------------------------
PLASTER = [hexes("17120f 3b322b 6b5f52 988a78 bcae99 d6c9b3"), hexes("121314 33353a 5e6166 8a8c8c b0b0ab cdcbc2"), hexes("1a110d 45332a 77604f a48a73 c4ab92 dbc7ae"),
           hexes("1b1210 48342e 7d6156 aa8b7c cbae9d e2cbb9"), hexes("14120e 383326 675e49 938770 b5a98f cfc3a8"), hexes("131212 383534 68625e 968e87 bab1a8 d6cdc2")]
CLOTH = hexes("020204 07080c 0e1118 191f2a 2a3442 3c4a59")
RED = (255, 44, 26)
GLOW = 128


def cracks(x, y, seeds, rough=.02):
    """Crepe che partono da un punto e vanno a zig zag: quanto è vicina la più vicina."""
    near = np.full(x.shape, 9.)
    for sx, sy, angle, long, seed in seeds:
        rng = np.random.default_rng(seed); p = np.array([sx, sy]); a = np.radians(angle)
        for step in range(int(long / .035)):
            q = p + .035 * np.array([np.cos(a), np.sin(a)]); d = q - p
            t = np.clip(((x - p[0]) * d[0] + (y - p[1]) * d[1]) / (d @ d), 0, 1)
            near = np.minimum(near, np.hypot(x - p[0] - d[0] * t, y - p[1] - d[1] * t) + .0011 * step * .3); p = q; a += rng.normal(0, .55)
    return near


SPLITS = {0: [(.20, .47, -110, .22, 2)], 1: [(-.30, .30, -40, .16, 5), (.10, -.49, 80, .14, 8)], 2: [(-.12, .49, -80, .30, 3)], 3: [(.33, .05, 200, .20, 9), (-.05, .49, -95, .20, 4)],
          4: [(-.33, .12, -10, .12, 6), (.16, .46, -120, .34, 7), (-.2, -.36, 60, .16, 12)], 5: [(-.02, .22, -60, .30, 1), (.05, .30, -20, .30, 14), (-.13, .10, -115, .36, 15), (.02, .16, -85, .24, 16)]}


def missing(x, y):
    """Il pezzo che manca al volto rotto: sopra un occhio, col bordo a scheggia."""
    edge = np.array([(.02, .60), (.03, .37), (.10, .335), (.085, .27), (.165, .225), (.25, .245), (.29, .16), (.50, .20), (.50, .60)])
    return within(edge, np.stack([x.ravel(), y.ravel()], 1)).reshape(x.shape)


def paint_tile(k):
    f = FACES[k][1]; w, h = TILE
    cols, rows = np.meshgrid(np.arange(w), np.arange(h)); x = (cols + .5 - w / 2) / DENSITY; y = (h / 2 - rows - .5) / DENSITY
    z = relief(np.clip(x, -width(y), width(y)), y, f); p3 = np.stack([x.ravel(), y.ravel(), z.ravel()], 1)
    N = lambda s, seed: noise(p3 * s, seed).reshape(x.shape)
    if f["age"] > 1:      # il vecchio: rughe sulla fronte e agli angoli degli occhi
        for yy in (.255, .295, .338):
            z = z - .006 * np.exp(-((y - yy - .012 * np.sin(x * 14 + yy * 60) - .02 * np.abs(x)) / .0045) ** 2) * ease(.22, .12, np.abs(x))
        for turn in (-.5, -.1, .35):
            z = z - .005 * np.exp(-((y - .085 - (np.abs(x) - .24) * turn) / .0045) ** 2) * ease(.235, .25, np.abs(x)) * ease(.33, .28, np.abs(x))
    gy, gx = np.gradient(gaussian_filter(z, .8), 1 / DENSITY); n = np.stack([-gx, gy, np.ones_like(z)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    # Ombre vere della forma fitta: luce dall'alto, buche scure a più misure.
    light = n @ (np.array([-.18, .80, .57]))
    hollow = sum(np.clip((gaussian_filter(z, s) - z) * g, -.5, 1) for s, g in ((3, 26), (9, 11), (24, 5)))
    value = .30 + .50 * light - .30 * np.clip(hollow, 0, 2) + .08 * np.clip(-hollow, 0, 1) + .12 * (N(26, 2) - .5) + .10 * (N(80, 3) - .5)
    e = np.abs(x) / width(y); value -= .22 * ease(.80, 1.02, e)
    # sporco che cola e si ferma nelle pieghe
    stain = N(np.array([22, 5, 5]), 7) * ease(.35, .75, N(4, 9)); value -= .22 * stain
    a = np.abs(x)
    # sopracciglia: tratti, non una riga
    brow = np.exp(-((y - brow_line(x, f) - .012) / .012) ** 2) * ease(.030, .06, a) * ease(.265, .20, a)
    hair = brow * (N(np.array([120, 40, 30]), 11) > .40)
    line = lip_line(x, f); wl = LIP * f["wide"]; g = .036 * f["gape"]
    lips = np.clip(np.exp(-((y - line - g * .4 + .004) / (.027 + g * 1.35)) ** 4) * ease(wl * 1.05, wl * .8, a), 0, 1)
    color = ramp(PLASTER[k], value, rows, cols).astype(float)
    if f["gape"] > .5:
        lips = np.exp(-((np.sqrt(mouth_hole(x, y, f)) - 1.22) / .24) ** 2)
    color = color * (1 - lips[..., None] * np.array([.20, .36, .36])) * (1 - .50 * np.clip(brow * 1.5, 0, 1) - .30 * np.clip(hair * 1.3, 0, 1))[..., None]
    socket = np.exp(-(((a - EYE[0]) / .125) ** 2 + ((y - EYE[1] + .01) / .085) ** 2) ** 1.4); color *= 1 - socket[..., None] * np.array([.42, .56, .52])
    if FACES[k][0] == "piange":      # colature nere dagli occhi
        for cx, w0, long in ((.115, .012, .33), (.165, .015, .46), (.205, .009, .22)):
            run = np.exp(-((a - cx - .012 * np.sin(y * 30 + cx * 90)) / w0) ** 2) * ease(EYE[1] - long, EYE[1] - long * .5, y) * (y < EYE[1])
            color *= 1 - .86 * run[..., None] * (N(np.array([60, 18, 9]), 5)[..., None] * .5 + .6).clip(0, 1)
    if FACES[k][0] == "canta":
        soot = np.exp(-((x / .15) ** 2 + ((y - line + .03) / .13) ** 2)); color *= 1 - .50 * soot[..., None]
    near = cracks(x, y, SPLITS[k]); color = np.where((near < .0030)[..., None], color * .16, np.where((near < .0065)[..., None], color * 1.18, color))
    # Per chi non ha i buchi veri: occhio nero, col rosso in fondo.
    color = np.where((eye_hole(x, y, f, 1.04) < 1)[..., None], (5, 4, 7), color)
    if f["gape"] > .5:
        color = np.where((mouth_hole(x, y, f) < 1)[..., None], (5, 3, 5), color)
    alpha = np.full(x.shape, 255)
    dot = np.hypot(a - EYE[0], y - EYE[1] - .002) < .0215 * (.8 + .2 * f["lids"])
    color = np.where(dot[..., None], RED, color); alpha = np.where(dot, GLOW, alpha)
    if FACES[k][0] == "rotto":
        gone = missing(x, y); edge = gaussian_filter(gone.astype(float), 1.6)
        color = np.where(((edge > .02) & ~gone)[..., None], np.array([214, 204, 186]) * (.55 + .3 * N(60, 4))[..., None], color); alpha = np.where(gone, 0, alpha)
    return np.dstack([np.clip(color, 0, 255), alpha]).astype(np.uint8)


def paint_atlas():
    out = np.zeros((ATLAS, ATLAS, 4), np.uint8); out[..., :3] = (4, 3, 6); out[..., 3] = 255
    for k in range(len(FACES)):
        r, c = k // 3 * TILE[1], k % 3 * TILE[0]; out[r:r + TILE[1], c:c + TILE[0]] = paint_tile(k)
    rows, cols = np.mgrid[0:64, 0:64]; d = np.hypot(rows - 31.5, cols - 31.5); eye = out[STRIP:STRIP + 64, 64:128]; eye[d < 8.2] = (*RED, GLOW); eye[(d >= 8.2) & (d < 11)] = (70, 8, 8, 255)
    rows, cols = np.mgrid[0:120, 0:160]; q = np.stack([cols.ravel(), rows.ravel(), rows.ravel() * 0], 1) / 1.
    M = lambda s, seed: noise(q * np.array(s), seed).reshape(rows.shape)      # pelle livida: tendini per il lungo, nocche, unghie scure, sporca verso la spalla
    value = .62 + .14 * (M((.12, .09, 1), 6) - .5) + .10 * (M((.35, .30, 1), 7) - .5) - .62 * ease(66, 119, rows)
    value += .12 * np.exp(-((rows - 14) / 2.5) ** 2) + .16 * np.exp(-((rows - 25) / 3.) ** 2) - .16 * np.exp(-((rows - 19) / 2.) ** 2)      # le nocche prendono luce
    tones = np.array(hexes("0a080a 231d22 443a40 6c5f63 958783 b5a89e"), float); at = np.clip(value, 0, .999) * (len(tones) - 1)      # sfumata: su dita così piccole i toni netti fanno scalini
    skin = tones[at.astype(int)] + (tones[at.astype(int) + 1] - tones[at.astype(int)]) * (at % 1)[..., None]; skin[rows < 9.5] *= (.42, .30, .32)
    out[STRIP + 64:STRIP + 184, :160, :3] = skin
    rows, cols = np.mgrid[0:184, 0:864]; q = np.stack([cols.ravel(), rows.ravel(), rows.ravel() * 0], 1) / 1.
    N = lambda s, seed: noise(q * np.array(s), seed).reshape(rows.shape)
    folds = np.abs(np.sin(cols * .058 + 2.4 * N((.02, .012, 1), 3))) ; value = .30 + .42 * folds * ease(0, 40, rows) + .22 * (N((.30, .05, 1), 5) - .5) + .10 * (N((.5, .5, 1), 6) - .5) - .30 * ease(90, 184, rows) - .18 * ease(26, 0, rows)
    value += .16 * np.exp(-((rows - 58) / 9.) ** 2)      # il bordo piegato del cappuccio prende luce
    out[STRIP:, 160:, :3] = ramp(CLOTH, value, rows, cols, .5)
    return out


# --- Il file -----------------------------------------------------------------------------------------
def write(path, meshes, png):
    """Un file solo con tante forme: {nome: (posto, normale, tessuto, spostamento)}, a triangoli sciolti."""
    blob, views, accessors, nodes, shapes = bytearray(), [], [], [], []

    def view(data, **more):
        while len(blob) % 4:
            blob.append(0)
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data), **more)); blob.extend(data)
        return len(views) - 1

    def accessor(array, kind, code=5126, target=34962, **more):
        data = np.asarray(array).astype("<f4" if code == 5126 else "<u2")
        accessors.append(dict(bufferView=view(data.tobytes(), target=target), componentType=code, count=len(data), type=kind, **more))
        return len(accessors) - 1
    for name, parts in meshes.items():
        whole = np.round(np.hstack(parts), 5); one, index = np.unique(whole, axis=0, return_inverse=True); pos = one[:, :3]
        shapes.append(dict(name=name, primitives=[dict(material=0, indices=accessor(index.reshape(-1), "SCALAR", 5123, 34963), attributes=dict(
            POSITION=accessor(pos, "VEC3", min=pos.min(0).astype("<f4").tolist(), max=pos.max(0).astype("<f4").tolist()), NORMAL=accessor(one[:, 3:6], "VEC3"),
            TEXCOORD_0=accessor(one[:, 6:8], "VEC2"), TEXCOORD_1=accessor(one[:, 8:10], "VEC2")))]))
        nodes.append(dict(name=name, mesh=len(shapes) - 1))
    image = view(png)
    while len(blob) % 4:
        blob.append(0)
    doc = dict(asset=dict(version="2.0", generator="Monster Survivors, forno dei modelli"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=shapes,
               materials=[dict(name="Cloth", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=1))], textures=[dict(source=0, sampler=0)],
               samplers=[dict(magFilter=9728, minFilter=9728)], images=[dict(bufferView=image, mimeType="image/png")], accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(doc, separators=(",", ":")).encode(); text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def make_faces():
    """Le maschere: near_0..5 sul corpo, coi buchi veri; hand_0..5 le mani che le reggono, a parte perché le
    possono mollare; far_0..5 nel volto grande, più povere e senza mano."""
    out = {}
    for k in range(len(FACES)):
        whole = mesh_of(k, True, True); limb = np.repeat(whole[3][:, 0].reshape(-1, 3).min(1) >= 50, 3)
        out["near_%d" % k] = tuple(a[~limb] for a in whole); out["hand_%d" % k] = tuple(a[limb] for a in whole)
    out.update({"far_%d" % k: mesh_of(k, False, False) for k in range(len(FACES))})
    return out


def check_faces(meshes, image):
    wrong = []
    for name, (V, N, T, M) in meshes.items():
        P = V.reshape(-1, 3, 3); front = (M[:, 0] < 50).reshape(-1, 3).all(1) & (T[:, 1].reshape(-1, 3) < STRIP / ATLAS).all(1); most = MOST[name[:-2]]
        if len(P) > most:
            wrong.append("%s: %d triangoli, al massimo %d" % (name, len(P), most))
        n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
        for open_ in (0, .5, 1):
            Q = P[front].copy(); Q[..., :2] += M.reshape(-1, 3, 2)[front] * open_; q = np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0])[:, 2]
            if (q < -1e-6).any():
                wrong.append("%s: con la bocca aperta a %.1f %d pezzi di faccia si rovesciano" % (name, open_, (q < -1e-6).sum()))
        # Ogni bordo della faccia è di due triangoli, o sta sul contorno o su un buco.
        if not np.isfinite(np.hstack([V, N, T, M])).all():
            wrong.append(name + ": punti senza posto")
    if (image[..., 3] == GLOW).sum() < 6 * 300:
        wrong.append("occhi rossi troppo piccoli")
    print("triangoli: " + ", ".join("%s %d (al massimo %d)" % (what, max(len(v[0]) for k, v in meshes.items() if k.startswith(what)) // 3, MOST[what]) for what in MOST))
    return wrong
