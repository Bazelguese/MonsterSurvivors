"""Ricetta di Cervolto (cervo, stadio 2): il cervo giovane con le corna a saetta. Si sforna con python3 tools/rig_bake.py cervolto."""

import rig_cut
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
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.25, 190.0, 11.0), ("ear_far", 0.25, 190.0, 11.0), ("tail1", 0.25, 190.0, 11.0)]

LIGHT, DARK, MOSS, HOOF = (168, 180, 98), (86, 103, 46), (140, 128, 36), (93, 77, 28)
HORN_FAR = [(41, 48), (42, 40), (49, 20), (55, 0), (62, 0), (62, 22), (73, 22), (71, 40), (68, 62), (64, 63), (63, 66), (58, 68), (55.5, 67), (54, 58), (51, 47)]
HORN_NEAR = [(80, 59), (86, 46), (95, 28), (108, 27), (114, 17), (128, 3), (136, 2), (136, 12), (123, 42), (119, 55), (104, 53), (97, 63), (91, 66), (87.5, 72), (85, 73.5), (82, 71), (80, 66)]
EAR_FAR = [(42, 54), (50, 52), (55, 56), (55, 69), (55, 74), (52, 80), (44, 72)]
EAR_NEAR = [(88, 74), (92, 66), (104, 60), (124, 57), (126, 64), (119, 78), (109, 84), (93, 84), (90, 80)]
HEAD = [(40, 84), (50, 76), (55, 70), (54, 66), (64, 58), (84, 58), (89, 73), (92, 84), (106, 84), (105, 93), (100, 101), (92, 108), (80, 111), (77, 112), (74, 120), (40, 120)]
FRONT_FAR = [(80, 182), (86, 178.5), (92, 181.5), (103, 186.5), (114, 198), (114, 242), (70, 242), (70, 224), (86, 198)]
FRONT = [(105.5, 164), (110, 170), (117, 173), (124, 174), (131, 171), (136, 165), (139, 160), (141.5, 164), (142, 176), (147, 196), (151, 208), (148, 222), (145, 234), (152, 244), (150, 250), (124, 256), (114, 252), (116, 244), (130, 230), (131, 206), (120, 192), (110, 176)]
HIND_FAR = [(142, 178), (146, 174), (163, 169), (178, 190), (178, 226), (146, 226)]
HIND = [(162.5, 156), (170, 144), (192, 144), (202, 158), (202, 180), (212, 192), (212, 208), (210, 218), (216, 228), (214, 234), (192, 242), (180, 240), (182, 230), (193, 218), (194, 199), (180, 190), (170, 182), (164, 170)]
TAIL = [(186, 121), (192, 114), (199, 102), (206, 106), (205, 124), (200, 131), (193, 134), (188, 130)]
CROWN = smooth_shape([(55, 82), (54, 72), (59, 66), (68, 63), (82, 62), (92, 65), (100, 73), (104, 84), (101, 94), (90, 86)])
NECK = smooth_shape([(77, 122), (77, 108), (81, 98), (90, 92.5), (99, 92), (105, 97), (107, 110), (102, 122), (90, 126)])
BELLY = smooth_shape([(88, 174), (100, 183), (116, 187), (134, 184), (150, 176), (166, 173), (182, 177), (195, 172), (200, 158), (198, 140), (180, 138), (150, 148), (120, 150), (100, 160)])
BELLY_LIGHT = smooth_shape([(106, 156), (110, 168), (124, 175), (137, 168), (144, 158), (170, 160), (186, 160), (193, 148), (190, 136), (150, 140), (112, 142)])
# Le gambe di la' sono intere: anca, coscia e zoccolo, anche dove da fermo le copre qualcosa.
FAR_LEG = smooth_shape([(84, 188), (83, 175), (88, 166), (98, 163), (106, 169), (108.5, 182), (108, 194), (100, 200), (90, 197)])
FAR_THIGH = smooth_shape([(147, 183), (144, 171), (149, 161), (160, 157), (171, 162), (176.5, 174), (175, 188), (169, 197), (160, 195), (153, 188)])
FAR_HOOF = smooth_shape([(160, 204), (152, 209.5), (144, 214), (141, 218), (147, 220.6), (162, 220.4), (165, 211)])


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.5)
    rig_cut.repaint(src, EAR_FAR, DARK, lambda c: (c[..., 0] > c[..., 1] * 1.08) & (c.max(-1) > 0.24))      # l'ombra della corna, rimasta sull'orecchio
    ear_far = new("ear_far", ["ear_far"]).fill(smooth_shape([(47, 70), (48, 62), (56, 59), (63, 66), (64, 78), (57, 85), (51, 80)]), DARK)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(FAR_LEG, DARK)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(FAR_THIGH, DARK).fill(FAR_HOOF, HOOF)
    tail = new("tail", ["tail1"]).fill(smooth_shape([(182, 134), (182, 124), (190, 119), (200, 123), (200, 134), (191, 139)]), LIGHT)
    fn, hn = new("front_near", ["fn1", "fn2", "fn3"]), new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    far_horn, horn, ear = new("horn_far", ["horn_far"]), new("horn_near", ["horn_near"]), new("ear_near", ["ear_near"])
    # Senza corna (la muta) la fronte e' intera, col suo muschio.
    head = new("head", ["head"]).fill(CROWN, LIGHT).fill(smooth_shape([(53, 76), (54, 68), (60, 64), (72, 62), (84, 62), (84, 68), (68, 71), (60, 76)]), MOSS).fill(smooth_shape([(90, 88), (96, 80), (106, 80), (106, 96), (98, 98)]), DARK)
    body = new("body", ["neck", "chest", "body", "hips"]).fill(NECK, DARK).fill(smooth_shape([(97, 90), (108, 90), (112, 106), (106, 114), (100, 104)]), MOSS).fill(BELLY, DARK).fill(BELLY_LIGHT, LIGHT)
    rig_cut.share(src, [(ear, EAR_NEAR), (horn, HORN_NEAR), (far_horn, HORN_FAR), (head, HEAD), (ear_far, EAR_FAR), (fn, FRONT), (hn, HIND), (body, None), (tail, TAIL), (hf, HIND_FAR), (ff, FRONT_FAR)], lines={"horn_near": 1.0, "horn_far": 1.0})
    lids = [rig_deer.lid(new("lid_far", ["lid_far"]), 51, 91.5, 3.8, 7.2, SKIN, SKIN_DARK, 2.0), rig_deer.lid(new("lid_near", ["lid_near"]), 82, 95.5, 9.0, 9.2, SKIN, SKIN_DARK)]
    return [ff, hf, tail, body, hn, fn, ear_far, head] + lids + [far_horn, horn, ear]


def weigh(part, w):
    rig_deer.weigh(part, w, neck=((142, 112), (118, 98)), hips=(164, 194), chest=(150, 116), rump=(166, 142))


def clips():
    return rig_deer_bolt.clips(Four(BONES, middle=(146, 160)))
