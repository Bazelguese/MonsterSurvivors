"""Ricetta di Ramofolgore (cervo, stadio 3): il cervo col palco enorme, muschio che pende e fulmini fra i rami. I fulmini sono
pezzi a parte: si accendono e si spengono. Si sforna con python3 tools/rig_bake.py ramofolgore."""

import rig_cut
import rig_deer
import rig_deer_king
import rig_moves
from rig_core import Part, dust, near_to, smooth_shape, step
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
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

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
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("moss0", 0.35, 70.0, 5.0), ("moss1", 0.4, 60.0, 4.5), ("moss2", 0.4, 64.0, 4.5), ("moss3", 0.45, 52.0, 4.0), ("ear_near", 0.2, 170.0, 10.0), ("tail1", 0.25, 150.0, 9.0)]

LIGHT, MID, DARK, SUN = (164, 180, 76), (119, 124, 46), (92, 99, 24), (255, 219, 50)
FAR = [(18, 20), (40, 8), (60, 4), (80, 6), (80, 22), (72, 30), (76, 40), (79, 44), (78, 56), (72, 64), (75, 71), (80, 76), (72, 77), (62, 79), (59, 84), (58, 99), (46, 99), (40, 82), (26, 64), (18, 46)]
FAR_BOLT = [(18, 36), (40, 10), (60, 8), (63, 26), (66, 34), (66, 74), (56, 74), (18, 50)]
EAR = [(95, 77), (116, 77), (119, 80), (114, 87), (102, 92), (95, 90)]
NEAR = [(75, 78), (74, 52), (80, 0), (256, 0), (256, 120), (170, 118), (150, 112), (116, 110), (113, 104), (113, 90), (117, 84), (117, 76), (95, 76), (95, 81), (82, 80)]
HEAD = [(48, 100), (58, 92), (59, 84), (62, 79), (72, 77), (82, 80), (95, 80), (95, 90), (101, 91), (100, 97), (92, 106), (84, 110), (79, 112), (76, 118), (48, 118)]
FRONT_FAR = [(66, 170), (80, 165), (90, 176), (101, 182), (108, 196), (107, 214), (100, 242), (66, 244), (66, 232), (86, 210), (88, 196)]
FRONT = [(109.5, 157), (116, 146), (138, 146), (141, 158), (140, 180), (143, 200), (145, 215), (142, 232), (145, 244), (134, 256), (112, 256), (117, 240), (123, 214), (122, 200), (112, 182)]
HIND_FAR = [(142, 182), (158, 177), (180, 196), (180, 234), (144, 234), (146, 222), (160, 206), (162, 197), (150, 192)]
HIND = [(156.5, 158), (164, 146), (190, 142), (200, 152), (200, 180), (216, 196), (218, 250), (184, 250), (184, 236), (196, 222), (197, 206), (182, 197), (166, 187), (158, 175)]
TAIL = [(191, 133), (198, 128), (205, 119), (210, 122), (206, 138), (198, 148), (194, 143)]
CROWN = smooth_shape([(60, 90), (61, 80), (70, 74), (84, 74), (96, 76), (103, 83), (103, 92), (98, 98), (86, 93)])
NECK = smooth_shape([(78, 122), (78, 109), (82, 100), (90, 95), (97, 96), (101, 105), (102, 118), (90, 126)])
BELLY = smooth_shape([(73, 150), (75.5, 162), (82, 170), (92, 175), (104, 178.5), (118, 181), (136, 179), (158, 177), (176, 180), (192, 176), (197.5, 162), (197, 144), (180, 138), (150, 148), (110, 150)])
BELLY_LIGHT = smooth_shape([(108, 146), (114, 164), (124, 171), (138, 170), (158, 168), (178, 170), (189, 164), (192, 146), (180, 136), (150, 140)])
# Le gambe di la' sono intere anche dove da fermo le copre qualcosa.
FAR_LEG = smooth_shape([(81, 184), (76, 173), (73.5, 163), (80, 155), (92, 153), (102, 161), (105.5, 178), (104, 192), (95, 197), (87, 191)])
FAR_THIGH = smooth_shape([(148, 188), (144, 175), (149, 164), (161, 159), (174, 163), (181, 176), (181, 190), (175, 201), (165, 197), (156, 192)])
# I rami, dove li copre un fulmine: quando si spegne il palco non resta a pezzi.
NEAR_WOOD = [([(84, 74), (98, 68), (112, 64), (130, 60), (148, 58), (164, 55), (180, 55), (193, 54)], 12), ([(148, 58), (156, 44), (161, 28), (152, 16)], 9), ([(103, 64), (106, 48)], 8), ([(128, 60), (136, 42)], 8), ([(192, 54), (197, 42)], 8)]
FAR_WOOD = [([(64, 78), (59, 62), (54, 46), (52, 32), (60, 22)], 11), ([(54, 62), (42, 56)], 8), ([(53, 46), (42, 39)], 8), ([(59, 62), (68, 48)], 8), ([(55, 42), (66, 34)], 7)]


