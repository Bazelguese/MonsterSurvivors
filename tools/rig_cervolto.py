"""Ricetta di Cervolto (cervo, stadio 2): il cervo giovane con le corna a saetta. Si sforna con python3 tools/rig_bake.py cervolto."""

import rig_deer
import rig_deer_bolt
import rig_moves
from rig_core import Part, smooth_shape
from rig_four import Four

NAME = "cervo_2"
PICTURE = "cervo_2"
BLOCK = 1.0
INK = (40, 32, 8)
INK_MAX = 0.2
INK_REACH = 4.4
SPUR = 6.0
TIDY = True
CRUMBS = 6
SKIN, SKIN_DARK = (166, 176, 98), (138, 150, 80)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (152, 176), (150, 138)),
    ("hips", "body", (184, 164), (188, 130)),
    ("chest", "body", (112, 166), (104, 130)),
    ("neck", "chest", (100, 134), (90, 104)),
    ("head", "neck", (88, 100), (46, 104)),
    ("horn_far", "head", (60, 68), (59, 4)), ("horn_near", "head", (86, 71), (132, 6)),
    ("ear_far", "head", (53, 76), (48, 55)), ("ear_near", "head", (93, 76), (120, 61)),
    ("lid_far", "head", (51, 85), (51, 98)), ("lid_near", "head", (82, 87), (82, 103)),
    ("tail1", "hips", (191, 128), (202, 106)),
    ("fn1", "chest", (124, 166), (138, 204)), ("fn2", "fn1", (138, 204), (138, 237)), ("fn3", "fn2", (138, 237), (121, 250)),
    ("ff1", "chest", (96, 174), (103, 204)), ("ff2", "ff1", (103, 204), (96, 228)), ("ff3", "ff2", (96, 228), (79, 236)),
    ("hn1", "hips", (184, 158), (203, 196)), ("hn2", "hn1", (203, 196), (201, 222)), ("hn3", "hn2", (201, 222), (187, 235)),
    ("hf1", "hips", (158, 174), (167, 195)), ("hf2", "hf1", (167, 195), (162, 211)), ("hf3", "hf2", (162, 211), (151, 219)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("ear_near", 0.25, 190.0, 11.0), ("ear_far", 0.25, 190.0, 11.0), ("tail1", 0.25, 190.0, 11.0)]

