"""Ricetta di Solecorsa (clamidosauro, stadio 3): un bestione corazzato che porta un sole attorno alla testa. L'anello di fuoco e'
un pezzo solo che gira, dietro la testa e davanti alle spalle, intero anche dove non si vede. Si sforna con
python3 tools/rig_bake.py solecorsa."""

import numpy as np

import rig_lizard_sun
import rig_moves
from rig_core import Part, around, ellipse, grid, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "clamidosauro_3"
PICTURE = "clamidosauro_3"
BLOCK = 1.0
INK = (2, 3, 5)
INK_MAX = 0.13
INK_REACH = 6.5
SPUR = 9.0
TIDY = True
CRUMBS = 4
ROLES = rig_moves.ROLES
SUN = (106, 84)

BONES = [
    ("body", None, (128, 206), (122, 176)),
    ("chest", "body", (122, 178), (100, 144)),
    ("neck", "chest", (90, 146), (88, 116)),
    ("sun", "neck", SUN, (106, 14)),
    ("gust1", "neck", (54, 112), (28, 92)), ("gust2", "neck", (102, 118), (194, 66)),
    ("head", "neck", (92, 112), (76, 74)),
    ("tail1", "body", (160, 180), (200, 158)), ("tail2", "tail1", (200, 158), (218, 116)), ("tail3", "tail2", (218, 116), (217, 72)), ("tail4", "tail3", (217, 72), (206, 34)),
    ("arm1", "chest", (128, 154), (138, 178)), ("arm2", "arm1", (138, 178), (110, 204)),
    ("armf1", "chest", (66, 148), (58, 172)), ("armf2", "armf1", (58, 172), (38, 190)),
    ("hn1", "body", (158, 178), (152, 214)), ("hn2", "hn1", (152, 214), (174, 228)), ("hn3", "hn2", (174, 228), (168, 240)),
    ("hf1", "body", (88, 184), (76, 212)), ("hf2", "hf1", (76, 212), (90, 234)), ("hf3", "hf2", (90, 234), (64, 246)),
]
LEGS = [("hf1", "hf2", "hf3", -1), ("hn1", "hn2", "hn3", -1)]
LOOSE = [("tail3", 0.12, 110.0, 9.0), ("tail4", 0.2, 100.0, 8.0)]

