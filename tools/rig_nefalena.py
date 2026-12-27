"""Ricetta di Nefalena (falena, stadio 3): l'uomo-falena, alto e sottile, con le ali di fuoco che si aprono e si
chiudono piano. Sta in piedi: attacca con le braccia, corre con le ali dietro. Si sforna con python3 tools/rig_bake.py nefalena."""

import numpy as np

import rig_biped
import rig_wings
from rig_core import Part, ellipse, smooth_shape, step, wipe
from rig_moves import RATE

NAME = "falena_3"
PICTURE = "falena_3"
BLOCK = 2.0
INK = (20, 24, 2)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
SKIN, SKIN_DARK = (88, 72, 90), (52, 44, 60)
ROLES = rig_biped.ROLES

BONES = [
    ("body", None, (96, 164), (96, 142)),
    ("chest", "body", (96, 142), (92, 104)),
    ("head", "chest", (90, 97), (88, 60)),
    ("ear_far", "head", (75, 58), (42, 34)),
    ("ear_near", "head", (96, 58), (134, 32)),
    ("lid_far", "head", (70, 67), (70, 92)),
    ("lid_near", "head", (94, 66), (94, 93)),
    ("wr1", "chest", (120, 122), (170, 116)), ("wr2", "wr1", (170, 116), (236, 90)),
    ("wl1", "chest", (70, 120), (44, 118)), ("wl2", "wl1", (44, 118), (14, 84)),
    ("an1", "chest", (126, 110), (133, 150)), ("an2", "an1", (133, 150), (132, 188)), ("an3", "an2", (132, 188), (146, 208)),
    ("af1", "chest", (71, 118), (68, 156)), ("af2", "af1", (68, 156), (62, 188)), ("af3", "af2", (62, 188), (64, 210)),
    ("hn1", "body", (105, 164), (113, 202)), ("hn2", "hn1", (113, 202), (122, 238)), ("hn3", "hn2", (122, 238), (118, 252)),
    ("hf1", "body", (88, 164), (86, 204)), ("hf2", "hf1", (86, 204), (88, 236)), ("hf3", "hf2", (88, 236), (74, 244)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.45, 130.0, 9.0), ("ear_far", 0.45, 130.0, 9.0), ("wr2", 0.3, 90.0, 8.0), ("wl2", 0.3, 90.0, 8.0), ("wr1", 0.12, 130.0, 10.0), ("wl1", 0.12, 130.0, 10.0)]

WING_L = [(0, 50), (22, 50), (32, 66), (28, 56), (50, 58), (50, 80), (64, 88), (60, 98), (56, 112), (64, 122), (68, 132), (68, 142), (84, 144), (86, 168), (72, 174), (40, 174), (20, 152), (6, 120), (0, 100)]
WING_R = [(106, 140), (112, 132), (124, 140), (124, 118), (128, 108), (142, 96), (156, 78), (172, 66), (184, 66), (188, 78), (192, 58), (212, 48), (224, 52), (220, 74), (234, 76), (236, 64), (256, 58), (256, 74), (250, 100), (242, 134), (212, 148), (196, 164), (168, 176), (140, 178), (124, 172), (108, 158)]
ARM_FAR = [(64, 128), (66, 122), (78, 130), (80, 146), (75, 162), (71, 176), (71, 198), (72, 208), (66, 213), (57, 210), (52, 196), (54, 178), (59, 162), (64, 146)]
ARM_NEAR = [(110, 114), (122, 108), (132, 122), (139, 132), (140, 148), (146, 151), (145, 162), (142, 178), (139, 192), (149, 198), (153, 206), (148, 215), (136, 215), (128, 204), (125, 188), (122, 168), (121, 150), (114, 132)]
LEG_FAR = [(79, 156), (94, 160), (97, 180), (92, 192), (90, 204), (97, 210), (94, 230), (98, 238), (92, 246), (74, 248), (72, 240), (82, 233), (82, 206), (78, 190)]
LEG_NEAR = [(96, 178), (99, 160), (109, 156), (116, 176), (123, 196), (128, 218), (126, 234), (133, 248), (128, 256), (118, 253), (115, 238), (112, 224), (107, 204), (101, 188)]
COLLAR = [(50, 114), (54, 98), (60, 90), (68, 89), (74, 96), (90, 99), (104, 94), (112, 80), (128, 78), (136, 92), (146, 91), (141, 105), (130, 111), (118, 113), (112, 124), (100, 128), (82, 140), (74, 128), (62, 125)]
HEAD = [(62, 78), (65, 65), (73, 57.5), (86, 53.5), (103, 55.5), (112, 66), (114, 78), (107, 91), (94, 99), (79, 97.5), (67, 91.5), (63, 86)]
ANT_FAR = [(22, 28), (44, 22), (66, 28), (75, 44), (80, 57), (72, 61), (66, 54), (50, 55), (36, 46), (24, 40)]
ANT_NEAR = [(92, 58), (93, 44), (102, 30), (126, 19), (138, 28), (148, 32), (148, 42), (132, 53), (116, 57), (104, 58), (98, 61)]


def dark(rgb):
    """La pelle, senza il fuoco e il lilla delle ali che le stanno dietro."""
    return (rgb.max(-1) < 0.47) & (rgb[..., 0] < rgb[..., 2] + 0.06)


