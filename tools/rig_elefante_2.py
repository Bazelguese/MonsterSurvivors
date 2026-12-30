"""Ricetta dell'elefante d'argilla, stadio 2: una montagna in piedi, le braccia lunghe fino a terra, il pancione e la proboscide alzata.
Le braccia sono ossa libere: quando le nocche devono stare a terra la mano la trova rig_elephant.plant.
Si sforna con python3 tools/rig_bake.py elefante_2."""

import numpy as np

import rig_knees
import rig_clay_mountain
import rig_cut
import rig_dots
import rig_elephant
import rig_moves
from rig_core import Part, smooth_shape, step
from rig_four import Four

NAME = "elefante_2"
PICTURE = "elefante_2"
BLOCK = 1.0
INK = (3, 1, 0)
INK_MAX = 0.13
SKIN, DARK, CLOTH = (125, 70, 42), (74, 48, 35), (80, 37, 16)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (126, 212), (126, 156)),
    ("chest", "body", (128, 152), (138, 96)),
    ("belly", "body", (134, 156), (84, 158)),
    ("cloth", "body", (114, 184), (114, 214)),
    ("head", "chest", (124, 80), (108, 26)),
    ("ear_near", "head", (146, 50), (168, 46)), ("ear_near2", "ear_near", (168, 46), (190, 40)),
    ("ear_far", "head", (76, 34), (74, 6)),
    ("trunk1", "head", (76, 72), (70, 100)), ("trunk2", "trunk1", (70, 100), (50, 121)), ("trunk3", "trunk2", (50, 121), (25, 106)), ("trunk4", "trunk3", (25, 106), (20, 84)),
    ("lid_near", "head", (115.5, 51), (115.5, 64)),
    ("an1", "chest", (192, 92), (212, 148)), ("an2", "an1", (212, 148), (215, 196)), ("an3", "an2", (215, 196), (206, 216)), ("show_fist", "an3", (215, 196), (214, 224)),
    ("af1", "chest", (68, 116), (50, 160)), ("af2", "af1", (50, 160), (46, 190)), ("af3", "af2", (46, 190), (38, 206)),
    ("hn1", "body", (160, 182), (167, 212)), ("hn2", "hn1", (167, 212), (162, 236)), ("hn3", "hn2", (162, 236), (148, 250)),
    ("hf1", "body", (94, 180), (92, 206)), ("hf2", "hf1", (92, 206), (82, 226)), ("hf3", "hf2", (82, 226), (68, 237)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("belly", 0.3, 120.0, 8.0), ("ear_near2", 0.35, 90.0, 9.0), ("cloth", 0.4, 90.0, 8.0), ("trunk4", 0.25, 120.0, 10.0)]

EAR_FAR = [(50, 0), (106, 0), (103, 13), (98, 20), (90, 25), (82, 31), (74, 37), (68, 44), (62, 48.5), (52, 47), (48, 30)]
EAR_NEAR = [(140, 32), (146, 25), (150, 10), (185, 10), (202, 40), (195, 58), (189, 69), (179, 79.5), (149, 79.5), (142, 72), (138.5, 62), (138, 45)]
TUSK_NEAR = [(87, 65), (99, 65), (107, 72), (110.5, 80), (109, 88.5), (106, 96), (89, 96), (86.5, 90)]
TUSK_FAR = [(40, 60), (50, 60), (56, 66), (60, 70), (60, 90.5), (40, 90.5)]
TRUNK = [(63.5, 63), (76, 60), (87.5, 65), (87, 95), (84, 104), (80, 118), (78, 127), (66, 134), (60, 141), (36, 141), (14, 120), (4, 108), (4, 76), (34, 76), (38, 90), (38, 104), (44, 113), (54, 113), (56, 95), (59, 80), (60, 71)]
HEAD = [(82, 31), (90, 25), (98, 20), (106, 14), (128, 14), (136, 22), (143, 28), (139, 36), (138, 48), (138.5, 62), (141, 69), (135, 70), (130, 78), (120, 79), (112, 88), (108, 92), (86, 70), (60, 71), (54, 64), (42, 58), (52, 44), (62, 47), (70, 41)]
ARM_NEAR = [(176, 112), (174, 100), (176, 84), (183, 73), (193, 67), (203, 71), (209.5, 82), (210, 107), (224, 106), (234, 110), (242, 130), (252, 146), (252, 170), (246, 190), (242, 214), (224, 224), (198, 222), (194, 206), (185, 203), (185, 180), (188, 158), (184, 140), (177, 126)]
LEG_NEAR = [(134, 206), (142, 197), (152, 191), (176, 191), (184, 200), (194, 214), (194, 232), (200, 234), (200, 246), (184, 256), (146, 256), (136, 240), (132, 222)]
LEG_FAR = [(59, 190), (64, 184), (72, 188), (84, 199), (94, 209), (104, 215), (112, 216), (112, 234), (100, 244), (54, 244), (54, 218), (60, 211)]
ARM_FAR = [(36, 141), (62, 141), (63, 160), (61, 176), (59, 190), (59, 212), (24, 214), (24, 170)]

