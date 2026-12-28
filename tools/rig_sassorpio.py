"""Ricetta di Sassorpio (scorpione, stadio 1): un sasso con gli occhi, due chele tozze posate a terra e la coda a pezzi di
pietra, che scatta sopra la testa. Si sforna con python3 tools/rig_bake.py sassorpio."""

import numpy as np

import rig_bug
import rig_scorpion
import rig_scorpion_rock
from rig_core import Part, curve, dust, smooth_shape
from rig_four import Four

NAME = "scorpione_1"
PICTURE = "scorpione_1"
BLOCK = 1.0
INK = (24, 10, 8)
INK_MAX = 0.14
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
ROCK, ROCK_DARK, SHELL = (190, 130, 100), (116, 78, 60), (140, 92, 74)
ROLES = rig_bug.ROLES
LEGS = []

BONES = [
    ("body", None, (128, 226), (128, 110)),
    ("lid_far", "body", (47, 152), (47, 189)), ("lid_near", "body", (100, 156), (100, 200)),
    ("t1", "body", (200, 154), (222, 122)), ("t2", "t1", (224, 128), (236, 92)), ("t3", "t2", (234, 94), (230, 62)), ("t4", "t3", (226, 66), (202, 50)), ("t5", "t4", (198, 54), (150, 54)),
    ("fn3", None, (150, 220), (112, 236)), ("ff3", None, (40, 200), (14, 216)), ("mn3", None, (196, 212), (206, 236)), ("hn3", None, (212, 196), (228, 218)),
]
LOOSE = [("t2", 0.06, 160.0, 12.0), ("t3", 0.08, 150.0, 12.0), ("t4", 0.1, 140.0, 11.0), ("t5", 0.12, 130.0, 10.0)]

# I pezzi veri, seguiti lungo il bordo di fuori della loro riga nera: il contorno resta tutto a chi e' davanti.
T5 = [(130, 44), (141, 32), (150, 24), (158, 20), (177, 20), (187, 24), (192, 32), (197, 40), (201, 49), (201, 63), (198, 71), (193, 77), (183, 85), (166, 91), (150, 87), (139, 73), (135, 60), (136, 54), (130, 54)]
T4 = [(188, 34), (192, 32), (196, 30), (207, 30), (217, 35), (225, 42), (231.5, 50), (231.5, 58), (228.5, 66), (222, 74.5), (212, 80), (202, 80.5), (190, 78)]
T3 = [(228, 47), (240, 52), (248, 63), (254, 74), (256, 88), (254, 99), (246, 100), (236, 96), (212, 98), (206, 92), (202, 84), (202, 78), (222, 72)]
T2 = [(199, 114), (199.5, 104), (207, 95.5), (214, 91), (223, 89), (236, 90), (249, 97), (256, 98), (255, 114), (250, 128), (243, 142), (241, 146), (233, 148), (226, 140), (216, 116)]
T1 = [(178, 116), (186, 111), (200, 109), (213, 111), (223, 117), (232, 129), (236, 145), (233, 157), (225, 166), (214, 171), (206, 171), (196, 150)]
BODY = [(30, 146), (45, 104), (90, 88), (150, 88), (181, 112), (191, 121), (200, 134), (206, 150), (210.5, 171), (207, 178), (196, 210), (150, 246), (90, 230), (53, 213), (46, 204), (40, 193), (35.5, 185), (32, 173), (31, 162)]
CLAW = [(104, 243), (105.5, 226), (109, 213), (116, 201), (126, 192.5), (140, 187), (156, 185), (169, 188), (178, 196), (183, 208), (184, 222), (179, 235), (169, 246), (153, 254), (134, 256), (115, 252), (114, 244)]
CLAW_FAR = [(0, 214), (2, 196), (9, 182), (19, 171), (34, 161), (56, 166), (56, 211), (46, 219), (39, 228), (32, 232), (25, 229), (22, 228), (16, 232), (7, 226)]
MID = [(172, 196), (178, 188), (185, 183), (197, 184), (207, 191), (215, 204), (220, 218), (220, 233), (215, 240), (207, 242), (195, 235), (180, 222)]
HIND = [(191, 182), (200, 173.5), (212, 171), (223, 173), (230, 183), (238, 193), (240, 214), (235, 221), (227, 223), (217, 219), (204, 200)]


