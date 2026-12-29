"""Ricetta della rana pescatrice, stadio 3: la trappola vivente. Vista di tre quarti dall'alto: la testa larga in basso, il corpo che sale
curvo e la coda in alto. Le quattro appendici sono quattro file di ossa (le dita della mano che si chiude), i fulmini del disegno le seguono e
si spengono, la bocca si apre davvero (la mascella e' un pezzo suo, il buio dietro si allunga). Gli archi che uniscono le punte e la scarica
sono disegnati nuovi. Si sforna con python3 tools/rig_bake.py rana_pescatrice_3."""

import numpy as np

import rig_angler as lure
import rig_angler_trap
import rig_moves
from rig_core import Part, near_to, poly_mask, smooth_shape
from rig_dots import sweep
from rig_float import Float

NAME = "rana_pescatrice_3"
PICTURE = "rana_pescatrice_3"
BLOCK = 1.0
INK = (2, 2, 14)
INK_MAX = 0.13
FLOATS = True
GOLD, SHADE, CREAM, MILK = (237, 185, 69), (169, 105, 43), (210, 196, 163), (245, 239, 228)
PLUM, MASK, DUSK = (52, 39, 62), (78, 63, 97), (37, 26, 57)
ROLES = rig_moves.ROLES
LEGS = []

# Dove si piegano le quattro appendici, dalla radice alla punta: due davanti (sopra e sotto), due dietro (sopra e sotto).
ARM_A = [(50, 153), (44, 134), (45, 115), (50, 98), (62, 83), (85, 69)]
ARM_B = [(48, 165), (32, 171), (22, 186), (20, 203), (30, 220), (56, 219)]
ARM_C = [(114, 168), (136, 157), (150, 141), (154, 122), (152, 103), (143, 81)]
ARM_D = [(116, 182), (128, 194), (131, 211), (126, 228), (111, 240), (92, 239), (74, 225)]
ARMS = {"a": ARM_A, "b": ARM_B, "c": ARM_C, "d": ARM_D}
NAMES = {k: [f"arm_{k}{n}" for n in range(1, len(joints))] for k, joints in ARMS.items()}
TIPS = {k: joints[-1] for k, joints in ARMS.items()}
SPINE = [(62, 198), (106, 146), (138, 125), (167, 116), (187, 98), (191, 74), (180, 46)]
BACK = ["head", "body", "tail1", "tail2", "tail3", "tail4"]
# I fulmini del disegno: quale appendice seguono, quali tratti, e il tratto da cui partono tutte le loro ossa (vedi ride in rig_angler).
ARCS = {"spark_a": ("a", [1, 2, 3], 2), "spark_b": ("b", [1, 2, 3, 4], 2), "spark_c": ("c", [1, 2, 3], 2), "spark_d": ("d", [2, 3, 4], 3)}
WIRES = {arc: [f"w{arc[-1]}{k}" for k in which] for arc, (_, which, _) in ARCS.items()}
JOINTS = {name: (ARMS[k][n], ARMS[k][n + 1]) for k in ARMS for n, name in enumerate(NAMES[k])}
LINKS = ("ac", "ab", "bd", "cd")      # gli archi nuovi, da una punta all'altra
SHINE = (60, 40)     # e dove i luccichii
CABLE = [(18, 20), (18, 92)]      # dove sono disegnati (poi ogni capo va sulla sua punta: vedi tie in rig_angler)
BONES = [
    ("body", None, (128, 134), (128, 90)),
    ("head", "body", (108, 146), (66, 194)), ("jaw", "head", (114, 189), (56, 206)),
    ("tail1", "body", (138, 125), (167, 116)), ("tail2", "tail1", (167, 116), (187, 98)), ("tail3", "tail2", (187, 98), (191, 74)), ("tail4", "tail3", (191, 74), (181, 47)),
    ("fluke", "tail4", (180, 47), (150, 30)),
    ("fin", "body", (145, 174), (200, 172)), ("fin2", "fin", (200, 172), (250, 146)),
    ("ridge1", "head", (75, 130), (90, 96)), ("ridge2", "body", (120, 118), (136, 82)),
    ("spine1", "head", (44, 160), (10, 164)), ("spine2", "head", (126, 180), (168, 202)),
    ("lid_near", "head", (94, 179), (94, 196)), ("lid_far", "head", (50, 177), (50, 188)),
    *[(name, "head" if n == 0 else NAMES[k][n - 1], *JOINTS[name]) for k in ARMS for n, name in enumerate(NAMES[k])],
    *[(wire, NAMES[k][base], *JOINTS[NAMES[k][base]]) for arc, (k, _, base) in ARCS.items() for wire in WIRES[arc]],
    *[(f"show_arc_{link}{n}", "body", CABLE[n], CABLE[1 - n]) for link in LINKS for n in (0, 1)],
    *[(f"glint_{k}", "body", SHINE, (SHINE[0], SHINE[1] - 6)) for k in ARMS],
    ("bolt", "body", (128, 100), (128, 10)),
    ("show_fangs_up", "head", (84, 200), (84, 212)), ("show_fangs_low", "jaw", (84, 202), (84, 188)),
    *[(f"show_off_{n}", n, *JOINTS[n]) for k in ARMS for n in NAMES[k][-2:]],
]
LOOSE = [(NAMES[k][-1], 0.12, 150.0, 11.0) for k in ARMS] + [("fluke", 0.16, 130.0, 10.0), ("fin2", 0.2, 120.0, 9.0), ("ridge1", 0.08, 160.0, 11.0), ("ridge2", 0.08, 160.0, 11.0), ("spine1", 0.1, 160.0, 11.0), ("spine2", 0.1, 160.0, 11.0)]

