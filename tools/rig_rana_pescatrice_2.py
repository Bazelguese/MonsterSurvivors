"""Ricetta della rana pescatrice, stadio 2: il pesce affusolato con due esche, una che gli scende dal capo davanti al muso e una che gli
sale da sotto la gola. Le esche sono due file di ossa; i fulmini del disegno le seguono e si spengono (canale via); la bocca si apre
davvero (la mascella e' un pezzo suo, il buio dietro si allunga). L'arco fra le due punte e la scarica sono disegnati nuovi.
Si sforna con python3 tools/rig_bake.py rana_pescatrice_2."""

import numpy as np

import rig_angler as lure
import rig_angler_swindler
import rig_moves
from rig_core import Part, near_to, poly_mask, smooth_shape, step, wipe
from rig_dots import sweep
from rig_float import Float

NAME = "rana_pescatrice_2"
PICTURE = "rana_pescatrice_2"
BLOCK = 1.0
INK = (5, 6, 25)
INK_MAX = 0.13
FLOATS = True
GOLD, SHADE, CREAM, ROSE = (225, 168, 44), (165, 105, 25), (220, 209, 174), (171, 136, 129)
PLUM, VIOLET, DUSK, SHEEN = (31, 28, 56), (70, 48, 92), (77, 57, 96), (99, 81, 124)
ROLES = rig_moves.ROLES
LEGS = []

# Dove si piegano le due esche, dalla radice alla punta.
HIGH = [(59, 152), (72, 134), (85, 113), (88, 94), (79, 78), (61, 70), (43, 75), (28, 89), (18, 108), (16, 149)]
LOW = [(100, 186), (110, 203), (115, 219), (111, 234), (98, 243), (83, 243), (68, 236), (38, 213)]
UPS = [f"high{k}" for k in range(1, 10)]
DOWNS = [f"under{k}" for k in range(1, 8)]
# I fulmini del disegno: quale esca seguono, quali tratti, e il tratto da cui partono tutte le loro ossa (vedi ride in rig_angler).
ARCS = {"spark_a": (UPS, [6, 7, 8], 7), "spark_b": (UPS, [0, 1, 2, 3, 4], 2), "spark_c": (DOWNS, [3, 4, 5, 6], 5)}
WIRES = {arc: [f"w{arc[-1]}{k}" for k in which] for arc, (_, which, _) in ARCS.items()}
JOINTS = {**{n: (HIGH[k], HIGH[k + 1]) for k, n in enumerate(UPS)}, **{n: (LOW[k], LOW[k + 1]) for k, n in enumerate(DOWNS)}}
BONES = [
    ("body", None, (116, 162), (116, 120)),
    ("head", "body", (96, 164), (40, 178)), ("jaw", "head", (88, 184), (48, 203)),
    ("tail1", "body", (138, 160), (168, 161)), ("tail2", "tail1", (168, 161), (194, 156)), ("tail3", "tail2", (194, 156), (214, 150)),
    ("up", "tail3", (212, 146), (236, 104)), ("low", "tail3", (212, 156), (246, 174)),
    ("dorsal", "body", (146, 140), (168, 113)), ("finfar", "body", (92, 196), (99, 213)), ("finback", "tail1", (146, 171), (180, 195)),
    ("fin", "body", (101, 178), (136, 206)), ("fin2", "fin", (136, 206), (172, 236)),
    ("lid_far", "head", (37, 168), (37, 186)), ("pupil", "head", (69, 174), (69, 160)), ("lid_near", "head", (70, 158), (70, 188)),
    *[(name, "head" if k == 0 else UPS[k - 1], *JOINTS[name]) for k, name in enumerate(UPS)],
    *[(name, "body" if k == 0 else DOWNS[k - 1], *JOINTS[name]) for k, name in enumerate(DOWNS)],
    *[(wire, names[base], *JOINTS[names[base]]) for arc, (names, _, base) in ARCS.items() for wire in WIRES[arc]],
    ("show_arc_a", "body", (16, 20), (38, 90)), ("show_arc_b", "body", (38, 90), (16, 20)),
    ("glint_a", "body", (60, 45), (60, 9)), ("glint_b", "body", (60, 45), (60, 9)), ("bolt", "head", (15, 13), (15, 99)), ("sky", "body", (8, 42), (170, 42)),
    ("show_fangs", "jaw", (60, 197), (60, 180)),
    *[(f"show_off_{n}", n, *JOINTS[n]) for n in (UPS[-2], UPS[-1], DOWNS[-2], DOWNS[-1])],
]
LOOSE = [(UPS[8], 0.12, 150.0, 11.0), (DOWNS[6], 0.12, 150.0, 11.0),
         ("up", 0.2, 130.0, 10.0), ("low", 0.2, 130.0, 10.0), ("fin2", 0.22, 120.0, 9.0), ("finfar", 0.2, 130.0, 9.0), ("finback", 0.2, 130.0, 9.0), ("dorsal", 0.1, 160.0, 10.0)]