def build_parts(src):
    dust(src)

    def stone(name, bone, real, hidden=None, color=ROCK_DARK):
        """Un sasso: quello che si vede, e sotto il resto della sua forma tonda, col suo contorno."""
        part = Part(name, [bone], BLOCK, INK)
        part.keeps, part.grow = True, 0.0
        if hidden:
            part.fill(smooth_shape(hidden), color, 4.4)
        return part.take(src, real)
    t1 = stone("t1", "t1", T1, [(182, 118), (197, 112.5), (214, 114), (229, 128), (232, 146), (222, 164), (206, 168), (188, 164), (178, 150), (176, 132)])
    t2 = stone("t2", "t2", T2, [(202, 112), (206, 100), (222, 92), (240, 95), (252, 104), (250, 124), (240, 142), (228, 146), (212, 138), (203, 126)])
    t3 = stone("t3", "t3", T3, [(204, 80), (208, 64), (222, 51), (238, 55), (250, 74), (252, 92), (246, 106), (232, 111), (216, 107), (207, 96)])
    t4 = stone("t4", "t4", T4, [(190, 36), (206, 33), (220, 41), (228, 54), (222, 70), (208, 77.5), (192, 76), (182, 66), (180, 48)])
    t5 = stone("t5", "t5", T5)
    far = stone("claw_far", "ff3", CLAW_FAR, [(8, 192), (22, 173), (38, 165), (50, 172), (55, 190), (52, 206), (40, 214), (20, 212)])
    hind = stone("hind", "hn3", HIND, [(194, 184), (204, 176), (218, 175), (228, 190), (228, 212), (216, 214), (203, 205)], SHELL)
    mid = stone("mid", "mn3", MID, [(175, 196), (186, 187), (200, 188), (212, 206), (210, 226), (194, 230), (180, 220), (173, 208)], SHELL)
    claw = stone("claw", "fn3", CLAW)
    back, tip = [far, t3, t2, t1], [t4, t5]
    body = Part("body", ["body"], BLOCK, INK)
    body.keeps, body.grow = True, 0.0
    body.fill(smooth_shape([(60, 206), (110, 180), (160, 172), (204, 160), (206, 178), (196, 200), (172, 216), (140, 224), (104, 224), (76, 217)]), ROCK_DARK, 4.4)
    body.take_rest(src, BODY, tip + [hind, mid, claw])
    parts = rig_scorpion.slivers(back + [body, hind, mid, claw] + tip, src, INK_MAX)[:-2]
    # Le palpebre: chiuse sono una riga quasi dritta. In alto sono strette, cosi' a mezz'occhio non escono dal muso.
    lids = []
    for name, shape, line in (("lid_far", [(40, 151), (46, 149.5), (52, 156), (55, 170), (52, 186), (45, 191), (39, 186), (35.5, 171), (36, 160)], [(38, 181), (44, 182.5), (51, 181)]),
                              ("lid_near", [(90, 158), (100, 155), (112, 159), (119.5, 170), (120.5, 183), (112, 197), (100, 201), (87, 196), (80, 182), (82, 168)], [(83, 185), (92, 187.5), (105, 188), (117.5, 185)])):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(smooth_shape(shape), ROCK)
        lid.stroke(curve(line), 3.0)
        if name == "lid_far":
            lid.stroke(curve([(40, 151), (36, 160), (35.5, 171), (38.5, 183), (43, 191)]), 4.0)      # il bordo del muso, li' davanti
        lids.append(lid)
    # La punta della coda sta davanti a tutto: quando scatta cade sopra la testa.
    return parts + lids + tip


def weigh(part, w):
    pass


def clips():
    made = rig_scorpion_rock.clips(Four(BONES, down=22.0, hip=(202, 192)))
    # Le palpebre, salendo, si stringono: in cima l'occhio e' stretto, e non devono uscire dal muso.
    for clip in made.values():
        for lid, much in (("lid_far", 0.6), ("lid_near", 0.35)):
            clip["tracks"][f"{lid}.largo"] = -much * (1 - np.clip(np.asarray(clip["tracks"][f"{lid}.lungo"]), 0, 1)) ** 1.5
    return rig_scorpion.leash(made, {"fn": (150, 206), "ff": (44, 190), "mn": (192, 196), "hn": (206, 188)}, 8.0)
