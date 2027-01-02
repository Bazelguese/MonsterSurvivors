"""Ricetta della megattera, stadio 3: la marea. Un corpo grande che quasi non si muove e quattro pinne che pendono come mantelli; ognuna e'
un nastro che finisce in un'onda arricciata. La gola si gonfia in due punti e la lunga cresta sta posata sulla testa. Si sforna con
python3 tools/rig_bake.py megattera_3."""

import sys

import numpy as np

import rig_moves
import rig_whale
import rig_whale_tide
from rig_core import Part, aside_bones, poly_mask, smooth_shape, step
from rig_dots import sweep
from rig_float import Float

NAME = "megattera_3"
PICTURE = "megattera_3"
BLOCK = 2.0
INK = (0, 0, 0)
FLOATS = True
CRUMBS = 6
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
BLUE, NAVY, PLUM = (76, 116, 192), (50, 58, 94), (104, 88, 118)
CREAM, SHADE = (244, 232, 214), (200, 170, 164)

SPINE = rig_whale.Ribbon([(24, 43), (68, 50), (108, 70), (130, 95), (142, 126), (156, 158), (180, 172), (207, 158), (212, 148)], [14, 24, 28, 32, 36, 28, 16, 12, 12],
                         ["head", "neck", "body", "tail1", "tail2", "tail3"], [0, 1.9, 3.1, 5, 6, 7], soft=1.3)
# Le quattro pinne: davanti (a) e dietro (b) dalla nostra parte, fuori (c) e dentro (d) dall'altra.
ARMS = {
    "a": rig_whale.Ribbon([(100, 112), (95, 140), (95, 165), (98, 190), (110, 212), (125, 232), (145, 243), (160, 240), (166, 229), (158, 220), (150, 224), (153, 231), (158, 227)],
                          [7, 9, 13, 19, 20, 17, 10, 10, 7, 5, 5, 4, 3], ["a1", "a2", "a3", "a4", "a5"], [0, 2.2, 4.2, 6.2, 8.4]),
    "b": rig_whale.Ribbon([(119, 97), (121, 118), (124, 140), (128, 162), (138, 182), (152, 199), (170, 207), (183, 203), (186, 194), (178, 187), (171, 191), (175, 196), (179, 192)],
                          [14, 16, 19, 20, 19, 14, 9, 9, 7, 5, 5, 4, 3], ["b1", "b2", "b3", "b4", "b5"], [0, 2.2, 4.2, 6.2, 8.4]),
    "c": rig_whale.Ribbon([(38, 112), (24, 135), (17, 158), (16, 182), (22, 202), (32, 217), (44, 219), (49, 211), (43, 203), (36, 207), (40, 212), (44, 208)],
                          [7, 8, 12, 14, 15, 11, 7, 6, 5, 4, 3, 3], ["c1", "c2", "c3", "c4", "c5"], [0, 2, 3.8, 5.5, 7.3]),
    "d": rig_whale.Ribbon([(46, 124), (38, 145), (39, 165), (46, 182), (56, 195), (67, 199), (72, 191), (66, 183), (60, 187), (63, 191), (66, 188)],
                          [6, 8, 11, 15, 11, 7, 6, 5, 4, 3, 3], ["d1", "d2", "d3", "d4", "d5"], [0, 1.6, 3, 4.6, 6.3]),
}
HIDDEN = {"a": 2.6, "b": 2.0, "c": 2.1, "d": 1.8}      # fin dove continua, da ferma, sotto quella davanti
CUTS = {"a": 8.0, "b": 8.0, "c": 7.0, "d": 6.0}      # dove comincia il ricciolo, che e' un pezzo a parte

WATER = {"wave": (110, 220), "tide": (128, 200), "surge": (180, 120)}      # dove sta il perno di ogni effetto nel foglio
ASIDE = tuple(WATER)      # i loro punti, da fermi, stanno fuori dal foglio (rig_core)
BONES = [
    ("body", None, (136, 128), (131, 100)),
    ("neck", "body", (130, 96), (106, 70)), ("head", "neck", (104, 68), (22, 43)),
    ("horn1", "head", (54, 38), (94, 27)), ("horn2", "horn1", (94, 27), (133, 31)),
    ("jaw", "head", (96, 74), (24, 52)), ("gula1", "neck", (92, 92), (40, 92)), ("gula2", "body", (94, 138), (44, 146)),
    ("lid_near", "head", (77, 52), (77, 61)),
    ("tail1", "body", (156, 158), (180, 172)), ("tail2", "tail1", (180, 172), (206, 160)), ("tail3", "tail2", (206, 160), (212, 142)),
    ("fl1", "tail3", (202, 156), (187, 132)), ("fl2", "fl1", (188, 122), (204, 118)), ("fr1", "tail3", (218, 156), (244, 138)), ("fr2", "fr1", (243, 122), (229, 119)),
    *ARMS["a"].bones("body"), *ARMS["b"].bones("body"), *ARMS["c"].bones("body"), *ARMS["d"].bones("body"),
    *aside_bones(WATER),
]
LEGS = []
LOOSE = [("horn2", 0.04, 140.0, 12.0), ("tail3", 0.04, 130.0, 12.0), ("fl2", 0.08, 140.0, 10.0), ("fr2", 0.08, 140.0, 10.0),
         *[(f"{k}{n}", much, 120.0, 11.0) for k in "abcd" for n, much in ((3, 0.03), (5, 0.07))]]

