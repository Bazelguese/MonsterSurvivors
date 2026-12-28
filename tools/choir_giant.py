"""Il volto grande del Coro (metà vita): la stessa faccia delle maschere, alta quanto lui, fatta di maschere.
Qui si decide dove sta ognuna sul rilievo, quanto è in luce e chi si volta (buio) in ogni espressione, e
si fa la stoffa che sta dietro: un cappuccio solo, enorme. Misure a grandezza 1 del volto (alto 1)."""
import numpy as np
from scipy.ndimage import gaussian_filter

from choir_faces import CALM, EYE, brow_line, ease, eye_hole, relief, width
from model_core import hexes, noise, ramp

STEP = (.0535, .0610)      # ogni quanto sta una maschera
SIZE = .0715               # quanto è alta una maschera
# Più marcate di quelle piccole: qui un tratto è largo una maschera.
LOOKS = [
    ("calmo", {**CALM, "lids": 1.25, "wide": 1.25, "corner": -.014, "smile": -.014, "drop": 0., "age": .9, "brow": (.012, -.006)}),
    ("spalancato", {**CALM, "lids": 1.65, "wide": 1.10, "gape": 2.0, "smile": -.012, "drop": .050, "age": 1.3, "brow": (.050, .012)}),
    ("sorride", {**CALM, "lids": 1.0, "wide": 1.75, "corner": .080, "smile": .075, "drop": 0., "age": .5, "lift": 1., "brow": (-.024, .034)}),
]
GRID = 261


def cells():
    out = []
    rows = int(.5 / STEP[1])
    for r in range(-rows, rows + 1):
        y = r * STEP[1]
        w = float(width(y)) - SIZE * .30
        n = int(w / STEP[0] - (.5 if r % 2 else 0) + 1e-6)
        xs = [(k + (.5 if r % 2 else 0)) * STEP[0] for k in range(-n - (1 if r % 2 else 0), n + 1)]
        out += [(x, y) for x in xs if abs(x) <= w]
    return np.array(out)


