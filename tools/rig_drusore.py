"""Ricetta di Drusore (talpa, stadio 3): come Scavino, ma piu' grosso, con gli occhi aperti, un
cristallo sulla fronte e la barba di roccia. Si sforna con python3 tools/rig_bake.py drusore."""

import numpy as np

import rig_heavy
import rig_mole
import rig_mole_geode
from rig_core import Part, cut, ellipse, moved, over, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "talpa_geode_3"
PICTURE = "talpa_geode_3"
BLOCK = 2.0
INK = (4, 12, 20)
INK_MAX = 0.11
SPUR = 5.2
STONE = (152, 133, 110)
STONE_DARK = (74, 48, 34)

BONES = [
    ("body", None, (165, 186), (130, 172)),
    ("hips", "body", (200, 172), (232, 160)),
    ("chest", "body", (138, 162), (104, 152)),
    ("head", "chest", (124, 134), (66, 146)),
    ("drill", "head", (78, 146), (4, 155)),
    ("show_a", "head", (78, 146), (4, 155)),
    ("show_b", "head", (78, 146), (4, 155)),
    ("show_c", "head", (78, 146), (4, 155)),
    ("ruff", "head", (102, 162), (103, 184)),
    ("lid_near", "head", (95, 111.5), (95, 146)),
    ("lid_far", "head", (51, 104.5), (51, 131)),
    ("c1", "chest", (100, 70), (99, 10)),
    ("c2", "body", (124, 78), (138, 24)),
    ("c3", "body", (150, 104), (178, 4)),
    ("c4", "body", (190, 80), (202, 38)),
    ("c5", "hips", (198, 102), (224, 58)),
    ("c6", "body", (168, 124), (178, 78)),
    ("fn1", "chest", (143, 162), (148, 198)),
    ("fn2", "fn1", (148, 198), (134, 226)),
    ("fn3", "fn2", (134, 226), (104, 242)),
    ("ff1", "chest", (74, 172), (70, 192)),
    ("ff2", "ff1", (70, 192), (54, 212)),
    ("ff3", "ff2", (54, 212), (18, 226)),
    ("hn1", "hips", (208, 164), (232, 192)),
    ("hn2", "hn1", (232, 192), (228, 212)),
    ("hn3", "hn2", (228, 212), (206, 232)),
    ("hf1", "body", (152, 160), (168, 182)),
    ("hf2", "hf1", (168, 182), (166, 202)),
    ("hf3", "hf2", (166, 202), (142, 216)),
]
ROLES = rig_mole.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(c, 0.10, 520.0, 20.0) for c in rig_mole.CRYSTALS] + [("ruff", 0.35, 170.0, 12.0)]

DRILL = [(0, 156), (0, 150), (30, 138), (46, 128), (62, 122), (78, 125), (85, 142), (85, 156), (80, 166), (30, 166)]
HEAD = [(34, 134), (34, 126), (36, 112), (44, 101), (55, 98), (52, 84), (52, 70), (60, 56), (72, 56), (76, 72), (84, 76), (90, 74.5), (96, 70), (99.5, 66.3), (108, 66.3), (110.5, 70), (116, 74), (119, 80), (121, 92), (126, 97), (130, 101.6), (139, 104.2), (153.5, 107.4), (153.5, 118),
        (148, 122), (136, 117), (130, 126), (130, 140), (126, 150), (120, 158), (116.5, 164), (111, 166.5), (110, 172), (109, 186), (99, 186), (93, 175), (87, 177), (78, 181), (66, 181), (57, 170), (60, 165), (83, 164), (86, 148),
        (84, 138), (79, 127), (62, 122), (48, 132)]
