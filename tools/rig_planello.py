"""Ricetta di Planello (scoiattolo, stadio 2): dritto su due zampe, con la membrana di nuvola che gli pende dalle braccia come un
mantello. La membrana sta attaccata da una parte al fianco e dall'altra alla stecca: alzando la stecca si apre. Si sforna con
python3 tools/rig_bake.py planello."""

import numpy as np

import rig_moves
import rig_squirrel_cape
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four
from rig_scossetto import lightning

NAME = "scoiattolo_2"
PICTURE = "scoiattolo_2"
BLOCK = 1.0
INK = (4, 2, 4)
INK_MAX = 0.075
INK_REACH = 5.2
SPUR = 10.0
TIDY = True
CRUMBS = 4
SKIN, SKIN_DARK = (104, 90, 103), (68, 56, 66)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (96, 212), (94, 166)),
    ("chest", "body", (94, 166), (92, 118)),
    ("head", "chest", (86, 110), (72, 68)),
    ("hair", "head", (66, 50), (126, 28)),
    ("ear_near", "head", (107, 68), (116, 44)),
    ("lid_far", "head", (49, 74), (49, 87)), ("lid_near", "head", (81, 71), (81, 95)),
    ("tail1", "body", (120, 200), (160, 160)), ("tail2", "tail1", (160, 160), (160, 104)), ("tail3", "tail2", (160, 104), (200, 76)), ("tail4", "tail3", (200, 76), (228, 116)),
    ("zap1", "hair", (78, 46), (84, 30)), ("zap2", "tail2", (148, 140), (160, 96)),
    ("cloak1", "chest", (106, 110), (152, 156)), ("cloak2", "cloak1", (152, 156), (200, 190)), ("cloak3", "cloak2", (200, 190), (250, 221)),
    ("cloaf1", "chest", (58, 144), (32, 196)), ("cloaf2", "cloaf1", (32, 196), (6, 222)),
    ("arm1", "chest", (104, 118), (97, 148)), ("arm2", "arm1", (97, 148), (74, 120)),
    ("armf1", "chest", (62, 128), (50, 147)), ("armf2", "armf1", (50, 147), (32, 121)),
    ("hn1", "body", (108, 176), (116, 212)), ("hn2", "hn1", (116, 212), (132, 240)), ("hn3", "hn2", (132, 240), (122, 250)),
    ("hf1", "body", (72, 180), (74, 210)), ("hf2", "hf1", (74, 210), (80, 234)), ("hf3", "hf2", (80, 234), (56, 244)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near", 0.2, 170.0, 11.0), ("hair", 0.2, 130.0, 8.0)]

HAIR = [(51, 66), (53, 45), (61, 28), (75, 15), (88, 10), (92, 16), (108, 13), (126, 14), (126, 28), (137, 32), (137, 40), (122, 56), (119, 45), (110, 43), (98, 53), (84, 59), (66, 65), (57, 68)]
EAR = [(97, 60), (103, 50), (113, 44), (120, 45), (119, 66), (113, 72), (103, 69)]
HEAD = [(47, 60), (58, 70), (66, 66), (84, 58), (98, 53), (108, 50), (120, 60), (122, 72), (118, 84), (118, 95), (111, 98), (109, 103), (100, 107.5), (88, 109.5), (72, 110.5), (62, 115), (50, 115), (41, 109), (34, 98), (35, 86), (41, 72)]
ARM = [(70, 121), (73, 117), (76, 114.4), (86.5, 114.4), (90, 118), (94, 123), (94, 116), (98, 112), (105, 112), (111, 116), (113, 122), (113, 146), (108, 152), (102, 156.5), (93, 156.5), (86, 150), (83, 142), (80, 135), (77, 130.5), (72, 128), (70, 125)]
FAR_ARM = [(25, 118), (30, 113), (42, 113), (48, 118), (51, 125), (55, 129), (60, 130), (61.5, 140), (60, 146), (55, 150), (50, 155), (45, 155), (39, 152), (36, 144), (35, 137), (32, 131), (25, 130)]
WING = [(107, 98), (110, 103), (112, 109.5), (115, 113.5), (118, 116), (122, 121.5), (128.5, 129), (133, 133.5), (139, 140), (146, 146), (152, 150), (176, 170), (192, 178), (206, 185), (218, 189), (230, 200), (242, 205), (255, 220), (254, 228), (196, 231), (160, 226), (137, 221), (134, 210), (132, 190), (125, 178), (117, 166), (112, 150), (111, 130), (108, 114)]
FAR_WING = [(45, 152), (60, 147), (64, 160), (62, 175), (55, 188), (53, 205), (58, 218), (62, 227), (30, 230), (0, 228), (0, 219), (12, 208), (13, 197), (26, 192), (32, 186), (40, 168)]
TAIL = [(115, 114), (117, 95), (119, 78), (128, 73), (134, 75), (150, 57), (170, 50), (188, 54), (206, 62), (217, 76), (230, 92), (236, 108), (236, 119), (228, 119), (228, 133), (218, 131), (205, 123), (197, 127), (195, 142), (205, 142), (204, 156), (201, 170), (192, 179), (176, 170), (152, 150), (136, 133), (122, 119)]
LEG = [(96, 166), (104, 158), (112, 159), (122, 177), (130, 190), (133, 205), (136, 222), (141, 235), (151, 246), (151, 255), (136, 256), (117, 254), (117, 244), (124, 238), (118, 226), (108, 217), (99, 208), (95, 190)]
FAR_LEG = [(53, 182), (61, 171), (68, 178), (74, 196), (84, 212), (92, 218), (91, 230), (87, 241), (75, 250), (51, 251), (49, 242), (56, 236), (70, 233), (73, 226), (62, 220), (53, 206)]

# L'orlo del mantello, col suo osso: non deve finire sotto terra.
HEM = [((252, 222), "cloak3"), ((230, 228), "cloak3"), ((196, 230), "cloak2"), ((168, 226), "cloak1"), ((3, 224), "cloaf2"), ((30, 228), "cloaf2"), ((138, 220), "body")]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    zap = (src[..., 0] > 0.8) & (src[..., 1] > 0.55) & (src[..., 2] < src[..., 0] * 0.9)
    skin = lambda c: (c[..., 2] < 0.45) & (c[..., 0] - c[..., 2] < 0.06) & (c[..., 0] > c[..., 2] - 0.06)      # mai il giallo dei lampi, ne' l'azzurro del telo
    zap1 = new("zap1", ["zap1"]).reach(outlined=False, exact=True, grow=0.0)
    zap1.take_mask(src, lightning(src, zap, [(56, 30), (78, 22), (88, 30), (101, 31), (101, 42), (84, 50), (58, 62)], 4))
    zap2 = new("zap2", ["zap2"]).reach(outlined=False, exact=True, grow=0.0)
    zap2.take_mask(src, lightning(src, zap, [(137, 80), (182, 80), (182, 104), (164, 118), (160, 162), (134, 162), (134, 110)], 4))
    zaps = [zap1, zap2]
    # La riga scura fra il telo e il corpo e' del corpo: sul telo resterebbe un segno.
    seam = (poly_mask([(60, 146), (68, 146), (66, 217), (54, 217), (49, 206), (49, 192), (55, 174)]) + poly_mask([(103, 138), (113, 138), (124, 170), (140, 228), (118, 228), (106, 180)]) > 0.5) & (src[..., 2] < 0.5)
    cloth_blue = lambda c: c[..., 2] > 0.5
    far_wing = new("wing_far", ["cloaf1", "cloaf2"]).reach(smooth_shape([(48, 156), (54, 142), (70, 146), (78, 180), (76, 212), (60, 222), (52, 200)]), like=cloth_blue, exact=True, grow=0.0)
    far_wing.take_mask(src, (poly_mask(FAR_WING) > 0.5) & ~seam)
    wing = new("wing_near", ["cloak1", "cloak2", "cloak3"]).reach(smooth_shape([(98, 112), (106, 98), (122, 122), (136, 190), (138, 216), (116, 212), (100, 170)]), like=cloth_blue, exact=True)
    wing.take_mask(src, (poly_mask(WING) > 0.5) & ~zap & ~seam)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(56, 196), (58, 172), (72, 162), (86, 172), (88, 200), (80, 218), (64, 214)]), like=skin, ink_reach=9.0)
    hf.take(src, FAR_LEG)
    hn = new("hind_near", ["body", "hn1", "hn2", "hn3"]).reach(smooth_shape([(96, 186), (96, 164), (108, 154), (122, 168), (130, 196), (118, 212), (102, 206)]), like=skin, outlined=False, ink_reach=9.0)
    hn.take(src, LEG)
    arm = new("arm", ["arm1", "arm2"]).reach(like=skin, exact=True)
    arm.take(src, ARM)
    far_arm = new("arm_far", ["armf1", "armf2"]).reach(smooth_shape([(50, 142), (54, 124), (66, 116), (76, 128), (70, 146), (58, 148)]), like=skin, exact=True)
    far_arm.take(src, FAR_ARM)
    head = new("head", ["head"]).reach(smooth_shape([(54, 74), (56, 50), (80, 34), (108, 40), (116, 60), (100, 76), (70, 80)]), like=skin, exact=True)
    head.take(src, HEAD)
    hair = new("hair", ["hair"]).reach(smooth_shape([(98, 53), (104, 42), (118, 40), (124, 49), (115, 57), (104, 57)]), smooth_shape([(60, 58), (62, 40), (76, 26), (104, 24), (104, 46), (80, 58)]), like=skin)
    hair.take_rest(src, HAIR, zaps)
    ear = new("ear_near", ["ear_near"]).reach(like=skin)
    ear.take(src, EAR)
    tail = new("tail", ["tail1", "tail2", "tail3", "tail4"]).reach(smooth_shape([(104, 196), (112, 170), (118, 120), (150, 130), (192, 172), (184, 190), (150, 204), (120, 216)]), smooth_shape([(136, 158), (136, 100), (156, 82), (178, 84), (180, 112), (160, 160)]), like=skin, grow=0.0)
    tail.take_rest(src, TAIL, zaps)
    others = zaps + [far_wing, wing, hf, hn, arm, far_arm, head, hair, ear, tail]
    body = new("body", ["chest", "body"]).reach(smooth_shape([(66, 126), (70, 104), (88, 94), (106, 104), (112, 130), (118, 180), (126, 208), (100, 220), (66, 214), (58, 192), (64, 160)]), like=skin, ink_reach=10.0, grow=0.0)
    body.take_rest(src, [(60, 112), (84, 106), (108, 102), (112, 130), (114, 158), (128, 190), (134, 214), (100, 222), (62, 220), (56, 190), (62, 166), (62, 140)], others)
    lids = []
    for name, cx, cy, rx, ry, line in (("lid_far", 49, 80, 2.8, 7.6, 2.0), ("lid_near", 81.5, 83, 14.0, 11.6, 3.4)):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN)
        lid.fill(ellipse(cx, cy + ry * 0.35, rx * 0.92, ry * 0.64), SKIN_DARK)
        lid.stroke([(cx + rx * 0.84 * a, cy + ry * (0.7 - 0.5 * a * a)) for a in (-1, -0.6, -0.2, 0.2, 0.6, 1)], line)
        lids.append(lid)
    return [tail, zap2, far_wing, wing, hf, far_arm, body, hn, arm, head] + lids + [hair, zap1, ear]