BODY = smooth_shape([(32, 162), (38, 158), (47, 149), (56, 145), (66, 142.6), (78, 138.4), (90, 134.6), (105, 133.4), (122, 135), (136, 139.4), (150, 144), (164, 147.4), (182, 149), (200, 148.6), (210, 146.6), (217, 146), (213, 154), (203, 162), (190, 168.6), (174, 175), (158, 179), (146, 181), (130, 184), (112, 189), (98, 193), (80, 199), (62, 204), (50, 203), (42, 197), (36, 189), (32, 178)])
HIGH_SHAPE = smooth_shape([(58, 153), (59, 146), (64, 137), (70, 127), (76, 117), (80, 107), (80, 95), (75, 85), (66, 79), (56, 79), (47, 84), (38, 91), (29, 98), (23, 107), (24, 118), (25, 130), (24, 142), (16, 150), (8, 142), (7, 130), (10, 118), (12, 105), (17, 92), (25, 80), (37, 69), (50, 63.6), (64, 62.6), (78, 67), (88, 76), (93, 90), (93.6, 104), (90, 116), (84, 127), (75, 139), (66, 149)])
LOW_SHAPE = smooth_shape([(94, 190), (100, 199), (105, 208), (108, 217), (107, 226), (103, 232), (96, 236), (86, 236), (76, 231), (66, 223), (56, 217), (44, 212), (37, 213.6), (41, 223), (50, 231), (62, 235), (72, 241), (84, 247), (98, 249), (110, 244), (118, 234), (121, 222), (119, 210), (112, 198), (106, 188)])
# Dove stanno nel disegno: li' sotto non resta niente a nessun altro pezzo.
HIGH_ZONE = [(-5, 50), (101, 50), (101, 130.6), (92, 132.4), (84, 137), (80, 140.6), (70, 147.4), (62, 153), (57.5, 159), (54.4, 159), (54.6, 151), (57, 146), (58, 130), (50, 130), (40, 160), (-5, 160)]
LOW_ZONE = [(93, 195), (100, 191), (104, 190), (108, 197), (114, 205), (119, 208.6), (127.4, 217), (127, 262), (25, 262), (25, 207.8), (49, 208.2), (53, 209.6), (57, 211.6), (62, 214), (80, 226), (104, 226), (104.5, 216), (101, 208), (97, 199)]
FIN = [(93.6, 171), (106, 171), (109, 177), (120, 181.4), (131, 185.2), (142, 188), (150, 190), (160, 202), (170, 218), (180, 232), (180, 243), (166, 243), (148, 236), (128, 216.6), (118, 208), (108, 199), (101, 190), (97.4, 184)]
FIN_BACK = [(140, 165.4), (150, 165.4), (154, 170.2), (160, 173.8), (168, 177), (178, 178), (184, 190), (186, 200), (172, 200), (160, 196), (150, 188), (146.6, 182), (142.6, 175)]
FIN_FAR = [(72, 205), (75, 201.4), (84, 197.6), (93, 195), (97, 199), (101, 208), (104.5, 216), (104, 221), (92, 219), (78, 213)]
DORSAL = [(134, 138), (134, 130), (142, 118), (170, 104), (176, 104), (170, 124), (166, 141), (160, 144.6), (150, 142.6), (140, 140)]
FLUKE = [(198, 146.4), (198, 120), (225, 92), (248, 92), (240, 140), (262, 170), (262, 184), (224, 184), (204, 167), (208, 160.6), (214, 154.4), (217.6, 149), (217, 145.6), (209, 146.4)]
MAW = [(38, 189.6), (46, 191), (60, 189), (70, 185.6), (78, 180.6), (80.4, 180.4), (78, 186), (70, 192.6), (58, 199), (46, 198.4), (41, 197), (38.6, 193)]
JAW = [(38, 197.6), (43, 197), (46, 198.4), (58, 199), (70, 192.6), (78, 186), (80.4, 180.4), (87, 175.8), (97, 175.6), (97.4, 184), (97.6, 191.6), (93, 195), (84, 197.8), (75, 201.4), (72, 206), (64, 209.4), (50, 208.8), (44, 207.4), (37, 202)]
FANG = [(60, 187.6), (66, 186.6), (71.4, 184.4), (70, 190), (66.4, 194.6), (62.6, 193)]
# I fulmini del disegno: dentro queste forme, quello che e' oro o bianco.
SPARKS = {
    "spark_a": [(21.8, 103), (21.8, 99), (25, 92), (28, 86.6), (32, 86.6), (35, 90), (35, 86), (42, 81), (49, 79.4), (49, 84), (45, 92), (45, 102), (40, 105), (36, 108), (38, 114), (31, 117.4), (31.4, 126), (26, 129.6), (24, 133), (21.8, 133), (21.8, 126), (24, 118), (23, 108), (28, 104), (27, 101)],
    "spark_b": [(65, 77), (68, 77), (71, 80), (74, 90), (80.6, 100), (76, 105), (72, 104.6), (71.6, 110), (80, 112), (80, 118), (72, 122), (72, 132), (69, 139.4), (64, 139), (65, 132), (61, 131), (60, 142), (56, 151), (53.4, 151), (53, 140), (51, 132), (58, 122), (62, 122), (62, 116), (58, 112), (58, 104), (68, 98), (62, 94), (62, 86), (65, 84)],
    "spark_c": [(57, 216), (66, 216), (67.4, 218.6), (76, 218.6), (76, 229), (81, 229), (82, 227), (88, 227), (95, 232), (101, 238), (100.4, 243.4), (94, 243.4), (88, 238.6), (82, 236), (84, 242), (87, 243), (86, 246), (82, 244), (77, 242.6), (75.4, 238), (73, 233), (71, 229), (68, 226), (62, 224.6), (59, 221)],
}

