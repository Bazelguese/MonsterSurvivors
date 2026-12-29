"""Le braccia del Coro: la mano che regge ogni maschera, scolpita (nocche, falangi, unghie, tendini) e poi ridotta a
pochi piani, cucita all'avambraccio; gomito, spalla e lo strappo della stoffa da cui esce. Misure di una maschera
(alta 1, larga .72, il naso verso +z). La mano sta ferma con la maschera; il braccio lo piega lo shader
(shaders/choir_arm.gdshaderinc): qui di ogni giro c'è solo quanto sta fuori dall'osso."""
import numpy as np

from choir_faces import FACES, relief, width
from model_core import noise, ramp, hexes
from sculpt_core import Clay, bake, dressed, grads, light, mesh, rot, together, unit, unwrap

# Nel secondo paio di coordinate: 100 = la mano; da 200 (polso) a 201 (spalla) = il braccio; da 300 a 301 = la
# stoffa strappata attorno alla spalla. L'altro numero dice la presa: 1 o -1 di lato, 2 da sopra la fronte.
HAND, ARM, CLOTH = 100., 200., 300.
GRIPS = [1, -1, 1, -1, 2, -1]
# Il polso, da che parte continua il braccio quando la mano è dritta, e il lato largo del polso. Come arm_wrists,
# arm_ways e arm_wides di ChoirModelConfig (li controlla il forno).
WRISTS = dict(side=(-.235, -.195, -.235), top=(.02, -.245, -.235))
WAYS = dict(side=(-.80, -.30, -.52), top=(.0, -.85, -.53))
WIDES = dict(side=(-.351, .936, .0), top=(1., 0., 0.))
SHEET, CELL = 1024, 340
MOST = 960                 # triangoli di un braccio intero, mano compresa


def frame(how):
    way = unit(WAYS[how]); wide = np.array(WIDES[how], float); wide = unit(wide - way * (wide @ way)); return np.array(WRISTS[how], float), way, wide, np.cross(way, wide)


def finger(c, pts, r, nail=True):
    """Un dito dalle nocche alla punta: tre falangi magre, le giunture più grosse, l'unghia sul dorso."""
    p = np.array(pts, float); n = len(p)
    seg = [np.linspace(p[i], p[i + 1], 5)[:-1] for i in range(n - 1)]; road = np.vstack(seg + [p[-1:]])
    s = np.linspace(0, n - 1, len(road)); waist = 1 - .11 * np.sin(np.pi * (s % 1)) ** 2; taper = np.interp(s, range(n), [1.16, 1.04, .94, .74])
    c.tube("skin", road, r * waist * taper, k=.022, count=len(road))
    for i, big in ((0, 1.20), (1, 1.10), (2, .98)):         # le giunture: sporgono dal dorso
        a = unit(p[i] - p[i - 1]) if i else unit(p[1] - p[0]); b = unit(p[i + 1] - p[i]); out = a - b if i else np.array([0, 0, -1.])
        out = unit(out) if np.linalg.norm(out) > .05 else np.array([0, 0, 1.])
        c.ball("skin", p[i] + out * r * .20, r * big, k=.024)
    d = unit(p[-1] - p[-2]); bend = unit(np.cross(unit(p[-2] - p[-3]), d)); back = unit(np.cross(bend, d))
    if back @ (unit(p[-2] - p[-3]) - d) < 0:
        back = -back
    c.ball("skin", p[-1] - d * r * .1 - back * r * .12, r * .66, k=.02)
    if nail:
        M = np.stack([np.cross(d, back), d, back], 1); c.box("nail", p[-1] - d * r * .05 + back * r * .60, (r * .50, r * .78, r * .20), M, round_=r * .12, taper=.10, k=.002)