BODY = smooth_shape([(55, 186), (54.6, 172), (55.4, 158), (59, 147), (65, 138), (74, 129), (86, 122), (100, 117.4), (118, 113.4), (134, 109.4), (148, 107.6), (160, 104.4), (168, 99.6), (175, 92), (180, 82), (180, 72), (176, 60), (168, 48), (163, 41.4), (172, 43), (182, 50), (190, 59), (198, 71), (203.6, 86), (204.6, 102), (202, 118), (196, 134), (187, 148), (176, 158.4), (164, 162), (154, 167), (144, 178), (130, 187), (116, 192), (106, 193.4), (95, 199), (80, 201.4), (63, 200.4), (53.4, 196), (49, 191), (50, 187)])
SHAPES = {
    "a": smooth_shape([(44, 158), (41.4, 149), (38.4, 140), (37.2, 130), (37.8, 120), (39.6, 110), (43.4, 100), (48.6, 92.4), (55, 85.6), (62, 79.8), (69, 75.2), (76, 72), (84, 70), (79, 77), (72, 84.6), (66, 90.6), (60.4, 96.4), (55.8, 102.4), (52.4, 109.6), (51, 118), (51.4, 126), (53.6, 133.6), (57.6, 140), (60, 146), (58, 155), (51, 161)]),
    "b": smooth_shape([(54, 162), (44, 162), (33, 166.4), (25, 171.6), (18.6, 179.4), (15.4, 188), (14.4, 197.6), (15.4, 207), (18.4, 215), (22.4, 221), (28, 225.4), (35, 227.4), (44, 227), (50.6, 223.6), (55.8, 219.4), (48, 219), (41, 218.4), (35.4, 216.4), (31, 211.8), (28.4, 205), (28, 197), (30, 189.6), (34.6, 183), (40, 179), (47, 176), (55, 172)]),
    "c": smooth_shape([(108, 162), (122, 155.4), (131, 150), (138, 143.6), (143, 136), (146, 126), (147.6, 115), (148, 105), (146, 94), (143.4, 82), (150, 87), (155, 95), (158, 106), (159.4, 118), (159, 130), (156, 142), (150.4, 153), (143, 162), (134, 170.6), (122, 176), (110, 174)]),
    "d": smooth_shape([(110, 180), (117, 190), (121.4, 199), (122.6, 208), (121.4, 218), (116, 227), (107, 233.4), (95, 235.6), (85, 232), (76, 226), (80, 235), (88, 242), (97, 246), (108, 247), (119, 243.6), (128, 237), (135, 227), (139.4, 214), (140, 201), (137, 190), (130, 180), (120, 174)]),
}
# Dove stanno nel disegno: li' sotto non resta niente a nessun altro pezzo.
ZONES = {
    "a": [(90, 62), (60, 66), (34, 90), (32, 152), (46, 153), (58, 143), (64, 139), (62, 128), (70, 100), (92, 70)],
    "b": [(8, 169.6), (28, 165.4), (44, 165.6), (47, 172), (47.6, 180), (42, 184), (34, 200), (60, 212), (60, 232), (8, 232)],
    "c": [(138, 76), (146, 74), (166, 100), (166, 136), (156, 156), (143, 172), (137, 174), (128, 168), (125, 162), (122, 153), (136, 140), (143, 120)],
    "d": [(66, 216), (84, 224), (100, 232), (116, 222), (118, 206), (112, 190.6), (120, 188.6), (128, 189), (137, 191.6), (145, 194), (146, 214), (130, 246), (108, 254), (76, 252)],
}
# Le fasce di luce e d'ombra delle appendici, ricalcate dal disegno e fatte correre intere sotto i fulmini.
LILAC, LIGHT, ORANGE, YELLOW = (109, 91, 155), (127, 103, 182), (238, 140, 18), (255, 220, 70)
TONES = {
    "a": [(MASK, [(57, 84), (66, 83.4), (60.4, 90.6), (55, 98), (51.2, 106.4), (49.6, 116), (49.6, 127), (48.8, 136), (46, 142.4), (42.6, 141.6), (39.4, 135), (37.4, 126), (38.4, 115), (41, 105), (45.6, 96), (51, 89.6)]),
          (LILAC, [(53.4, 90), (54.4, 92.4), (51.6, 98), (48.8, 105), (47.4, 113), (47.2, 122), (46, 129.6), (43, 132.6), (39.8, 130), (38, 123), (38.8, 114), (41.4, 105), (45.8, 97), (50, 92)]),
          (LIGHT, [(52, 92.4), (52, 95), (48.4, 102), (46.4, 110), (46, 118.6), (44.6, 125.6), (42, 126.4), (40, 121), (40, 113.6), (42.4, 105.6), (46, 98.4), (49.4, 94)])],
    "b": [(MASK, [(33, 168.6), (36, 171.6), (33.8, 176.4), (28.4, 183), (24.8, 192), (24, 201), (26, 210), (30.4, 217.6), (27, 221.4), (21.6, 217.6), (17, 209), (15.2, 198), (16.6, 187), (20.4, 179), (26.6, 172)]),
          (LILAC, [(22, 178.4), (23.4, 180), (21, 189.4), (19.6, 197.4), (21, 204), (24.6, 211.4), (28.6, 217.6), (24.6, 219), (19.4, 212.4), (16, 204), (15.6, 195.6), (17, 187)]),
          (LIGHT, [(22, 180), (21, 187), (18.8, 194.6), (18.4, 199.4), (16.6, 198), (16.4, 193), (17.4, 187), (19.6, 181.8)]),
          (ORANGE, [(23.6, 220), (30, 219.6), (36, 217.4), (46, 218.8), (55.4, 219.4), (50, 223.8), (44, 226.8), (35, 227.2), (28, 225)]), (YELLOW, [(32, 219.6), (40, 219), (54, 219.6), (47, 224), (39, 225.4), (33, 223)]), ((255, 253, 236), [(36.6, 220.6), (43, 219.8), (50.4, 220), (45.4, 223.4), (39, 224)])],
    "c": [(PLUM, [(153.4, 103.6), (159.6, 105), (159.2, 118), (159, 130), (156, 142), (150.4, 153), (143, 162), (134, 170.6), (127, 173), (120, 168), (126, 165.6), (134, 161), (142.6, 154), (149.4, 144.4), (153, 134), (154.6, 123.6), (155, 112)]),
          (LILAC, [(151.4, 101.6), (154.4, 108.6), (154, 118.8), (151.6, 127), (145.8, 137.6), (141.6, 142.6), (141.4, 135.6), (145.6, 124), (147.8, 112.4), (148.6, 105)]),
          (LIGHT, [(151.2, 103), (153, 109), (152.6, 118.6), (150.2, 126.4), (144.6, 136.2), (142.6, 138), (143.4, 133), (146.8, 123.6), (148.8, 112), (149.6, 105.4)])],
    "d": [(PLUM, [(116, 186), (124, 180), (131, 182), (137, 190), (140, 201), (139.4, 214), (135, 227), (128, 237), (119, 243.6), (108, 247), (97, 246), (98, 245), (108, 244), (118, 240), (126, 231.4), (132, 221), (134, 212), (133.2, 202), (129.6, 194.4), (123, 190)]),
          (LILAC, [(125, 217), (127.4, 221), (124, 229), (118, 236), (110, 240.6), (102, 241.6), (97.4, 237), (105, 235), (113, 231.2), (119, 226)]),
          (LIGHT, [(122.4, 224), (121.6, 227.4), (117, 233), (110, 237.8), (103.4, 239.6), (99.4, 237.2), (106, 236), (113, 232.8), (118.4, 228)])],
}
# Cio' che resta del disegno: le punte illuminate (quella di b e' dipinta: ci passa sopra un fulmine).
GLOWS = {"a": [(56, 86), (57, 80), (67, 71), (84, 66), (90, 66), (88, 74), (75, 87), (67, 92), (64.6, 90), (65, 84)], "c": [(138, 76), (147, 74), (164, 96), (163, 110), (146, 110)], "d": [(66, 214), (98, 231), (105.6, 240), (100, 248), (76, 244)]}
ROOT = [(63, 137), (58, 146), (56.4, 160), (56.4, 180), (52, 177.4), (47.6, 180), (47, 172), (44, 165.6), (40, 165), (38, 155), (46, 153), (55, 145)]
CHEEK = [(77, 191), (77, 185), (81, 177), (88, 171), (96, 167), (104, 158.6), (112, 154), (122, 153), (125, 162), (130, 170), (138, 175), (138, 191.6), (128, 189), (120, 188.6), (112, 190.6), (106, 184), (96, 184.6), (86, 189), (80, 192)]
SPIKE_1 = [(8, 169.6), (8, 158), (30, 153), (46, 153), (40, 165), (28, 165.4)]
SPIKE_2 = [(138, 175), (137, 172), (143, 175), (152, 183), (172, 200), (172, 208), (150, 200), (138, 191.6)]
RIDGE_1 = [(60, 142), (61, 128), (70, 108), (92, 93), (93, 100), (88, 112), (89, 120), (76, 128), (68, 136)]
RIDGE_2 = [(103, 129), (104, 118), (111, 102), (124, 88), (140, 79), (139, 88), (135.4, 98), (136, 112), (124, 117), (112, 123)]
FLUKE = [(120, -2), (160, -2), (186, 16), (191, 40), (190, 56), (184, 51), (175, 44), (164, 39.4), (161, 40), (168, 52), (176, 64), (150, 72), (112, 50), (114, 40), (150, 44), (150, 22), (120, 12)]
FIN = [(145, 182), (141, 171), (150, 162.4), (176, 158), (206, 154), (256, 140), (256, 150), (230, 180), (206, 192), (182, 200), (160, 190), (150, 183)]
JAW = [(44, 190), (49.4, 188.6), (53, 192), (53.6, 197.4), (62, 201.6), (80, 203), (95, 200), (106, 194), (111, 189), (117, 193), (119, 206), (110, 214), (90, 219), (66, 219), (50, 210), (44, 200)]
TUSK, FANG = [(71.4, 193), (79.6, 193), (79.6, 200.4), (71, 200.4)], [(82, 200.6), (90, 200.6), (89.4, 205), (86, 209), (82, 208)]
SPARKS = {
    "spark_a": [[(18, 96), (40, 90), (60, 96), (61, 91), (70, 91), (70, 112), (58, 112), (54, 106), (47, 108), (42, 126), (33, 122), (27, 110), (18, 110)]],
    "spark_b": [[(1, 180), (19, 180), (19, 190), (34, 192), (32, 204), (24, 208.4), (17.4, 204), (18, 215.4), (1, 217)], [(13, 212), (22, 212), (24.6, 219), (31, 219), (35.4, 211), (44, 211), (43.4, 218.6), (37, 221.4), (31, 223), (26, 228), (13, 231)]],
    "spark_c": [[(130, 116), (146, 116), (146, 122), (138.6, 125), (139.4, 134), (150, 127.4), (156, 124.6), (161, 126), (161.6, 120), (158.6, 113), (160, 109), (175, 111), (175, 119), (168, 122), (167, 134), (158, 137), (152, 135), (145, 143.4), (133, 144), (134, 130), (130, 126)]],
    "spark_d": [[(100, 222), (106, 217), (114, 217), (120, 224), (126, 225), (136, 216), (136, 208), (150, 206), (158, 222), (152, 229), (143, 226), (128, 233), (119, 233), (110, 236.6), (100, 236)], [(109.6, 236.6), (117, 234), (127, 248), (124, 256), (112, 253)]],
}