HEAD = [(43, 90), (47, 76), (58, 73), (64, 66), (80, 64), (100, 66), (110, 74), (120, 74), (121, 86), (126, 94), (125, 106), (121, 118), (104, 118), (100, 120), (84, 126), (72, 120), (58, 116), (48, 106), (44, 98)]
THROAT = [(70, 120), (84, 114), (104, 116), (112, 126), (104, 130), (94, 137), (86, 146), (79, 146), (74, 134)]
GUST1 = [(24, 100), (28, 88), (41, 79), (43, 92), (47, 107), (54, 117), (40, 115), (28, 108)]
GUST2 = [(97, 118), (104, 115), (122, 117), (134, 111), (146, 99), (162, 92), (178, 82), (176, 70), (184, 64), (198, 60), (199, 66), (192, 76), (198, 88), (194, 100), (182, 112), (164, 124), (140, 131), (120, 130), (108, 126)]
RING = [(36, 50), (60, 6), (110, 0), (150, 8), (178, 40), (180, 80), (178, 118), (168, 136), (152, 148), (138, 153), (118, 153), (102, 151), (92, 143), (78, 143), (68, 141), (50, 138), (36, 124), (38, 114), (40, 80), (36, 66)]
ARM = [(104, 172), (112, 162), (122, 158), (132, 149), (141, 151), (145, 166), (148, 174), (144, 186), (133, 194), (128, 202), (121, 210), (114, 207), (112, 202), (108, 211), (103, 207), (102, 195), (96, 201), (91, 194), (94, 182)]
FAR_ARM = [(60, 136), (66, 142), (64, 152), (66, 165), (71, 172), (66, 182), (56, 182), (54, 192), (46, 193), (44, 196), (33, 193), (26, 188), (26, 175), (31, 168), (37, 160), (39, 151), (50, 145), (56, 146)]
LEG = [(141, 184), (148, 168), (160, 164), (170, 172), (176, 192), (182, 202), (182, 214), (187, 227), (189, 236), (182, 243), (172, 245), (162, 242), (160, 231), (150, 229), (141, 218), (136, 204), (136, 194)]
FAR_LEG = [(80, 177), (86, 182), (90, 192), (104, 206), (100, 213), (109, 218), (107, 232), (106, 251), (80, 256), (55, 247), (59, 236), (77, 231), (76, 222), (62, 215), (58, 204), (66, 186)]
TAIL = [(150, 150), (168, 156), (184, 152), (197, 138), (205, 118), (209, 90), (206, 60), (200, 36), (206, 28), (214, 32), (223, 50), (230, 80), (232, 110), (227, 140), (219, 165), (205, 189), (184, 202), (178, 204), (174, 184), (164, 166)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    x, y = grid()
    ice = lambda c: (c[..., 2] > c[..., 0] - 0.02) & (c[..., :3].max(-1) > 0.3)
    warm = src[..., 0] > src[..., 2] + 0.12
    pale = (src[..., :3].min(-1) > 0.72)
    round_ = np.hypot(x - SUN[0], y - SUN[1])
    gust1 = new("gust1", ["gust1"]).reach(outlined=False, exact=True, grow=0.0)
    gust1.take_mask(src, (poly_mask(GUST1) > 0.5) & (src[..., 1] > 0.6))
    gust2 = new("gust2", ["gust2"]).reach(outlined=False, exact=True, grow=0.0)
    gust2.take_mask(src, (poly_mask(GUST2) > 0.5) & (src[..., 1] > 0.6) & (src[..., 2] > 0.55))
    skin = src.copy()
    skin[..., 3] *= ~warm
    skin[..., 3] *= ~((x > 128) & (x < 149) & (y > 141) & (y < 152) & (src[..., 0] > src[..., 2] + 0.01))
    armf = new("arm_far", ["armf1", "armf2"]).reach(smooth_shape([(52, 160), (54, 142), (68, 136), (80, 150), (78, 168), (64, 176)]), like=ice)
    armf.take(skin, FAR_ARM)
    hf = new("hind_far", ["body", "hf1", "hf2", "hf3"]).reach(smooth_shape([(64, 206), (70, 182), (88, 172), (104, 186), (104, 206), (84, 220)]), like=ice, outlined=False)
    hf.take(skin, FAR_LEG)
    tail = new("tail", ["body", "tail1", "tail2", "tail3", "tail4"]).reach(smooth_shape([(130, 190), (140, 160), (160, 152), (182, 158), (184, 192), (160, 206)]), like=ice)
    tail.take(skin, TAIL)
    hn = new("hind_near", ["body", "hn1", "hn2", "hn3"]).reach(smooth_shape([(136, 206), (142, 178), (158, 162), (174, 176), (180, 204), (156, 220)]), like=ice, outlined=False)
    hn.take(skin, LEG)
    arm = new("arm", ["chest", "arm1", "arm2"]).reach(smooth_shape([(112, 170), (117, 159), (130, 153), (141, 158), (143, 172), (126, 178)]), like=ice, outlined=False, grow=1.0)
    arm.take(skin, ARM)
    head = new("head", ["head"]).reach(smooth_shape([(84, 108), (112, 106), (119, 110), (117, 119), (104, 123), (84, 124)]), like=ice, grow=0.0)
    head.take_mask(src, (poly_mask(HEAD) > 0.5) & ~warm & ~(pale & (round_ > 24) & (src[..., 2] < src[..., 0] + 0.012)))
    throat = new("throat", ["neck"]).reach(smooth_shape([(74, 134), (76, 110), (90, 102), (106, 110), (106, 126), (88, 142)]), like=ice, outlined=False)
    throat.take_mask(src, (poly_mask(THROAT) > 0.5) & ~warm)
    front = [gust1, gust2, armf, hf, tail, hn, arm, head, throat]
    front_mask = np.max([p.real[..., 3] for p in front], 0) > 0.5
    flame = (poly_mask(RING) > 0.5) & (warm | (pale & (round_ < 84))) & ~front_mask
    ring = new("ring", ["sun"]).reach(outlined=False, exact=True, grow=0.0)
    ring.take_mask(src, flame)
    # Il sole gira: dietro la testa e le spalle dev'essere intero, fatto delle sue stesse fiamme.
    ring.under = around(src, SUN, flame, (poly_mask(ellipse(SUN[0], SUN[1], 88, 88)) > 0.5) & (src[..., 3] > 0.5) & ~flame)
    ring.under[round_ < 26] = (1.0, 0.86, 0.62, 1.0)
    body = new("body", ["neck", "chest", "body"]).reach(smooth_shape([(74, 152), (76, 124), (92, 112), (108, 122), (112, 146), (92, 156)]), smooth_shape([(62, 160), (68, 138), (100, 130), (134, 140), (160, 160), (172, 186), (164, 210), (130, 214), (100, 208), (76, 192)]), like=ice)
    body.take_rest(skin, [(58, 138), (64, 132), (140, 144), (152, 150), (172, 164), (180, 200), (142, 218), (104, 212), (86, 192), (76, 176), (66, 172)], front + [ring])
    return [armf, tail, body, hn, hf, arm, ring, throat, head, gust1, gust2]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = step(146, 122, y)
        low = step(150, 190, 0.35 * (x - 60) + 0.8 * y + 8)
        w.put("neck", up).put("chest", (1 - up) * (1 - low)).put("body", (1 - up) * low)
    elif part.name in ("hind_near", "hind_far"):
        w.leg(part.bones[1:], -6.0, 3.0)
        top = step(204, 178, y)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name == "arm":
        w.chain(part.bones[1:], 5.0)
        top = step(166, 152, y)
        w.w *= (1 - top)[:, None]
        w.put("chest", top)
    elif part.name == "tail":
        w.chain(part.bones[1:], 9.0)
        root = step(178, 156, x)
        w.w *= (1 - root)[:, None]
        w.put("body", root)
    else:
        w.chain(part.bones, 5.0)


def clips():
    return rig_lizard_sun.clips(Four(BONES, middle=(118, 170), shoulder=(100, 156), whip=[0.25, 0.25, 0.25, 0.25]), BONES, PICTURE)
