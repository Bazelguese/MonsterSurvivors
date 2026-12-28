"""Ricetta di Scavino, la talpa-geode (stadio 2). Quattro zampe pesanti, il busto di
pietra coi cristalli (ognuno rigido, attaccato alla base), la testa col collare e la trivella.
La trivella ha tre disegni di ricambio che, uno dopo l'altro, la fanno girare.
Si sforna con python3 tools/rig_bake.py talpa."""

import numpy as np

import rig_mole
import rig_mole_worker
from rig_core import Part, cut, moved, over, smooth_shape, step, wipe
from rig_four import Four

NAME = "talpa_geode_2"
PICTURE = "talpa_geode_2"
BLOCK = 2.0

INK = (15, 13, 11)

BONES = [
    ("body", None, (160, 186), (130, 170)),
    ("hips", "body", (196, 170), (226, 160)),
    ("chest", "body", (138, 160), (104, 150)),
    ("head", "chest", (118, 134), (64, 143)),
    ("drill", "head", (62, 144), (6, 152)),
    ("show_a", "head", (62, 144), (6, 152)),
    ("show_b", "head", (62, 144), (6, 152)),
    ("show_c", "head", (62, 144), (6, 152)),
    ("ruff", "head", (122, 112), (140, 104)),
    ("crest", "head", (100, 92), (118, 70)),
    ("c1", "chest", (98, 72), (97, 12)),
    ("c2", "body", (120, 78), (136, 24)),
    ("c3", "body", (148, 104), (174, 4)),
    ("c4", "body", (190, 84), (200, 38)),
    ("c5", "hips", (196, 102), (221, 56)),
    ("c6", "body", (166, 122), (176, 76)),
    ("fn1", "chest", (142, 158), (146, 194)),
    ("fn2", "fn1", (146, 194), (131, 226)),
    ("fn3", "fn2", (131, 226), (100, 242)),
    ("ff1", "chest", (78, 166), (72, 190)),
    ("ff2", "ff1", (72, 190), (55, 212)),
    ("ff3", "ff2", (55, 212), (20, 226)),
    ("hn1", "hips", (208, 166), (226, 192)),
    ("hn2", "hn1", (226, 192), (224, 212)),
    ("hn3", "hn2", (224, 212), (200, 230)),
    ("hf1", "body", (146, 158), (160, 180)),
    ("hf2", "hf1", (160, 180), (158, 200)),
    ("hf3", "hf2", (158, 200), (134, 214)),
]
ROLES = rig_mole.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
# I cristalli sono duri: tremano appena e si fermano subito.
LOOSE = [(c, 0.10, 520.0, 20.0) for c in ("c1", "c2", "c3", "c4", "c5", "c6")] + [("ruff", 0.35, 170.0, 13.0), ("crest", 0.35, 190.0, 13.0)]

DRILL = [(0, 168), (0, 146), (30, 128), (42, 125), (60, 125), (65, 132), (67, 158), (62, 166), (40, 166)]
HEAD = [(65, 163), (67, 158), (65, 132), (60, 125), (41, 125), (37, 116), (37, 99), (44, 96), (50, 97), (50, 82), (60, 79), (66, 82), (75, 66),
        (82, 67), (84, 67), (86, 88), (90, 88), (112, 69), (121, 67), (121.5, 103), (128, 98), (143, 98), (143, 118), (137, 122), (127, 126), (134, 128),
        (143, 135), (143, 141), (126, 142), (125, 158), (107, 159), (104, 160), (103, 180), (98, 181), (90, 170), (83, 162), (74, 168), (57, 170), (57, 163)]
