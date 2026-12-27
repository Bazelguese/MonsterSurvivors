"""Ricetta di Aquilaccio (pipistrello, stadio 2): ali di pelle tese su ossa d'acciaio, muso d'aquila, due falci che pendono
sotto il petto e sferzano quando colpisce. Si sforna con python3 tools/rig_bake.py aquilaccio."""

import numpy as np

import rig_bat
import rig_bird
from rig_bird import Bird
from rig_core import Part, dust, ellipse, smooth_shape, step

NAME = "pipistrello_2"
PICTURE = "pipistrello_2"
BLOCK = 1.3
INK = (4, 4, 0)
INK_MAX = 0.05
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
FUR = (50, 50, 55)
ROLES = rig_bird.ROLES
FLOATS = True
LEGS = []

BONES = [
    ("body", None, (106, 210), (106, 150)),
    ("head", "body", (98, 196), (92, 150)),
    ("ear_near", "head", (112, 164), (134, 132)), ("ear_far", "head", (76, 158), (88, 126)),
    ("jaw", "head", (82, 196), (82, 208)),
    ("lid_near", "head", (101, 176), (101, 194)), ("lid_far", "head", (68, 174), (68, 188)),
    ("na", "body", (126, 180), (152, 167)), ("nb", "na", (152, 167), (170, 130)), ("nc", "nb", (172, 128), (250, 126)), ("nd", "nb", (174, 132), (218, 170)), ("ne", "na", (153, 170), (180, 198)),
    ("fa", "body", (68, 158), (57, 122)), ("fb", "fa", (54, 116), (6, 92)), ("fc", "fa", (52, 122), (24, 142)),
    ("blade_near", "body", (111, 204), (111, 246)), ("blade_far", "body", (68, 200), (60, 236)),
    ("foot_near", "body", (124, 230), (124, 252)), ("foot_far", "body", (88, 226), (84, 246)),
    ("tail", "body", (134, 214), (168, 224)),
]
LOOSE = [("ear_near", 0.35, 130.0, 9.0), ("ear_far", 0.35, 130.0, 9.0), ("blade_near", 0.3, 90.0, 7.0), ("blade_far", 0.3, 90.0, 7.0), ("tail", 0.3, 110.0, 9.0), ("foot_near", 0.35, 100.0, 8.0), ("foot_far", 0.35, 100.0, 8.0)]
BIRD = Bird(wings=[(("na", "nb", "nc"), 1.0, 21.0, 0.8, 0.0), (("nd",), 1.0, 6.0, 0.15, 1.5), (("ne",), 1.0, 7.0, 0.15, 1.2), (("fa", "fb"), -1.0, 21.0, 0.8, 0.2), (("fc",), -1.0, 6.0, 0.15, 1.5)], beats=6,
            tails=[("blade_near",), ("blade_far",), ("tail",)], legs=("foot_near", "foot_far"), hover=30.0, down=-2.0, lids=("lid_near", "lid_far"), limp=-40.0, dive=30.0)

NEAR = [(126, 184), (126, 172), (136, 168), (146, 164), (154, 150), (162, 138), (160, 126), (164, 118), (174, 113), (184, 114), (184, 118), (204, 114), (232, 116), (256, 124), (256, 132), (240, 134), (228, 142), (221, 156), (224, 172), (214, 172), (204, 171), (192, 177), (184, 188), (183, 201), (174, 198), (162, 195), (150, 197), (143, 198), (134, 194), (126, 192)]
FAR = [(0, 96), (0, 88), (22, 89), (46, 105), (58, 105), (66, 114), (67, 124), (65, 130), (69, 137), (64, 144), (62, 152), (60, 162), (54, 162), (46, 152), (36, 145), (22, 146), (20, 140), (24, 132), (22, 116), (14, 102)]
HEAD = [(58, 162), (60, 150), (62, 144), (66, 136), (76, 126), (90, 121), (94, 128), (93, 142), (100, 142), (102, 146), (114, 134), (134, 126), (139, 130), (137, 150), (133, 168), (128, 172), (128, 184), (122, 190), (116, 196), (104, 194), (98, 200), (94, 208), (84, 210), (74, 208), (68, 196), (56, 192), (50, 182), (52, 162)]
BLADE = [(102, 206), (104, 199), (112, 197), (119, 203), (120, 212), (114, 222), (113, 246), (108, 244), (103, 230)]
BLADE_FAR = [(56, 240), (56, 222), (62, 204), (68, 197), (73, 206), (74, 216), (67, 224), (64, 240)]
FOOT = [(110, 252), (112, 242), (118, 236), (114, 230), (118, 226), (132, 232), (139, 240), (136, 252), (124, 256), (114, 255)]
FOOT_FAR = [(72, 246), (73, 238), (78, 231), (84, 230), (90, 226), (99, 234), (99, 240), (90, 247), (82, 249)]


def build_parts(src):
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: c.max(-1) < 0.35
    far = new("wing_far", ["fa", "fb", "fc"]).reach(smooth_shape([(56, 156), (60, 138), (74, 140), (88, 160), (80, 178), (62, 172)]), like=skin).take(src, FAR)
    wing = new("wing", ["na", "nb", "nc", "nd", "ne"]).reach(smooth_shape([(134, 168), (112, 172), (104, 186), (116, 198), (138, 196)]), like=skin).take(src, NEAR)
    foot_far = new("foot_far", ["foot_far"]).reach(ellipse(88, 224, 10, 10), like=skin).take(src, FOOT_FAR)
    foot = new("foot", ["foot_near"]).reach(ellipse(124, 226, 12, 10), like=skin).take(src, FOOT)
    blade_far = new("blade_far", ["blade_far"]).reach(ellipse(69, 200, 6, 8)).take(src, BLADE_FAR)
    head = new("head", ["head", "ear_near", "ear_far", "jaw"]).take(src, HEAD)
    blade = new("blade", ["blade_near"]).reach(ellipse(111, 203, 8, 7)).take(src, BLADE)
    body = new("body", ["body", "tail"])
    body.reach(smooth_shape([(66, 196), (68, 166), (96, 156), (124, 162), (134, 184), (136, 214), (118, 228), (92, 228), (74, 216)]), like=skin)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, wing, foot_far, foot, blade_far, head, blade])
    parts = [far, wing, foot_far, foot, blade_far, body, blade, head]
    for name, (cx, cy, rx, ry) in (("lid_near", (101, 184.5, 8, 9.5)), ("lid_far", (68, 181, 5.6, 7.5))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), FUR)
        lid.stroke(ellipse(cx, cy - 1, rx * 0.8, ry * 0.75, 20, 0.14 * np.pi, 0.86 * np.pi), 2.4)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        near = step(0, 16, (x - 108) * 0.6 - (y - 164) * 0.8) * step(94, 104, x)
        far = step(0, 14, (x - 72) * 0.35 - (y - 156) * 0.93) * step(98, 90, x)
        jaw = step(196, 201, y) * step(68, 73, x) * step(100, 95, x)
        w.put("ear_near", near).put("ear_far", far).put("jaw", jaw).put("head", np.clip(1 - near - far - jaw, 0, 1))
    elif part.name == "body":
        wag = step(126, 156, x)
        w.put("tail", wag).put("body", 1 - wag)
    elif part.name in ("wing", "wing_far"):
        w.chain(part.bones, 4.0)


def clips():
    made = rig_bird.clips(BIRD, {"blade_near": -34.0, "blade_far": -20.0, "tail": 0.0})
    return rig_bat.slash(rig_bat.bite(made, 6.0))
