"""Dalla scultura del Padrone al modello leggero: pochi piani, spigoli vivi, e un foglio dipinto per ogni pezzo.
Ogni pezzo torna come un dizionario: v, n, f (punti, versi, triangoli), uv, sheet (il foglio), group (la materia di ogni punto),
tooth (di che dente è, -1 = nessuno), kind (nella faccia: 0 pelle, 1 orecchie, 2 ciocche, 3 lacci)."""
import numpy as np

from padrone_face import ears, lace, limp, skin, strands, visage
from padrone_paint import fill, limb_paint, paint
from padrone_body import EYE
from sculpt_core import NOISE, SHELL, VEINS, WAVES, Clay, V, bake, islands, light, many, mesh, unwrap

# Pixel di tessuto per unità, e quanti triangoli chiede ogni pezzo (i denti si aggiungono dopo).
PX = dict(beast=165., face=420., cloth=150., limbs=150.)
BUDGET = dict(beast=900, cloth=1500, limbs=1150)
STEP = dict(beast=.011, cloth=.011, limbs=.009)
SKIP = dict(beast=["tooth"], cloth=[], limbs=[])


def geometry(clay, skip):
    """La stessa scultura senza grinze, vene e buchi piccoli: quelli si disegnano. Denti e lacci si fanno a parte."""
    g = Clay(clay.groups); g.blend = clay.blend; no = [clay.groups.index(s) for s in skip]; h = getattr(clay, "holes", (0, 0)); g.ops = [o for i, o in enumerate(clay.ops) if o[0] not in (NOISE, WAVES, VEINS) and o[1] not in no and not h[0] <= i < h[1]]; return g


def tooth(p, M, w, h, t, point, gum=None):
    """Dieci triangoli: quattro lati e la punta. La radice scende (e se serve si stringe) finché tutta la base sta dentro la
    gengiva vera, quella già ridotta a pochi piani: gum = (punti, triangoli)."""
    a, d, o = M.T; deep, thin = .18, 1.
    if gum is not None:
        around = [a * w * x + o * t * y for x, y in ((-.44, -.46), (.44, -.46), (.44, .46), (-.44, .46))]
        # con un po' di margine attorno e sotto, perché aprendo la bocca la gengiva si tende
        safe = lambda k, s: inside(np.array([p - d * h * e + c * s * 1.35 for c in around for e in (k, k + .12)]), *gum).all()
        deep, thin = next(((k, s) for s in (1., .85, .7, .55, .4, .25) for k in (.18, .24, .30, .36, .42, .48) if safe(k, s)), (.30, .2))
    low = p - d * h * deep; top = p + d * h * (.74 if point else .76); k0, k1 = ((.44, .10) if point else (.40, .47)); q = [(-1, -1), (1, -1), (1, 1), (-1, 1)]; v = [low + (a * w * k0 * x + o * t * .46 * y) * thin for x, y in q] + [top + a * w * k1 * x + o * t * (.10 if point else .34) * y for x, y in q]
    f = [(i, (i + 1) % 4, 4 + (i + 1) % 4) for i in range(4)] + [(i, 4 + (i + 1) % 4, 4 + i) for i in range(4)] + [(4, 5, 6), (4, 6, 7)]; return np.array(v), np.array(f)


def inside(q, v, f):
    """Quali di questi punti stanno dentro una forma chiusa (quanto la vedono girarsi attorno)."""
    a, b, c = (v[f[:, k]][None] - q[:, None] for k in range(3))
    la, lb, lc = (np.linalg.norm(x, axis=2) for x in (a, b, c))
    over = (a * np.cross(b, c)).sum(2)
    under = la * lb * lc + (a * b).sum(2) * lc + (b * c).sum(2) * la + (c * a).sum(2) * lb
    return np.abs(np.arctan2(over, under).sum(1)) > np.pi


def corners(v, f, limit):
    """Spigolo vivo dove due piani si girano di più di limit gradi, morbido se meno."""
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); ar = np.linalg.norm(fn, axis=1); un = fn / np.maximum(ar, 1e-12)[:, None]; at = [[] for _ in v]
    for i, t in enumerate(f): [at[j].append(i) for j in t]
    N = np.zeros((len(f), 3, 3)); c = np.cos(np.radians(limit))
    for i, t in enumerate(f):
        for k, j in enumerate(t): m = [x for x in at[j] if un[x] @ un[i] > c]; s = (un[m] * ar[m, None]).sum(0); N[i, k] = s / max(np.linalg.norm(s), 1e-12)
    P = v[f].reshape(-1, 3); Q = N.reshape(-1, 3); key = np.round(np.c_[P * 1e4, Q * 1e2]).astype(np.int64); _, ix, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); return P[ix], Q[ix], inv.reshape(-1, 3)


def sheet_side(v, f, px):
    area = np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1).sum() / 2
    return int(np.ceil(np.sqrt(area * px ** 2 / .58) / 64) * 64)


def painted(b, colors, side):
    sheet = np.zeros((side, side, 4))
    sheet[b["r"], b["c"]] = colors
    return np.clip(fill(sheet, b["tri"] >= 0), 0, 255).astype(np.uint8)


def richer(b):
    b["ao"] = np.clip(b["ao"] * 1.1 - .10, 0, 1)
    b["cv"] = b["cv"] * 1.35


