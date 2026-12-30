"""Ricetta della lucciola, stadio 3: una falena-vespa nera a venature arancio, con due braccia da rapace, e sotto di lei la lampada rosa con
dentro un occhio: l'esca. Si sforna con python3 tools/rig_bake.py lucciola_3."""

import numpy as np

import rig_dots
import rig_firefly
import rig_firefly_lure
import rig_float
import rig_moves
import rig_spines
from rig_core import RES, Part, ellipse, poly_mask, smooth_shape, spread, step

NAME = "lucciola_3"
PICTURE = "lucciola_3"
BLOCK = 1.0
INK = (15, 17, 2)
INK_MAX = 0.085
SPUR = 4.5
TIDY = True
FLOATS = True
BLACK, SLATE, PLUM = (15, 15, 21), (48, 45, 60), (28, 28, 39)
BROWN, PEARL, FOG = (112, 70, 21), (222, 219, 228), (104, 108, 122)
RED, ROSE, PINK = (253, 73, 84), (254, 104, 116), (253, 149, 161)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
LEGS = []

LAMP_AT = ((166, 154), (174, 250))
IRIS_AT = ((156, 218), (156, 233))
LID_AT = ((168, 203), (162, 233))
HALOS = [("ring1", 200.0, 262.0), ("ring2", 100.0, 172.0), ("ring3", 12.0, 78.0)]
BONES = [
    ("body", None, (138, 150), (138, 112)),
    ("abd", "body", (142, 136), (168, 156)),
    ("lamp", "abd", *LAMP_AT),
    *rig_firefly.bones("lamp", *LAMP_AT),
    ("glow_lit", "lamp", *LAMP_AT),
    *[(name, "lamp", (174, 200), (174, 246)) for name, *_ in HALOS],
    ("iris", "lamp", *IRIS_AT),
    *rig_firefly.bones("iris", *IRIS_AT, key="_iris"),
    *rig_firefly.bones("lamp", *LAMP_AT, key="_rim"),
    ("eyelid", "lamp", *LID_AT),
    *rig_firefly.bones("lamp", *LID_AT, key="_lid"),
    ("elyf", "body", (112, 84), (128, 5)),
    ("wingf", "body", (124, 96), (160, 40)),
    ("wing", "body", (148, 100), (238, 86)),
    ("ely", "body", (134, 96), (222, 25)),
    ("head", "body", (112, 100), (54, 100)),
    ("ear_far", "head", (70, 72), (52, 44)), ("ear_far2", "ear_far", (52, 44), (49, 8)),
    ("ear_near", "head", (95, 74), (87, 46)), ("ear_near2", "ear_near", (87, 46), (90, 9)),
    ("lid_near", "head", (92, 80), (90, 109)), ("lid_far", "head", (54, 79), (53, 101)),
    ("af1", "body", (94, 126), (58, 138)), ("af2", "af1", (58, 138), (22, 148)),
    ("an1", "body", (113, 123), (109, 152)), ("an2", "an1", (109, 152), (76, 166)),
    ("lf", "body", (126, 148), (117, 184)),
    ("lm", "body", (136, 128), (138, 182)),
    ("lh1", "body", (158, 146), (153, 168)), ("lh2", "lh1", (153, 168), (158, 187)),
    ("lb", "body", (158, 160), (172, 183)),
]
LOOSE = [("ear_near", 0.2, 170.0, 11.0), ("ear_near2", 0.4, 120.0, 9.0), ("ear_far", 0.2, 170.0, 11.0), ("ear_far2", 0.4, 120.0, 9.0),
         ("lf", 0.25, 110.0, 9.0), ("lm", 0.2, 110.0, 9.0), ("lh2", 0.25, 110.0, 9.0), ("lb", 0.2, 110.0, 9.0)]