def hand(k):
    """La mano del volto k, nella presa che ha. Di lato: il palmo dietro, quattro dita oltre il bordo e sulla guancia, il
    pollice che spinge da dietro. Da sopra: le dita scavalcano la fronte."""
    f = FACES[k][1]; how = "top" if GRIPS[k] == 2 else "side"; rng = np.random.default_rng(70 + k); c = Clay(["skin", "nail"]); W, way, wide, thick = frame(how)
    z = lambda x, y, up: np.array([x, y, float(relief(np.array(x), np.array(y), f)) + up])
    roots, tips = [], []
    if how == "side":
        for s, root, reach, r in ((.028, (.115, .028), .125, .0395), (-.060, (.142, -.052), .185, .0415), (-.150, (.130, -.135), .165, .0400), (-.232, (.100, -.212), .110, .0345)):
            s += rng.uniform(-.008, .008); reach *= rng.uniform(.93, 1.07); e = float(width(s)); lean = .10 + rng.uniform(-.05, .05)
            tip = z(e - reach, s + lean * reach, r * .50); joint = z(e - reach * .30, s + lean * reach * .3, 0)
            joint[2] = max(joint[2], tip[2] * .75, .045) + r * 1.55
            roots.append(np.r_[root, -.165]); tips.append(r); finger(c, [roots[-1], (e + r * .85, s - .01, -.050), joint, tip], r)
        # Il pollice: dal lato dell'indice, steso contro il dietro della maschera.
        finger(c, [(-.120, -.005, -.175), (-.065, .110, -.135), (.005, .205, -.088), (.050, .275, -.064)], .044)
        c.ball("skin", (-.105, -.035, -.165), (.085, .070, .050), rot(z=40), k=.05); c.ball("skin", (-.075, -.205, -.175), (.105, .050, .046), rot(z=8), k=.05)
    else:
        for x, root, reach, r in ((-.150, (-.105, .085), .150, .0385), (-.055, (-.035, .118), .215, .0415), (.045, (.040, .118), .210, .0405), (.140, (.108, .090), .145, .0350)):
            x += rng.uniform(-.008, .008); reach *= rng.uniform(.93, 1.07); ys = np.linspace(.2, .5, 400); e = ys[width(ys) >= abs(x) + 1e-4].max()
            tip = z(x * .80, e - reach, r * .50); joint = z(x * .94, e - reach * .30, 0); joint[2] = max(joint[2], tip[2] * .55, .045) + r * 1.45
            roots.append(np.r_[root, -.165]); tips.append(r); finger(c, [roots[-1], (x, e + r * .85, -.050), joint, tip], r)
        finger(c, [(-.090, -.060, -.175), (-.190, .010, -.135), (-.255, .095, -.085), (-.290, .165, -.062)], .044)
        c.ball("skin", (-.070, -.060, -.165), (.070, .085, .050), rot(z=20), k=.05); c.ball("skin", (.085, -.050, -.175), (.050, .105, .046), rot(z=6), k=.05)
    # I metacarpi, uno per dito: fra uno e l'altro il dorso si incava; i tendini si disegnano sopra.
    heel = W - way * .055
    for i, (root, r) in enumerate(zip(roots, tips)):
        side = wide * (1.5 - i) * .034 * (1 if how == "side" else -1); start = heel + side; middle = (start + root) / 2 + np.array([0, 0, -.022])
        c.tube("skin", [start, middle, root], [.050, .043, r * 1.12], k=.040); c.tube("skin", [start + (0, 0, -.040), middle + (0, 0, -.040), root + (0, 0, -r * 1.05)], [.008, .010, .008], k=.016)
    c.ball("skin", (np.mean(roots, 0) + heel) / 2, (.105, .105, .036) if how == "side" else (.105, .105, .036), k=.05)
    # Il polso: più largo che spesso, con l'osso che sporge dalla parte del mignolo.
    c.tube("skin", [W - way * .09, W, W + way * .08], [.066, .064, .066], k=.05, flat=(thick, 1.35))
    c.ball("skin", W + way * .012 - wide * .052 * (1 if how == "side" else -1) - thick * .018 * np.sign(thick @ (0, 0, 1.)), .027, k=.022)
    return c


# --- Il braccio --------------------------------------------------------------------------------------
# I giri, dal polso alla spalla: a che parte, mezza larghezza (sul lato del cardine del gomito), mezzo spessore, e di
# quanto è spostato verso l'interno della piega. Magro: si contano le ossa. Oltre la spalla c'è una testa tonda, che
# si vede solo quando il braccio si stacca.
RINGS = [(.045, .068, .049, 0), (.11, .066, .050, 0), (.19, .078, .064, .004), (.28, .094, .082, .010), (.36, .092, .084, .008), (.43, .084, .076, 0), (.475, .086, .074, -.006), (.50, .088, .076, -.014),
         (.525, .084, .074, -.006), (.58, .074, .074, .004), (.67, .084, .088, .012), (.78, .092, .100, .014), (.89, .090, .096, .006), (.97, .100, .104, 0), (1.035, .094, .096, 0), (1.075, .058, .060, 0), (1.09, .010, .010, 0)]
