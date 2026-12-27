"""Ricetta di Muschietto (cervo, stadio 1): il cerbiatto di muschio, tutto testa e gambe sottili, con le corna di muschio che
gli pesano. Si sforna con python3 tools/rig_bake.py muschietto."""

import rig_deer
import rig_deer_fawn
import rig_moves
from rig_core import Part, smooth_shape
from rig_four import Four

NAME = "cervo_1"
PICTURE = "cervo_1"
BLOCK = 1.0
INK = (40, 32, 6)
INK_MAX = 0.2
INK_REACH = 4.6
SPUR = 6.0
TIDY = True
CRUMBS = 6
SKIN, SKIN_DARK = (170, 172, 92), (146, 150, 70)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (160, 190), (158, 150)),
    ("hips", "body", (184, 180), (190, 148)),
    ("chest", "body", (130, 180), (122, 146)),
    ("neck", "chest", (116, 142), (110, 112)),
    ("head", "neck", (108, 106), (64, 110)),
    ("horn_far", "head", (68, 60), (66, 12)), ("horn_near", "head", (110, 66), (128, 20)),
    ("ear_far", "head", (62, 74), (54, 54)), ("ear_near", "head", (114, 76), (148, 60)),
    ("lid_far", "head", (60, 88), (60, 105)), ("lid_near", "head", (99, 90), (99, 111)),
    ("tail1", "hips", (196, 163), (214, 162)),
    ("fn1", "chest", (134, 176), (143, 208)), ("fn2", "fn1", (143, 208), (147, 238)), ("fn3", "fn2", (147, 238), (134, 250)),
    ("ff1", "chest", (118, 182), (127, 210)), ("ff2", "ff1", (127, 210), (120, 231)), ("ff3", "ff2", (120, 231), (106, 239)),
    ("hn1", "hips", (184, 176), (199, 214)), ("hn2", "hn1", (199, 214), (196, 240)), ("hn3", "hn2", (196, 240), (182, 251)),
    ("hf1", "hips", (162, 188), (171, 213)), ("hf2", "hf1", (171, 213), (166, 227)), ("hf3", "hf2", (166, 227), (156, 235)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("ear_near", 0.35, 150.0, 9.0), ("ear_far", 0.3, 150.0, 9.0), ("tail1", 0.3, 170.0, 10.0)]

