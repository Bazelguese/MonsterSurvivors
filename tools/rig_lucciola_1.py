"""Ricetta della lucciola, stadio 1: un coleottero tondo e nero con una lampadina al posto della pancia. Le elitre sono il suo coperchio:
sotto, la lampadina e' intera. Si sforna con python3 tools/rig_bake.py lucciola_1."""

import numpy as np

import rig_bug
import rig_dots
import rig_firefly
import rig_firefly_baby
import rig_float
import rig_moves
import rig_spines
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "lucciola_1"
PICTURE = "lucciola_1"
BLOCK = 1.0
INK = (34, 26, 1)
INK_MAX = 0.16
SPUR = 4.5
TIDY = True
NAVY, GREY, GOLD, BULB = (42, 45, 55), (78, 72, 80), (184, 164, 62), (255, 251, 57)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (150, 214), (150, 170)),
    ("lamp", "body", (132, 178), (206, 160)),
    *rig_firefly.bones("lamp", (132, 178), (206, 160)),
    ("shellf", "body", (106, 116), (200, 96)),
    ("shell", "body", (112, 120), (216, 130)),
    ("head", "body", (108, 162), (40, 170)),
    ("ear_far", "head", (30, 118), (18, 88)), ("ear_far2", "ear_far", (18, 88), (30, 52)),
    ("ear_near", "head", (74, 132), (77, 96)), ("ear_near2", "ear_near", (77, 96), (96, 62)),
    ("lid_near", "head", (70, 145), (70, 184)), ("lid_far", "head", (14, 143), (14, 171)),
    ("k1", "body", (122, 206), (150, 206)), ("k2", "body", (178, 202), (204, 198)),
    ("fn1", "body", (102, 205), (105, 222)), ("fn2", "fn1", (105, 222), (99, 239)), ("fn3", "fn2", (99, 239), (82, 246)),
    ("mn1", "body", (163, 208), (169, 223)), ("mn2", "mn1", (169, 223), (170, 238)), ("mn3", "mn2", (170, 238), (186, 243)),
    ("hn1", "body", (217, 200), (224, 211)), ("hn2", "hn1", (224, 211), (229, 221)), ("hn3", "hn2", (229, 221), (244, 225)),
    ("ff1", "body", (58, 188), (52, 205)), ("ff2", "ff1", (52, 205), (44, 221)), ("ff3", "ff2", (44, 221), (26, 227)),
]
RAYS = [("ray1", (232, 114), (241, 101)), ("ray2", (238, 138), (252, 132)), ("ray3", (238, 168), (252, 171)), ("ray4", (228, 194), (241, 205)), ("ray5", (210, 96), (216, 78))]
BONES += [(name, "lamp", a, b) for name, a, b in RAYS]
LEGS = [("fn1", "fn2", "fn3", -1), ("mn1", "mn2", "mn3", -1), ("hn1", "hn2", "hn3", 1), ("ff1", "ff2", "ff3", -1)]
LOOSE = [("ear_near", 0.25, 150.0, 10.0), ("ear_near2", 0.45, 110.0, 8.0), ("ear_far", 0.25, 150.0, 10.0), ("ear_far2", 0.45, 110.0, 8.0), ("k1", 0.5, 90.0, 7.0), ("k2", 0.5, 90.0, 7.0)]

