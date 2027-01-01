"""Il forno del Cercatore, il boss in 3D (docs/superpowers/specs/2026-12-29-boss-cercatore-design.md): un corpo solo con le ossa, e la
testa che c'è davvero, nascosta nel buio della pancia finché non esce.
  python3 tools/seeker_model.py             sforna in art/seeker/ (meno di un minuto); poi si importa
  --check                                   solo i controlli
  --preview <cartella>                      solo le foto, senza Godot
Vuole: pip install numba scikit-image fast-simplification xatlas scipy pillow"""
import argparse
import hashlib
import io
import os
import pickle
import sys
import tempfile

import numpy as np
from PIL import Image

import model_core as mc
import seeker_body as body
import seeker_bones as bones
import seeker_parts as parts
import seeker_rig as rig
from padrone_shape import corners, fill, geometry, richer, sheet_side
from sculpt_core import V, bake, islands, light, many, mesh, unwrap
from seeker_paint import paint

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "seeker")
SCULPTURE = ("sculpt_core.py", "padrone_shape.py", "seeker_body.py", "seeker_model.py")
LOW, HIGH = (-3.3, -.2, -1.7), (3.3, 4.95, 4.3)
STEP = .0125
MOST = 8000
DARK = -.16          # a che profondità nella pancia non si vede più niente: lo stesso di gut_dark in data/config/seeker_model.tres
# Quanti triangoli chiede ogni scultura, prima di togliere quelli che nessuno vede.
BUDGET = dict(skin=4650, cloth=1300)
PX = 140.           # pixel di tessuto per unità
CENTER = V(0, 0, -.35)      # il centro della figura sul terreno: lì sta il boss


def swellings(c):
    """Dove servono più triangoli e più tessuto: (centro, quanto si ingrandisce, fino a dove, dove finisce l'effetto)."""
    hands = [(h["wrist"] + h["z"] * .30 * h["size"], 1.75, .45, 1.2) for n, h in c.hands.items() if n[:4] == "hand"]
    feet = [(h["wrist"] + h["z"] * .28 * h["size"], 1.25, .42, 1.1) for n, h in c.hands.items() if n[:4] == "foot"]
    return [(c.head[0], 2.1, .45, 1.5)] + hands + feet


def swell(v, spots, back=False):
    for at, k, a, b in (spots[::-1] if back else spots):
        d = v - at
        r = np.linalg.norm(d, axis=1)
        x, y = [0, a, b, 99], [0, a * k, b + a * (k - 1) * .5, 99 + a * (k - 1) * .5]
        v = at + d * (np.interp(r, y, x) if back else np.interp(r, x, y))[:, None] / np.maximum(r, 1e-9)[:, None]
    return v


def carve(c, skip, budget, spots):
    """Una scultura ridotta a pochi piani."""
    v, f = mesh(geometry(c, skip), LOW, HIGH, STEP)
    lab = islands(v, f)
    f = f[np.bincount(lab[f[:, 0]])[lab[f[:, 0]]] > 400]
    use, inv = np.unique(f, return_inverse=True)
    v, f = swell(v[use], spots), inv.reshape(f.shape)
    while len(f) > budget * 1.02:       # le frange sono cocciute: a volte non basta un giro
        v, f = light(v, f, budget)
    return swell(v, spots, True), f


def unseen(c, v, f, other, deep):
    """I triangoli coperti per sempre da un'altra materia: affondati, o girati verso di lei da vicinissimo."""
    ops, blend = c.done()
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    inside = lambda p: many(p, ops, blend, 0, len(c.groups))[1][:, [c.groups.index(g) for g in other]].min(1)
    gone = np.ones(len(f), bool)
    for w in ((1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4)):      # tutto il triangolo, non solo il centro
        p = np.einsum("k,ikx->ix", np.array(w) / sum(w), v[f])
        gone &= (inside(p) < -deep) | (inside(p + n * .05) < -.005)
    return gone


