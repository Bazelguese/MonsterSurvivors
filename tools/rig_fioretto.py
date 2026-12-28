"""Ricetta di Fioretto (furetto, stadio 3): criniera, pizzetto e mantello sono fiamme, e
seguono il corpo in ritardo. Si sforna con python3 tools/rig_bake.py fioretto."""

import numpy as np

import rig_ferret_evolve as evolve
import rig_moves
from rig_core import Part, curve, step, wipe

NAME = "furetto_3"
PICTURE = "furetto_mascherato_3"

INK = (13, 12, 8)
RED = (184, 42, 36)
DARK = (84, 42, 46)
TAN = (226, 177, 118)
MASK = (238, 48, 2)
MASK_DARK = (150, 10, 12)
MOUTH = (92, 16, 24)
TONGUE = (222, 96, 92)
TOOTH = (255, 244, 226)
BLOCK = 0.67

BONES = [
    ("body", None, (128, 206), (104, 204)),
    ("hips", "body", (148, 206), (172, 204)),
    ("chest", "body", (108, 208), (80, 206)),
    ("neck", "chest", (76, 204), (66, 172)),
    ("head", "neck", (68, 160), (24, 146)),
    ("jaw", "head", (42, 166), (18, 169)),
    ("goatee", "jaw", (25, 171), (25, 198)),
    ("ear_near", "head", (76, 142), (74, 127)),
    ("flame", "head", (52, 122), (62, 98)),
    ("flame2", "flame", (66, 100), (92, 84)),
    ("flame3", "flame2", (92, 84), (120, 88)),
    ("lid_near", "head", (43, 148.5), (43, 158)),
    ("lid_far", "head", (12, 147), (12, 155)),
    ("mantle1", "chest", (84, 194), (104, 184)),
    ("mantle2", "mantle1", (104, 184), (128, 166)),
    ("mantle3", "mantle2", (128, 166), (156, 158)),
    ("mantle4", "mantle3", (156, 158), (184, 152)),
    ("tail1", "hips", (170, 200), (194, 206)),
    ("tail2", "tail1", (194, 206), (222, 206)),
    ("tail3", "tail2", (222, 206), (240, 184)),
    ("tail4", "tail3", (240, 184), (244, 160)),
    ("fn1", "chest", (99, 204), (105, 225)),
    ("fn2", "fn1", (105, 225), (103, 242)),
    ("fn3", "fn2", (103, 242), (92, 249)),
    ("ff1", "chest", (64, 212), (63, 228)),
    ("ff2", "ff1", (63, 228), (52, 240)),
    ("ff3", "ff2", (52, 240), (40, 244)),
    ("hn1", "hips", (168, 204), (173, 224)),
    ("hn2", "hn1", (173, 224), (184, 239)),
    ("hn3", "hn2", (184, 239), (174, 245)),
    ("hf1", "hips", (154, 204), (151, 221)),
    ("hf2", "hf1", (151, 221), (140, 234)),
    ("hf3", "hf2", (140, 234), (128, 240)),
]
ROLES = {**rig_moves.ROLES, "emerge": evolve.EMERGE}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("tail1", 0.2, 90.0, 9.0), ("tail2", 0.45, 70.0, 7.0), ("tail3", 0.7, 55.0, 6.0), ("tail4", 0.9, 45.0, 5.0),
         ("ear_near", 0.5, 170.0, 13.0), ("goatee", 0.9, 70.0, 7.0), ("flame", 0.25, 120.0, 11.0), ("flame2", 0.5, 80.0, 8.0), ("flame3", 0.8, 60.0, 6.5),
         ("mantle1", 0.12, 120.0, 11.0), ("mantle2", 0.4, 80.0, 8.0), ("mantle3", 0.65, 60.0, 7.0), ("mantle4", 0.9, 50.0, 6.0)]

