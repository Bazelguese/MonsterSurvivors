"""Ricetta dell'elefante d'argilla, stadio 1: in piedi su due gambette, la testa e le orecchie piu' grandi di lui, e la proboscide
corta attaccata alla faccia senza una riga in mezzo (e' lo stesso pezzo della testa, con le sue ossa).
Si sforna con python3 tools/rig_bake.py elefante_1."""

import numpy as np

import rig_clay_baby
import rig_cut
import rig_dots
import rig_elephant
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four
from rig_float import lay_down

NAME = "elefante_1"
PICTURE = "elefante_1"
BLOCK = 1.0
INK = (3, 1, 0)
INK_MAX = 0.285
SPUR = 9.0
SKIN, DARK = (188, 89, 27), (97, 45, 24)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (138, 230), (138, 176)),
    ("chest", "body", (138, 174), (134, 130)),
    ("head", "chest", (130, 122), (112, 44)),
    ("ear_near", "head", (140, 74), (186, 62)), ("ear_near2", "ear_near", (186, 62), (226, 44)),
    ("ear_far", "head", (80, 62), (56, 40)), ("ear_far2", "ear_far", (56, 40), (44, 12)),
    ("trunk1", "head", (98, 104), (76, 118)), ("trunk2", "trunk1", (76, 118), (54, 111)), ("trunk3", "trunk2", (54, 111), (40, 94)),
    ("lid_far", "head", (72.5, 71), (72.5, 94)), ("lid_near", "head", (118, 76), (118, 102)),
    ("an1", "chest", (157, 141), (163, 166)), ("an2", "an1", (163, 166), (167, 190)),
    ("af1", "chest", (97, 148), (81, 162)), ("af2", "af1", (81, 162), (71, 180)),
    ("tail1", "body", (187, 201), (212, 191)),
    ("hn1", "body", (168, 204), (170, 223)), ("hn2", "hn1", (170, 223), (168, 242)), ("hn3", "hn2", (168, 242), (158, 250)),
    ("hf1", "body", (102, 204), (99, 219)), ("hf2", "hf1", (99, 219), (97, 232)), ("hf3", "hf2", (97, 232), (86, 238)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near2", 0.4, 110.0, 9.0), ("ear_far2", 0.4, 110.0, 9.0), ("tail1", 0.35, 130.0, 17.0), ("trunk3", 0.25, 140.0, 11.0)]

EAR_NEAR = [(136.5, 51), (143, 40), (150, 29), (176, 10), (219, 10), (234, 40), (232, 80), (216, 114), (190, 134), (164, 130), (152, 118.5), (142.5, 106), (138, 90), (135.5, 70), (136, 60)]
HEAD = [(98, 24), (140, 26), (143, 39), (136.5, 51), (136, 60), (135.5, 70), (138, 90), (142, 106), (137, 113), (130, 118), (113, 117), (111, 108), (104, 122), (92, 134), (70, 140), (50, 130), (34, 112), (26, 96), (34, 87), (50, 88), (54, 95), (64, 98.5), (62, 84), (66, 62), (76, 46), (90, 34)]
ARM_NEAR = [(150, 137), (158, 136.5), (164, 140), (173, 154), (181, 172), (184, 182), (180, 191), (168, 195), (155, 192), (151.5, 184), (150, 160), (149, 145)]
LEG_NEAR = [(151, 210), (156, 204), (164, 202.5), (176, 203), (183, 208), (187, 214), (187, 254), (148, 254), (150, 232), (150.5, 216)]
ARM_FAR = [(50, 126), (101, 134), (94, 148), (88.5, 162), (85.5, 178), (84.5, 196), (50, 196)]
LEG_FAR = [(74, 200), (87, 205), (92, 213.5), (100, 221.5), (110, 228.5), (118, 231), (118, 246), (74, 246)]
TAIL = [(194, 199), (196, 190), (222, 182), (222, 205), (200, 214), (193, 209)]
EAR_FAR = [(18, 0), (95, 6), (99, 30), (89, 35), (76, 46), (66, 61), (62, 78), (62, 90), (64, 98), (54, 95.5), (50, 88), (38, 88), (18, 86)]


TRUNK = [(26, 84), (40, 87), (50, 88), (54, 95), (64, 99.5), (74, 101.5), (82, 99), (92, 98), (103, 103), (111, 108), (104, 122), (92, 136), (70, 142), (50, 132), (30, 112)]
BODY = [(100, 128), (92, 146), (83, 164), (78, 182), (78, 200), (84, 214), (96, 226), (112, 235), (130, 238), (152, 238), (170, 234), (187, 224), (198, 207), (201, 188), (197, 170), (188, 152), (174, 134), (156, 118), (120, 112)]
SKULL = [(100, 26), (84, 34), (70, 45), (60, 60), (56, 78), (57, 94), (66, 106), (84, 116), (112, 122), (140, 118), (164, 96), (168, 66), (158, 44), (140, 28), (120, 25)]


def build_parts(src):
    rig_elephant.unblue(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=5.0)
    # Le sagome nere dietro: il bordo grosso di corpo, testa, gamba e braccio, per quando gli altri pezzi si scostano.
    body_rim = rig_elephant.rim("torso_rim", ["body", "chest"], smooth_shape(BODY))
    head_rim = rig_elephant.rim("head_rim", ["head"], smooth_shape(SKULL))
    leg_rim = rig_elephant.rim("leg_rim", ["body", "hn1", "hn2", "hn3"], rig_elephant.wider(LEG_NEAR[1:-2], 5.0))
    arm_rim = rig_elephant.rim("arm_rim", ["chest", "an1", "an2"], rig_elephant.wider(ARM_NEAR, 4.0))
    tail = new("tail", ["tail1"]).reach(smooth_shape([(180, 200), (186, 193), (197, 195), (197, 206), (186, 208)]))
    af = new("arm_far", ["af1", "af2"]).reach(smooth_shape([(84, 160), (90, 144), (101, 136), (112, 142), (110, 156), (98, 168), (88, 172)]))
    hf = new("leg_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(84, 210), (88, 198), (102, 191), (117, 198), (120, 214), (116, 230), (100, 232), (88, 224)]), DARK)
    far = new("ear_far", ["ear_far", "ear_far2"]).reach(smooth_shape([(62, 40), (84, 30), (100, 40), (103, 62), (94, 84), (84, 98), (66, 107), (48, 105), (34, 95), (28, 82), (40, 76), (56, 70)]), line=6.5)
    torso = new("torso", ["body", "chest"]).reach(line=6.5)
    # Il collo sotto il testone, e la pancia tonda sotto la gamba e il braccio.
    torso.fill(smooth_shape([(104, 136), (104, 114), (116, 100), (136, 98), (152, 106), (162, 122), (164, 136), (140, 146), (112, 144)]), DARK)
    torso.fill([(146, 130), (162, 130), (176, 150), (190, 176), (195, 196), (190, 212), (180, 224), (166, 232), (150, 237.5), (140, 238), (142, 180), (148, 160)], DARK)
    leg = new("leg_near", ["body", "hn1", "hn2", "hn3"])
    arm = new("arm_near", ["chest", "an1", "an2"])
    # La faccia intera: dietro l'orecchio vicino e sotto la radice della proboscide.
    head = new("head", ["head"]).fill(smooth_shape([(126, 36), (142, 36), (156, 50), (161, 72), (156, 96), (144, 112), (128, 112)]), SKIN)
    head.fill(smooth_shape([(64, 88), (76, 90), (92, 86), (112, 98), (120, 114), (104, 116), (84, 111), (69, 102)]), SKIN)
    trunk = new("trunk", ["head", "trunk1", "trunk2", "trunk3"])
    near = new("ear_near", ["head", "ear_near", "ear_near2"])
    rig_cut.share(src, [(near, EAR_NEAR), (trunk, TRUNK), (head, HEAD), (arm, ARM_NEAR), (leg, LEG_NEAR), (torso, None), (af, ARM_FAR), (hf, LEG_FAR), (far, EAR_FAR), (tail, TAIL)], INK_MAX, 9.0, lines={"arm_near": 3.2}, even=0.6)
    rig_elephant.give(src, arm, torso, [(166, 128), (190, 128), (190, 152), (170, 146)])
    lids = []
    for name, cx, cy, rx, ry in (("lid_far", 73.2, 84.0, 7.9, 12.8), ("lid_near", 118.0, 90.5, 9.8, 14.8)):
        lid = Part(name, [name], BLOCK, INK).fill(ellipse(cx, cy, rx, ry), SKIN)
        lid.stroke([(cx - rx * 0.8, cy + 3.4), (cx, cy + 3.0), (cx + rx * 0.8, cy + 3.4)], 2.4, (48, 14, 4))
        if name == "lid_far":      # l'occhio lontano tocca il bordo della faccia: anche la palpebra ce l'ha
            lid.stroke([(cx - 2.4, cy - 12.4), (cx - 6.2, cy - 8), (cx - 7.7, cy), (cx - 6.4, cy + 7.5), (cx - 3, cy + 12)], 2.2, (70, 26, 10))
        lids.append(lid)
    parts = [tail, body_rim, af, hf, head_rim, far, leg_rim, arm_rim, torso, leg, arm, head] + lids + [trunk, near]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        nose = step(113, 88, x)      # la radice resta attaccata alla faccia
        w.chain(part.bones[1:], 4.0, nose)
        w.add("head", 1 - nose)
    elif part.name == "ear_near":
        free = step(137, 156, x)
        w.chain(part.bones[1:], 4.0, free)
        w.add("head", 1 - free)
    elif part.name in ("torso", "torso_rim"):
        up = step(196, 150, y)
        w.put("chest", up).put("body", 1 - up)
    elif part.name in ("arm_near", "arm_rim"):
        top = step(152, 138, y)
        w.chain(part.bones[1:], 5.0, 1 - top)
        w.add("chest", top)
    elif part.name in ("leg_near", "leg_rim"):
        top = step(218, 204, y)
        w.leg(part.bones[1:], -8.0, 0.0)
        w.w *= (1 - top)[:, None]
        w.add("body", top)
    elif part.name == "leg_far":
        w.leg(part.bones, -6.0, 0.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return lay_down(rig_clay_baby.clips(Four(BONES, hip=(136, 206), shoulder=(134, 140), middle=(136, 160)), BONES, PICTURE), 17.0)
