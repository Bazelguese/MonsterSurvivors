"""Ricetta dell'elefante d'argilla, stadio 3: il saggio seduto a gambe incrociate su un'onda. Non ha zampe che camminano: lo porta
l'acqua. Ogni ricciolo dell'onda e' un pezzo col suo osso (p1...p8), la figura intera sta su un osso solo (seat), e le zanne d'acqua
si allungano. Si sforna con python3 tools/rig_bake.py elefante_3."""

import numpy as np

import rig_clay_sage
import rig_cut
import rig_dots
import rig_elephant
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "elefante_3"
PICTURE = "elefante_3"
BLOCK = 1.0
INK = (17, 9, 1)
INK_MAX = 0.15
SKIN, DARK, DEEP, WATER = (130, 74, 45), (88, 42, 20), (3, 58, 92), (6, 84, 128)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (128, 238), (128, 200)),
    ("p1", "body", (32, 196), (28, 160)), ("p2", "body", (24, 212), (10, 184)), ("p3", "body", (48, 246), (26, 204)), ("p4", "body", (84, 253), (75, 216)),
    ("p5", "body", (143, 254), (146, 218)), ("p6", "body", (198, 249), (206, 211)), ("p7", "body", (229, 235), (246, 180)), ("p8", "body", (230, 192), (232, 155)),
    ("seat", "body", (126, 214), (126, 184)),
    ("chest", "seat", (122, 184), (140, 112)),
    ("head", "chest", (126, 116), (106, 62)),
    ("lip", "head", (76, 110), (60, 120)), ("tusk", "head", (108, 108), (80, 104)), ("tusk_far", "head", (70, 106), (50, 92)),
    ("trunk1", "head", (94, 110), (74, 139)), ("trunk2", "trunk1", (74, 139), (48, 133)), ("trunk3", "trunk2", (48, 133), (43, 108)),
    ("lid_near", "head", (118, 83.5), (118, 92)), ("lid_third", "head", (94.5, 64.5), (94.5, 79)),
    ("an1", "chest", (184, 102), (182, 144)), ("an2", "an1", (182, 144), (192, 186)), ("an3", "an2", (192, 186), (192, 208)), ("cuff", "an2", (188, 146), (206, 200)),
    ("af1", "chest", (94, 138), (62, 172)), ("af2", "af1", (62, 172), (46, 195)),
]
LEGS = []
LOOSE = [("cuff", 0.35, 90.0, 9.0), ("trunk3", 0.25, 110.0, 10.0)]

