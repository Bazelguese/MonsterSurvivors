"""Ricetta del martin pescatore, stadio 3: d'acciaio lucido, il collo lungo, la gola bianca e un'ala sola che gli fa da mantello.
Ogni piuma lunga e' un pezzo rigido col suo osso, che nasce sotto la spalla: cosi' l'ala si apre a ventaglio e si richiude senza buchi.
L'altra ala sta dietro al corpo: da fermo se ne vedono solo due punte sotto il petto. Si sforna con python3 tools/rig_bake.py martin_3."""

import numpy as np

import rig_cut
import rig_dots
import rig_martin_blade
import rig_moves
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_martin import Wader, ground

NAME = "martin_3"
PICTURE = "martin_3"
BLOCK = 1.0
INK = (3, 3, 5)
INK_MAX = 0.13
BLUE, SKY, WHITE = (131, 154, 212), (120, 190, 252), (232, 232, 232)
DARK, STEEL, LIGHT = (0, 72, 116), (70, 116, 142), (30, 150, 232)
FAR_DARK, FAR_STEEL, FAR_LIGHT, FAR_GLOW = (2, 56, 92), (40, 88, 118), (150, 198, 230), (126, 166, 204)
LEG, LEG_DARK = (84, 124, 158), (52, 84, 112)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