def shapes():
    """La parte lenta: la creta, e le due sculture leggere."""
    c = body.sculpt()
    spots = swellings(c)
    forms = []
    for name, skip, other, deep in (("skin", ["coat", "rag"], ["coat", "rag"], .060), ("cloth", ["skin", "nail"], ["skin"], .015)):
        v, f = carve(c, skip, BUDGET[name], spots if name == "skin" else [])
        # attorno alla base del collo resta tutto: quando si piega, lì sotto si vede
        f = f[~(unseen(c, v, f, other, deep) & (np.linalg.norm(v[f].mean(1) - body.NECK_FROM, axis=1) > .75))]
        use, inv = np.unique(f, return_inverse=True)
        forms.append((v[use], inv.reshape(f.shape)))
    return c, forms


def sculpted():
    """Finché le ricette non cambiano la scultura si riprende da una copia messa da parte."""
    here = os.path.dirname(os.path.abspath(__file__))
    recipe = hashlib.sha256(b"".join(open(os.path.join(here, f), "rb").read() for f in SCULPTURE)).hexdigest()[:16]
    kept = os.path.join(tempfile.gettempdir(), "seeker_%s.pkl" % recipe)
    if not os.path.exists(kept):
        _clay, forms = shapes()
        with open(kept + ".new", "wb") as f:
            pickle.dump(forms, f)
        os.replace(kept + ".new", kept)
    with open(kept, "rb") as f:
        return body.sculpt(), pickle.load(f)


def build(quick=False):
    """Il modello intero, il foglio dipinto, e la creta con le misure."""
    c, forms = sculpted()
    made = parts.pieces(c)
    names, parents, rest = bones.skeleton(c)
    at = dict(zip(names, rest))
    ops, blend = c.done()
    kinds_at = lambda p: np.array(c.groups)[many(p, ops, blend, 0, len(c.groups))[1].argmin(1)]
    points, tris, weights, part, owner, count = [], [], [], [], [], 0
    for k, (v, f) in enumerate(forms):
        form = dict(v=v, f=f)
        if k == 0:
            s = bones.skin(form, c, at, names)
            part.append((s.w[:, [names.index(n) for n in names if n[:4] == "neck" or n in ("head", "jaw")]].sum(1) > .5).astype(int))
        else:
            form["low"] = (kinds_at(v) == "rag") & (v[:, 1] < .95)
            s = bones.cloth(form, c, at, names)
            part.append(np.zeros(len(v), int))
        points.append(v)
        tris.append(f + count)
        weights.append(s.w)
        owner += [-1 - k] * len(f)
        count += len(v)
    for k, one in enumerate(made):
        points.append(one.v)
        tris.append(one.f + count)
        weights.append(bones.direct(one, names))
        part.append(np.full(len(one.v), one.part))
        owner += [k] * len(one.f)
        count += len(one.v)
    v0, f0, owner = np.concatenate(points), np.concatenate(tris), np.array(owner)
    w0, part0 = np.concatenate(weights), np.concatenate(part)
    # gli spigoli vivi raddoppiano i punti: si ricorda da quale punto di prima viene ognuno, senza confondere due pezzi che si toccano
    tagged = np.c_[v0, np.arange(len(v0))]
    v, n, f = corners_of(tagged, f0, owner)
    side = sheet_side(v[:, :3], f, PX * (.6 if quick else 1.))
    m, f, uv, _ = unwrap(swell(v[:, :3], [(a, 1 + (k - 1) * .6, r, e) for a, k, r, e in swellings(c)]), f, side, n, 2)
    v, n = v[m], n[m]
    source = v[:, 3].round().astype(int)
    b = bake(c, v[:, :3], n, f, uv, side, side, .05)
    richer(b)
    who = owner[b["tri"][b["r"], b["c"]]]
    direct = who >= 0
    b["p"] = np.where(direct[:, None], b["p0"], b["p"])
    b["cv"] = np.where(direct, 0., b["cv"])
    b["ao"][direct] = open_sky(c, b["p0"][direct], b["sn"][direct])
    kinds = np.where(who == -1, np.where(b["g"][:, 1] < b["g"][:, 0], "nail", "skin"), np.array(c.groups)[2:][b["g"][:, 2:].argmin(1)])
    kinds = np.where(direct, "", kinds)
    sheet = np.zeros((side, side, 4))
    sheet[b["r"], b["c"]] = paint(c, b, kinds, made, who)
    sheet = np.clip(fill(sheet, b["tri"] >= 0), 0, 255).astype(np.uint8)
    q = object.__new__(mc.Model)
    q.pos, q.normal, q.uv, q.tris = v[:, :3] - CENTER, n, uv, f
    q.names, q.parents = names, parents
    q.rest = np.where(np.arange(len(names))[:, None] == 0, rest, rest - CENTER)
    order = np.argsort(-w0[source], axis=1, kind="stable")[:, :4]
    amount = np.take_along_axis(w0[source], order, 1)
    amount[amount < .02] = 0
    q.joints, q.amounts = order, amount / amount.sum(1, keepdims=True)
    q.scrap = part0[source].astype(float)
    q.owner = owner
    q.kinds = ["skin", "cloth"] + [one.kind for one in made]
    return q, sheet, c


