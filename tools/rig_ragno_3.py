"""Ricetta del ragno palombaro, stadio 3: la cupola piena d'onde dentro una corona di placche, otto zampe d'osso e, fra le zampe, tre teli
d'acqua tesi che seguono le due zampe a cui sono cuciti. Si sforna con python3 tools/rig_bake.py ragno_3."""

import numpy as np

import rig_bug
import rig_cut
import rig_dots
import rig_spider
import rig_spider_weaver
from rig_core import Part, cut, ellipse, moved, near_to, nearest, over, poly_mask, rotated, smooth_shape, spread

NAME = "ragno_3"
PICTURE = "ragno_3"
BLOCK = 1.0
INK = (4, 3, 8)
INK_MAX = 0.12
CRUMBS = 5
ROLES = {**rig_bug.ROLES, "prowl": "incede"}      # da élite
IVORY, IVORY_LOW, PLATE, BLACK, VEIL, VEIL_LOW, AIR, WATER, DEEP = (252, 238, 218), (216, 180, 168), (206, 190, 206), (22, 24, 40), (164, 184, 226), (66, 84, 156), (150, 174, 220), (44, 128, 210), (10, 86, 170)
MID = (172.0, 113.0)
EYES = {"one": (93.4, 165.4, 3.4, 4.0), "two": (102.8, 166.2, 4.0, 3.8), "far": (89.0, 173.8, 6.0, 6.4), "near": (105.0, 174.0, 8.4, 5.4), "low": (90.6, 182.4, 4.4, 4.6), "lower": (100.2, 183.2, 6.0, 4.4)}
FAR = [(88, 164), (68, 134), (66, 102), (80, 74), (108, 47), (140, 30), (174, 21)]
NEAR = [(113, 166), (104, 136), (108, 106), (130, 81), (165, 61), (206, 43), (252, 33)]
JOINTS = {  # anca, ginocchio, caviglia, punta
    "fn": ((151, 176), (164, 152), (161, 193), (99, 250)), "ff": ((87, 169), (60, 150), (33, 179), (39, 241)), "gf": ((84, 161), (57, 138), (26, 157), (7, 211)),
    "mn": ((170, 170), (182, 148), (204, 179), (194, 243)), "hn": ((184, 158), (196, 139), (234, 163), (241, 223))}

BONES = [
    ("body", None, (140, 180), (140, 140)),
    ("head", "body", (122, 172), (92, 176)),
    ("dome", "body", (138, 162), (172, 100)),
    ("water", "dome", MID, (172, 84)),
    ("w1", "water", (130, 106), (130, 96)), ("w2", "water", (155, 100), (155, 90)), ("w3", "water", (184, 100), (184, 90)), ("w4", "water", (212, 95), (212, 85)),
    ("palp_near", "head", (128, 180), (98, 226)), ("palp_far", "head", (81, 185), (74, 222)),
    ("jaw_near", "head", (105, 190), (97, 204)), ("jaw_far", "head", (88, 190), (92, 204)),
] + [(f"lid_{n}", "head", (x, y - ry), (x, y + ry)) for n, (x, y, rx, ry) in EYES.items()] + [
    (f"far{k + 1}", f"far{k}" if k else "head", FAR[k], FAR[k + 1]) for k in range(6)] + [
    (f"near{k + 1}", f"near{k}" if k else "head", NEAR[k], NEAR[k + 1]) for k in range(6)]
for _f, (_h, _k, _a, _t) in JOINTS.items():
    BONES += [(_f + "1", "body", _h, _k), (_f + "2", _f + "1", _k, _a), (_f + "3", _f + "2", _a, _t)]
SAIL_TOP, SAIL_LONG, SAIL_MID = (106.0, 104.0), 92.0, 0.38
SAIL_WAYS = (100.0, 128.0, 156.0, 184.0)


def ray(way, long):
    a = np.radians(way)
    return (SAIL_TOP[0] + long * np.cos(a), SAIL_TOP[1] - long * np.sin(a))