THROAT = [(22, 48.6), (30, 50), (36, 52), (40, 56), (46, 57), (50, 60), (57, 59), (66, 64), (70, 69), (78, 69), (86, 70), (94, 74), (101, 80), (104, 88), (104, 98), (101, 103), (97, 111), (94, 115.6), (89, 117), (86.4, 121), (85.8, 134), (87, 138), (85.4, 147),
          (81.6, 151), (80, 158), (80.6, 165), (82, 170), (82, 184), (76, 183), (62, 173), (48, 156), (38, 136), (36, 122), (34, 110), (40, 84), (36, 70), (24, 58), (20, 52)]
AREAS = {
    "a": [(96, 113), (102, 111), (100, 116), (98.4, 128), (99, 138), (102, 143), (104, 156), (108, 168), (114, 178), (125, 188), (127, 192), (126, 194), (121, 197.4), (128, 201), (134, 204.5), (142, 209), (150, 213), (176, 218), (176, 256), (90, 256), (76, 230), (79, 192), (83, 186), (83, 168), (80.8, 164), (81, 155), (84, 149.6), (87.4, 146), (88.6, 137), (86.6, 132), (86.8, 122), (89, 118), (94, 114.6), (98, 110)],
    "b": [(106, 98), (108, 93), (116, 90), (127, 90), (132, 97), (133.6, 105), (131.6, 112), (138, 121), (142, 134), (143, 145), (154, 148), (154, 160), (146, 162), (148, 170), (162, 174), (162, 183), (156.6, 184.6), (154.6, 186), (155.4, 189), (158, 193), (161, 196.4), (165, 198.6), (167, 198.4), (168, 196), (194, 190), (194, 218), (170, 216.4), (160, 215.7), (150, 212.8), (142, 208.8), (134, 204.3), (128, 200.8), (121, 196.8), (118, 186), (108, 170), (104, 156), (101.6, 143), (98.6, 134), (99, 124), (102, 116), (104, 106)],
    "c": [(36, 106), (36.4, 128), (30, 140), (28.4, 160), (29, 166), (32.6, 169), (33.2, 177.4), (29.5, 178.6), (29.5, 181.6), (33, 183), (37.6, 187), (39.4, 191), (34, 195), (34, 198), (56, 196), (56, 230), (0, 230), (0, 140), (18, 112)],
    "d": [(36.4, 130), (40, 138), (50, 156), (62, 171), (78, 176), (80, 206), (50, 206), (37, 188), (32, 176), (28.4, 164), (29, 142)],
}
TIPS = {
    "a": [(159.6, 229), (174, 227), (171, 220), (166, 217), (158, 216.2), (151, 216.2), (146, 218), (143, 223), (143, 230), (148, 233.4), (158, 234), (160, 231)],
    "b": [(179.6, 194), (191, 194), (189.4, 190.4), (187, 187.2), (184.4, 184.6), (181, 182.7), (175, 182.7), (171.6, 184.4), (168.4, 187), (165.6, 191), (166.6, 196), (170, 198.4), (178, 198.6), (180, 196)],
    "c": [(44.4, 210), (56, 209), (56, 196), (31, 196), (31, 210), (36, 213.6), (42, 214), (45, 212)],
    "d": [(66.6, 190), (78, 189), (78, 176), (55, 176), (55, 187), (59, 192), (65, 193), (67, 192)],
}
EYE = [(69, 53.6), (71, 51.6), (84, 51.6), (86, 54), (84, 58), (80, 60.4), (73, 60.4), (69.6, 57.6)]

HOLES = [[(94, 20), (140, 20), (140, 36), (162, 90), (180, 140), (150, 140), (94, 60)], [(199, 109), (213, 109), (211, 124), (203, 124), (200, 117)], [(222, 109), (240, 109), (238, 117), (233, 119), (230, 126), (222, 126)],
         [(145, 214), (173, 214), (173, 240), (158, 236), (145, 222)], [(124, 204), (138, 204), (138, 213), (124, 213)], [(20, 50), (32, 50), (44, 84), (34, 84)], [(46, 200), (54, 200), (54, 212), (46, 212)]]