# Il nero fra un fulmine e la sua esca.
BETWEEN = {
    "spark_a": [(21.6, 101), (30, 86), (50, 79), (52, 90), (34, 130), (26, 134), (21.6, 127)],
    "spark_b": [(63.6, 76), (79, 78), (84, 92), (85, 108), (82, 121), (74, 133), (66, 145), (52, 152), (50, 130), (56, 100)],
    "spark_c": [(58, 214), (72, 214), (92, 224), (103, 230), (102, 238), (92, 240), (82, 238), (76, 236), (70, 230), (62, 226)],
}


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    everywhere = [(-5, -5), (261, -5), (261, 261), (-5, 261)]
    # Lo sfondo rimasto chiuso fra i fulmini e fra le pinne.
    wipe(src, [(25.6, 103), (28.7, 103), (28.7, 109), (25.6, 109)], [(21.4, 112.6), (24.2, 112.6), (24.2, 118), (21.4, 118)], [(72, 104.4), (78, 104.4), (78, 110.2), (72, 110.2)], [(138, 186), (141, 186), (141, 190), (138, 190)])
    # La spina nera nell'angolo fra l'esca e il dorso: quando l'esca si muove resterebbe appesa a uno dei due.
    crook = (poly_mask([(84, 112), (100, 112), (100, 134), (84, 134)]) > 0.5) & ~near_to(poly_mask(HIGH_SHAPE) > 0.5, 4.2) & ~near_to(poly_mask(BODY) > 0.5, 3.8)
    src[..., 3] *= ~crook
    rgb = src[..., :3]
    warm = (rgb.max(-1) > 0.42) & ((rgb[..., 0] > rgb[..., 2] + 0.14) | (rgb.min(-1) > 0.6))

    # Ogni fulmine si prende anche l'orlo sporco d'oro e il nero che gli sta fra gli zigzag: il bordo dell'esca li' sotto e' dipinto intero.
    tips = (poly_mask([(5, 98), (21.4, 98), (21.4, 150), (5, 150)]) + poly_mask([(36, 212), (56, 215), (61, 224), (70, 234), (75, 240), (72, 243), (36, 230)])) > 0.5
    whole = {}
    for name, zone in SPARKS.items():
        mine = (poly_mask(zone) > 0.5) & warm
        wider = sum(poly_mask([(px + dx, py + dy) for px, py in zone]) for dx, dy in ((-1.5, 0), (1.5, 0), (0, -1.5), (0, 1.5))) > 0.5
        mine |= near_to(mine, 2.0) & wider & (rgb[..., 0] > rgb[..., 2] + 0.03) & ~tips
        whole[name] = mine | ((poly_mask(BETWEEN[name]) > 0.5) & (rgb.max(-1) < 0.15) & (src[..., 3] > 0.5))
    bright = sum(whole.values()) > 0
    sparks = [new(name, WIRES[name]).reach(keeps=True, outlined=False, grow=0.0, exact=True).take_mask(src, whole[name]) for name in ARCS]

    dorsal = new("dorsal", ["dorsal"]).reach(smooth_shape([(136, 136), (150, 124), (162, 124), (164, 140), (158, 150), (144, 147)]), shade=1.0).take(src, DORSAL)
    fluke = new("fluke", ["tail2", "tail3", "up", "low"]).reach(smooth_shape([(204, 140), (216, 134), (226, 146), (224, 160), (210, 164), (198, 157), (197, 147)]), shade=1.0).take(src, FLUKE)
    finfar = new("finfar", ["finfar"]).reach(smooth_shape([(78, 194), (94, 186), (103, 200), (103, 214), (90, 211), (78, 204)]), shade=1.0).take(src, FIN_FAR)
    finback = new("finback", ["finback"]).reach(shade=1.0).take(src, FIN_BACK)
    fin = new("fin", ["fin", "fin2"]).reach(shade=1.0).take(src, FIN)
    high, low = new("high", ["head"] + UPS), new("under", ["body"] + DOWNS)
    # Le esche: dipinte intere, da un capo all'altro (vedi limb); del disegno resta l'oro delle punte.
    lure.limb(high, HIGH_SHAPE, PLUM, [
        (DUSK, [(17, 98), (18.6, 91), (23.4, 83.4), (30, 75), (40, 67.6), (53.4, 63.8), (67, 63.4), (60, 66.8), (53, 69.4), (48, 73.4), (45, 79.6), (39, 86), (32.6, 91), (26.4, 96), (22, 99)]),
        (SHEEN, [(21, 88.4), (28.4, 79), (42.6, 71.4), (33.4, 79.4), (25, 87.6)]),
        (DUSK, [(57, 152.6), (58.8, 147), (64.6, 138), (72, 127), (80, 118.4), (87.4, 112), (86.4, 120), (80, 130), (72, 140), (63.4, 148.4)]),
        (SHEEN, [(63, 145), (66.8, 138.4), (74, 128), (77, 127), (72, 136.4)]),
        (SHADE, [(12, 98), (22.6, 97.6), (23.6, 107), (24.4, 118), (24.8, 130), (22.8, 141.6), (16.4, 149.6), (12, 120)])])
    lure.limb(low, LOW_SHAPE, PLUM, [
        (DUSK, [(73, 241), (82, 243.6), (92, 243.4), (100, 241.4), (108, 237), (114.4, 232.6), (109, 243), (100.4, 248), (92, 249.4), (82, 247.2)]),
        (SHEEN, [(79.4, 244.4), (92, 245.4), (97, 246), (92, 247.6), (83, 246.4)]),
        (SHADE, [(38, 213.6), (46, 212.6), (56, 217), (66, 223.4), (75, 231), (77, 238.6), (73, 241.6), (62, 235), (50, 231), (41, 223)])])
    golden = (rgb.max(-1) > 0.55) & ((rgb[..., 0] > rgb[..., 2] + 0.12) | (rgb.min(-1) > 0.6))
    old_high = (poly_mask(HIGH_ZONE) > 0.5) & (near_to(poly_mask(HIGH_SHAPE) > 0.5, 4.5) | (poly_mask([(76, 100), (101, 100), (101, 124), (90, 128), (84, 137), (76, 141)]) > 0.5)) & (poly_mask([(24, 151.6), (38, 145), (52, 141), (52, 165), (24, 165)]) <= 0.5)
    old_low = (poly_mask(LOW_ZONE) > 0.5) & (poly_mask(FIN) <= 0.5)
    lure.repaint(high, src, old_high, golden & (poly_mask([(4, 97), (19.4, 97), (19.4, 121), (20.6, 127.6), (26, 131), (26, 152), (4, 152)]) > 0.5), bright)
    lure.repaint(low, src, old_low, golden & (poly_mask([(30, 205), (55, 212), (58, 222), (71, 236), (76, 243), (60, 243), (30, 232)]) > 0.5), bright)

    # La bocca: il buio e' attaccato sopra al muso e sotto alla mascella, e si apre; la zanna sta col muso, quelle di sotto con la mascella.
    maw = new("maw", ["head", "jaw"]).reach(keeps=True, outlined=False, grow=0.0, exact=True)
    maw.fill([(36, 184), (46, 187), (60, 185), (74, 179), (86, 172), (88, 182), (80, 190), (70, 197), (58, 203), (46, 202), (38, 197)], (15, 13, 37)).take_mask(src, (poly_mask(MAW) > 0.5) & (rgb.max(-1) < 0.24))
    fang = new("fang", ["head"]).reach(keeps=True, outlined=False, grow=0.0).take_mask(src, (poly_mask(FANG) > 0.5) & (rgb.max(-1) > 0.3))
    jaw = new("jaw", ["jaw", "head", "body"]).reach(keeps=True, line=3.0, shade=1.0, ink_reach=0.6).take(src, JAW)
    fangs = new("show_fangs", ["show_fangs"]).reach(keeps=True, outlined=False)
    for x, y, tall, half in ((50, 200.6, 10, 3.0), (58, 200.8, 13, 3.6), (72, 193.4, 9, 3.0)):
        fangs.fill([(x - half, y), (x - 1.4, y - tall), (x + half, y - 0.6)], (232, 224, 200))

    pupil = new("pupil", ["pupil"]).reach(keeps=True, outlined=False, grow=0.0).take_mask(src, (poly_mask([(62, 169), (77, 169), (77, 182), (62, 182)]) > 0.5) & (rgb[..., 2] > rgb[..., 0] + 0.1))
    lid_near = new("lid_near", ["lid_near"]).reach(outlined=False).fill([(54, 187), (56.6, 173), (66, 165), (78, 159.6), (85, 159), (82, 172), (76, 181), (66, 186.4)], GOLD).fill([(55, 187), (57, 181), (70, 177.4), (80, 173), (76, 181), (66, 186.4)], SHADE).stroke([(56, 183), (68, 178.4), (81, 171.6)], 3.2)
    lid_far = new("lid_far", ["lid_far"]).reach(outlined=False).fill([(33, 169.6), (39, 170), (43.4, 172.6), (43.6, 185.6), (38.6, 183.6), (34.6, 179.6), (33, 175)], GOLD).stroke([(35, 179), (42, 182)], 2.8)

    body = new("body", ["body", "head", "tail1", "tail2", "tail3"]).reach(BODY, line=3.4, shade=1.0, ink_reach=0.6, grow=0.0).fill([(64, 171), (72, 167.6), (77, 168), (76, 174), (70, 180), (63, 180)], INK)
    body.fill([(54, 150), (60, 147), (72, 143), (84, 140), (100, 138), (100, 146), (76, 152), (58, 158)], GOLD)
    body.fill([(90, 168), (112, 168), (112, 179), (90, 179)], SHADE).fill([(84, 180), (96, 176), (112, 177.4), (130, 173), (146, 166), (166, 167), (178, 171), (164, 176), (146, 178.6), (128, 181.6), (110, 186), (96, 190), (82, 194)], CREAM).fill([(104, 184.4), (128, 178.4), (148, 175.4), (150, 180), (128, 183), (106, 189)], ROSE)
    others = [dorsal, fluke, finfar, finback, fin, high, low, maw, fang, jaw, pupil, *sparks]
    body.take_rest(src, everywhere, others)

    # Le luci nuove.
    arc = new("show_arc", ["show_arc_a", "show_arc_b"])
    lure.spark(arc, [[(16, 20), (27, 30), (12, 42), (31, 54), (17, 66), (36, 77), (38, 90)], [(31, 54), (43, 50)], [(17, 66), (6, 72)]], 4.6)
    bolt = new("show_bolt", ["bolt"])
    lure.bolt_shape(bolt, [(15, 7), (32, 25), (12, 38), (36, 57), (16, 69), (24, 104)], 15.0, [([(36, 57), (47, 65), (45, 87)], 7.0)])
    sky = new("show_sky", ["sky"])      # quella di chiama, grande il doppio
    lure.bolt_shape(sky, [(4, 42), (36, 22), (54, 60), (92, 28), (106, 62), (142, 32), (176, 46)], 22.0, [([(92, 30), (108, 10), (136, 7)], 9.0), ([(106, 60), (122, 76), (146, 74)], 8.0)])
    glints = []
    for name, at in (("glint_a", (60, 45)), ("glint_b", (60, 45))):
        shine = new(f"show_{name}", [name])
        for long, short, color in ((38, 11, (240, 164, 26)), (33, 9, (255, 224, 92)), (26, 7.4, (255, 252, 226))):
            shine.fill(lure.star(at, long, short, 4, 20), color)
        glints.append(shine)
    off_high, off_low = new("show_off_a", [f"show_off_{n}" for n in UPS[-2:]]), new("show_off_b", [f"show_off_{n}" for n in DOWNS[-2:]])
    dark = src.copy()
    dark[..., 3] *= ~bright
    off_high.under = lure.tinted(dark, [(0, 97), (24, 97), (30, 128), (30, 158), (0, 158)], lure.switched_off)
    off_low.under = lure.tinted(dark, [(30, 206), (56, 209), (64, 217), (76, 238), (75, 246), (56, 240), (36, 230)], lure.switched_off)
    parts = [dorsal, fluke, finfar, low, off_low, sparks[2], glints[1], body, maw, fangs, fang, jaw, finback, pupil, lid_near, lid_far, fin, glints[0], bolt, sky, arc, high, off_high, sparks[0], sparks[1]]
    sweep(src, [p for p in parts if not p.name.startswith("spark")])
    return parts


