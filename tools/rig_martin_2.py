"""Ricetta del martin pescatore, stadio 2: il giovane col collo a S, le ali alzate e il becco lungo.
Dietro alla testa e all'ala vicina l'ala lontana e la schiena sono disegnate intere. Si sforna con python3 tools/rig_bake.py martin_2."""

import numpy as np

import rig_cut
import rig_dots
import rig_martin_aim
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_martin import Wader, give, ground, paper

NAME = "martin_2"
PICTURE = "martin_2"
BLOCK = 1.0
INK = (12, 11, 2)
INK_MAX = 0.1
BLUE, DEEP, NIGHT = (104, 150, 200), (18, 66, 98), (8, 34, 52)
LEG, LEG_DARK = (84, 90, 100), (54, 58, 66)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (172, 226), (172, 188)),
    ("quill", "body", (188, 184), (206, 188)),
    ("tail1", "body", (202, 212), (242, 229)),
    ("v1", "body", (160, 170), (156, 130)), ("v2", "v1", (156, 130), (148, 82)), ("v3", "v2", (148, 82), (138, 20)),
    ("w1", "body", (167, 175), (180, 136)), ("w2", "w1", (180, 136), (199, 86)), ("w3", "w2", (199, 86), (240, 26)),
    ("n1", "body", (146, 178), (135, 165)), ("n2", "n1", (135, 165), (127, 152)), ("n3", "n2", (127, 152), (121, 140)), ("n4", "n3", (121, 140), (117, 129)),
    ("head", "n4", (117, 128), (112, 96)),
    ("crest", "head", (136, 106), (158, 108)),
    ("jaw", "head", (92, 129), (40, 133)),
    ("lid", "head", (105, 105.6), (105, 123.4)),
    ("hn1", "body", (182, 200), (195, 221)), ("hn2", "hn1", (195, 221), (190, 238)), ("hn3", "hn2", (190, 239), (180, 250)),
    ("hf1", "body", (154, 199), (168, 217)), ("hf2", "hf1", (168, 217), (160, 233)), ("hf3", "hf2", (160, 234), (144, 241)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("crest", 0.25, 150.0, 8.0), ("quill", 0.25, 170.0, 9.0), ("tail1", 0.25, 150.0, 9.0), ("w3", 0.2, 130.0, 8.0), ("v3", 0.2, 130.0, 8.0)]
# I punti che non devono finire sotto terra: becco, creste, pancia, coda, punte delle ali.
EDGE = [("head", 3, 135), ("crest", 160, 118), ("head", 148, 85), ("head", 110, 84), ("head", 138, 140), ("jaw", 14, 139.5), ("jaw", 30, 137), ("body", 133, 194), ("body", 136, 208), ("body", 154, 222), ("body", 176, 229), ("tail1", 243, 229), ("tail1", 226, 238),
        ("body", 212, 194), ("w3", 253, 50), ("w3", 237, 22), ("w3", 247, 36), ("w2", 243, 82), ("w2", 234, 104), ("w1", 223, 146), ("v3", 138, 17), ("v3", 152, 28), ("v3", 163, 42)]

# Testa e collo sono un pezzo solo, che finisce dentro il petto.
BIRD = [(0, 142), (0, 128), (40, 118), (76, 108), (90, 88), (108, 80), (114, 84), (114, 91), (128, 90.4), (146, 84.6), (149.4, 86), (148.6, 91), (154, 91.5), (153.6, 96), (156.6, 99), (156, 103), (150, 107), (153, 110), (158, 114), (161, 118.5), (160, 121.6), (154, 121.6), (150.6, 121),
        (154.8, 126), (153.5, 128.8), (147, 127.8), (143.5, 131), (140.4, 133), (140.4, 140), (134, 141), (137, 151), (145.5, 162), (148, 166.6), (157.5, 173), (158, 178), (150, 184),
        (142, 187), (138, 186.5), (131, 183), (118, 172), (108, 146), (100, 143), (84, 137), (93, 131), (94, 125.9), (60, 128.3), (30, 133.5), (10, 142)]
JAW = [(10, 141), (30, 133.4), (60, 128.2), (94, 125.8), (93, 131.4), (87, 133), (84, 142)]
NEAR = [(157, 172.5), (163, 160), (172, 142), (174.6, 130), (173.4, 104), (173, 93), (173, 82), (186, 60), (206, 30), (236, 8), (256, 12), (256, 90), (240, 130), (226, 156), (206, 164), (197, 173), (186, 177.4), (172, 178.4), (167, 182), (160, 179.5)]
FAR = [(118, 100), (116, 60), (124, 8), (170, 24), (172.6, 90), (173.4, 104), (174.6, 130), (172, 142), (163, 160), (156, 176), (147, 166), (144, 160), (138, 140), (126, 110)]
FOOT_NEAR = [(170, 256), (172, 242), (184, 235), (183.6, 230), (180, 227.4), (188, 227), (196.6, 226.4), (202, 231), (202, 256)]
FOOT_FAR = [(136, 250), (136, 236), (156, 230.6), (150, 219), (154.6, 218.6), (161, 222.6), (170, 225.6), (176, 231), (170, 250)]


