"""Ricetta dell'upupa, stadio 3: ritta ad ali spalancate, con un girasole attorno al viso. Ogni petalo e' un pezzo col suo osso, e
sotto il viso continua fino al cuore del fiore; dietro c'e' la corona di fiamme, intera anche dove i petali la coprono, cosi' quando
il fiore si chiude non resta un buco. Si sforna con python3 tools/rig_bake.py upupa_3."""

import numpy as np

import rig_dots
import rig_hoopoe_sun
import rig_moves
from rig_core import SIDE, Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four
from rig_hoopoe_sun import FLARES, HEART, PETALS

NAME = "upupa_3"
PICTURE = "upupa_3"
BLOCK = 2.67
INK = (32, 12, 9)
INK_MAX = 0.19
INK_REACH = 6.0
SPUR = 8.0
TIDY = True
CRUMBS = 6
SKIN, RUST, RUST_DARK, CLAW, LEAF, LEAF_DARK, LEAF_LINE = (216, 120, 76), (146, 70, 70), (112, 50, 50), (44, 20, 20), (150, 142, 4), (106, 94, 26), (57, 45, 18)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite


def toward(tip, far):
    """Il punto a tanti passi dal cuore del fiore, verso una punta."""
    v = np.array(tip, float) - HEART
    return tuple(np.array(HEART) + v / np.hypot(*v) * far)


