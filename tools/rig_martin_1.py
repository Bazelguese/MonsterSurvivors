"""Ricetta del martin pescatore, stadio 1: il pulcino con le piume ancora nelle guaine, il collo lungo e un becco piu' grosso di lui.
Le zampe sotto la pancia sono disegnate intere: si vedono quando si alza. Si sforna con python3 tools/rig_bake.py martin_1."""

import numpy as np

import rig_cut
import rig_dots
import rig_martin_heavy
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_martin import Wader, give, ground

NAME = "martin_1"
PICTURE = "martin_1"
BLOCK = 1.0
INK = (0, 0, 0)
INK_MAX = 0.085
BLUE, DEEP, NIGHT = (66, 130, 197), (7, 71, 124), (4, 34, 66)
PINK, PINK_DARK = (240, 184, 170), (140, 105, 94)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (168, 236), (168, 190)),
    ("quill", "body", (188, 184), (214, 164)),
    ("stub", "body", (197, 172), (212, 212)),
    ("tail1", "body", (206, 218), (234, 226)),
    ("n1", "body", (158, 160), (157, 141)), ("n2", "n1", (157, 141), (159, 121)), ("n3", "n2", (159, 121), (164, 101)), ("n4", "n3", (164, 101), (170, 82)),
    ("head", "n4", (170, 80), (178, 40)),
    ("crest", "head", (204, 44), (240, 30)),
    ("jaw", "head", (139, 64), (60, 68)),
    ("lid", "head", (158.5, 34.5), (158.5, 55.5)),
    ("hn1", "body", (184, 206), (199, 221)), ("hn2", "hn1", (199, 221), (189, 234)), ("hn3", "hn2", (189, 235), (181, 249)),
    ("hf1", "body", (152, 204), (165, 219)), ("hf2", "hf1", (165, 219), (148, 231)), ("hf3", "hf2", (148, 232), (127, 237)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("crest", 0.25, 150.0, 8.0), ("quill", 0.25, 170.0, 9.0), ("tail1", 0.25, 150.0, 9.0), ("stub", 0.2, 160.0, 10.0)]

# I punti che non devono finire sotto terra: becco, creste, pancia, schiena, coda.
EDGE = [("head", 1, 71), ("head", 198, 96), ("head", 222, 82), ("jaw", 24, 74), ("crest", 254, 30), ("crest", 236, 4), ("body", 124, 210), ("body", 152, 240), ("body", 176, 243), ("body", 200, 241),
        ("body", 128, 178), ("quill", 226, 184), ("quill", 210, 160), ("tail1", 239, 228), ("tail1", 230, 236), ("stub", 214, 216)]

# Testa e collo sono un pezzo solo, che finisce dentro il petto: li' segue il corpo e la giuntura non si apre.
BIRD = [(0, 78), (0, 62), (60, 48), (120, 34), (140, 10), (168, 0), (230, 0), (256, 20), (256, 40), (240, 70), (226, 80), (206, 100), (190, 100), (182, 118), (178, 138), (184, 151),
        (178, 157), (166, 163), (150, 163), (141, 161), (138, 157), (138, 120), (146, 84), (134, 71), (141, 59.5), (100, 62), (60, 66.5), (30, 70), (16, 72)]
JAW = [(16, 71), (30, 69), (60, 65), (100, 60), (141, 59), (136, 70.5), (130, 78), (60, 78), (14, 78)]
# La penna sotto la nuca sta con la testa anche quando il collo si piega.
BARB = [(190.4, 89), (191.6, 80), (193, 75.5), (199, 73.2), (204.6, 79.5), (207, 108), (190, 104)]
WING = [(188, 180), (197, 166), (206, 176), (212, 184), (224, 184), (230, 214), (218, 217), (211, 217), (200, 208), (192, 198), (189, 190)]
FOOT_NEAR = [(170, 243), (178, 241), (183, 235), (188, 230.5), (194.5, 230.5), (197.5, 236), (206, 238), (196, 256), (172, 256)]
FOOT_FAR = [(120, 244), (118, 228), (138, 224), (141, 226), (150, 233.5), (152, 244)]


