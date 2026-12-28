"""Ricetta di Folgoverme (lombrico, stadio 3): il verme di vetro col davanti ritto come una colonna. La colonna si
piega un anello dopo l'altro: ondeggia, frusta, e quando cade si stende in avanti. Si sforna con python3 tools/rig_bake.py folgoverme."""

import sys

import numpy as np

import rig_snail
import rig_worm_spine
import rig_worm_tower
from rig_core import Part, cut, ellipse, smooth_shape, step
from rig_edges import smooth, trim

NAME = "lombrico_3"
PICTURE = "lombrico_3"
CRUMBS = 1      # granelli di un pixel, staccati
BLOCK = 1.0
INK = (2, 34, 44)
INK_MAX = 0.19
INK_REACH = 9.0
SPUR = 5.0
TIDY = True
SKIN, SKIN_DARK, EDGE = (254, 218, 150), (236, 192, 122), (120, 44, 14)
ROLES = rig_worm_spine.ROLES
LEGS = []
MARKS = (84, 124, 160, 194)

BONES = [
    ("body", None, (140, 216), (105, 206)),
    ("s2", "body", (143, 214), (110, 220)), ("s1", "s2", (108, 220), (66, 224)), ("s3", "body", (144, 214), (178, 214)), ("s4", "s3", (178, 214), (204, 212)), ("s5", "s4", (206, 211), (236, 208)),
    ("c1", "s1", (92, 206), (88, 160)), ("c2", "c1", (88, 160), (90, 114)), ("c3", "c2", (90, 114), (86, 64)),
    ("f1", None, (102, 232), (98, 248)), ("ff1", None, (64, 230), (60, 238)), ("f2", None, (141, 234), (144, 250)), ("g2", None, (173, 230), (176, 244)), ("f3", None, (200, 226), (202, 238)),
    ("leaf", "c3", (76, 64), (20, 62)),
    ("flame1", "leaf", (36, 46), (28, 24)), ("flame2", "flame1", (28, 24), (62, 7)),
    ("lid_far", "leaf", (25.5, 58), (25.5, 68)), ("lid_near", "leaf", (53, 58), (53, 69)),
    ("lid_ring1", "body", (164, 163), (164, 220)), ("lid_ring2", "body", (164, 163), (164, 220)),
]
# Gli anelli nascosti fra colonna e schiena: edges = i due orli dell'apertura (dietro e davanti), wide = quanto e' largo l'anello.
RINGS = {"bones": ["lid_ring1", "lid_ring2"], "edges": [(128, 166), (112, 168)], "from": 22.0, "wide": 31.0, "up": 8.0}
RING = [(142.0, 165.8), (146.2, 160.5), (172.5, 160.5), (175.7, 166.6), (178.1, 176.9), (182.6, 192.0), (183.3, 204.9), (182.0, 215.3), (174.6, 220.5), (164.0, 222.1), (154.5, 220.5), (153.4, 215.5), (154.5, 203.3), (152.4, 190.9), (148.8, 180.0), (144.9, 172.9)]
LOOSE = [("flame1", 0.25, 140.0, 9.0), ("flame2", 0.5, 110.0, 7.0), ("s5", 0.5, 90.0, 8.0), ("leaf", 0.12, 150.0, 11.0)]

BOLT = [(35, 48), (32, 38), (26, 31), (21, 28), (22, 20), (36, 7), (43, 3), (50, 9), (56, 3), (67, 3), (67, 10), (57, 19), (49, 24), (43, 21.5), (40, 26), (40, 34), (39.5, 47)]
HEAD = [(13, 72), (15, 60), (21, 50), (28, 43), (32, 39), (35, 48), (39.5, 47), (40, 35), (52, 33), (62, 34.5), (71, 41), (76, 52), (76.5, 66), (74.5, 77), (70, 80), (62, 85), (54, 88), (44, 88), (30, 85), (20, 80)]
FEET = {
    "ff1": [(53, 244), (56, 226), (62, 223), (70, 230), (77, 234), (74, 243)],
    "f1": [(88, 250), (91, 234), (91, 222), (102, 216), (112, 220), (115, 232), (112, 243), (100, 254)],
    "f2": [(126, 240), (132, 230), (140, 226), (147, 230), (150, 248), (144, 256), (136, 250)],
    "g2": [(160, 240), (166, 230), (174, 226), (181, 230), (182, 246), (176, 251)],
    "f3": [(186, 233), (192, 224), (200, 222), (205, 228), (206, 241), (197, 242)],
}


