"""Ricetta di Ramofolgore (cervo, stadio 3): il cervo col palco enorme, muschio che pende e fulmini fra i rami. I fulmini sono
pezzi a parte: si accendono e si spengono. Si sforna con python3 tools/rig_bake.py ramofolgore."""

import rig_deer
import rig_deer_king
import rig_moves
from rig_core import Part, dust, smooth_shape, step
from rig_four import Four

NAME = "cervo_3"
PICTURE = "cervo_3"
BLOCK = 1.0
INK = (4, 6, 2)
INK_MAX = 0.12
INK_REACH = 4.6
SPUR = 6.0
TIDY = True
CRUMBS = 30
SKIN, SKIN_DARK = (164, 176, 74), (132, 142, 56)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (150, 178), (148, 140)),
    ("hips", "body", (182, 164), (188, 132)),
    ("chest", "body", (114, 164), (106, 130)),
    ("neck", "chest", (102, 134), (92, 104)),
    ("head", "neck", (90, 100), (58, 104)),
    ("horn_far", "head", (64, 76), (46, 30)), ("horn_near", "head", (86, 78), (190, 50)),
    ("bolt_far", "horn_far", (62, 70), (50, 20)), ("bolt_near", "horn_near", (98, 68), (170, 30)),
    ("moss0", "horn_far", (54, 78), (53, 98)), ("moss1", "horn_near", (121, 74), (121, 110)), ("moss2", "horn_near", (143, 74), (143, 100)), ("moss3", "horn_near", (180, 64), (180, 114)),
    ("ear_near", "head", (95, 86), (116, 79)),
    ("lid", "head", (82, 90), (82, 105)),
    ("tail1", "hips", (192, 140), (206, 122)),
    ("fn1", "chest", (126, 158), (134, 202)), ("fn2", "fn1", (134, 202), (131, 238)), ("fn3", "fn2", (131, 238), (121, 250)),
    ("ff1", "chest", (94, 172), (98, 202)), ("ff2", "ff1", (98, 202), (92, 228)), ("ff3", "ff2", (92, 228), (75, 238)),
    ("hn1", "hips", (182, 158), (206, 198)), ("hn2", "hn1", (206, 198), (204, 226)), ("hn3", "hn2", (204, 226), (191, 240)),
    ("hf1", "hips", (158, 176), (172, 199)), ("hf2", "hf1", (172, 199), (166, 217)), ("hf3", "hf2", (166, 217), (153, 228)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("moss0", 0.35, 70.0, 5.0), ("moss1", 0.4, 60.0, 4.5), ("moss2", 0.4, 64.0, 4.5), ("moss3", 0.45, 52.0, 4.0), ("ear_near", 0.2, 170.0, 10.0), ("tail1", 0.25, 150.0, 9.0)]

FAR = [(18, 36), (40, 10), (60, 4), (80, 6), (80, 22), (72, 30), (76, 40), (79, 44), (78, 56), (71, 64), (74, 72), (80, 76), (70, 80), (62, 84), (60, 92), (59, 99), (48, 99), (47, 86), (40, 82), (38, 66), (26, 64), (26, 48), (18, 46)]
FAR_BOLT = [(18, 36), (40, 10), (60, 8), (63, 26), (66, 34), (66, 74), (56, 74), (18, 50)]
EAR = [(92, 84), (99, 77), (116, 76), (119, 80), (113, 85), (100, 91), (92, 91)]
NEAR = [(76, 76), (74, 52), (80, 0), (240, 0), (240, 120), (170, 117), (150, 117), (123, 113.5), (116, 108), (112, 107), (112, 86), (118, 80), (115, 76), (99, 77), (92, 83), (84, 80)]
HEAD = [(57, 84), (62, 78), (78, 77), (90, 81), (92, 86), (92, 91), (101, 91), (100, 98), (93, 107), (84, 111), (74, 113), (60, 114), (55, 108), (59, 100)]
FRONT_FAR = [(80, 166), (92, 176), (101, 182), (102, 192), (107, 202), (103, 212), (96, 222), (99, 234), (88, 238), (80, 242), (70, 241), (70, 235), (84, 222), (89, 208), (88, 196), (80, 180)]
FRONT = [(110, 160), (116, 146), (138, 146), (140, 160), (139, 180), (142, 196), (144, 210), (141, 226), (140, 236), (143, 242), (139, 247), (134, 252), (119, 255), (116, 248), (121, 240), (125, 212), (120, 196), (113, 182), (110, 172)]
HIND_FAR = [(140, 180), (150, 176), (158, 176), (164, 184), (180, 197), (174, 208), (170, 222), (174, 228), (162, 231), (149, 231), (147, 226), (160, 214), (164, 200), (152, 192)]
HIND = [(156, 160), (164, 146), (190, 140), (198, 150), (198, 180), (214, 196), (214, 212), (211, 224), (215, 234), (206, 241), (200, 244), (187, 244), (185, 238), (196, 226), (197, 206), (190, 198), (176, 194), (164, 184), (157, 174)]
TAIL = [(190, 131), (196, 126), (206, 121), (210, 124), (206, 138), (198, 147), (191, 142)]


