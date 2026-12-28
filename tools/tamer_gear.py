"""L'equipaggiamento a pezzi del domatore: mette i pezzi sul corpo base e ne fa un modello da guardare.

    python3 tools/tamer_gear.py <cartella> raven_head,raven_arms ...   un modello per ogni combinazione
    python3 tools/tamer_gear.py --list                                 i pezzi che ci sono

Cinque posti: testa, spalle, busto, braccia, gambe. Un pezzo sta sopra il corpo base e va con tutti gli altri.
Qui si fanno solo i modelli interi, da guardare con docs/bozze/equipaggiamento_a_pezzi/foto.gd: i pezzi che monta il
gioco li scrive gear_bake.py.
"""
import io
import os
import sys

import numpy as np
from PIL import Image

import gear_core as gc
import gear_sets as gs
import gear_street
import tamer_base as tb
import tamer_model as tm
import tamer_wardrobe as tw
from model_core import Model, smooth, write_glb
from tamer_moves import bones, learn_soles

PIECES = dict(gear_street.PIECES)
SETS = ("raven", "diver", "stag", "hat", "hood")
# Il vestito di sempre: un cappotto, un paio di guanti e un paio di stivali; due teste e due cose sulle spalle.
USUAL = dict(hat_head="cappello", hat_shoulders="bavero", hood_head="cappuccio", hood_shoulders="mantellina", hat_chest="cappotto", hat_arms="guantone", hat_legs="falde e stivali")
PIECES.update({"%s_%s" % (n, slot): ("%s: %s" % (tw.SETS[n][0], gs.TITLES[slot]), slot, None) for n in SETS for slot in gs.SLOTS if n not in ("hat", "hood") or "%s_%s" % (n, slot) in USUAL})
PIECES.update({k: ("Di sempre: " + v, k.split("_")[1], None) for k, v in USUAL.items()})
STREET = {**gc.PAINTERS, **gear_street.PAINTERS}
ORDER = ("legs", "chest", "shoulders", "arms", "back", "head")      # dal più vicino al corpo al più esterno
# Quanto è grosso quello che sta sul busto: cinghie e mantelle gli passano sopra.
THICK = dict(corazza=.058, gilet=.040)
# La pelle e i capelli del corpo base restano puliti; i suoi vestiti hanno la sporcizia di tutto il resto.
UNROLLED = [(.250, .052, .057), (.300, .050, .056), (.350, .050, .055), (.440, .046, .050)]
SKIN = ("face", "neck", "ear", "palm", "finger", "thumb", "bare", "hair", "lock")


def base_painters():
    """I pittori del corpo base, col loro nome (`base_`): non coprono quelli dei set."""
    def dirty(paint):
        def one(t):
            clean, tb.shade = tb.shade, gc.shade
            out = paint(t)
            tb.shade = clean
            return out
        return one
    return {"base_" + k: v if k.startswith(SKIN) else dirty(v) for k, v in {**tm.PAINTERS, **tb.PAINTERS}.items() if k in tb.PAINTERS or k == "buckle"}


def keep(m, parts):
    """Toglie dal modello, prima di chiuderlo, le parti che non servono."""
    new = {k: n for n, k in enumerate(k for k in range(len(m.parts)) if parts[k])}
    points = [j for j, k in enumerate(m.part_of) if k in new]
    at = {j: n for n, j in enumerate(points)}
    m.tris = [tuple(at[j] for j in t) for t in m.tris if t[0] in at]
    m.pos, m.local, m.weights = ([a[j] for j in points] for a in (m.pos, m.local, m.weights))
    m.part_of = [new[m.part_of[j]] for j in points]
    m.parts = [q for k, q in enumerate(m.parts) if k in new]


def slimmer(m, wide=.80, deep=.66, low=.54, high=.66):
    """Sotto un cappotto senza spacco la coscia del corpo base è più magra, soprattutto davanti e dietro, come nei set
    di sempre: in ginocchio e a terra lo bucherebbe."""
    for j, part in enumerate(m.part_of):
        if m.parts[part]["name"] in ("legL", "legR"):
            p = m.pos[j]
            k = float(smooth(low, high, p[1]))
            axis = np.array((np.sign(p[0]) * np.interp(p[1], (.555, .74, .915), (.105, .091, .070)), p[1], .004))
            m.pos[j] = axis + (p - axis) * (1 - (1 - wide) * k, 1, 1 - (1 - deep) * k)


