"""L'equipaggiamento a pezzi del domatore: mette i pezzi sul corpo base e ne fa un modello da guardare.

    python3 tools/tamer_gear.py <cartella> raven_head,raven_arms ...   un modello per ogni combinazione
    python3 tools/tamer_gear.py --list                                 i pezzi che ci sono

Cinque posti: testa, spalle, busto, braccia, gambe. Un pezzo sta sopra il corpo base e va con tutti gli altri.
Non è ancora nel gioco: per ora i modelli si guardano con docs/bozze/equipaggiamento_a_pezzi/foto.gd.
"""
import io
import os
import sys

import numpy as np
from PIL import Image

import gear_beasts
import gear_core as gc
import gear_street
import tamer_base as tb
import tamer_model as tm
from model_core import Model, write_glb
from tamer_moves import bones, learn_soles

FAMILIES = (gear_street, gear_beasts)
PIECES = {k: v for f in FAMILIES for k, v in f.PIECES.items()}
OWN_HANDS = {k: v for f in FAMILIES for k, v in f.OWN_HANDS.items()}
NO_HAIR = [k for f in FAMILIES for k in f.NO_HAIR]
SLOTS = ("legs", "chest", "shoulders", "arms", "back", "head")      # dal più vicino al corpo al più esterno
# Quanto è grosso quello che sta sul busto: cinghie e mantelle gli passano sopra.
THICK = dict(corazza=.058, gilet=.040, raven_chest=.022, diver_chest=.012, stag_chest=.026)


# I pezzi hanno i pixel grossi del domatore di sempre; viso e capelli li tengono piccoli, se no gli occhi si perdono.
COARSE = .70
# I vestiti del corpo base prendono la stessa sporcizia dei pezzi, la sciarpa il disegno di sempre: la pelle no.
SKIN = ("face", "neck", "ear", "palm", "finger", "bare", "hair", "lock")


def dirty(painters):
    """I vestiti del corpo base coi materiali dei pezzi."""
    def go(paint):
        def one(t):
            clean, tb.shade = tb.shade, gc.shade
            out = paint(t)
            tb.shade = clean
            return out
        return one
    return {k: v if k.startswith(SKIN) else go(v) for k, v in painters.items()}


def build(names):
    tm.LOOK = "bare"
    m = Model(bones(), tm.DENSITY * COARSE, 1024)
    own = "".join(OWN_HANDS.get(n, "") for n in names)
    tb.torso(m)
    tb.legs(m)
    bare = tb.hand
    tb.hand = lambda m, side: None if side in own else bare(m, side)
    tb.arms(m)
    tb.hand = bare
    tb.neck(m)
    m.density = tm.DENSITY
    tm.scarf(m)
    tb.face(m)
    tb.ears(m)
    if not any(n in NO_HAIR for n in names):
        tb.hair(m)
    m.density = tm.DENSITY * COARSE
    gc.OVER[0] = max([THICK.get(n, 0.0) for n in names] + [0.0])
    for n in sorted(names, key=lambda n: SLOTS.index(PIECES[n][1])):
        PIECES[n][2](m)
    m.finish()
    m.solid = None
    learn_soles(m)
    return m


def main():
    if "--list" in sys.argv:
        for k, (title, slot, _) in PIECES.items():
            print("%-18s %-10s %s" % (k, slot, title))
        return
    out = sys.argv[1]
    tm.PAINTERS = {**tm.PAINTERS, **dirty({k: v for k, v in tb.PAINTERS.items() if k not in ("scarf", "tail")}), **gc.PAINTERS, **{k: v for f in FAMILIES for k, v in f.PAINTERS.items()}}
    os.makedirs(out, exist_ok=True)
    for arg in sys.argv[2:]:
        names = [n for n in arg.split(",") if n != "corpo"]
        m = build(names)
        texture = tm.paint(m, 24)
        glow = np.zeros(texture.shape[:2], bool)
        for color in gc.GLOWS:
            glow |= (texture[:, :, :3] == np.round(color).astype(int)).all(axis=2)
        texture[glow, 3] = 128
        data = io.BytesIO()
        Image.fromarray(texture).save(data, "PNG")
        stem = os.path.join(out, "_".join(names) or "corpo")
        open(stem + ".png", "wb").write(data.getvalue())
        write_glb(stem + ".glb", m, data.getvalue(), tm.bake_clips(m), tm.FPS)
        print(arg, len(m.tris), "triangoli")


if __name__ == "__main__":
    main()
