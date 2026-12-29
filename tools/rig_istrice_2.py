"""Ricetta dell'istrice, stadio 2: in piedi, con gli aculei diventati lame d'acciaio blu messe a raggiera. Ogni lama e' un pezzo
rigido col suo osso, piantata sotto la pelle. Si sforna con python3 tools/rig_bake.py istrice_2."""

import numpy as np

import rig_cut
import rig_dots
import rig_heavy
import rig_moves
import rig_quill_rattle
import rig_quills
from rig_core import RES, Part, dust, ellipse, grid, over, patches, settle, smooth_shape, step
from rig_four import Four
from rig_spines import Spine

NAME = "istrice_2"
PICTURE = "istrice_2"
BLOCK = 1.0
INK = (33, 36, 38)
INK_MAX = 0.155
INK_REACH = 4.6
SPUR = 7.0
TIDY = True
CRUMBS = 6
ROLES = rig_moves.ROLES
SKIN, DARK, FAR, BLUE, FACE, EYE = (46, 30, 30), (40, 24, 21), (40, 25, 23), (47, 62, 102), (177, 164, 164), (40, 12, 4)
EARTH = [(74, 54, 46), (112, 84, 68)]

# Le lame, dal muso alla coda: nome, osso che la porta, dove nasce, la punta, quanto e' larga, e il taglio con le vicine.
BLADES = [
    ("b1", "head", (54, 134), (37, 16), 9, [(28, 10), (54, 10), (54, 60), (56, 86), (54, 105), (52, 122), (52, 142), (40, 142), (28, 120)]),
    ("b2", "head", (61, 134), (72, 2), 14, [(54, 10), (60, 0), (76.5, 0), (75.5, 22), (74, 32), (72.6, 48), (71, 62), (71, 90), (68, 105), (68, 142), (52, 142), (52, 122), (54, 105), (56, 86), (54, 60)]),
    ("b3", "head", (72, 114), (79, 20), 7, [(75.5, 22), (76.5, 14), (83, 14), (83, 30), (81, 42), (80, 60), (79, 66), (75, 82), (72.6, 100), (71, 116), (68, 128), (68, 105), (71, 90), (71, 62), (72.6, 48), (74, 32)]),
    ("b4", "head", (79, 118), (95, 4), 11, [(83, 30), (83, 14), (90, 0), (104, 0), (101, 50), (97, 60), (91, 80), (89, 90), (86, 105), (84, 115), (83, 130), (66, 130), (71, 116), (72.6, 100), (75, 82), (79, 66), (80, 60), (81, 42)]),
    ("b5", "head", (91, 118), (117, 24), 12, [(101, 50), (110, 20), (120.3, 20), (120.3, 52), (113, 66), (109, 82), (106.5, 92), (103.5, 102), (100, 116), (94, 130), (83, 130), (84, 115), (86, 105), (89, 90), (91, 80), (97, 60)]),
    ("b6", "head", (110, 113), (139, 28), 10, [(120.3, 52), (120.3, 44), (134, 22), (143, 22), (141, 50), (130, 75), (125, 84), (119.5, 95), (117, 102), (115, 108), (112, 122), (98, 120), (103.5, 102), (106.5, 92), (109, 82), (113, 66)]),
    ("b7", "chest", (122, 106), (151, 54), 11, [(130, 75), (141, 50), (154, 50), (154, 72), (149, 79), (140, 88), (133, 99), (130, 104), (128, 116), (110, 120), (115, 108), (117, 102), (119.5, 95), (125, 84)]),
    ("b8", "chest", (135, 124), (158, 74), 11, [(149, 79), (154, 70), (162, 70), (162, 84), (156, 94), (147, 106), (141, 115), (139, 124), (136, 134), (124, 134), (128, 116), (130, 104), (133, 99), (140, 88)]),
    ("b9", "chest", (144, 137), (174, 81), 12, [(156, 94), (162, 84), (170, 76), (178, 76), (178, 100), (158.5, 126), (150, 134), (146, 139), (142, 150), (130, 140), (136, 134), (139, 124), (141, 115), (147, 106)]),
    ("b10", "hips", (151, 151), (190, 106), 13, [(158.5, 126), (178, 104), (194, 100), (194, 118), (184, 128), (172, 141), (163, 152), (157, 160), (146, 162), (136, 150), (146, 139), (150, 134)]),
    ("b11", "hips", (161, 162), (196, 125), 12, [(184, 128), (190, 122), (200, 122), (200, 142), (187, 150), (178, 157), (171, 163), (164, 170), (150, 168), (157, 160), (163, 152), (172, 141)]),
    ("b12", "hips", (169, 175), (198, 148), 10, [(187, 150), (192, 145), (204, 145), (204, 160), (191, 167), (180, 175), (173, 181), (168, 184), (156, 174), (164, 170), (171, 163), (178, 157)]),
    ("b13", "hips", (172, 190), (197, 166), 9, [(191, 167), (196, 162), (204, 164), (198, 183), (181, 188), (176, 192), (172, 202), (164, 200), (164, 184), (168, 184), (173, 181), (180, 175)]),
]
SPINES = [Spine(n, p, base, tip, shape) for n, p, base, tip, _, shape in BLADES]
NAMES = [s.name for s in SPINES]

