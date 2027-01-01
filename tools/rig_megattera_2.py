"""Ricetta della megattera, stadio 2: la danzatrice delle correnti. Dalla testa alla coda e' un pezzo solo su una spina di cinque ossa; la
gola a pieghe si gonfia in due punti, uno dopo l'altro; le due pinne grandi sono nastri che finiscono in un ricciolo d'acqua. Si sforna con
python3 tools/rig_bake.py megattera_2."""

import sys

import numpy as np

import rig_moves
import rig_whale
import rig_whale_dancer
from rig_core import Part, aside_bones, smooth_shape, step
from rig_dots import sweep
from rig_float import Float

NAME = "megattera_2"
PICTURE = "megattera_2"
BLOCK = 2.0
INK = (0, 0, 0)
FLOATS = True
CRUMBS = 6
ROLES = rig_moves.ROLES
BLUE, DARK, NIGHT = (52, 108, 200), (43, 85, 150), (36, 62, 108)
CREAM, SHADE = (236, 230, 214), (164, 148, 184)

SPINE = rig_whale.Ribbon([(34, 72), (80, 78), (122, 100), (143, 132), (150, 165), (149, 198), (138, 227), (112, 243), (82, 243), (62, 240)], [20, 28, 34, 34, 30, 26, 22, 14, 12, 12],
                         ["head", "neck", "body", "tail1", "tail2", "tail3"], [0, 2.2, 3.2, 5, 6.1, 7.1], soft=1.3)
NEAR = rig_whale.Ribbon([(134, 110), (152, 114), (175, 129), (200, 137), (222, 131), (237, 113), (236, 95), (224, 84), (211, 87), (207, 97), (213, 104), (220, 102)],
                        [12, 13, 23, 25, 21, 10, 9, 8, 7, 5.5, 4.5, 4], ["fin1", "fin2", "fin3", "fin4", "fin5", "fin6"], [0, 2.2, 4, 5.5, 7, 8.6])
FAR = rig_whale.Ribbon([(94, 134), (78, 133), (57, 149), (37, 159), (19, 153), (12, 140), (12.5, 126), (20, 115.5), (29, 113), (37, 121), (35, 132), (28, 134)],
                       [15, 16, 26, 20, 14, 9, 8, 6.5, 6, 5, 4.5, 4], ["far1", "far2", "far3", "far4", "far5", "far6"], [0, 2.2, 3.9, 5.6, 7, 8.8])

WATER = {"slash": (180, 120), "ring": (128, 128)}      # dove sta il perno di ogni effetto nel foglio
ASIDE = tuple(WATER)      # i loro punti, da fermi, stanno fuori dal foglio (rig_core)
BONES = [
    ("body", None, (150, 166), (145, 134)),
    ("neck", "body", (145, 134), (124, 100)), ("head", "neck", (124, 100), (34, 72)),
    ("crest1", "head", (59, 60), (69, 39)), ("crest2", "crest1", (69, 39), (92, 37)),
    ("jaw", "head", (112, 98), (34, 78)), ("gula1", "neck", (98, 104), (66, 122)), ("gula2", "body", (128, 146), (100, 160)),
    ("lid_near", "head", (100, 81), (100, 92)),
    ("tail1", "body", (149, 198), (138, 227)), ("tail2", "tail1", (138, 227), (112, 243)), ("tail3", "tail2", (112, 243), (80, 242)),
    ("fluke1", "tail3", (76, 236), (30, 212)), ("fluke2", "tail3", (84, 234), (72, 207)),
    ("pec1", "body", (168, 174), (184, 214)), ("pec2", "body", (128, 188), (109, 212)),
    *NEAR.bones("neck"), *FAR.bones("neck"),
    *aside_bones(WATER),
]
LEGS = []
LOOSE = [("crest2", 0.1, 150.0, 9.0), ("tail3", 0.04, 140.0, 12.0), ("fluke1", 0.08, 140.0, 10.0), ("fluke2", 0.1, 140.0, 9.0), ("pec1", 0.08, 140.0, 10.0), ("pec2", 0.08, 140.0, 10.0),
         ("fin3", 0.03, 130.0, 12.0), ("fin5", 0.06, 120.0, 10.0), ("fin6", 0.08, 120.0, 9.0), ("far3", 0.03, 130.0, 12.0), ("far5", 0.06, 120.0, 10.0), ("far6", 0.08, 120.0, 9.0)]