BONES = [
    ("body", None, (128, 196), (118, 172)),
    ("chest", "body", (118, 178), (108, 152)),
    ("neck", "chest", (107, 148), (105, 118)),
    ("head", "neck", (105, 113), (108, 84)),
    ("beak", "head", (102, 98), (47, 127)),
    ("jaw", "head", (102, 101), (49, 128)),
    ("lid", "head", (111.5, 85), (111.5, 96)),
    ("corona", "head", HEART, (110, 40)),
    ("ring", "head", HEART, (110, 66)),
    *[(f"petal{k + 1}", "ring", toward(tip, 20.0), tip) for k, tip in enumerate(PETALS)],
    *[(f"flare{k + 1}", "corona", toward(tip, 40.0), tip) for k, tip in enumerate(FLARES)],
    ("wn1", "chest", (126, 157), (163, 138)), ("wn2", "wn1", (163, 138), (199, 110)), ("wn3", "wn2", (199, 110), (227, 70)),
    ("wf1", "chest", (94, 156), (68, 138)), ("wf2", "wf1", (68, 138), (43, 108)), ("wf3", "wf2", (43, 108), (28, 74)),
    ("tail1", "body", (154, 192), (200, 219)),
    ("hn1", "body", (138, 188), (149, 217)), ("hn2", "hn1", (149, 217), (147, 238)), ("hn3", "hn2", (147, 238), (120, 248)),
    ("hf1", "body", (116, 190), (125, 214)), ("hf2", "hf1", (125, 214), (119, 231)), ("hf3", "hf2", (119, 231), (94, 238)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(f"petal{k + 1}", 0.12, 150.0, 10.0) for k in range(len(PETALS))] + [("wn3", 0.12, 150.0, 11.0), ("wf3", 0.12, 150.0, 11.0), ("tail1", 0.25, 160.0, 11.0)]

SPLIT = [(106, 99.6), (100, 101), (91, 102.4), (82, 105), (74, 108), (67, 111), (62, 113.6), (57, 118.4), (52, 122.6), (46, 127.4)]
BEAK = [(106, 99.6), (106, 97.4), (99, 97), (98, 92), (90, 91.6), (89, 95.6), (87, 97.6), (82, 97.8), (77, 100.4), (70, 103), (67, 106), (60.6, 108.2), (57, 112), (52.4, 115), (49.6, 120), (44.6, 125), (44.6, 128)] + SPLIT[::-1]
JAW = SPLIT + [(44.6, 131), (52.8, 131), (57, 125), (60, 121), (64, 118), (66, 114), (74, 113.6), (80, 111), (90, 110.4), (98, 108), (100.4, 105), (105, 103)]
FACE = [(86, 98), (84, 92), (85, 80), (88, 69), (96, 64.6), (113, 64.6), (115, 71), (123, 71), (125, 77), (130, 78), (130, 100), (124, 108.4), (113.4, 109), (113.4, 112.6), (101, 112.6), (100, 109), (97, 108), (105, 103), (106, 97.4), (99, 97), (98, 92), (90, 91.6), (88, 97)]
WING = [(119.4, 158), (121.2, 152), (124, 147), (135, 146.4), (143, 140.8), (150, 137), (156, 130), (160.4, 122), (163, 112), (170, 103.6), (182, 95), (195, 86), (205, 78), (212, 70), (222, 62), (234, 62), (240, 80), (238, 104), (224, 126), (207, 147), (192, 158), (180, 167), (162, 174.4), (148.4, 174.4), (134.4, 174.4), (126.4, 171), (121, 168.6)]
WING_FAR = [(94, 148), (90, 156), (87.4, 162), (86, 167.4), (78, 167.4), (66, 162), (52, 152), (38, 138), (26, 122), (18, 104), (17, 88), (20, 70), (25, 66), (33, 68), (42, 78), (45, 90), (52, 99), (58, 103.6), (62, 109), (69, 114), (73, 119), (77, 127), (83, 134), (91, 141)]
TAIL = [(157.6, 194), (168, 195.6), (170, 189), (177, 191), (184, 197), (194, 205), (203, 214), (205, 222), (200, 226), (182, 222), (170, 216), (160, 208), (156, 204)]
THIGH = [(125, 192), (129.4, 180), (134, 177), (141, 180), (147, 187), (150.6, 194), (151.4, 210), (160.6, 210), (160.6, 216), (155.6, 222), (142, 222), (138, 218.4), (132.6, 215), (127.6, 212), (125, 206)]
FOOT = [(142, 221), (155.6, 221), (154, 230), (154, 236.4), (161, 238), (162.6, 248.6), (145, 250.8), (136, 254.6), (128, 254.6), (128, 248.4), (117.6, 248.4), (117.6, 240.6), (129, 235), (142.4, 235)]
THIGH_FAR = [(101, 189), (110, 188), (120, 190), (125, 193), (125, 206), (128, 212), (132.6, 215), (131.6, 221.4), (118, 221.4), (112, 215), (102.6, 211)]
FOOT_FAR = [(118, 221), (132, 221), (130, 226), (124.4, 231), (129.4, 233), (129.4, 235), (117.6, 240.6), (109, 243.6), (99, 243.6), (91, 240), (91, 231), (99, 226), (112, 226)]
CROWN = [(40, 0), (200, 0), (196, 92), (172, 104), (163, 112), (160.4, 122), (156, 130), (150, 137), (143, 140.8), (135, 146.4), (124, 147), (118, 149), (108, 146), (102, 128), (98, 128), (96, 140), (86, 140), (77, 127), (72, 117), (64, 109), (54, 100), (44, 88)]


def olive(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (g > 0.72 * r) & (b < 0.62 * r) & (r > 0.17) & (r < 0.64)


def axes(x, y, tips, base):
    """Per ogni punto: quanto dista dall'asse di ognuno (dal cuore alla punta), e a che punto dell'asse sta (0-1)."""
    far, along = [], []
    for tip in tips:
        a, b = np.array(toward(tip, base)), np.array(tip, float)
        long = np.hypot(*(b - a))
        way = (b - a) / long
        u = (x - a[0]) * way[0] + (y - a[1]) * way[1]
        v = np.clip(u, 0, long)
        far.append(np.hypot(x - a[0] - v * way[0], y - a[1] - v * way[1]))
        along.append(u / long)
    return np.array(far), np.array(along)


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.4)
    ys, xs = (np.mgrid[0:SIDE, 0:SIDE] + 0.5) * 256.0 / SIDE
    leafy = olive(src[..., :3]) & (src[..., 3] > 0.5)
    # La punta del becco e' disegnata a scacchi sopra l'ala: qui torna un becco intero, e i quadretti chiari restano all'ala.
    pen = Part("pen", block=0.0).stroke([(98, 101), (84, 104), (72, 108.4), (63, 113.4), (57, 119)], 3.6, (54, 44, 44)).stroke([(57, 119), (53, 123), (49.6, 126.6)], 2.6, (54, 44, 44)).painted()
    drawn = (pen[..., 3] > 0.5) & (src[..., 3] > 0.5)
    src[drawn, :3] = pen[drawn, :3]
    dark = src[..., :3].max(-1) < 0.4
    beak = new("beak", ["beak"]).reach(keeps=True, grow=0.0).take_mask(src, (poly_mask(BEAK) > 0.5) & dark)
    jaw = Part("jaw", ["jaw"], 1.0, INK).reach(line=2.0, keeps=True, grow=0.0)
    jaw.fill([(x, y - 3.6) for x, y in SPLIT] + [(x, y + 2.4) for x, y in SPLIT[::-1]], CLAW)
    jaw.fill(smooth_shape([(110, 104), (110, 96), (98, 97), (84, 102), (72, 107), (64, 112), (76, 111), (96, 106)]), (104, 24, 26))
    jaw.take_mask(src, ((poly_mask(JAW) > 0.5) | (poly_mask(BEAK) > 0.5) | (drawn & (poly_mask(FACE) <= 0.5))) & dark & (beak.real[..., 3] <= 0.5))
    head = new("head", ["head"]).reach(grow=0.0)
    head.fill(smooth_shape([(86, 100), (86, 92), (98, 90), (108, 98), (106, 108), (98, 110), (90, 108)]), RUST)
    head.take_mask(src, (poly_mask(FACE) > 0.5) & ~(leafy & (np.hypot(xs - 108, ys - 88) > 17)))
    wing = new("wing_near", ["wn1", "wn2", "wn3"]).reach(keeps=True, grow=0.0).take(src, WING)
    wing_far = new("wing_far", ["wf1", "wf2", "wf3"]).reach(keeps=True, grow=0.0)
    wing_far.fill(smooth_shape([(88, 164), (84, 150), (86, 138), (100, 140), (114, 150), (112, 164), (100, 170)]), SKIN, 4.0)
    wing_far.fill(smooth_shape([(48, 104), (56, 104), (70, 114), (72, 124), (60, 130), (48, 126)]), (58, 48, 44))
    wing_far.take_mask(src, (poly_mask(WING_FAR) > 0.5) & (beak.real[..., 3] <= 0.5) & (jaw.real[..., 3] <= 0.5))
    crown = (poly_mask(CROWN) > 0.5) & (src[..., 3] > 0.5)
    for shape in (BEAK, JAW, WING, WING_FAR):
        crown &= poly_mask(shape) <= 0.5
    crown &= head.real[..., 3] <= 0.5
    # Il collo sta davanti ai petali di sotto.
    neck = poly_mask([(100, 111), (107, 111), (107, 122), (109, 124), (110, 134), (113, 142), (119, 148), (96, 148), (96, 136), (99, 126)]) > 0.5
    crown &= ~(neck & ~leafy)
    leaves = crown & leafy
    dist, _ = axes(xs, ys, PETALS, 22.0)
    whose = dist.argmin(0)
    petals = []
    for k, tip in enumerate(PETALS):
        petal = Part(f"petal{k + 1}", [f"petal{k + 1}"], BLOCK, LEAF_LINE).reach(line=3.0, keeps=True, grow=0.0)
        a, b = np.array(toward(tip, 4.0)), np.array(tip, float)
        way = (b - a) / np.hypot(*(b - a))
        side = np.array((-way[1], way[0]))
        at = lambda u, v: tuple(a + (b - a) * u + side * v)
        petal.fill(smooth_shape([at(0, 0), at(0.2, 8), at(0.5, 11), at(0.8, 7.5), at(1.0, 0), at(0.8, -7.5), at(0.5, -11), at(0.2, -8)]), LEAF)
        petal.fill(smooth_shape([at(0, 0), at(0.18, 6), at(0.42, 5), at(0.5, 0), at(0.42, -5), at(0.18, -6)]), LEAF_DARK)
        petals.append(petal.take_mask(src, leaves & (whose == k)))
    flames = new("flames", ["corona"] + [f"flare{k + 1}" for k in range(len(FLARES))]).reach(keeps=True, grow=0.0)
    flames.fill(ellipse(*HEART, 50, 52), (168, 84, 40))
    flames.fill(ellipse(*HEART, 41, 43), SKIN)
    flames.fill(ellipse(*HEART, 31, 33), (240, 224, 180))
    flames.take_mask(src, crown & ~leafy)
    thigh = new("thigh_near", ["body", "hn1"]).reach(smooth_shape([(126, 196), (127, 182), (138, 174), (150, 180), (152, 196), (146, 206), (132, 206)]), grow=0.0, like=lambda c: c[..., 0] > 0.7).take(src, THIGH)
    foot = new("foot_near", ["hn2", "hn3"]).reach(grow=0.0, keeps=True)
    foot.fill(smooth_shape([(142, 234), (142, 222), (144, 210), (150, 207), (156, 212), (155, 224), (154, 236), (148, 242)]), CLAW, 3.6).take(src, FOOT)
    thigh_far = new("thigh_far", ["body", "hf1"]).fill(smooth_shape([(103, 200), (102, 186), (112, 178), (128, 182), (132, 198), (130, 214), (116, 212)]), RUST_DARK).take(src, THIGH_FAR)
    foot_far = new("foot_far", ["hf2", "hf3"]).reach(grow=0.0, keeps=True)
    foot_far.fill(smooth_shape([(116, 228), (118, 218), (120, 207), (127, 205), (131, 212), (129, 223), (126, 232), (118, 236)]), CLAW, 3.6).take(src, FOOT_FAR)
    tail = new("tail", ["tail1"]).reach(keeps=True, grow=0.0).fill(smooth_shape([(160, 206), (148, 200), (144, 190), (154, 184), (170, 190), (176, 200)]), (38, 26, 30), 3.4).take(src, TAIL)
    # Il collo intero, largo fin sotto la gola: da fermo i petali lo coprono quasi tutto, si scopre quando il fiore si chiude.
    throat = new("throat", ["chest", "neck", "head"]).reach(grow=0.0)
    throat.fill([(95, 96), (115, 96), (114.6, 108), (114.6, 118), (116.6, 128), (119, 138), (123, 148), (126, 160), (86, 160), (89.6, 149), (93, 141), (94.6, 134), (94.6, 118), (95, 108)], SKIN, 3.0)
    throat.fill([(108, 98), (112, 98), (112, 118), (114, 128), (117.4, 138), (122, 148), (115, 148), (111, 136), (108, 124)], (182, 92, 62))
    throat.fill([(97, 98), (112, 98), (112, 111), (108, 114), (104, 111.4), (100, 114.6), (97, 112)], RUST)
    for line in ([(98.6, 118), (100, 123)], [(105, 120), (106.4, 125)], [(97, 129), (98.6, 134)], [(110, 128), (111.6, 133)], [(104, 133), (105.6, 138)], [(97, 121), (98, 125)]):
        throat.stroke(line, 2.4, RUST)
    throat.take_mask(src, (neck & (ys < 131) | crown & (poly_mask([(94.6, 106), (101, 106), (100, 126), (99, 141), (93, 141)]) + poly_mask([(115, 143), (122, 143), (122, 151), (115, 151)]) > 0.5)) & ~leafy & (src[..., 2] < 0.6) & (head.real[..., 3] <= 0.5) & (beak.real[..., 3] <= 0.5) & (jaw.real[..., 3] <= 0.5))
    body = new("body", ["body", "chest", "neck"]).reach(grow=0.0)
    body.fill(smooth_shape([(112, 150), (122, 143), (136, 146), (148, 156), (154, 170), (152, 184), (134, 186), (116, 176)]), RUST)
    body.take_rest(src, [(99, 109), (108, 109), (108, 122), (111, 134), (114, 142), (119, 147), (124, 150), (124, 160), (152, 166), (154, 182), (172, 190), (172, 200), (158, 210), (150, 214), (100, 214), (80, 182), (82, 150), (92, 141), (96, 134), (99, 125)], [beak, jaw, wing, wing_far, head, thigh, foot, thigh_far, foot_far, tail, flames, throat, *petals])
    lid = new("lid", ["lid"])
    lid.fill(ellipse(111.6, 90.6, 8.6, 6.0), SKIN)
    lid.stroke([(104.4, 92.0), (108, 92.8), (112, 93.0), (116, 92.2), (119.4, 91.0)], 2.5)
    order = (5, 6, 4, 7, 3, 8, 2, 9, 1, 10, 14, 11, 13, 12)
    parts = [tail, wing_far, flames, throat] + [petals[k - 1] for k in order] + [foot_far, thigh_far, body, foot, thigh, wing, jaw, head, beak, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "flames":
        dist, along = axes(x, y, FLARES, 40.0)
        soft = np.exp(-(((dist - dist.min(0)) / 4.0) ** 2))
        soft /= soft.sum(0)
        out = soft * step(-0.25, 0.35, along)
        for k in range(len(FLARES)):
            w.put(f"flare{k + 1}", out[k])
        w.put("corona", np.clip(1 - out.sum(0), 0, 1))
    elif part.name == "throat":
        up, low = step(120, 104, y), step(134, 154, y)
        w.put("head", up).put("neck", (1 - up) * (1 - low)).put("chest", (1 - up) * low)
    elif part.name == "body":
        up = step(152, 132, y)
        low = step(164, 194, y)
        w.put("neck", up).put("chest", (1 - up) * (1 - low)).put("body", (1 - up) * low)
    elif part.name.startswith("thigh"):
        w.put(part.bones[1], step(192, 214, y) * 0.75).put("body", 1 - step(192, 214, y) * 0.75)
    elif part.name.startswith("foot"):
        ankle = [b for b in BONES if b[0] == part.bones[1]][0][2][1]
        solid = step(ankle - 7, ankle + 0.5, y)
        w.put(part.bones[1], solid).put(part.bones[0], 1 - solid)
    elif part.name.startswith("wing"):
        w.chain(part.bones, 3.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_hoopoe_sun.clips(Four(BONES, middle=(122, 176), shoulder=(114, 184)), BONES, LEGS, PICTURE)
