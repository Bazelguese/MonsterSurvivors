"""Ricetta del geco elettrostatico, stadio 3: accovacciato, largo di spalle, i palmi e i polpastrelli accesi, la cresta conduttrice dalla fronte
alla coda ad arco col ricciolo. Si sforna con python3 tools/rig_bake.py geco_3."""

import numpy as np

import rig_core
import rig_cut
import rig_dots
import rig_gecko
import rig_gecko_wire
import rig_moves
from rig_core import Part, aside_bones, ellipse, grid, near_to, patches, poly_mask, smooth_shape, step
from rig_gecko import SideArm, Gecko, Tail, finger
from rig_wasp import Small, joint

NAME = "geco_3"
PICTURE = "geco_3"
BLOCK = 1.3
INK = (8, 7, 6)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
YELLOW, SUN, SHADE, OLIVE, DARK = (254, 246, 64), (255, 252, 120), (214, 188, 40), (166, 136, 34), (122, 98, 28)
SLATE, CREAM, BEIGE, DUSK = (58, 60, 74), (244, 234, 222), (226, 200, 182), (120, 104, 120)

TAIL = Tail([(176, 198), (206, 184), (224, 166), (235, 146), (240, 122), (241, 98), (237, 74), (226, 50), (210, 31), (190, 20.5), (170, 18.5), (149, 24.6), (135, 37), (131.6, 51), (138, 64), (152, 70.6), (166, 65), (172.6, 52), (167, 40.4), (157, 37.6), (148.4, 43), (147.6, 53), (155, 59.4), (161.6, 55), (159.6, 49)],
            (20, 17, 14, 12, 11, 10.6, 10, 9, 8.4, 7.6, 7, 6.8, 6.6, 6.4, 6, 5.6, 5.4, 4.8, 4.2, 3.8, 3.6, 3.4, 3.2, 2.6), [("tail_a", 0.0, 0.5), ("tail_b", 0.5, 0.745), ("tail_c", 0.745, 0.9), ("tail_d", 0.9, 1.0)], curl=11, fat=True, soft=2.4)
CORNER, SIZES = (128, 128), {"blade": 0.8, "strike": 0.8, "loop": 0.8, "crawl": 0.8, "lamp": 0.8, "lampf": 0.8}      # le scariche: dipinte grandi, da ferme fuori dal foglio
ASIDE = tuple(SIZES)
NEAR, FAR = (175.4, 201), (43, 195)       # i due dischi
FINGERS = {"n1": [(180, 185), (182, 173), (191, 175)], "n2": [(190, 196), (203, 190), (213, 188)], "n3": [(192, 205), (203, 206), (212, 211)], "n4": [(188, 214), (197, 222), (202, 227)], "n5": [(181, 220), (184, 230), (188, 237)],
           "f1": [(36, 180), (31, 171), (22, 173)], "f2": [(28, 194), (17, 195), (8, 191)], "f3": [(29, 202), (20, 210), (10, 208)], "f4": [(34, 209), (33, 218), (26, 220)], "f5": [(47, 209), (50, 219), (46, 225)]}
