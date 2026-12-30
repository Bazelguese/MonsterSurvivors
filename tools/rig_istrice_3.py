"""Ricetta dell'istrice, stadio 3: la bestia nera a quattro zampe con gli aculei diventati saette gialle. Ogni saetta e' un pezzo rigido
col suo osso e ha due disegni di ricambio: accesa (hot_, tutta bianca: ci passa la carica) e spenta (cold_, piombo).
Si sforna con python3 tools/rig_bake.py istrice_3."""

import numpy as np

import rig_cut
import rig_dots
import rig_heavy
import rig_moves
import rig_quill_storm
import rig_quills
from rig_core import RES, Part, dust, ellipse, grid, patches, settle, smooth_shape, step
from rig_four import Four
from rig_spines import Spine

NAME = "istrice_3"
PICTURE = "istrice_3"
BLOCK = 1.0
INK = (2, 2, 2)
INK_MAX = 0.09
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
CRUMBS = 6
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
SKIN, DEEP, HEAD_SKIN = (50, 30, 36), (41, 24, 28), (74, 52, 60)
YELLOW, WHITE, OLIVE = (255, 249, 158), (255, 255, 255), (206, 190, 88)

# Le saette, dal muso alla coda: nome, osso che la porta, dove nasce, la punta, il poligono del suo giallo.
BOLTS = [
    ("q1", "q2", (34, 93), (31, 47), [(0, 40), (34.5, 40), (34.5, 80), (36, 84), (36, 97), (28, 104), (10, 150), (0, 150)]),
    ("q2", "head", (52, 134), (54, 31), [(38, 30), (57, 30), (57, 60), (52.4, 75), (50, 79), (47.4, 87), (47.6, 91.4), (52, 92), (55, 91), (60, 88), (60.5, 100), (57, 104), (56.4, 122), (55, 134), (48, 134), (36, 124), (34, 100), (38, 80)]),
    ("q3", "head", (57, 143), (107, 3), [(52.4, 75), (58, 58), (70, 36), (95, 2), (110, 2), (100, 34), (122, 18), (121, 34), (104, 62), (92, 76), (87.2, 83), (87.2, 103), (74, 108), (66, 122), (57.5, 146), (54.5, 146), (55, 134), (56.4, 122), (57, 104), (60.5, 100), (60, 88), (55, 91), (52, 92), (47.6, 91.4), (47.4, 87), (50, 79)]),
    ("q4", "q3", (87, 96), (109, 77), [(87.2, 84), (94, 80), (103, 77), (111.5, 74), (110.5, 88), (104, 98), (98, 108), (86, 121), (83.6, 121), (83.6, 108), (87.2, 103)]),
    ("q5", "chest", (113, 131), (166, 8), [(92, 80), (96, 72), (112, 48), (150, 12), (167, 6), (158, 34), (165, 32), (158, 48), (142, 60), (138, 72), (124, 92), (132, 97), (131, 101), (122, 109.6), (115, 119.4), (111.5, 119), (112, 104), (106, 102), (112, 80), (122, 67), (108, 73)]),
    ("q6", "chest", (121, 134), (189, 31), [(133, 97), (133, 92), (128, 91), (128, 84), (150, 60), (180, 32), (190, 30), (170, 66), (166, 82.4), (160, 88), (152, 100), (146.5, 101), (146.5, 104.4), (152, 107), (147, 110), (140, 120), (133, 127), (110, 127), (110, 123), (116, 119.4), (123, 110), (132, 101)]),
    ("q7", "chest", (145, 139), (203, 62), [(151, 104), (152, 98), (165, 86), (198, 60), (206, 60), (214, 70), (206, 82), (186, 97), (176, 108), (172, 116), (164, 121), (153, 133), (135, 130), (136, 126), (146, 116), (170, 99), (160, 101)]),
    ("q8", "hips", (167, 146), (204, 93), [(156, 133), (160, 126), (172, 115), (192, 98), (206, 90), (198, 112), (204, 112), (217, 104), (212, 120), (200, 134), (188.5, 146.4), (181, 146.6), (170, 141)]),
    ("q9", "hips", (185, 166), (228, 138), [(181, 146.6), (188.5, 146.4), (191, 146), (206, 136), (218, 131), (214, 146), (204, 158), (212, 150), (229, 136), (222, 158), (212, 172), (203, 178.4), (193, 178.6), (192, 160)]),
    ("q10", "hips", (190, 187), (228, 169), [(193, 178.6), (203, 178.4), (206, 178), (218, 172), (229, 168), (224, 178), (206, 187), (210, 194), (203, 199), (192, 192)]),
]
SPINES = [Spine(n, p, base, tip, shape) for n, p, base, tip, shape in BOLTS]
NAMES = [s.name for s in SPINES]
ROOTS = {      # Come continua sotto la pelle, o sotto la saetta davanti.
    "q2": [(47, 78), (56, 72), (66, 74), (70, 82), (64, 94), (60, 106), (54, 106), (46, 96)],
    "q4": [(80, 130), (80, 112), (79, 96), (81, 84), (90, 82), (104, 74), (112, 70), (111, 86), (104, 98), (94, 112), (87, 126)],
    "q5": [(110, 104), (117, 98), (130, 99), (123, 112), (119, 124), (116, 137), (107, 137), (108, 120)],
    "q6": [(104, 140), (112, 122), (134, 122), (138, 134), (126, 142)],
    "q7": [(132, 146), (138, 128), (156, 128), (154, 142), (144, 150)],
    "q8": [(152, 146), (158, 130), (172, 136), (184, 146), (182, 156), (166, 156)],
    "q9": [(178, 160), (184, 146), (194, 158), (196, 176), (190, 180), (182, 174)],
    "q10": [(182, 190), (192, 178), (198, 182), (198, 196), (188, 198)],
}