SIDES = 8
# La stoffa strappata attorno: parte, raggio. Sotto si allarga e si confonde col corpo.
TEAR = [(.775, .128), (.84, .142), (.905, .185), (.955, .270), (1., .400)]
TEAR_SIDES = 9
# Dove stanno nel foglio il braccio e la stoffa (x, y, larghi, alti).
SKIN_AT, TEAR_AT = (4, 2 * CELL + 6, 690, 296), (704, 2 * CELL + 6, 316, 330)
ELBOW = .030               # quanto sporge la punta del gomito


def skin_uv(h, a):
    """h = la parte del braccio (scende un po' sotto zero: è il polso), a = i giri attorno (0-1)."""
    x, y, w, t = SKIN_AT; return np.stack([(x + w * (np.asarray(h) + .06) / 1.16) / SHEET, (y + t * np.asarray(a)) / SHEET], -1)


def arm_point(q, a):
    h, wide, thick, off = RINGS[q]; x, y = np.cos(a) * wide, np.sin(a) * thick + off
    # La punta del gomito, dalla parte di fuori della piega; sull'avambraccio l'osso dell'ulna fa spigolo.
    y -= ELBOW * np.exp(-((h - .50) / .022) ** 2) * np.clip(-np.sin(a), 0, 1) ** 4
    return np.array([x, y])


def arm(sign, seed):
    """Il braccio senza il polso: posto (solo quanto sta fuori dall'osso), verso, tessuto, segno, triangoli."""
    a = 2 * np.pi * np.arange(SIDES + 1) / SIDES; V, N, T, M, F = [], [], [], [], []; n = SIDES + 1
    for q, (h, wide, thick, _o) in enumerate(RINGS):
        up, dn = max(q - 1, 0), min(q + 1, len(RINGS) - 1); slope = (RINGS[dn][1] - RINGS[up][1]) / max((RINGS[dn][0] - RINGS[up][0]) * 1.7, 1e-6)
        for j, b in enumerate(a):
            V.append([*arm_point(q, b), 0.]); m = np.array([np.cos(b) / wide, np.sin(b) / thick]); m /= np.linalg.norm(m); N.append(unit([m[0], m[1], -np.clip(slope, -2, 2)])); T.append(skin_uv(h, j / SIDES)); M.append([ARM + h, sign])
    for q in range(len(RINGS) - 1):
        for j in range(SIDES): F += [(q * n + j, q * n + j + 1, q * n + n + j + 1), (q * n + j, q * n + n + j + 1, q * n + n + j)]
    base = len(V); rng = np.random.default_rng(seed); n = TEAR_SIDES + 1; x, y, w, t = TEAR_AT
    jag = rng.uniform(-.045, .030, TEAR_SIDES); wild = rng.uniform(.88, 1.14, (len(TEAR), TEAR_SIDES)); jag, wild = np.r_[jag, jag[:1]], np.c_[wild, wild[:, :1]]
    for q, (h, r) in enumerate(TEAR):
        for j in range(n):
            b = 2 * np.pi * j / TEAR_SIDES; s = r * wild[q, j]; V.append([np.cos(b) * s, np.sin(b) * s, 0.]); N.append(unit([np.cos(b), np.sin(b), -.25 - 1.1 * q / len(TEAR)])); T.append([(x + w * j / TEAR_SIDES) / SHEET, (y + 4 + (t - 8) * q / (len(TEAR) - 1)) / SHEET]); M.append([CLOTH + h + (jag[j] if q == 0 else 0), sign])
    for q in range(len(TEAR) - 1):
        for j in range(TEAR_SIDES): F += [(base + q * n + j, base + q * n + j + 1, base + q * n + n + j + 1), (base + q * n + j, base + q * n + n + j + 1, base + q * n + n + j)]
    return [np.array(q, float) for q in (V, N, T, M)] + [np.array(F)]


def cut(v, f, at, way):
    """Via quello che sta oltre il piano del polso; torna anche l'orlo del taglio, in fila."""
    d = (v - at) @ way; v = list(map(np.array, v)); d = list(d); made, F = {}, []

    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in made:
            s = d[a] / (d[a] - d[b]); made[key] = len(v); v.append(v[a] + (v[b] - v[a]) * s); d.append(0.)
        return made[key]
    for t in f:
        poly = []
        for a, b in zip(t, np.roll(t, -1)):
            if d[a] <= 0:
                poly.append(a)
            if (d[a] < 0 < d[b]) or (d[b] < 0 < d[a]):
                poly.append(between(a, b))
        F += [(poly[0], poly[i], poly[i + 1]) for i in range(1, len(poly) - 1)]
    F = np.array(F); used = np.unique(F); back = -np.ones(len(v), int); back[used] = np.arange(len(used)); rim = [back[i] for i in made.values()]
    return np.array(v)[used], back[F], np.array(rim)