EAR_FAR = [(39, 22), (42, 10), (50, 6), (57, 10), (60, 22), (58, 38), (63, 51), (69, 62), (67, 72), (60, 71), (52, 58), (45, 47), (41, 36)]
EAR_NEAR = [(78, 22), (84, 11), (91, 7.5), (97, 11), (100, 21), (97, 36), (93, 44), (97, 57), (99, 68), (97, 76), (91, 76), (87, 67), (84, 57), (80, 48), (79, 36)]
ELY_FAR = [(98, 58), (100, 40), (108, 20), (119, 7), (129, 1.5), (132, 20), (134, 36), (133, 52), (128, 67), (120, 76), (112, 68), (103, 66), (98, 64)]
WING_FAR = [(131, 55), (140, 45), (152, 36.5), (162, 36), (163, 43), (156, 51), (146, 60), (138, 70), (133, 80), (129, 90), (120, 86), (125, 68)]
HEAD = [(60, 68), (68, 61), (84, 60.5), (100, 64), (111, 69), (118, 77), (121, 90), (118, 104), (108, 115), (96, 121), (80, 124), (64, 122), (55, 113), (52, 103), (47, 95), (48, 84), (52, 79), (59, 75)]
ELY = [(130, 89), (133, 80), (140, 66), (150, 54), (162, 46), (172, 40), (180, 34), (192, 28), (204, 23.5), (224, 22.5), (223, 34), (216, 50), (208, 64), (200, 73), (191, 83), (178, 92), (166, 98), (142, 101), (133, 97)]
WING = [(191, 84), (204, 79), (230, 79), (241, 86), (238, 95), (228, 105), (214, 112), (200, 118), (184, 119.5), (168, 117), (157, 107), (156, 103), (167, 99), (179, 93)]
BODY = [(86, 122), (100, 118), (112, 112), (120, 98), (124, 91), (136, 98), (150, 99), (160, 107), (168, 120), (173, 134), (175, 147), (173.5, 158), (163, 164.5), (148, 164.5), (133, 161), (117, 153), (103, 144.5), (92, 138.5), (86, 131)]
ARM_FAR = [(12, 150), (14, 138), (24, 128), (34, 129), (36, 123.5), (40, 123.5), (45, 131), (60, 132), (70, 129), (78, 123), (88, 121), (92, 128), (84, 134), (72, 139.5), (58, 143), (63, 152), (60, 156), (46, 153), (39, 151), (32, 162), (28, 162), (28, 148), (20, 152), (17, 157)]
ARM = [(104, 122), (111, 116), (118, 119), (122.5, 131), (119, 141), (113, 151), (112, 161), (100, 162), (98, 173), (94, 183), (88, 183), (83, 172), (79, 163), (73, 171), (69, 177), (65, 176), (62, 160), (66, 148), (74, 142), (84, 144), (89, 141), (92, 141), (97, 149), (106, 148), (107, 138), (108, 130)]
LEG_FAR = [(110, 186), (109, 170), (113, 158), (118, 151), (124, 150), (129, 154), (124, 164), (122, 178), (119, 186)]
LEG_MID = [(127, 133), (131, 126), (138, 125), (142.5, 132), (142, 146), (141, 165), (145, 183), (132, 184), (131, 170), (131, 150)]
LEG_HIND = [(149, 153), (153, 145), (160, 143), (164.5, 148), (160, 158), (157, 168), (162, 178), (163.5, 188), (155, 189), (150, 182), (147, 170), (149, 160)]
LEG_BACK = [(158, 160), (166, 161), (173, 168), (179, 178), (177, 185), (167, 185), (162, 176), (157, 167)]
BALL = smooth_shape([(166, 148), (190, 151), (206, 163), (216, 178), (221, 197), (220, 214), (213, 231), (200, 244), (184, 251), (164, 252), (146, 246), (133, 232), (127, 214), (126, 196), (129, 180), (137, 164), (150, 152)])
EYE = [(136, 212), (140, 207), (146, 204.2), (152, 203.2), (160, 203.8), (166, 205.5), (174, 208.5), (181, 212.5), (188, 217), (192.5, 219), (190, 222.5), (184, 227), (176, 231), (168, 233.4), (158, 233.6), (148, 231), (141, 226), (137, 219)]
AROUND_EYE = [(130, 193), (142, 190), (151, 186), (158, 198), (167, 198), (172, 189), (181, 187), (180, 200), (187, 197), (192, 199), (189, 209), (197, 213), (201, 221), (196, 229), (188, 231), (187, 243), (180, 239), (172, 239), (164, 241), (161, 243.5), (155, 241), (148, 239), (137, 233), (130, 222)]