THROAT = [(30, 82), (32, 70), (40, 68), (49, 68.6), (56, 74), (64, 78.5), (76, 81), (84, 86), (90, 94), (100, 98), (107, 101), (116, 113), (126, 126), (132, 134), (138, 141), (142, 155), (144, 163), (143, 176), (137, 190), (134, 200.6), (130, 199),
          (126, 180), (118, 172), (80, 144), (68, 118), (50, 92), (30, 86)]
EYE = [(87, 80), (112, 80), (112, 84), (108.6, 88), (104, 92), (95, 92), (90, 88.4)]

spots = rig_whale.Spots(sys.modules[__name__])


def build_parts(src):
    rig_whale.seal(src, zones=[[(0, 144), (256, 144), (256, 256), (0, 256)], [(30, 60), (160, 60), (160, 150), (60, 150)], [(238, 98), (256, 98), (256, 150), (238, 150)], [(3, 118), (13, 110), (13, 146), (3, 146)]])
    rig_whale.islands(src)
    rig_whale.trim(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    near, near_tip = new("fin_a", NEAR.names + ["neck", "body"]), new("fin_b", NEAR.names)
    near.take(src, [(125, 109.6), (130, 104), (140, 101.6), (153, 98.6), (166, 98), (200, 108), (222, 108), (222, 60), (256, 60), (256, 170), (176, 170), (176, 158.6), (172, 155), (164, 138), (157, 128.6), (147, 124.6), (135, 119)])
    near_tip.reach(NEAR.shape(6.4, 8, 0), shade=1.0, line=2.8, grow=0.0).take(src, [(222, 60), (222, 108), (200, 112), (190, 100), (200, 66)])
    far, far_tip = new("far_a", FAR.names + ["neck"]), new("far_b", FAR.names)
    far.reach(FAR.shape(0, 2.6, 0), shade=1.0, line=2.8)
    far.take(src, [(66, 119), (70, 124), (80, 137), (84, 142), (78, 150), (62, 186), (0, 186), (0, 100), (27, 100), (27, 122), (22, 125), (22, 138), (44, 138), (52, 122)])
    far_tip.reach(FAR.shape(7.2, 8.6, 0), shade=1.0, line=2.8, grow=0.0).take(src, [(27, 100), (48, 100), (48, 137), (22, 138), (22, 125), (27, 122)])
    pec1 = new("pec_near", ["pec1", "body"]).reach([(166, 163), (176, 168), (176, 198), (164, 190)], shade=1.0, outlined=False)
    pec1.take(src, [(167, 164), (177, 167.6), (192, 186), (194, 224), (176, 222), (176, 206), (169.6, 200.6), (168, 190), (165, 183)])
    pec2 = new("pec_far", ["pec2", "body"]).reach([(118, 182), (136, 178), (142, 196), (128, 204), (118, 202)], shade=1.0, line=2.8)
    pec2.take(src, [(119, 180), (124.6, 183), (125.4, 201), (123, 205), (104, 220), (100, 200)])
    fl2 = new("fluke_far", ["fluke2", "tail3"]).reach([(68, 224), (92, 238), (92, 248), (74, 244)], shade=1.0, outlined=False)
    fl2.take(src, [(66, 200), (96, 200), (94, 238), (90, 238.6), (80, 233), (72, 226), (66, 221)])
    fl1 = new("fluke_near", ["fluke1", "tail3"]).reach([(64, 222), (80, 230), (90, 240), (84, 249), (70, 247)], shade=1.0, outlined=False)
    fl1.take(src, [(24, 200), (52, 206), (66, 219.6), (68.6, 228), (74, 237), (81, 247), (80, 250), (24, 250)])
    throat = new("throat", ["gula1", "gula2", "jaw"] + SPINE.names[:4])
    throat.reach(smooth_shape([(36, 66), (60, 64), (92, 78), (118, 98), (138, 126), (150, 156), (148, 184), (134, 200), (124, 184), (84, 140), (50, 92)]), shade=1.0, line=3.0, exact=True)
    throat.fill([(20, 50), (160, 50), (160, 130), (128, 150), (60, 100), (20, 100)], CREAM).fill([(124, 126), (170, 126), (170, 210), (120, 210), (120, 150)], SHADE)
    rig_whale.only_inside(throat).take(src, THROAT)
    trunk = new("trunk", SPINE.names + ["crest1", "crest2"])
    trunk.reach([(122, 98), (150, 94), (160, 104), (170, 124), (177, 146), (178, 166), (174, 186), (170, 204), (150, 200)], shade=1.0, line=3.2)
    trunk.fill([(100, 80), (190, 80), (190, 150), (100, 150)], BLUE).fill([(100, 128), (190, 128), (190, 210), (100, 210)], DARK)
    trunk.reach([(118, 178), (130, 176), (132, 204), (122, 206)])
    rig_whale.only_inside(trunk)
    trunk.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [near, near_tip, far, far_tip, pec1, pec2, fl1, fl2, throat])
    maw = new("show_maw", ["head", "jaw"]).fill(smooth_shape([(38, 70), (60, 72), (92, 84), (114, 100), (98, 106), (64, 96), (42, 82)]), (62, 30, 56))
    baleen = new("show_baleen", ["head"])
    for k in range(12):
        x = 46 + 4.6 * k
        y = 72 + 0.36 * (x - 46)
        baleen.fill([(x, y - 6), (x + 4.6, y - 5), (x + 4.4, y + 11 + 3 * np.sin(k / 11 * np.pi)), (x + 1.6, y + 11 + 3 * np.sin(k / 11 * np.pi))], CREAM if k % 2 else SHADE)
    lid = rig_whale.flat_lid(new("lid_near", ["lid_near"]), EYE, (86.6, 87.4), (60, 114, 208), (56, 107, 202), ink=2.2)
    slash = rig_whale_dancer.paint_slash(Part("show_slash", ["slash"], BLOCK / 2, INK), WATER["slash"])
    ring = rig_whale_dancer.paint_ring(Part("show_ring", ["ring"], BLOCK / 2, INK), WATER["ring"])
    parts = [slash, ring, far_tip, far, pec2, fl2, maw, baleen, throat, trunk, lid, fl1, pec1, near_tip, near]
    sweep(src, parts)
    spots.take(parts, src)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "fin_a":
        NEAR.weigh(w, 0, 7.8, "neck", 1 - step(126, 154, x + 0.35 * (y - 110)))
        rig_whale.soften(w)
    elif part.name == "fin_b":
        NEAR.weigh(w, 5.8, 11)
    elif part.name == "far_a":
        FAR.weigh(w, 0, 8.4)
        rig_whale.soften(w, 5.5)
    elif part.name == "far_b":
        FAR.weigh(w, 6.6, 11)
    elif part.name == "pec_near":
        k = step(160, 180, 0.35 * (x - 168) + y - 6)
        w.put("pec1", k).put("body", 1 - k)
    elif part.name == "pec_far":
        k = step(134, 120, x)
        w.put("pec2", k).put("body", 1 - k)
    elif part.name == "fluke_near":
        k = step(84, 66, x)
        w.put("fluke1", k).put("tail3", 1 - k)
    elif part.name == "fluke_far":
        k = step(242, 226, y)
        w.put("fluke2", k).put("tail3", 1 - k)
    elif part.name == "show_maw":
        k = step(-6, 10, y - (74 + 0.4 * (x - 40)))
        w.put("jaw", k).put("head", 1 - k)
    elif part.name == "throat":
        SPINE.weigh(w, 0, 6)
        # Quanto si e' scesi lungo la gola (0 = mento, 1 = punta) e quanto si e' lontani dal labbro.
        s = np.clip(((x - 40) * 0.6 + (y - 72) * 0.8) / 158.0, 0, 1)
        out = step(0, 26, (y - 72) * 0.6 - (x - 40) * 0.8 + 26 + 22 * s)
        jaw = step(0.36, 0.12, s)
        g1, g2 = step(0.12, 0.36, s) * step(0.7, 0.44, s) * out, step(0.44, 0.7, s) * step(0.98, 0.78, s) * out
        rig_whale.leave_room(w, {"jaw": jaw, "gula1": g1 * (1 - jaw), "gula2": g2 * (1 - jaw)})
    elif part.name == "trunk":
        SPINE.weigh(w, 0, 9)
        c1 = step(60, 51, y) * step(110, 96, x) * np.where((x > 63) & (y > 52.5), 0.0, 1.0)
        c2 = c1 * step(60, 76, x + 0.3 * (44 - y))
        rig_whale.leave_room(w, {"crest1": c1 - c2, "crest2": c2})


def clips():
    return rig_whale_dancer.clips(Float(BONES, hip=(150, 200), shoulder=(110, 120), middle=(146, 160)), BONES, spots)
