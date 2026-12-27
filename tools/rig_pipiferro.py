"""Ricetta di Pipiferro (pipistrello, stadio 1): non vola ancora. Cammina a balzi sulle due falci d'acciaio, come fanno i
pipistrelli a terra coi polsi, e con quelle colpisce. Si sforna con python3 tools/rig_bake.py pipiferro."""

import numpy as np

import rig_bat
import rig_bat_perch
import rig_bug
from rig_core import Part, dust, ellipse, smooth_shape, step
from rig_four import Four

NAME = "pipistrello_1"
PICTURE = "pipistrello_1"
BLOCK = 1.6
INK = (0, 0, 0)
INK_MAX = 0.05
INK_REACH = 8.0
SPUR = 9.0
TIDY = True
FUR = (66, 62, 69)
ROLES = rig_bug.ROLES
LEGS = []

BONES = [
    ("body", None, (116, 236), (116, 160)),
    ("head", "body", (108, 146), (92, 84)),
    ("ear_near", "head", (128, 78), (170, 22)), ("ear_far", "head", (54, 66), (80, 6)),
    ("lid_near", "head", (108, 108), (108, 138)), ("lid_far", "head", (41, 102), (41, 130)),
    ("tail1", "body", (184, 168), (240, 180)),
    ("blade_near", "body", (123, 156), (126, 243)), ("blade_far", "body", (47, 156), (27, 224)),
    ("hn3", None, (166, 230), (140, 250)), ("hf3", None, (86, 226), (62, 240)),
]
LOOSE = [("ear_near", 0.35, 130.0, 9.0), ("ear_far", 0.35, 120.0, 9.0), ("tail1", 0.25, 130.0, 10.0)]

HEAD = [(20, 0), (180, 0), (182, 60), (170, 92), (179, 94), (177, 104), (172, 112), (164, 117), (156, 126), (148, 128), (136, 136), (124, 144), (106, 153), (84, 158), (60, 156), (44, 151), (34, 147), (18, 138), (6, 128), (6, 118), (14, 116), (6, 104), (6, 80), (20, 78)]
BLADE = [(105, 156), (108, 147), (124, 143), (134, 150), (141, 166), (141, 184), (138, 202), (135, 218), (135, 244), (124, 245), (115, 236), (111, 220), (106, 206)]
BLADE_FAR = [(18, 228), (19, 192), (23, 168), (30, 150), (40, 144), (52, 148), (57, 162), (58, 178), (49, 194), (40, 210), (33, 228)]
FOOT = [(131, 256), (133, 245), (146, 231), (141, 224), (141, 210), (150, 207), (168, 215), (181, 227), (182, 245), (172, 252), (146, 256)]
FOOT_FAR = [(54, 244), (56, 230), (65, 218), (84, 213), (104, 219), (104, 234), (92, 241), (76, 245)]


def build_parts(src):
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    thick = {"line": 8.0, "grow": 9.0}
    far = new("blade_far", ["blade_far"]).reach(ellipse(48, 152, 11, 12), **thick).take(src, BLADE_FAR)
    hf = new("foot_far", ["hf3"]).reach(ellipse(86, 212, 15, 14), **thick).take(src, FOOT_FAR)
    hn = new("foot", ["hn3"]).reach(ellipse(158, 208, 17, 15), **thick).take(src, FOOT)
    head = new("head", ["head", "ear_near", "ear_far"]).take(src, HEAD)
    near = new("blade", ["blade_near"]).reach(ellipse(124, 154, 14, 13), **thick).take(src, BLADE)
    body = new("body", ["body", "tail1"])
    body.reach(smooth_shape([(38, 160), (44, 128), (90, 116), (140, 112), (170, 118), (178, 150), (174, 214), (148, 229), (126, 228), (96, 228), (68, 217), (47, 199), (35, 182), (30, 156)]), **thick)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, hf, hn, head, near])
    parts = [hf, hn, body, far, head]
    for name, (cx, cy, rx, ry) in (("lid_near", (108, 123, 13, 14)), ("lid_far", (41, 116, 11, 13.5))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), FUR)
        lid.stroke(ellipse(cx, cy - 2, rx * 0.8, ry * 0.75, 20, 0.14 * np.pi, 0.86 * np.pi), 4.0)
        parts.append(lid)
    return parts + [near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        near = step(0, 34, (x - 112) * 0.75 - (y - 84) * 0.66) * step(94, 108, x)
        far = step(0, 30, (x - 52) * 0.3 - (y - 66) * 0.95) * step(106, 94, x)
        w.put("ear_near", near).put("ear_far", far * (1 - near)).put("head", 1 - np.maximum(near, far))
    elif part.name == "body":
        wag = step(172, 216, x)
        w.put("tail1", wag).put("body", 1 - wag)


def clips():
    # Le punte delle falci si muovono come due zampe davanti; poi le falci ci si voltano senza stirarsi.
    tips = [("fn3", None, (126, 243), (126, 250)), ("ff3", None, (27, 224), (27, 231))]
    made = rig_bat_perch.clips(Four(BONES + tips, down=17.0, whip=[1.0]))
    rig_bug.leash(made, {"hn": (158, 212), "hf": (86, 214)}, 8.0, pivot=(116, 236))
    return rig_bat.stilts(made, {"fn": ("blade_near", (123, 156), (126, 243)), "ff": ("blade_far", (47, 156), (27, 224))}, (116, 236))