BONES = [
    ("body", None, (142, 214), (142, 160)), ("chest", "body", (124, 182), (92, 168)), ("hips", "body", (156, 184), (186, 186)),
    ("head", "chest", (104, 160), (46, 170)), ("ear_near", "head", (92, 140), (114, 100)), ("ear_far", "head", (74, 132), (82, 108)),
] + [s.bone() for s in sorted(SPINES, key=lambda s: s.name in ("q1", "q4"))] + [(f"show_{kind}_{s.name}", s.name, tuple(s.base), tuple(s.tip)) for kind in ("hot", "cold") for s in SPINES] + [
    ("lid_far", "head", (45, 160), (45, 171)), ("lid_near", "head", (75, 152), (75, 171)),
    ("tail1", "hips", (196, 206), (222, 198)), ("tail2", "tail1", (222, 198), (248, 178)),
    ("fn1", "chest", (121, 172), (127, 204)), ("fn2", "fn1", (127, 204), (117, 234)), ("fn3", "fn2", (117, 234), (98, 243)),
    ("ff1", "chest", (76, 180), (68, 206)), ("ff2", "ff1", (68, 206), (56, 228)), ("ff3", "ff2", (56, 228), (32, 238)),
    ("hn1", "hips", (168, 178), (176, 210)), ("hn2", "hn1", (176, 210), (195, 230)), ("hn3", "hn2", (195, 230), (176, 239)),
    ("hf1", "hips", (150, 184), (148, 208)), ("hf2", "hf1", (148, 208), (146, 226)), ("hf3", "hf2", (146, 226), (126, 234)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [(n, 0.08, 260.0, 8.0) for n in NAMES] + [("tail1", 0.18, 150.0, 9.0), ("tail2", 0.3, 130.0, 8.0), ("ear_near", 0.2, 190.0, 10.0), ("ear_far", 0.2, 190.0, 10.0)]

EAR = [(79, 135), (80.5, 128.5), (86, 121.5), (93, 114.5), (98, 109), (104, 103.5), (109, 99.6), (111.5, 98), (117.4, 98), (117.4, 104), (113.4, 112), (112, 124), (110.4, 138), (104, 143), (97, 149), (88, 144)]
EAR_FAR = [(66, 137), (67, 128), (70, 119), (75, 111.5), (80, 106), (84, 103), (88, 103), (88, 109), (83.6, 112), (83.6, 120), (81, 127), (79, 134), (74, 139)]
HEAD = [(34, 150), (40, 139), (46, 133), (60, 133), (66, 130), (84, 128), (107, 130), (109, 138), (113, 136), (118, 132.4), (122, 134), (121, 142), (116, 152), (112, 159.5), (104, 162), (99, 172), (92, 178), (82, 182), (70, 184.4), (61, 189), (56, 196), (44, 197), (36, 188)]
BACK = [(104, 125), (118, 125), (136, 127), (152, 130.4), (162, 134.2), (170, 140), (180.6, 148), (190, 156.6), (194, 165), (195, 178), (195, 187)]
FRONT = [(82, 256), (86, 240), (92, 231), (104, 228), (107, 218), (110, 206), (112, 200), (111, 194), (107, 186), (104, 178), (104, 168), (109, 160), (116, 155), (124, 153), (131, 154), (137, 166), (139.4, 180), (139.4, 200), (140, 210), (137, 226), (137, 240), (134, 256)]
FRONT_FAR = [(56, 194), (62, 190), (72, 185), (79, 182.6), (84, 190), (90, 195.4), (87, 202), (84, 214), (76, 230), (66, 248), (14, 250), (14, 224), (38, 219), (50, 204)]
HIND = [(146, 190), (146, 176), (150, 165), (157, 159), (168, 156), (180, 160), (188, 170), (190, 184), (193, 193), (204, 197), (208, 210), (212, 226), (218, 250), (160, 254), (164, 232), (176, 229), (176, 220), (171, 213.5), (160, 210.4), (150, 204)]
HIND_FAR = [(139.6, 190), (143, 188), (148, 194), (153, 205), (161, 211), (158, 222), (154, 238), (134, 242), (136, 232), (139.6, 212)]
TAIL = [(205, 199), (209, 193), (208, 186), (216, 184.6), (225, 181.6), (230, 178.6), (236, 172), (256, 172), (256, 232), (209, 232), (208, 214), (205, 204)]
EDGES = {}


def build_parts(src):
    dust(src, 12)
    rgb = src[..., :3]
    x, y = grid()
    whole = src[..., 3] > 0.5
    # I pixel bianchi rimasti nello sfondo fra le punte.
    for cx, cy in ((115, 41.5), (156, 51), (188, 101), (187.5, 101.5), (210, 150), (159, 46.5), (190, 100), (53, 196)):
        rig_cut.repaint(src, [(cx - 2, cy - 2), (cx + 2, cy - 2), (cx + 2, cy + 2), (cx - 2, cy + 2)], INK, lambda c: c.min(-1) > 0.3)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=4.6)
    bolts = [new(s.name, [s.name]) for s in SPINES]
    by = {p.name: p for p in bolts}
    for name, points in ROOTS.items():
        by[name].fill(points, YELLOW if name in ("q2", "q4", "q8", "q9", "q10") else OLIVE if name == "q5" else (244, 232, 132))
    ear = new("ear_near", ["ear_near"]).fill(smooth_shape([(82, 136), (88, 126), (100, 120), (108, 130), (104, 142), (94, 148), (84, 144)]), HEAD_SKIN)
    ear_far = new("ear_far", ["ear_far"]).fill(smooth_shape([(64, 138), (66, 125), (72, 113), (79, 104), (83.4, 103), (84, 113), (83.6, 124), (85, 138), (75, 144)]), HEAD_SKIN)
    head = new("head", ["head"]).fill(smooth_shape([(48, 142), (60, 134), (76, 128), (92, 130), (106, 136), (114, 146), (110, 158), (96, 164), (70, 166), (50, 158)]), HEAD_SKIN)
    body = new("body", ["body", "chest", "hips", "head"]).fill(smooth_shape([(88, 192), (76, 180), (74, 164), (84, 148), (100, 134), (120, 131), (150, 134), (176, 148), (188, 164), (190, 186), (200, 198), (190, 214), (168, 216), (140, 208), (112, 204)]), SKIN)
    tail = new("tail", ["tail1", "tail2"]).fill(smooth_shape([(186, 214), (186, 198), (196, 188), (210, 188), (218, 200), (216, 218), (202, 224)]), DEEP)
    fn = new("front_near", ["chest", "fn1", "fn2", "fn3"]).fill(smooth_shape([(108, 176), (112, 158), (126, 152), (138, 168), (139, 192), (128, 206), (114, 200)]), SKIN)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(58, 204), (62, 184), (74, 170), (90, 172), (98, 186), (92, 206), (80, 222), (64, 222)]), DEEP)
    hf = new("hind_far", ["hips", "hf1", "hf2", "hf3"]).fill(smooth_shape([(128, 236), (128, 212), (134, 192), (150, 180), (164, 192), (166, 210), (158, 226), (152, 240)]), DEEP)
    # La zampa di dietro lontana: nel disegno il piede e' nascosto dietro quella davanti.
    hf.fill(smooth_shape([(114, 240), (114, 233), (119, 227), (130, 223), (142, 222), (150, 232), (148, 240)]), DEEP)
    for cx in (120, 127.5, 135):
        hf.fill([(cx - 2.6, 238), (cx - 2, 233.6), (cx + 0.6, 231), (cx + 2.8, 232), (cx + 2.4, 238)], (76, 74, 78)).fill([(cx - 0.6, 234), (cx + 0.8, 231.4), (cx + 2.4, 232.4), (cx + 1.4, 234.6)], (128, 120, 126))
    # Il giallo dice di chi e' ogni punta; il nero in mezzo si divide a meta'.
    warm = whole & (rgb[..., 0] > 0.6) & (rgb[..., 1] > 0.56) & ~((y > 154) & (x < 110)) & (rgb[..., 1] - rgb[..., 0] > -0.09)
    owner = np.full(whole.shape, -1)
    for k, b in enumerate(BOLTS):
        owner[warm & (owner < 0) & rig_cut.area_of(b[4])] = k
    owner = settle(owner, warm | (owner >= 0))
    core = warm & (owner >= 0)
    flesh = rig_cut.area_of([EAR, EAR_FAR, HEAD, TAIL, HIND, BACK + [(193.6, 256), (0, 256), (0, 196), (104, 190)]])
    stuck = rig_cut.area_of([[(45, 118), (60, 118), (60, 134), (57.6, 147), (54, 147), (51.6, 139), (46, 133)]])      # le due radici piantate in fronte
    bolt = whole & (core | ~flesh | stuck) & ~((y > 200))
    # La riga nera subito sotto il giallo e' la schiena: resta al corpo.
    under = np.zeros_like(core)
    for k in range(1, 5):
        under |= np.roll(core, k * RES, 0) | np.roll(core, (k * RES, -k * RES // 2), (0, 1))
    line = np.interp(x, [p[0] for p in BACK], [p[1] for p in BACK])
    bolt &= core | stuck | ~(under & (y > line - 3.6) & (x > 111) & (x < 194))
    near = settle(np.where(core, owner, -1), bolt)
    for k, part in enumerate(bolts):
        part.keeps, part.grow, part.real = True, 0.0, None
        part.take_mask(src, bolt & (near == k))
    cuts = [(ear, EAR), (ear_far, EAR_FAR), (head, HEAD), (fn, FRONT), (hn, HIND), (tail, TAIL), (body, None), (ff, FRONT_FAR), (hf, HIND_FAR)]
    rig_cut.share(src, cuts, INK_MAX, 5.0, lines={"tail": 14.0, "front_near": 8.0, "front_far": 9.0, "hind_near": 7.0, "hind_far": 8.0, "head": 8.0}, without=bolt, even=0.9)
    for one, other, area in ((ff, head, [(40, 184), (67, 184), (61, 191), (58, 197.4), (40, 201)]), (by["q3"], by["q5"], [(116.6, 35), (124, 35), (124, 46), (112, 46)]), (by["q7"], by["q6"], [(156, 77), (172.5, 77), (172.5, 83.4), (166, 84), (156, 84)])):
        rig_quills.give(src, one, other, area)
    fn.outlined = hn.outlined = False
    lids = []
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill([(60, 160), (66, 157), (75, 150.6), (87.6, 149.6), (88, 160), (83, 168), (76, 171), (66, 170), (61, 166)], HEAD_SKIN)
    lids.append(lid.stroke([(64, 165.6), (71, 166.2), (78, 165.4), (84, 164)], 2.8))
    lids.append(Part("lid_far", ["lid_far"], BLOCK, INK).fill([(43, 160), (48, 160), (48, 171), (43, 171)], HEAD_SKIN).stroke([(43.6, 167.6), (47, 167.6)], 2.4))
    extra = []
    dressed = lambda *names: [p for n in names for p in [by[n]] + [c for m, c in extra if m == n]]
    order = lambda: [hf, ff] + dressed("q10", "q9", "q8", "q7", "q5", "q6", "q4") + [tail, body, hn, fn, head, ear_far] + dressed("q1", "q2", "q3") + lids[::-1] + [ear]
    rig_dots.sweep(src, order())
    for part in bolts:
        for kind in ("cold", "hot"):
            copy = new(f"show_{kind}_{part.name}", [f"show_{kind}_{part.name}"]).reach(keeps=True)
            copy.under = rig_quills.tinted(part, kind)
            extra.append((part.name, copy))
    parts = order()
    EDGES.update(rig_quills.rim(parts, skip=("front_near", "front_far", "hind_near", "hind_far")))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (146, 166), (132, 112))
        nape = step(122, 98, x) * step(166, 142, y)        # la nuca segue la testa
        w.w *= (1 - nape)[:, None]
        w.put("head", nape)
    elif part.name in ("front_near", "hind_near", "hind_far"):
        w.leg(part.bones[1:], -8.0, 2.0)
        top = {"front_near": step(192, 168, y), "hind_near": step(200, 172, y), "hind_far": step(206, 188, y)}[part.name]
        w.w *= (1 - top)[:, None]
        w.put(part.bones[0], top)
    elif part.name == "front_far":
        w.leg(part.bones, -8.0, 2.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    import sys
    return rig_quill_storm.clips(Four(BONES, middle=(142, 186), shoulder=(104, 184), hip=(164, 192)), sys.modules[__name__])