def build_parts(src):
    dust(src, 12)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: (c[..., 1] > 0.36) & (c[..., 2] < c[..., 1] * 0.62) & (c[..., 0] < 0.74)
    bolt = lambda c: (c[..., 0] > 0.74) & (c[..., 1] > 0.62) & (c[..., 2] < c[..., 0] * 0.88)
    glow_far = new("bolt_far", ["bolt_far"]).reach(outlined=False, exact=True, grow=0.0)
    glow_far.take_mask(src, poly(FAR_BOLT) & bolt(src[..., :3]))
    glow = new("bolt_near", ["bolt_near"]).reach(outlined=False, exact=True, grow=0.0)
    glow.take_mask(src, poly([(62, 0), (240, 0), (240, 80), (90, 80), (90, 50), (62, 40)]) & ~poly(FAR_BOLT) & bolt(src[..., :3]))
    lights = [glow_far, glow]
    horn_far = new("horn_far", ["horn_far", "moss0"]).reach(smooth_shape([(56, 82), (58, 68), (70, 66), (78, 76), (74, 90), (62, 92)]))
    horn_far.take_rest(src, FAR, lights)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(82, 186), (80, 164), (92, 154), (106, 162), (106, 186), (94, 194)]), like=skin)
    ff.take(src, FRONT_FAR)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(142, 188), (142, 166), (158, 156), (176, 166), (182, 188), (172, 200)]), like=skin)
    hf.take(src, HIND_FAR)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(182, 146), (182, 132), (196, 128), (204, 138), (196, 152)]))
    tail.take(src, TAIL)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(112, 170), (112, 146), (124, 136), (138, 144), (140, 170), (126, 182)]), like=skin, outlined=False)
    fn.take(src, FRONT)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"]).reach(smooth_shape([(160, 170), (160, 144), (178, 132), (197, 142), (198, 170), (182, 184)]), like=skin, outlined=False)
    hn.take(src, HIND)
    ear = new("ear_near", ["ear_near"]).reach(like=skin, outlined=False)
    ear.take(src, EAR)
    head = new("head", ["head"]).reach(smooth_shape([(62, 84), (64, 72), (80, 68), (100, 72), (106, 84), (100, 94), (80, 92)]), like=skin)
    head.take(src, HEAD)
    others = [horn_far, ff, hf, tail, fn, hn, ear, head] + lights
    horn = new("horn_near", ["horn_near", "moss1", "moss2", "moss3"]).reach(smooth_shape([(76, 76), (80, 64), (94, 62), (104, 74), (94, 84)]))
    horn.take_rest(src, NEAR, others)
    body = new("body", ["neck", "chest", "body", "hips"]).reach(smooth_shape([(76, 120), (76, 98), (88, 86), (104, 92), (108, 112), (92, 128)]), smooth_shape([(84, 172), (108, 146), (150, 142), (186, 138), (197, 158), (194, 184), (172, 192), (142, 178), (118, 184)]), like=skin)
    body.take_rest(src, [(68, 112), (96, 96), (103, 108), (116, 108.5), (123, 114), (150, 118), (170, 117), (190, 122), (212, 124), (200, 192), (170, 184), (142, 178), (120, 180), (82, 172), (64, 160)], others + [horn])
    lid = rig_deer.lid(new("lid", ["lid"]), 82.5, 97.5, 7.6, 7.2, SKIN, SKIN_DARK)
    return [ff, hf, tail, body, hn, fn, horn_far, glow_far, head, lid, ear, horn, glow]


def poly(points):
    from rig_core import poly_mask
    return poly_mask(points) > 0.5


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "horn_far":
        low = step(78, 88, y)
        w.put("moss0", low).put("horn_far", 1 - low)
    elif part.name == "horn_near":
        rest = 1.0
        for bone, left, right, top in (("moss1", 112, 131, 74), ("moss2", 132, 156, 78), ("moss3", 164, 194, 66)):
            much = step(top, top + 14, y) * step(left - 4, left, x) * step(right + 4, right, x)
            w.put(bone, much)
            rest = rest - much
        w.put("horn_near", rest)
    else:
        rig_deer.weigh(part, w, neck=((142, 112), (120, 100)), hips=(162, 192), chest=(150, 118), rump=(166, 142))


def clips():
    return rig_deer_king.clips(Four(BONES, middle=(144, 160)))
