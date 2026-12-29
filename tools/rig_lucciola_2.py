"""Ricetta della lucciola, stadio 2: ha aperto le elitre e vola basso, con le ali azzurre e la lampada tonda che le pende dietro. Si sforna
con python3 tools/rig_bake.py lucciola_2."""

import numpy as np

import rig_dots
import rig_firefly
import rig_firefly_signal
import rig_float
import rig_moves
import rig_spines
from rig_core import Part, ellipse, poly_mask, smooth_shape, step

NAME = "lucciola_2"
PICTURE = "lucciola_2"
BLOCK = 1.0
INK = (33, 26, 14)
INK_MAX = 0.165
SPUR = 4.5
TIDY = True
FLOATS = True
NAVY, GREY, GOLD, BLUE, SKY = (35, 40, 50), (70, 67, 75), (166, 146, 60), (108, 136, 210), (180, 204, 252)
PALE, BULB = (249, 252, 168), (250, 254, 116)
ROLES = rig_moves.ROLES
LEGS = []

SPARKS = [("spark1", (228, 112), (244, 82)), ("spark2", (243, 140), (255, 128)), ("spark3", (236, 196), (253, 214)), ("spark4", (206, 218), (216, 246)), ("spark5", (180, 218), (172, 248))]
BONES = [
    ("body", None, (126, 192), (126, 160)),
    ("abd", "body", (148, 184), (172, 176)),
    ("lamp", "abd", (168, 178), (222, 164)),
    *rig_firefly.bones("lamp", (168, 178), (222, 164)),
    ("elyf", "body", (62, 148), (55, 32)),
    ("wingf", "body", (92, 146), (106, 62)),
    ("wing", "body", (118, 156), (226, 92)),
    ("ely", "body", (107, 154), (174, 40)),
    ("head", "body", (94, 176), (28, 184)),
    ("ear_far", "head", (30, 146), (14, 116)), ("ear_far2", "ear_far", (14, 116), (28, 88)),
    ("ear_near", "head", (67, 148), (66, 118)), ("ear_near2", "ear_near", (66, 118), (84, 90)),
    ("lid_near", "head", (66.5, 162), (66.5, 195)), ("lid_far", "head", (17, 160), (17, 188)),
    ("fn1", "body", (98, 200), (99, 222)), ("fn2", "fn1", (99, 222), (104, 248)),
    ("ff1", "body", (67, 202), (67, 222)), ("ff2", "ff1", (67, 222), (68, 238)),
    ("mn1", "body", (127, 202), (132, 222)), ("mn2", "mn1", (132, 222), (146, 242)),
    ("mf1", "body", (120, 206), (121, 220)), ("mf2", "mf1", (121, 220), (122, 232)),
    ("hn1", "body", (150, 194), (156, 214)), ("hn2", "hn1", (156, 214), (170, 236)),
    *[(name, "lamp", a, b) for name, a, b in SPARKS],
]
LOOSE = [("ear_near", 0.25, 150.0, 10.0), ("ear_near2", 0.45, 110.0, 8.0), ("ear_far", 0.25, 150.0, 10.0), ("ear_far2", 0.45, 110.0, 8.0),
         ("fn2", 0.25, 120.0, 9.0), ("ff2", 0.25, 120.0, 9.0), ("mn2", 0.25, 120.0, 9.0), ("mf2", 0.25, 120.0, 9.0), ("hn2", 0.25, 120.0, 9.0)]