def shape(k):
    """Una mano pronta: pochi piani, tagliata al polso, e dove sta l'orlo del taglio."""
    how = "top" if GRIPS[k] == 2 else "side"; W, way, wide, thick = frame(how); c = hand(k); v, f = mesh(c, (-.65, -.65, -.6), (.65, .8, .5), .009); v, f = light(v, f, 560)
    v, f, rim = cut(v, f, W, way); q = (v[rim] - W); a = np.arctan2(q @ thick, q @ wide) % (2 * np.pi); order = np.argsort(a)
    # Granelli dell'orlo: due punti attaccati diventano uno solo per la cucitura.
    return c, v, f, rim[order], a[order]


def sewn(v, rim, angles):
    """La fascia fra l'orlo della mano e il primo giro del braccio, coi due lati nel tessuto del braccio."""
    n = len(rim); V = [v[i] for i in rim] + [v[rim[0]]]; A = np.r_[angles, angles[0] + 2 * np.pi]; first = np.arange(SIDES + 1) * 2 * np.pi / SIDES; F = []; i = j = 0
    # Si va avanti con chi è più indietro.
    while i < n or j < SIDES:
        if j == SIDES or (i < n and A[i + 1] < first[j + 1]):
            F.append((("h", i), ("h", i + 1), ("a", j))); i += 1
        else:
            F.append((("h", i), ("a", j + 1), ("a", j))); j += 1
    return np.array(V), A / (2 * np.pi), F


def paint_skin(p3, value, rows, cols, tones="0a080a 1e181d 3a3036 5d5055 83736f a6958b c3b4a6"):
    out = ramp(hexes(tones), value, rows, cols, .62); return out