EAR_NEAR = [(69, 112), (68.5, 84), (74, 69), (86, 58), (102, 57), (108, 64), (107, 76), (97, 90), (84, 101), (81, 118), (78, 130), (73, 133), (69, 131)]
EAR_FAR = [(4, 92), (5, 66), (22, 50), (42, 49), (43, 66), (31, 88), (27, 100), (31, 114), (30, 120), (24, 116)]
HEAD = [(34, 109), (60, 103), (68.6, 102), (69, 132), (74, 134), (79, 131), (82, 114), (83, 103), (92, 102), (105, 110), (116, 126), (118, 150), (112, 170), (100, 183), (88, 191), (70, 199), (50, 202), (32, 200), (16, 184), (12, 176), (4, 170), (4, 150), (12, 141), (20, 136), (23, 122), (28, 119)]
SHELL = [(109, 114), (124, 106), (140, 98.6), (160, 94), (180, 94), (194, 97.5), (207, 99), (218, 106), (224, 116), (224, 132), (219, 147), (206, 161), (190, 171), (170, 178.5), (150, 180), (128, 178.5), (114, 172), (113, 165), (118, 150), (119, 135), (115, 122)]
SHELL_FAR = [(90, 100), (100, 91), (112, 85), (140, 81), (162, 81), (182, 85), (200, 93), (203, 98), (194, 97), (180, 93), (160, 93), (140, 97.4), (124, 105), (110, 113), (103, 109), (95, 104)]
LAMP = [(110, 171), (125, 179), (150, 181), (175, 179), (200, 167), (216, 152), (223, 134), (224, 112), (232, 112), (251, 136), (251, 176), (238, 198), (222, 196), (208, 190), (201, 203), (190, 206), (172, 208), (168, 202), (140, 205), (125, 194)]
FRONT = [(88, 204), (96, 197.5), (106, 197.5), (113, 204), (114, 220), (108, 240), (105, 249), (76, 250), (76, 242), (84, 235), (89, 232)]
MID = [(149, 210), (156, 201.6), (170, 201.6), (176, 214), (178, 233), (187, 238), (187, 247), (160, 247), (154, 228)]
HIND = [(201, 206), (210, 191.6), (220, 191.6), (230, 204), (234, 215), (245, 220), (245, 228), (218, 228), (203, 213)]
BELLY = [(62, 200), (84, 190), (100, 184), (108, 178), (120, 190), (132, 200), (150, 206), (200, 206), (204, 212), (176, 216), (140, 218), (100, 214), (84, 210)]
FAR = [(35, 202), (66, 202), (60, 213), (52, 227), (46, 230), (22, 230), (22, 218), (34, 215)]
# La lampadina intera, anche sotto le elitre e dietro le zampe.
BALL = smooth_shape([(229, 108), (246, 128), (252, 152), (249, 176), (236, 197), (212, 206), (180, 209), (150, 206), (126, 196), (112, 176), (112, 148), (122, 122), (142, 104), (170, 96), (202, 97)])

BELLY_SHAPE = smooth_shape([(64, 190), (62, 160), (74, 126), (100, 108), (128, 108), (160, 130), (196, 160), (208, 190), (200, 210), (176, 216), (140, 218), (100, 214), (76, 206)])
BALL_OUT = smooth_shape([(229, 103), (250, 125), (257, 152), (254, 178), (239, 202), (214, 210), (180, 213), (150, 210), (122, 200), (107, 178), (107, 146), (118, 118), (140, 99), (170, 91), (204, 92)])
SHELL_OUT = [(104, 114), (122, 101), (140, 93.6), (160, 89), (180, 89), (196, 92.5), (210, 94), (222, 102), (229, 116), (229, 132), (223, 150), (209, 165), (192, 176), (170, 183.5), (150, 185), (124, 183), (108, 174)]


def tones():
    amber = rig_firefly.ramp((20, 16, 4), (92, 66, 14), (196, 150, 24), (240, 206, 52), (255, 246, 190))
    brown = rig_firefly.ramp((20, 16, 4), (54, 42, 18), (112, 84, 26), (158, 126, 44), (214, 196, 136))
    ash = rig_firefly.ramp((20, 17, 8), (38, 34, 28), (62, 57, 48), (86, 80, 64), (138, 134, 118))
    flash = rig_firefly.ramp((60, 46, 4), (190, 150, 20), (255, 226, 60), (255, 255, 140), (255, 255, 255))
    keep = lambda paint: lambda rgb: np.where(rgb.max(-1, keepdims=True) < 0.24, rgb, paint(rgb))
    return {"dim": keep(amber), "low": keep(brown), "dark": keep(ash), "flash": keep(flash)}


