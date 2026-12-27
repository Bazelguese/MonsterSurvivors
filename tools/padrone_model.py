"""Il forno del Padrone, il boss in 3D (docs/superpowers/specs/2026-12-27-boss-padrone-design.md). È scolpito due volte,
una per posizione: in piedi e incappucciato (up), a quattro zampe con la faccia di lui che pende (down). Stesse ossa, due
modelli da pochi piani: se ne vede uno per volta.
  python3 tools/padrone_model.py            sforna in art/padrone/ (un minuto); poi si importa
  --only up|down                            una posizione sola
  --check                                   solo i controlli
  --preview <cartella>                      anche le foto, senza scrivere il modello
Vuole: pip install numba scikit-image fast-simplification xatlas scipy pillow"""
import argparse
import hashlib
import io
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import model_core as mc
import padrone_body as body
import padrone_bones as bones
from padrone_moves import FPS, MOVES, TRIALS
from padrone_shape import cook, cook_face
from sculpt_core import V

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "padrone")
MOST = 6000
# Il centro della figura sul terreno, avanti e indietro.
CENTER = dict(up=-.45, down=-2.10)
PARTS = ("beast", "face", "cloth", "limbs")
# Dove un pezzo entra già in un altro (il collo nella sciarpa) il contatto può scorrere di tanto.
DRIFT = .12
# Da quante parti si guarda se una bucatura si vede.
LOOKS = [np.array(d) / np.linalg.norm(d) for d in [(x, y, z) for x in (-1, 0, 1) for y in (-.3, .2, 1) for z in (-1, 0, 1) if x or z]]


def shapes(pose):
    """Le quattro sculture e i loro pezzi leggeri: è la parte lenta."""
    make, low, high, _ground = body.POSES[pose]
    clays = make()
    forms = [cook(clays[0], "beast", low, high, pose == "up"), cook_face(clays[1], pose == "up"), cook(clays[2], "cloth", low, high, False), cook(clays[3], "limbs", low, high, False)]
    return clays, forms


def build(pose, clays, forms):
    """Il modello con ossa e pesi, e il foglio."""
    ground = body.POSES[pose][3]
    hang = clays[1].frame[0] + (V(0, .10, 0) if pose == "up" else V(0, .40, -.16))
    names, parents, rest = bones.skeleton(pose, clays[0].jaws, hang)
    at = dict(zip(names, rest))
    skins = [bones.beast_skin(forms[0], clays[0], at, names), bones.face_skin(forms[1], clays[1], at, names, pose), bones.cloth_skin(forms[2], clays[2], at, names, pose), bones.limbs_skin(forms[3], clays[3], at, names, pose)]
    m = object.__new__(mc.Model)
    m.names, m.parents = names, parents
    move = V(0, ground, CENTER[pose])
    m.rest = np.where(np.arange(len(names))[:, None] == 0, rest, rest - move)
    m.pos = np.concatenate([q["v"] for q in forms]) - move
    m.normal = np.concatenate([q["n"] for q in forms])
    first = np.cumsum([0] + [len(q["v"]) for q in forms])
    m.tris = np.concatenate([q["f"] + k for q, k in zip(forms, first)])
    m.part_of = np.repeat(np.arange(4), [len(q["v"]) for q in forms])
    fours = [s.four() for s in skins]
    m.joints, m.amounts = np.concatenate([a for a, _ in fours]), np.concatenate([b for _, b in fours])
    m.uv, sheet = pack(forms)
    return m, sheet


def pack(forms):
    """I quattro fogli in uno: due sopra e due sotto."""
    side = [q["sheet"].shape[0] for q in forms]
    row = max(side[0], side[1])
    wide = tall = max(side[0] + side[1], side[2] + side[3], row + max(side[2], side[3]))
    corner = [(0, 0), (side[0], 0), (0, row), (side[2], row)]
    sheet = np.zeros((tall, wide, 4), np.uint8)
    sheet[:, :, 3] = 255
    uv = []
    for q, n, (x, y) in zip(forms, side, corner):
        sheet[y:y + n, x:x + n] = q["sheet"]
        uv.append((q["uv"] * n + [x, y]) / [wide, tall])
    return np.concatenate(uv), sheet


def solid(m, sheet, part):
    """I triangoli che si vedono di un pezzo: quelli bucati (alfa 230) non contano."""
    t = m.tris[m.part_of[m.tris[:, 0]] == part]
    uv = m.uv[t].mean(1)
    a = sheet[np.minimum((uv[:, 1] * sheet.shape[0]).astype(int), sheet.shape[0] - 1), np.minimum((uv[:, 0] * sheet.shape[1]).astype(int), sheet.shape[1] - 1), 3]
    return t[~((a > 220) & (a < 240))]


def crossings(p, edges, tris):
    """Quali spigoli attraversano quali triangoli: (numero dello spigolo, dove, a che punto dello spigolo)."""
    a, d = p[edges[:, 0]], p[edges[:, 1]] - p[edges[:, 0]]
    o, e1, e2 = p[tris[:, 0]], p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
    low, high = p[tris].min(1), p[tris].max(1)
    lo, hi = np.minimum(a, a + d), np.maximum(a, a + d)
    who, where, part = [], [], []
    for k in range(0, len(edges), 256):
        s = slice(k, k + 256)
        i, j = np.nonzero(((lo[s, None] <= high[None]) & (hi[s, None] >= low[None])).all(2))
        i += k
        t, hit = strike(a[i], d[i], o[j], e1[j], e2[j])
        hit &= (t > 0) & (t < 1)
        who.append(i[hit])
        part.append(t[hit])
    who, part = np.concatenate(who), np.concatenate(part)
    return who, a[who] + d[who] * part[:, None], part