def field(f):
    """Rilievo e luce su una griglia fitta, lisciati alla misura di una maschera."""
    y, x = np.mgrid[.56:-.56:GRID * 1j, -.42:.42:GRID * 1j]
    hy, hx = 1.12 / (GRID - 1), .84 / (GRID - 1)
    z = relief(np.clip(x, -width(y), width(y)), np.clip(y, -.5, .5), {**f, "gape": min(f["gape"], 1.)})
    soft = gaussian_filter(z, (.011 / hy, .011 / hx))
    gy, gx = np.gradient(soft, -hy, hx)
    n = np.stack([-gx, -gy, np.ones_like(z)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    light = np.clip(n @ np.array([-.42, .70, .58]), 0, 1)
    hollow = np.clip((gaussian_filter(z, (.05 / hy, .05 / hx)) - soft) * 16, -.5, 1)
    value = .16 + .92 * light ** 1.25 - .55 * np.clip(hollow, 0, 1) + .25 * np.clip(-hollow, 0, 1)
    a = np.abs(x)
    value -= .40 * np.exp(-(((a - EYE[0]) / .125) ** 2 + ((y - EYE[1]) / .090) ** 2) ** 1.5)
    value -= .30 * np.exp(-((y - brow_line(x, f) + .004) / .022) ** 2) * ease(.03, .07, a) * ease(.28, .22, a)
    value *= 1 - .55 * ease(.72, 1.0, a / width(y))
    return x, y, soft, n, np.clip(value, .05, 1)


def at(grid, p):
    c = np.clip((p[:, 0] + .42) / .84 * (GRID - 1), 0, GRID - 1.001); r = np.clip((.56 - p[:, 1]) / 1.12 * (GRID - 1), 0, GRID - 1.001)
    i, j = r.astype(int), c.astype(int); u, v = r - i, c - j
    if grid.ndim == 3:
        u, v = u[:, None], v[:, None]
    return grid[i, j] * (1 - u) * (1 - v) + grid[i + 1, j] * u * (1 - v) + grid[i, j + 1] * (1 - u) * v + grid[i + 1, j + 1] * u * v


def moved(p, f):
    """Dove va ogni maschera in questa espressione: gli angoli della bocca salgono, la mandibola scende. Torna anche il
    punto del volto da cui prende rilievo e luce: con la mandibola scende anche la pelle."""
    x, y = p.T
    up = f["smile"] * np.clip(np.abs(x) / .20, 0, 1.15) ** 2 * ease(.28, -.20, y)
    down = f["drop"] * ease(-.02, -.33, y)
    return np.stack([x, y + up - down], 1), np.stack([x, y + up], 1)


def dark(p, f):
    """Chi si volta: occhi e bocca sono buio (p = i posti di partenza, prima di muoversi)."""
    x, y = p.T; a = np.abs(x)
    eye = eye_hole(x, y, f, 1.12) < 1
    w = .102 * f["wide"]; line = -4 * STEP[1]
    if f["gape"] > .5:
        mouth = (x / (w * .86)) ** 2 + ((y - line + .5 * STEP[1]) / (STEP[1] * 1.75)) ** 2 < 1
    else:
        mouth = (a < w * 1.02) & (np.abs(y - line) < STEP[1] * .5)
    return eye | mouth, eye


def stacked(p, z, shown):
    """Dove due si coprono, quella più avanti si alza finché non tocca l'altra. Chi è voltata non si vede e non conta."""
    z = z.copy(); done = []
    for i in np.argsort(z + p[:, 1] * 1e-3):
        if not shown[i]:
            continue
        for j in done:
            over = 1.04 - np.hypot((p[i, 0] - p[j, 0]) / (SIZE * .72), (p[i, 1] - p[j, 1]) / SIZE)
            if over > 0:
                z[i] = max(z[i], z[j] + .46 * SIZE * min(over * 7, 1) ** .5)
        done.append(i)
    return z


def build():
    p = cells(); looks = []
    for name, f in LOOKS:
        _x, _y, z, n, value = field(f)
        off, eye = dark(p, f); q, s = moved(p, f)
        looks.append(dict(name=name, p=q, z=stacked(q, at(z, s), ~off), n=at(n, s), light=at(value, s), shown=~off, eye=eye))
    return p, looks


# --- La stoffa dietro --------------------------------------------------------------------------------
AROUND, SHEET = 30, 1024
# Il giro del cappuccio, dal bordo del volto al fondo: quanto è largo (parti del contorno), quanto è avanti.
RINGS = [(.93, -.035), (1.03, .100), (1.11, .235), (1.17, .100), (1.20, -.18), (1.00, -.42), (.58, -.56), (.02, -.60)]
INK = hexes("010102 04050a 0a0d15 131924 202a38 324052")


def shroud(looks):
    """Un cappuccio enorme: il fondo nero dietro le maschere, e la stoffa attorno che scende a terra."""
    V, T, R, F = [], [], [], []

    def grid(v, uv, root):
        base = sum(len(q) for q in V); h, w = v.shape[:2]; V.append(v.reshape(-1, 3)); T.append(uv.reshape(-1, 2)); R.append(np.asarray(root, float).reshape(-1)); s = np.arange(h * w).reshape(h, w) + base
        for a in range(h - 1):
            for b in range(w - 1):
                F.extend([(s[a, b], s[a + 1, b], s[a + 1, b + 1]), (s[a, b], s[a + 1, b + 1], s[a, b + 1])])
    ys = np.linspace(.5, -.5, 13); us = np.linspace(-1, 1, 11)
    p = np.array([[(u * float(width(y)), y) for u in us] for y in ys]); flat = p.reshape(-1, 2)
    z = np.min([at(field(f)[2], flat) for _n, f in LOOKS], 0) - .040
    z -= .035 * np.max([dark(flat, f)[0] for _n, f in LOOKS], 0)
    grid(np.dstack([p, z.reshape(p.shape[:2])]), np.dstack([np.full(p.shape[:2], .02) + (p[..., 0] + .5) * .1, .9 + (p[..., 1] + .5) * .05]), np.zeros(p.shape[:2]))
    turn = np.pi / 2 - 2 * np.pi * np.arange(AROUND + 1) / AROUND; rng = np.random.default_rng(6)
    wild = rng.normal(0, 1, (len(RINGS), AROUND)); wild = np.c_[wild, wild[:, :1]]
    x0 = np.array([np.sign(np.cos(a)) * min(abs(np.cos(a)) * .42, float(width(np.clip(np.sin(a) * .5, -.5, .5)))) for a in turn]); y0 = np.sin(turn) * .5
    rings = []
    for k, (wide, ahead) in enumerate(RINGS):
        lip = 1 <= k <= 4; low = ease(-.05, -.5, y0); w = wild[k] * (.016 if lip else .010) * (k > 0)
        x = x0 * (wide + w) * (1 + (.10, .10, .16, .40, .46, .40, .30, .0)[k] * low); y = y0 * (wide + w) + (.055 * np.exp(-(x0 / .10) ** 2) * (y0 > 0) if lip and k > 1 else 0) + .05 * (k >= 5) * (y0 > 0) * -1
        ground = ease(-.02, -.34, y0) * (k in (4, 5, 6)); y = np.maximum(y * (1 - ground) - .60 * ground, -.60); z = np.full(len(x), ahead) * (1 + (.5, .5, .5, .5, .45, .32, .22, .0)[k] * low * (k >= 3)) + .10 * low * (k == 3) + wild[k] * .012 * lip
        rings.append(np.stack([x, y, z], 1))
    # Quanto resta piantato a terra quando il volto si butta avanti: il dietro, sempre di più scendendo (così la
    # stoffa tesa è un telo in discesa, senza spigoli); l'orlo mai.
    stay = np.array([(0, 0, 0, .10, .38, .72, .92, 1)[k] * np.clip(.5 - rings[k][:, 1] / 1.1, 0, 1) ** .8 for k in range(len(RINGS))])
    v = np.array(rings); long = np.r_[0, np.cumsum([.13, .13, .13, .22, .30, .26, .20])]; long = long / long[-1]
    grid(v, np.stack([np.tile(np.arange(AROUND + 1) / AROUND, (len(RINGS), 1)), np.tile((.01 + .86 * long)[:, None], (1, AROUND + 1))], 2), stay)
    V, T, R, F = np.concatenate(V), np.concatenate(T), np.concatenate(R), np.array(F)
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); good = np.linalg.norm(n, axis=1) > 1e-9; F, n = F[good], n[good]
    key = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].reshape(-1); soft = np.zeros((key.max() + 1, 3))
    for c in range(3):
        np.add.at(soft, key[F[:, c]], n)
    flat = n / np.linalg.norm(n, axis=1, keepdims=True); soft /= np.maximum(np.linalg.norm(soft, axis=1, keepdims=True), 1e-9); N = flat[:, None] * .5 + soft[key[F]] * .5; N /= np.linalg.norm(N, axis=2, keepdims=True)
    return V[F].reshape(-1, 3), N.reshape(-1, 3), T[F].reshape(-1, 2), np.stack([R[F].reshape(-1), np.zeros(len(F) * 3)], 1)