HORN_FAR = [(39, 42), (39, 34), (47, 29), (44, 22), (49, 16), (60, 15), (65, 13), (67, 5), (76, 5), (84, 0), (93, 6), (93, 14), (91, 26), (85, 30), (90, 36), (88, 43), (80, 47), (76, 52), (77, 59), (70, 63), (64, 63), (62, 54), (56, 50), (46, 46)]
HORN_NEAR = [(93, 42), (93, 34), (100, 28), (110, 30), (103, 24), (105, 17), (112, 17), (118, 13), (124, 17), (125, 10), (132, 6), (141, 11), (145, 22), (139, 27), (150, 26), (156, 36), (158, 44), (154, 54), (142, 51), (126, 55), (122, 58), (114, 65), (109, 72), (105, 64), (104, 56), (102, 50)]
EAR_FAR = [(49, 52), (55, 48), (62, 54), (66, 62), (66, 70), (59, 78), (53, 70), (49, 60)]
EAR_NEAR = [(109, 72), (116, 63), (124, 57), (134, 53), (151, 52), (153, 58), (149, 73), (139, 83), (128, 87), (118, 85), (112, 80)]
HEAD = [(60, 77), (66, 68), (67, 61), (76, 58), (100, 55), (105, 58), (109, 71), (112, 80), (118, 85), (130, 84), (130, 94), (125, 106), (119, 113), (111, 118), (104, 119), (97, 125), (70, 127), (57, 122), (51, 112), (55, 104), (52, 94), (55, 84)]
FRONT_FAR = [(110, 186), (118, 188), (126, 193), (130, 204), (134, 210), (129, 220), (127, 230), (129, 239), (112, 243), (100, 241), (102, 233), (114, 224), (119, 212), (116, 200)]
FRONT = [(122, 182), (130, 172), (142, 174), (144, 184), (146, 192), (150, 206), (158, 216), (155, 226), (151, 233), (158, 240), (157, 249), (146, 252), (134, 254), (128, 248), (138, 238), (139, 222), (138, 212), (130, 204), (126, 194)]
HIND_FAR = [(148, 194), (158, 192), (164, 202), (178, 213), (174, 222), (172, 228), (175, 235), (164, 238), (152, 237), (152, 230), (160, 222), (165, 210), (156, 202)]
HIND = [(158, 180), (164, 168), (184, 160), (200, 168), (207, 172), (205, 184), (198, 194), (204, 206), (210, 216), (205, 232), (204, 256), (194, 256), (178, 254), (175, 247), (186, 239), (190, 221), (176, 213), (164, 204), (160, 194)]
TAIL = [(193, 152), (204, 154), (216, 157), (216, 166), (206, 171), (197, 172), (190, 164)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: (c[..., 1] < c[..., 0] * 1.06) & (c[..., 0] > 0.35) & (c[..., 0] < 0.8)
    far = lambda c: (c[..., 0] < 0.56) & (c[..., 0] > 0.36)
    ear_far = new("ear_far", ["ear_far"]).reach(smooth_shape([(54, 72), (56, 60), (68, 56), (74, 68), (68, 82), (60, 82)]))
    ear_far.take(src, EAR_FAR)
    horn_far = new("horn_far", ["horn_far"]).reach(smooth_shape([(62, 58), (66, 50), (74, 50), (78, 60), (76, 72), (66, 74)]))
    horn_far.take(src, HORN_FAR)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(108, 194), (106, 174), (118, 164), (130, 172), (132, 194), (120, 202)]), like=far)
    ff.take(src, FRONT_FAR)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(148, 198), (148, 178), (162, 168), (178, 178), (182, 200), (174, 212)]), like=far)
    hf.take(src, HIND_FAR)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(182, 166), (184, 152), (198, 150), (206, 160), (198, 172)]))
    tail.take(src, TAIL)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(122, 188), (120, 170), (132, 160), (146, 170), (147, 188), (136, 196)]), like=skin, outlined=False)
    fn.take(src, FRONT)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"]).reach(smooth_shape([(160, 184), (162, 160), (182, 148), (202, 158), (202, 180), (184, 196)]), like=skin, outlined=False)
    hn.take(src, HIND)
    horn = new("horn_near", ["horn_near"]).reach(smooth_shape([(104, 62), (106, 50), (118, 50), (124, 60), (116, 74), (108, 76)]))
    horn.take(src, HORN_NEAR)
    ear = new("ear_near", ["ear_near"]).reach(like=skin, outlined=False)
    ear.take(src, EAR_NEAR)
    head = new("head", ["head"]).reach(smooth_shape([(98, 74), (104, 60), (118, 58), (128, 72), (126, 92), (110, 92)]), like=skin)
    head.take(src, HEAD)
    body = new("body", ["neck", "chest", "body", "hips"]).reach(smooth_shape([(96, 124), (98, 100), (108, 90), (122, 98), (126, 120), (112, 134)]), smooth_shape([(112, 186), (120, 160), (150, 150), (190, 150), (204, 168), (202, 190), (176, 200), (150, 194), (128, 194)]), like=skin)
    body.take_rest(src, [(90, 110), (130, 110), (220, 140), (210, 180), (180, 190), (150, 193), (110, 190), (90, 160)], [ear_far, horn_far, ff, hf, tail, fn, hn, horn, ear, head])
    lids = [rig_deer.lid(new("lid_far", ["lid_far"]), 60, 96.5, 5.0, 9.5, SKIN, SKIN_DARK), rig_deer.lid(new("lid_near", ["lid_near"]), 99, 100.5, 11.5, 11.5, SKIN, SKIN_DARK)]
    return [ff, hf, tail, body, hn, fn, ear_far, horn_far, head] + lids + [horn, ear]


def weigh(part, w):
    rig_deer.weigh(part, w, neck=((150, 118), (136, 118)), hips=(166, 196), chest=(156, 124), rump=(182, 158))


def clips():
    return rig_deer_fawn.clips(Four(BONES, middle=(156, 170)))