def build_parts(src):
    dust(src, 12)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.8)
    gold = lambda c: (c[..., 0] > 0.74) & (c[..., 1] > 0.62) & (c[..., 2] < c[..., 0] * 0.88)
    halo = lambda c: (c.min(-1) > 0.42) & (c[..., 2] > c[..., 1] * 0.66)      # il chiarore attorno, che spento resterebbe sui rami
    lit = poly([(0, 0), (256, 0), (256, 80), (90, 80), (66, 76), (0, 76)]) & (src[..., 3] > 0.5)
    core = lit & gold(src[..., :3])
    lit = core | (lit & halo(src[..., :3]) & near_to(core, 5.0)) | (lit & (src[..., 0] > src[..., 1] * 1.03) & (src[..., 0] > 0.3) & near_to(core, 2.0))
    glow_far = Part("bolt_far", ["bolt_far"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0, keeps=True)
    glow = Part("bolt_near", ["bolt_near"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0, keeps=True)
    glow_far.take_mask(src, lit & poly(FAR_BOLT))
    glow.take_mask(src, lit & ~poly(FAR_BOLT))
    horn_far, horn = new("horn_far", ["horn_far", "moss0"]), new("horn_near", ["horn_near", "moss1", "moss2", "moss3"])
    for part, wood in ((horn_far, FAR_WOOD), (horn, NEAR_WOOD)):
        for tone, share_of in ((DARK, 1.0), ((147, 163, 52), 0.5)):
            for points, width in wood:
                part.stroke(points, width * share_of, tone)
    horn_far.fill(smooth_shape([(56, 84), (58, 72), (68, 68), (77, 74), (76, 84), (66, 90)]), DARK)
    horn.fill(smooth_shape([(76, 78), (78, 68), (92, 64), (102, 72), (96, 82), (84, 85)]), DARK)
    ff, hf = new("front_far", ["ff1", "ff2", "ff3"]).fill(FAR_LEG, MID), new("hind_far", ["hf1", "hf2", "hf3"]).fill(FAR_THIGH, MID)
    tail = new("tail", ["tail1"]).fill(smooth_shape([(185, 145), (185, 133), (194, 128), (203, 134), (202, 144), (193, 149)]), MID)
    fn, hn = new("front_near", ["fn1", "fn2", "fn3"]), new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    ear = new("ear_near", ["ear_near"])
    head = new("head", ["head"]).fill(CROWN, DARK).fill(smooth_shape([(88, 96), (90, 84), (98, 78), (104, 84), (103, 94), (96, 100)]), LIGHT)
    body = new("body", ["neck", "chest", "body", "hips"]).fill(NECK, MID).fill(BELLY, MID).fill(BELLY_LIGHT, LIGHT).fill(smooth_shape([(98, 148), (106, 148), (113, 162), (116, 176), (112, 180), (102, 178)]), SUN)
    rig_cut.share(src, [(ear, EAR), (horn, NEAR), (head, HEAD), (horn_far, FAR), (fn, FRONT), (hn, HIND), (body, None), (tail, TAIL), (hf, HIND_FAR), (ff, FRONT_FAR)], INK_MAX, 4.4, without=lit)
    lid = rig_deer.lid(new("lid", ["lid"]), 82.5, 97.5, 7.8, 7.4, SKIN, SKIN_DARK)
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
