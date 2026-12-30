"""Ricetta del geco elettrostatico, stadio 2: in piedi, i dentini in mostra, due palmi aperti accesi con cinque dita ognuno, le spine azzurre e
la codona a strisce col ricciolo. Si sforna con python3 tools/rig_bake.py geco_2."""

import numpy as np

import rig_core
import rig_cut
import rig_dots
import rig_gecko
import rig_gecko_mime
import rig_moves
from rig_core import aside_bones, Part, ellipse, grid, near_to, poly_mask, smooth_shape, step
from rig_gecko import SideArm, Gecko, Tail, limb, finger
from rig_wasp import Small, joint

NAME = "geco_2"
PICTURE = "geco_2"
BLOCK = 1.3
INK = (8, 7, 6)
ROLES = rig_moves.ROLES
YELLOW, SUN, SHADE, OLIVE, DARK = (254, 236, 38), (255, 247, 62), (212, 188, 36), (178, 158, 28), (136, 116, 22)
SLATE, CREAM, BEIGE, DUSK, TEAL = (62, 61, 74), (237, 229, 220), (193, 165, 149), (152, 130, 121), (0, 200, 206)

TAIL = Tail([(180, 184), (204, 160), (222, 136), (232, 110), (235, 84), (232, 58), (221, 36), (203, 20), (181, 15.6), (163, 22), (153.4, 38), (155, 52), (165, 61.6), (178, 62.4), (189, 56), (191.6, 45), (186, 37), (177.6, 36), (170.6, 42), (172, 50), (178.6, 53)],
            (26, 27, 24, 21, 18, 16.4, 15, 13, 11, 10, 9, 8, 7, 6, 5.4, 5, 4.6, 4.2, 4), [("tail_a", 0.0, 0.575), ("tail_b", 0.575, 0.785), ("tail_c", 0.785, 0.915), ("tail_d", 0.915, 1.0)], curl=8, fat=True, soft=2.4)
CORNER, SIZES = (150, 110), {"bolt": 0.8, "band": 0.8, "push": 0.8, "slam": 0.8}      # gli effetti si dipingono grandi, e i loro punti da fermi stanno fuori dal foglio
ASIDE = tuple(SIZES)
SHOULDER, ELBOW, WRIST = (143, 102), (172, 122), (182, 156)
NEAR, FAR = (183.4, 167.4), (40, 177.4)       # i due dischi
FINGERS = {"n1": [(200, 150), (212, 144.6), (223, 143)], "n2": [(203, 164), (213, 171), (222, 178)], "n3": [(197, 177), (204, 186), (210, 193)], "n4": [(188, 182), (191, 191), (193, 202)], "n5": [(177, 182), (174, 191), (169, 200)],
           "f1": [(29, 161.4), (19, 161), (8, 161.4)], "f2": [(27, 180), (17, 180.6), (6, 184)], "f3": [(30, 188), (22, 195), (13, 200)], "f4": [(37, 192), (34, 201), (31, 210)], "f5": [(48, 192), (49.6, 201), (54, 210)]}