EAR_NEAR = [(60, 112), (61, 96), (70, 87), (82, 86), (90, 90), (90, 101), (83, 112), (74, 118), (73, 132), (70, 149), (66, 151), (63, 146), (61, 130)]
EAR_FAR = [(5, 108), (10, 95), (22, 83), (33, 83), (34.5, 95), (31, 106), (22, 114), (22, 122), (27, 132), (30, 143), (26, 146), (16, 136), (8, 122)]
HEAD = [(28, 143), (36, 134), (48, 129), (60, 129), (62, 148), (66, 153), (71, 150), (74, 128), (84, 128), (96, 138), (104, 152), (106, 168), (102, 184), (94, 197), (80, 206), (64, 211), (44, 211), (28, 203), (22, 190), (14, 184), (14, 164), (22, 158), (26, 150)]
ELY = [(112, 74), (120, 71), (136, 53), (152, 42), (168, 35), (178, 35), (178, 48), (175, 70), (168, 90), (160, 106), (150, 124), (138, 140), (124, 150), (110, 157), (105, 152), (98, 138), (95, 128), (97, 112), (104, 90)]
WING = [(119, 156), (133, 144), (146, 131), (160, 112), (176, 103), (200, 92), (226, 87.5), (230.5, 93), (222, 108), (212, 124), (200, 138), (180, 150), (162, 158), (140, 161), (128, 160)]
ELY_FAR = [(35, 60), (34, 40), (42, 28), (56, 26), (68, 34), (74, 54), (75, 84), (66, 90), (60, 100), (59, 127), (46, 127), (40, 112), (36, 90)]
WING_FAR = [(75, 84), (78, 78), (92, 64), (104, 56), (110, 58), (110, 76), (107, 88), (100, 102), (95, 122), (92, 134), (84, 122), (82, 117), (91, 102), (91, 88), (84, 84)]
LAMP = smooth_shape([(224, 111), (240, 126), (249, 146), (250, 168), (243, 190), (226, 208), (204, 219), (180, 221), (166, 219), (161, 204), (160, 192), (174, 182), (176, 170), (168, 159), (186, 152), (204, 138), (216, 122)])
BODY = [(74, 208), (92, 198), (104, 182), (106, 164), (104, 156), (110, 157), (122, 156), (136, 161), (160, 160), (170, 162), (175, 170), (173, 180), (163, 192), (160, 204), (140, 210), (120, 213), (84, 214)]
FN, MN, HN = [(93, 203), (99, 197.5), (105, 203), (107, 214), (108, 240), (111, 249), (104, 251), (94, 246), (93, 226)], [(121, 206), (126, 199), (132, 202), (138, 216), (143, 232), (151, 240), (150, 245), (134, 244), (128, 232)], [(144, 199), (149, 192.5), (155, 193), (160, 206), (164, 222), (174, 232), (173, 238), (160, 237), (150, 222), (148, 206)]
FF, MF = [(59, 211), (72, 211), (73, 228), (76, 235), (70, 240), (61, 236), (59, 228)], [(115, 214), (124, 214), (128, 232), (117, 232)]
BALL = smooth_shape([(204, 108), (226, 114), (242, 130), (251, 152), (249, 176), (237, 199), (218, 214), (196, 221), (174, 221), (162, 212), (156, 192), (156, 164), (162, 138), (178, 118)])
BODY_SHAPE = smooth_shape([(66, 200), (74, 172), (92, 152), (118, 148), (146, 152), (168, 158), (178, 170), (172, 186), (162, 200), (140, 210), (112, 214), (84, 214)])


def tones():
    amber = rig_firefly.ramp((20, 16, 4), (92, 66, 14), (196, 150, 24), (238, 200, 66), (255, 240, 190))
    brown = rig_firefly.ramp((20, 16, 4), (54, 42, 18), (112, 84, 26), (152, 120, 44), (214, 196, 136))
    ash = rig_firefly.ramp((20, 17, 8), (38, 34, 28), (60, 56, 48), (80, 75, 62), (134, 130, 116))
    flash = rig_firefly.ramp((60, 46, 4), (110, 84, 8), (190, 150, 20), (240, 200, 40), (255, 224, 50), (255, 232, 56), (255, 240, 60), (255, 247, 84), (255, 255, 250))
    keep = lambda paint: lambda rgb: np.where(rgb.max(-1, keepdims=True) < 0.24, rgb, paint(rgb))
    return {"dim": keep(amber), "low": keep(brown), "dark": keep(ash), "flash": keep(flash)}


