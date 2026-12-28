"""Ricetta di Lombrillo (lombrico, stadio 1): il lombrichino con la saetta in testa. Va a onda sui piedini, la saetta
dondola. Si sforna con python3 tools/rig_bake.py lombrillo."""

import sys

import rig_snail
import rig_worm_baby
import rig_worm_spine
from rig_core import Part, ellipse, smooth_shape, step
from rig_edges import trim

NAME = "lombrico_1"
PICTURE = "lombrico_1"
BLOCK = 2.75
INK = (28, 20, 4)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
SKIN, SKIN_DARK, EDGE = (224, 164, 62), (186, 128, 44), (90, 62, 44)
ROLES = rig_worm_spine.ROLES
LEGS = []
MARKS = (62, 112, 172, 206)

BONES = [
    ("body", None, (140, 206), (105, 196)),
    ("s2", "body", (148, 204), (96, 196)), ("s1", "s2", (96, 206), (44, 190)), ("s3", "body", (148, 204), (190, 196)), ("s4", "s3", (192, 194), (216, 188)), ("s5", "s4", (216, 184), (242, 150)),
    ("f1", None, (120, 230), (112, 244)), ("ff1", None, (52, 220), (44, 234)), ("f2", None, (173, 224), (168, 238)), ("f3", None, (212, 214), (206, 224)),
    ("leaf", "s1", (86, 152), (24, 112)),
    ("flame1", "leaf", (52, 72), (22, 50)), ("flame2", "flame1", (22, 48), (70, 16)),
    ("lid_far", "leaf", (31, 95), (31, 112)), ("lid_near", "leaf", (78, 103), (78, 121)),
]
LOOSE = [("flame1", 0.25, 140.0, 9.0), ("flame2", 0.5, 110.0, 7.0), ("s5", 0.5, 90.0, 8.0)]

BOLT = [(26, 78), (20, 74), (12, 68), (4, 62), (2, 48), (8, 36), (16, 24), (30, 16), (50, 15), (54, 2), (80, 2), (84, 14), (84, 22), (96, 22), (96, 29), (90, 34), (78, 34), (74, 30), (68, 38), (56, 42), (48, 50), (48, 60), (54, 68), (64, 71), (68, 76), (62, 82.5), (48, 82.5), (32, 79)]
HEAD = [(11, 128), (11, 90), (16, 84), (17, 74), (26, 78), (32, 79), (48, 82.5), (62, 82.5), (68, 76), (64, 71), (54, 68), (48, 60), (52, 54), (62, 50), (99, 50), (112, 58), (124, 68), (134, 80), (138, 96), (138, 110), (132.5, 114), (131.5, 124), (124, 134), (113, 143), (98, 149), (92, 155), (54, 155), (44, 150), (36, 146), (26, 138)]
FEET = {
    "ff1": [(35, 240), (35, 214), (42, 206), (54, 210), (68, 218), (76, 226), (74, 234), (58, 240)],
    "f1": [(100, 240), (102, 228), (108, 221), (120, 219), (134, 220), (142, 228), (136, 244), (126, 255), (110, 254)],
    "f2": [(157, 240), (161, 226), (166, 217), (176, 213), (186, 214), (192, 226), (188, 240), (176, 246), (164, 246)],
    "f3": [(190, 224), (196, 211), (206, 206), (222, 207), (234, 212), (232, 222), (224, 229), (194, 229)],
}


def build_parts(src):
    trim(src, PICTURE)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    bolt = new("bolt", ["flame1", "flame2"]).reach(smooth_shape([(44, 72), (52, 62), (68, 64), (76, 76), (66, 88), (50, 86)]))
    bolt.take(src, BOLT)
    ff = new("ff1", ["ff1", "s1"]).reach(smooth_shape([(38, 214), (42, 200), (60, 198), (72, 208), (70, 224), (48, 226)]))
    ff.take(src, FEET["ff1"])
    parts.append(ff)
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5"])
    slab.reach(smooth_shape([(32, 176), (34, 140), (56, 118), (90, 108), (122, 112), (138, 134), (130, 170), (80, 186)]), smooth_shape([(46, 206), (120, 206), (190, 204), (218, 204), (214, 218), (176, 224), (120, 228), (58, 222)]))
    # Il dorso della palla, che si vede quando la testa si china: tondo e pulito, coi colori dei suoi bordi.
    slab.fill(smooth_shape([(30, 178), (32, 142), (54, 118), (90, 107), (124, 111), (142, 132), (136, 172), (82, 190)]), (156, 112, 34))
    slab.fill(smooth_shape([(64, 146), (84, 126), (112, 122), (132, 134), (132, 160), (104, 168), (72, 166)]), (196, 146, 48))
    slab.take(src, [(20, 130), (120, 100), (145, 106), (256, 122), (256, 226), (190, 236), (150, 236), (60, 232), (34, 226)], [HEAD] + list(FEET.values()))
    parts.append(slab)
    for name in ("f3", "f2", "f1"):
        foot = new(name, [name, "s1", "s2", "s3", "s4"])
        foot.take(src, FEET[name])
        parts.append(foot)
    head = new("head", ["leaf"])
    head.take(src, HEAD)
    parts += [head, bolt]
    for name, (cx, cy, rx, ry) in (("lid_far", (31, 104, 6.5, 9.5)), ("lid_near", (77.5, 112.5, 6.8, 10.0))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN_DARK)
        lid.fill(ellipse(cx, cy - 1.5, rx, ry * 0.86), SKIN)
        lid.stroke([(cx - rx * 1.05, cy + 1.5), (cx, cy + 2.2), (cx + rx * 1.05, cy + 1.5)], 3.2, INK)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(206, 228, x) * step(206, 190, y)
        rig_snail.slab_weights(w, MARKS, 1 - end)
        w.add("s5", end)
    elif part.name == "bolt":
        w.chain(part.bones, 4.0)
    elif part.name in FEET:
        down = step(*{"ff1": (208, 224), "f1": (220, 234), "f2": (214, 230), "f3": (206, 220)}[part.name], y)
        w.add(part.name, down)
        if len(part.bones) == 2:
            w.add("s1", 1 - down)
        else:
            rig_snail.slab_weights(w, MARKS, 1 - down)


def clips():
    return rig_worm_baby.clips(rig_worm_spine.Spine(sys.modules[__name__], front=(("s2", 0.7), ("s1", 0.3)), neck=()))