BONES = [
    ("body", None, (138, 212), (138, 160)), ("chest", "body", (122, 178), (96, 168)), ("hips", "body", (148, 182), (172, 186)),
    ("head", "chest", (106, 158), (40, 166)), ("nose", "head", (54, 175), (36, 177)),
    ("ear_near", "head", (106, 142), (128, 106)), ("ear_far", "head", (94, 130), (104, 108)),
] + [s.bone() for s in SPINES] + [
    ("lid_far", "head", (45, 155.5), (45, 168)), ("lid_near", "head", (73, 153), (73, 171)),
    ("tail1", "hips", (174, 203), (198, 202)), ("tail2", "tail1", (198, 202), (218, 184)),
    ("fn1", "chest", (109, 182), (110, 208)), ("fn2", "fn1", (110, 208), (107, 233)), ("fn3", "fn2", (107, 233), (92, 244)),
    ("ff1", "chest", (92, 188), (91, 208)), ("ff2", "ff1", (91, 208), (84, 229)), ("ff3", "ff2", (84, 229), (66, 239)),
    ("hn1", "hips", (150, 186), (145, 213)), ("hn2", "hn1", (145, 213), (169, 232)), ("hn3", "hn2", (169, 232), (157, 242)),
    ("hf1", "hips", (141, 198), (137, 217)), ("hf2", "hf1", (137, 217), (137, 231)), ("hf3", "hf2", (136, 231), (122, 237)),
    ("lid_blade", "body", (62.4, 118), (72, 2)), ("lid_clod", "body", (128, 130), (128, 116)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
# L'acciaio e' rigido: vibra corto e in fretta.
LOOSE = [(n, 0.1, 240.0, 7.0) for n in NAMES] + [("tail1", 0.15, 170.0, 9.0), ("tail2", 0.25, 150.0, 8.0), ("ear_near", 0.25, 180.0, 9.0), ("ear_far", 0.25, 180.0, 9.0)]

EAR = [(100, 146), (99, 134), (104, 124), (112, 117), (118, 108), (129, 98), (131, 104), (130.5, 128), (124, 136), (120, 146), (110, 149)]
EAR_FAR = [(90, 131), (90, 122), (96, 115), (100, 105), (107, 112), (110, 118), (104, 124), (99.5, 132)]
HEAD = [(28, 112), (60, 112), (72, 112), (104, 100), (106, 124), (101, 145), (118, 146), (120, 152), (117, 160), (106, 162), (109, 168), (98, 168), (91, 173), (88, 178), (80, 181.5), (77, 186), (74, 192), (28, 192)]
FRONT = [(84, 256), (87, 246), (88, 239), (97, 229), (99, 222), (96, 212), (97, 190), (99, 181), (103, 174), (110, 171), (117, 175), (121.5, 183), (123.5, 195), (123.5, 210), (121, 222), (121, 236), (119, 245), (118, 256)]
FRONT_FAR = [(50, 250), (52, 228), (64, 222), (64, 204), (74, 196), (74, 187), (82, 184), (87, 188), (92, 195), (99, 200), (98, 212), (97, 222), (97, 229), (89, 237), (88, 246), (76, 252)]
HIND = [(127, 198), (130, 188), (138, 182.5), (150, 183), (162, 190), (168, 200), (174, 210), (178, 216), (184, 216), (186, 252), (146, 252), (149, 236), (156, 229), (153, 221), (148, 216), (140, 215), (133, 210), (128, 205)]
HIND_FAR = [(119, 246), (121, 232), (123, 222), (122, 209), (130, 208), (136, 212), (143, 217), (150, 218), (156, 224), (152, 232), (146, 244), (126, 247)]
TAIL = [(169, 200), (172, 199), (176, 192), (181, 187.5), (196, 183), (210, 172), (230, 172), (230, 234), (182, 234), (180, 218), (175, 211), (169, 208)]
EDGES = {}


def root(blade):
    """La radice di una lama, che resta sotto la pelle: si vede solo quando la lama gira tanto."""
    _, _, base, tip, wide, _ = blade
    b, d = np.array(base, float), np.array(tip, float) - np.array(base, float)
    d /= np.hypot(*d)
    side = np.array([-d[1], d[0]]) * wide * 0.5
    return smooth_shape([tuple(p) for p in (b + d * 9 + side, b + d * 9 - side, b - d * 4 - side, b - d * 13 - side * 0.5, b - d * 13 + side * 0.5, b - d * 4 + side)])


def build_parts(src):
    dust(src, 12)
    rgb = src[..., :3]
    # Pixel bianchi rimasti nello sfondo fra le lame.
    for box in ([(75, 19), (79, 19), (79, 24), (75, 24)], [(188, 164), (198, 164), (198, 169), (188, 169)], [(217, 201), (221, 201), (221, 205), (217, 205)], [(151, 243), (155, 243), (155, 247), (151, 247)]):
        rig_cut.repaint(src, box, INK, lambda c: c.min(-1) > 0.55)
    steel = (rgb[..., 2] > rgb[..., 0] * 1.22) | ((rgb.min(-1) > 0.5) & (rgb[..., 2] > rgb[..., 0] * 0.99))
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=4.4)
    blades = [new(b[0], [b[0]]).fill(root(b), BLUE) for b in BLADES]
    by = {p.name: p for p in blades}
    ear = new("ear_near", ["ear_near"]).fill(smooth_shape([(100, 140), (104, 128), (116, 124), (122, 134), (118, 146), (106, 150)]), SKIN)
    ear_far = new("ear_far", ["ear_far"]).fill(smooth_shape([(88, 136), (92, 120), (102, 118), (104, 130), (98, 142)]), SKIN)
    head = new("head", ["head", "nose"]).fill(smooth_shape([(60, 140), (74, 124), (90, 120), (106, 124), (117, 134), (120, 148), (108, 162), (80, 160)]), (60, 48, 56))
    body = new("body", ["body", "chest", "hips", "head"]).fill(smooth_shape([(84, 190), (74, 172), (74, 154), (86, 140), (104, 130), (120, 129), (138, 128), (158, 150), (172, 178), (176, 204), (168, 218), (150, 221), (124, 220), (100, 214)]), SKIN)
    tail = new("tail", ["tail1", "tail2"]).fill(smooth_shape([(160, 212), (160, 196), (170, 188), (186, 188), (196, 200), (190, 216), (174, 221)]), DARK)
    fn, hn = new("front_near", ["chest", "fn1", "fn2", "fn3"]), new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(76, 212), (78, 192), (86, 180), (98, 180), (106, 192), (106, 210), (102, 232), (88, 238)]), FAR)
    hf = new("hind_far", ["hips", "hf1", "hf2", "hf3"]).fill(smooth_shape([(122, 214), (124, 200), (136, 192), (152, 194), (160, 208), (158, 224), (150, 238), (132, 240)]), FAR)
    # Le lame si dividono il nero fra l'una e l'altra a meta': ognuna tiene il suo mezzo contorno.
    x, y = grid()
    black = (rgb.max(-1) < 0.2) & (rgb[..., 2] >= rgb[..., 0] * 0.98)
    whole, taken, blade_of = src[..., 3] > 0.5, np.zeros(src.shape[:2], bool), []
    for b in BLADES:
        mine = whole & rig_cut.area_of(b[5]) & (steel | black) & ~taken
        mine = max(patches(mine), key=lambda m: m.sum())
        blade_of.append(mine)
        taken |= mine
    # I fili rimasti fra un poligono e l'altro vanno alla lama piu' vicina.
    owner = np.full(taken.shape, -1)
    for k, mine in enumerate(blade_of):
        owner[mine] = k
    near = settle(owner, whole)
    lost = whole & ~taken & (y < 112) & (steel | black) & ~rig_cut.area_of([EAR, EAR_FAR])
    blade_of = [mine | (lost & (near == k)) for k, mine in enumerate(blade_of)]
    taken |= lost
    cuts = [(ear, EAR), (ear_far, EAR_FAR), (head, HEAD), (fn, FRONT), (tail, TAIL), (hn, HIND), (body, None), (ff, FRONT_FAR), (hf, HIND_FAR)]
    rig_cut.share(src, cuts, INK_MAX, 4.8, lines={"tail": 13.0, "front_near": 7.0, "front_far": 9.0, "hind_near": 6.5, "hind_far": 8.0}, without=taken, even=0.9)
    for part, mine in zip(blades, blade_of):
        part.keeps, part.grow, part.real = True, 0.0, None
        part.take_mask(src, mine)
    # La lama piccola di dietro nel disegno e' quasi tutta coperta e senza luce: la sua si copia da quella grande.
    whole_b2 = over(by["b2"].painted(), by["b2"].real)
    lit, mine = rig_quills.copied(whole_b2, ((61, 134), (72, 2)), ((72, 116), (79, 19)), 0.88), by["b3"].real[..., 3] > 0.5
    by["b3"].img, by["b3"].under, by["b3"].real = None, lit, None
    seen = mine & (lit[..., 3] > 0.5)
    src[seen, :3] = lit[seen, :3]
    by["b3"].take_mask(src, mine)
    # I ciuffetti fra una lama e l'altra si muovono con le lame.
    for one, other, area in ((head, by["b2"], [(48, 116), (54, 116), (54, 132), (48, 132)]), (head, by["b5"], [(81, 104), (87, 104), (87, 118), (81, 118)]), (ear, by["b6"], [(110, 98), (117, 98), (117, 111), (110, 111)]), (tail, body, [(160, 170), (175.5, 170), (175.5, 191), (171, 197), (160, 197)]), (hn, tail, [(171.5, 206), (182, 206), (182, 221), (174, 221), (172, 214)]), (hn, body, [(158, 176), (173, 176), (173, 190), (164, 190), (158, 187)]), (tail, hn, [(170, 221), (179, 221), (180, 229), (184.6, 230), (184.6, 250), (170, 250)])):
        rig_quills.give(src, one, other, area)
    # Le briciole di riga staccate dalla pelle vanno alla lama che hanno accanto.
    for part in (body, head, ear):
        for crumb in sorted(patches(part.real[..., 3] > 0.5), key=lambda m: -m.sum())[1:]:
            if crumb.sum() > 270:
                continue
            ys, xs = np.nonzero(crumb)
            rig_quills.give(src, part, blades[near[ys[0], xs[0]]], crumb)
    hn.outlined = fn.outlined = False
    lids = []
    for name, cx, cy, rx, ry, thick in (("lid_near", 73, 162, 8.6, 10.2, 3.0), ("lid_far", 45.6, 161, 2.2, 6.6, 2.4)):
        lid = Part(name, [name], BLOCK, INK).fill(ellipse(cx, cy, rx, ry), FACE)
        lid.stroke([(cx + rx * 0.86 * a, cy + ry * 0.42 + 0.2 * a * a) for a in (-1, -0.5, 0, 0.5, 1)] if rx > 4 else [(cx - 0.8, cy + ry * 0.42), (cx + 1.0, cy + ry * 0.42)], thick, EYE)
        lids.append(lid)
    # La lama piantata per terra: la stessa, ritta di punta, senza la radice che sta sotto, e la terra smossa attorno.
    stuck = Part("lid_blade", ["lid_blade"], BLOCK, INK).reach(keeps=True)
    stuck.under = whole_b2.copy()
    stuck.under[int(119 * RES):, :, 3] = 0.0
    clod = Part("lid_clod", ["lid_clod"], BLOCK, INK)
    for more, color in ((2.4, INK), (0.0, EARTH[0])):
        for x, y, wide, tall in ((116, 127, 8, 5), (128, 124, 11, 7.5), (141, 127.5, 8, 4.5)):
            clod.fill(ellipse(x, y, wide + more, tall + more), color)
    for x, y, wide, tall in ((114.5, 125, 4.5, 2), (126, 120.5, 6.5, 2.6), (140, 125.5, 4.5, 1.8)):
        clod.fill(ellipse(x, y, wide, tall), EARTH[1])
    b = {p.name: p for p in blades}
    parts = [hf, ff] + [b[n] for n in ("b13", "b12", "b11", "b10", "b9", "b8", "b7", "b3", "b6", "b5", "b4", "b2", "b1")] + [tail, body, hn, fn, ear_far, head] + lids[::-1] + [ear, stuck, clod]
    rig_dots.sweep(src, parts)
    EDGES.update(rig_quills.rim(parts, skip=("front_near", "front_far", "hind_near", "hind_far")))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        nose = step(58, 46, x) * step(166, 175, y)
        w.put("nose", nose).put("head", 1 - nose)
    elif part.name == "body":
        rig_heavy.trunk(w, (142, 158), (132, 112))
        nape = step(130, 104, x) * step(160, 134, y)       # la nuca segue la testa
        w.w *= (1 - nape)[:, None]
        w.put("head", nape)
    elif part.name in ("front_near", "hind_near", "hind_far"):
        w.leg(part.bones[1:], -8.0, 2.0)
        top = step(198, 180, y) if part.name == "front_near" else step(214, 192, y)
        w.w *= (1 - top)[:, None]
        w.put(part.bones[0], top)
    elif part.name == "front_far":
        w.leg(part.bones, -8.0, 2.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    import sys
    return rig_quill_rattle.clips(Four(BONES, middle=(140, 186), shoulder=(108, 184), hip=(150, 196)), sys.modules[__name__])