CRYSTALS = {
    "c1": [(80, 74), (80, 46), (90, 20), (99, 8), (111, 24), (120, 40), (117, 62), (104, 63), (90, 76)],
    "c2": [(113, 62), (119, 44), (132, 23), (143, 24), (147, 36), (140, 56), (133, 77), (122, 77)],
    "c3": [(133, 79), (142, 42), (150, 30), (172, 1), (185, 3), (194, 40), (190, 60), (184, 77), (166, 82), (156, 97), (152, 104), (144, 103)],
    "c4": [(184, 77), (190, 46), (198, 36), (211, 37), (210, 60), (192, 77)],
    "c5": [(188, 103), (190, 78), (210, 60), (231, 54), (231, 66), (222, 92), (206, 104)],
    "c6": [(154, 119), (156, 98), (172, 78), (187, 80), (187, 104), (174, 127), (164, 125)],
}
FRONT = [(119, 197), (118, 166), (126, 152), (140, 149), (158, 151), (161, 164), (166, 180), (168, 200), (166, 214), (160, 232), (159, 246), (140, 256), (110, 256), (112, 247), (88, 247), (88, 232), (104, 216), (112, 201)]
HIND = [(181, 164), (195, 151), (212, 151), (224, 166), (244, 176), (256, 194), (256, 236), (232, 244), (214, 242), (195, 236), (195, 212), (206, 206), (192, 201), (182, 186)]
FRONT_FAR = [(0, 236), (0, 214), (28, 196), (42, 180), (50, 177), (60, 172), (70, 180), (82, 188), (92, 196), (82, 210), (76, 226), (66, 238)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -66, -16, (0.62, 0.62, 0.66))
    hf.take(src, [(156, 226), (160, 214), (168, 203), (168, 188), (186, 188), (186, 226)])
    parts.append(hf)

    belly = new("belly", ["chest", "body", "hips"])
    belly.reach(smooth_shape([(46, 158), (46, 172), (58, 182), (86, 192), (120, 196), (152, 192), (184, 188), (210, 176), (210, 140), (120, 120), (60, 128)]), shade=0.9,
                like=lambda c: (c[..., 0] - c[..., 2] > 0.1) & (c[..., 0] < 0.65))
    belly.take(src, [(44, 162), (60, 164), (62, 174), (54, 184), (42, 184)])
    belly.take(src, [(66, 176), (92, 172), (112, 184), (118, 158), (124, 158), (122, 200), (92, 200), (76, 190)])
    belly.take(src, [(158, 156), (184, 156), (184, 188), (164, 188)])
    parts.append(belly)

    ff = new("front_far", ["ff1", "ff2", "ff3"])
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    # Dietro la testa: una copia in ombra delle sue rocce, a mezza strada fra testa e petto.
    mane = new("mane", ["head", "chest"])
    plain = cut(src, HEAD)      # senza occhi e senza il cristallo: se no si vedrebbero doppi
    for hole in (ellipse(95, 131, 16, 18), ellipse(51, 118, 14, 16), [(54, 84), (84, 100), (84, 112), (58, 110)], [(104, 92), (118, 92), (118, 110), (104, 110)]):
        plain[..., :3][poly_mask(hole) > 0.5] = np.array(STONE) / 255.0
    plain[..., 3] *= poly_mask([(44, 48), (78, 48), (78, 78), (72, 92), (44, 92)]) <= 0.5
    mane.under = moved(plain, 12, 8, (0.70, 0.68, 0.68))
    parts.append(mane)

    body = new("body", ["body", *CRYSTALS])      # piu' di uno: se no weigh non viene chiamata
    body.reach(smooth_shape([(84, 62), (84, 82), (96, 94), (108, 110), (114, 128), (126, 148), (154, 158), (190, 164), (226, 160), (230, 120), (184, 92), (124, 66)]),
               like=lambda c: (abs(c[..., 0] - c[..., 2]) < 0.24) & (c[..., 1] < c[..., 0] + 0.02) & (c[..., 0] > 0.34))
    stones = cut(src, [(150, 124), (164, 122), (176, 126), (188, 112), (206, 116), (214, 104), (226, 112), (232, 140), (230, 160), (208, 150), (178, 154), (160, 150), (150, 138)])
    body.under = over(moved(stones, -36, -2, (0.74, 0.74, 0.76)), over(moved(stones, -64, -32, (0.86, 0.86, 0.88)), moved(stones, -72, -54, (0.8, 0.8, 0.82))))
    body.take(src, [(84, 66), (76, 74), (78, 40), (92, 6), (112, 18), (124, 34), (134, 20), (148, 24), (170, 0), (188, 0), (196, 34), (214, 34), (214, 54), (234, 52),
                    (228, 96), (238, 150), (230, 170), (212, 152), (186, 162), (160, 162), (150, 150), (126, 152), (118, 100), (84, 90)], [HEAD, DRILL])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"])
    hn.reach(smooth_shape([(184, 178), (186, 160), (198, 146), (212, 146), (226, 158), (230, 180), (208, 194)]))
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"])
    fn.reach(smooth_shape([(116, 184), (113, 166), (122, 148), (136, 139), (150, 144), (158, 160), (146, 172)]))
    fn.take(src, FRONT)
    parts.append(fn)

    drill = new("drill", ["drill"])
    drill.reach([(70, 124), (88, 128), (92, 146), (88, 162), (70, 165)])
    drill.take(src, DRILL)
    parts.append(drill)
    parts += rig_mole.spinning(src, DRILL, [4, 28, 48, 70], 62, [(68, 126), (86, 130), (90, 146), (86, 162), (68, 165)], BLOCK, INK)
    head = new("head", ["head", "ruff"])
    head.take(src, HEAD)
    parts.append(head)

    # La palpebra scende dall'alto con l'orlo quasi dritto, piu' basso dalla parte della trivella: lo sguardo si stringe e resta
    # duro. Chiusa e' una riga corta e dritta (tonda sembrava un sorriso). Niente giro nero: sembrava un paio di occhiali.
    for name, eye, edge in (("lid_near", [(77, 128), (79, 119), (86, 113), (93, 111.5), (101, 113), (107, 119), (110, 128), (109, 145), (103, 148), (84, 153)], [(85, 149), (107, 140)]),
                            ("lid_far", [(40, 116), (43, 108), (49, 104.5), (55, 104.5), (61, 109), (63, 117), (62, 131), (58, 133), (41, 131.5)], [(43, 129), (59.5, 130.5)])):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(eye, STONE)
        lid.stroke(edge, 3.6, (44, 22, 16))
        lid.outlined = False
        parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "body":
        w.put("body", 1.0)      # il guscio e' rigido: si muovono solo i cristalli
        for name, shape in CRYSTALS.items():
            near = rig_mole.inside(shape, w.p)
            w.w *= (1 - near)[:, None]
            w.add(name, near)
    elif part.name == "belly":
        rig_heavy.trunk(w, (170, 204), (138, 102))
    elif part.name == "mane":
        w.put("head", np.full(len(w.x), 0.5)).put("chest", np.full(len(w.x), 0.5))
    elif part.name == "head":
        beard = step(164, 178, w.y) * 0.8
        w.put("ruff", beard).put("head", 1 - beard)
    else:
        w.leg(part.bones, -4.0, 4.0)


def clips():
    return rig_mole_geode.clips(Four(BONES, down=36.0, splay=(42.0, 18.0, -14.0, -10.0)))
