"""Ricetta di Vetrolombro (lombrico, stadio 2): il lombrico coi tubi di vetro sulla schiena e il davanti gia' un po'
alzato. Si sforna con python3 tools/rig_bake.py vetrolombro."""

import sys

import numpy as np

import rig_snail
import rig_worm_glass
import rig_worm_spine
from rig_core import Part, cut, ellipse, smooth_shape, step
from rig_edges import smooth, trim

NAME = "lombrico_2"
PICTURE = "lombrico_2"
BLOCK = 1.0
INK = (2, 2, 2)
INK_MAX = 0.10
SPUR = 5.0
TIDY = True
SKIN, SKIN_DARK, EDGE = (240, 170, 48), (222, 132, 14), (120, 62, 8)
ROLES = rig_worm_spine.ROLES
LEGS = []
MARKS = (80, 122, 166, 202)

BONES = [
    ("body", None, (140, 216), (105, 206)),
    ("s2", "body", (143, 212), (108, 218)), ("s1", "s2", (106, 218), (64, 222)), ("s3", "body", (146, 212), (182, 212)), ("s4", "s3", (184, 210), (208, 210)), ("s5", "s4", (212, 208), (246, 206)),
    ("c1", "s1", (98, 210), (80, 178)), ("c2", "c1", (80, 178), (64, 148)),
    ("f1", None, (106, 232), (102, 246)), ("ff1", None, (66, 230), (60, 238)), ("f2", None, (150, 234), (148, 248)), ("g2", None, (181, 232), (182, 242)), ("f3", None, (208, 224), (208, 234)),
    ("leaf", "c2", (60, 152), (12, 158)),
    ("flame1", "leaf", (24, 130), (15, 112)), ("flame2", "flame1", (15, 112), (50, 88)),
    ("lid_far", "leaf", (12, 150), (12, 160)), ("lid_near", "leaf", (41, 151.5), (41, 162)),
    ("lid_ring1", "body", (143, 162), (143, 222)),
]
# Gli anelli nascosti fra collo e schiena: edges = i due orli dell'apertura (dietro e davanti), wide = quanto e' largo l'anello.
RINGS = {"bones": ["lid_ring1"], "edges": [(129, 163), (112, 158)], "from": 19.0, "wide": 32.0, "up": 6.0}
RING = [(127.2, 164.6), (129.4, 160.5), (147.2, 160.5), (152.5, 163.5), (154.8, 173.6), (161.6, 191.9), (164.3, 206.9), (161.9, 221.3), (154.5, 225.0), (141.9, 224.6), (130.3, 221.4), (127.6, 217.3), (132.0, 207.2), (134.0, 189.4), (133.2, 176.6)]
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
    smooth(trim(src, PICTURE), INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    bolt = new("bolt", ["flame1", "flame2"]).reach([(19, 126), (28, 126), (28, 140), (21, 140)])
    bolt.take(src, BOLT)
    ff = new("ff1", ["ff1", "s1"]).reach(smooth_shape([(57, 230), (60, 214), (72, 214), (80, 226), (74, 236)]))
    ff.take(src, FEET["ff1"])
    parts.append(ff)
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5", "c1", "c2"])
    slab.reach(smooth_shape([(26, 172), (24, 144), (40, 124), (62, 118), (78, 136), (74, 166), (56, 186), (36, 184)]), smooth_shape([(60, 214), (110, 212), (160, 218), (214, 214), (216, 226), (180, 234), (140, 236), (96, 232), (66, 230)]))
    # Il vetro e la pancia dietro la testa, che si vedono quando il collo si piega.
    slab.fill(smooth_shape([(38, 126), (56, 116), (76, 114), (78, 140), (76, 168), (62, 168), (44, 152)]), (240, 166, 44))
    slab.fill(smooth_shape([(22, 160), (34, 144), (48, 152), (62, 166), (74, 170), (70, 187), (48, 189), (32, 184)]), (108, 62, 26))
    slab.stroke([(44, 128), (62, 126), (78, 126)], 2.0, (196, 112, 26))
    slab.take_rest(src, [(0, 76), (256, 76), (256, 256), (0, 256)], [new("a", []).take(src, shape) for shape in [HEAD, BOLT] + list(FEET.values())])
    parts.append(slab)
    for name in ("f3", "g2", "f2", "f1"):
        foot = new(name, [name, "s1", "s2", "s3", "s4"])
        foot.take(src, FEET[name])
        parts.append(foot)
    for name in RINGS["bones"]:
        ring = new(name, [name])
        ring.under = cut(src, RING)
        parts.append(ring)
    head = new("head", ["leaf"])
    head.take(src, HEAD)
    parts += [bolt, head]
    for name, (cx, cy, rx, ry) in (("lid_far", (12, 155.5, 3.8, 5.6)), ("lid_near", (41, 157, 5.0, 6.2))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN_DARK)
        lid.fill(ellipse(cx, cy - 0.8, rx, ry * 0.86), SKIN)
        lid.stroke([(cx - rx * 1.05, cy + 1.4), (cx, cy + 1.9), (cx + rx * 1.05, cy + 1.4)], 2.2, (60, 30, 6))
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        # Il collo sale di sbieco: along = quanto un punto e' in su lungo il collo. Le scintille della schiena non sono sue.
        along = ((100 - x) * 44 + (214 - y) * 84) / 94.8
        neck = step(4, 34, along) * step(7, -7, x - np.interp(y, [138, 150, 170, 195, 215], [128, 121, 121, 116, 104]))
        high = step(38, 68, along)
        w.put("c1", neck * (1 - high)).put("c2", neck * high)
        end = step(208, 232, x) * (1 - neck)
        rig_snail.slab_weights(w, MARKS, (1 - neck) * (1 - end))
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


def clips():
    return rig_worm_glass.clips(rig_worm_spine.Spine(sys.modules[__name__], front=(("s2", 0.6), ("s1", 0.4)), neck=(("c1", 0.5), ("c2", 0.5))))