hand = lambda who, up: [bone for n, (a, b, c) in FINGERS.items() if n[0] == who for bone in ((n, up, a, b), (n + "t", n, b, c))]
BONES = [
    ("body", None, (132, 208), (128, 176)),
    ("chest", "body", (130, 176), (122, 136)),
    ("head", "chest", (112, 98), (60, 78)), ("jaw", "head", (99, 91), (40, 106)),
    ("pupil", "head", (80, 73), (80, 80)), ("lid_near", "head", (80, 65.6), (80, 82.4)), ("lid_far", "head", (32.4, 74.4), (32.4, 88)),
    *[(f"spine{k + 1}", "chest", a, b) for k, (a, b) in enumerate((((117, 73), (120.6, 64.6)), ((129, 77), (133.6, 68)), ((140, 81), (143.6, 70)), ((151, 87), (153, 79))))],
    *TAIL.bones(),
    ("drawn", "chest", (143, 102), (172, 122)), ("arm", "chest", (143, 102), (172, 122)), ("fore", "arm", (172, 122), (181, 152)), ("hand", "fore", (181, 152), (183.4, 167.4)), ("disc", "hand", NEAR, (183.4, 155)), *hand("n", "hand"),
    ("arc_a", "arm", (160, 100), (170, 110)), ("arc_b", "fore", (178, 136), (182, 150)),
    ("armf", "chest", (76, 124), (71, 150)), ("foref", "armf", (71, 150), (53, 167)), ("handf", "foref", (53, 167), (40, 177.4)), ("discf", "handf", FAR, (40, 165)), *hand("f", "handf"),
    ("arc_c", "foref", (56, 150), (50, 160)),
    ("hn1", "body", (154, 186), (148, 208)), ("hn2", "hn1", (148, 208), (165, 233)), ("hn3", "hn2", (165, 233), (168, 250)),
    ("hf1", "body", (96, 186), (80, 206)), ("hf2", "hf1", (80, 206), (102, 226)), ("hf3", "hf2", (102, 226), (74, 235)),
    *aside_bones({n: CORNER for n in SIZES}),
]
LEGS = rig_gecko.way_of(BONES, [("hn1", "hn2", "hn3"), ("hf1", "hf2", "hf3")])
LOOSE = [("tail17", 0.05, 150.0, 6.0)]

HEAD = [(24, 78), (30, 62), (44, 60), (60, 54), (86, 52), (102, 60), (113, 67.6), (121, 78), (122.4, 92), (121, 104), (112, 112), (110, 103), (101, 109), (88, 114), (80, 119), (60, 119), (44, 114), (34, 109), (26, 98)]
JAW = [(30, 100), (36, 98), (40, 95.6), (46, 92.6), (58, 92.4), (66, 94.4), (84, 95.4), (92, 93), (97, 89), (104, 87.6), (107.6, 92), (110.4, 97), (110.4, 102.6), (102, 109), (88, 114), (80, 119), (56, 120), (40, 114), (32, 109)]
SPINES = [[(112.6, 71), (118, 64), (121.4, 62), (123.4, 70), (122.6, 74.4), (119, 73)], [(122.6, 74.4), (126, 70), (133, 65.6), (136.6, 68), (135.6, 77), (130, 77.4)], [(134.4, 79), (138, 74), (141, 69), (145.4, 69), (146, 80), (141.6, 83)], [(145.6, 83), (150, 79), (155.4, 77), (155.4, 87.6), (152.6, 88.4), (148, 86.6)]]
ARM = [(136, 88), (150, 88), (157, 91), (166, 100), (180, 114), (192, 128), (192, 134), (196, 144), (184, 148.4), (180, 153), (168, 158), (162, 162), (158.6, 150), (156.4, 140), (156.4, 126), (146, 122.6), (134, 115), (128.6, 108), (129, 96)]
HAND = [(162, 160), (168, 157), (180, 152), (184, 147.6), (196, 143), (206, 140), (216, 136), (226, 138), (229, 146), (224, 151), (214, 151.4), (207, 155), (207, 162), (216, 166.6), (226, 171), (226.4, 179), (220, 183), (212, 179.6), (203, 170), (202, 175), (209, 184), (215.4, 190), (212, 197), (204, 196.4), (200, 189), (196, 181.6), (193, 183), (197, 194), (199, 201), (194, 206.4), (187, 204.6), (186.4, 194), (181.6, 186), (179, 192), (176, 201), (169, 204), (163.4, 199), (165, 192), (172, 186), (172, 181), (166, 171)]
HAND_FAR = [(36, 155), (43, 157.6), (48, 165), (57, 171), (62, 181), (55, 194), (51, 197), (58, 204), (57.6, 211), (50, 214), (45, 208), (43, 197), (40, 196), (39, 206), (34, 214), (25, 211), (25, 204), (31, 198), (31.6, 192), (25, 197), (20, 205), (10, 202), (9, 196), (18, 190), (25, 184.6), (12, 189.6), (1, 185), (2, 178), (12, 174.6), (24, 173), (26, 168), (12, 168.4), (4.6, 164), (5, 157), (12, 154.6)]
ARM_FAR = [(68, 118), (80, 118), (85, 128), (89, 137), (80, 150), (79, 162), (74, 173), (62, 182), (52, 192), (50, 180), (34, 157), (40, 149), (52, 141), (62, 137), (62, 126)]
HIND = [(131, 216), (131, 199), (133.6, 188), (142, 173.6), (152, 165.4), (163, 160.4), (166.6, 170), (173, 181), (173, 187), (166, 192), (164, 199), (168, 204.6), (164, 207), (170, 209), (177.6, 208.6), (177.6, 220), (186, 232), (196, 240), (195, 248), (185, 254), (150, 256), (147, 246), (152, 236), (145, 229), (133, 218)]
HIND_FAR = [(99.4, 163), (98.6, 186), (104, 198), (112, 206), (107, 206), (98, 208), (98, 212), (110, 213.6), (112, 222), (118, 224), (126, 227), (124, 236), (100, 240), (94, 244), (72, 244), (64, 238), (62, 222), (77, 222.4), (69, 215), (62, 209), (62, 198), (68, 188), (78, 178), (90, 167)]
TAIL_SKIN = [(200, 124), (206, 116), (214, 96), (204, 74), (140, 74), (136, 0), (256, 0), (256, 160), (232, 176), (176, 212), (166, 208.6), (178, 200), (182, 190), (180, 176), (192, 150), (198, 136), (192, 130)]
SPARKS = {"arc_a": [[(108, 74), (128, 74), (150, 92), (154, 98), (158, 88), (158, 82), (176, 66), (194, 66), (194, 90), (184, 100), (184, 107), (178, 111), (168, 116), (150, 121), (108, 96)], [(142, 66), (149, 66), (157, 80), (150, 80), (147, 72)], [(155.6, 82), (158, 82), (157, 90), (154, 90)]],
          "arc_b": [[(158, 118), (168, 116), (178, 111), (184, 107), (200, 105), (210, 124), (210, 144), (190, 144), (182, 150), (180, 156), (170, 156), (158, 148)]], "arc_c": [[(20, 116), (92, 116), (92, 160), (68, 168), (58, 172), (52, 166), (40, 160), (20, 160)]]}