hand = lambda who, up: [bone for n, (a, b, c) in FINGERS.items() if n[0] == who for bone in ((n, up, a, b), (n + "t", n, b, c))]
# La luce che corre: ogni tratto e' un alone dietro al corpo, con le sue ossa doppie di quelle che segue.
RUN = [("glow1", [16, 17, 18, 19, 20]), ("glow2", [12, 13, 14, 15]), ("glow3", [9, 10, 11]), ("glow4", [6, 7, 8]), ("glow5", [4, 5]), ("glow6", [2, 3])]
BACKS = {"glow7": ("body", (163, 146)), "glow8": ("chest", (128, 106)), "glow9": ("head", (80, 92))}
CREST = {"crest1": ("head", (74, 93), (74, 84)), "crest2": ("chest", (118, 101), (122, 92)), "crest3": ("chest", (148, 127), (154, 120)), "crest4": ("body", (168, 154), (175, 150))}
BONES = [
    ("body", None, (142, 204), (134, 172)),
    ("chest", "body", (136, 172), (112, 126)),
    ("head", "chest", (99, 111), (52, 112)), ("jaw", "head", (80, 121), (36, 135)),
    ("pupil", "head", (56, 110), (56, 116)), ("lid_near", "head", (57, 104.6), (57, 117.4)), ("lid_far", "head", (29.4, 104.6), (29.4, 114)),
    *[(n, up, a, b) for n, (up, a, b) in CREST.items()],
    *TAIL.bones(),
    *[(f"{n}_{k}", f"tail{k}", tuple(TAIL.line[k - 1]), tuple(TAIL.line[k])) for n, on in RUN for k in on],
    *[(n, up, at, (at[0], at[1] - 10)) for n, (up, at) in BACKS.items()],
    ("arm", "chest", (121, 139), (152, 156)), ("fore", "arm", (152, 156), (169, 184)), ("hand", "fore", (169, 184), NEAR), ("disc", "hand", NEAR, (175.4, 190)), *hand("n", "hand"),
    ("armf", "chest", (100, 158), (78, 181)), ("foref", "armf", (78, 181), (57, 189)), ("handf", "foref", (57, 189), FAR), ("discf", "handf", FAR, (43, 184)), *hand("f", "handf"),
    ("arc_a", "head", (68, 78), (68, 68)), ("arc_b", "chest", (130, 96), (130, 86)), ("arc_c", "chest", (156, 122), (158, 114)), ("arc_d", "body", (198, 160), (200, 140)), ("arc_e", "body", (168, 146), (172, 138)),
    ("hn1", "body", (154, 194), (142, 214)), ("hn2", "hn1", (142, 214), (161, 234)), ("hn3", "hn2", (161, 234), (166, 249)),
    ("hf1", "body", (98, 196), (76, 212)), ("hf2", "hf1", (76, 212), (101, 226)), ("hf3", "hf2", (101, 226), (80, 239)),
    *aside_bones({n: CORNER for n in SIZES}),
]
LEGS = rig_gecko.way_of(BONES, [("hn1", "hn2", "hn3"), ("hf1", "hf2", "hf3")])
LOOSE = [("tail21", 0.05, 150.0, 9.0)]