def corners_of(tagged, f, owner):
    """Gli spigoli, pezzo per pezzo: duri per le cose spigolose, più morbidi per la pelle."""
    V_, N_, F_, count = [], [], [], 0
    for k in np.unique(owner):
        mine = f[owner == k]
        use, inv = np.unique(mine, return_inverse=True)
        v, n, t = corners(tagged[use][:, :3], inv.reshape(mine.shape), 40 if k == -1 else 46 if k == -2 else 32)
        # corners torna i punti in un altro ordine: si ritrovano dagli angoli dei triangoli
        back = np.zeros(len(v))
        back[t.reshape(-1)] = use[inv.reshape(-1)]
        V_.append(np.c_[v, back])
        N_.append(n)
        F_.append((k, t + count))
        count += len(v)
    f2 = np.zeros_like(f)
    for k, t in F_:
        f2[owner == k] = t
    return np.concatenate(V_), np.concatenate(N_), f2


def open_sky(c, p, n):
    """Quanto un punto dei pezzi fatti a mano è libero attorno (1) o riparato (0)."""
    ops, blend = c.done()
    out = tot = 0.
    for s, w in ((.03, 1.), (.07, 1.), (.15, .8), (.30, .6)):
        out = out + w * np.clip(1 - many(p + n * s, ops, blend, 0, len(c.groups), .08, max(s, .06))[0] / s, 0, 1)
        tot += w
    return np.clip(1 - out / tot, 0, 1)


def check(m, made):
    """made: {movimento: (pose, quanto manca, quanto si stira)}."""
    said, bad = [], []
    tell = lambda ok, text: (said if ok else bad).append(text)
    by = {}
    for k in m.owner:
        kind = m.kinds[-1 - k] if k < 0 else m.kinds[2 + k]
        by[kind] = by.get(kind, 0) + 1
    tell(len(m.tris) <= MOST, "%d triangoli (al più %d): %s" % (len(m.tris), MOST, ", ".join("%s %d" % i for i in by.items())))
    edge = np.concatenate([m.tris[:, [0, 1]], m.tris[:, [1, 2]], m.tris[:, [2, 0]]])
    was = np.linalg.norm(m.pos[edge[:, 0]] - m.pos[edge[:, 1]], axis=1)
    foot = (m.amounts * np.isin(m.joints, [m.index(n + q) for n in ("foot", "toes", "toeTips", "toeThumb") for q in "LR"])).sum(1) > .99
    for name, (poses, missed, stretched) in made.items():
        tell(missed < .01, "%s: mani e piedi arrivano dove devono (manca %.3f), avambracci al più x%.2f" % (name, missed, stretched))
        low, under, pulled, worst, slide, first, step, last = 9., set(), 0, "", 0., None, 0., None
        for pose in poses[::4] + poses[-1:]:
            p = m.posed(pose)
            shown = ~dark(m, p, pose)
            low = min(low, p[shown, 1].min())
            under |= {m.names[j] for j in m.joints[shown & (p[:, 1] < -.03), 0]}
            now = np.linalg.norm(p[edge[:, 0]] - p[edge[:, 1]], axis=1)
            far = (now > was * 3.) & (now - was > .15) & shown[edge].all(1)
            if far.sum() > pulled:
                pulled, worst = far.sum(), m.names[m.joints[edge[far][np.argmax((now - was)[far]), 0], 0]]
            first = p if first is None else first
            slide = max(slide, np.linalg.norm(p[foot] - first[foot], axis=1).max())
            last = p
        for a, b in zip(poses[:-1], poses[1:]):
            step = max(step, np.linalg.norm(m.posed(a) - m.posed(b), axis=1).max())
        tell(low > -.03, "%s: il punto più basso è a %.3f dal terreno %s" % (name, low, " ".join(sorted(under))))
        tell(not pulled, "%s: %d spigoli tirati troppo %s" % (name, pulled, worst))
        if name == "calm":
            head = np.isin(m.joints[:, 0], [m.index(n) for n in ("head", "jaw", "hers")]) & (m.amounts[:, 0] > .6)
            k = m.index("gut")
            rs, os_ = m.globals_of(pose)
            near = (((p[head] - os_[k]) @ rs[k]) @ body.GUT_TURN)[:, 2].max()
            tell(near < DARK, "%s: la testa è tutta nel buio (%.2f, sotto %.2f)" % (name, near, DARK))
        worst = -9.
        for bone in [n for n in m.names if n.startswith("tag")]:
            its = m.joints[:, 0] == m.index(bone)
            worst = max(worst, p[its][:, 1].mean() - m.globals_of(pose)[1][m.index(bone)][1])
        tell(worst < -.03, "%s: le medagliette pendono verso terra" % name)
        tell(slide < .005, "%s: i piedi restano fermi (al più %.3f)" % (name, slide))
        tell(step < .25, "%s: niente scatti (in un fotogramma al più %.3f)" % (name, step))
        if rig.CLIPS[name][2]:
            gap = np.linalg.norm(last - first, axis=1).max()
            tell(gap < .005, "%s: il giro si chiude (%.3f)" % (name, gap))
    return said, bad