for _k, _way in enumerate(SAIL_WAYS):
    BONES += [(f"sail{_k}a", "body", SAIL_TOP, ray(_way, SAIL_MID * SAIL_LONG)), (f"sail{_k}b", "body", ray(_way, SAIL_MID * SAIL_LONG), ray(_way, SAIL_LONG))]
for _f in ("gf", "ff"):                                             # il telo chiuso ha ossa sue, che copiano le due zampe: cosi' si puo' nascondere
    BONES += [(_f[0] + "old_a", "body", JOINTS[_f][1], JOINTS[_f][2]), (_f[0] + "old_b", "body", JOINTS[_f][2], JOINTS[_f][3])]
FOLD = [("gold_a", "gold_b"), ("fold_a", "fold_b")]
RIBS = [(f"sail{k}a", f"sail{k}b") for k in range(4)]
CLAW = {f: (0.72 * (JOINTS[f][3][0] - JOINTS[f][2][0]), -0.72 * (JOINTS[f][3][1] - JOINTS[f][2][1])) for f in ("gf", "ff")}
BONES += [("wave", "body", (46, 116), (46, 10)), ("blade", "body", (70, 114), (70, 8)), ("pool", "body", (30, 106), (30, 98)), ("b1", "dome", (10, 118), (10, 113)), ("b2", "dome", (22, 122), (22, 117)), ("b3", "dome", (36, 120), (36, 115))]
FEET = ["fn", "ff", "gf", "mn", "hn"]
TIPS = {f: j[3] for f, j in JOINTS.items()}
LEGS = rig_spider.knees(BONES, FEET)
LOOSE = [("water", 0.2, 50.0, 3.2), ("palp_near", 0.2, 140.0, 11.0), ("palp_far", 0.2, 140.0, 11.0), ("far5", 0.06, 90.0, 11.0), ("far6", 0.07, 80.0, 10.0), ("near5", 0.06, 90.0, 11.0), ("near6", 0.07, 80.0, 10.0)]