def weigh(part, w):
    line = {"high": (UPS, HIGH), "under": (DOWNS, LOW)}
    if part.name in line:
        lure.strand_weights(w, *line[part.name])
    elif part.name in ("show_off_a", "show_off_b"):
        joints = HIGH if part.name[-1] == "a" else LOW
        lure.strand_weights(w, [part.bones[0]] * (len(joints) - 2) + [part.bones[1]], joints)
    elif part.name in ARCS:
        names, which, _ = ARCS[part.name]
        lure.strand_weights(w, [WIRES[part.name][min(max(k, which[0]), which[-1]) - which[0]] for k in range(len(names))], HIGH if names is UPS else LOW)
    elif part.name == "show_arc":
        share = np.clip((w.y - 20) / 70, 0, 1)
        w.put("show_arc_a", 1 - share).put("show_arc_b", share)
    elif part.name == "maw":
        top, floor = np.interp(w.x, [38, 46, 60, 70, 80], [190, 191, 189, 185.6, 180.4]), np.interp(w.x, [38, 46, 58, 70, 80], [196, 198.4, 199, 192.6, 181])
        share = np.clip((w.y - top) / np.maximum(floor - top, 1.0), 0, 1)
        w.put("jaw", share).put("head", 1 - share)
    elif part.name == "jaw":
        neck, back = step(80, 96, w.x), step(90, 106, w.x)
        w.put("jaw", 1 - neck).put("head", neck * (1 - back)).put("body", neck * back)
    elif part.name == "body":
        tail1, tail2, tail3 = step(128, 158, w.x), step(158, 184, w.x), step(184, 206, w.x)
        head = step(112, 80, w.x)
        w.put("tail3", tail3).put("tail2", tail2 * (1 - tail3)).put("tail1", tail1 * (1 - tail2)).put("head", head).put("body", np.maximum((1 - head) * (1 - tail1), 0))
    elif part.name == "fluke":
        root = step(214, 200, w.x)
        up, low = step(144, 122, w.y) * (1 - root), step(158, 174, w.y) * (1 - root)
        w.put("tail2", root).put("up", up).put("low", low).put("tail3", np.maximum(1 - root - up - low, 0))
    else:
        w.chain(part.bones, 4.0)


def clips():
    strands = (lure.Lure(UPS, HIGH), lure.Lure(DOWNS, LOW))
    return rig_angler_swindler.clips(Float(BONES, hip=(190, 156), shoulder=(40, 178), middle=(110, 162), whip=[0.3, 0.45, 0.5], late=0.045), strands, BONES, PICTURE, [(WIRES[arc], [names[k] for k in which]) for arc, (names, which, _) in ARCS.items()])