# Avanzi dello sfondo, chiusi fra una pinna e l'altra.
SCRAPS = [[(28, 176), (39, 176), (39, 186), (33, 185), (28, 182)], [(35, 189), (40, 189), (54, 199), (56, 206), (51, 206), (44, 199), (36, 195)], [(129, 203), (136, 203), (142, 209), (138, 212), (134, 208)],
          [(147, 213), (170, 213), (170, 221), (158, 217), (147, 217)]]
# I due lobi della coda, con la loro voluta.
LEFT = rig_whale.Ribbon([(205, 158), (197, 146), (188, 130), (190, 118), (199, 113), (207, 117), (206, 125), (202, 121)], [12, 14, 9, 7, 5, 4, 4, 3], ["fl1", "fl2"], [0, 3])
RIGHT = rig_whale.Ribbon([(216, 160), (232, 148), (244, 132), (241, 118), (232, 113), (226, 118), (227, 126), (231, 121)], [12, 14, 9, 7, 5, 4, 4, 3], ["fr1", "fr2"], [0, 3])

spots = rig_whale.Spots(sys.modules[__name__])


def build_parts(src):
    rig_whale.seal(src, zones=HOLES)
    rig_whale.wipe(src, SCRAPS)
    rig_whale.islands(src)
    rig_whale.trim(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    arms, tips = {}, {}
    for key, road in ARMS.items():
        cut, last = CUTS[key], len(road.points) - 1
        arms[key], tips[key] = new("arm_" + key, road.names + ["body"]), new("tip_" + key, road.names)
        arms[key].reach(road.shape(0, HIDDEN[key], 0), shade=1.0, line=3.0).take(src, AREAS[key], minus=[TIPS[key]])
        tips[key].reach(road.shape(cut - 0.5, last, 1.0, True), shade=1.0, line=2.8, grow=0.0).take(src, TIPS[key])
    horn = new("horn", ["horn1", "horn2", "head"])
    horn.take(src, [(46, 20), (60, 14), (140, 10), (140, 44), (104, 44.6), (99, 39.4), (90, 36), (80, 37), (72, 41), (62, 46), (56, 47), (52, 44)])
    face = new("face", ["head"]).take(src, [(10, 28), (48, 24), (52, 44), (56, 47), (66, 51.4), (69, 60), (80, 65), (92, 62), (99, 73), (98, 77)] + THROAT[11:0:-1] + [(16, 49)])
    throat = new("throat", ["gula1", "gula2", "jaw"] + SPINE.names[:4])
    throat.reach(smooth_shape([(26, 44), (50, 50), (76, 60), (104, 74), (112, 94), (118, 122), (130, 150), (150, 174), (168, 186), (164, 198), (140, 199), (112, 194), (86, 187), (60, 172), (38, 138), (42, 84), (28, 60)]), shade=1.0, line=3.2, exact=True)
    throat.fill([(10, 30), (130, 30), (130, 122), (84, 122), (60, 80), (10, 60)], CREAM).fill([(82, 116), (118, 104), (190, 160), (190, 210), (70, 210), (80, 150)], SHADE).fill([(10, 30), (70, 40), (100, 70), (70, 70), (20, 52)], SHADE)
    for pleat in ([(88, 112), (96, 138), (112, 164), (136, 185)], [(79, 158), (92, 174), (112, 187), (134, 193)]):      # le pieghe, sotto le pinne
        throat.stroke(pleat, 2.0, (150, 112, 134))
    rig_whale.only_inside(throat).take(src, THROAT).take(src, [(150, 186.4), (167, 186.4), (167, 199), (150, 199)], minus=[AREAS["b"], TIPS["b"]])
    trunk = new("trunk", SPINE.names + ["fl1", "fl2", "fr1", "fr2"])
    trunk.reach(smooth_shape([(99, 84), (116, 82), (138, 98), (150, 128), (160, 158), (176, 176), (170, 192), (160, 189), (142, 169), (124, 144), (113, 118), (107, 98)]), shade=1.0, line=2.6)
    trunk.fill([(80, 70), (190, 70), (190, 200), (80, 200)], NAVY).fill([(110, 128), (126, 150), (146, 172), (160, 183), (190, 170), (190, 210), (80, 210)], PLUM)
    rig_whale.only_inside(trunk)
    trunk.reach([(50, 38), (60, 36), (76, 32.6), (92, 34), (108, 46), (92, 58), (60, 50)])
    trunk.fill([(52, 41), (62, 39), (76, 36), (90, 37), (98, 41), (98, 52), (60, 52)], (60, 88, 156))
    trunk.take_rest(src, [(0, 0), (178.4, 0), (178.4, 146), (192, 158), (200, 168), (208, 174), (214, 172), (256, 176), (256, 256), (0, 256)], [*arms.values(), *tips.values(), horn, face, throat])
    fluke = new("fluke", SPINE.names[3:] + ["fl1", "fl2", "fr1", "fr2"]).take(src, [(178.4, 104), (256, 104), (256, 172), (214, 172), (203, 170), (197, 164), (192, 158), (180, 146)])
    maw = new("show_maw", ["head", "jaw"]).fill(smooth_shape([(26, 48), (50, 56), (76, 66), (98, 78), (84, 88), (54, 78), (30, 62)]), (58, 28, 50))
    baleen = new("show_baleen", ["head"])
    for k in range(13):
        x = 32 + 4.8 * k
        y = 50 + 0.36 * (x - 32)
        baleen.fill([(x, y - 6), (x + 4.8, y - 5), (x + 4.4, y + 12 + 4 * np.sin(k / 12 * np.pi)), (x + 1.6, y + 12 + 4 * np.sin(k / 12 * np.pi))], CREAM if k % 2 else SHADE)
    lid = rig_whale.flat_lid(new("lid_near", ["lid_near"]), EYE, 57.6, (74, 110, 186), (64, 96, 168), ink=2.2)
    wave = rig_whale_tide.paint_wave(Part("show_wave", ["wave"], BLOCK / 2, INK), WATER["wave"])
    surge = rig_whale_tide.paint_surge(Part("show_surge", ["surge"], BLOCK / 2, INK), WATER["surge"])
    tide = rig_whale_tide.paint_tide(Part("show_tide", ["tide"], BLOCK / 2, INK), WATER["tide"])
    parts = [tide, surge, tips["c"], arms["c"], tips["d"], arms["d"], maw, baleen, throat, fluke, trunk, face, lid, horn, tips["a"], arms["a"], tips["b"], arms["b"], wave]
    sweep(src, parts)
    spots.take(parts, src)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    kind, key = part.name[:3], part.name[-1]
    if kind == "arm":
        road = ARMS[key]
        crest = {"a": ((y < 223) & (x > 104) & (x < 146), 5), "b": ((y < 191) & (x < 165), 5), "c": (y < 202, 4.4), "d": (y < 184, 3.6)}[key]
        road.weigh(w, 0, CUTS[key] + 0.8, crest=crest)
        rig_whale.soften(w, 3.5)
    elif kind == "tip":
        ARMS[key].weigh(w, CUTS[key] - 1.2, len(ARMS[key].points) - 1)
        rig_whale.soften(w, 3.0)
    elif part.name == "horn":
        k = step(48, 64, x)
        k2 = step(80, 108, x)
        w.put("head", 1 - k).put("horn1", k * (1 - k2)).put("horn2", k * k2)
    elif part.name == "show_maw":
        k = step(-6, 10, y - (52 + 0.36 * (x - 28)))
        w.put("jaw", k).put("head", 1 - k)
    elif part.name == "throat":
        SPINE.weigh(w, 0, 6)
        jaw = step(92, 66, y - 0.1 * (x - 60)) * step(104, 88, x)
        out = step(100, 64, x - 0.08 * (y - 100))
        g1, g2 = step(66, 90, y) * step(136, 104, y) * out, step(104, 136, y) * np.maximum(out, 0.7 * step(140, 176, y) * step(100, 84, x))
        rig_whale.leave_room(w, {"jaw": jaw, "gula1": g1 * (1 - jaw), "gula2": g2 * (1 - jaw)})
    elif part.name in ("trunk", "fluke"):
        SPINE.weigh(w, 0, 8)
        edge = 213 - 0.6 * np.clip(y - 139, -4, 30)         # dove finisce un lobo e comincia l'altro
        left, right = step(edge + 1.5, edge - 1.5, x), step(edge - 1.5, edge + 1.5, x)
        up = np.maximum(left * step(164, 150, y), right * step(172, 154, y - 0.25 * (x - 214))) * (part.name == "fluke")
        s1, s2 = LEFT.along(x, y, 0, 7), RIGHT.along(x, y, 0, 7)
        h1, h2 = step(LEFT.mark(2.2), LEFT.mark(4), s1), step(RIGHT.mark(2.2), RIGHT.mark(4), s2)
        rig_whale.leave_room(w, {"fl1": up * left * (1 - h1), "fl2": up * left * h1, "fr1": up * right * (1 - h2), "fr2": up * right * h2})


def clips():
    return rig_whale_tide.clips(Float(BONES, hip=(156, 180), shoulder=(100, 130), middle=(130, 130)), BONES, spots)