def tones():
    shades = lambda *colors: rig_firefly.ramp((8, 9, 1), *colors)
    looks = {"dim": shades((112, 28, 36), (176, 42, 54), (204, 54, 66), (222, 98, 110), (236, 150, 156), (246, 200, 200)),
             "low": shades((62, 20, 28), (104, 30, 42), (132, 40, 54), (166, 70, 84), (188, 106, 116), (208, 146, 152)),
             "dark": shades((32, 20, 26), (52, 32, 42), (68, 42, 54), (90, 62, 74), (110, 82, 94), (132, 104, 116)),
             "flash": shades((170, 30, 50), (250, 60, 84), (255, 86, 100), (255, 176, 172), (255, 232, 214), (255, 255, 250))}
    keep = lambda paint: lambda rgb: np.where(rgb.max(-1, keepdims=True) < 0.24, rgb, paint(rgb))
    return {name: keep(paint) for name, paint in looks.items()}


def trim(src, dark):
    """I pezzi neri finiscono col loro contorno: il filo di colore del vicino rimasto sull'orlo diventa nero."""
    for part in dark:
        mine = part.real[..., 3] > 0.5
        ink = mine & (src[..., :3].max(-1) < 0.16)
        edge = mine & spread(~mine, 0.8 * RES) & spread(ink, 1.1 * RES) & (src[..., :3].max(-1) > 0.2)
        src[edge, :3] = np.array(INK) / 255.0


def shell(lamp, front):
    """La lampada per i disegni di ricambio: tutta dipinta, senza i resti delle zampe che da ferma ci stanno sopra, col suo orlo vero."""
    seen, back = lamp.real, lamp.painted()
    solid = (seen[..., 3] > 0.5) | (front & (back[..., 3] > 0.5)) | ~spread(back[..., 3] <= 0.5, 6 * RES)
    legs = spread(poly_mask([(124, 146), (180, 146), (190, 170), (186, 196), (124, 194)]) > 0.5, RES)
    out = np.where(((seen[..., 3] > 0.5) & ~legs)[..., None], seen, back)
    out[..., 3] = solid
    return out