def inside(m):
    """L'interno di maniche, guanti e giacche: il gioco non disegna il retro delle facce, e dall'apertura si vedrebbe
    attraverso. Ogni faccia aperta ha la sua gemella girata
    verso dentro, nello stesso posto: di ognuna si vede solo il suo lato."""
    names = [m.parts[k]["name"] for k in m.part_of]
    mine = np.array([names[t[0]].startswith(gs.HOLLOW) and not names[t[0]].endswith(("wrapA", "wrapB")) for t in m.tris])
    used = np.unique(m.tris[mine])
    if len(used) == 0:
        return
    new = np.full(len(m.pos), -1)
    new[used] = len(m.pos) + np.arange(len(used))
    m.twins = used                                                  # di chi è gemello ogni punto nuovo (gear_bake)
    m.tris = np.concatenate([m.tris, new[m.tris[mine]][:, ::-1]])
    m.pos = np.concatenate([m.pos, m.pos[used]])
    m.normal = np.concatenate([m.normal, -m.normal[used]])
    m.uv, m.part_of, m.joints, m.amounts, m.local = (np.concatenate([a, a[used]]) for a in (m.uv, m.part_of, m.joints, m.amounts, m.local))


def build(names):
    tm.LOOK = "bare"
    m = Model(bones(), tm.DENSITY, 1024)
    worn = {}                                                    # posto: set
    for n in names:
        if n.split("_")[0] in SETS:
            worn[n.split("_")[1]] = n.split("_")[0]
    street = [n for n in names if n in gear_street.PIECES]
    own = "".join(gear_street.OWN_HANDS.get(n, "") for n in street)
    tb.torso(m)
    tb.legs(m)
    bare = tb.hand
    tb.hand = lambda m, side: None if side in own else bare(m, side)
    taken = set(worn) | {PIECES[n][1] for n in street}
    # Coi guanti la manica della maglia è srotolata e ci finisce dentro: il gomito non resta mai scoperto.
    down, cuffed = "arms" in worn and "chest" not in taken, tm.cuffed
    if down:
        tm.cuffed = lambda m, part, side, spots, *rest, **more: None if part.startswith("roll") else cuffed(m, part, side, spots + UNROLLED if part.startswith("sleeve") else spots, *rest, **more)
    tb.arms(m)
    tm.cuffed = cuffed
    tb.hand = bare
    tb.neck(m)
    tb.face(m)
    tb.ears(m)
    if not any(n in gear_street.NO_HAIR for n in street):
        lock = tb.lock
        if worn.get("head") in gs.TUCKED:
            tb.lock = lambda m, path, *rest: lock(m, path, *rest) if abs(path[0][1]) < 30 else None
        first = len(m.parts)
        tb.hair(m)
        tb.lock = lock
        if worn.get("head") in gs.PRESSED:
            gs.pressed(m, first, worn["head"])
    if worn.get("legs") in tw.CLOSED_BACK and worn.get("chest", worn["legs"]) == worn["legs"]:
        slimmer(m)
    elif worn.get("legs") in tw.CLOSED_BACK:
        slimmer(m, .76, .50)                                        # cadendo la coscia sfiorava l'orlo della giacca di un altro set
    elif worn.get("legs") == "hat":
        slimmer(m, .90, .76, .62, .74)                              # correndo e ordinando di lato sfiorava la falda dietro
    elif "chest" in worn and "legs" not in taken:
        # Sotto l'orlo di una giacca: solo in cima, dove la coscia che va indietro lo toccherebbe.
        slimmer(m, .88, .76, .68, .79)
    hidden = {c for slot, who in worn.items() for c in gs.BASE[who][1][slot]}
    show = []
    for q in m.parts:
        show.append(not ("hips" if q["name"] == "hips" else "leg" if q["name"].startswith("leg") else q["paint"]) in hidden)
        q["paint"] = "shaded_face" if q["paint"] == "face" and worn.get("head") in gs.TUCKED else "base_" + q["paint"]
        # Di chi è, e chi gli fa ombra (gear_bake: il viso sotto un cappello è più scuro).
        shade = "head" if q["name"].startswith(("face", "neck", "ear", "hair", "lock")) else "legs" if q["name"].startswith(("hips", "leg", "boot", "shoe", "foot", "belt")) else "chest"
        q["own"], q["sky"] = "body", (shade, worn.get(shade, ""))
    first = len(m.parts)
    tm.scarf(m)
    for q in m.parts[first:]:
        q["own"] = "scarf"
    gc.OVER[0] = max([THICK.get(n, 0.0) for n in names] + [0.0])
    for n in sorted(street, key=lambda n: ORDER.index(PIECES[n][1])):
        PIECES[n][2](m)
    for q in m.parts[first:]:
        q["paint"] = "street_" + q["paint"] if q["paint"] in STREET else q["paint"]
    show += [True] * (len(m.parts) - first)
    for name in sorted(set(worn.values())):
        mine = {slot for slot, who in worn.items() if who == name}
        under = "legs" in mine and worn.get("chest") in gs.WIDE and worn["chest"] != name
        for k, area in gs.whole(m, name, "chest" in mine and "arms" not in taken, worn.get("shoulders") and gs.over_of(worn["shoulders"])).items():
            q = m.parts[k]
            could = gs.places(area, q["name"], np.array([m.pos[j] for j, part in enumerate(m.part_of) if part == k]))
            show.append(bool(could & mine) and q["paint"].split("_")[0] not in gs.BASE[name][0] and not (under and could == {"legs"} and q["paint"].split("_")[0] in gs.BELTS))
            if name in gs.ALONE and "chest" in mine and "shoulders" not in mine and "chest" in could and q["paint"].endswith("_" + name):
                q["paint"] += "_alone"
            if q["name"] == "box" and "shoulders" in worn and gs.over_of(worn["shoulders"]) == "mantle" and all(m.pos[j][1] > 1.1 and m.pos[j][2] < 0 for j, part in enumerate(m.part_of) if part == k):
                show[-1] = False                                    # il piombo sulla schiena sparirebbe a metà sotto una mantella
            # Quello che va bene a busto e gambe dello stesso set è del busto.
            q["own"] = next(iter(could)) if len(could) == 1 else "chest" if "chest" in mine else "legs"
            q["mine"], q["split"] = mine, area == "dress" and q["name"].startswith(gs.LONG) and len(could) > 1
        for slot in sorted(mine):
            for when, near, make in gs.EXTRA.get(name, {}).get(slot, ()):
                if near not in taken if when == "vuoto" else worn.get(near) != name:
                    first = len(m.parts)
                    make(m, worn)
                    show += [True] * (len(m.parts) - first)
                    for q in m.parts[first:]:
                        q["own"] = slot
    keep(m, show)
    m.finish()
    # I teli lunghi si tagliano dopo aver fatto le normali: così, rimessi insieme, la luce non mostra la giunta.
    left = np.array([not (q := m.parts[m.part_of[t[0]]]).get("split") or bool(gs.place_of(q["name"], m.pos[t][:, 1].mean()) & q["mine"]) for t in m.tris])
    m.tris = m.tris[left]
    m.outside, m.twins = len(m.pos), np.array([], int)
    inside(m)
    m.solid = None
    learn_soles(m)
    return m