# Le punte luminose delle appendici.
TIP_ZONES = {"a": [(56, 64), (92, 64), (92, 74), (66, 94), (54, 88)], "b": [(12, 212), (20, 212), (32, 214), (60, 212), (60, 232), (12, 232)], "c": [(136, 74), (148, 74), (164, 96), (164, 112), (144, 112)], "d": [(70, 218), (86, 228), (106, 232), (106, 252), (84, 248)]}


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    everywhere = [(-5, -5), (261, -5), (261, 261), (-5, 261)]
    rgb = src[..., :3]
    zone = lambda points: poly_mask(points) > 0.5
    # Il filo chiaro rimasto attorno al contorno (lo sfondo di prima): quando un dito si muove resterebbe un pulviscolo di puntini.
    smile = zone(JAW)
    for _ in range(3):
        src[..., 3] *= ~((src[..., 3] > 0.02) & ~smile & near_to(src[..., 3] <= 0.5, 0.4) & (rgb.max(-1) > 0.22) & (rgb.min(-1) < 0.97))
    solid, trunk = src[..., 3] > 0.5, near_to(poly_mask(BODY) > 0.5, 3.6)
    shape_of = {k: poly_mask(shape) > 0.5 for k, shape in SHAPES.items()}

    # I fulmini: il bianco, il suo orlo d'oro, e fuori dall'appendice anche il suo contorno nero.
    whole = {}
    for name, zones in SPARKS.items():
        here = sum(poly_mask(z) for z in zones) > 0.5
        core = here & (rgb.min(-1) > 0.52)
        gold_rim = here & near_to(core, 2.4 if name == "spark_c" else 3.0) & (rgb[..., 0] > rgb[..., 2] + 0.08)
        mine = core | gold_rim
        whole[name] = mine | (here & near_to(mine, 4.6) & ~near_to(shape_of[ARCS[name][0]], 2.8) & (rgb.max(-1) < 0.2) & solid)
        if name != "spark_c":
            whole[name] |= here & solid & ~near_to(shape_of[ARCS[name][0]], 2.8)
        # Via i granelli dello sfondo e quelli lontani dalla saetta.
        whole[name] &= near_to(core, 6.0) & ~((rgb.max(-1) - rgb.min(-1) < 0.12) & (rgb.max(-1) > 0.16) & (rgb.min(-1) < 0.8))
        src[..., 3] *= ~(here & ~whole[name] & ~near_to(shape_of[ARCS[name][0]], 3.4) & ~trunk)
    bright = sum(whole.values()) > 0
    sparks = [new(name, WIRES[name]).reach(keeps=True, outlined=False, grow=0.0, exact=True).take_mask(src, whole[name]) for name in ARCS]

    # Le appendici: dipinte intere, da un capo all'altro; del disegno resta la punta illuminata.
    arms = {}
    glow = (rgb.max(-1) > 0.45) & ((rgb[..., 0] > rgb[..., 2] + 0.1) | (rgb.min(-1) > 0.6))
    for k, shape in SHAPES.items():
        arms[k] = lure.limb(new(f"arm_{k}", ["head"] + NAMES[k]), shape, PLUM if k in "ab" else MASK, TONES[k])
        kept = zone(GLOWS[k]) & glow & near_to(shape_of[k], 0.6) if k in GLOWS else np.zeros_like(glow)
        old = zone(ZONES[k]) & (near_to(shape_of[k], 3.6) | (near_to(shape_of[k], 4.8) & ((rgb.max(-1) < 0.26) | ~trunk)))
        lure.repaint(arms[k], src, old, kept, bright)

    fluke = new("fluke", ["fluke"]).reach(smooth_shape([(150, 30), (166, 22), (184, 34), (188, 52), (182, 62), (168, 62), (150, 56)]), shade=1.0).take(src, FLUKE)
    ridge1 = new("ridge1", ["ridge1"]).reach(smooth_shape([(64, 136), (74, 112), (88, 106), (92, 124), (84, 136), (72, 142)]), shade=1.0).take(src, RIDGE_1)
    ridge2 = new("ridge2", ["ridge2"]).reach(shade=1.0).take(src, RIDGE_2)
    fin = new("fin", ["fin", "fin2"]).reach(smooth_shape([(130, 172), (142, 164), (160, 162), (170, 172), (164, 188), (148, 186), (134, 182)]), shade=1.0, grow=0.0).take(src, FIN)
    spike1 = new("spike1", ["spine1"]).reach(smooth_shape([(22, 160), (40, 154), (56, 154), (56, 170), (40, 168)]), shade=1.0).take(src, SPIKE_1)
    spike2 = new("spike2", ["spine2"]).reach(smooth_shape([(112, 170), (130, 170), (146, 180), (150, 194), (134, 192), (114, 188)]), shade=1.0, grow=0.0).take(src, SPIKE_2)
    root = new("root", ["head"]).reach(smooth_shape([(62, 140), (70, 150), (68, 176), (56, 184), (48, 178), (42, 166), (40, 156), (50, 148)]), shade=1.0).take(src, ROOT)
    cheek = new("cheek", ["head"]).reach(shade=1.0, grow=0.0).take(src, CHEEK)

    # La bocca: il buio e' attaccato sopra al muso e sotto alla mascella, e si apre; denti nuovi sopra e sotto, che a bocca chiusa non si vedono.
    maw = new("maw", ["head", "jaw"]).reach(keeps=True, outlined=False, grow=0.0)
    maw.fill([(50, 190), (54, 194), (64, 198), (80, 199), (95, 196), (108, 188), (118, 186), (120, 200), (108, 208), (90, 212), (68, 212), (54, 206), (49, 198)], (13, 9, 28))
    up, down = new("show_fangs_up", ["show_fangs_up"]).reach(keeps=True, outlined=False), new("show_fangs_low", ["show_fangs_low"]).reach(keeps=True, outlined=False)
    for x, y, tall, half in ((58, 197, 11, 3.2), (67, 199, 13, 3.8), (96, 196, 12, 3.6), (105, 190, 9, 3.0)):
        up.fill([(x - half, y), (x - 0.6, y + tall), (x + half, y)], MILK)
    for x, y, tall, half in ((63, 205, 12, 3.4), (86, 206, 13, 3.8), (96, 203, 11, 3.4), (105, 198, 8, 3.0)):
        down.fill([(x - half, y), (x - 0.4, y - tall), (x + half, y)], MILK)
    jaw = new("jaw", ["jaw", "head"]).reach(smooth_shape([(50, 195), (56, 199), (66, 201), (80, 201.6), (95, 198), (106, 191), (114, 184), (122, 190), (122, 206), (108, 210.6), (90, 215), (68, 215), (55, 209), (49, 202)]), line=3.0, shade=1.0, ink_reach=0.6, grow=0.0).take(src, JAW)
    eye = new("eye", ["head"]).reach(keeps=True, outlined=False, grow=0.0, exact=True).take(src, [(80, 189.6), (86, 189), (96, 184.6), (105.6, 181), (108, 186), (104, 191), (95, 195.6), (84, 195.6)])
    # I due denti: solo loro e il loro contorno, senza la gengiva attorno.
    tooth = lambda points: zone(points) & ((rgb[..., 2] > 0.42) | near_to(zone(points) & (rgb[..., 2] > 0.42), 2.6) & (rgb.max(-1) < 0.3))
    tusk = new("tusk", ["jaw"]).reach(keeps=True, outlined=False, grow=0.0, exact=True).take_mask(src, tooth(TUSK))
    fang = new("fang", ["head"]).reach(keeps=True, outlined=False, grow=0.0, exact=True).take_mask(src, tooth(FANG))

    body = new("body", BACK).reach(BODY, line=3.4, shade=1.0, ink_reach=0.6, grow=0.0)
    body.fill([(56, 150), (70, 134), (100, 118), (150, 108), (168, 100), (180, 90), (184, 104), (166, 130), (140, 144), (110, 160), (90, 176), (70, 190), (56, 186)], GOLD)
    body.fill([(90, 176), (110, 158), (140, 143), (158, 134), (163, 139), (152, 158), (138, 174), (122, 186), (108, 192), (92, 190)], SHADE).fill([(163, 140), (182, 124), (204, 100), (200, 128), (184, 152), (166, 162), (150, 167), (138, 176), (150, 160)], CREAM)
    lid_near = new("lid_near", ["lid_near"]).reach(outlined=False).fill([(81, 189), (85, 183), (94, 180), (102, 180.6), (106, 184), (103, 191), (96, 195), (87, 195.4)], MASK).stroke([(82.6, 191.6), (93, 193.6), (104, 188)], 3.0)
    lid_far = new("lid_far", ["lid_far"]).reach(outlined=False).fill([(47, 178), (54, 178), (55, 187.4), (47.6, 187.4)], PLUM).stroke([(47.4, 186), (55, 186.6)], 2.8)
    others = [fluke, ridge1, ridge2, fin, spike1, spike2, root, cheek, jaw, eye, tusk, fang, *arms.values(), *sparks]
    body.take_rest(src, everywhere, others)

    # Le luci nuove: quattro archi (uno per coppia di punte vicine), quattro luccichii, la scarica verso il cielo.
    arcs = []
    for link in LINKS:
        x, top = CABLE[0]
        arc = new(f"show_arc_{link}", [f"show_arc_{link}0", f"show_arc_{link}1"])
        arcs.append(lure.spark(arc, [[(x, top), (x + 7, top + 13), (x - 6, top + 24), (x + 8, top + 38), (x - 5, top + 50), (x + 5, top + 61), (x, top + 72)], [(x + 8, top + 38), (x + 17, top + 34)]], 3.4))
    bolt = new("show_bolt", ["bolt"])
    lure.bolt_shape(bolt, [(128, 104), (143, 73), (116, 62), (138, 32), (124, 26), (133, 2)], 17.0)
    glints = []
    for k in TIPS:
        shine = new(f"show_glint_{k}", [f"glint_{k}"])
        for long, short, color in ((27, 8, (240, 164, 26)), (23, 6.6, (255, 224, 92)), (18, 5.4, (255, 252, 226))):
            shine.fill(lure.star(SHINE, long, short, 4, 20), color)
        glints.append(shine)
    dark = src.copy()
    dark[..., 3] *= ~bright
    offs = []
    for k in ARMS:
        off = new(f"show_off_{k}", [f"show_off_{n}" for n in NAMES[k][-2:]])
        off.under = lure.tinted(dark, TIP_ZONES[k], lure.switched_off)
        offs.append(off)
    parts = [arms["a"], offs[0], sparks[0], glints[0], arms["b"], offs[1], sparks[1], glints[1], spike1, root, fluke, ridge1, maw, up, down, jaw, body, eye, tusk, fang, lid_near, lid_far, ridge2, fin, spike2,
             glints[3], arms["d"], offs[3], sparks[3], bolt, glints[2], arms["c"], offs[2], sparks[2], cheek, *arcs]
    sweep(src, [p for p in parts if not p.name.startswith("spark")])
    return parts