def build_parts(src):
    src[..., 3] *= ~((poly_mask([(108, 150), (114, 146), (121, 149), (119, 156), (111, 163)]) > 0.5) & (src[..., :3].min(-1) > 0.35))      # briciole dello sfondo
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    ear_far, ear = new("ear_far", ["ear_far", "ear_far2"]), new("ear_near", ["ear_near", "ear_near2"])
    ear_far.fill(smooth_shape([(58, 60), (67, 58), (75, 70), (78, 80), (70, 82), (62, 74)]), PLUM, 5.0)
    head = new("head", ["head"]).fill([(82, 64), (99, 66), (104, 70), (100, 80), (90, 80), (84, 72)], SLATE)
    head.stroke([(80, 62.8), (92, 63.4), (102, 66)], 5.4)
    ely = new("ely", ["ely"]).fill(smooth_shape([(130, 88), (135, 85), (144, 90), (146, 102), (137, 105), (130, 100)]), BLACK, 5.0)
    ely_far = new("ely_far", ["elyf"]).fill(smooth_shape([(101, 48), (112, 44), (131, 50), (128, 70), (122, 86), (112, 94), (102, 86), (99, 66)]), BLACK, 5.0)
    ely_far.stroke([(104, 60), (105, 76), (112, 88), (120, 80), (125, 68)], 2.2, BROWN)
    wing = new("wing", ["wing"]).fill(smooth_shape([(145, 103), (156, 97), (170, 90.5), (187, 85), (206, 82), (206, 94), (184, 106), (164, 112), (150, 110)]), PEARL, 5.0)
    wing_far = new("wing_far", ["wingf"]).fill(smooth_shape([(124, 72), (140, 54), (158, 40), (168, 38), (166, 52), (154, 70), (140, 88), (128, 104), (117, 104), (117, 88)]), FOG, 5.0)
    body = new("body", ["body", "abd"]).fill(smooth_shape([(84, 126), (92, 110), (108, 96), (124, 90), (144, 93), (157, 105), (166, 121), (171.5, 136), (173, 150), (170, 159), (162, 162), (148, 162), (133, 158.5), (117, 150.5), (103, 142), (92, 136), (85, 131)]), BLACK, 5.0)
    body.stroke(smooth_shape([(150, 160), (163, 162), (171.5, 156), (173, 146), (171, 156), (163, 162)]), 4.0)
    arm_far, arm = new("arm_far", ["af1", "af2"]), new("arm_near", ["an1", "an2"])
    arm_far.fill(smooth_shape([(74, 131), (80, 122), (92, 116), (102, 120), (100, 132), (88, 138), (78, 138)]), PLUM, 5.0)
    leg_far, leg_mid, leg_hind, leg_back = new("leg_far", ["lf"]), new("leg_mid", ["lm"]), new("leg_hind", ["lh1", "lh2"]), new("leg_back", ["lb"])
    leg_far.fill(smooth_shape([(114, 158), (117, 144), (126, 138), (134, 144), (130, 156), (122, 164)]), PLUM, 5.0)
    leg_back.fill(smooth_shape([(155, 166), (150, 156), (156, 149), (166, 152), (172, 164), (170, 172), (162, 174)]), PLUM, 5.0)
    lamp = new("lamp", ["lamp"]).fill(BALL, RED)
    lamp.fill(smooth_shape([(150, 160), (172, 154), (192, 160), (206, 174), (213, 192), (211, 210), (202, 222), (184, 214), (164, 204), (146, 202), (136, 196), (138, 178)]), ROSE)
    lamp.fill(smooth_shape([(152, 176), (172, 166), (192, 166), (204, 180), (208, 194), (203, 208), (194, 216), (180, 208), (164, 200), (150, 198), (146, 186)]), PINK)
    lamp.fill([(184, 178), (191, 178), (193, 181), (192.5, 185), (189, 187.5), (184, 186.5), (182.6, 182)], (255, 196, 202))
    lamp.stroke(list(BALL) + [BALL[0]], 5.0)
    lamp.fill(EYE, RED).fill([(156, 206), (174, 210), (190, 219), (176, 230), (162, 232)], (252, 87, 97))
    iris = new("iris", ["iris"]).fill(ellipse(156, 218.5, 15, 16.5), (253, 148, 157)).fill(ellipse(162, 219, 9, 15), (253, 124, 134)).fill(ellipse(166, 217, 5, 11), (253, 175, 183)).fill(ellipse(153.6, 218.5, 2.5, 16), RED)
    rim = new("rim", ["lamp"])
    eye, disc = poly_mask(EYE) > 0.5, poly_mask(ellipse(156, 218, 15.8, 17)) > 0.5
    light = src[..., 1] > 0.61
    edge = spread((poly_mask(AROUND_EYE) > 0.5) & ~eye & light, 0.8 * RES) & ~(eye & disc)
    look = edge | (eye & disc)
    order = [(rim, edge), (iris, eye & disc), (ear, EAR_NEAR), (arm, ARM), (head, HEAD), (ear_far, EAR_FAR), (leg_mid, LEG_MID), (leg_hind, LEG_HIND), (leg_back, LEG_BACK), (ely, ELY), (wing, WING), (body, BODY),
             (lamp, BALL), (wing_far, WING_FAR), (ely_far, ELY_FAR), (arm_far, ARM_FAR), (leg_far, LEG_FAR)]
    black = lambda rgb: (rgb.max(-1) < 0.1) & (rgb[..., 2] < 0.05)
    rosy = lambda c: (c[..., 0] > 0.7) & (c[..., 1] < 0.86) & (c[..., 2] > c[..., 1] - 0.02) & (c[..., 2] > 0.26) & ~look
    rig_firefly.divide(src, order, ink=black, wide=5.0, bright={"lamp": rosy}, lines={"body": 5.0, "lamp": 6.0, "rim": 0.5, "iris": 0.5},
                       limits={"rim": (AROUND_EYE, 1.0), "iris": (EYE, 1.0), "ear_near": (EAR_NEAR, 1.0), "ear_far": (EAR_FAR, 2.6), "head": (HEAD, 1.0), "ely": (ELY, 1.0), "ely_far": (ELY_FAR, 3.0), "wing": (WING, 1.0), "wing_far": (WING_FAR, 3.0), "arm_near": (ARM, 1.5), "arm_far": (ARM_FAR, 2.0),
                               "leg_mid": (LEG_MID, 1.0), "leg_hind": (LEG_HIND, 1.0), "leg_back": (LEG_BACK, 1.0), "leg_far": (LEG_FAR, 2.0), "body": (BODY, 0.2), "lamp": (BALL, 5.0)})
    rig_dots.sweep(src, [arm_far, leg_far, ely_far, wing_far, lamp, iris, rim, ear_far, body, wing, ely, leg_back, leg_hind, leg_mid, head, arm, ear])     # prima dei ricambi, che ne sono una copia
    trim(src, [ely, wing, body, leg_back, leg_hind, leg_mid, arm])
    front = np.max([p.real[..., 3] > 0.5 for p in (iris, rim, arm, leg_mid, leg_hind, leg_back, ely, wing, body)], 0)
    paints = tones()
    inside = poly_mask(ellipse(156, 218.5, 15, 16.5)) > 0.5
    lid = new("show_lid", ["eyelid"]).fill(EYE, PINK).fill([(136, 212), (152, 203), (166, 205), (182, 213), (176, 216), (160, 211), (146, 211), (138, 216)], ROSE)
    lid.stroke([(138, 218), (150, 226), (163, 228.6), (177, 227), (190, 221)], 4.6, (196, 30, 52))
    lit = new("show_lit", ["glow_lit"])
    lit.under = shell(lamp, front)
    skins = [lit, *rig_firefly.skins(new, shell(lamp, front), paints), iris, *rig_firefly.skins(new, rig_firefly.whole(iris, inside), paints, "_iris"),
             rim, *rig_firefly.skins(new, rim.real.copy(), paints, "_rim"), lid, *rig_firefly.skins(new, lid.painted(), paints, "_lid")]
    halo = new("show_halo", [name for name, *_ in HALOS])
    for _, start, end in HALOS:
        halo.stroke(ellipse(174, 200, 46, 46, 14, np.radians(start), np.radians(end)), 6.0, (150, 30, 66))
    for _, start, end in HALOS:
        halo.stroke(ellipse(174, 200, 46, 46, 14, np.radians(start + 3), np.radians(end - 3)), 3.0, (255, 128, 150))
    lids = [new("lid_near", ["lid_near"]).fill(ellipse(91.5, 95, 13.4, 14.4), SLATE).fill(ellipse(91, 104, 8, 3.6), PLUM), new("lid_far", ["lid_far"]).fill([(50, 88), (54, 80), (60, 78), (60, 101), (54, 101), (50, 96)], SLATE)]
    lids[0].stroke([(79, 98), (85, 99.4), (91.5, 99.8), (98, 99.4), (104, 98)], 4.0)
    lids[1].stroke([(50, 93), (55, 94.2), (60, 94.2)], 3.4)
    parts = [arm_far, leg_far, ely_far, wing_far, halo, lamp, *skins, ear_far, body, wing, ely, leg_back, leg_hind, leg_mid, head, *lids, arm, ear]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    elif part.name == "show_halo":
        # Ogni arco segue il suo osso: si sceglie dall'angolo attorno al centro della lampada.
        turn = np.degrees(np.arctan2(w.y - 200.0, w.x - 174.0)) % 360.0
        for name, start, end in HALOS:
            w.add(name, ((turn > start - 12) & (turn < end + 12)).astype(float))
    elif part.name == "body":
        free = step(144.0, 166.0, w.x) * step(128.0, 146.0, w.y)
        w.add("body", 1 - free).add("abd", free)
    else:
        w.chain(part.bones, 4.0)


def clips():
    made = rig_firefly_lure.clips(rig_float.Float(BONES, hip=(160, 146), shoulder=(100, 116), middle=(136, 126)))
    round_it = [((x + 2 * np.sign(x - 174), y + 2 * np.sign(y - 200)), "lamp") for x, y in BALL[::6]]
    tips = [((64, 124), "head"), ((84, 124), "head"), ((50, 98), "head"), ((90, 184), "an2"), ((68, 178), "an2"), ((62, 160), "an2"), ((30, 162), "af2"), ((14, 157), "af2"), ((62, 156), "af2"), ((112, 161), "an1"),
            ((138, 185), "lm"), ((115, 187), "lf"), ((160, 190), "lh2"), ((174, 186), "lb"), ((224, 23), "ely"), ((130, 2), "elyf"), ((130, 163), "body"), ((104, 148), "body")]
    rig_float.off_ground(made, BONES, PICTURE, room=-4.0, extra=round_it + tips)
    return rig_spines.snug(made, "lid_near", "head", 13.4, 18.0, 12.5)