TAIL = [(163, 178), (186, 176), (204, 168), (217, 168), (222, 150), (256, 150), (256, 210), (230, 238), (204, 238), (191.5, 226), (189, 214), (183, 209.5), (178, 206), (175.5, 200), (171.5, 190), (167, 184.5)]
HIND_FAR = [(120, 246), (120, 232), (134, 231), (137.5, 226), (134, 219), (140, 216), (150, 215), (156, 219), (161, 225), (156, 232), (147, 246)]
FRONT_FAR = [(30, 250), (32, 236), (47, 234), (50, 226), (54, 219.5), (59, 223), (62.5, 225), (70, 228), (70, 234), (63, 249)]
MANTLE = [(71.5, 210.8), (75.6, 210.8), (77, 203), (86, 196), (94, 192.5), (106, 191.5), (116, 193), (127, 189), (134, 181), (141, 178), (152, 178.5), (165, 178), (180, 164), (192, 160), (192, 134), (94, 134),
          (94, 148.5), (82, 148.5), (79.5, 152), (81.5, 159), (84, 166), (88.5, 171), (87, 175), (86, 182), (88, 184.5), (82, 188), (76, 193), (73, 199)]
FRONT_NEAR = [(86.5, 206), (88.5, 219), (93, 226), (97, 228), (97, 236), (86, 243), (86, 256), (113, 256), (118, 238), (119.5, 224), (116.5, 220), (113, 210), (109, 201), (107, 197), (100, 194), (91, 197)]
HAUNCH = [(149, 210), (152, 199), (158, 191), (166, 189), (171.5, 192), (175.5, 201), (177.5, 207), (181.5, 210.5), (187, 214.5), (190, 226), (192, 230), (195, 250), (167, 251), (168, 236), (174, 228), (163, 228), (157, 222)]
LIP = [(8, 166), (14, 168), (19.5, 169), (20.5, 166.4), (25, 166.2), (29.5, 168.2), (35, 169), (42, 168.5)]
UNDER = LIP + [(43, 172), (41.5, 175.5), (38.5, 178), (38, 190), (30, 206), (8, 206), (6, 170)]
HEAD = [(0, 36), (136, 36), (136, 138), (84.5, 138), (82, 148.5), (79.5, 151), (76.5, 158), (71.5, 164.5), (66, 169), (59, 172), (52, 175), (41, 175), (0, 175)]


def is_leg(c):
    return c[..., 1] < 0.35


def is_fur(c):
    return (c[..., 1] > 0.6) & (c[..., 2] > 0.35)