def weigh(part, w):
    name = part.name
    if name.startswith("arm_"):
        lure.strand_weights(w, NAMES[name[-1]], ARMS[name[-1]])
    elif name.startswith("show_off"):
        joints = ARMS[name[-1]]
        lure.strand_weights(w, [part.bones[0]] * (len(joints) - 2) + [part.bones[1]], joints)
    elif name in ARCS:
        k, which, _ = ARCS[name]
        lure.strand_weights(w, [WIRES[name][min(max(n, which[0]), which[-1]) - which[0]] for n in range(len(NAMES[k]))], ARMS[k])
    elif name.startswith("show_arc"):
        share = np.clip((w.y - CABLE[0][1]) / (CABLE[1][1] - CABLE[0][1]), 0, 1)
        w.put(part.bones[0], 1 - share).put(part.bones[1], share)
    elif name == "maw":
        top, floor = np.interp(w.x, [50, 62, 80, 95, 108], [192, 199, 200, 197, 189]), np.interp(w.x, [50, 62, 80, 95, 108], [197, 204, 205, 202, 194])
        share = np.clip((w.y - top) / np.maximum(floor - top, 1.0), 0, 1)
        w.put("jaw", share).put("head", 1 - share)
    elif name == "jaw":
        back = np.clip((w.x - 106) / 14, 0, 1)
        w.put("jaw", 1 - back).put("head", back)
    elif name == "body":
        lure.strand_weights(w, BACK, SPINE)
    else:
        w.chain(part.bones, 4.0)


def clips():
    strands = {k: lure.Lure(NAMES[k], ARMS[k]) for k in ARMS}
    wires = [(WIRES[arc], [NAMES[k][n] for n in which]) for arc, (k, which, _) in ARCS.items()]
    return rig_angler_trap.clips(Float(BONES, hip=(190, 100), shoulder=(60, 190), middle=(125, 140), whip=[0.2, 0.3, 0.4, 0.5], late=0.05), strands, BONES, PICTURE, wires, TIPS, LINKS)
