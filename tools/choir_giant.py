"""Il volto grande del Coro (metà vita): alto quanto lui, fatto di maschere. I volti sono in choir_looks.py;
qui si decide quale maschera va dove in ognuna, quanto è avanti, e si fa la stoffa che sta dietro: un cappuccio
solo, enorme. Misure a grandezza 1 del volto (alto 1)."""
import numpy as np
from scipy.optimize import linear_sum_assignment

from choir_faces import ease, width
from choir_looks import LOOKS, SIZE, height, jaw, light, place
from model_core import hexes, noise, ramp

BEHIND = .10               # e chi aspetta, ancora più indietro
SPARE = 2                  # quante maschere in più di quelle che servono alla faccia più fitta


BACK = .075                # quanto il fondo nero sta dietro al volto più incavato
MIDDLE, FLAT = .17, .6     # il piano a metà del volto, e quanto resta del rilievo: col naso troppo avanti si coprono


def depth(x, y, f):
    """Quanto è avanti una maschera: il volto disegnato, un po' schiacciato (la luce resta quella del disegno)."""
    return MIDDLE + (height(x, y, f) - MIDDLE) * FLAT


def floor(p):
    """Il fondo nero del cappuccio: dietro a tutti i volti."""
    return np.min([depth(p[:, 0], p[:, 1], f) for f in LOOKS], 0) - BACK


def build():
    """I volti uno per uno: in ognuno le maschere sono le stesse, e ci arrivano facendo meno strada possibile. Chi non
    serve aspetta dietro al fondo nero: non si vede, e chi passa non ci sbatte."""
    drawn = [(f,) + place(f) for f in LOOKS]; count = max(len(p) for _f, p, _s, _k in drawn) + SPARE; looks = []
    g = np.array([(x, y) for y in np.arange(-.36, .37, .10) for x in np.arange(-.24, .25, .08)])
    wait = g[np.abs(g[:, 0]) < width(g[:, 1]) - .06]
    for f, p, s, kind in drawn:
        value, n = light(p, s, kind, f); z = depth(p[:, 0], p[:, 1], f)
        # Due vicine guardano quasi dalla stessa parte: se no, sopra un'orbita, il mento di una urta la fronte dell'altra.
        near = np.exp(-(np.linalg.norm(p[:, None] - p[None], axis=2) / .06) ** 2); n = near @ n; n /= np.linalg.norm(n, axis=1, keepdims=True)
        # Il mento non resta dietro ai denti: chi guarda dall'alto non lo vedrebbe.
        teeth = np.flatnonzero(np.char.startswith(kind, "tooth")); under = np.flatnonzero(p[:, 1] < p[teeth, 1].min() - .02)
        for i in under: z[i] = max(z[i], z[teeth[np.argmin(np.linalg.norm(p[teeth] - p[i], axis=1))]] - .004)
        at = np.zeros((count, 2)); deep, lit, fall, shown, tall = np.zeros(count), np.zeros(count), np.zeros(count), np.zeros(count), np.full(count, .07); skin = np.tile([0., 0., 1.], (count, 1))
        if looks:
            # Poca strada, e di grandezza simile.
            far = np.linalg.norm(p[:, None] - looks[0]["p"][None], axis=2) + .6 * np.abs(s[:, None] - looks[0]["tall"][None]); mine = linear_sum_assignment(far)[1]; spare = np.setdiff1d(np.arange(count), mine)
            h = wait[linear_sum_assignment(np.linalg.norm(looks[0]["p"][spare][:, None] - wait[None], axis=2))[1]]
        else:
            mine, spare = np.arange(len(p)), np.arange(len(p), count); h = wait[np.linspace(0, len(wait) - 1, len(spare)).astype(int)]
        at[mine], deep[mine], lit[mine], skin[mine], fall[mine], shown[mine], tall[mine] = p, z, value, n, jaw(p, s, f), 1, s
        at[spare], deep[spare] = h, floor(h) - BEHIND
        looks.append(dict(name=f["name"], p=at, z=deep, n=skin, light=lit, shown=shown, jaw=fall, tall=tall, eyes=pupils(f), face=f))
    return looks[0]["p"], looks


def pupils(f):
    """Le due pupille: dove stanno, quanto sono avanti, il buco in cui si muovono, quanto sono grandi. Un volto senza
    occhi le ha dietro al fondo, con un buco largo zero: il gioco le tiene spente."""
    out = []
    for k, x in enumerate((-.148, .148)):
        if f["eyes"]:
            e = f["eyes"][k]; at = np.array([e["at"]]); out.append((*e["at"], depth(at[:, 0], at[:, 1], f)[0], *e["half"], e["pupil"]))
        else:
            at = np.array([(x, .105)]); out.append((x, .105, floor(at)[0] - BEHIND * 2, 0, 0, .42))
    return out


# --- La stoffa dietro --------------------------------------------------------------------------------
AROUND, SHEET = 48, 1024
# Il giro del cappuccio, dal bordo del volto al fondo: quanto è largo (parti del contorno), quanto è avanti.
RINGS = [(1.02, -.050), (1.11, .070), (1.165, .195), (1.215, .080), (1.23, -.18), (1.00, -.42), (.58, -.56), (.02, -.60)]
INK = hexes("010102 04050a 0a0d15 131924 202a38 324052")


