"""Ricetta di Muschietto (cervo, stadio 1): il cerbiatto di muschio, tutto testa e gambe sottili, con le corna di muschio che
gli pesano. Si sforna con python3 tools/rig_bake.py muschietto."""

import rig_knees
import rig_cut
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
CRUMBS = 14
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
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.35, 150.0, 9.0), ("ear_far", 0.3, 150.0, 9.0), ("tail1", 0.3, 170.0, 10.0)]

HORN_FAR = [(39, 42), (39, 34), (47, 29), (44, 22), (49, 16), (60, 15), (65, 13), (67, 5), (76, 5), (84, 0), (93, 6), (93, 14), (91, 26), (85, 30), (90, 36), (88, 43), (80, 47), (76, 52), (77, 59), (70, 63), (64, 63), (62, 54), (56, 50), (46, 46)]
HORN_NEAR = [(93, 42), (93, 34), (100, 28), (110, 30), (103, 24), (105, 17), (112, 17), (118, 13), (124, 17), (125, 10), (132, 6), (141, 11), (145, 22), (139, 27), (150, 26), (156, 36), (158, 44), (154, 54), (142, 51), (126, 55), (122, 58), (114, 65), (109, 72), (105, 64), (104, 56), (102, 50)]
EAR_FAR = [(49, 48), (57, 50), (62, 55), (63.5, 63), (63.5, 72), (59, 80), (53, 70), (49, 60)]
EAR_NEAR = [(109, 72), (116, 63), (124, 57), (134, 53), (151, 52), (153, 58), (149, 73), (139, 83), (128, 87), (118, 85), (112, 80)]
HEAD = [(60, 77), (63, 70), (63, 62), (67, 61), (76, 58), (100, 55), (105, 58), (109, 71), (112, 80), (118, 85), (130, 84), (130, 94), (125, 106), (119, 113), (111, 118), (104, 119), (97, 125), (70, 127), (57, 122), (51, 112), (55, 104), (52, 94), (55, 84)]
FRONT_FAR = [(110, 186), (118, 188), (126, 193), (130, 204), (134, 210), (129, 220), (127, 230), (129, 239), (112, 243), (100, 241), (102, 233), (114, 224), (119, 212), (116, 200)]
FRONT = [(122, 182), (130, 172), (142, 174), (144, 184), (146, 192), (150, 206), (158, 216), (155, 226), (151, 233), (158, 240), (157, 249), (146, 252), (134, 254), (128, 248), (138, 238), (139, 222), (138, 212), (130, 204), (126, 194)]
HIND_FAR = [(148, 194), (158, 192), (164, 202), (178, 213), (174, 222), (172, 228), (175, 235), (164, 238), (152, 237), (152, 230), (160, 222), (165, 210), (156, 202)]
HIND = [(156, 180), (164, 168), (184, 160), (197, 168), (208, 171), (205, 184), (198, 194), (204, 206), (212, 216), (207, 232), (206, 258), (194, 258), (176, 256), (173, 247), (186, 239), (192, 219), (180, 214), (170, 211), (160, 198)]
TAIL = [(193, 152), (204, 154), (216, 157), (216, 166), (206, 171), (197, 172), (190, 164)]


LIGHT, DARK, SHADE = (167, 171, 92), (112, 119, 30), (92, 104, 14)
NECK = smooth_shape([(97.5, 124), (97, 110), (101, 101), (108, 98), (114, 101), (118, 109), (121, 117), (110, 128)])
BELLY = smooth_shape([(110, 180), (114, 187), (125, 192), (140, 194.5), (160, 195.5), (176, 197.5), (190, 193), (200, 184), (206, 172), (200, 160), (150, 160), (116, 166)])
BELLY_LIGHT = smooth_shape([(116, 168), (124, 178), (142, 180), (160, 181), (176, 184), (190, 180), (196, 168), (190, 158), (150, 158), (120, 162)])
# Le gambe di la' sono intere: anca, coscia e zoccolo, anche dove da fermo le copre qualcosa.
FAR_LEG = smooth_shape([(110.5, 193), (109, 184), (111, 175), (118, 170), (126, 173), (131, 183), (132.5, 197), (134.5, 210), (129, 220), (121, 216), (116, 204)])
FAR_THIGH = smooth_shape([(151, 197), (147, 186), (150, 174), (160, 167), (173, 170), (181, 181), (182, 195), (180, 206), (175, 217), (167, 216), (164, 208), (157, 203)])
FAR_HOOF = smooth_shape([(161, 223), (154, 226), (148.5, 230.5), (147, 234.5), (150, 236.8), (158, 236.8), (163, 231)])


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.5)
    ear_far = new("ear_far", ["ear_far"]).fill(smooth_shape([(53, 66), (55, 54), (63, 50), (72, 56), (73, 72), (66, 83), (57, 78)]), DARK)
    horn_far = new("horn_far", ["horn_far"]).fill(smooth_shape([(60, 56), (60, 68), (66, 76), (74, 74), (79, 64), (78, 56)]), DARK)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(FAR_LEG, DARK)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(FAR_THIGH, DARK).fill(FAR_HOOF, SHADE)
    tail = new("tail", ["tail1"]).fill(smooth_shape([(184, 166), (184, 154), (194, 149), (204, 154), (204, 166), (196, 171)]), LIGHT)
    fn, hn = new("front_near", ["fn1", "fn2", "fn3"]), new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    horn = new("horn_near", ["horn_near"]).fill(smooth_shape([(104, 56), (105, 66), (110, 73), (118, 70), (126, 60), (122, 52)]), DARK)
    ear = new("ear_near", ["ear_near"])
    head = new("head", ["head"]).fill(smooth_shape([(96, 80), (98, 60), (108, 57), (120, 62), (129, 76), (130, 90), (112, 94)]), LIGHT).fill(smooth_shape([(112, 94), (120, 70), (130, 74), (131, 92), (122, 98)]), DARK)
    body = new("body", ["neck", "chest", "body", "hips"]).fill(NECK, DARK).fill(BELLY, DARK).fill(BELLY_LIGHT, LIGHT)
    rig_cut.share(src, [(ear, EAR_NEAR), (horn, HORN_NEAR), (head, HEAD), (horn_far, HORN_FAR), (ear_far, EAR_FAR), (fn, FRONT), (hn, HIND), (body, None), (tail, TAIL), (hf, HIND_FAR), (ff, FRONT_FAR)])
    lids = [rig_deer.lid(new("lid_far", ["lid_far"]), 60, 96.5, 5.4, 10.0, SKIN, SKIN_DARK), rig_deer.lid(new("lid_near", ["lid_near"]), 99.5, 100.5, 12.2, 12.2, SKIN, SKIN_DARK)]
    return [ff, hf, tail, body, hn, fn, ear_far, horn_far, head] + lids + [horn, ear]


def weigh(part, w):
    rig_deer.weigh(part, w, neck=((150, 118), (136, 118)), hips=(166, 196), chest=(156, 124), rump=(182, 158))


def clips():
    return rig_knees.lifted(rig_deer_fawn.clips(Four(BONES, middle=(156, 170))), BONES, LEGS, ("cade", "si_rialza"), 4.0)