def strike(a, d, o, e1, e2):
    """A che punto di ogni raggio si incontra il suo triangolo, e se lo si incontra."""
    h = np.cross(d, e2)
    det = (e1 * h).sum(-1)
    det = np.where(np.abs(det) < 1e-12, np.inf, det)
    r = a - o
    u = (r * h).sum(-1) / det
    q = np.cross(r, e1)
    v = (d * q).sum(-1) / det
    return (e2 * q).sum(-1) / det, (u >= 0) & (v >= 0) & (u + v <= 1)


def seen(points, p, tris):
    """Quali punti si vedono da fuori, da almeno una parte."""
    out = np.zeros(len(points), bool)
    o, e1, e2 = p[tris[:, 0]], p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]]
    for d in LOOKS:
        for k in np.nonzero(~out)[0]:
            t, hit = strike(points[k][None], d[None], o, e1, e2)
            out[k] = not (hit & (t > .012)).any()
    return out


# Chi non deve bucare chi, muovendosi.
PAIRS = [("beast", "face"), ("beast", "cloth"), ("limbs", "cloth"), ("face", "cloth")]


def check(pose, m, sheet):
    bad, said = [], []
    n = len(m.tris)
    said.append("%s: %d triangoli (massimo %d), %d ossa, foglio %dx%d" % (pose, n, MOST, len(m.names), sheet.shape[1], sheet.shape[0]))
    if n > MOST:
        bad.append("troppi triangoli")
    if np.abs(m.amounts.sum(1) - 1).max() > 1e-6:
        bad.append("pesi che non fanno uno")
    if abs(m.pos[:, 1].min()) > .06:
        bad.append("non poggia a terra: %.3f" % m.pos[:, 1].min())
    for k, name in enumerate(m.names[1:], 1):
        if not (m.amounts[m.joints == k] > .3).any() and name != "tail1":      # la radice della coda sta nel bacino
            bad.append("l'osso %s non muove niente" % name)
    still = {}
    all_seen = np.concatenate([solid(m, sheet, k) for k in range(4)])
    for a, b in PAIRS:
        ta, tb = m.tris[m.part_of[m.tris[:, 0]] == PARTS.index(a)], solid(m, sheet, PARTS.index(b))
        e = np.unique(np.sort(np.concatenate([ta[:, [0, 1]], ta[:, [1, 2]], ta[:, [2, 0]]]), axis=1), axis=0)
        still[a, b] = e, tb, crossings(m.pos, e, tb)
    for name, motion in {**TRIALS[pose], **MOVES[pose]}.items():
        frames, _loop = motion
        for i in range(0, len(frames), max(len(frames) // 4, 1)):
            p = m.posed(frames[i])
            for (a, b), (e, tb, base) in still.items():
                who, where, part = crossings(p, e, tb)
                before = m.pos[e[who, 0]] * (1 - part)[:, None] + m.pos[e[who, 1]] * part[:, None]
                far = np.array([k not in base[0] and (len(base[1]) == 0 or np.linalg.norm(base[1] - q, axis=1).min() > DRIFT) for k, q in zip(who, before)], bool)
                where, before = where[far], before[far]
                show = seen(where, p, all_seen)
                if show.any():
                    bad.append("%s, fotogramma %d: %s buca %s in %d punti che si vedono, per esempio %s (fermo: %s)" % (name, i, a, b, show.sum(), np.round(where[show][0], 2).tolist(), np.round(before[show].mean(0), 2).tolist()))
    return said, bad


def one(pose, preview, only_check):
    m, sheet = build(pose, *shapes(pose))
    said, bad = check(pose, m, sheet)
    if preview:
        os.makedirs(preview, exist_ok=True)
        Image.fromarray(sheet[:, :, :3]).save(os.path.join(preview, "%s_cloth.png" % pose))
        poses = {**{k: v[0][0] for k, v in TRIALS[pose].items()}, "idle": MOVES[pose]["idle"][0][0]}
        tiles = [mc.snapshot(m, sheet, q, t, 6, 420, 420, 5.2, 2.3 if pose == "up" else 1.7) for q in poses.values() for t in (35, 215)]
        rows = [np.concatenate(tiles[k:k + 6] + [np.zeros_like(tiles[0])] * (6 - len(tiles[k:k + 6])), 1) for k in range(0, len(tiles), 6)]
        Image.fromarray(np.concatenate(rows, 0)).save(os.path.join(preview, "%s_poses.png" % pose))
    if not only_check and not preview and not bad:
        os.makedirs(OUT, exist_ok=True)
        data = io.BytesIO()
        Image.fromarray(sheet).save(data, "PNG")
        with open(os.path.join(OUT, "padrone_%s.png" % pose), "wb") as f:
            f.write(data.getvalue())
        path = os.path.join(OUT, "padrone_%s.glb" % pose)
        mc.write_glb(path, m, data.getvalue(), MOVES[pose], FPS, name="Padrone", every=True)
        said.append("scritto %s, impronta %s" % (os.path.relpath(path), hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))
    return said, bad


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=("up", "down"))
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    wanted = [args.only] if args.only else ["up", "down"]
    with ProcessPoolExecutor(len(wanted)) as pool:
        done = list(pool.map(one, wanted, [args.preview] * len(wanted), [args.check] * len(wanted)))
    wrong = False
    for said, bad in done:
        print("\n".join(said + ["  [NO] " + b for b in bad]))
        wrong |= bool(bad)
    if wrong:
        sys.exit("Un controllo non passa.")


if __name__ == "__main__":
    main()