# Dove le mani si aggrappano all'orlo mentre si apre, da dentro: a che punto del giro (non in basso: lì è a terra).
HOLDS = [round(k * AROUND / 30) for k in (2, 5, 7, 10, 19, 21, 24, 26, 28, 29, 1, 9)]


def shroud(looks):
    """Un cappuccio enorme: il fondo nero dietro le maschere, e la stoffa attorno che scende a terra. Torna anche i
    punti dell'orlo a cui ci si aggrappa: la cresta, e la stoffa appena dentro."""
    V, T, R, F = [], [], [], []

    def grid(v, uv, root):
        base = sum(len(q) for q in V); h, w = v.shape[:2]; V.append(v.reshape(-1, 3)); T.append(uv.reshape(-1, 2)); R.append(np.asarray(root, float).reshape(-1)); s = np.arange(h * w).reshape(h, w) + base
        for a in range(h - 1):
            for b in range(w - 1):
                F.extend([(s[a, b], s[a + 1, b], s[a + 1, b + 1]), (s[a, b], s[a + 1, b + 1], s[a, b + 1])])
    # Il fondo sborda un po' dietro la parete: se no, fra i due, si vede il cielo.
    ys = np.linspace(.5, -.5, 13); us = np.linspace(-1, 1, 11)
    p = np.array([[(u * max(float(width(y)) * 1.12, .10), y * 1.09) for u in us] for y in ys]); flat = p.reshape(-1, 2)
    z = floor(flat)
    grid(np.dstack([p, z.reshape(p.shape[:2])]), np.dstack([np.full(p.shape[:2], .02) + (p[..., 0] + .5) * .1, .9 + (p[..., 1] + .5) * .05]), np.zeros(p.shape[:2]))
    turn = np.pi / 2 - 2 * np.pi * np.arange(AROUND + 1) / AROUND; rng = np.random.default_rng(6)
    wild = rng.normal(0, 1, (len(RINGS), AROUND)); wild = sum(np.roll(wild, k, 1) * w for k, w in ((-1, .5), (0, .8), (1, .5))); wild = np.c_[wild, wild[:, :1]]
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
    v = np.array(rings); holds = [(v[2][k], v[1][k] * .5 + v[0][k] * .5) for k in HOLDS]; long = np.r_[0, np.cumsum([.13, .13, .13, .22, .30, .26, .20])]; long = long / long[-1]
    grid(v, np.stack([np.tile(np.arange(AROUND + 1) / AROUND, (len(RINGS), 1)), np.tile((.01 + .86 * long)[:, None], (1, AROUND + 1))], 2), stay)
    V, T, R, F = np.concatenate(V), np.concatenate(T), np.concatenate(R), np.array(F)
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); good = np.linalg.norm(n, axis=1) > 1e-9; F, n = F[good], n[good]
    key = np.unique(np.round(V, 4), axis=0, return_inverse=True)[1].reshape(-1); soft = np.zeros((key.max() + 1, 3))
    for c in range(3):
        np.add.at(soft, key[F[:, c]], n)
    flat = n / np.linalg.norm(n, axis=1, keepdims=True); soft /= np.maximum(np.linalg.norm(soft, axis=1, keepdims=True), 1e-9); N = flat[:, None] * .5 + soft[key[F]] * .5; N /= np.linalg.norm(N, axis=2, keepdims=True)
    return V[F].reshape(-1, 3), N.reshape(-1, 3), T[F].reshape(-1, 2), np.stack([R[F].reshape(-1), np.zeros(len(F) * 3)], 1), holds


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


def write_places(path, p, looks, holds):
    """Dove sta ognuna, per il gioco (ChoirFaceData)."""
    line = lambda name, kind, a: "%s = %s(%s)" % (name, kind, ", ".join("%.4g" % x for x in np.asarray(a, float).ravel()))
    text = ['[gd_resource type="Resource" script_class="ChoirFaceData" format=3]', "", '[ext_resource type="Script" path="res://scripts/resources/choir_face_data.gd" id="1"]', "", "[resource]", 'script = ExtResource("1")', "size = %.4g" % SIZE, "middle = %.4g" % MIDDLE, "count = %d" % len(p),
            line("sizes", "PackedFloat32Array", [l["tall"] / SIZE for l in looks]),
            line("cells", "PackedVector2Array", [l["p"] for l in looks]), line("depths", "PackedFloat32Array", [l["z"] for l in looks]), line("normals", "PackedVector3Array", [l["n"] for l in looks]),
            line("lights", "PackedFloat32Array", [l["light"] for l in looks]), line("shown", "PackedFloat32Array", [l["shown"] for l in looks]),
            line("jaws", "PackedFloat32Array", [l["jaw"] for l in looks]), line("eyes", "PackedVector3Array", [e[:3] for l in looks for e in l["eyes"]]),
            line("holds", "PackedVector3Array", holds),
            line("eye_halves", "PackedVector2Array", [e[3:5] for l in looks for e in l["eyes"]]), line("pupils", "PackedFloat32Array", [e[5] for l in looks for e in l["eyes"]])]
    with open(path, "w") as f:
        f.write("\n".join(text) + "\n")
