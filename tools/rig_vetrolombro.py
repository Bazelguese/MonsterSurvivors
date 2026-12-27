"""Ricetta di Vetrolombro (lombrico, stadio 2): il lombrico coi tubi di vetro sulla schiena e il davanti gia' un po'
alzato. Si sforna con python3 tools/rig_bake.py vetrolombro."""

import rig_snail
import rig_worm
from rig_core import Part, ellipse, smooth_shape, step

NAME = "lombrico_2"
PICTURE = "lombrico_2"
BLOCK = 1.0
INK = (2, 2, 2)
INK_MAX = 0.10
SPUR = 5.0
TIDY = True
SKIN, SKIN_DARK, EDGE = (240, 170, 48), (222, 132, 14), (120, 62, 8)
ROLES = rig_worm.ROLES
LEGS = []
MARKS = (72, 118, 166, 202)

BONES = [
    ("body", None, (140, 216), (105, 206)),
    ("s1", "body", (72, 222), (48, 222)), ("s2", "body", (118, 222), (90, 222)), ("s3", "body", (166, 218), (136, 220)), ("s4", "body", (202, 214), (176, 216)), ("s5", "s4", (212, 208), (246, 206)),
    ("f1", None, (106, 232), (102, 246)), ("ff1", None, (66, 230), (60, 238)), ("f2", None, (150, 234), (148, 248)), ("g2", None, (181, 232), (182, 242)), ("f3", None, (208, 224), (208, 234)),
    ("leaf", "body", (74, 160), (12, 158)),
    ("flame1", "leaf", (24, 130), (15, 112)), ("flame2", "flame1", (15, 112), (50, 88)),
    ("lid_far", "leaf", (12, 150), (12, 160)), ("lid_near", "leaf", (41, 151.5), (41, 162)),
]
LOOSE = [("flame1", 0.25, 140.0, 9.0), ("flame2", 0.5, 110.0, 7.0), ("s5", 0.5, 90.0, 8.0)]

BOLT = [(14, 126), (10, 118), (5, 112), (10, 98), (22, 87), (33, 90), (42, 83), (55, 83), (56, 92), (46, 103), (36, 110), (28, 108), (24, 112), (26, 122), (26, 134), (23, 136), (18, 130)]
HEAD = [(1, 160), (4, 140), (12, 128), (18, 130), (23, 136), (26, 134), (26, 117), (40, 115), (50, 116), (58, 120), (65, 131), (67.5, 146), (65.5, 157), (58, 167), (47, 174), (36, 177), (30, 181), (18, 180), (8, 170)]
FEET = {
    "ff1": [(53, 244), (55, 226), (64, 223.5), (72, 228), (80, 234), (76, 243)],
    "f1": [(92, 250), (94, 230), (97, 219), (106, 214.5), (114, 220), (117, 232), (118, 240), (108, 250), (98, 253)],
    "f2": [(136, 240), (142, 230), (150, 226), (156, 230), (160, 244), (152, 256), (146, 252)],
    "g2": [(168, 238), (172, 230), (180, 225), (188, 228), (191, 246), (182, 249)],
    "f3": [(196, 234), (200, 222), (208, 218), (214, 221), (217, 240), (206, 241)],
}


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    bolt = new("bolt", ["flame1", "flame2"]).reach([(19, 126), (28, 126), (28, 140), (21, 140)])
    bolt.take(src, BOLT)
    ff = new("ff1", ["ff1", "s1"]).reach(smooth_shape([(57, 230), (60, 214), (72, 214), (80, 226), (74, 236)]))
    ff.take(src, FEET["ff1"])
    parts.append(ff)
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5"])
    slab.reach(smooth_shape([(26, 172), (24, 144), (40, 124), (62, 118), (78, 136), (74, 166), (56, 186), (36, 184)]), smooth_shape([(60, 214), (110, 212), (160, 218), (214, 214), (216, 226), (180, 234), (140, 236), (96, 232), (66, 230)]))
    slab.take_rest(src, [(0, 76), (256, 76), (256, 256), (0, 256)], [new("a", []).take(src, shape) for shape in [HEAD, BOLT] + list(FEET.values())])
    parts.append(slab)
    for name in ("f3", "g2", "f2", "f1"):
        foot = new(name, [name, "s1", "s2", "s3", "s4"])
        foot.take(src, FEET[name])
        parts.append(foot)
    head = new("head", ["leaf"])
    head.take(src, HEAD)
    parts += [bolt, head]
    for name, (cx, cy, rx, ry) in (("lid_far", (12, 155.5, 3.8, 5.6)), ("lid_near", (41, 157, 5.0, 6.2))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN_DARK)
        lid.fill(ellipse(cx, cy - 0.8, rx, ry * 0.86), SKIN)
        lid.stroke([(cx - rx * 0.9, cy + ry * 0.5), (cx, cy + ry * 0.9), (cx + rx * 0.9, cy + ry * 0.5)], 1.6, EDGE)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(208, 232, x)
        rig_snail.slab_weights(w, MARKS, 1 - end)
        w.add("s5", end)
    elif part.name == "bolt":
        w.chain(part.bones, 4.0)
    elif part.name in FEET:
        down = step(*{"ff1": (222, 234), "f1": (216, 232), "f2": (226, 238), "g2": (224, 236), "f3": (216, 228)}[part.name], y)
        w.add(part.name, down)
        if len(part.bones) == 2:
            w.add("s1", 1 - down)
        else:
            rig_snail.slab_weights(w, MARKS, 1 - down)


WORM = rig_worm.Worm(rig_worm.fire(), feet={"ff1": ("f1", 0.12), "g2": ("f2", 0.14)}, look=0.45, reach=14.0, low=0.6, wilt=(-14.0, 0.0, 0.0), sway=4.0, stride=24.0, gallop=(0.36, 0.17, 64.0, 13.0), chin=(66.0, 56.0))


def clips():
    return rig_worm.slump(rig_worm.clips(WORM))