PETALS = {
    "p1": [(14, 172), (17, 160), (24, 154), (36, 154), (42, 160), (41.5, 172), (40, 182), (36, 191), (26, 192), (20, 188), (17, 180)],
    "p2": [(-2, 182), (6, 178), (17, 180), (20, 186), (19.5, 195), (15, 200), (14, 206), (9, 213), (-2, 204)],
    "p3": [(9, 212), (14, 206), (25, 201.5), (35, 206), (43, 216), (50, 227), (56, 233.5), (56, 241), (52, 248), (28, 242), (10, 228), (4, 214)],
    "p4": [(56, 233), (60, 224), (66, 218), (74, 214.5), (84, 215.5), (92, 221.5), (100, 230), (110, 241), (108, 248), (99, 255), (84, 254), (64, 250), (56, 244)],
    "p5": [(110, 241), (118, 234), (128, 226), (138, 219), (148, 217), (160, 220.5), (168, 228), (175, 237), (171, 245), (161, 252), (149, 257), (137, 257), (125, 252.5), (114, 246)],
    "p6": [(175, 238), (184, 227), (194, 214), (206, 209), (216, 212), (222.5, 219), (223, 233), (212, 242), (196, 250), (184, 250), (177, 245)],
    "p7": [(223, 231), (225, 215), (230, 203), (238, 193), (241, 188), (237, 180), (243, 174), (254, 180), (256, 194), (250, 206), (246, 216), (239, 227), (231, 236), (223, 236)],
    "p8": [(222.5, 162), (226, 152.5), (234, 151), (243, 159), (244.5, 170), (241, 179), (236, 184), (230, 186), (222, 181), (219, 170)],
}
HEAD = [(64, 101), (61, 90), (71, 79), (82, 70), (87, 60), (96, 53), (114, 52), (132, 56), (144, 63), (154, 73.5), (150, 85), (146, 95), (138, 105), (128, 113), (116, 120), (100, 125), (92, 124), (78, 118), (73, 101)]
TUSK = [(71, 100), (74, 93), (80, 90), (87, 93), (90.5, 100), (90, 105), (96, 107), (101, 104), (105, 101), (110, 101), (115, 106), (114, 114), (106, 121), (94, 123), (82, 121.5), (75, 115), (71, 107)]
TUSK_FAR = [(42, 103), (42, 92), (48, 83), (58, 80), (65, 87), (63, 96), (64, 100), (73, 101), (74, 114), (68, 116.5), (56, 116), (54, 108), (50, 104)]
TRUNK = [(31, 118), (33, 109), (40, 103), (50, 104), (54, 108), (56, 116), (60, 122), (66, 126), (72, 122), (76, 117), (82, 121.5), (92, 123), (94, 128), (90, 137), (82, 145), (72, 150), (56, 150), (46, 143), (39, 131), (32, 126)]
TORSO = [(116, 120), (128, 113), (138, 105), (150, 85), (154, 73.5), (166, 75), (184, 79), (172, 87), (163, 96), (160, 108), (160, 130), (164, 145), (170, 160), (172, 175), (174, 188), (173, 202), (166, 191), (155, 183), (140, 181.5), (120, 186), (105, 191), (92, 190), (88, 180), (78, 170), (77, 162), (80, 156), (76, 150), (82, 145), (90, 137), (94, 128), (100, 125)]
ARM = [(160, 108), (162, 97), (170, 88), (180, 81), (192, 82), (202, 91), (207, 104), (207, 119), (203, 128), (196, 129), (190, 133), (188, 143), (182, 146), (176, 142), (168, 145), (163, 143), (160, 130)]
HAND = [(174, 184), (180, 182), (190, 182), (200, 190), (211, 200), (212, 207), (200, 212), (185, 211), (178, 204), (173, 196)]
SLEEVE = [(162, 144), (168, 145), (176, 142), (182, 146), (188, 143), (190, 133), (196, 129), (203, 128), (207, 118), (213, 130), (218, 150), (222, 175), (225, 198), (222, 206), (212, 204), (200, 191), (190, 183), (176, 183), (172, 175), (171, 160)]
ARM_FAR = [(48, 146), (76, 150), (80, 156), (77, 162), (78, 170), (68, 169), (58, 172), (54, 180), (52, 190), (53, 198), (44, 198), (39, 188), (39, 175), (42, 162)]
LAP = [(54, 180), (58, 172), (68, 169), (78, 170), (88, 180), (92, 190), (105, 191), (120, 186), (140, 181.5), (155, 183), (166, 191), (172, 204), (169, 215), (158, 219), (140, 218.5), (118, 217), (104, 218), (98, 221), (90, 215), (82, 212), (66, 208), (55, 201), (52, 190)]
SKULL = [(98, 57), (86, 68), (70, 82), (64, 96), (74, 112), (96, 122), (116, 118), (138, 103), (150, 84), (150, 74), (138, 64), (120, 57)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=3.0)
    # L'acqua sotto di lui continua tutta: si vede quando l'onda lo solleva.
    pool = new("pool", ["body"]).fill(smooth_shape([(20, 212), (34, 196), (60, 186), (100, 180), (150, 180), (200, 186), (226, 196), (238, 212), (228, 230), (200, 245), (150, 251), (100, 250), (54, 243), (24, 228)]), DEEP)
    pool.fill(ellipse(128, 208, 74, 13), WATER)
    rim = rig_elephant.rim("torso_rim", ["seat", "chest"], smooth_shape([(84, 128), (110, 104), (148, 76), (178, 78), (204, 98), (208, 130), (204, 160), (190, 192), (150, 200), (96, 194), (76, 168)]))
    head_rim = rig_elephant.rim("head_rim", ["head", "chest"], smooth_shape(SKULL))
    waves = {name: new(name, [name]) for name in PETALS}
    for name, base in (("p1", [(18, 184), (40, 180), (44, 196), (34, 204), (22, 202)]), ("p2", [(8, 204), (18, 196), (28, 202), (30, 214), (18, 216)]), ("p7", [(224, 222), (238, 206), (246, 214), (238, 232), (226, 238)]), ("p8", [(208, 173), (212, 161), (221, 154), (231, 152.5), (241, 160), (243, 171), (238, 183), (228, 186), (219, 180)]), ("p8", [(220, 178), (242, 176), (240, 194), (230, 202), (220, 196)])):
        waves[name].fill(smooth_shape(base), DEEP)
    # La manica lontana arriva fino alla spalla, sotto lo scialle: quando il braccio si alza resta attaccata.
    af = new("arm_far", ["af1", "af2"]).fill(smooth_shape([(45, 152), (50, 142), (62, 133), (80, 124), (100, 118), (114, 126), (116, 142), (106, 156), (92, 166), (76, 175), (62, 173), (52, 164)]), DEEP)
    af.fill(smooth_shape([(56, 146), (72, 136), (92, 127), (104, 128), (98, 138), (78, 148), (62, 158)]), WATER)
    for fold in ([(100, 130), (78, 140), (58, 154)], [(106, 144), (84, 154), (66, 166)]):
        af.stroke(fold, 3.0, (34, 125, 181))
    af.fill(smooth_shape([(42, 178), (52, 172), (62, 176), (60, 192), (52, 199), (44, 196)]), DARK)
    torso = new("torso", ["seat", "chest"]).fill(smooth_shape([(98, 128), (110, 104), (134, 88), (156, 80), (182, 82), (200, 100), (204, 126), (198, 150), (180, 160), (150, 140), (120, 130)]), DARK)
    torso.fill(smooth_shape([(84, 176), (120, 172), (160, 150), (186, 142), (204, 140), (206, 170), (198, 194), (172, 204), (130, 200), (94, 196)]), WATER)
    # Lo scialle continua sotto la guancia: si vede quando china la testa.
    torso.fill(smooth_shape([(148, 70), (158, 76), (150, 98), (134, 116), (106, 131), (94, 126), (112, 110), (130, 92)]), WATER)
    # La veste sotto la manica: un orlo di schiuma e qualche piega, per quando alza il braccio.
    torso.stroke([(158, 156), (166, 149), (174, 152), (182, 143), (190, 146), (198, 138), (206, 140)], 7.0, INK)
    torso.stroke([(158, 158), (166, 151.5), (174, 154.5), (182, 146), (190, 149), (198, 141), (206, 143)], 4.5, (190, 205, 240))
    for fold in ([(172, 162), (174, 178), (170, 196)], [(184, 156), (188, 174), (184, 194)], [(197, 150), (201, 168), (198, 186)]):
        torso.stroke(fold, 3.0, (34, 125, 181))
    lap = new("lap", ["seat"]).fill(smooth_shape([(60, 190), (76, 176), (110, 176), (150, 174), (170, 190), (168, 208), (130, 212), (80, 204)]), DARK)
    arm = new("arm_near", ["chest", "an1", "an2", "an3"]).fill(smooth_shape([(164, 128), (182, 122), (202, 126), (206, 150), (208, 176), (208, 194), (192, 200), (178, 192), (172, 168), (164, 146)]), DARK)
    arm.fill(smooth_shape([(170, 134), (184, 130), (192, 150), (198, 180), (198, 196), (184, 196), (178, 170)]), SKIN)
    sleeve = new("sleeve", ["an1", "an2", "cuff"])
    head = new("head", ["head", "chest", "lip"]).fill(smooth_shape([(76, 92), (92, 92), (112, 98), (118, 110), (108, 119), (90, 120), (78, 114)]), DARK)
    head.fill(smooth_shape([(66, 96), (80, 98), (94, 116), (86, 126), (71, 128), (61, 124), (57, 115)]), DARK)      # il labbro di sotto, dentro il giro della proboscide
    tusk = new("tusk", ["tusk"])
    tusk_far = new("tusk_far", ["tusk_far"]).fill(smooth_shape([(60, 101), (74, 100), (84, 104), (84, 113), (70, 114), (60, 112)]), WATER)
    trunk = new("trunk", ["head", "trunk1", "trunk2", "trunk3"]).fill(smooth_shape([(74, 124), (78, 110), (88, 102), (102, 102), (108, 112), (102, 126), (92, 138), (80, 136)]), DARK)
    share = [(waves[name], PETALS[name]) for name in ("p3", "p4", "p5", "p6", "p7", "p1", "p2", "p8")]
    rig_cut.share(src, share + [(tusk, TUSK), (tusk_far, TUSK_FAR), (trunk, TRUNK), (head, HEAD), (sleeve, SLEEVE), (arm, ARM), (lap, LAP), (torso, TORSO), (af, ARM_FAR), (pool, None)], INK_MAX, 7.0, even=0.6)
    rig_elephant.give(src, pool, arm, HAND)
    rig_elephant.give(src, pool, head, [(54, 104), (76, 104), (76, 130), (54, 130)])
    rig_elephant.give(src, trunk, head, [(54.5, 114), (73, 113), (72.5, 120), (68, 125.5), (60, 125.5), (55, 122)])      # il muso che si vede dentro il giro della proboscide
    rig_elephant.give(src, waves["p8"], sleeve, [(217, 150), (221.5, 150), (221.5, 173), (224, 180), (224, 188), (217, 188)], 0.2)
    lids = []
    for name, cx, cy, rx, ry in (("lid_near", 118.0, 88.0, 9.5, 4.8), ("lid_third", 94.5, 71.5, 8.8, 8.8)):
        lid = Part(name, [name], BLOCK, INK).fill(ellipse(cx, cy, rx, ry), SKIN)
        lid.stroke([(cx - rx * 0.8, cy + 1.6), (cx, cy + 2.2), (cx + rx * 0.8, cy + 1.6)], 2.2, (40, 14, 4))
        lids.append(lid)
    parts = [waves["p8"], waves["p1"], waves["p2"], pool, rim, af, torso, lap, head_rim, tusk_far, head] + lids + [trunk, tusk, arm, sleeve] + [waves[p] for p in ("p7", "p3", "p6", "p4", "p5")]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        nose = step(108, 122, y + 0.4 * (94 - x))      # la radice resta sotto la zanna
        w.chain(part.bones[1:], 5.0, nose)
        w.add("head", 1 - nose)
    elif part.name in ("head", "head_rim"):
        neck = 0.9 * step(130, 153, x) * step(112, 88, y)      # la nuca resta attaccata alle spalle
        w.put("chest", neck).put("head", 1 - neck)
        if part.name == "head":      # il labbro di sotto: sta dentro il giro della proboscide, e quando lei si srotola rientra
            lip = step(79, 73, x) * step(104, 111, y)
            w.w *= (1 - lip)[:, None]
            w.add("lip", lip)
    elif part.name in ("torso", "torso_rim"):
        up = step(192, 158, y)
        w.put("chest", up).put("seat", 1 - up)
    elif part.name == "arm_near":
        w.chain(part.bones[1:], 7.0, 1.0)
    elif part.name == "sleeve":
        low = step(140, 178, y)
        top = step(146, 132, y)
        w.put("cuff", low).put("an1", (1 - low) * top).put("an2", (1 - low) * (1 - top))
    elif part.name == "arm_far":
        w.chain(part.bones, 7.0, 1.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_clay_sage.clips(Four(BONES, hip=(128, 238), shoulder=(128, 238), middle=(128, 238)), BONES, PICTURE)
