"""Ricetta di Piumetea, il pulcino di colibri' (stadio 1). Tondo, sta su a fatica con due alucce velocissime.
Si sforna con python3 tools/rig_bake.py piumetea."""

import numpy as np
from PIL import Image

import rig_bird
import rig_bird_chick
from rig_bird import Bird
from rig_core import RES, ROOT, Part, ellipse, smooth_shape, step

NAME = "colibri_vortice_1"
PICTURE = "colibri_vortice_1"
BLOCK = 2.94
INK = (17, 8, 0)
INK_MAX = 0.10
INK_REACH = 9.0
SPUR = 10.0
TIDY = True
NAVY = (44, 56, 76)
FACE = (196, 219, 246)
ROLES = rig_bird.ROLES
FLOATS = True
LEGS = []

BONES = [
    ("body", None, (155, 190), (155, 120)),
    ("head", "body", (150, 148), (140, 70)),
    ("crest", "head", (170, 92), (206, 78)),
    ("lid", "head", (149, 101), (149, 138)),
    ("lid2", "head", (95, 105), (95, 127)),
    ("neara", "body", (106, 163), (62, 158)),
    ("nearb", "neara", (62, 158), (4, 146)),
    ("fara", "body", (204, 146), (224, 126)),
    ("farb", "fara", (224, 126), (250, 102)),
    ("leg1", "body", (98, 204), (70, 212)),
    ("leg2", "body", (150, 228), (152, 250)),
    ("tail", "body", (190, 218), (204, 238)),
]
LOOSE = [("crest", 0.4, 110.0, 8.0), ("leg1", 0.4, 100.0, 7.0), ("leg2", 0.4, 90.0, 7.0), ("tail", 0.4, 100.0, 8.0)]
BIRD = Bird(wings=[(("neara", "nearb"), -1.0, 27.0, 1.0, 0.0), (("fara", "farb"), 1.0, 25.0, 0.9, 0.25)], beats=18, tails=[("tail",)], legs=("leg1", "leg2"), hover=12.0, down=-1.0, lids=("lid", "lid2"), limp=-34.0, dive=34.0, heart=(5.0, 42.0))

NEAR = [(0, 140), (16, 140), (34, 144), (38, 127), (52, 124), (60, 128), (76, 135), (84, 143), (94, 148), (99, 156), (101, 164), (99, 172), (92, 177), (80, 184), (76, 189), (50, 190), (36, 182), (30, 172), (0, 158)]
FAR = [(207, 150), (205, 146), (201, 136), (201, 126), (207, 118), (212, 103), (224, 99), (232, 103), (240, 98), (256, 98), (256, 154), (224, 156), (217, 152)]
LEG1 = [(58, 189), (72, 191), (84, 190), (88, 196), (90, 204), (95, 212), (101, 220), (98, 226), (90, 234), (56, 226)]
LEG2 = [(131, 230), (140, 229.5), (155, 229.5), (163, 233), (165, 256), (130, 256)]
TAIL = [(191, 219), (197, 214), (203, 212), (213, 214), (213, 243), (190, 243), (186, 234)]

# Il petto, sotto l'ala vicina: una curva sola dal becco alla pancia.
FRONT = smooth_shape([(104, 138), (90, 146), (82, 158), (79, 172), (81, 186), (88, 200), (112, 200), (124, 170), (122, 142)])


def as_in_game(src):
    """Qui un pixel grosso e' largo quasi tre: ritagliato piu' grande, il bordo cade un poco piu' in la' che nello sprite del gioco,
    e gli angoli che avanzano restavano puntini neri fuori dal filo di luce. La sagoma e' quella dello sprite."""
    sprite = np.asarray(Image.open(ROOT / f"art/sprites/{PICTURE}.png").convert("RGBA"), dtype=np.float32) / 255.0
    sprite = sprite.repeat(RES, 0).repeat(RES, 1)
    lone = (src[..., 3] < 0.5) & (sprite[..., 3] >= 0.5)
    src[lone] = sprite[lone]
    src[..., 3] = sprite[..., 3]


def build_parts(src):
    as_in_game(src)
    far = Part("far", ["fara", "farb"], BLOCK, INK).reach(ellipse(205, 140, 13, 13), line=6.0, grow=0.0).take(src, FAR)
    leg1 = Part("leg1", ["leg1"], BLOCK, INK).reach(ellipse(94, 206, 13, 11), line=6.0, grow=0.0).take(src, LEG1)
    leg2 = Part("leg2", ["leg2"], BLOCK, INK).reach(ellipse(148, 228, 13, 11), line=6.0, grow=0.0).take(src, LEG2)
    tail = Part("tail", ["tail"], BLOCK, INK).reach(ellipse(194, 217, 10, 10), line=6.0, grow=0.0).take(src, TAIL)
    near = Part("near", ["neara", "nearb"], BLOCK, INK).reach(line=6.0, grow=3.0).take(src, NEAR)
    body = Part("body", ["body", "head", "crest"], BLOCK, INK).reach(FRONT, line=6.0, grow=0.0, shade=0.95)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, leg1, leg2, tail, near])
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(148.5, 120.5, 19, 20), FACE)
    lid.stroke([(132, 127), (140, 130), (149, 131), (158, 130), (165, 128)], 4.5, NAVY)
    lid2 = Part("lid2", ["lid2"], BLOCK, INK)
    lid2.fill([(90, 105), (97, 105), (97, 126), (90, 126)], FACE)
    lid2.fill([(90, 121), (97, 121), (97, 126), (90, 126)], NAVY)
    return [far, leg1, leg2, tail, body, lid, lid2, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = step(172, 132, y)
        tuft = up * step(168, 190, x) * step(118, 104, y)
        w.put("crest", tuft).put("head", up - tuft).put("body", 1 - up)
    elif len(part.bones) > 1:
        w.chain(part.bones, 10.0)


def clips():
    return rig_bird.clips(BIRD, {"tail": 20.0}, rig_bird_chick.own)
