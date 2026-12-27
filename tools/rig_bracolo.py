"""Ricetta di Bracolo (scarabeo, stadio 1): una palla di metallo con le guance di brace, le antenne a ventaglio e i
piedini a punta. La palla si schiaccia e dondola, i piedini zampettano sotto. Si sforna con python3 tools/rig_bake.py bracolo."""

import numpy as np

import rig_bug
from rig_core import Part, ellipse, smooth_shape, step, wipe

NAME = "scarabeo_1"
PICTURE = "scarabeo_1"
BLOCK = 2.0
INK = (2, 2, 2)
INK_MAX = 0.06
SPUR = 7.0
TIDY = True
METAL, METAL_DARK = (66, 58, 64), (42, 36, 40)
ROLES = rig_bug.ROLES
LEGS = []

BONES = [
    ("body", None, (132, 226), (132, 90)),
    ("ear_far", "body", (78, 88), (30, 66)),
    ("ear_near", "body", (180, 106), (228, 84)),
    ("lid_far", "body", (52, 124), (52, 158)),
    ("lid_near", "body", (128, 133), (128, 168)),
    ("fn3", None, (148, 226), (147, 250)), ("ff3", None, (52, 218), (46, 236)), ("mn3", None, (190, 218), (198, 240)), ("hn3", None, (216, 208), (228, 230)),
]
LOOSE = [("ear_near", 0.5, 130.0, 8.0), ("ear_far", 0.5, 130.0, 8.0)]

EAR_FAR = [(0, 93), (3, 76), (16, 63), (11, 54), (24, 47), (42, 48), (43, 42), (55, 47), (67, 62), (75, 76), (82, 85), (77, 93), (69, 92), (60, 87), (50, 92), (40, 93), (22, 95)]
EAR_NEAR = [(168, 114), (171, 104), (184, 92), (193, 75), (208, 61), (219, 61), (219, 67), (241, 67), (248, 73), (245, 80), (256, 100), (256, 114), (236, 114), (226, 107), (216, 107), (206, 99), (194, 98.5), (186, 104), (180, 117)]
FEET = {
    "fn3": [(133, 234), (135, 218), (142, 210), (156, 210), (164, 220), (161, 238), (153, 256), (144, 256), (137, 246)],
    "ff3": [(39, 240), (40, 214), (46, 206), (55, 212), (66, 222), (63, 233), (48, 241)],
    "mn3": [(178, 228), (175, 214), (184, 204), (199, 205), (207, 220), (208, 242), (196, 246), (187, 239)],
    "hn3": [(204, 216), (204, 202), (214, 193), (225, 198), (233, 212), (237, 229), (227, 236), (212, 227)],
}


def build_parts(src):
    wipe(src, [(216, 104), (222, 104), (222, 111), (216, 111)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    far = new("ear_far", ["ear_far"]).reach(smooth_shape([(66, 88), (74, 78), (88, 82), (90, 96), (76, 100)]))
    far.take(src, EAR_FAR)
    parts.append(far)
    for name in ("ff3", "hn3"):
        foot = new(name, [name, "body"])
        foot.take(src, FEET[name])
        parts.append(foot)
    body = new("body", ["body"])
    body.take_rest(src, [(0, 40), (256, 40), (256, 256), (0, 256)], parts)
    parts.append(body)
    for name in ("mn3", "fn3"):
        foot = new(name, [name, "body"])
        foot.take(src, FEET[name])
        parts.append(foot)
    near = new("ear_near", ["ear_near"])
    near.take(src, EAR_NEAR)
    parts.append(near)
    for name, (cx, cy, rx, ry) in (("lid_far", (52.5, 140.5, 10, 17.5)), ("lid_near", (128, 150, 18.5, 17.5))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), METAL_DARK)
        lid.fill(ellipse(cx, cy - 2, rx * 0.96, ry * 0.86), METAL)
        lid.stroke(ellipse(cx, cy, rx, ry, 20, 0.1 * np.pi, 0.9 * np.pi), 2.6)
        parts.append(lid)
    return parts


def weigh(part, w):
    down = step(*{"fn3": (212, 226), "ff3": (208, 220), "mn3": (206, 220), "hn3": (196, 210)}[part.name], w.y)
    w.put(part.name, down).put("body", 1 - down)


def clips():
    made = rig_bug.clips(rig_bug.walk(0.42, 20.0, 9.0, sway=2.0), rig_bug.walk(0.28, 26.0, 11.0, 0.4, 2.0, lean=4.0), rig_bug.walk(0.24, 32.0, 12.0, 0.15, 2.2, flight=13.0, lean=7.0), down=26.0, times=0.8,
                         gains={"ear_near.giro": 1.2, "body.giro": 0.8})
    roots = {"fn": (148, 216), "ff": (54, 210), "mn": (190, 208), "hn": (212, 198)}
    return rig_bug.leash(rig_bug.ball(made), roots, 15.0, pivot=(132, 226))