CUTS = {
    "jaw_near": [(95, 206), (97, 198), (102, 189.4), (107, 189.4), (107, 196), (100, 207)],
    "jaw_far": [(86, 189.4), (91, 189.4), (93.4, 198), (93.4, 207), (85, 203)],
    "palp_near": [(122, 180), (127, 175), (134, 176), (134, 192), (131, 204), (126, 211), (121, 211), (112, 218), (100, 229), (93, 229), (93, 218), (108, 206), (109, 197), (118, 192), (119, 186)],
    "palp_far": [(68, 187), (76, 181), (82.6, 181.4), (84, 194), (85, 197), (82, 203), (80, 210), (79, 225), (72, 225), (65, 212), (65, 200), (68, 194)],
    "head": [(80, 158), (89, 155), (91, 149), (96, 147), (104, 147), (105.4, 156), (108, 161), (117, 159), (119, 164), (118, 175), (124, 174), (123, 178), (112, 182), (108, 189), (106, 194), (95, 200), (90, 193), (84, 193), (83, 182), (78, 178), (73.6, 171), (80, 169.6)],
    "near": [(108, 161), (105.4, 156), (103, 146), (99, 136), (97.6, 120), (101, 105), (115, 87), (135, 71), (165, 54), (205, 36), (255, 29), (255, 37), (205, 51), (165, 67), (141, 82), (124, 97), (113, 109), (109.4, 120), (108.4, 138), (112, 148), (117, 156), (117, 159)],
    "far": [(80, 164), (76, 153), (68, 144), (60, 134), (60, 95), (75, 69), (105, 44), (140, 23), (176, 17), (176, 25), (140, 36), (112, 53), (92, 72), (79, 92), (71.6, 110), (71.6, 130), (77, 142), (89, 155), (88, 160)],
    "ff_a": [(65.6, 147), (68, 145), (80, 160), (81, 170), (74, 173), (63, 159)],
    "ff_b": [(56, 146), (59, 143.4), (65, 146), (67, 152), (63, 159), (58, 159), (42, 178), (39, 184), (30, 183), (27, 180.6), (27, 173), (33, 168), (48, 151)],
    "ff_c": [(27, 180.6), (30, 183), (39, 184), (36, 190), (32.4, 200), (32.4, 212), (34, 217), (32, 224), (43, 243), (30, 244), (17, 224), (17, 211), (21.6, 200), (24, 186)],
    "gf_a": [(64, 139), (68, 145), (65.6, 147), (60.4, 144)],
    "gf_b": [(50.6, 135), (53, 132), (61, 132), (64, 139), (60.4, 144), (52, 146), (51, 146), (40, 150), (33, 155), (31, 160), (21, 159), (22, 150), (40, 138)],
    "gf_c": [(20, 156), (22, 159.6), (28, 160), (19, 173), (13, 187), (14, 194), (11, 214), (1, 214), (1, 190), (7, 176)],
    "veil_c": [(13, 187), (19, 173), (28, 160), (31, 160), (33, 155), (40, 150), (51, 146), (56, 146), (48, 151), (33, 168), (27, 173), (27, 180.6), (24, 186), (21.6, 200), (19, 214), (13, 214), (14, 194)],
    "clump": [(71.6, 126), (78, 122), (90, 120), (98.6, 121), (99, 136), (102, 146), (96, 147), (91, 149), (89, 155), (77, 142), (71.6, 134)],
    "fn_a": [(147, 180), (147, 168), (151, 158), (156, 150), (161, 147.4), (163, 152), (160.6, 158), (160, 176), (158, 181), (150, 182)],
    "fn_b": [(161, 147.4), (165, 146), (171, 147), (172.4, 152), (171, 165), (170, 184), (168, 197), (163, 197), (160, 192.4), (153, 192), (153, 187), (158, 181), (160, 176), (160.6, 158), (163, 152)],
    "fn_c": [(153, 192), (160, 192.4), (163, 197), (159, 208), (147, 220), (144, 228), (142, 238), (136, 241), (128, 248), (112, 256), (94, 256), (94, 246), (118, 231), (124, 231), (125, 226), (138, 215), (150, 202)],
    "mn_b": [(176, 148), (177, 142), (182, 141.6), (190, 145), (193.4, 154), (200, 166), (209.4, 172), (209.4, 178), (202, 179), (197, 180.6), (195, 173), (191, 164), (187.4, 158), (183.4, 152)],
    "mn_c": [(197, 180.6), (202, 179), (209.4, 178), (209.4, 190), (211, 211), (212, 219), (210.4, 226), (204, 236), (195, 246), (189, 246), (197, 230), (197, 218), (200.6, 213), (200.6, 190)],
    "hn_b": [(189, 143), (189, 136), (196, 132), (200, 133.6), (206, 138), (214, 141.4), (230, 153), (238, 158), (238, 163), (230.4, 167), (222, 160), (208, 150), (199, 143.6)],
    "hn_c": [(230.4, 167), (238, 163), (245, 176), (251, 192), (251, 200), (248, 216), (242, 227), (237, 224), (239.4, 206), (237.4, 199), (237.4, 190), (234, 174)],
    "veil_a": [(170.6, 166), (172.4, 152), (176, 148), (183.4, 152), (187.4, 158), (191, 164), (195, 173), (197, 180.6), (200.6, 190), (200.6, 213), (197, 218), (197, 231), (186, 227), (168, 231), (150, 240), (134, 245), (136, 241), (142, 238), (144, 228), (147, 220), (159, 208), (163, 197), (168, 197), (170, 184)],
    "veil_b": [(193.4, 154), (190, 145), (189, 143), (199, 143.6), (208, 150), (222, 160), (230.4, 167), (234, 174), (237.4, 190), (237.4, 199), (241, 208), (230, 205), (218, 212), (212, 224), (211, 211), (209.4, 190), (209.4, 172), (200, 166)],
    "dome": [(109.4, 130), (109.4, 112), (115, 99), (126, 87), (145, 78), (170, 75), (190, 76), (205, 82), (209, 85), (214, 87), (219, 90), (228, 90), (233, 96), (233, 102), (236, 108), (236, 114), (233, 120.6), (227, 121), (225.6, 130), (219, 131), (212, 128), (210, 135.6), (202, 136), (189, 136), (189, 143), (182, 142), (175, 144), (168, 148), (164, 146), (161, 139.6), (157, 137), (150, 143), (146, 134), (142, 129.4), (137, 133), (133, 138), (128, 133), (122, 137), (119, 125), (115, 127), (112, 132)],
    "belly": [(106, 182), (112, 182), (123, 178), (130, 175.4), (147, 177), (158, 181), (161, 186), (156, 192), (146, 198), (136, 193), (110, 198), (105, 194)],
}