BODY = [(84, 96), (74, 112), (64, 130), (62, 152), (68, 172), (78, 190), (92, 206), (110, 215), (134, 215), (156, 204), (176, 192), (190, 172), (202, 146), (214, 126), (226, 104), (226, 78), (216, 60), (198, 52), (170, 56), (130, 66)]
SKULL = [(98, 20), (84, 28), (70, 42), (60, 56), (60, 76), (70, 92), (92, 98), (112, 92), (134, 82), (154, 70), (158, 44), (146, 26), (124, 19)]


def fist():
    """Il pugno chiuso del braccio davanti: nel disegno la mano pende e le dita non si vedono. Compare quando il braccio e' alzato."""
    part = Part("show_fist", ["show_fist"], 4.0, INK).reach(outlined=False)
    box = lambda x0, y0, x1, y1, color: part.fill([(x0, y0), (x1 - 0.3, y0), (x1 - 0.3, y1 - 0.3), (x0, y1 - 0.3)], color)
    light, half, low, crease = (166, 98, 60), (142, 80, 48), (104, 68, 50), (34, 20, 14)
    box(188, 188, 244, 220, INK)
    box(192, 200, 240, 216, crease)
    box(192, 180, 216, 200, SKIN)
    box(216, 180, 240, 200, DARK)
    for x, wide, color in ((192, 12, light), (208, 12, half), (224, 16, low)):      # le dita chiuse, una nocca tonda per una
        box(x, 216, x + wide, 224, INK)
        box(x, 204, x + wide, 220, color)
        box(x, 204, x + 4, 208, SKIN if x < 220 else DARK)
    box(192, 192, 216, 208, crease)        # il pollice le tiene ferme
    box(192, 196, 212, 204, light)
    return part


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.5)
    body_rim = rig_elephant.rim("torso_rim", ["body", "chest", "belly", "cloth"], smooth_shape(BODY))
    head_rim = rig_elephant.rim("head_rim", ["head"], smooth_shape(SKULL))
    arm_rim = rig_elephant.rim("arm_rim", ["chest", "an1", "an2", "an3"], rig_elephant.wider(ARM_NEAR, 3.0))
    af = new("arm_far", ["chest", "af1", "af2", "af3"]).fill(smooth_shape([(44, 104), (54, 92), (72, 90), (86, 100), (88, 120), (80, 140), (70, 158), (64, 176), (58, 178), (42, 146), (40, 124)]), DARK)
    hf = new("leg_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(62, 204), (66, 186), (80, 174), (98, 174), (112, 186), (114, 204), (108, 220), (92, 216), (76, 200)]), DARK)
    hn = new("leg_near", ["hn1", "hn2", "hn3"]).fill(smooth_shape([(134, 218), (134, 196), (142, 180), (160, 174), (178, 180), (187, 196), (190, 212), (176, 206), (150, 206)]), DARK)
    torso = new("torso", ["body", "chest", "belly", "cloth"])
    # Sotto la testa, l'orecchio e il braccio il corpo continua: collo, spalla e fianco.
    torso.fill(smooth_shape([(76, 116), (82, 98), (98, 84), (118, 70), (146, 60), (178, 56), (204, 60), (220, 78), (222, 100), (212, 124), (198, 150), (186, 170), (172, 178), (160, 150), (120, 110)]), DARK)
    torso.fill(smooth_shape([(84, 116), (92, 98), (112, 86), (132, 72), (160, 66), (180, 70), (190, 88), (186, 110), (172, 120), (120, 118)]), SKIN)
    torso.fill(smooth_shape([(62, 150), (64, 132), (78, 122), (100, 120), (100, 170), (76, 168), (66, 162)]), SKIN)
    arm = new("arm_near", ["chest", "an1", "an2", "an3"])
    far = new("ear_far", ["ear_far"]).fill(smooth_shape([(60, 44), (66, 30), (82, 20), (96, 22), (98, 36), (88, 48), (72, 52)]), DARK)
    tusk_far = new("tusk_far", ["head"]).fill([(46, 76), (58, 74), (68, 76), (68, 88), (56, 88), (46, 84)], (164, 90, 54))
    head = new("head", ["head"]).fill(smooth_shape([(126, 32), (142, 30), (154, 42), (154, 60), (144, 72), (128, 74)]), DARK)
    head.fill(smooth_shape([(62, 60), (74, 56), (92, 58), (106, 70), (112, 82), (102, 92), (84, 92), (70, 84), (62, 74)]), SKIN)
    trunk = new("trunk", ["head", "trunk1", "trunk2", "trunk3", "trunk4"])
    tusk = new("tusk_near", ["head"])
    near = new("ear_near", ["head", "ear_near", "ear_near2"])
    rig_cut.share(src, [(near, EAR_NEAR), (tusk, TUSK_NEAR), (trunk, TRUNK), (head, HEAD), (arm, ARM_NEAR), (tusk_far, TUSK_FAR), (far, EAR_FAR), (torso, None), (af, ARM_FAR), (hn, LEG_NEAR), (hf, LEG_FAR)], INK_MAX, 9.0, lines={"arm_near": 4.0}, even=0.6)
    rig_elephant.give(src, torso, af, [(38, 90), (57, 90), (57, 113), (38, 113)])
    rig_elephant.give(src, torso, arm, [(208, 95), (219, 95), (219, 87), (234, 87), (234, 112), (208, 112)])
    rig_elephant.give(src, trunk, af, [(40.5, 86), (53, 86), (53, 108.5), (40.5, 108.5)])
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill([(104, 51), (128, 51), (128, 63.5), (104, 63.5)], SKIN)
    lid.stroke([(106, 60.2), (126, 60.2)], 3.0, (20, 8, 4))
    parts = [body_rim, hf, hn, af, arm_rim, far, torso, head_rim, tusk_far, head, lid, trunk, tusk, arm, fist(), near]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        nose = step(64, 82, y)      # la radice resta attaccata alla faccia
        w.chain(part.bones[1:], 5.0, nose)
        w.add("head", 1 - nose)
    elif part.name == "ear_near":
        free = step(143, 158, x)
        w.chain(part.bones[1:], 5.0, free)
        w.add("head", 1 - free)
    elif part.name in ("torso", "torso_rim"):
        up = step(150, 112, y)
        gut = np.clip(1 - np.hypot((x - 96) / 60, (y - 156) / 34), 0, 1) ** 0.7 * (1 - up)
        hem = step(184, 208, y) * (1 - up)
        w.put("chest", up).put("belly", gut).put("cloth", hem * (1 - gut)).put("body", (1 - up) - gut - hem * (1 - gut))
    elif part.name in ("arm_near", "arm_rim"):
        w.chain(part.bones[1:], 9.0, 1.0)
    elif part.name == "arm_far":
        w.chain(part.bones[1:], 8.0, 1.0)
    elif part.name in ("leg_near", "leg_far"):
        w.leg(part.bones, -7.0, 0.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_knees.lifted(rig_clay_mountain.clips(Four(BONES, hip=(126, 200), shoulder=(140, 100), middle=(134, 150)), BONES, PICTURE), BONES, LEGS, ("stanco",), 14.0)