HEAD = [(24, 108), (27, 99), (38, 93), (50, 86), (60, 87), (100, 87), (103, 94), (106, 102), (104, 116), (97, 124), (90, 126), (80, 123), (77, 119.4), (70, 122.4), (60, 121.6), (56, 124), (52, 127), (46, 131), (40, 133), (31, 131), (26, 126), (23, 118)]
JAW = [(28, 129), (31, 131), (40, 133), (46, 131), (52, 127), (56, 124), (60, 121.6), (70, 122.4), (77, 119.4), (80, 124), (86, 127), (88, 134), (97, 138), (96, 141), (83, 141), (78, 137.4), (70, 137), (62, 140), (34, 141), (28, 135)]
ARM = [(110, 137), (118, 128), (130, 129), (136, 136), (136, 146), (146, 149), (151, 153), (152, 161), (142, 159.6), (130, 154.6), (124, 149.6), (116, 149.6), (110, 143)]
FORE = [(147, 158), (151, 152), (158, 148.6), (166, 152), (172, 158), (177, 165), (178, 170), (176, 178), (172, 182), (166, 187), (159, 197), (156, 197), (150, 184), (148, 170)]
HAND = [(157, 197), (166, 187), (172, 181), (176, 172), (178, 167), (190, 167), (196, 174), (194.6, 184.6), (187, 182), (184, 186), (190, 189.6), (200, 189), (206, 183), (214, 181), (219.6, 187), (218, 194.6), (210, 195.6), (202, 197), (196, 199.6), (202, 202), (212, 203), (217.6, 207), (216.6, 215), (210, 217.6), (204, 214.4), (198, 213), (194, 214), (200, 217), (208, 220), (210.6, 228), (204, 233.6), (198, 231), (192, 226), (188, 221), (187, 228), (193, 232), (195, 240), (189, 245.6), (182, 242), (177.4, 235), (176, 226), (173, 221), (166, 214), (160, 207)]
HAND_FAR = [(52, 177), (58, 188), (58, 200), (54, 206), (55.6, 220), (55, 228), (47, 233), (40, 229), (40, 222), (45, 217), (43, 212), (40, 213), (38, 222), (31, 228), (25, 227.6), (20, 220), (22, 214), (29, 213), (31.6, 211), (28, 212), (18, 219), (8, 218), (4.6, 209), (6, 202), (12, 203), (15, 206), (24, 204), (26, 200), (18, 201), (8, 201), (1.6, 195), (2, 187), (9, 183.6), (13, 189.6), (24, 189), (31, 185), (32.6, 179), (28, 177), (20, 180.4), (17, 177), (17, 168), (22, 162.6), (30, 162.6), (37, 169), (45, 174.6)]
ARM_FAR = [(50, 176), (60, 173.6), (70, 169), (80, 160), (84, 157), (97, 163), (100, 168), (99, 174), (88, 183.4), (76, 191.4), (66, 198.4), (58, 205), (54, 206), (58, 200), (58, 188)]
HIND = [(133, 232), (131, 216), (131, 205), (135, 196), (141, 189), (147, 186), (152, 186), (155, 193), (157, 198), (161, 208), (166, 215), (172, 221), (174, 228), (175, 237), (183, 243), (190, 244), (190, 251), (160, 256), (142, 251), (141, 242), (150, 236), (157, 233.4), (146, 233)]
HIND_FAR = [(63, 214), (64, 206), (66, 200), (76, 191.6), (88, 183.6), (99, 174.4), (97, 196), (101, 210), (106, 219), (112, 226), (117, 232), (112, 239), (100, 241), (92, 245), (80, 245), (67, 244), (65, 236), (72, 228), (84, 226.6), (72, 223), (65, 218)]
TAIL_SKIN = [(184, 162), (192, 156), (205, 150), (210, 130), (212, 100), (203, 60), (194, 46), (190, 36), (180, 40), (180, 80), (110, 80), (110, 0), (256, 0), (256, 210), (200, 226), (176, 214), (176, 172)]
SPIKES = {"crest1": [(36, 108), (40, 96), (50, 84), (54, 81), (59, 82), (62, 87), (74, 77), (78, 84), (84, 79), (88, 80), (90, 86), (101, 77), (104, 88), (102, 92.6), (96, 94.6), (90, 91), (62, 90.4), (56, 94), (48, 100), (40, 108)],
          "crest2": [(103, 95), (107, 89), (116, 86), (119, 89), (120, 96), (118, 101), (128, 99), (137, 94), (139, 100), (133, 112), (129, 113.4), (117, 105), (112, 98), (106, 97.4)],
          "crest3": [(132, 111), (144, 109.6), (150, 113), (148, 118), (158, 122), (161, 127), (156, 138), (153, 138.6), (142, 124), (136, 117)],
          "crest4": [(154, 138), (164, 137), (166, 144), (170, 146), (167, 152), (172, 148), (180, 153), (178, 164), (182, 166), (177, 169.6), (170, 160), (166, 153), (160, 147)]}
SPARKS = {"arc_a": [[(50, 68), (60, 66), (68, 68), (70, 56), (86, 56), (86, 70), (89, 78), (84, 79.6), (76, 72), (74, 77), (62, 78), (60, 76), (58, 82), (52, 82)]],
          "arc_b": [[(117, 90), (122, 84), (130, 81), (142, 83), (142, 98), (138, 106), (133, 111.6), (130.6, 110.4), (134, 104), (135.4, 97), (137, 90), (131, 88), (125, 91), (122, 95.6), (117, 96)]],
          "arc_c": [[(148, 113), (153, 113.6), (157, 119), (161, 111), (164, 114), (160, 123), (160, 128), (155, 128), (154, 122), (149, 118)]],
          "arc_d": [[(189, 137), (195, 129), (204, 129), (208, 149), (202, 153), (201, 164), (195.6, 164), (195.6, 152), (202, 147), (200, 141), (192, 144)]],
          "arc_e": [[(168, 143), (170, 136), (176, 137), (176, 142), (171, 147)]]}
BODY = [(24, 92), (50, 84), (54, 91), (100, 92), (118, 102), (134, 115), (152, 137), (166, 154), (178, 169), (200, 168), (226, 130), (256, 100), (256, 256), (0, 256), (0, 140)]