def build_parts(src):
    wipe(src, [(21, 104.5), (32, 104.5), (32, 109), (21, 109)], [(108, 114), (115, 114), (115, 118), (108, 118)], [(139, 173.5), (155, 173.5), (155, 177.8), (139, 177.8)],
         [(162, 158.5), (170, 158.5), (170, 162.5), (162, 162.5)], [(209, 175.5), (214, 175.5), (214, 180), (209, 180)], [(36.5, 176), (41, 178), (41, 183), (36.5, 183)],
         [(161, 178), (164, 178), (164, 180.5), (161, 180.5)], [(121, 100), (124, 100), (124, 103), (121, 103)])
    parts = []
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"], BLOCK, INK)
    tail.reach([(172, 184), (160, 186), (156, 200), (162, 214), (180, 218), (192, 222)], grow=6.0, like=is_fur)
    tail.take(src, TAIL)
    parts.append(tail)

    hf = Part("hind_far", ["hf1", "hf2", "hf3"], BLOCK, INK)
    hf.reach([(138, 220), (140, 206), (148, 196), (160, 197), (165, 208), (160, 226)], line=3.4)
    hf.take_like(src, HIND_FAR, is_leg)
    parts.append(hf)

    ff = Part("front_far", ["ff1", "ff2", "ff3"], BLOCK, INK)
    ff.reach([(52, 224), (54, 211), (62, 204), (72, 207), (74, 220), (70, 232)], line=3.4)
    ff.take_like(src, FRONT_FAR, is_leg)
    parts.append(ff)

    body = Part("body", ["hips", "chest", "neck", "head"], BLOCK, INK).reach(grow=5.5, line=3.8)
    # Il collo sotto la testa e la schiena sotto il mantello.
    body.reach([(42, 176), (44, 156), (54, 144), (72, 142), (82, 150), (86, 172), (60, 186)], [(84, 166), (98, 176), (118, 183), (138, 182), (138, 198), (90, 206), (74, 206), (76, 180)],
               [(86, 200), (122, 200), (122, 221), (94, 227)], [(148, 190), (168, 188), (178, 206), (186, 214), (184, 224), (150, 214)])
    body.take_rest(src, [(34, 150), (200, 150), (200, 240), (34, 240)], [tail, hf, ff])
    parts.append(body)

    hn = Part("hind_near", ["hn1", "hn2", "hn3"], BLOCK, INK)
    hn.take(src, HAUNCH)
    parts.append(hn)

    fn = Part("front_near", ["fn1", "fn2", "fn3"], BLOCK, INK)
    fn.reach([(90, 200), (94, 190), (104, 188), (110, 194), (110, 202)], outlined=False).take(src, FRONT_NEAR)
    parts.append(fn)

    mantle = Part("mantle", ["mantle1", "mantle2", "mantle3", "mantle4"], BLOCK, INK)
    mantle.reach(grow=0.0).take(src, MANTLE)
    parts.append(mantle)

    mouth = Part("mouth", ["head", "jaw"], BLOCK, INK).reach(keeps=True)
    mouth.fill([(14, 165), (24, 164), (36, 166), (44, 166), (44, 171), (34, 173), (20, 172), (15, 170)], MOUTH, 2.0)
    mouth.fill([(22, 170), (30, 169), (38, 170), (33, 172.5), (24, 172)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"], BLOCK, INK).reach(keeps=True)
    fangs.fill([(15.5, 164), (20, 164.5), (17.6, 171.5)], TOOTH)
    fangs.fill([(30, 165), (35, 166), (32, 172)], TOOTH)
    parts.append(fangs)

    jaw = Part("jaw", ["jaw", "goatee"], BLOCK, INK).reach(grow=3.0, line=2.4)
    jaw.take(src, UNDER)
    parts.append(jaw)

    head = Part("head", ["head", "ear_near", "flame", "flame2", "flame3"], BLOCK, INK)
    head.take(src, HEAD, [UNDER])
    parts.append(head)

    for name, ring, low in (
            ("lid_near", [(33, 155), (39, 151), (47, 146.5), (50, 147), (49.5, 153), (45, 157.5), (37, 157.5)], [(34, 156), (42, 157), (49, 152)]),
            ("lid_far", [(9, 145), (12, 146), (16, 151), (14.5, 155), (11, 154), (9, 150)], [(10, 152), (12.5, 154.5), (15, 153)])):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(curve(ring + [ring[0]], 5), MASK)
        lid.stroke(low, 2.2, MASK_DARK)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(108, 160, x)
        up = step(206, 178, y) * step(96, 80, x)
        nape = step(174, 158, y)
        w.put("neck", up * (1 - nape)).put("head", up * nape)
        w.put("hips", back * (1 - up)).put("chest", (1 - back) * (1 - up))
    elif part.name == "head":
        ear = step(17, 8, np.hypot((x - 74) * 1.5, y - 134)) * 0.6
        # La criniera: sopra la fronte, sempre di piu' verso le punte.
        fire = step(124, 98, y + np.clip(40 - x, 0, 40) * 0.2 - step(80, 100, x) * 22) * 0.85 * (1 - ear)
        far = step(58, 86, x) * fire
        tip = step(90, 118, x) * far
        w.put("flame", fire - far).put("flame2", far - tip).put("flame3", tip).put("ear_near", ear).put("head", 1 - ear - fire)
    elif part.name == "mouth":
        low = step(166, 170, y) * step(44, 36, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "jaw":
        low = step(171, 180, y)
        w.put("goatee", low).put("jaw", 1 - low)
    elif part.name in ("tail", "mantle"):
        w.chain(part.bones, 3.0)
    else:
        w.leg(part.bones, -5.0, 0.0)


STANCE = {}
GAINS = {"neck.giro": 0.75, "body.y": 0.8, "body.giro": 0.8}


def clips():
    return rig_moves.tuned({**rig_moves.clips(down=22.0, nod=40.0, chin=12.0, rump=2.0), evolve.EMERGE: evolve.unveil()}, GAINS, STANCE, 0.8)