CRYSTALS = {
    "c1": [(78, 72), (80, 40), (96, 9), (106, 18), (118, 40), (113, 64), (98, 65), (88, 73)],
    "c2": [(112, 66), (116, 44), (134, 21), (143, 27), (141, 44), (134, 62), (130, 78), (122, 77)],
    "c3": [(131, 78), (135, 60), (142, 34), (170, 1), (182, 2), (191, 40), (186, 74), (172, 74), (156, 92), (152, 107), (142, 106)],
    "c4": [(184, 76), (188, 50), (198, 36), (208, 40), (206, 60), (192, 72), (190, 84)],
    "c5": [(186, 102), (189, 76), (204, 62), (216, 54), (228, 56), (222, 84), (208, 102)],
    "c6": [(152, 118), (155, 96), (174, 75), (184, 80), (184, 104), (174, 125), (166, 125)],
}


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    wipe(src, [(204, 56), (209, 56), (209, 62), (204, 62)])
    parts = []
    fn_hole = [(121, 143), (134, 142), (138, 152), (147, 155), (158, 153), (160, 174), (164, 186), (164, 200), (159, 214), (155, 224), (157, 240), (157, 256), (80, 256), (84, 236), (103, 204), (118, 191)]
    hn_hole = [(180.5, 162), (200, 150), (213, 150), (222, 164), (256, 172), (256, 256), (190, 256), (192, 212), (200, 206), (186, 196), (180.5, 182)]

    # --- Zampa dietro lontana: e' la copia di quella vicina, in ombra; nel disegno se ne vede solo il tallone.
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, hn_hole), -68, -16, (0.62, 0.62, 0.66))
    hf.take(src, [(150, 224), (156, 214), (164, 203), (166, 188), (182, 188), (182, 222)])
    parts.append(hf)

    # --- Petto e pancia: pelo scuro, dietro a tutto il resto.
    chest = new("belly", ["chest", "body", "hips"])
    chest.reach(smooth_shape([(43, 150), (43, 172), (56, 180), (84, 187), (118, 191), (152, 191), (184, 188), (206, 176), (206, 140), (120, 120), (60, 126)]), shade=0.9)
    chest.take(src, [(40, 160), (57, 161), (57, 172), (50, 181), (40, 183)])
    chest.take(src, [(74, 170), (83, 162), (90, 170), (98, 181), (104, 181), (105, 159), (119, 159), (122, 192), (90, 190), (82, 182)])
    chest.take(src, [(156, 156), (184, 156), (184, 190), (160, 190)])
    parts.append(chest)

    # --- Zampa davanti lontana: la spalla sale sotto il collare.
    ff = new("front_far", ["ff1", "ff2", "ff3"])
    ff.take(src, [(8, 236), (8, 214), (30, 200), (42, 182), (50, 178), (58, 171), (74, 170), (84, 174), (94, 184), (94, 192), (84, 206), (76, 222), (66, 236)])
    parts.append(ff)

    # --- La criniera di dietro: una copia in ombra del pelo della testa, a mezza strada fra testa e petto.
    mane = new("mane", ["head", "chest"])
    mane.under = moved(cut(src, HEAD), 14, 8, (0.70, 0.68, 0.68))
    parts.append(mane)

    # --- Busto: pietra e cristalli.
    body = new("body", ["body"])
    body.reach(smooth_shape([(82, 58), (82, 80), (94, 92), (104, 108), (110, 126), (122, 146), (150, 158), (186, 164), (222, 160), (226, 120), (180, 90), (120, 64)]),
               like=lambda c: c[..., 0] - c[..., 2] < 0.13)
    # Sotto la testa le rocce continuano: sono copie di quelle vere del fianco, piu' in ombra.
    stones = cut(src, [(146, 122), (160, 118), (172, 124), (184, 111), (203, 116), (206, 100), (222, 104), (230, 140), (226, 160), (206, 152), (176, 158), (158, 150), (146, 138)])
    stones[..., 3] *= stones[..., 0] - stones[..., 2] < 0.2      # senza lo spigolo del cristallo
    body.under = over(moved(stones, -36, -2, (0.74, 0.74, 0.76)), moved(stones, -64, -32, (0.86, 0.86, 0.88)))
    body.take(src, [(84, 62), (82, 66), (73, 66), (74, 40), (94, 4), (112, 20), (122, 30), (134, 18), (146, 24), (172, 0), (184, 0), (194, 34), (208, 34), (210, 52), (230, 52),
                    (226, 86), (234, 150), (226, 168), (206, 158), (184, 160), (166, 158), (158, 151), (147, 150), (138, 147), (126, 140), (118, 100), (84, 88)], [HEAD, DRILL])
    body.exact = True      # se no il primo cristallo, staccato dagli altri da una riga, andrebbe alla testa e si muoverebbe con lei
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"])
    hn.reach(smooth_shape([(181, 176), (184, 158), (196, 146), (212, 146), (224, 158), (226, 180), (204, 194)]))
    hn.take(src, hn_hole)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"])
    fn.reach(smooth_shape([(118, 176), (117, 160), (122, 146), (133, 139), (144, 146), (142, 168)]))
    fn.take(src, fn_hole)
    parts.append(fn)

    # --- Trivella (e i suoi giri), poi la testa sopra il suo attacco.
    drill = new("drill", ["drill"])
    drill.reach([(56, 126), (71, 129), (73, 145), (71, 161), (56, 164)])
    drill.take(src, DRILL)
    parts.append(drill)
    parts += rig_mole.spinning(src, DRILL, [4, 26, 47, 66], 60, [(56, 127), (70, 130), (72, 145), (70, 160), (56, 163)], BLOCK, INK)
    head = new("head", ["head", "ruff", "crest"])
    head.take(src, HEAD)
    parts.append(head)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(176, 206, x)
        front = step(140, 108, x)
        w.put("hips", back).put("chest", front).put("body", np.maximum(1 - back - front, 0.0))
        # Ogni cristallo gira tutto insieme attorno alla sua base.
        for name, shape in CRYSTALS.items():
            near = rig_mole.inside(shape, w.p)
            w.w *= (1 - near)[:, None]
            w.add(name, near)
    elif part.name == "belly":
        back, front = step(166, 200, x), step(136, 100, x)
        w.put("hips", back).put("chest", front).put("body", np.maximum(1 - back - front, 0.0))
    elif part.name == "mane":
        w.put("head", np.full(len(x), 0.5)).put("chest", np.full(len(x), 0.5))
    elif part.name == "head":
        ruff = step(118, 138, x) * 0.8
        crest = step(92, 72, y) * 0.8 * (1 - ruff)
        w.put("ruff", ruff).put("crest", crest).put("head", 1 - ruff - crest)
    else:
        w.leg(part.bones, -4.0, 4.0)


def clips():
    return rig_mole_worker.clips(Four(BONES, down=38.0, splay=(46.0, 24.0, -16.0, -12.0)))