def build_parts(src):
    paper(src, [(138, 30, 176, 108), (200, 30, 256, 130), (203, 186, 210, 193)])
    new = lambda name, bones, line=7.0: Part(name, bones, BLOCK, INK).reach(line=line)
    far, near = new("leg_far", ["hf1", "hf2", "hf3"]), new("leg_near", ["hn1", "hn2", "hn3"])
    # Le cosce fin dentro la pancia.
    for leg, line, dark in ((far, [(154, 199), (167, 216), (165, 224)], 1.0), (near, [(182, 200), (192, 215), (190, 228)], 1.0)):
        leg.stroke(line, 25.0, INK).stroke(line, 12.5, [int(v * dark) for v in LEG_DARK]).stroke([(x - 1.5, y) for x, y in line], 5.5, [int(v * dark) for v in LEG])
    vane = new("vane", ["body", "v1", "v2", "v3"])
    vane.reach(smooth_shape([(126, 84), (150, 70), (172, 96), (176, 130), (170, 156), (164, 176), (150, 172), (146, 150), (141, 128), (132, 106)]))
    vane.fill([(128, 80), (164, 84), (174, 100), (174, 150), (160, 170), (148, 166), (147, 140), (134, 108)], (38, 56, 70))
    vane.fill([(126, 80), (150, 82), (149, 96), (144, 108), (140, 116), (132, 100)], (118, 132, 150))
    egg = new("egg", ["body", "quill", "tail1"])
    egg.reach(smooth_shape([(140, 178), (150, 168), (166, 166), (184, 172), (198, 182), (200, 200), (170, 204), (146, 200)]), ellipse(166, 200, 27, 27), [(150, 214), (200, 214), (200, 226), (176, 229.5), (154, 222)])
    egg.fill([(138, 182), (148, 168), (160, 170), (166, 190), (150, 198), (140, 192)], (216, 202, 202))
    egg.fill([(148, 166), (170, 164), (186, 171), (198, 181), (188, 186), (172, 187), (164, 184), (154, 176)], (120, 137, 155))
    egg.fill([(170, 178), (184, 171), (198, 181), (192, 187), (180, 182)], (42, 60, 74))
    wing = new("wing", ["body", "w1", "w2", "w3"])
    jaw = new("jaw", ["jaw"], 3.0).reach([(20, 134.5), (60, 123), (92, 119), (98, 122), (97, 131), (90, 133)])
    bird = new("bird", ["body", "n1", "n2", "n3", "n4", "head", "crest"])
    rig_cut.share(src, [(bird, BIRD), (jaw, JAW), (wing, NEAR), (near, FOOT_NEAR), (vane, FAR), (far, FOOT_FAR), (egg, None)], INK_MAX, 8.2)
    give(src, jaw, [bird], [(9, 136), (28, 134.2), (60, 128.9), (80, 127.4), (80, 144), (6, 144)])
    give(src, bird, [vane], [(130, 84), (146, 80), (153, 84), (161, 96), (166, 118), (158, 132), (141, 136), (138, 100)], ink=True)
    give(src, vane, [bird], [(122, 80), (150, 80), (147.6, 85.6), (127, 91), (122, 91)], ink=False, tone=0.36)
    give(src, bird, [vane], [(127, 92), (130, 88), (146, 82), (150, 84), (149, 91)], ink=True, tone=0.36)
    give(src, vane, [wing], [(160, 82), (171.6, 82), (172.2, 112), (164, 112)])
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(105, 114.6, 8.6, 9.0), BLUE)
    lid.stroke([(98, 116.8), (105, 117.6), (112, 116.8)], 2.4, NIGHT)
    parts = [far, vane, near, egg, jaw, bird, lid, wing]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bird":
        along = (x - 118) * 0.62 + (y - 140) * 0.78
        body = step(36, 49, along)
        head = np.maximum(step(143, 131, y + np.maximum(x - 126, 0) * -0.3), step(108, 98, x))
        tuft = step(134, 150, x) * step(136, 128, y)
        w.chain(["n1", "n2", "n3", "n4"], 4.0, (1 - head) * (1 - body))
        w.put("body", body).put("crest", head * tuft).put("head", head * (1 - tuft))
    elif part.name == "egg":
        tail = step(200, 218, x + (y - 214) * 0.5)
        rim = step(188, 198, x) * step(200, 190, y)
        w.put("tail1", tail).put("quill", rim * (1 - tail)).put("body", (1 - rim) * (1 - tail))
    elif part.name == "wing":
        root = step(182, 164, y + (x - 166) * 0.3)
        w.chain(["w1", "w2", "w3"], 4.0, root).add("body", 1 - root)
    elif part.name == "vane":
        root = step(176, 160, y)
        w.chain(["v1", "v2", "v3"], 4.0, root).add("body", 1 - root)
    elif part.name.startswith("leg"):
        ankle = 236 if part.name == "leg_near" else 231
        solid = step(ankle - 4, ankle + 3, y)
        w.chain(part.bones[:2], 5.0, 1.0 - solid).add(part.bones[2], solid)


def clips():
    r = Wader(BONES, (8, 135), hip=(176, 210), shoulder=(140, 236), middle=(172, 200))
    return ground(r, *rig_martin_aim.clips(r), EDGE, 254.0)