def surface(x):
    return np.interp(x, [108, 122, 134, 150, 165, 180, 195, 203, 215, 236], [112, 106, 104, 101, 99, 100, 97, 92, 93, 99])


def build_parts(src):
    rgb = src[..., :3]
    # Fili celesti rimasti a mezz'aria e lingue grigie fra una zampa e l'altra.
    stray = np.zeros(src.shape[:2], bool)
    for spot in ([(29.8, 190), (43, 190), (43, 206), (31, 211)], [(37, 176), (43, 175), (43, 184), (38, 184)], [(46, 164), (51, 167), (51, 172), (44, 172)], [(64, 160), (70, 168), (74.6, 170), (76, 174), (68, 176), (62, 166)]):
        stray |= poly_mask(spot) > 0.5
    src[stray & (rgb[..., 2] > rgb[..., 0] + 0.08) & (rgb.max(-1) > 0.25), 3] = 0.0
    grey = (src[..., 3] > 0.02) & (rgb.max(-1) - rgb.min(-1) < 0.05) & (rgb.max(-1) > 0.5) & (rgb.max(-1) < 0.88) & ((poly_mask([(92, 138), (101, 138), (101, 147), (92, 147)]) > 0.5) | (poly_mask([(106, 124), (111, 124), (111, 131), (106, 131)]) > 0.5))
    src[grey, :3] = np.array(INK) / 255.0
    # Buchini lungo l'orlo dei teli.
    whole = src[..., 3] > 0.5
    holes = ~spread(~spread(whole, 1.6), 1.6) & ~whole & ((poly_mask(CUTS["veil_a"]) > 0.5) | (poly_mask(CUTS["veil_b"]) > 0.5))
    src[holes] = np.array(VEIL + (255,)) / 255.0
    new = lambda name, bones=None: Part(name, bones or [name], BLOCK, INK)
    p = {n: new(n) for n in ("head", "palp_near", "palp_far", "jaw_near", "jaw_far", "dome")}
    p["crown"], p["belly"], p["clump"] = new("crown", ["dome"]), new("belly", ["body"]), new("clump", ["body"])
    p["water"] = new("water", ["water", "w1", "w2", "w3", "w4"])
    p["near"], p["far"] = new("near", [f"near{k}" for k in range(1, 7)]), new("far", [f"far{k}" for k in range(1, 7)])
    for name, a, b in (("veil_a", "fn", "mn"), ("veil_b", "mn", "hn"), ("veil_c", "gf", "ff")):
        p[name] = new(name, ["body", a + "1", a + "2", a + "3", b + "1", b + "2", b + "3"])
        p[name].ink = VEIL_LOW
        if name == "veil_c":
            p[name].bones = ["body"] + [b for two in FOLD for b in two]
        p[name].line = 2.4
    for f, knee, ankle in (("fn", 6.6, 5.6), ("ff", 6.4, 5.6), ("gf", 5.6, 4.6), ("mn", 5.6, 5.4), ("hn", 5.4, 5.0)):
        for s, bone in zip("abc", "123"):
            p[f"{f}_{s}"] = new(f"{f}_{s}", [f + bone])
        (hx, hy), (kx, ky), (ax, ay), _ = JOINTS[f]
        a, b = np.array([hx, hy], float), np.array([kx, ky], float)
        way = (b - a) / np.hypot(*(b - a))
        side = np.array([way[1], -way[0]]) * knee * 0.8
        p[f + "_a"].fill([tuple(a + side), tuple(b + side), tuple(b - side), tuple(a - side)], IVORY_LOW, 2.4)
        p[f + "_a"].fill(ellipse(hx, hy, knee * 0.9, knee * 0.9), IVORY_LOW, 2.4).fill(ellipse(kx, ky, knee, knee), IVORY, 2.4)
        p[f + "_b"].fill(ellipse(kx, ky, knee, knee), IVORY, 2.4).fill(ellipse(ax, ay, ankle, ankle), IVORY_LOW, 2.4)
        p[f + "_c"].fill(ellipse(ax, ay, ankle, ankle), IVORY, 2.4)
    for part in p.values():
        part.line = 2.6
    # I teli continuano un poco sotto le ossa a cui sono cuciti.
    p["veil_a"].fill([(166, 154), (182, 150), (196, 176), (205, 184), (206, 216), (199, 228), (186, 224), (168, 228), (150, 236), (138, 238), (150, 212), (160, 196)], VEIL)
    p["veil_b"].fill([(188, 150), (200, 142), (222, 156), (234, 166), (241, 192), (240, 204), (230, 202), (218, 208), (210, 218), (205, 214), (205, 180)], VEIL)
    p["veil_c"].fill([(9, 188), (15, 172), (26, 157), (40, 146), (60, 145), (60, 152), (48, 164), (35, 180), (33, 200), (29, 214), (20, 211), (14, 208)], VEIL)
    p["head"].fill(smooth_shape([(80, 158), (92, 154), (110, 156), (120, 166), (120, 178), (110, 190), (96, 198), (85, 192), (78, 176)]), BLACK, 2.4)
    p["belly"].fill(smooth_shape([(96, 170), (120, 160), (150, 158), (184, 164), (182, 180), (160, 190), (146, 196), (120, 194), (100, 190)]), BLACK, 2.4)
    p["palp_near"].fill(ellipse(128, 180, 5.4, 5.4), PLATE, 2.4)
    p["palp_far"].fill(ellipse(82, 186, 5, 5), PLATE, 2.4)
    p["jaw_near"].fill(ellipse(105, 189, 4, 4), (20, 60, 190), 2.0)
    p["jaw_far"].fill(ellipse(88, 189, 4, 4), (20, 60, 190), 2.0)
    p["far"].stroke([(76, 150), (86, 160), (96, 168)], 13.0).stroke([(76, 150), (86, 160), (96, 168)], 8.0, (24, 32, 66))
    p["near"].stroke([(108, 150), (113, 162), (114, 172)], 14.0).stroke([(108, 150), (113, 162), (114, 172)], 9.0, (24, 32, 66))
    p["clump"].fill(smooth_shape([(80, 140), (95, 136), (106, 140), (112, 152), (100, 162), (88, 158)]), BLACK, 2.4)
    # Il taglio.
    order = ["jaw_near", "jaw_far", "palp_near", "palp_far", "head", "near", "far", "fn_b", "fn_a", "fn_c", "mn_b", "mn_c", "hn_b", "hn_c", "ff_b", "ff_a", "ff_c", "gf_b", "gf_a", "gf_c", "veil_a", "veil_b", "veil_c", "clump", "belly", "dome"]
    rig_cut.share(src, [(p[n], CUTS[n]) for n in order] + [(p["crown"], None)], ink_max=INK_MAX, wide=3.4, crumb=5.0, even=0.8)
    # Rimasugli di altri pezzi: chiari sulle antenne, un puntino fra le zanne.
    for name in ("near", "far"):
        real = p[name].real
        real[(real[..., 3] > 0.02) & (real[..., 0] > 0.32), :3] = np.array((24, 32, 66)) / 255.0
    p["crown"].real[570:, :, 3] = 0.0
    legs = p["crown"].real[360:480, 440:640]                    # l'inchiostro delle anche rimasto sulla corona
    legs[legs[..., :3].max(-1) < 0.3, 3] = 0.0
    # Sotto le zampe la corona continua: le sue stesse creste e placche, copiate piu' indietro, e un orlo a punte.
    crest = cut(p["crown"].real, [(115, 150), (118, 143), (121, 137), (128, 132), (134, 134), (140, 127), (147, 127), (153, 137), (155, 152), (152, 172), (140, 181), (122, 178), (113, 166)])
    under = np.zeros_like(src)
    for dx, dy, spin, tint in ((58, -14, 24.0, 0.8), (28, 1, 7.0, 0.88), (82, -34, 34.0, 0.76), (0, 4, 0.0, 0.9)):
        piece = moved(rotated(crest, (134, 152), spin), dx, dy, (tint, tint, tint))
        piece[..., 3] = piece[..., 3] > 0.5
        under = over(piece, under) if dx == 0 else over(under, piece)
    belly = [(104, 140), (118, 148), (150, 148), (178, 145), (204, 138), (228, 126), (242, 122), (244, 129), (237, 141), (229, 151), (214, 163), (196, 171), (174, 177), (148, 180), (120, 179), (108, 164)]
    inside = poly_mask(smooth_shape(belly)) > 0.5
    under[..., 3] *= inside
    low = np.zeros_like(src)                                        # dove le copie non arrivano: le stesse placche, senza crestina
    for dx, dy, spin in ((44, 8, 10.0), (68, 0, 22.0), (84, -8, 30.0), (98, -20, 40.0), (100, -36, 48.0), (74, -20, 26.0), (52, -8, 14.0), (30, -6, 6.0), (16, 8, 4.0), (30, 14, 6.0), (60, 14, 14.0), (74, 14, 22.0), (92, 2, 34.0), (106, -10, 44.0), (112, -26, 50.0)):
        low = over(low, moved(rotated(cut(crest, [(114, 151), (154, 151), (152, 172), (140, 181), (122, 178)]), (134, 166), spin), dx, dy, (0.78, 0.76, 0.8)))
    # In fondo a tutto le placche vere ripetute a specchio, lungo la pancia.
    yy, xx = (np.mgrid[0:len(src), 0:len(src)] + 0.5) / 3.0
    a = np.radians(24.0)
    u, v = (xx - 118) * np.cos(a) - (yy - 154) * np.sin(a), (xx - 118) * np.sin(a) + (yy - 154) * np.cos(a)
    fold = lambda t, n: np.abs((t + n) % (2 * n) - n)
    tile = p["crown"].real[np.clip(((154 + fold(v, 17.0)) * 3).astype(int), 0, len(src) - 1), np.clip(((118 + fold(u, 28.0)) * 3).astype(int), 0, len(src) - 1)]
    tile = np.where(tile[..., 3:] > 0.5, tile * np.array((0.78, 0.76, 0.8, 1.0)), np.array((130, 112, 136, 255)) / 255.0).astype(np.float32)
    low = over(low, tile * np.where(inside, 1.0, 0.0)[..., None].astype(np.float32))
    low[..., 3] = (low[..., 3] > 0.5) & inside
    p["crown"].under = over(low, under)
    # Nei teli niente resti delle zampe (stirandosi diventano fili di puntini): in alto sono placche della corona, il resto prende il colore del telo.
    high, _ = np.mgrid[0:len(src), 0:len(src)] / 3.0
    for name in ("veil_a", "veil_b", "veil_c"):
        real = p[name].real
        mine = real[..., 3] > 0.02
        dark, warm = real[..., :3].max(-1) < 0.3, real[..., 0] - real[..., 2]
        odd = mine & (((warm > 0.02) & (real[..., 0] > 0.25)) | dark)
        top = near_to(mine & (odd | ((warm > -0.05) & (real[..., 0] > 0.5) & (real[..., 0] < 0.95))) & (high < 160), 1.0) & mine & (name == "veil_a")
        p["crown"].real[top] = real[top]
        real[top, 3] = 0.0
        rest = near_to(odd & ~top, 0.7) & mine & ~top
        p[name].exact = True
        src[rest, :3] = real[rest, :3] = np.array((140, 162, 206)) / 255.0
    # La cupola: vetro e acqua.
    mine = p["dome"].real[..., 3] > 0.5
    y, x = (np.mgrid[0:len(src), 0:len(src)] + 0.5) / 3.0
    inside = lambda x, y, less: ((x - MID[0]) / (63.0 - less)) ** 2 + ((y - MID[1]) / (36.0 - less)) ** 2 < 1.0
    gloss = (rgb.min(-1) > 0.8) & (poly_mask([(126, 104), (128, 92), (150, 90), (150, 100), (136, 110)]) > 0.5)
    wet = mine & (rgb.max(-1) > 0.2) & ~gloss & inside(x, y, 5.0) & (y > surface(x))
    whole = p["dome"].real.copy()
    p["dome"].real = None
    p["water"].take_mask(src, wet)
    p["dome"].take_mask(src, mine & ~wet)
    del whole
    others = (src[..., 3] > 0.5) & ~mine
    for name in ("water", "dome"):
        skin = p[name].real[..., 3] > 0.5
        bad = skin & near_to(others, 4.0) & (rgb.max(-1) < 0.36) & inside(x, y, 3.0)
        dy, dx, off = nearest(skin & ~near_to(bad, 1.0) & (rgb.max(-1) > 0.36))
        ys, xs = np.nonzero(bad & (off < 40))
        src[ys, xs, :3] = p[name].real[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        p[name].keeps, p[name].grow, p[name].outlined = True, 0.0, False
    p["water"].exact = True

    def dome(x, y):
        away = np.sqrt(((x - MID[0]) / 64.6) ** 2 + ((y - MID[1]) / 36.8) ** 2)
        color = np.where((away > 0.965)[..., None], INK, np.where((y < 124)[..., None], AIR, DEEP))
        return color / 255.0, away < 1.0

    def water(x, y):
        color = np.where((y > 126)[..., None], DEEP, WATER)
        color = np.where((y < surface(x) + 2.0)[..., None], (112, 206, 244), color)
        return color / 255.0, inside(x, y, 5.0) & (y > surface(x))
    p["dome"].under, p["water"].under = rig_spider.blocky(dome, 3), rig_spider.blocky(water, 3)
    lids = []
    for n, (cx, cy, rx, ry) in EYES.items():
        lid = new(f"lid_{n}")
        lid.under = rig_spider.eyelid(src, cx, cy, rx, ry, ink=(150, 96, 20), thick=1.5, side=3, skin=(38, 48, 88))
        lids.append(lid)
    wave, pool, blade, sail = new("show_wave", ["wave"]), new("show_pool", ["pool"]), new("show_blade", ["blade"]), new("show_sail", [b for two in RIBS for b in two])
    rig_spider.billow(wave, 12, 114, 78, 106)
    rig_spider.cascade(blade, 70, 114, 106)
    rig_spider.fan(sail, SAIL_TOP, [ray(w, SAIL_LONG) for w in SAIL_WAYS], VEIL, VEIL_LOW, (146, 168, 210), (238, 244, 255))
    pool.fill(ellipse(30, 106, 22, 6), rig_spider.NIGHT).fill(ellipse(30, 106, 20.4, 4.8), rig_spider.BLUE).fill(ellipse(30, 105.4, 15, 3.4), rig_spider.SKY).fill(ellipse(30, 105.4, 11, 2.4), rig_spider.BLUE).fill(ellipse(26, 105, 5, 1.1), rig_spider.FOAM)
    drops = []
    for n in ("b1", "b2", "b3"):
        x0, y0 = next(b[2] for b in BONES if b[0] == n)
        b = new("show_" + n, [n])
        b.fill(ellipse(x0, y0, 3.2, 3.2), (188, 238, 252)).fill(ellipse(x0 + 0.5, y0 + 0.5, 1.9, 1.9), (40, 130, 210))
        drops.append(b)
    parts = [blade, sail, p["gf_a"], p["gf_c"], p["gf_b"], p["veil_c"], p["clump"], p["ff_a"], p["ff_c"], p["ff_b"], p["far"], p["palp_far"], p["belly"], p["dome"], p["water"]] + drops + [p["hn_a"], p["mn_a"], p["crown"], p["veil_b"], p["hn_c"], p["hn_b"], p["veil_a"], p["mn_c"], p["mn_b"],
             p["fn_a"], p["fn_c"], p["fn_b"], p["near"], p["jaw_far"], p["jaw_near"], p["head"]] + lids + [p["palp_near"], pool, wave]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name in ("near", "far"):
        w.chain(part.bones, 6.0)
        return
    if part.name == "show_sail":
        # Un ventaglio: ogni punto sta fra due stecche, e lungo la stecca fra le sue due ossa.
        dx, dy = w.x - SAIL_TOP[0], SAIL_TOP[1] - w.y
        way = np.degrees(np.arctan2(dy, dx)) % 360.0
        way = np.where(way > 270, way - 360, way)
        u = np.clip((way - SAIL_WAYS[0]) / (SAIL_WAYS[-1] - SAIL_WAYS[0]), 0, 1) * 3.0
        out = np.hypot(dx, dy) / SAIL_LONG
        far = np.clip((out - SAIL_MID + 0.12) / 0.24, 0, 1)
        far = far * far * (3 - 2 * far)
        for k in range(4):
            near = np.clip(1.0 - np.abs(u - k), 0, 1)
            w.put(f"sail{k}a", near * (1 - far)).put(f"sail{k}b", near * far)
        return
    if part.name == "veil_c":
        w.chain(part.bones[1:], 6.0)
        return
    if part.name.startswith("veil"):
        # Cucito alle due zampe: ogni punto segue quella piu' vicina, in mezzo si tende.
        w.chain(part.bones[2:4] + part.bones[5:7], 6.0)
        return
    x, y = w.x, w.y
    down = 1 - np.clip((y - surface(x)) / 24.0, 0, 1)
    edge = np.sqrt(((x - MID[0]) / 58.0) ** 2 + ((y - MID[1]) / 31.0) ** 2)
    inner = np.clip((1.0 - edge) / 0.25, 0.2, 1)
    total = np.zeros(len(x))
    for name, at in (("w1", 130), ("w2", 155), ("w3", 184), ("w4", 212)):
        much = np.exp(-0.5 * ((x - at) / 14.0) ** 2) * down * inner * 0.8
        w.put(name, much)
        total += much
    w.put("water", np.maximum(1 - total, 0.02))


HULL = {"dome": [(110, 140), (120, 172), (150, 178), (185, 172), (228, 152), (250, 112), (250, 96), (234, 78), (172, 76), (112, 110)], "head": [(80, 158), (118, 160), (92, 206), (78, 178)], "body": [(146, 197), (120, 194), (170, 186)], "palp_near": [(97, 230), (93, 229), (112, 220), (122, 212)], "palp_far": [(76, 226), (66, 213)], "jaw_near": [(96, 207)], "jaw_far": [(92, 207)]}


def clips():
    spider = rig_spider.Spider(BONES, hip=(210, 190), shoulder=(84, 190), middle=(146, 150))
    return rig_spider_weaver.clips(spider, rig_spider.Shell(BONES), HULL, TIPS, (FOLD, RIBS, CLAW))