def all_painters():
    tm.PAINTERS = {**tm.PAINTERS, **base_painters(), **{"street_" + k: v for k, v in STREET.items()}}


def lit(texture):
    """Il quarto canale: quello che brilla da solo."""
    glow = np.zeros(texture.shape[:2], bool)
    for color in list(gc.GLOWS) + list(tm.GLOWS):
        glow |= (texture[:, :, :3] == np.round(color).astype(int)).all(axis=2)
    texture[glow, 3] = 128
    return texture


def main():
    if "--list" in sys.argv:
        for k, (title, slot, _) in PIECES.items():
            print("%-18s %-10s %s" % (k, slot, title))
        return
    out = sys.argv[1]
    all_painters()
    os.makedirs(out, exist_ok=True)
    for arg in sys.argv[2:]:
        names = [n for n in arg.split(",") if n != "corpo"]
        m = build(names)
        texture = lit(tm.paint(m, 24))
        data = io.BytesIO()
        Image.fromarray(texture).save(data, "PNG")
        stem = os.path.join(out, "_".join(names) or "corpo")
        open(stem + ".png", "wb").write(data.getvalue())
        write_glb(stem + ".glb", m, data.getvalue(), tm.bake_clips(m), tm.FPS)
        print(arg, len(m.tris), "triangoli")


if __name__ == "__main__":
    main()