def build_parts(src):
    new = lambda name, bones, line=6.0: Part(name, bones, BLOCK, INK).reach(line=line)
    far, near = new("foot_far", ["hf1", "hf2", "hf3"]), new("foot_near", ["hn1", "hn2", "hn3"])
    shins = [new("shin_far", far.bones), new("shin_near", near.bones)]
    # Le zampe fin dentro la pancia: rosa, magre, col ginocchio indietro.
    for leg, line, dark in ((shins[0], [(152, 204), (163, 219), (146, 231), (138, 233)], 0.8), (shins[1], [(184, 206), (197, 221), (189, 233), (187, 240)], 1.0)):
        leg.stroke(line, 17.0, INK).stroke(line, 7.5, [int(v * dark) for v in PINK_DARK]).stroke([(x - 1.2, y) for x, y in line], 4.2, [int(v * dark) for v in PINK])
    egg = new("egg", ["body", "quill", "tail1"])
    egg.reach(smooth_shape([(186, 176), (204, 172), (214, 186), (220, 200), (221, 213), (208, 222), (194, 212)]), ellipse(174, 200, 37, 40), [(165, 225), (206, 222), (206, 238), (190, 243), (170, 245)], [(152, 147), (168, 147), (182, 151), (180, 166), (146, 166), (148, 158)])
    egg.fill([(168, 226), (202, 220), (205, 231), (196, 236), (180, 238), (168, 238)], (131, 132, 143))
    # Il fianco sotto l'aletta.
    egg.fill(smooth_shape([(188, 178), (200, 172), (212, 184), (219, 200), (219, 214), (208, 218), (196, 206)]), (22, 52, 82))
    egg.fill(smooth_shape([(188, 178), (196, 174), (200, 186), (206, 200), (212, 216), (204, 214), (194, 204)]), DEEP)
    wing = new("wing", ["body", "stub"]).reach(ellipse(195, 172, 8, 9), outlined=False)
    jaw = new("jaw", ["jaw"], 3.0).reach([(24, 71), (60, 61), (100, 56), (138, 55), (146, 60), (143, 70), (136, 72)])
    bird = new("bird", ["body", *("n1", "n2", "n3", "n4"), "head", "crest"])
    barb = new("barb", ["head"]).fill([(186, 70), (200, 69), (199, 78), (192, 82), (186, 80)], DEEP)
    rig_cut.share(src, [(barb, BARB), (bird, BIRD), (jaw, JAW), (wing, WING), (near, FOOT_NEAR), (far, FOOT_FAR), (egg, None)], INK_MAX, 7.4, lines={"foot_near": 7.0, "foot_far": 7.0})
    give(src, egg, [wing], [(196, 212), (208, 216.4), (228, 216), (228, 226), (196, 226)])
    give(src, egg, [near], [(172, 226), (185.5, 226), (185.5, 232.4), (172, 236)])
    give(src, jaw, [bird], [(12, 71.6), (30, 69.6), (60, 65.6), (75, 63.8), (75, 80), (10, 80)])
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(158.4, 45.4, 10.6, 11.2), BLUE)
    lid.stroke([(149.6, 48.0), (158.4, 48.8), (167.2, 48.0)], 2.8, NIGHT)
    parts = [*shins, far, egg, wing, near, jaw, barb, bird, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bird":
        tuft = step(196, 214, x) * step(112, 100, y)
        head = np.maximum(step(91, 77, y), step(146, 140, x) * step(110, 100, y))
        body = step(148, 158, y + np.maximum(x - 160, 0) * 0.45)
        w.chain(["n1", "n2", "n3", "n4"], 4.0, (1 - head) * (1 - body))
        w.put("body", body).put("crest", head * tuft).put("head", head * (1 - tuft))
    elif part.name == "egg":
        tail = step(206, 222, x) * step(206, 216, y)
        rim = np.clip(((x - 176) * 0.62 + (172 - y) * 0.78 - 14) / 14, 0, 1) * step(200, 188, y)
        w.put("tail1", tail).put("quill", rim * (1 - tail)).put("body", (1 - rim) * (1 - tail))
    elif part.name == "wing":
        free = step(170, 186, y + (x - 197) * 0.35)
        w.put("stub", free).put("body", 1 - free)
    elif part.name.startswith(("shin", "foot")):
        ankle = 233 if part.name.endswith("near") else 230
        solid = step(ankle - 4, ankle + 2, y)
        w.chain(part.bones[:2], 5.0, 1.0 - solid).add(part.bones[2], solid)


def clips():
    r = Wader(BONES, (6, 71), hip=(168, 214), shoulder=(140, 236), middle=(172, 196))
    return ground(r, *rig_martin_heavy.clips(r), EDGE)