def build_parts(src):
    smooth(trim(src, PICTURE), INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    bolt = new("bolt", ["flame1", "flame2"]).reach([(33, 42), (40, 42), (41, 56), (35, 56)])
    bolt.take(src, BOLT)
    ff = new("ff1", ["ff1", "s1"]).reach(smooth_shape([(57, 230), (60, 214), (72, 214), (80, 226), (74, 236)]))
    ff.take(src, FEET["ff1"])
    parts.append(ff)
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5", "c1", "c2", "c3"])
    slab.reach(smooth_shape([(46, 86), (43, 66), (50, 46), (66, 36), (82, 40), (86, 66), (76, 90), (58, 96)]), smooth_shape([(60, 214), (110, 212), (160, 216), (200, 214), (204, 226), (170, 232), (136, 236), (96, 232), (66, 230)]))
    # Il vetro e la pancia dietro la testa, che si vedono quando il collo si piega.
    slab.fill(smooth_shape([(50, 48), (62, 36), (84, 34), (88, 60), (84, 82), (72, 82), (60, 70), (52, 58)]), (254, 218, 150))
    slab.fill(smooth_shape([(43, 80), (46, 62), (54, 62), (62, 72), (72, 82), (84, 84), (80, 98), (58, 101), (48, 94)]), (112, 70, 20))
    slab.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [new("a", []).take(src, shape) for shape in [HEAD, BOLT] + list(FEET.values())])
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
    for name, (cx, cy, rx, ry) in (("lid_far", (25.5, 63.5, 3.6, 5.4)), ("lid_near", (53, 64, 6.6, 6.0))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN_DARK)
        lid.fill(ellipse(cx, cy - 0.8, rx, ry * 0.86), SKIN)
        lid.stroke([(cx - rx * 1.05, cy + 1.2), (cx, cy + 1.7), (cx + rx * 1.05, cy + 1.2)], 2.2, (70, 34, 14))
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        # La colonna finisce dove comincia la schiena; le scintille della schiena non sono sue.
        edge = np.interp(y, [132, 146, 152, 166, 200, 220], [175, 150, 128, 120, 116, 100])
        tall = step(218, 176, y) * step(5, -5, x - edge)
        high = [step(174, 146, y), step(130, 98, y)]
        w.put("c1", tall * (1 - high[0])).put("c2", tall * high[0] * (1 - high[1])).put("c3", tall * high[1])
        end = step(200, 224, x) * (1 - tall)
        rig_snail.slab_weights(w, MARKS, (1 - tall) * (1 - end))
        w.add("s5", end)
    elif part.name == "bolt":
        w.chain(part.bones, 4.0)
    elif part.name in FEET:
        down = step(*{"ff1": (222, 234), "f1": (216, 232), "f2": (226, 238), "g2": (224, 236), "f3": (218, 230)}[part.name], y)
        w.add(part.name, down)
        if len(part.bones) == 2:
            w.add("s1", 1 - down)
        else:
            rig_snail.slab_weights(w, MARKS, 1 - down)


def clips():
    return rig_worm_tower.clips(rig_worm_spine.Spine(sys.modules[__name__], front=(("s2", 0.6), ("s1", 0.4)), neck=(("c1", 0.36), ("c2", 0.34), ("c3", 0.30)), lag=0.045))