def build_parts(src):
    wipe(src, [(58, 84), (69, 84), (69, 95), (58, 95)], [(48, 86), (55, 86), (55, 91), (48, 91)], [(4, 92), (12, 92), (12, 99), (4, 99)], [(40, 160), (50, 160), (50, 170), (40, 170)], [(186, 157), (194, 157), (194, 164), (186, 164)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    for name, bones, shape, root in (("wing_r", ["wr1", "wr2"], WING_R, [(104, 142), (108, 112), (126, 100), (142, 112), (142, 160), (118, 164)]), ("wing_l", ["wl1", "wl2"], WING_L, [(52, 104), (72, 102), (88, 118), (97, 138), (95, 156), (86, 166), (72, 158), (56, 130)])):
        wing = new(name, bones).reach(smooth_shape(root), like=lambda c: ~dark(c) & (c.max(-1) > 0.3))
        wing.take_like(src, shape, lambda c: ~dark(c))
        parts.append(wing)
    af = new("arm_far", ["af1", "af2", "af3"]).reach(smooth_shape([(64, 134), (62, 116), (72, 106), (82, 116), (80, 136), (72, 146)]))
    af.take_like(src, ARM_FAR, dark)
    parts.append(af)
    hf = new("leg_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(80, 170), (80, 154), (90, 146), (98, 156), (96, 174), (88, 182)]))
    hf.take_like(src, LEG_FAR, dark)
    parts.append(hf)
    torso = new("torso", ["body", "chest"])
    torso.reach(smooth_shape([(76, 134), (74, 112), (92, 100), (116, 106), (118, 126), (112, 148), (110, 168), (96, 178), (84, 168), (80, 150)]))
    torso.take_rest(src, [(66, 112), (124, 106), (116, 142), (110, 150), (111, 160), (99, 160), (97, 180), (94, 160), (80, 156), (78, 134)], parts)
    parts.append(torso)
    hn = new("leg_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(98, 172), (98, 156), (106, 146), (114, 156), (116, 176), (106, 184)]))
    hn.take(src, LEG_NEAR)
    parts.append(hn)
    an = new("arm_near", ["an1", "an2", "an3"]).reach(smooth_shape([(116, 118), (118, 100), (128, 94), (138, 104), (140, 128), (128, 136)]))
    an.take_like(src, ARM_NEAR, dark)
    parts.append(an)
    collar = new("collar", ["chest"]).reach(smooth_shape([(66, 96), (72, 80), (90, 72), (110, 78), (114, 96), (96, 112), (76, 108)]))
    collar.take_like(src, COLLAR, lambda c: (c[..., 0] < c[..., 2] + 0.06))
    parts.append(collar)
    for name, bone, shape in (("ant_far", "ear_far", ANT_FAR), ("ant_near", "ear_near", ANT_NEAR)):
        ant = new(name, [bone])
        ant.take(src, shape)
        parts.append(ant)
    head = new("head", ["head"])
    head.take(src, HEAD)
    parts.append(head)
    for name, (cx, cy, rx, ry) in (("lid_far", (70, 80, 6, 13)), ("lid_near", (94, 80, 11, 13.5))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN_DARK)
        lid.fill(ellipse(cx, cy - 2, rx * 0.94, ry * 0.86), SKIN)
        lid.stroke(ellipse(cx, cy, rx, ry, 20, 0.12 * np.pi, 0.88 * np.pi), 2.0)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "torso":
        up = step(162, 130, y)
        w.put("chest", up).put("body", 1 - up)
    elif part.name.startswith("wing"):
        w.chain(part.bones, 8.0)
    elif part.name.startswith("arm"):
        w.chain(part.bones, 4.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


BODY = rig_biped.Biped(hip=88.0, thick=22.0, walk=(1.0, 46.0, 13.0, 3.0, 0.6), run=(0.52, 70.0, 26.0, 12.0, 0.42), gallop=(0.42, 74.0, 34.0, 22.0, 0.27, 16.0),
                       gains={"an3.giro": 0.6, "af3.giro": 0.6, "chest.lungo": 0.6}, kneel=0.48, lying={"wl1.giro": -52.0, "wl2.giro": -14.0, "wr1.giro": -34.0, "wr2.giro": -10.0})
WINGS = [("wr1", 9.0, 0.0, 0.10), ("wr2", 12.0, 0.06, 0.14), ("wl1", -9.0, 0.02, 0.10), ("wl2", -12.0, 0.08, 0.14)]


def clips():
    made = rig_wings.flap(rig_biped.clips(BODY), WINGS, round_={"fermo": (1, 0.55, -0.1), "cammina": (1, 0.5, 0.0), "corre": (1, 0.7, 0.0), "galoppa": (1, 0.9, 0.0)})
    # Sono di fuoco: la punta trema sempre un po'.
    for clip in made.values():
        n = int(round(clip["seconds"] * RATE)) + 1
        phase = 2 * np.pi * max(round(clip["seconds"] * 2.6), 1) * np.linspace(0, 1, n)
        for bone, shift in (("wr2", 0.0), ("wl2", 2.0)):
            clip["tracks"][f"{bone}.largo"] = 0.05 * np.sin(phase + shift)
            clip["tracks"][f"{bone}.giro"] = clip["tracks"][f"{bone}.giro"] + 1.6 * np.sin(phase + shift + 1.0)
    return made