def build_parts(src):
    rig_core.CELL = 4
    x, y = grid()
    # Il fondo chiaro rimasto fra il braccio e la coscia, e dentro il ricciolo, non e' suo.
    pale = (src[..., :3].min(-1) > 0.55) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.07)
    for gap in ([(60, 206), (62, 196), (84, 185), (98, 176), (99, 168), (104, 168), (103, 178), (98, 185), (80, 195), (66, 204)], [(140, 34), (178, 34), (178, 70), (140, 70)], [(160, 146), (168, 146), (168, 155), (160, 153)], [(172, 224), (180, 224), (180, 240), (172, 240)]):
        src[pale & (poly_mask(gap) > 0.5), 3] = 0.0
    rig_gecko_wire.loose_ends(src)
    src[poly_mask([(211.4, 219), (222, 219), (222, 238), (208, 238), (210.6, 230)]) > 0.5, 3] = 0.0
    src[poly_mask([(105.6, 87), (111.4, 87), (111.4, 92.6), (106.6, 92.6)]) > 0.5, 3] = 0.0
    drawing = src.copy()
    discs = (poly_mask(ellipse(*NEAR, 11.4, 11.4)) > 0.5) | (poly_mask(ellipse(*FAR, 11.4, 11.4)) > 0.5)
    clean, marks, holes = rig_gecko.unlit(src, SPARKS, (YELLOW, SHADE, OLIVE, DARK, SLATE), keep=discs | (poly_mask(HAND) > 0.5), inside=poly_mask(BODY) > 0.5)
    # In aria un archetto se ne va col suo contorno.
    air = poly_mask(BODY) < 0.5
    for name, zones in SPARKS.items():
        around = np.any([poly_mask(z) > 0.5 for z in zones], 0) & air & (drawing[..., 3] > 0.05)
        marks[name] |= around
        clean[around, 3] = 0.0
    whole = clean[..., 3] > 0.5
    teal = (clean[..., 2] > clean[..., 0] + 0.08) & (clean[..., 1] > clean[..., 0] + 0.08)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False, line=2.2)
    head, jaw, body, hn, hf, arm, fore, armf, foref, palm, palmf, tail = (new(n, b) for n, b in (("head", ["head"]), ("jaw", ["jaw"]), ("torso", ["head", "chest", "body"]), ("hind", ["body", "hn1", "hn2", "hn3"]), ("hind_far", ["body", "hf1", "hf2", "hf3"]),
        ("arm", ["chest", "arm"]), ("fore", ["arm", "fore"]), ("arm_far", ["armf"]), ("fore_far", ["armf", "foref"]), ("palm", ["fore", "hand"]), ("palm_far", ["foref", "handf"]), ("tail", ["body", *TAIL.names])))
    digits = {n: new("finger_" + n, ["hand" if n[0] == "n" else "handf", n, n + "t"]) for n in FINGERS}
    # Il busto intero dietro le braccia: il collo, il dorso a strisce, il fianco, il petto e la pancia.
    body.fill(smooth_shape([(84, 96), (104, 92), (124, 104), (148, 130), (168, 156), (182, 176), (184, 202), (168, 222), (136, 226), (106, 218), (94, 196), (92, 160), (82, 132)]), YELLOW, 2.2)
    body.fill(smooth_shape([(96, 118), (118, 120), (140, 138), (160, 164), (172, 186), (168, 210), (144, 222), (118, 214), (108, 170)]), SHADE)
    body.fill(smooth_shape([(112, 140), (130, 146), (148, 166), (158, 188), (156, 210), (134, 220), (116, 206), (112, 170)]), OLIVE)
    for stripe in ([(115, 100), (123, 107), (120, 117), (115, 126), (116, 113)], [(133, 116), (141, 125), (136, 135), (127, 143), (131, 130)], [(150, 136), (158, 146), (151, 155), (141, 161), (147, 149)], [(164, 153), (172, 165), (164, 173), (153, 178), (160, 166)]):
        body.fill(stripe, SLATE)
    body.fill(smooth_shape([(70, 120), (90, 118), (106, 128), (108, 142), (90, 146), (76, 138)]), DUSK)
    joint(hn, 154, 198, 20.0, YELLOW, 2.2).fill(smooth_shape([(136, 208), (144, 192), (158, 186), (172, 196), (176, 214), (162, 224), (144, 222)]), YELLOW).fill(smooth_shape([(156, 214), (166, 200), (176, 204), (178, 222), (166, 230), (156, 226)]), OLIVE)
    joint(hf, 98, 200, 15.0, OLIVE, 2.2).fill(smooth_shape([(80, 208), (90, 192), (104, 190), (110, 204), (106, 216), (92, 218)]), OLIVE)
    joint(arm, 122, 139, 13.6, YELLOW, 2.0).fill(smooth_shape([(114, 134), (128, 130), (146, 142), (160, 152), (158, 164), (144, 162), (126, 154), (114, 148)]), YELLOW).fill(smooth_shape([(120, 148), (134, 150), (152, 158), (146, 162), (130, 156)]), SHADE)
    joint(fore, 154, 158, 11.0, YELLOW, 2.0).fill(smooth_shape([(146, 158), (158, 148), (172, 158), (180, 172), (180, 188), (168, 198), (158, 192), (150, 176)]), YELLOW)
    joint(armf, 100, 158, 12.0, OLIVE, 2.0).fill(smooth_shape([(92, 148), (108, 152), (110, 166), (94, 182), (78, 192), (68, 186), (74, 172)]), SHADE)
    joint(foref, 78, 181, 10.6, OLIVE, 2.0).fill(smooth_shape([(44, 184), (60, 176), (80, 171), (88, 182), (78, 193), (60, 202), (46, 200)]), YELLOW)
    for part, at, r in ((palm, NEAR, 20.0), (palmf, FAR, 19.0)):
        joint(part, *at, r, BEIGE, 0.0)
    for n, part in digits.items():
        joint(part, *FINGERS[n][0], 6.4, YELLOW, 0.0)
    # Dentro la bocca: si vede solo quando la mandibola scende.
    mouth = new("mouth", ["head"])
    mouth.fill(smooth_shape([(33, 128), (44, 124), (60, 119), (76, 117), (84, 122), (80, 131), (62, 135), (44, 136), (34, 133)]), (58, 22, 40)).fill(smooth_shape([(46, 131), (60, 126), (74, 124), (78, 128), (64, 133), (50, 134)]), (190, 84, 106))
    head.fill(smooth_shape([(84, 92), (100, 93), (110, 104), (106, 120), (92, 126), (84, 114)]), YELLOW)
    jaw.fill(smooth_shape([(66, 124), (80, 118), (92, 124), (98, 136), (86, 140), (70, 136)]), DUSK)
    tail.fill(smooth_shape([(158, 196), (172, 178), (196, 168), (216, 158), (232, 160), (226, 180), (206, 198), (180, 212), (164, 210)]), SHADE, 2.2).fill(smooth_shape([(168, 208), (190, 196), (214, 180), (228, 166), (226, 180), (206, 198), (180, 212)]), DUSK)
    taken = np.zeros_like(whole)
    # La cresta: ogni ciuffo per conto suo, dietro alla pelle.
    crest = new("crest", list(CREST))
    spiny = np.zeros_like(whole)
    for points in SPIKES.values():
        spiny |= poly_mask(points) > 0.5
    ink = clean[..., :3].max(-1) < 0.34
    skin = near_to((clean[..., 0] > 0.6) & (clean[..., 2] < 0.5) & (clean[..., 1] > 0.45), 1.3)
    mine = whole & spiny & (teal | (ink & near_to(teal & spiny, 2.2) & ~skin))
    crest.keeps, crest.grow = True, 0.0
    for patch in patches(mine):       # le briciole degli archetti non sono ciuffi
        if patch.sum() < 30 * rig_core.RES ** 2:
            mine &= ~patch
            clean[patch & air, 3] = 0.0
    whole = clean[..., 3] > 0.5
    crest.take_mask(clean, mine)
    taken |= mine
    # Le mani, dito per dito.
    for palm_, outline, names in ((palm, HAND, "n1 n2 n3 n4 n5"), (palmf, HAND_FAR, "f1 f2 f3 f4 f5")):
        zone = whole & (poly_mask(outline) > 0.5) & ~taken
        center = np.array(NEAR if palm_ is palm else FAR)
        away = np.hypot(x - center[0], y - center[1])
        owner = np.stack([rig_gecko.off_line(x, y, FINGERS[n]) for n in names.split()])
        nearest = owner.argmin(0)
        for k, n in enumerate(names.split()):
            a, b = np.array(FINGERS[n][0]), np.array(FINGERS[n][2])
            way = (b - a) / np.hypot(*(b - a))
            forward = ((x - a[0]) * way[0] + (y - a[1]) * way[1]) > 0
            zone = zone | (n == "n4") & whole & ~taken & (poly_mask([(197, 212), (204, 213), (210, 216), (212, 233), (200, 229)]) > 0.5)
            own = zone & (nearest == k) & (owner[k] < 9.5) & (forward | (n[1] == "1") & (owner[k] < 8) & (away > 18)) & (away > 14.6)
            digits[n].keeps, digits[n].grow = True, 0.0
            digits[n].take_mask(clean, own)
            taken |= own
        rest = zone & ~taken
        palm_.keeps, palm_.grow = True, 0.0
        palm_.take_mask(clean, rest)
        taken |= rest
    rig_cut.share(clean, [(jaw, JAW), (head, HEAD), (arm, ARM), (fore, FORE), (hn, HIND), (foref, [(40, 170), (60, 172), (76, 164), (84, 176), (84, 192), (60, 210), (48, 206)]), (armf, ARM_FAR), (hf, HIND_FAR), (tail, TAIL_SKIN), (body, None)], ink_max=0.16, wide=2.0, crumb=6.0, without=taken)
    # Il contorno delle dita sopra la coda non e' suo.
    seam = near_to(poly_mask(HAND) > 0.5, 2.6) & (tail.real[..., :3].max(-1) < 0.3) & (y > 180) & (x < 218)
    tail.real[seam] = 0.0
    # I dischi accesi e la pupilla.
    lights = []
    for name, at, source in (("disc", NEAR, palm), ("discf", FAR, palmf)):
        part = new(name, [name])
        part.keeps, part.grow, part.exact = True, 0.0, True
        lit = (poly_mask(ellipse(*at, 12, 12)) > 0.5) & (source.real[..., 3] > 0.5) & teal
        part.take_mask(clean, lit | (near_to(lit, 6.0) & (poly_mask(ellipse(*at, 6, 6)) > 0.5)))
        lights.append(part)
    pupil = new("pupil", ["pupil"])
    dot = (poly_mask(ellipse(56, 110.4, 4.0, 3.2)) > 0.5) & (clean[..., :3].min(-1) > 0.5)
    pupil.keeps, pupil.grow = True, 0.0
    pupil.take_mask(clean, dot)
    iris = rig_gecko.heal(clean, near_to(dot, 0.8), ((170, 26, 160), (120, 14, 116)), 3.0)
    for part in (head, body, hn, hf, armf, foref, tail, arm, fore, palm, palmf, crest, *digits.values()):
        if part.real is None:
            continue
        over = holes & (part.real[..., 3] > 0.5)
        part.under = np.where(over[..., None], clean, 0.0)
    head.under = np.where((near_to(dot, 0.8) & (poly_mask(ellipse(57, 111, 9, 6)) > 0.5))[..., None], iris, head.under)
    arcs = []
    for name in SPARKS:
        part = new(name, [name])
        part.keeps, part.grow, part.exact = True, 0.0, True
        part.take_mask(drawing, marks[name])
        arcs.append(part)
    src[..., :] = np.where(np.any(list(marks.values()), 0)[..., None], drawing, clean)
    tails = rig_gecko.pieces_of(TAIL, tail, [new(n, ["body", *TAIL.names]) for n, *_ in TAIL.cuts], clean, TAIL.along(x, y))
    lids = [Part("lid_near", ["lid_near"], BLOCK, INK), Part("lid_far", ["lid_far"], BLOCK, INK)]
    rig_gecko_wire.eyelids(*lids, YELLOW, SHADE)
    glows = []
    for n, on in RUN:
        glows.append(Part(f"show_{n}", [f"{n}_{k}" for k in on], BLOCK, INK).reach(outlined=False))
        rig_gecko_wire.aura(glows[-1], [TAIL.line[k] for k in range(on[0] - 1, on[-1] + 1)], float(TAIL.half[on[0] - 1]), len(glows))
    for n, line, half in (("glow7", [(140, 118), (154, 134), (170, 156), (186, 172)], 9.0), ("glow8", [(98, 92), (116, 100), (132, 112), (146, 126)], 9.0), ("glow9", [(38, 100), (54, 90), (76, 89), (104, 94)], 8.0)):
        glows.append(Part(f"show_{n}", [n], BLOCK, INK).reach(outlined=False))
        rig_gecko_wire.aura(glows[-1], line, half, len(glows))
    made = {}
    for name, size in SIZES.items():
        made[name] = Part(f"show_{name}", [name], BLOCK * 1.15 * size, INK).reach(outlined=False)
        getattr(rig_gecko_wire, name)(Small(made[name], (128, 128), CORNER, 0.0, size))
    parts = [made["strike"], made["blade"], *glows[:6], *reversed(tails), *glows[6:], crest, armf, foref, palmf, lights[1], made["lampf"], *[digits[f"f{k}"] for k in (5, 4, 3, 2, 1)], hf, body, hn, arm, fore, palm, lights[0], made["lamp"], *[digits[f"n{k}"] for k in (5, 4, 3, 2, 1)], made["loop"], mouth, jaw, head, pupil, *lids, *arcs, made["crawl"]]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name.startswith("tail"):
        _, a, b = next(c for c in TAIL.cuts if c[0] == part.name)
        TAIL.weigh(w, a, b, ("body", 0.0, 0.09) if part.name == "tail_a" else None)
    elif part.name.startswith("show_glow") and part.name[5:] in dict(RUN):
        on = dict(RUN)[part.name[5:]]
        u = TAIL.along(x, y, TAIL.at[on[0] - 1], TAIL.at[on[-1]])
        place = np.interp(u, (TAIL.at[1:] + TAIL.at[:-1]) / 2, np.arange(len(TAIL.names)) + 1.0)
        for k in on:
            w.add(f"{part.name[5:]}_{k}", np.clip(1 - np.abs(np.clip(place, on[0], on[-1]) - k), 0, 1))
    elif part.name == "torso":
        top = 1 - step(98, 122, x + 0.1 * (y - 110))
        top = top * (1 - step(128, 146, y))
        low = step(164, 202, y)
        w.put("head", top).put("body", (1 - top) * low).put("chest", (1 - top) * (1 - low))
    elif part.name == "crest":
        for n, limit in (("crest1", (0, 103)), ("crest2", (103, 133.4)), ("crest3", (133.4, 157)), ("crest4", (157, 999))):
            w.put(n, ((x >= limit[0]) & (x < limit[1])).astype(float))
    elif part.name in ("hind", "hind_far"):
        w.leg(part.bones[1:], -6.0, 3.0)
        hip = (1 - step(188, 206, y)) if part.name == "hind" else (1 - step(188, 204, y)) * step(80, 96, x)
        w.w *= (1 - hip)[:, None]
        w.add("body", hip)
    elif part.name == "arm":
        root = 1 - step(110, 122, x)
        w.put("chest", root).put("arm", 1 - root)
    elif part.name == "fore":
        up = 1 - step(-6, 7, (x - 152) * 0.5 + (y - 157) * 0.86)
        w.put("arm", up).put("fore", 1 - up)
    elif part.name == "fore_far":
        up = 1 - step(-5, 6, (78 - x) * 0.93 + (y - 181) * 0.36)
        w.put("armf", up).put("foref", 1 - up)
    elif part.name == "palm":
        up = 1 - step(180, 190, y + 0.36 * (x - 169))
        w.put("fore", up).put("hand", 1 - up)
    elif part.name == "palm_far":
        up = step(53, 60, x - 0.2 * (y - 189))
        w.put("foref", up).put("handf", 1 - up)
    elif part.name.startswith("finger_"):
        n = part.name[7:]
        finger(w, "hand" if n[0] == "n" else "handf", [n, n + "t"], *FINGERS[n])