def dark(m, p, pose):
    """Quali punti di collo, testa e guinzaglio sono già spariti nel buio della pancia (lo stesso conto dello shader)."""
    rs, os_ = m.globals_of(pose)
    k = m.index("waist")
    q = ((p - os_[k]) @ rs[k] + m.rest[k] + CENTER - body.GUT) @ body.GUT_TURN
    return (m.scrap > .5) & (q[:, 2] < DARK) & (np.hypot(q[:, 0] / body.GUT_SIZE[0], q[:, 1] / body.GUT_SIZE[1]) < 1.9)


def preview(m, sheet, made, folder):
    os.makedirs(folder, exist_ok=True)
    for name, (poses, _missed, _stretched) in made.items():
        pose = poses[0]
        hidden = dark(m, m.posed(pose), pose)
        keep = m.tris
        m.tris = keep[~hidden[keep].any(1)]
        views = [(-25, 4, 5.4, 2.4), (25, 4, 5.4, 2.4), (-82, 4, 5.4, 2.4), (160, 10, 5.4, 2.4), (-12, 0, 2.2, 1.9), (0, 0, 1.8, 3.9 if name == "out" else 2.9)]
        shots = [mc.snapshot(m, sheet, pose, a, t, 640, 640, tall, mid, glow=True) for a, t, tall, mid in views]
        Image.fromarray(np.vstack([np.hstack(shots[:3]), np.hstack(shots[3:])])).save(os.path.join(folder, name + ".jpg"), quality=90)
        m.tris = keep


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--preview")
    args.add_argument("--quick", action="store_true", help="foglio piccolo, solo per provare")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    m, sheet, c = build(args.quick)
    solver = rig.Rig(m, c, CENTER)
    made = {name: rig.make(solver, name) for name in rig.CLIPS}
    if args.preview:
        preview(m, sheet, made, args.preview)
        return
    said, bad = check(m, made)
    print("\n".join(said + ["  [NO] " + b for b in bad]))
    if bad:
        sys.exit("Un controllo non passa: non scrivo niente.")
    if not args.check:
        write(m, sheet, made)


def write(m, sheet, made):
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(sheet).save(data, "PNG")
    with open(os.path.join(OUT, "seeker.png"), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, "seeker.glb")
    mc.write_glb(path, m, data.getvalue(), {n: (poses, rig.CLIPS[n][2]) for n, (poses, _m, _s) in made.items()}, rig.FPS, name="Seeker", every=True)
    print("scritto %s, impronta %s" % (os.path.relpath(path), hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))


if __name__ == "__main__":
    main()