def cook(clay, part, lo, hi, hidden):
    """Bestia, stoffa, arti. hidden: la bestia sta sotto la faccia, e attorno agli occhi è buio."""
    v, f = mesh(geometry(clay, SKIP[part]), lo, hi, STEP[part])
    lab = islands(v, f)
    f = f[np.bincount(lab[f[:, 0]])[lab[f[:, 0]]] > 300]
    use, inv = np.unique(f, return_inverse=True)
    v, f = light(v[use], inv.reshape(f.shape), BUDGET[part])
    body, points, tris, owner = len(f), [v], [f], [-1] * len(f)
    count = len(v)
    for k, one in enumerate(getattr(clay, "teeth", [])):
        a, t = tooth(*one, gum=(v, f))
        out = np.cross(a[t[:, 1]] - a[t[:, 0]], a[t[:, 2]] - a[t[:, 0]])
        if (out * (a[t].mean(1) - a.mean(0))).sum() < 0:
            t = t[:, ::-1]
        points.append(a)
        tris.append(t + count)
        owner += [k] * len(t)
        count += len(a)
    v, n, f = corners(np.concatenate(points), np.concatenate(tris), 38)
    side = sheet_side(v, f, PX[part])
    m, f, uv, _ = unwrap(v, f, side, n, 2)
    v, n = v[m], n[m]
    b = bake(clay, v, n, f, uv, side, side, .06)
    if part == "beast":
        mine = b["tri"][b["r"], b["c"]] < body
        near = b["g"].copy()
        near[mine, clay.groups.index("tooth")] = 9
        b["mat"] = np.where(mine, near.argmin(1), clay.groups.index("tooth"))
    richer(b)
    colors = limb_paint(clay, b) if part == "limbs" else paint(clay, b)
    if part == "beast" and hidden:
        at, turn, size = clay.frame
        q = (b["p0"] - at) @ turn / size
        q[:, 0] = np.abs(q[:, 0])
        dark = (b["mat"] == 0) & (np.linalg.norm(q - V(*EYE), axis=1) < .115) & (colors[:, 3] > 250) & (colors[:, 0] - colors[:, 2] < 90)
        colors[dark, :3] = (7, 4, 8)
    whose = np.full(len(v), -1)
    whose[f.reshape(-1)] = np.repeat(owner, 3)
    ops, blend = clay.done()
    return dict(v=v, n=n, f=f, uv=uv, sheet=painted(b, colors, side), group=many(v, ops, blend, 0, len(clay.groups))[1].argmin(1), tooth=whose, kind=np.zeros(len(v), int))


def cook_face(clay, worn):
    """La faccia di lui: una griglia ordinata con orecchie, ciocche e lacci. worn: addosso alla bestia, o staccata e floscia."""
    at, turn, size = clay.frame
    v, f = visage(clay)
    points, tris, kind, count = [v], [f], [0] * len(f), len(v)
    extra = list(zip(*ears(at, turn, size))) + strands(at, turn, size, worn) + [lace(p, r, 9 if len(p) > 6 else 5) for p, r in clay.laces]
    for k, (a, t) in enumerate(extra):
        if k >= 8:
            j = t[len(t) // 4]
            core = a[(j[0] // 4) * 4:(j[0] // 4) * 4 + 4].mean(0)
            if np.cross(a[j[1]] - a[j[0]], a[j[2]] - a[j[0]]) @ (a[j].mean(0) - core) < 0:
                t = t[:, ::-1]
        points.append(a)
        tris.append(t + count)
        kind += [1 if k < 2 else 2 if k < 8 else 3] * len(t)
        count += len(a)
    kind = np.array(kind)
    v, n, f = corners(np.concatenate(points), np.concatenate(tris), 58)
    side = sheet_side(v, f, PX["face"])
    m, f, uv, _ = unwrap(v, f, side, n, 2)
    v, n = v[m], n[m]
    shell = [i for i, o in enumerate(clay.ops) if o[0] == SHELL][0]
    source = Clay(clay.groups)
    source.ops = [o for i, o in enumerate(clay.ops) if (i < shell and o[1] == 0) or o[1] == 1]
    source.blend = clay.blend
    b = bake(source, v, n, f, uv, side, side, .06)
    mine = kind[b["tri"][b["r"], b["c"]]]
    b["ear"], b["lock"], b["mat"] = mine == 1, mine == 2, np.where(mine == 3, 1, 0)
    richer(b)
    b["out"] = (b["sn"] @ turn)[:, 2] > -.2
    colors = skin(clay, b, paint(clay, b), worn)
    of = np.zeros(len(v), int)
    of[f.reshape(-1)] = np.repeat(kind, 3)
    if not worn:
        v = limp(v, at, turn, size)
        n = smooth_again(v, f, 48)
    return dict(v=v, n=n, f=f, uv=uv, sheet=painted(b, colors, side), group=np.zeros(len(v), int), tooth=np.full(len(v), -1), kind=of)


def smooth_again(v, f, limit):
    """I versi rifatti dopo che la pelle si è afflosciata, con gli stessi spigoli."""
    same = np.unique(np.round(v * 1e5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    way = face / np.maximum(np.linalg.norm(face, axis=1), 1e-12)[:, None]
    around, first, out = {}, {}, np.zeros((len(v), 3))
    for i, t in enumerate(f):
        for j in t:
            around.setdefault(same[j], []).append(i)
            first.setdefault(j, i)
    for j in range(len(v)):
        i = first.get(j, 0)
        out[j] = face[[x for x in around.get(same[j], [i]) if way[x] @ way[i] > np.cos(np.radians(limit))] or [i]].sum(0)
    return out / np.maximum(np.linalg.norm(out, axis=1), 1e-12)[:, None]
