"""Il forno del Cercatore, il boss in 3D (docs/superpowers/specs/2026-12-29-boss-cercatore-design.md): un corpo solo con le ossa, e la
testa che c'è davvero, nascosta nel buio della pancia finché non esce.
  python3 tools/seeker_model.py             sforna in art/seeker/ (meno di un minuto); poi si importa
  --check                                   solo i controlli
  --preview <cartella>                      solo le foto, senza Godot
Vuole: pip install numba scikit-image fast-simplification xatlas scipy pillow"""
import argparse
import hashlib
import io
import json
import os
import pickle
import struct
import sys
import tempfile

import numpy as np
from PIL import Image

import model_core as mc
import seeker_body as body
import seeker_bones as bones
import seeker_checks as checks
import seeker_parts as parts
from padrone_shape import corners, fill, geometry, richer, sheet_side
from sculpt_core import V, bake, islands, light, many, mesh, unwrap
from seeker_paint import paint
from seeker_rig import FPS

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "seeker")
SCULPTURE = ("sculpt_core.py", "padrone_shape.py", "seeker_body.py", "seeker_model.py")
LOW, HIGH = (-3.3, -.2, -1.7), (3.3, 4.95, 4.3)
STEP = .0125
MOST = 8000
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


MADE = ("sculpt_core.py", "padrone_shape.py", "padrone_bones.py", "seeker_body.py", "seeker_parts.py", "seeker_bones.py", "seeker_paint.py", "seeker_model.py")


def built(quick=False):
    """Il modello già fatto, se le sue ricette non sono cambiate: provando un movimento dopo l'altro si aspettano solo quelli."""
    here = os.path.dirname(os.path.abspath(__file__))
    recipe = hashlib.sha256(b"".join(open(os.path.join(here, f), "rb").read() for f in MADE) + bytes([quick])).hexdigest()[:16]
    kept = os.path.join(tempfile.gettempdir(), "seeker_made_%s.pkl" % recipe)
    if not os.path.exists(kept):
        m, sheet, _c = build(quick)
        with open(kept + ".new", "wb") as f:
            pickle.dump((m, sheet), f)
        os.replace(kept + ".new", kept)
    with open(kept, "rb") as f:
        m, sheet = pickle.load(f)
    c = body.sculpt()
    parts.pieces(c)
    return m, sheet, c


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
            part.append((s.w[:, [names.index(n) for n in names if n[:3] == "fat" or n in ("head", "jaw")]].sum(1) > .5).astype(int))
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


def check(m):
    """Il modello fermo; i movimenti li prova seeker_checks.py."""
    by = {}
    for k in m.owner:
        kind = m.kinds[-1 - k] if k < 0 else m.kinds[2 + k]
        by[kind] = by.get(kind, 0) + 1
    return [(len(m.tris) <= MOST, "%d triangoli (al più %d): %s" % (len(m.tris), MOST, ", ".join("%s %d" % i for i in by.items())))]


def preview(m, sheet, made, folder):
    os.makedirs(folder, exist_ok=True)
    for name in ("calm", "out"):
        pose = made[name][0]
        hidden = checks.dark(m, m.posed(pose), pose)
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
    args.add_argument("--force", action="store_true", help="scrive anche se un controllo non passa, per guardarlo nel motore")
    args = args.parse_args()
    m, sheet, c = built(args.quick)
    made, said = checks.run(m, c, CENTER, ["calm", "out"] if args.preview else None)
    if args.preview:
        preview(m, sheet, made, args.preview)
        return
    said = check(m) + sorted(said, key=lambda one: one[1])
    print("\n".join(("" if ok else "  [NO] ") + text for ok, text in said))
    print("%d controlli, %d sbagliati" % (len(said), sum(not ok for ok, _t in said)))
    if not all(ok for ok, _t in said) and not args.force:
        sys.exit("Un controllo non passa: non scrivo niente.")
    if not args.check:
        write(m, sheet, made)


def grow(path, m, sizes):
    """Aggiunge ai movimenti quanto è grande ogni osso che cambia misura: il collo che si gonfia, chi ci passa. Chi cambia in un
    movimento ha la sua misura scritta in tutti, se no passando da uno all'altro resterebbe gonfio."""
    with open(path, "rb") as f:
        raw = f.read()
    long = struct.unpack("<I", raw[12:16])[0]
    doc, blob = json.loads(raw[20:20 + long]), bytearray(raw[28 + long:])
    who = [b for b in m.names if any(abs(p.get(b, 1.) - 1) > 1e-4 for poses in sizes.values() for p in poses)]
    for clip in doc["animations"]:
        for b in who:
            data = np.repeat(np.array([[p.get(b, 1.)] for p in sizes[clip["name"]]]), 3, 1).astype("<f4").tobytes()
            doc["bufferViews"].append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data)))
            doc["accessors"].append(dict(bufferView=len(doc["bufferViews"]) - 1, componentType=5126, count=len(data) // 12, type="VEC3"))
            blob.extend(data)
            clip["channels"].append(dict(sampler=len(clip["samplers"]), target=dict(node=m.names.index(b), path="scale")))
            clip["samplers"].append(dict(input=clip["samplers"][0]["input"], output=len(doc["accessors"]) - 1, interpolation="LINEAR"))
    doc["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 20 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


def write(m, sheet, made):
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(sheet).save(data, "PNG")
    with open(os.path.join(OUT, "seeker.png"), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, "seeker.glb")
    sizes = {n: [{b: np.cbrt(np.linalg.det(r)) for b, (r, _at) in p.items()} for p in poses] for n, poses in made.items()}
    plain = {n: ([{b: (r / s[b], at) for b, (r, at) in p.items()} for p, s in zip(poses, sizes[n])], checks.CLIPS[n][2]) for n, poses in made.items()}
    mc.write_glb(path, m, data.getvalue(), plain, FPS, name="Seeker", every=True)
    grow(path, m, sizes)
    print("scritto %s, impronta %s" % (os.path.relpath(path), hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))


if __name__ == "__main__":
    main()