LIE = [((26, 118), "head"), ((30, 100), "head"), ((60, 88), "head"), ((92, 92), "head"), ((36, 138), "jaw"), ((62, 138), "jaw"), ((128, 107), "chest"), ((150, 132), "chest"), ((84, 145), "chest"), ((172, 162), "body"), ((104, 212), "body"), ((124, 224), "body"), ((150, 226), "body"), ((186, 196), "body")]


def clips():
    rig_core.CELL = 5
    near = [(["n1", "n1t"], -34.0), (["n2", "n2t"], -14.0), (["n3", "n3t"], 4.0), (["n4", "n4t"], 16.0), (["n5", "n5t"], 30.0)]
    far = [(["f1", "f1t"], 34.0), (["f2", "f2t"], 16.0), (["f3", "f3t"], 0.0), (["f4", "f4t"], -12.0), (["f5", "f5t"], -30.0)]
    r = Gecko(BONES, TAIL, near=SideArm("near", "arm", "fore", "hand", near, 1, most=1.2), far=SideArm("far", "armf", "foref", "handf", far, -1, most=1.2), lie=LIE, middle=(132, 176), hip=(140, 204), shoulder=(112, 142), lag=0.02, sides=rig_gecko_wire.sides())
    return rig_gecko_wire.clips(r, SIZES, RUN)