# Fin dove arriva il corpo sotto gli archetti, e il contorno che tagliavano.
RIDGE = [(151, 87), (154, 92), (160, 99.4), (166, 104), (174, 110.4), (178.6, 115.6), (186, 122.4), (193, 129.6)]
BACK = [(108, 72), *RIDGE, (200, 126), (206, 117), (236, 117), (236, 216), (108, 216)]
FRONT, BEHIND = [(67, 117.6), (64, 122), (63.4, 130), (62, 136.6), (57, 140.4), (51, 142.6), (45, 145.6), (40, 149.4), (35.6, 156.6)], [(77.6, 162), (78.6, 153), (83, 147), (89, 137.6)]
LIMB = [*FRONT[::-1], (84, 118), *BEHIND[::-1], (74, 174), (52, 192), (30, 192), (30, 160)]
RUMP = [(164, 108), (178, 118), (190, 129), (199, 139), (204, 152), (203, 172), (194, 190), (172, 194), (158, 160)]
EDGES = [(RIDGE, 1.7), (FRONT, 1.7), (BEHIND, 1.7), ([(201, 125.6), (207, 116.6)], 1.7)]


def build_parts(src):
    rig_core.CELL = 4
    x, y = grid()
    # Il fondo grigio rimasto fra gli archetti e il braccio lontano non e' suo.
    pale = (src[..., :3].min(-1) > 0.6) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.08)
    src[pale & (poly_mask([(57, 119), (66, 119), (64, 130), (55, 130)]) > 0.5), 3] = 0.0
    drawing = src.copy()
    discs = (poly_mask(ellipse(*NEAR, 15.4, 15.4)) > 0.5) | (poly_mask(ellipse(*FAR, 14.4, 14.4)) > 0.5)
    spiny = np.zeros(src.shape[:2], bool)
    for points in SPINES:
        spiny |= poly_mask(points) > 0.5
    clean, marks, holes = rig_gecko.unlit(src, SPARKS, (YELLOW, SHADE, OLIVE, DARK, SLATE, BEIGE), keep=discs | spiny, inside=(poly_mask(BACK) > 0.5) | (poly_mask(LIMB) > 0.5), edges=EDGES)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False, line=2.2)
    head, jaw, body, hn, hf, arm, fore, armf, foref, palm, palmf, tail = (new(n, b) for n, b in (("head", ["head"]), ("jaw", ["jaw"]), ("torso", ["head", "chest", "body"]), ("hind", ["body", "hn1", "hn2", "hn3"]), ("hind_far", ["body", "hf1", "hf2", "hf3"]),
        ("arm", ["drawn"]), ("fore", ["drawn"]), ("arm_far", ["armf"]), ("fore_far", ["armf", "foref"]), ("palm", ["hand"]), ("palm_far", ["foref", "handf"]), ("tail", ["body", *TAIL.names])))
    digits = {n: new("finger_" + n, ["hand" if n[0] == "n" else "handf", n, n + "t"]) for n in FINGERS}
    # Il busto intero dietro il braccio: la schiena a strisce, il fianco in ombra, la gola.
    body.fill(smooth_shape([(98, 78), (120, 74), (146, 84), (162, 98), (178, 116), (194, 128), (200, 150), (196, 180), (180, 204), (150, 214), (120, 206), (100, 160), (92, 110)]), YELLOW, 2.2)
    body.fill(smooth_shape([(104, 92), (128, 98), (150, 116), (170, 142), (182, 170), (176, 196), (150, 210), (120, 204), (104, 160)]), SHADE)
    body.fill(smooth_shape([(106, 110), (128, 112), (146, 134), (158, 160), (164, 186), (150, 208), (124, 206), (106, 170)]), OLIVE)
    body.fill(smooth_shape([(92, 116), (118, 104), (136, 118), (146, 146), (150, 176), (146, 206), (120, 210), (100, 192), (96, 150)]), BEIGE)
    for stripe in ([(150, 88), (158, 96), (150, 108), (144, 104)], [(166, 104), (175, 113), (166, 126), (159, 120)], [(182, 119), (192, 128), (184, 142), (176, 134)]):
        body.fill(stripe, SLATE)
    body.fill(smooth_shape([(60, 100), (84, 88), (108, 88), (116, 104), (106, 122), (84, 126), (66, 116)]), DUSK)
    joint(hn, 156, 186, 22.0, YELLOW, 2.2).fill(smooth_shape([(136, 196), (146, 176), (162, 168), (176, 180), (178, 206), (160, 214), (140, 210)]), YELLOW).fill(smooth_shape([(162, 200), (172, 184), (180, 192), (178, 212), (164, 212)]), SHADE)
    joint(hf, 98, 188, 19.0, OLIVE, 2.2).fill(smooth_shape([(84, 196), (94, 176), (108, 172), (118, 188), (114, 206), (96, 210)]), OLIVE)
    armf.fill(smooth_shape([(64, 122), (70, 110), (84, 110), (92, 126), (84, 146), (76, 160), (64, 158), (60, 142)]), SHADE, 2.0).fill(smooth_shape([(66, 124), (72, 114), (80, 114), (82, 130), (74, 150), (66, 150)]), YELLOW)
    joint(foref, 71, 149, 11.0, YELLOW, 2.0).fill(smooth_shape([(38, 160), (52, 148), (68, 142), (78, 152), (72, 168), (56, 182), (42, 184)]), YELLOW)
    for part, at, r in ((palm, NEAR, 17.0), (palmf, FAR, 16.0)):
        joint(part, *at, r, YELLOW, 0.0)
        part.fill(ellipse(*at, 11, 11), SHADE)
    for n, part in digits.items():
        joint(part, *FINGERS[n][0], 5.6, YELLOW, 0.0)
    # Dentro la bocca: si vede solo quando la mandibola scende.
    mouth = new("mouth", ["head"])
    mouth.fill(smooth_shape([(38, 94), (48, 88), (74, 90), (96, 86), (105, 92), (100, 102), (76, 108), (52, 106), (40, 101)]), (64, 26, 44)).fill(smooth_shape([(48, 100), (66, 97), (86, 98), (92, 102), (74, 106), (54, 105)]), (196, 92, 112))
    head.fill(smooth_shape([(100, 74), (114, 78), (121, 92), (116, 108), (104, 104), (98, 90)]), SHADE)
    jaw.fill(smooth_shape([(88, 92), (100, 86), (110, 90), (111, 102), (98, 110)]), BEIGE)
    tail.fill(smooth_shape([(150, 180), (172, 152), (200, 128), (222, 130), (232, 150), (216, 182), (190, 204), (164, 210)]), OLIVE, 2.2).fill(smooth_shape([(160, 196), (190, 188), (222, 160), (230, 160), (214, 184), (190, 204), (166, 208)]), DUSK)
    # Le mani, dito per dito.
    whole = clean[..., 3] > 0.5
    taken = np.zeros_like(whole)
    yellowish = ~((np.abs(clean[..., :3] - np.array(DUSK) / 255).sum(-1) < 0.3) | (np.abs(clean[..., :3] - np.array(DARK) / 255).sum(-1) < 0.22))
    for palm_, outline, names in ((palm, HAND, "n1 n2 n3 n4 n5"), (palmf, HAND_FAR, "f1 f2 f3 f4 f5")):
        zone = whole & (poly_mask(outline) > 0.5)
        center = np.array(NEAR if palm_ is palm else FAR)
        away = np.hypot(x - center[0], y - center[1])
        owner = np.stack([rig_gecko.off_line(x, y, FINGERS[n]) for n in names.split()])
        nearest = owner.argmin(0)
        for k, n in enumerate(names.split()):
            a, b = np.array(FINGERS[n][0]), np.array(FINGERS[n][2])
            way = (b - a) / np.hypot(*(b - a))
            mine = zone & (nearest == k) & (owner[k] < 9) & (((x - a[0]) * way[0] + (y - a[1]) * way[1]) > 0) & (away > 15.6)
            digits[n].keeps, digits[n].grow = True, 0.0
            digits[n].take_mask(clean, mine)
            taken |= mine
        rest = zone & ~taken
        if palm_ is palm:       # il polso lo fa il braccio rifatto
            rest &= away < 18.6
        palm_.keeps, palm_.grow = True, 0.0
        palm_.take_mask(clean, rest)
        taken |= rest
    spines = new("spines", [f"spine{k}" for k in range(1, 5)])
    spines.keeps, spines.grow = True, 0.0
    spines.take_mask(clean, spiny & whole)
    taken |= spiny & whole
    rig_cut.share(clean, [(jaw, JAW), (head, HEAD), (fore, [(156, 128), (164, 124), (176, 112), (196, 124), (196, 145), (180, 154), (168, 160), (161, 162), (158.6, 150), (156.6, 140)]), (arm, ARM), (hn, HIND), (foref, [(30, 157), (40, 146), (60, 139), (66, 146), (82, 154), (76, 176), (52, 194)]), (armf, ARM_FAR), (hf, HIND_FAR), (body, None), (tail, TAIL_SKIN)], ink_max=0.16, wide=2.0, crumb=6.0, without=taken)
    # I dischi accesi e la pupilla.
    lights = []
    for name, at, r, source in (("disc", NEAR, 15.0, palm), ("discf", FAR, 13.8, palmf)):
        part = new(name, [name])
        part.keeps, part.grow, part.exact = True, 0.0, True
        part.take_mask(clean, (poly_mask(ellipse(*at, r, r)) > 0.5) & (source.real[..., 3] > 0.5) & (clean[..., 2] > 0.45))
        lights.append(part)
    pupil = new("pupil", ["pupil"])
    dot = (poly_mask([(77.6, 68), (83.4, 68), (83.4, 79), (77.6, 79)]) > 0.5) & (clean[..., :3].max(-1) < 0.42)
    pupil.keeps, pupil.grow = True, 0.0
    pupil.take_mask(clean, dot)
    iris = rig_gecko.heal(clean, near_to(dot, 0.8), ((253, 113, 253), (190, 78, 230)), 3.0)
    for part in (head, body, hn, hf, armf, foref, tail, arm, fore, palm, palmf, spines, *digits.values()):
        if part.real is None:
            continue
        over = holes & (part.real[..., 3] > 0.5)
        part.under = np.where(over[..., None], clean, 0.0)
    head.under = np.where((near_to(dot, 0.8) & (poly_mask(ellipse(80, 73, 10, 9)) > 0.5))[..., None], iris, head.under)
    arcs = []
    for name in SPARKS:
        part = new(name, [name])
        part.keeps, part.grow, part.exact = True, 0.0, True
        part.take_mask(drawing, marks[name])
        arcs.append(part)
    src[..., :] = np.where(np.any(list(marks.values()), 0)[..., None], drawing, clean)
    tails = rig_gecko.pieces_of(TAIL, tail, [new(n, ["body", *TAIL.names]) for n, *_ in TAIL.cuts], clean, TAIL.along(x, y))
    lids = [Part("lid_near", ["lid_near"], BLOCK, INK), Part("lid_far", ["lid_far"], BLOCK, INK)]
    rig_gecko_mime.eyelids(*lids, YELLOW, SHADE)
    made = {}
    for name, size in SIZES.items():
        made[name] = Part(f"show_{name}", [name], BLOCK * 1.15 * size, INK).reach(outlined=False)
        getattr(rig_gecko_mime, name)(Small(made[name], (128, 128), CORNER, 0.0, size))
    # Il braccio vicino, rifatto intero sopra a quello del disegno: riga continua, strisce pulite, e passa davanti al muso.
    skins = dict(skin=YELLOW, shade=SHADE, dark=SLATE, block=BLOCK, line=2.2)
    lines, flesh = zip(limb("arm", "arm", SHOULDER, ELBOW, (13.0, 12.6, 11.4), under=-1.0, stripes=[(0.42, 7.0, 0.6), (0.85, 7.0, 0.62)], whole=False, **skins),
                       limb("fore", "fore", ELBOW, WRIST, (11.4, 12.4, 11.0), under=1.0, stripes=[(0.42, 6.5, 0.6), (0.8, 6.0, 0.5)], **skins))
    # La spalla: la sua riga sta dietro al corpo, e si vede solo dove sporge nell'aria.
    cap = limb("cap", "arm", SHOULDER, ELBOW, (13.0, 12.6, 11.4), **skins)[0]
    # Il pollice nasce lontano dal disco: una radice piena, ferma col palmo, lo tiene attaccato quando la mano si apre.
    root = limb("root", "hand", NEAR, FINGERS["n1"][0], (13.0, 10.0, 6.4), stripes=[], **skins)
    lines, flesh = (*lines, root[0]), (*flesh, root[1])
    # Dietro a dorso e coda: la pelle che copre la fessura quando la coda si abbassa.
    rump = Part("show_rump", ["chest", "body"], BLOCK, INK).reach(outlined=False, line=2.2)
    rump.fill(smooth_shape(RUMP), YELLOW, 2.2).fill(smooth_shape([(176, 150), (190, 156), (197, 172), (190, 190), (174, 192)]), SHADE)
    # Un filo di pelle dietro alla radice della coda, dove dito e saette lasciavano dei forellini.
    root_skin = Part("show_tail", ["body", *TAIL.names], BLOCK, INK).reach(outlined=False)
    root_skin.fill([(199, 123), (204, 123), (204, 131), (197, 131)], INK).fill([(193, 134), (206, 134), (206, 146), (193, 146)], OLIVE)
    parts = [made["push"], rump, root_skin, *reversed(tails), armf, foref, palmf, lights[1], *[digits[f"f{k}"] for k in (5, 4, 3, 2, 1)], hf, cap, body, hn, arm, fore, spines, mouth, jaw, head, pupil, *lids, made["slam"], *lines, *flesh, palm, lights[0], *[digits[f"n{k}"] for k in (5, 4, 3, 2, 1)], *arcs, made["band"], made["bolt"]]
    # La riga del braccio del disegno, rimasta sola contro la schiena: il braccio rifatto ha la sua.
    crumbs = (poly_mask([(196.5, 138.5), (202, 138.5), (202, 149), (196.5, 149)]) > 0.5) & ((src[..., :3].max(-1) < 0.3) | (body.real[..., 3] > 0.5))
    src[crumbs, 3] = 0.0
    body.real[crumbs] = 0.0
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "show_tail":
        _, a, b = TAIL.cuts[0]
        TAIL.weigh(w, a, b, ("body", 0.0, 0.12))
    elif part.name.startswith("tail"):
        _, a, b = next(c for c in TAIL.cuts if c[0] == part.name)
        TAIL.weigh(w, a, b, ("body", 0.0, 0.12) if part.name == "tail_a" else None)
    elif part.name == "show_rump":
        low = step(160, 200, y)
        w.put("body", low).put("chest", 1 - low)
    elif part.name == "torso":
        top = 1 - step(100, 132, y + 0.35 * (x - 90))
        low = step(160, 200, y)
        w.put("head", top).put("body", (1 - top) * low).put("chest", (1 - top) * (1 - low))
    elif part.name in ("hind", "hind_far"):
        w.leg(part.bones[1:], -6.0, 3.0)
        hip = (1 - step(172, 194, y)) if part.name == "hind" else (1 - step(174, 194, y)) * step(80, 98, x)
        w.w *= (1 - hip)[:, None]
        w.add("body", hip)
    elif part.name == "spines":
        for k, limit in enumerate(((0, 122.6), (122.6, 135.6), (135.6, 146), (146, 999))):
            w.put(f"spine{k + 1}", ((x >= limit[0]) & (x < limit[1])).astype(float))
    elif part.name == "fore_far":
        up = 1 - step(-5, 6, (71 - x) * 0.7 + (y - 150) * 0.7)
        w.put("armf", up).put("foref", 1 - up)
    elif part.name == "palm_far":
        up = step(50, 57, x + 0.2 * (y - 168)) * (y < 194)
        w.put("foref", up).put("handf", 1 - up)
    elif part.name.startswith("finger_"):
        n = part.name[7:]
        finger(w, "hand" if n[0] == "n" else "handf", [n, n + "t"], *FINGERS[n])


LIE = [((26, 84), "head"), ((60, 55), "head"), ((90, 54), "head"), ((60, 118), "jaw"), ((40, 110), "jaw"), ((112, 72), "head"), ((153, 88), "chest"), ((178, 118), "chest"), ((102, 150), "chest"), ((100, 190), "body"), ((122, 210), "body"), ((150, 212), "body"), ((186, 190), "body")]


def clips():
    rig_core.CELL = 5
    near = [(["n1", "n1t"], -34.0), (["n2", "n2t"], -14.0), (["n3", "n3t"], 4.0), (["n4", "n4t"], 16.0), (["n5", "n5t"], 30.0)]
    far = [(["f1", "f1t"], 34.0), (["f2", "f2t"], 16.0), (["f3", "f3t"], 0.0), (["f4", "f4t"], -12.0), (["f5", "f5t"], -30.0)]
    r = Gecko(BONES, TAIL, near=SideArm("near", "arm", "fore", "hand", near, 1, most=1.16), far=SideArm("far", "armf", "foref", "handf", far, -1, most=1.16), lie=LIE, middle=(124, 160), hip=(126, 190), shoulder=(116, 116), lag=0.022, sides=rig_gecko_mime.sides())
    return rig_gecko_mime.clips(r, SIZES)