def cloth(w, x, y, root, rib, side, bones, cuts):
    """Una membrana fra la stecca (rib, gradi) e il fianco (side, gradi), contati dalla radice: vicino al fianco sta ferma col corpo."""
    far, angle = np.hypot(x - root[0], y - root[1]), np.degrees(np.arctan2(y - root[1], x - root[0]))
    free = np.clip((angle - side) / (0.74 * (rib - side)), 0, 1)      # la stecca intera, col suo spessore, gira tutta insieme
    free = np.maximum(free, step(26, 4, far) * 0.6)
    rest = free
    for bone, (start, end) in zip(bones[::-1], cuts[::-1]):
        much = step(start, end, far)
        w.put(bone, rest * much)
        rest = rest * (1 - much)
    # Il fianco: in alto il petto, in basso il bacino.
    low = step(150, 182, y)
    w.put("body", (1 - free) * low).put("chest", (1 - free) * (1 - low))


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "wing_near":
        cloth(w, x, y, (106, 108), 42.0, 77.0, ["cloak1", "cloak2", "cloak3"], [(-2, -1), (56, 80), (116, 140)])
    elif part.name == "wing_far":
        cloth(w, x, y, (60, 142), 119.0, 90.0, ["cloaf1", "cloaf2"], [(-2, -1), (46, 72)])
    elif part.name == "body":
        up = step(182, 148, y)
        w.put("chest", up).put("body", 1 - up)
    elif part.name == "hind_near":
        w.leg(part.bones[1:], -6.0, 3.0)
        top = step(200, 170, y)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name == "hind_far":
        w.leg(part.bones, -6.0, 3.0)
    elif part.name == "tail":
        w.chain(part.bones, 12.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_squirrel_cape.clips(Four(BONES, middle=(94, 150), shoulder=(92, 130), whip=[0.2, 0.25, 0.3, 0.25]), BONES, PICTURE, HEM)
