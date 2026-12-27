"""Il forno del Padrone, il boss in 3D (docs/superpowers/specs/2026-12-27-boss-padrone-design.md). È scolpito due volte,
una per posizione: in piedi e incappucciato (up), a quattro zampe con la faccia di lui che pende (down). Stesse ossa, due
modelli da pochi piani: se ne vede uno per volta.
  python3 tools/padrone_model.py            sforna in art/padrone/ (un minuto); poi si importa
  --only up|down                            una posizione sola
  --check                                   solo i controlli
  --preview <cartella>                      solo le foto dei movimenti, a fotogrammi
Vuole: pip install numba scikit-image fast-simplification xatlas scipy pillow"""
import argparse
import hashlib
import io
import os
import pickle
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import model_core as mc
import padrone_body as body
import padrone_bones as bones
from padrone_checks import check_body, check_clip, jobs
from padrone_moves import CLIPS, make
from padrone_rig import FPS, Rig
from padrone_shape import cook, cook_face
from sculpt_core import V

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "padrone")
# Il centro della figura sul terreno, avanti e indietro.
CENTER = dict(up=-.45, down=-2.10)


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
    legs = bones.limbs_skin(forms[3], clays[3], at, names, pose)
    skins = [bones.beast_skin(forms[0], clays[0], at, names), bones.face_skin(forms[1], clays[1], at, names, pose), bones.cloth_skin(forms[2], clays[2], at, names, pose, legs), legs]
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


def strips(m, sheet, pose, folder, name):
    """Un movimento a fotogrammi, di tre quarti e di fianco, per guardarlo senza Godot."""
    poses = make(Rig(m, pose), [name])[0][name][0]
    shown = [poses[i] for i in np.linspace(0, len(poses) - 1, 10).round().astype(int)]
    rows = [np.concatenate([mc.snapshot(m, sheet, p, -t, 6, 280, 280, 5.4 if pose == "up" else 4.4, 2.3 if pose == "up" else 1.5) for p in shown[k:k + 5]], 1) for t in (30, 85) for k in (0, 5)]
    Image.fromarray(np.concatenate(rows, 0)).save(os.path.join(folder, "%s_%s.jpg" % (pose, name)), quality=90)


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=("up", "down"))
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    wanted = [args.only] if args.only else ["up", "down"]
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
    wrong = False
    with ProcessPoolExecutor() as pool:
        built = dict(zip(wanted, pool.map(whole, wanted)))
        work = [(pose, name) for pose in wanted for name in (CLIPS[pose] if args.preview else jobs(pose))]
        if args.preview:
            list(pool.map(strips, *zip(*[(*built[p], p, args.preview, n) for p, n in work])))
            return
        # i movimenti lunghi per primi, così i processori finiscono insieme
        work.sort(key=lambda w: -CLIPS[w[0]].get(w[1], (0, 0))[1])
        done = dict(zip(work, pool.map(check_clip, *zip(*[(p, *built[p], n) for p, n in work]))))
    for pose in wanted:
        said, bad = check_body(pose, *built[pose])
        for name in jobs(pose):
            said, bad = said + done[pose, name][0], bad + done[pose, name][1]
        print("\n".join(said + ["  [NO] " + b for b in bad]))
        wrong |= bool(bad)
    if wrong:
        sys.exit("Un controllo non passa: non scrivo niente.")
    if not args.check:
        for pose in wanted:
            write(pose, *built[pose])


def whole(pose):
    """La scultura è la parte lenta: finché le sue ricette non cambiano si riprende da una copia messa da parte."""
    here = os.path.dirname(os.path.abspath(__file__))
    recipe = b"".join(open(os.path.join(here, f), "rb").read() for f in ("sculpt_core.py", "padrone_body.py", "padrone_face.py", "padrone_paint.py", "padrone_shape.py"))
    kept = os.path.join(tempfile.gettempdir(), "padrone_%s_%s.pkl" % (pose, hashlib.sha256(recipe).hexdigest()[:16]))
    if not os.path.exists(kept):
        clays, forms = shapes(pose)
        for clay in clays:      # le ombre servono solo a dipingere, e non si possono mettere da parte
            clay.dark = None
        with open(kept + ".new", "wb") as f:
            pickle.dump((clays, forms), f)
        os.replace(kept + ".new", kept)
    with open(kept, "rb") as f:
        return build(pose, *pickle.load(f))


def write(pose, m, sheet):
    os.makedirs(OUT, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(sheet).save(data, "PNG")
    with open(os.path.join(OUT, "padrone_%s.png" % pose), "wb") as f:
        f.write(data.getvalue())
    path = os.path.join(OUT, "padrone_%s.glb" % pose)
    mc.write_glb(path, m, data.getvalue(), make(Rig(m, pose))[0], FPS, name="Padrone", every=True)
    print("scritto %s, impronta %s" % (os.path.relpath(path), hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))


if __name__ == "__main__":
    main()