HORN_FAR = [(41, 48), (42, 40), (49, 20), (55, 2), (62, 0), (62, 22), (73, 22), (71, 40), (68, 62), (62, 68), (55, 67), (51, 47)]
HORN_NEAR = [(78, 62), (86, 46), (95, 28), (108, 27), (114, 17), (128, 3), (136, 4), (135, 12), (123, 42), (119, 55), (104, 52), (97, 63), (90, 75), (81, 75)]
EAR_FAR = [(43, 54), (49, 51), (55, 56), (55, 66), (56, 72), (52, 80), (46, 71), (43, 62)]
EAR_NEAR = [(88, 73), (94, 65), (104, 60), (123, 57), (124, 64), (119, 76), (109, 84), (96, 84), (90, 80)]
HEAD = [(51, 78), (55, 70), (55, 67), (62, 68), (66, 60), (74, 58), (82, 60), (83, 72), (88, 73), (90, 80), (96, 84), (105, 83), (105, 92), (102, 100), (91, 108), (80, 112), (72, 115), (56, 115), (45, 107), (45, 99), (46, 88)]
FRONT_FAR = [(82, 180), (90, 184), (102, 187), (106, 190), (113, 200), (111, 212), (103, 222), (107, 234), (94, 239), (76, 240), (74, 233), (88, 222), (93, 208), (92, 198), (86, 188)]
FRONT = [(106, 164), (112, 156), (138, 156), (142, 166), (142, 180), (146, 196), (151, 208), (148, 222), (145, 234), (151, 246), (142, 249), (138, 252), (124, 255), (116, 250), (117, 244), (130, 232), (130, 206), (120, 192), (110, 178)]
HIND_FAR = [(142, 178), (146, 174), (162, 169), (166, 178), (174, 185), (176, 192), (171, 204), (172, 219), (160, 223), (147, 223), (147, 214), (154, 206), (157, 194), (150, 186)]
HIND = [(162, 158), (170, 144), (192, 144), (200, 158), (201, 180), (211, 192), (211, 208), (209, 218), (215, 228), (213, 232), (204, 232), (200, 237), (190, 240), (181, 237), (183, 230), (193, 220), (193, 200), (180, 190), (170, 182), (164, 170)]
TAIL = [(186, 120), (192, 112), (200, 103), (205, 107), (204, 124), (199, 135), (192, 135), (184, 128)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: (c[..., 1] > c[..., 0] * 1.0) & (c[..., 1] > 0.38) & (c[..., 1] < 0.75)
    far = lambda c: (c[..., 1] > c[..., 0] * 1.05) & (c[..., 1] < 0.5)
    ear_far = new("ear_far", ["ear_far"]).reach(smooth_shape([(48, 76), (48, 64), (58, 60), (64, 70), (60, 84), (52, 84)]), like=far)
    ear_far.take(src, EAR_FAR)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(84, 190), (82, 168), (94, 158), (108, 166), (108, 188), (96, 196)]), like=far)
    ff.take(src, FRONT_FAR)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(144, 184), (144, 164), (158, 154), (174, 164), (178, 184), (170, 196)]), like=far)
    hf.take(src, HIND_FAR)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(180, 138), (180, 122), (194, 118), (202, 130), (194, 144)]))
    tail.take(src, TAIL)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(108, 176), (108, 152), (122, 142), (140, 150), (144, 176), (128, 188)]), like=skin, outlined=False)
    fn.take(src, FRONT)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"]).reach(smooth_shape([(164, 168), (164, 142), (182, 132), (199, 142), (200, 168), (184, 180)]), like=skin, outlined=False)
    hn.take(src, HIND)
    far_horn = new("horn_far", ["horn_far"]).reach(outlined=False)
    far_horn.take(src, HORN_FAR)
    horn = new("horn_near", ["horn_near"]).reach(outlined=False)
    horn.take(src, HORN_NEAR)
    ear = new("ear_near", ["ear_near"]).reach(like=skin, outlined=False)
    ear.take(src, EAR_NEAR)
    head = new("head", ["head"]).reach(smooth_shape([(56, 72), (60, 62), (80, 58), (98, 62), (104, 76), (100, 90), (80, 84)]), like=skin)
    head.take(src, HEAD)
    body = new("body", ["neck", "chest", "body", "hips"]).reach(smooth_shape([(76, 118), (76, 96), (88, 84), (102, 90), (108, 110), (92, 126)]), smooth_shape([(84, 184), (104, 150), (150, 146), (188, 142), (199, 160), (196, 182), (174, 190), (142, 180), (120, 190)]), like=skin)
    body.take_rest(src, [(68, 112), (112, 96), (210, 112), (204, 190), (170, 184), (146, 176), (120, 192), (84, 184), (64, 160)], [ear_far, ff, hf, tail, fn, hn, far_horn, horn, ear, head])
    lids = [rig_deer.lid(new("lid_far", ["lid_far"]), 51, 91.5, 3.6, 6.8, SKIN, SKIN_DARK, 2.0), rig_deer.lid(new("lid_near", ["lid_near"]), 82, 95, 8.6, 8.6, SKIN, SKIN_DARK)]
    return [ff, hf, tail, body, hn, fn, ear_far, head] + lids + [far_horn, horn, ear]


def weigh(part, w):
    rig_deer.weigh(part, w, neck=((142, 112), (118, 98)), hips=(164, 194), chest=(150, 116), rump=(166, 142))


def clips():
    return rig_deer_bolt.clips(Four(BONES, middle=(146, 160)))