def make():
    """Le sei braccia ({nome: (posto, verso, tessuto, segno)}) e il loro foglio."""
    sheet = np.zeros((SHEET, SHEET, 4), np.uint8); sheet[..., :3] = (5, 4, 7); sheet[..., 3] = 255; out = {}
    paint_arm(sheet)
    for k in range(len(FACES)):
        sign = GRIPS[k]; turn = -1. if sign == -1 else 1.; c, v, f, rim, angles = shape(k); ops, bl = c.done(); n = grads(v, ops, bl, 0, 2, .004)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if np.einsum("ij,ij->i", fn, n[f].mean(1)).sum() < 0:
            f = f[:, ::-1]
        m, f2, uv, _atlas = unwrap(v, f, CELL - 8, n); b = bake(c, v[m], n[m], f2, uv, CELL - 8, CELL - 8, .03); at = (k % 3 * CELL + 4, k // 3 * CELL + 4)
        cell = np.zeros((CELL - 8, CELL - 8, 4)); cell[b["r"], b["c"], :3] = hand_color(c, b, k); cell[b["r"], b["c"], 3] = 255; have = b["tri"] >= 0
        for _ in range(5):
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                s = np.roll(np.roll(have, dy, 0), dx, 1) & ~have; cell[s] = np.roll(np.roll(cell, dy, 0), dx, 1)[s]; have |= s
        have = cell[..., 3] > 0; part = sheet[at[1]:at[1] + CELL - 8, at[0]:at[0] + CELL - 8]; part[have, :3] = cell[have, :3]
        T = (np.array(at) + uv * (CELL - 8)) / SHEET; fn = np.cross(v[m][f2[:, 1]] - v[m][f2[:, 0]], v[m][f2[:, 2]] - v[m][f2[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9)
        P, N = v[m][f2], n[m][f2] * .72 + fn[:, None] * .28; N /= np.linalg.norm(N, axis=2, keepdims=True); flip = np.array([turn, 1, 1])
        parts = [(P * flip, N * flip, T[f2], np.tile([HAND, float(sign)], (len(f2), 3, 1)))]
        Va, Na, Ta, Ma, Fa = arm(float(sign), 40 + k); parts.append((Va[Fa] * [turn, 1, 1], Na[Fa] * [turn, 1, 1], Ta[Fa], Ma[Fa]))
        Vh, part_of, Fs = sewn(v, rim, angles); Nh = np.r_[n[rim], n[rim[:1]]]
        pick = lambda t: (Vh[t[1]] * flip, Nh[t[1]] * flip, skin_uv(-.05, min(part_of[t[1]], 1.12)), [HAND, float(sign)]) if t[0] == "h" else (Va[t[1]] * [turn, 1, 1], Na[t[1]] * [turn, 1, 1], Ta[t[1]], Ma[t[1]])
        S = [[pick(t) for t in tri] for tri in Fs]; parts.append(tuple(np.array([[c_[i] for c_ in tri] for tri in S], float) for i in range(4)))
        whole = [np.concatenate([q[i] for q in parts]) for i in range(4)]
        # Specchiata, i triangoli si leggono al contrario.
        if turn < 0:
            whole = [q[:, ::-1] for q in whole]
        out["hand_%d" % k] = tuple(q.reshape(-1, q.shape[-1]) for q in whole)
    return out, sheet


def check(limbs):
    """Triangoli, punti senza posto, e i numeri del polso uguali a quelli del gioco."""
    import os
    import re
    wrong = []
    for name, parts in limbs.items():
        if len(parts[0]) // 3 > MOST: wrong.append("%s: %d triangoli, al massimo %d" % (name, len(parts[0]) // 3, MOST))
        if not np.isfinite(np.hstack(parts)).all(): wrong.append(name + ": punti senza posto")
    text = open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "scripts", "resources", "choir_model_config.gd")).read()
    for table, word in ((WRISTS, "arm_wrist"), (WAYS, "arm_way"), (WIDES, "arm_wide")):
        for how, tail in (("side", ""), ("top", "_top")):
            told = [float(x) for x in re.search(r"var %s: Vector3 = Vector3\(([^)]*)\)" % (word + tail), text).group(1).split(",")]
            if not np.allclose(told, table[how]): wrong.append("%s%s: nel gioco è %s, qui %s" % (word, tail, told, table[how]))
    print("braccia: %d triangoli l'una (al massimo %d)" % (max(len(p[0]) for p in limbs.values()) // 3, MOST))
    return wrong


def hand_color(c, b, k):
    """Pelle livida: scura verso le punte, le nocche rosate, le vene, le unghie sporche."""
    p, ao, cv = b["p"], b["ao"], np.clip(b["cv"] / 60, -1, 1); N = lambda s, seed: noise(p * s, seed); tips = np.array([o[9:12] for o in c.ops if o[0] == 1 and o[4] == 2 and o[13] < .034 and o[13] > .02] or [[9, 9, 9.]])
    near = np.min(np.linalg.norm(p[:, None] - tips[None], axis=2), 1); v = .70 + .16 * (N(9, 1) - .5) + .12 * (N(34, 2) - .5) + .20 * np.clip(cv, -1, .5) - .60 * (1 - ao)
    v -= .34 * np.exp(-(near / .060) ** 2); vein = np.abs(N(np.array([13, 13, 6.]), 5) - .5); v -= .13 * np.exp(-(vein / .022) ** 2) * (ao > .6)
    color = paint_skin(p, v, b["r"], b["c"]); knuckle = np.clip(cv * 1.6 - .25 + .5 * (N(22, 7) - .5), 0, 1)[:, None] * (near > .05)[:, None]; color = color * (1 - knuckle * np.array([.02, .20, .22]))
    nail = b["mat"] == 1; edge = np.clip(b["g"][nail, 0] / .012, 0, 1) if nail.any() else 0
    if nail.any():
        color[nail] = ramp(hexes("0c0807 2a1c17 4d382b 7a6048 a58c6c"), .50 + .25 * (N(60, 9)[nail] - .5) + .22 * np.clip(cv[nail], -1, .6), b["r"][nail], b["c"][nail], .5)
    return np.clip(color, 0, 255)


def paint_arm(sheet):
    """La pelle del braccio stesa: ossa e tendini per il lungo, vene, il gomito raggrinzito, lividi, sporca verso la
    spalla; e la stoffa tirata attorno allo strappo."""
    x, y, w, t = SKIN_AT; full = int(t * 1.12); rows, cols = np.mgrid[0:full, 0:w]; a = rows / t * 2 * np.pi; h = cols / w * 1.16 - .06; q = np.stack([np.cos(a).ravel() * .5, np.sin(a).ravel() * .5, h.ravel() * 3], 1); N = lambda s, seed: noise(q * np.array(s) + 3, seed).reshape(a.shape); g = lambda c, s: np.exp(-((h - c) / s) ** 2)
    v = .60 + .20 * (N((3, 3, 2), 1) - .5) + .12 * (N((14, 14, 9), 2) - .5); inner = .5 + .5 * np.sin(a)
    lines = np.abs(np.sin(a * 4 + 1.3 * N((2, 2, 1.5), 3))); v += .10 * (lines ** 3 - .4) * np.clip(1 - h * 1.6, 0, 1) - .10 * (1 - inner) * g(.25, .2) * np.exp(-(np.sin(a / 2 - 2.2) / .10) ** 2)
    vein = np.abs(N((4.5, 4.5, 1.6), 5) - .5); v -= .15 * np.exp(-(vein / .020) ** 2) * inner; v += .10 * g(.0, .03) - .16 * g(.065, .010) - .10 * g(.09, .008)      # i polsi segnati
    out_ = np.clip(-np.sin(a), 0, 1) ** 2; crease = np.abs(np.sin((h - .5) * 210 + 2.5 * N((5, 5, 4), 6))); v += out_ * g(.5, .035) * (.18 - .34 * (crease < .35)); v -= .22 * np.clip(np.sin(a), 0, 1) ** 2 * g(.5, .02)
    v -= .40 * np.clip((h - .66) / .34, 0, 1) ** 1.4 + .30 * (h > 1.0)
    color = paint_skin(q, v.ravel(), rows.ravel(), cols.ravel()).reshape(full, w, 3); bruise = np.clip((N((2.4, 2.4, 1.6), 9) - .60) * 6, 0, 1)[..., None]; color = color * (1 - bruise * np.array([.30, .42, .18])); red = (out_ * g(.5, .04))[..., None]; color = color * (1 - red * np.array([.0, .22, .25]))
    sheet[y:y + full, x:x + w, :3] = np.clip(color, 0, 255); sheet[y - 4:y, x:x + w] = sheet[y:y + 1, x:x + w]      # fa più di un giro: l'orlo cucito può cominciare un po' dopo
    x, y, w, t = TEAR_AT; rows, cols = np.mgrid[0:t, 0:w]; a = cols / w * 2 * np.pi; h = rows / t; q = np.stack([np.cos(a).ravel(), np.sin(a).ravel(), h.ravel()], 1); N = lambda s, seed: noise(q * np.array(s) + 5, seed).reshape(a.shape)
    pull = np.abs(np.sin(a * 6 + 2.2 * N((2, 2, 1), 1))) ** .7; v = .16 + .36 * pull * (1 - .5 * h) + .16 * (N((9, 9, 5), 2) - .5) + .34 * np.exp(-(h / .05) ** 2) - .22 * np.exp(-((h - .12) / .04) ** 2) - .06 * h
    v = np.where((np.abs(h - .20) < .014) & (np.sin(a * 34) > .35), .78, v)      # i punti attorno allo strappo
    sheet[y:y + t, x:x + w, :3] = ramp(hexes("020204 07080c 0e1118 191f2a 2a3442 465667"), v, rows, cols, .7)


def look(path, ks=(0, 4)):
    """Foto veloce delle mani con la loro maschera, da davanti, di lato e da dietro."""
    from PIL import Image
    from choir_faces import mesh_of
    rows = []
    for k in ks:
        c = hand(k); v, f = mesh(c, (-.6, -.6, -.5), (.6, .75, .4), .010); v, f = light(v, f, 1400); form = dressed(c, (v, f)); Vm, Nm, _t, _m = mesh_of(k, True)
        m = Clay(["mask"]); mask = (Vm, np.arange(len(Vm)).reshape(-1, 3), Nm, np.zeros(len(Vm)), np.zeros(len(Vm), int)); row = []
        for eye in ((.5, .3, 2.4), (2.2, .4, .9), (1.2, .6, -2.2), (-1.4, -.3, -2.0)):
            row.append(together([c, m], [form, mask], eye, (0, -.02, -.05), 520, 520, 32, dict(skin=(190, 170, 160), nail=(90, 60, 50), mask=(120, 125, 120))))
        rows.append(np.hstack(row))
    Image.fromarray(np.vstack(rows)).save(path)


if __name__ == "__main__":
    import sys
    look(sys.argv[1], [int(x) for x in sys.argv[2:]] or (0, 4))
