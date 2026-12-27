"""Ricetta di Spillino, il colibri' col becco a spillo e i due nastri di coda (stadio 2).
Si sforna con python3 tools/rig_bake.py spillino."""

import numpy as np

import rig_bird
from rig_bird import Bird
from rig_core import Part, ellipse, step

NAME = "colibri_vortice_2"
PICTURE = "colibri_vortice_2"
BLOCK = 1.0
INK = (50, 20, 0)
INK_MAX = 0.205
INK_REACH = 6.0
SPUR = 7.0
TIDY = True
NAVY = (36, 48, 70)
FACE = (208, 222, 244)
ROLES = rig_bird.ROLES
FLOATS = True
LEGS = []

RIBBON1 = [(150, 219), (180, 214), (204, 203), (217, 180), (212, 156), (196, 168)]
RIBBON2 = [(150, 219), (172, 233), (206, 245), (236, 237), (248, 216), (232, 208)]
BONES = [
    ("body", None, (114, 206), (106, 180)),
    ("head", "body", (102, 178), (84, 158)),
    ("crest", "head", (106, 150), (124, 136)),
    ("lid", "head", (92, 154), (92, 172)),
    ("neara", "body", (122, 183), (142, 172)),
    ("nearb", "neara", (142, 172), (170, 154)),
    ("fara", "body", (120, 172), (127, 156)),
    ("farb", "fara", (127, 156), (132, 136)),
    ("leg1", "body", (108, 226), (118, 238)),
    ("leg2", "body", (132, 224), (143, 239)),
    ("stump", "body", (146, 209), (166, 208)),
]
for _name, _line in (("ra", RIBBON1), ("rb", RIBBON2)):
    BONES += [(f"{_name}{i + 1}", f"{_name}{i}" if i else "body", _line[i], _line[i + 1]) for i in range(5)]
LOOSE = [("crest", 0.35, 110.0, 8.0), ("leg1", 0.4, 90.0, 7.0), ("leg2", 0.4, 100.0, 7.0), ("stump", 0.3, 120.0, 9.0)]
LOOSE += [(f"{r}{i}", 0.12 + 0.05 * i, 80.0 - 6 * i, 8.0) for r in ("ra", "rb") for i in range(1, 6)]
BIRD = Bird(wings=[(("neara", "nearb"), 1.0, 30.0, 1.0, 0.0), (("fara", "farb"), 1.0, 27.0, 0.8, 0.3)], beats=17, tails=[("ra1", "ra2", "ra3", "ra4", "ra5"), ("rb1", "rb2", "rb3", "rb4", "rb5")],
            legs=("leg1", "leg2"), hover=26.0, down=11.0, limp=-40.0, dive=42.0)

NEAR = [(113, 186), (111, 181), (116, 176), (128, 167), (139, 158), (140, 152), (149, 151), (151, 158), (166, 148), (176, 148), (176, 160), (164, 176), (171, 178), (171, 188), (150, 194), (142, 193.5), (120, 192), (114, 189)]
FAR = [(113, 176), (114, 166), (113, 158), (122, 148), (122, 143), (127, 132), (131, 128), (138, 129), (141, 152), (140, 157), (134, 163), (122, 173), (115, 179)]
LEG1 = [(102, 227.5), (112, 227.5), (119, 227.5), (124, 226), (129, 234), (128, 244), (114, 244), (102, 232)]
LEG2 = [(122, 222), (128, 224), (141, 224), (147, 224), (151, 236), (151, 246), (136, 245), (126, 232), (121, 224)]
STUMP = [(147, 203), (150, 199), (162, 199), (172, 204), (170, 215), (161, 217), (152, 217), (147, 213)]
SPLIT = [(145, 216), (150, 218), (156, 222), (164, 226), (172, 229), (200, 229)]


def build_parts(src):
    ribbon = lambda name, points: Part(name, [f"{name}{i}" for i in range(1, 6)], BLOCK, INK).reach([(130, 208), (152, 212), (156, 226), (134, 226)], line=5.0, grow=8.0).take(src, points)
    rb = ribbon("rb", [(144, 215)] + SPLIT[1:] + [(222, 229), (222, 192), (256, 192), (256, 256), (180, 256), (146, 230)])
    ra = ribbon("ra", SPLIT + [(222, 226), (228, 200), (228, 140), (184, 140), (184, 180), (176, 210), (170, 215), (161, 217), (152, 217)])
    stump = Part("stump", ["stump"], BLOCK, INK).reach([(132, 200), (152, 202), (152, 214), (134, 218)], line=5.0, grow=7.0).take(src, STUMP)
    leg1 = Part("leg1", ["leg1"], BLOCK, INK).reach([(100, 214), (118, 214), (120, 230), (106, 230)], line=5.0, grow=7.0).take(src, LEG1)
    far = Part("far", ["fara", "farb"], BLOCK, INK).reach([(106, 166), (124, 160), (124, 186), (110, 188)], line=5.0, grow=8.0).take(src, FAR)
    near = Part("near", ["neara", "nearb"], BLOCK, INK).reach(line=5.0, grow=7.0).take(src, NEAR)
    leg2 = Part("leg2", ["leg2"], BLOCK, INK).reach([(124, 212), (142, 212), (144, 228), (128, 228)], line=5.0, grow=7.0).take(src, LEG2)
    body = Part("body", ["body", "head", "crest"], BLOCK, INK).reach([(104, 172), (128, 176), (142, 192), (136, 204), (108, 200)], line=5.0, grow=12.0)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [ra, rb, stump, leg1, leg2, far, near])
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(92.5, 163, 9.5, 9.5), NAVY)
    lid.fill(ellipse(92.5, 161, 9.5, 8.5), FACE)
    return [rb, ra, stump, far, leg1, leg2, body, lid, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = np.maximum(step(190, 172, y), step(80, 72, x))
        tuft = up * step(152, 138, y) * step(92, 106, x)
        w.put("crest", tuft).put("head", up - tuft).put("body", 1 - up)
    elif len(part.bones) > 1:
        w.chain(part.bones, 7.0)


def clips():
    return rig_bird.clips(BIRD, {"ra1": -8.0, "ra2": -14.0, "ra3": -16.0, "ra4": -10.0, "rb1": 10.0, "rb2": 6.0})
