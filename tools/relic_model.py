"""I cimeli in 3D, low-poly: le ricette (docs/superpowers/specs/2026-12-26-cimeli-3d-altare-design.md).

    python3 tools/relic_model.py                       sforna modello, tessuto e foto in art/relics/
    python3 tools/relic_model.py --only bell           uno solo
    python3 tools/relic_model.py --preview <cartella>  anche un foglio di foto da guardare
    python3 tools/relic_model.py --check               solo i controlli

Sono della mano del domatore (Davide, 2026-12-26): oggetti vecchi e consumati, scuri, dipinti a
pixel, con un colore acceso solo. Le ricette sono una famiglia per file (relic_focus.py,
relic_reactions.py, relic_squad.py, relic_tamer.py, relic_armies.py), quello che hanno in comune
in relic_core.py, gli attrezzi in model_core.py. Ogni cimelio è sospeso: il suo
centro è l'origine, Y in alto, il davanti è +Z. Misure in unità del gioco.
"""
import argparse
import hashlib
import io
import os
import sys

import numpy as np
from PIL import Image

import relic_armies
import relic_focus
import relic_reactions
import relic_squad
import relic_tamer
from model_core import Model, edged, paint_model, snapshot, write_glb
from relic_core import COMMON
from tamer_model import EDGE

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art")
OUT = "relics"        # la cartella dentro art/
ATLAS = 384
DENSITY = 100.0
MAX_TRIANGLES = 800
MORE_CHECKS = []      # altri controlli di chi usa questo forno: fanno (va bene?, cosa dire) da un modello
REACH = 0.54          # girando sta tutto in un cerchio così: il riquadro del poster è poco più largo
PHOTO = 256

# Nome del cimelio: (la sua famiglia, ricetta, giro e inclinazione della foto, colori che brillano).
RELICS = {name: (family,) + recipe for family in (relic_focus, relic_reactions, relic_squad, relic_tamer, relic_armies) for name, recipe in family.RELICS.items()}


# --- Controlli e file ------------------------------------------------------------------------
def build(name):
    m = Model([("root", None, (0, 0, 0))], DENSITY, ATLAS)
    RELICS[name][1](m)
    points = np.array(m.pos)
    # Sospeso: l'asse su cui gira passa dove il cerchio che lo contiene è il più piccolo.
    m.shift = (points.max(axis=0) + points.min(axis=0)) / 2
    for k in range(1, 2000):
        away = points[:, [0, 2]] - m.shift[[0, 2]]
        m.shift[[0, 2]] += away[np.hypot(away[:, 0], away[:, 1]).argmax()] / (k + 1)
    # Chi è troppo alto per il riquadro si rimpicciolisce tutto insieme (dopo il tessuto: vedi make).
    away = points - m.shift
    m.fit = min(1.0, (REACH - .005) / max(np.hypot(away[:, 0], away[:, 2]).max(), np.abs(away[:, 1]).max()))
    m.finish()
    return m


def checks(name, m):
    bad = []
    say = lambda ok, text: (print(("[ok] " if ok else "[NO] ") + "%s: %s" % (name, text)), None if ok else bad.append(text))
    say(len(m.tris) <= MAX_TRIANGLES, "triangoli: %d (al massimo %d)" % (len(m.tris), MAX_TRIANGLES))
    inside = sorted({q["name"] for k, q in enumerate(m.parts) if q["closed"] and not q["settled"] and m.volume(k) < -1e-7})
    say(not inside, "le facce guardano in fuori %s" % ", ".join(inside))
    p = m.pos[m.tris]
    say(np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).min() > 1e-8, "nessun triangolo vuoto")
    say(m.uv.min() >= 0 and m.uv.max() <= 1, "tessuto dentro il foglio (usate %d righe su %d)" % (m.used, m.atlas))
    q = (m.pos - m.shift) * m.fit
    say(np.hypot(q[:, 0], q[:, 2]).max() < REACH and np.abs(q[:, 1]).max() < REACH, "girando sta nel riquadro (largo %.2f, alto %.2f)" % (np.hypot(q[:, 0], q[:, 2]).max(), np.abs(q[:, 1]).max()))
    for more in MORE_CHECKS:
        say(*more(m))
    return bad


def photo(name, m, texture):
    """La foto per fasce e mappa: grande, poi rimpicciolita, col filo chiaro del ritratto."""
    big, empty = 4, (255, 0, 255)
    img = snapshot(m, texture, {}, RELICS[name][2], RELICS[name][3], PHOTO * big, PHOTO * big, REACH * 2.1, 0, back=empty, glow=True)
    return Image.fromarray(edged(img, np.any(img != np.array(empty, np.uint8), 2), PHOTO, EDGE), "RGBA")


def make(name, args):
    m = build(name)
    bad = checks(name, m)
    if args.check:
        return not bad
    texture = paint_model(m, {**COMMON, **RELICS[name][0].PAINTERS}, RELICS[name][4])
    m.pos = (m.pos - m.shift) * m.fit
    shot = photo(name, m, texture)
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        tiles = [snapshot(m, texture, {}, turn, 12, 420, 420, 1.2, 0, glow=True) for turn in (20, 80, 140, 200, 260, 320)]
        tiles += [snapshot(m, texture, {}, 20, 50, 420, 420, 1.2, 0, glow=True), snapshot(m, texture, {}, 20, -30, 420, 420, 1.2, 0, glow=True)]
        Image.fromarray(np.concatenate([np.concatenate(tiles[:4], 1), np.concatenate(tiles[4:], 1)], 0)).save(os.path.join(args.preview, name + ".png"))
        shot.save(os.path.join(args.preview, name + "_photo.png"))
    if bad:
        return False
    folder = os.path.join(ART, OUT)
    os.makedirs(folder, exist_ok=True)
    data = io.BytesIO()
    Image.fromarray(texture).save(data, "PNG")
    with open(os.path.join(folder, name + "_cloth.png"), "wb") as f:
        f.write(data.getvalue())
    shot.save(os.path.join(folder, name + "_photo.png"))
    path = os.path.join(folder, name + ".glb")
    write_glb(path, m, data.getvalue(), {}, 1, name.capitalize())
    print("Scritti art/%s/%s, impronta %s" % (OUT, name, hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]))
    return True


def main(recipes=None, out="relics", atlas=ATLAS, kinds=None):
    """Senza argomenti sforna i cimeli; fruit_model.py gli passa le sue ricette e la sua cartella."""
    global RELICS, OUT, ATLAS
    RELICS, OUT, ATLAS = recipes or RELICS, out, atlas
    args = argparse.ArgumentParser()
    args.add_argument("--only", choices=list(RELICS))
    if kinds:
        args.add_argument("--kind", choices=list(kinds))
    args.add_argument("--preview")
    args.add_argument("--check", action="store_true")
    args = args.parse_args()
    good = [make(name, args) for name in ([args.only] if args.only else kinds[args.kind] if kinds and args.kind else RELICS)]
    if not all(good):
        sys.exit("Un controllo non passa: quello non è stato scritto.")


if __name__ == "__main__":
    main()