def build_parts(src):
    src[..., 3] *= ~((poly_mask([(168, 222), (177, 222), (177, 229), (168, 229)]) > 0.5) & (src[..., :3].min(-1) > 0.5))      # una briciola dello sfondo
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    pair = lambda name, key: new(name, [f"{key}1", f"{key}2"])
    ear_far, ear = new("ear_far", ["ear_far", "ear_far2"]), new("ear_near", ["ear_near", "ear_near2"])
    ear_far.fill(smooth_shape([(20, 128), (28, 128), (36, 142), (40, 156), (32, 158), (24, 146)]), NAVY, 4.0)
    head = new("head", ["head"]).fill([(58, 130), (77, 129), (79, 144), (74, 156), (62, 156), (56, 140)], GREY)
    head.fill([(56, 130), (65, 129), (65, 148), (60, 150)], (250, 225, 117)).fill([(70, 129), (78, 129), (79, 137), (70, 139)], (150, 128, 78))
    head.stroke([(54, 130), (62, 129.2), (72, 128.4), (80, 128.6)], 4.2).stroke([(66, 130), (65, 144), (60, 153)], 4.0).stroke([(70, 130), (70, 138), (81, 138.5)], 4.0)
    ely = new("ely", ["ely"]).fill(smooth_shape([(100, 128), (112, 132), (122, 150), (112, 164), (102, 166), (96, 156), (93, 142)]), NAVY, 4.0)
    ely_far = new("ely_far", ["elyf"]).fill(smooth_shape([(34, 94), (56, 88), (68, 60), (73, 64), (77, 90), (80, 112), (81, 130), (75, 148), (66, 164), (54, 160), (44, 134), (36, 112)]), NAVY, 4.4)
    wing = new("wing", ["wing"]).fill(smooth_shape([(110, 160), (112, 150), (126, 130), (142, 112), (160, 100), (178, 98), (170, 118), (150, 146), (130, 162)]), SKY, 4.4)
    wing.fill(smooth_shape([(112, 158), (116, 148), (128, 138), (136, 146), (134, 158), (122, 161)]), BLUE)
    wing_far = new("wing_far", ["wingf"]).fill(smooth_shape([(75, 86), (86, 70), (100, 60), (108, 57), (113, 66), (112, 88), (107, 110), (102, 132), (94, 152), (86, 150), (78, 128), (73, 106)]), SKY, 4.4)
    wing_far.fill(smooth_shape([(82, 132), (100, 128), (100, 142), (94, 151), (87, 149)]), BLUE)
    lamp = new("lamp", ["lamp"]).fill(BALL, BULB).fill(smooth_shape([(204, 114), (220, 120), (236, 138), (242, 160), (236, 184), (220, 202), (196, 212), (178, 210), (168, 196), (163, 170), (168, 142), (184, 122)]), PALE).stroke(list(BALL) + [BALL[0]], 4.4)
    fn, mn, hn, ff, mf = pair("front_near", "fn"), pair("mid_near", "mn"), pair("hind_near", "hn"), pair("front_far", "ff"), pair("mid_far", "mf")
    ff.fill(smooth_shape([(59, 216), (58, 200), (66, 192), (75, 200), (74, 216)]), NAVY, 4.0)
    mf.fill(smooth_shape([(114, 220), (113, 204), (120, 196), (128, 204), (129, 220)]), NAVY, 4.0)
    mf.fill(smooth_shape([(116, 216), (126, 214), (130, 230), (128, 236), (118, 235)]), NAVY, 4.0)
    body = new("body", ["body", "abd"]).fill(BODY_SHAPE, NAVY, 4.4)
    glass = lambda c: (c[..., 2] > 0.74) & ((c[..., 1] > 0.72) | (c[..., 2] - c[..., 0] > 0.25))
    order = [(ear, EAR_NEAR), (head, HEAD), (fn, FN), (mn, MN), (hn, HN), (ely, ELY), (wing, WING), (body, BODY), (lamp, LAMP), (ear_far, EAR_FAR), (wing_far, WING_FAR), (ely_far, ELY_FAR), (mf, MF), (ff, FF)]
    rig_firefly.divide(src, order, ink=INK_MAX, bright={"lamp": lambda c: c[..., 1] > 0.9, "wing": glass, "wing_far": glass}, lines={"body": 6.0, "lamp": 6.0},
                       limits={"ear_near": (EAR_NEAR, 1.0), "ear_far": (EAR_FAR, 5.4), "head": (HEAD, 5.4), "ely": (ELY, 5.4), "ely_far": (ELY_FAR, 7.5), "wing": (WING, 5.4), "wing_far": (WING_FAR, 7.5), "fn": (FN, 5.0), "lamp": (LAMP, 5.4), "body": (BODY_SHAPE, 3.0)})
    front = np.max([p.real[..., 3] > 0.5 for p in (head, fn, mn, hn, ely, wing, body)], 0)
    skins = rig_firefly.skins(new, rig_firefly.whole(lamp, front), tones())
    sparks = new("show_sparks", [name for name, *_ in SPARKS])
    for _, a, b in SPARKS:
        a, b = np.array(a, float), np.array(b, float)
        way, side = b - a, np.array([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a))
        bolt = [a, a + way * 0.42 + side * 3.4, a + way * 0.5 - side * 3.4, b]
        sparks.stroke(bolt, 7.4)
    for _, a, b in SPARKS:
        a, b = np.array(a, float), np.array(b, float)
        way, side = b - a, np.array([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a))
        sparks.stroke([a, a + way * 0.42 + side * 3.4, a + way * 0.5 - side * 3.4, b], 3.4, (255, 246, 90))
    lids = [new("lid_near", ["lid_near"]).fill(ellipse(66.5, 179, 16.6, 17.6), GREY).fill(ellipse(66.5, 190, 11, 4.6), NAVY), new("lid_far", ["lid_far"]).fill([(12.4, 170), (15, 162), (23, 159), (23, 189), (17, 187), (12.6, 180)], GREY)]
    lids[0].stroke([(52, 183), (59, 184), (66.5, 184.3), (74, 184), (81, 182.8)], 4.0)
    lids[1].stroke([(12, 178), (17, 179.4), (23, 179.4)], 3.6)
    parts = [ff, mf, ely_far, wing_far, ear_far, sparks, lamp, *skins, body, wing, ely, hn, mn, fn, head, *lids, ear]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    elif part.name == "show_sparks":
        w.chain(part.bones, 9.0)
    elif part.name == "body":
        free = step(142.0, 164.0, w.x)
        w.add("body", 1 - free).add("abd", free)
    else:
        w.chain(part.bones, 4.0)


def clips():
    made = rig_firefly_signal.clips(rig_float.Float(BONES, hip=(166, 182), shoulder=(96, 190), middle=(140, 164)))
    # Dove il corpo puo' toccare terra: tutto il giro della lampada, il mento, le punte di zampe, ali ed elitre.
    round_it = [((x + 2 * np.sign(x - 206), y + 2 * np.sign(y - 166)), "lamp") for x, y in BALL[::6]]
    tips = [((60, 213), "head"), ((40, 213), "head"), ((84, 208), "head"), ((104, 251), "fn2"), ((68, 241), "ff2"), ((150, 246), "mn2"), ((173, 239), "hn2"), ((94, 247), "fn2"), ((60, 237), "ff2"), ((134, 245), "mn2"), ((158, 237), "hn2"), ((92, 224), "fn2"), ((127, 226), "mn2"), ((116, 234), "mf2"), ((178, 34), "ely"), ((54, 24), "elyf"), ((126, 215), "body")]
    rig_float.off_ground(made, BONES, PICTURE, room=-4.0, extra=round_it + tips)
    return rig_spines.snug(made, "lid_near", "head", 16.6, 22.0, 14.5)