def paint_shroud():
    """Pieghe che partono dall'orlo e vanno dietro, l'orlo girato e cucito, due teli uniti a punti grossi."""
    rows, cols = np.mgrid[0:SHEET, 0:SHEET]; u, v = cols / SHEET, rows / SHEET; a = u * 2 * np.pi; q = np.stack([np.cos(a).ravel(), np.sin(a).ravel(), v.ravel()], 1)
    N = lambda s, seed: noise(q * np.array(s) + 7, seed).reshape(u.shape)
    folds = np.abs(np.sin(a * 11 + 3.2 * N((2, 2, 3), 1) + 1.2 * N((5, 5, 6), 2))); fine = np.abs(np.sin(a * 27 + 5 * N((3, 3, 5), 4)))
    value = .22 + .46 * folds ** .8 + .10 * fine + .16 * (N((40, 40, 14), 5) - .5) + .10 * (N((110, 110, 90), 6) - .5) - .16 * ease(.45, .9, v)
    hem = .01 + .86 * .190; value += .22 * np.exp(-((v - hem) / .012) ** 2) - .28 * np.exp(-((v - hem - .035) / .006) ** 2) - .34 * ease(.11, .02, v)
    dash = (np.abs(v - hem - .024) < .0035) & (np.sin(a * 90) > .1); value = np.where(dash, .95, value)
    for line in (.17, .39, .66, .86):      # i teli: una riga scura e i punti di traverso
        d = u - line - .012 * np.sin(v * 9 + line * 20); value = np.where((np.abs(d) < .0022) & (v > .2), .0, value); value = np.where((np.abs(d) < .009) & (np.sin(v * 210) > .72) & (v > .22), .88, value)
    value = np.where(v > .885, .02, value)
    out = np.full((SHEET, SHEET, 4), 255, np.uint8); out[..., :3] = ramp(INK, value, rows, cols, .5)
    return out


def write_places(path, p, looks):
    """Dove sta ognuna, per il gioco (ChoirFaceData)."""
    line = lambda name, kind, a: "%s = %s(%s)" % (name, kind, ", ".join("%.4g" % x for x in np.asarray(a, float).ravel()))
    text = ['[gd_resource type="Resource" script_class="ChoirFaceData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/choir_face_data.gd" id="1"]', "", "[resource]", 'script = ExtResource("1")', "size = %.4g" % SIZE, "count = %d" % len(p),
            line("cells", "PackedVector2Array", [l["p"] for l in looks]), line("depths", "PackedFloat32Array", [l["z"] for l in looks]), line("normals", "PackedVector3Array", [l["n"] for l in looks]),
            line("lights", "PackedFloat32Array", [l["light"] for l in looks]), line("shown", "PackedFloat32Array", [l["shown"] for l in looks]), "eye_at = Vector2(%.4g, %.4g)" % EYE,
            "eye_depth = %.4g" % at(field(LOOKS[0][1])[2], np.array([EYE]))[0]]
    with open(path, "w") as f:
        f.write("\n".join(text) + "\n")
