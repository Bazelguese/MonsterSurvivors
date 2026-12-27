"""Ricetta di Collarino (clamidosauro, stadio 1): una lucertolina timida col collare chiuso come una sciarpa. Il disegno guarda a
destra (FLIPPED) ed e' a quadretti da tre pixel; le misure sono quelle del disegno. Si sforna con python3 tools/rig_bake.py collarino."""

import rig_lizard_shy
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "clamidosauro_1"
PICTURE = "clamidosauro_1"
FLIPPED = True
BLOCK = 3.0
INK = (2, 4, 6)
INK_MAX = 0.13
INK_REACH = 7.5
SPUR = 9.0
TIDY = True
CRUMBS = 10
ICE, SLATE = (184, 208, 226), (140, 164, 184)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (138, 214), (138, 172)),
    ("hips", "body", (120, 200), (104, 176)),
    ("chest", "body", (158, 196), (176, 160)),
    ("neck", "chest", (186, 152), (178, 108)),
    ("collar", "neck", (168, 100), (160, 142)),
    ("head", "neck", (166, 92), (198, 52)),
    ("jaw", "head", (156, 80), (226, 72)),
    ("lid", "head", (166, 36), (166, 72)),
    ("tail1", "hips", (100, 196), (70, 216)), ("tail2", "tail1", (70, 216), (34, 220)), ("tail3", "tail2", (34, 220), (7, 192)),
    ("fn1", "chest", (170, 164), (160, 200)), ("fn2", "fn1", (160, 200), (165, 236)), ("fn3", "fn2", (165, 236), (186, 246)),
    ("ff1", "chest", (208, 164), (222, 196)), ("ff2", "ff1", (222, 196), (226, 226)), ("ff3", "ff2", (226, 226), (246, 234)),
    ("hn1", "hips", (106, 188), (110, 214)), ("hn2", "hn1", (110, 214), (92, 236)), ("hn3", "hn2", (92, 236), (112, 246)),
    ("hf1", "hips", (134, 192), (162, 206)), ("hf2", "hf1", (162, 206), (176, 222)), ("hf3", "hf2", (176, 222), (198, 226)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail2", 0.15, 150.0, 10.0), ("tail3", 0.25, 130.0, 9.0), ("collar", 0.2, 140.0, 9.0)]

HEAD = [(112, 44), (120, 36), (136, 30), (152, 20), (172, 18), (188, 14), (204, 14), (216, 24), (228, 38), (236, 50), (236, 60), (214, 61), (206, 68), (188, 67), (174, 73), (168, 80), (158, 81), (150, 96), (140, 92), (122, 84), (112, 76)]
JAW = [(158, 81), (168, 80), (174, 73), (188, 67), (206, 68), (214, 61), (236, 60), (232, 74), (216, 86), (196, 96), (190, 102), (160, 102), (148, 97)]
COLLAR = [(118, 90), (124, 84), (140, 92), (150, 97), (160, 101), (188, 101), (192, 108), (194, 118), (190, 128), (184, 140), (172, 147), (150, 145), (134, 138), (124, 126)]
FRONT = [(156, 158), (164, 150), (184, 148), (186, 164), (180, 178), (172, 190), (171, 204), (171, 224), (176, 232), (190, 234), (198, 241), (194, 248), (182, 256), (154, 256), (153, 226), (152, 214), (152, 190), (156, 178)]
FRONT_FAR = [(210, 172), (217, 158), (232, 172), (238, 184), (238, 216), (252, 220), (256, 230), (252, 242), (234, 246), (214, 236), (214, 208), (210, 184)]
HIND = [(92, 190), (104, 182), (118, 185), (122, 196), (122, 214), (112, 220), (106, 226), (108, 232), (118, 238), (116, 250), (104, 256), (76, 256), (76, 232), (86, 228), (88, 212), (97, 203)]
HIND_FAR = [(172, 200), (178, 197), (190, 192), (194, 198), (190, 208), (188, 213), (204, 215), (204, 230), (192, 236), (178, 232), (171, 224)]
TAIL = [(0, 186), (10, 184), (30, 204), (54, 203), (74, 192), (86, 180), (94, 182), (92, 190), (97, 203), (88, 212), (86, 226), (64, 238), (42, 238), (18, 226), (4, 214)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    thick = {"line": 6.0, "grow": 8.0}
    ice = lambda c: (c[..., 2] > 0.35) & (c[..., 2] > c[..., 0] + 0.05)
    sand = lambda c: (c[..., 0] > 0.5) & (abs(c[..., 0] - c[..., 2]) < 0.12)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(200, 178), (200, 156), (214, 148), (228, 162), (232, 188), (214, 194)]), like=ice, **thick)
    ff.take(src, FRONT_FAR)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(122, 200), (126, 184), (146, 184), (176, 196), (184, 214), (172, 222), (150, 214)]), like=ice, **thick)
    hf.take(src, HIND_FAR)
    tail = new("tail", ["hips", "tail1", "tail2", "tail3"]).reach(smooth_shape([(84, 212), (88, 186), (106, 178), (116, 196), (106, 214)]), like=ice, **thick)
    tail.take(src, TAIL)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"]).reach(smooth_shape([(92, 206), (94, 184), (108, 176), (122, 186), (122, 208), (106, 218)]), like=ice, outlined=False, **thick)
    hn.take(src, HIND)
    fn = new("front_near", ["chest", "fn1", "fn2", "fn3"]).reach(smooth_shape([(154, 184), (156, 158), (170, 148), (186, 158), (182, 184), (166, 196)]), like=ice, outlined=False, **thick)
    fn.take(src, FRONT)
    head = new("head", ["head"]).reach(smooth_shape([(150, 84), (160, 70), (190, 60), (216, 56), (222, 62), (196, 72), (172, 84)]), like=ice, **thick)
    head.take(src, HEAD)
    jaw = new("jaw", ["jaw"]).reach(like=ice, **thick)
    jaw.fill([(150, 82), (162, 68), (186, 58), (214, 54), (228, 62), (206, 76), (170, 90)], (96, 34, 52))
    jaw.take(src, JAW)
    collar = new("collar", ["collar"]).reach(smooth_shape([(126, 98), (138, 86), (168, 84), (192, 92), (196, 112), (160, 120)]), like=sand, **thick)
    collar.take(src, COLLAR)
    others = [ff, hf, tail, hn, fn, head, jaw, collar]
    body = new("body", ["neck", "chest", "body", "hips"]).reach(smooth_shape([(158, 150), (158, 112), (168, 92), (186, 94), (200, 112), (208, 140), (200, 156)]), smooth_shape([(92, 200), (98, 180), (130, 172), (172, 162), (186, 170), (178, 196), (150, 212), (112, 212)]), **thick)
    body.take_rest(src, [(84, 180), (108, 158), (142, 140), (184, 138), (188, 126), (190, 100), (200, 101), (216, 120), (216, 134), (222, 160), (212, 184), (194, 192), (176, 204), (152, 220), (116, 218), (120, 200), (96, 200)], others)
    lid = new("lid", ["lid"])
    lid.fill(ellipse(166, 54, 17, 17.5), ICE)
    lid.fill(ellipse(166, 60, 15.5, 11), SLATE)
    lid.stroke([(166 + 15 * a, 54 + 17 * (0.66 - 0.5 * a * a)) for a in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 6.0)
    return [ff, hf, tail, body, hn, fn, collar, jaw, head, lid]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = step(158, 122, y) * step(150, 172, x)
        back, front = step(126, 98, x), step(142, 172, x)
        w.put("neck", up).put("hips", (1 - up) * back).put("chest", (1 - up) * front).put("body", (1 - up) * (1 - back) * (1 - front))
    elif part.name in ("hind_near", "front_near"):
        w.leg(part.bones[1:], -6.0, 3.0)
        top = step(208, 190, y) if part.name == "hind_near" else step(182, 160, y)
        w.w *= (1 - top)[:, None]
        w.put(part.bones[0], top)
    elif part.name.startswith(("front", "hind")):
        w.leg(part.bones, -6.0, 3.0)
    elif part.name == "tail":
        w.chain(part.bones[1:], 8.0)
        root = step(88, 104, x)
        w.w *= (1 - root)[:, None]
        w.put("hips", root)
    else:
        w.chain(part.bones, 4.0)


def clips():
    # Il disegno guarda a destra: per i conti le ossa si specchiano.
    flip = [(name, parent, (256 - x, y), (256 - u, v)) for name, parent, (x, y), (u, v) in BONES]
    return rig_lizard_shy.clips(Four(flip, middle=(116, 178), whip=[0.25, 0.35, 0.4]), flip, PICTURE)