ROOT = (155, 131)       # dove nascono le piume lunghe
FAR_ROOT = (128, 128)   # l'altra ala: dietro la base del collo. Le sue piume da ferme stanno una sull'altra, a testa in giu', dentro il petto
BONES = [
    ("body", None, (155, 206), (148, 168)),
    ("tail1", "body", (154, 206), (166, 230)),
    ("bib", "body", (110, 142), (106, 112)),
    ("n1", "body", (113, 142), (118, 121)), ("n2", "n1", (118, 121), (121, 100)), ("n3", "n2", (121, 100), (121, 80)), ("n4", "n3", (121, 80), (119, 60)),
    ("head", "n4", (119, 57), (114, 28)),
    ("crest", "head", (138, 34), (178, 29)), ("plume1", "head", (94, 40), (104, 8)), ("plume2", "head", (112, 26), (132, 5)),
    ("jaw", "head", (96, 54), (40, 62)),
    ("lid", "head", (106.5, 37.8), (106.5, 53.2)),
    # L'ala vicina: arm la muove tutta, p1-p6 le piume lunghe dall'alto al basso, q4-q7 le copritrici.
    ("arm", "body", (147, 128), (182, 186)),
    ("tuft", "arm", (142, 117), (184, 116)), ("under", "arm", (136, 138), (141, 180)),
    ("p1", "arm", ROOT, (212, 133)), ("p2", "arm", ROOT, (227, 152)), ("p3", "arm", ROOT, (233, 178)), ("p4", "arm", ROOT, (235, 213)), ("p5", "arm", ROOT, (231, 240)), ("p6", "arm", ROOT, (219, 249)),
    ("q4", "arm", (158, 138), (197, 162)), ("q5", "arm", (166, 154), (188, 181)), ("q6", "arm", (152, 160), (189, 206)), ("q7", "arm", (148, 162), (168, 203)),
    # L'altra ala, dietro al corpo.
    ("veil", "body", FAR_ROOT, (128, 160)),
] + [(name, "veil", FAR_ROOT, (128, FAR_ROOT[1] + long)) for name, long in (("f1", 58), ("f2", 60), ("f3", 60), ("f4", 57), ("f5", 53), ("f6", 48), ("g1", 34), ("g2", 35), ("g3", 32))] + [
    ("hn1", "body", (166, 194), (172, 220)), ("hn2", "hn1", (172, 220), (173, 237)), ("hn3", "hn2", (173, 238), (164, 250)),
    ("hf1", "body", (142, 192), (140, 218)), ("hf2", "hf1", (140, 218), (138, 233)), ("hf3", "hf2", (138, 234), (126, 244)),
]
LEGS = [("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("crest", 0.12, 200.0, 8.0), ("plume1", 0.12, 210.0, 8.0), ("plume2", 0.12, 210.0, 8.0), ("tail1", 0.2, 170.0, 9.0)] + [(f"p{i}", 0.08, 230.0, 8.0) for i in range(1, 7)]
# Le punte delle piume: strisciano per terra (chi si abbassa le fa salire, vedi trail in rig_martin_blade).
TIPS = [("p1", 214, 135), ("p2", 229, 155), ("p3", 235, 180), ("p4", 237, 215), ("p5", 233, 241), ("p6", 221, 250), ("q6", 189, 207)]
# I punti che non devono finire sotto terra.
EDGE = [("head", 20, 65), ("jaw", 30, 65), ("jaw", 44, 65), ("head", 95, 68), ("head", 86, 64), ("head", 104, 62), ("crest", 181, 30), ("crest", 158, 66), ("crest", 141, 75), ("plume2", 133, 3), ("plume1", 106, 4), ("n4", 112, 82), ("n3", 108, 96), ("n2", 98, 116), ("body", 88, 144), ("body", 92, 158), ("body", 98, 167), ("body", 112, 178), ("body", 132, 204), ("body", 150, 211), ("body", 176, 210), ("tail1", 167, 233)] + TIPS

HEAD = [(14, 66), (14, 56), (60, 46), (84, 42), (94, 36), (104, 28), (122, 22.5), (140, 24), (153, 29.5), (141, 39), (136, 43.5), (128, 48), (120, 51), (112, 51.5), (106, 56), (95, 57.5), (95, 53.6), (80, 54.4), (60, 57), (40, 60.4), (26, 62.6)]
JAW = [(24, 63), (40, 60.4), (60, 57), (80, 54.4), (95, 53.6), (95, 57.6), (82, 59), (60, 61), (40, 63), (26, 64)]
PLUME1 = [(82, 44), (82, 28), (98, 4), (107, 4), (104, 26), (95, 36), (87, 43)]
PLUME2 = [(103, 27), (105, 10), (126, 2), (136, 2), (132, 14), (122, 23), (110, 26)]
CREST = [(122, 22.5), (132, 15), (172, 12), (184, 30), (158, 48), (164, 68), (146, 81), (137, 79), (132.6, 74), (134, 66), (134.5, 58), (139.4, 47), (138, 42), (153, 30), (140, 24)]
ARM = [(128, 126), (131, 118), (137, 115.5), (151, 118), (165, 123.5), (176, 131), (189, 144), (189, 146), (178, 145.2), (168, 140.5), (160.5, 133.5), (159, 137), (159, 143), (164, 149), (170, 157), (172, 169.4), (160, 167), (151.2, 158), (151, 170), (150, 180), (141, 171.5), (135, 162), (135, 150), (136.4, 141), (133, 136), (129, 132)]
UNDER_WING = [(123, 160), (126, 148), (129, 138), (133, 135.6), (136.4, 141), (135, 150), (135, 162), (141, 171.5), (145.4, 176), (143, 184), (138, 184), (136, 171), (130, 172), (130.4, 160)]
TUFT = [(134, 116), (136, 108), (145, 100), (161, 100), (162, 108), (189, 110), (194, 112), (193, 122), (186, 121.6), (180, 120.6), (165, 120.4), (151, 118), (140, 116.4)]
COVERTS = [
    ("q4", [(159, 134), (168, 140.5), (178, 145.2), (181, 145.5), (190, 152), (199, 163), (180, 162.4), (170, 157.4), (163, 149), (158, 143)], [(158, 134), (165, 133), (174, 137), (181, 144.6), (184, 152), (178, 158), (166, 155), (154, 144)]),
    ("q5", [(169, 157), (180, 162.6), (177, 162.5), (185, 170), (190, 182), (180, 179.6), (170, 171.4), (164, 168), (171, 169)], [(162, 146), (171, 147), (177, 156), (181, 165), (182, 173), (172, 172), (161, 163), (156, 150)]),
    ("q6", [(151, 160), (160, 167), (170, 170), (181, 180), (183, 182), (188, 192), (190, 208), (180, 199.6), (168, 188), (158, 176), (151, 168)], [(148, 148), (160, 146), (172, 160), (184, 180), (186, 192), (170, 186), (154, 170), (146, 158)]),
    ("q7", [(151, 168), (158, 176), (168, 188), (169, 205), (158, 194), (148, 181), (150, 178)], [(140, 150), (152, 146), (162, 164), (168, 184), (168, 196), (154, 184), (144, 168)]),
]
LONG = [
    ("p6", [(168, 188), (180, 199.6), (189.6, 208), (189.6, 204.5), (200, 219), (212, 232), (220, 240), (224, 254), (205, 251), (180, 228), (170, 207), (169, 203)]),
    ("p5", [(182, 181), (188, 181.4), (198, 191), (210, 201), (230, 212), (240, 217), (226, 217), (237, 232), (236, 244), (226, 243), (212, 232), (200, 219), (189.6, 204.5), (188, 192)]),
    ("p4", [(176, 162.6), (196, 162.6), (205, 168), (216, 174), (224, 181), (242, 216), (232, 214), (210, 201), (198, 191), (188, 181.4), (185, 170)]),
    ("p3", [(181, 145.4), (188, 145.8), (198, 148.6), (212, 153), (224, 156), (239, 170), (238, 183), (224, 181), (216, 174), (205, 168), (196, 162.4), (190, 152)]),
    ("p2", [(176, 131), (184, 133.5), (196, 135), (210, 137.4), (232, 148), (232, 158), (224, 157), (212, 153), (198, 148.6), (189, 145.6)]),
    ("p1", [(151, 118), (165, 120.4), (180, 120.6), (190, 116), (218, 128), (218, 140), (210, 137.4), (196, 135), (184, 133.5), (176, 131), (165, 123.5)]),
]
# Dove ogni piuma lunga continua, sotto quelle davanti, fino alla spalla. Non deve sporgere da li' sotto, se no resterebbe un dente.
ROOTS = {
    "p1": [(148, 125), (156, 119.6), (170, 119.4), (184, 121.6), (200, 126), (200, 136), (184, 135), (166, 136), (152, 136)],
    "p2": [(148, 128), (154, 122), (168, 124), (182, 130), (200, 136), (204, 148), (190, 148), (172, 144), (150, 138)],
    "p3": [(148, 130), (155, 123), (166, 128), (178, 136), (188, 144.6), (196, 150), (203, 166), (194, 163), (180, 156), (164, 147), (150, 139)],
    "p4": [(147, 132), (154, 124), (164, 131), (176, 145), (186, 158), (198, 164), (206, 188), (194, 188), (184, 176), (170, 160), (154, 143)],
    "p5": [(146, 134), (153, 125), (163, 132), (173, 146), (180, 159), (185, 172), (190, 182), (200, 194), (204, 220), (194, 208), (184, 193), (170, 172), (154, 148)],
    "p6": [(145, 134), (152, 126), (161, 133), (170, 148), (177, 164), (183, 183), (188.6, 200), (196, 214), (184, 224), (171, 206.6), (166, 197), (159, 180), (150, 154)],
}
# L'orlo di sotto di ogni piuma continua nero sotto quella che le sta davanti: fra le due non restano forellini.
HEMS = {"p1": [(182, 134), (196, 136), (210, 138.4)], "p2": [(188, 146.4), (198, 149.6), (212, 154), (223, 157.6)], "p3": [(195, 163.4), (204.4, 169.4), (215.4, 175.4), (223.4, 182.2)], "p4": [(187, 182.4), (197, 192.2), (209, 202.4), (229, 213.4)], "p5": [(188.4, 205.4), (199, 220), (211, 233), (221, 240)]}
SHINE = {"p1": [(160, 127), (190, 126)], "p2": [(160, 130), (196, 142)], "p3": [(160, 133), (192, 153)], "p4": [(158, 134), (192, 170)], "p5": [(157, 136), (178, 168), (194, 194)], "p6": [(155, 138), (172, 172), (184, 204)]}
FAR_SHAPE = {"f1": 20, "f2": 21, "f3": 21, "f4": 21, "f5": 20, "f6": 19, "g1": 18, "g2": 19, "g3": 18}
SKIRT = [[(100, 163), (106, 162), (113, 173), (114, 180), (113, 192), (102, 192)], [(113.6, 180), (122, 190), (131.6, 200), (131, 214), (126, 214), (112, 192)]]
FOOT_NEAR = [(156, 209.4), (163, 206.4), (171, 206), (178, 212), (179, 224), (181, 236), (190, 246), (182, 256), (156, 256), (156, 243), (167, 236), (168.6, 224), (162, 219)]
FOOT_FAR = [(131, 199), (140, 205), (150, 209.4), (149, 219), (147, 224), (146, 236), (152, 246), (118, 252), (118, 236), (134, 232), (136, 223), (130, 212)]
TAIL = [(150, 210), (157, 210), (163, 220), (168.6, 224), (168, 234), (148, 226), (147.6, 219)]


def blade(root, tip, wide, start=0.0):
    """La forma di una piuma: stretta alla radice, larga a due terzi, a punta. Torna i punti di sopra e quelli di sotto."""
    root, tip = np.array(root, float), np.array(tip, float)
    along = tip - root
    side = np.array((-along[1], along[0])) / np.hypot(*along)
    spots = [(start, 0.34), (0.2, 0.42), (0.45, 0.5), (0.68, 0.48), (0.86, 0.3), (1.0, 0.03)]
    line = lambda sign: [tuple(root + along * u + side * sign * w * wide) for u, w in spots if u >= start]
    return line(1.0), line(-1.0)


def feather(part, root, tip, wide, dark, steel, light, glow):
    """Una piuma intera, disegnata: il fondo scuro, il lucido in mezzo, il filo di luce verso la punta, l'orlo nero."""
    low, high = blade(root, tip, wide)
    shape = smooth_shape(high + low[::-1])
    part.reach(shape)
    part.fill(shape, dark)
    root, tip = np.array(root, float), np.array(tip, float)
    at = lambda u, v: tuple(root + (tip - root) * u + np.array((-(tip - root)[1], (tip - root)[0])) / np.hypot(*(tip - root)) * v * wide)
    part.fill(smooth_shape([at(0.12, -0.12), at(0.5, -0.2), at(0.84, -0.06), at(0.5, 0.08)]), steel)
    part.fill([at(0.74, 0.02), at(0.84, -0.2), at(0.97, 0.0), at(0.84, 0.16)], glow)
    part.stroke([at(0.3, 0.27), at(0.5, 0.31), at(0.7, 0.27), at(0.86, 0.13)], 0.11 * wide, light)
    return part


def lend(giver, taker, like, where=None):
    """I pixel di quel colore passano a un altro pezzo (il corpo che si vede fra una piumetta e l'altra)."""
    mine = (giver.real[..., 3] > 0.5) & like(giver.real[..., :3])
    if where is not None:
        mine &= poly_mask(where) > 0.5
    taker.real[mine] = giver.real[mine]
    giver.real[mine] = 0.0


def build_parts(src):
    new = lambda name, bones, line=3.0: Part(name, bones, BLOCK, INK).reach(line=line)
    far, near = new("leg_far", ["hf1", "hf2", "hf3"]), new("leg_near", ["body", "hn1", "hn2", "hn3"])
    # Le cosce fin dentro la pancia: quella vicina ha lo stesso colore del corpo e ci si scioglie, senza riga.
    far.reach(smooth_shape([(131, 206), (130, 194), (138, 186), (146, 190), (149, 202), (146, 212), (138, 210)])).fill(smooth_shape([(130, 207), (129, 194), (138, 184), (147, 189), (150, 202), (147, 213), (138, 212)]), SKY)
    near.reach(smooth_shape([(157, 212), (154, 200), (158, 188), (170, 184), (179, 195), (179, 214), (168, 216)]), outlined=False).fill(smooth_shape([(157, 212), (153, 200), (158, 187), (171, 182), (181, 195), (181, 214), (168, 218)]), BLUE)
    tail = new("tail", ["tail1"])
    tail.reach(smooth_shape([(146, 214), (142, 200), (150, 190), (162, 194), (170, 210), (170, 226), (160, 226)])).fill([(138, 220), (138, 186), (166, 186), (176, 226), (160, 230)], DARK)
    tail.fill(smooth_shape([(148, 200), (158, 198), (166, 212), (166, 222), (156, 216)]), STEEL)
    trunk = new("trunk", ["body", "bib", "n1", "n2", "n3", "n4", "head"])
    back = [(132, 108), (140, 113), (150, 120), (162, 136), (171, 156), (176, 180), (178, 200), (178, 214)]
    trunk.reach(smooth_shape([(116, 60), (100, 56), (104, 42), (118, 34), (132, 38), (136, 50), (133, 66)]))
    trunk.reach([(126, 104)] + back + [(150, 208), (120, 170)])
    trunk.fill([(80, 62), (84, 50), (104, 38), (118, 34), (119, 52), (110, 66)], WHITE).fill([(118, 34), (134, 36), (142, 50), (140, 70), (128, 70), (118, 54)], SKY).fill([(130, 58), (144, 52), (144, 76), (132, 76)], BLUE)
    trunk.fill([(124, 100), (134, 104)] + [(x + 4, y - 2) for x, y in back[1:]] + [(176, 220), (140, 210), (124, 160)], BLUE)
    trunk.fill(smooth_shape([(118, 146), (128, 138), (138, 144), (147, 162), (150, 180), (141, 188), (122, 193), (112, 176)]), SKY)
    # La riga del mento continua un poco sotto quella del becco: vista di sbieco non ci resta una fessura.
    trunk.reach([(73, 60), (86, 59), (88, 64), (73, 63.6)]).stroke([(74.5, 61.8), (86, 61.8)], 3.4, INK)
    # Il fianco sotto l'ala: qualche piuma accennata, perche' aprendosi non resti una macchia liscia.
    for x, y in ((148, 142), (160, 158), (158, 176), (166, 190), (154, 196)):
        trunk.stroke([(x - 5, y - 2), (x - 1, y + 3), (x + 4, y - 1)], 1.6, (98, 122, 186))
    trunk.stroke([(147, 121), (158, 136), (167, 156), (172, 180), (173.5, 204)], 5.0, (104, 128, 190))
    head = new("head", ["head"])
    jaw = new("jaw", ["jaw"], 2.0)
    jaw.reach([(26, 62.4), (60, 55.6), (84, 51), (99, 48), (101, 55), (92, 58)]).fill([(20, 64), (60, 54), (84, 48), (102, 46), (102, 60), (60, 62)], DARK)
    plume1, plume2, crest = new("plume1", ["plume1"]), new("plume2", ["plume2"]), new("crest", ["crest"])
    plume1.reach([(86, 42), (92, 26), (104, 22), (108, 34), (98, 46)]).fill([(82, 46), (90, 24), (106, 20), (112, 36), (98, 50)], DARK)
    plume2.reach([(104, 28), (106, 18), (124, 14), (126, 28), (114, 36)]).fill([(100, 30), (104, 16), (128, 12), (130, 30), (114, 40)], DARK)
    crest.reach([(124, 24), (140, 18), (156, 30), (146, 46), (138, 48), (124, 40)]).fill([(120, 24), (140, 16), (160, 30), (146, 50), (120, 42)], DARK)
    arm, under, tuft = new("arm", ["arm"]), new("under", ["under"]), new("tuft", ["tuft"])
    under.reach([(132, 150), (130, 134), (140, 130), (148, 146), (148, 168), (142, 178)]).fill([(126, 164), (126, 128), (142, 126), (152, 146), (150, 180), (140, 182)], DARK)
    tuft.fill([(138, 117), (150, 108), (184, 112), (182, 121.6), (168, 124), (154, 126), (142, 122)], DARK)
    ends = {b[0]: b[3] for b in BONES}
    covers, longs, fars = {}, {}, {}
    for name, _, whole in COVERTS:
        covers[name] = new(name, [name]).reach(smooth_shape(whole)).fill(smooth_shape([(x, y) for x, y in whole]), DARK)
    for name, _ in LONG:
        shape = smooth_shape(ROOTS[name])
        longs[name] = new(name, [name]).reach(shape).fill(shape, DARK)
        longs[name].stroke(SHINE[name], 4.6, STEEL)
        if name in HEMS:
            hem = [(x - 1.0, y + 1.6) for x, y in HEMS[name]]
            longs[name].reach([(x + 0.8, y - 1.6) for x, y in HEMS[name]] + [(x - 1.6, y + 3.4) for x, y in HEMS[name][::-1]]).stroke(hem, 4.6, INK)
    roots = {b[0]: b[2] for b in BONES}
    for name, wide in FAR_SHAPE.items():
        fars[name] = feather(new(name, [name]), roots[name], ends[name], wide, FAR_DARK, FAR_STEEL, FAR_LIGHT, FAR_GLOW)
    skirt = new("skirt", ["body"]).reach([(110, 160), (122, 160), (134, 190), (134, 206), (120, 190)]).fill([(104, 160), (124, 156), (142, 190), (140, 212), (116, 196)], FAR_DARK)
    order = [(head, HEAD), (jaw, JAW), (plume1, PLUME1), (plume2, PLUME2), (crest, CREST), (arm, ARM)]
    order += [(covers[name], points) for name, points, _ in COVERTS] + [(tuft, TUFT), (under, UNDER_WING)]
    order += [(longs[name], points) for name, points in LONG]
    order += [(near, FOOT_NEAR), (far, FOOT_FAR), (tail, TAIL), (skirt, SKIRT[0]), (skirt, SKIRT[1]), (trunk, None)]
    rig_cut.share(src, order, INK_MAX, 4.6, even=0.8)
    near_to = lambda c, tone: np.abs(c - np.array(tone) / 255.0).max(-1) < 0.05
    lend(under, trunk, lambda c: near_to(c, BLUE) | near_to(c, SKY))
    # Le briciole scure rimaste sul fianco, lungo le piume: sono delle piume.
    lend(trunk, covers["q7"], lambda c: c[..., 2] < 0.7, [(141, 176), (150, 176), (177, 208), (166, 208), (152, 197), (142, 186)])
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(106.8, 45.4, 7.2, 7.0), (24, 92, 134))
    lid.stroke([(100.4, 47.6), (107, 47.8), (113.4, 47.0)], 2.0, (2, 22, 40))
    parts = [fars[f"f{k}"] for k in (1, 2, 3, 4, 5, 6)] + [fars[k] for k in ("g1", "g2", "g3")] + [skirt, tail, far, trunk, near]
    parts += [longs[f"p{k}"] for k in (1, 2, 3, 4, 5, 6)] + [under, tuft] + [covers[k] for k in ("q7", "q6", "q5", "q4")] + [arm, crest, plume2, plume1, jaw, head, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        # Il collo finisce nel petto un po' alla volta; la spalla, dietro, e' gia' corpo.
        body = np.maximum(step(116, 150, y + np.maximum(x - 126, 0) * 0.6), step(134, 142, x) * step(96, 106, y))
        # Il mento va tutto con la testa: il becco ci sta attaccato.
        top = np.maximum(step(66, 54, y), step(114, 100, x) * step(86, 71, y))
        w.chain(["n1", "n2", "n3", "n4"], 6.0, (1 - top) * (1 - body))
        swell = 0.6 * np.clip(1 - np.hypot(x - 107, (y - 134) * 0.8) / 26, 0, 1)
        w.put("head", top).put("body", body * (1 - swell)).put("bib", body * swell)
    elif part.name.startswith("leg"):
        ankle = 237 if part.name == "leg_near" else 233
        solid = step(ankle - 4, ankle + 3, y)
        legs = part.bones[-3:]
        # In cima la coscia vicina resta col corpo, se no la sua macchia di colore si vedrebbe scivolare.
        w.chain(legs[:2], 5.0, 1.0 - solid).add(legs[2], solid)


def clips():
    r = Wader(BONES, (20, 64), hip=(156, 200), shoulder=(138, 236), middle=(150, 184))
    r.tips = TIPS
    made = ground(r, *rig_martin_blade.clips(r), EDGE, 254.0)
    # Si rialza proprio dalla posa in cui e' caduto: nei primi istanti il collo non deve cercarla di nuovo.
    for name, values in made["si_rialza"]["tracks"].items():
        if name.split(".")[0] in ("body", "n1", "n2", "n3", "n4", "head"):
            values = np.array(values, float) * np.ones(len(made["si_rialza"]["tracks"]["head.giro"]))
            values[:5] = values[5]
            made["si_rialza"]["tracks"][name] = values
    return made