def build_parts(src):
    src[..., 3] *= ~((src[..., :3].min(-1) > 0.5) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.1) & (poly_mask([(60, 200), (80, 200), (80, 214), (60, 214)]) > 0.5))
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    ear_far, ear = new("ear_far", ["ear_far", "ear_far2"]), new("ear_near", ["ear_near", "ear_near2"])
    ear_far.fill(smooth_shape([(23, 112), (24, 104), (32, 108), (40, 122), (36, 130), (28, 124)]), NAVY, 4.0)
    head = new("head", ["head"]).fill(smooth_shape([(68, 100), (86, 98), (88, 120), (82, 138), (70, 138), (66, 120)]), GREY)
    # Sotto l'antenna vicina la testa finisce davvero: il suo orlo in cima, e quello della placca gialla.
    head.stroke([(58, 104.5), (66, 103.2), (76, 102.6), (90, 101)], 5.6).stroke([(68.5, 104), (69, 128), (63, 137)], 4.4)
    shell = new("shell", ["shell"]).fill(smooth_shape([(112, 112), (124, 104), (130, 140), (124, 176), (108, 172), (100, 156), (98, 134), (102, 118)]), NAVY, 4.0)
    shell_far = new("shell_far", ["shellf"]).fill(smooth_shape([(84, 108), (110, 90), (160, 86), (204, 96), (214, 112), (190, 128), (140, 134), (100, 130)]), NAVY, 4.0)
    lamp = new("lamp", ["lamp"]).fill(BALL, BULB)
    lamp.fill(smooth_shape([(118, 164), (115, 148), (123, 124), (142, 106), (150, 108), (133, 128), (124, 146), (121, 162)]), (232, 196, 40))
    lamp.fill(smooth_shape([(168, 106), (190, 102), (208, 108), (204, 118), (186, 120), (168, 116)]), (255, 255, 242))
    lamp.stroke(list(BALL) + [BALL[0]], 4.4)
    fn, mn, hn, ff = (new(name, [f"{key}{k}" for k in (1, 2, 3)]) for name, key in (("front_near", "fn"), ("mid_near", "mn"), ("hind_near", "hn"), ("front_far", "ff")))
    ff.fill(smooth_shape([(38, 212), (42, 194), (47, 180), (57, 172), (67, 179), (68, 194), (64, 208), (52, 216)]), NAVY, 4.0)
    belly = new("belly", ["body"]).fill(BELLY_SHAPE, NAVY, 4.0)
    rig_firefly.divide(src, [(ear, EAR_NEAR), (head, HEAD), (fn, FRONT), (mn, MID), (hn, HIND), (shell, SHELL), (shell_far, SHELL_FAR), (lamp, LAMP), (belly, BELLY), (ear_far, EAR_FAR), (ff, FAR)], ink=INK_MAX, bright={"lamp": lambda c: c[..., 1] > 0.88}, lines={"belly": 9.0, "shell_far": 8.0, "front_near": 5.6, "mid_near": 5.6, "hind_near": 5.6},
                       limits={"lamp": (BALL_OUT, 0.4), "shell": (SHELL_OUT, 0.4), "front_near": (FRONT, 3.7), "mid_near": (MID, 3.7), "hind_near": (HIND, 3.7), "belly": (BELLY_SHAPE, 2.6), "front_far": (FAR, 4.0), "ear_far": (EAR_FAR, 4.0), "ear_near": (EAR_NEAR, 4.0), "head": (HEAD, 5.0), "shell_far": (SHELL_FAR, 5.0)})
    # Le due zampe lontane, piegate sotto la pancia: si vedono solo quando si alza o si rovescia.
    k1 = new("k1", ["k1"]).fill(smooth_shape([(118, 200), (134, 199), (150, 201), (156, 208), (150, 213), (134, 212), (120, 212)]), NAVY, 4.0)
    k2 = new("k2", ["k2"]).fill(smooth_shape([(174, 196), (188, 192), (204, 192), (210, 200), (203, 205), (190, 204), (176, 207)]), NAVY, 4.0)
    front = np.max([p.real[..., 3] > 0.5 for p in (head, fn, mn, hn, shell, shell_far)], 0)
    skins = rig_firefly.skins(new, rig_firefly.whole(lamp, front), tones())
    rays = new("show_rays", [name for name, *_ in RAYS])
    for _, a, b in RAYS:
        rays.stroke([a, b], 7.4).stroke([a, b], 3.4, (255, 246, 90))
    lids = [new("lid_near", ["lid_near"]).fill(ellipse(70, 165, 19.4, 20.4), GREY).fill(ellipse(70, 178, 14, 5.0), NAVY), new("lid_far", ["lid_far"]).fill([(7.5, 154), (11, 144), (20, 141), (20, 173), (13, 173), (8, 164)], GREY)]
    lids[0].stroke([(53.6, 170), (62, 171.2), (70, 171.5), (78, 171.0), (86.4, 169.6)], 4.2)
    lids[1].stroke([(8, 162), (13, 163.6), (19, 163.6)], 3.6)
    parts = [k1, k2, ear_far, ff, rays, belly, lamp, *skins, shell_far, shell, hn, mn, fn, head, *lids, ear]
    for k in (k1, k2):
        k.real = np.zeros_like(src)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    elif part.name == "show_rays":
        w.chain(part.bones, 9.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_firefly_baby.clips(Four(BONES, middle=(162, 152), hip=(222, 214), shoulder=(84, 214)))
    rig_float.off_ground(made, BONES, PICTURE, legs=LEGS, extra=[((104, 60), "ear_near2"), ((98, 90), "ear_near2"), ((44, 56), "ear_far2"), ((4, 66), "ear_far2")])
    rig_spines.snug(made, "lid_near", "head", 19.4, 27.0, 17.0)
    roots = {leg[0][:2]: next(b[2] for b in BONES if b[0] == leg[0]) for leg in LEGS}
    rig_bug.leash(made, {foot: at for foot, at in roots.items() if foot[0] != "f"}, 8.0, pivot=(150, 214))
    return rig_bug.leash(made, {foot: at for foot, at in roots.items() if foot[0] == "f"}, 15.0, pivot=(150, 214))
