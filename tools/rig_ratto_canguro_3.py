"""Ricetta del ratto canguro, stadio 3: in piedi, le cosce coi disegni a spirale, i ventagli di pelo arancio alle caviglie, i baffoni bianchi e due code
a strisce con la mano artigliata. Le due code nascono dallo stesso tronco; quella chiara passa davanti. Lo stinco esce da dentro la coscia
e finisce a punta nel ventaglio. Si sforna con python3 tools/rig_bake.py ratto_canguro_3."""

import numpy as np

import rig_cut
import rig_dots
import rig_hopper as h
import rig_hopper_fighter
import rig_hopper_sand
import rig_moves
from rig_core import Part, aside_bones, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "ratto_canguro_3"
PICTURE = "ratto_canguro_3"
BLOCK = 1 / 3
INK = (10, 7, 6)
INK_MAX = 0.25
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
FUR, SHADE, DEEP = (234, 205, 150), (197, 145, 78), (166, 110, 58)
CREAM, GREY, WHITE = (244, 234, 222), (212, 180, 148), (250, 244, 238)
RUST, SKIN, STRIPE, FAN, FAN_DARK = (166, 96, 54), (226, 168, 116), (106, 60, 40), (252, 200, 88), (226, 142, 20)

CORNER = {"arc": (140, 128), "drill": (128, 235), "whirl": (80, 128), "crown": (128, 200), "ridge": (128, 200)}      # dove sta il perno di ogni effetto nel suo foglio
ASIDE = tuple(CORNER)      # i loro punti, da fermi, stanno fuori dal foglio (rig_core)
SIZES = {"arc": 0.95, "drill": 1.2, "whirl": 1.12, "crown": 1.28, "ridge": 0.84}      # quanto e' grande nel foglio rispetto alla misura che i gesti chiamano 1

BONES = [
    ("body", None, (106, 140), (92, 112)),
    ("hips", "body", (118, 142), (140, 140)),
    ("chest", "body", (86, 114), (68, 92)),
    ("head", "chest", (60, 92), (34, 84)),
    ("mouth", "head", (24, 94), (24, 102)), ("ear_near", "head", (52, 78), (53, 62)), ("ear_far", "head", (43, 66), (43, 55)), ("horn", "head", (56, 62), (80, 54)),
    ("whisk_up", "head", (42, 90), (100, 64)), ("whisk_low", "head", (40, 97), (68, 104)),
    ("lid_near", "head", (36, 79), (36, 89)),
    ("arn1", "chest", (77, 91), (101, 91)), ("arn2", "arn1", (101, 91), (118, 104)),
    ("arf1", "chest", (50, 107), (38, 119)), ("arf2", "arf1", (38, 119), (33, 135)),
    ("tail1", "hips", (142, 140), (172, 143)), ("tail2", "tail1", (172, 143), (200, 137)),
    ("ta1", "tail2", (200, 137), (214, 114)), ("ta2", "ta1", (214, 114), (206, 86)), ("ta3", "ta2", (206, 86), (172, 64)), ("ta4", "ta3", (172, 64), (138, 40)), ("ta5", "ta4", (138, 40), (144, 8)),
    ("tb1", "tail2", (200, 137), (230, 118)), ("tb2", "tb1", (230, 118), (238, 88)), ("tb3", "tb2", (238, 88), (220, 56)), ("tb4", "tb3", (220, 56), (184, 34)), ("tb5", "tb4", (184, 34), (188, 10)),
    ("hn1", "hips", (122, 138), (102, 166)), ("hn2", "hn1", (102, 166), (158, 212)), ("hn3", "hn2", (158, 212), (122, 247)),
    ("ham_near", "hn1", (122, 138), (106, 166)), ("fan_near", "hn2", (158, 212), (188, 192)),
    ("hipf", "body", (76, 138), (76, 124)),
    ("hf1", "hipf", (76, 138), (44, 168)), ("hf2", "hf1", (44, 168), (60, 203)), ("hf3", "hf2", (60, 203), (18, 232)),
    ("ham_far", "hf1", (76, 138), (50, 162)), ("fan_far", "hf2", (60, 203), (90, 196)),
    ("still", "body", (106, 140), (106, 130)), *aside_bones(CORNER, "still"),
]
LEGS = [("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
TRUNK, TAIL_A, TAIL_B = ["tail1", "tail2"], [f"ta{k}" for k in range(1, 6)], [f"tb{k}" for k in range(1, 6)]
LOOSE = [("ta5", 0.2, 120.0, 9.0), ("tb5", 0.2, 120.0, 9.0), ("ta4", 0.1, 120.0, 9.0), ("tb4", 0.1, 120.0, 9.0), ("whisk_up", 0.35, 90.0, 8.0), ("whisk_low", 0.4, 90.0, 8.0), ("ear_near", 0.15, 200.0, 13.0), ("ear_far", 0.15, 200.0, 13.0),
         ("fan_near", 0.12, 130.0, 9.0), ("fan_far", 0.12, 130.0, 9.0)]

EAR_NEAR = [(46, 64), (50, 60.4), (57, 60.8), (60, 66), (60, 72), (57, 77.4), (51, 79), (46.4, 77), (44, 72), (44.4, 66)]
EAR_FAR = [(30, 50), (49, 50), (50, 60), (46, 65.6), (39, 66.3), (32, 67)]
HORN = [(51, 60), (57, 50), (66, 46), (86, 46), (86, 60), (66, 61), (61, 63), (57, 60.6)]
WHISK_UP = [(33, 90), (39, 87.6), (45, 86), (52, 80.6), (61, 77.4), (66.5, 72.6), (72, 68), (84, 56), (108, 56), (108, 69), (88, 71), (81, 72.6), (92, 71), (92, 82.5), (80, 81.6), (74, 85), (66, 91), (56, 95.6), (47, 96.2), (40, 95), (34, 92.4)]
WHISK_LOW = [(31, 92), (34, 92.4), (40, 95.4), (47, 97.8), (53, 99.4), (63, 101.4), (71, 105), (69, 106.4), (60, 105.4), (45, 104.6), (40, 101.4), (34, 98)]
HEAD = [(0, 56), (32, 67), (39, 66.3), (46, 65.6), (52, 60), (61, 63), (68, 68), (66.5, 72.6), (61, 77.4), (52, 80.6), (45, 86), (39, 87.6), (33, 90), (31, 92), (34, 98), (38, 101), (20, 104), (0, 100)]
ARM = [(73.4, 85.4), (80, 81.4), (84, 74), (104, 80), (126, 94), (128, 112), (118, 112), (106, 107), (103, 104), (102, 97.4), (99, 94.6), (90, 93.2), (82, 94.2), (76, 97.4), (73, 99), (71, 96), (70.6, 90)]
ARM_FAR = [(42, 103), (45, 105), (50.6, 112.4), (55, 115.6), (52, 118), (44, 121), (41.4, 124), (41.6, 135), (33, 140), (22, 140), (22, 128), (32, 112)]
THIGH = [(88, 137), (92, 128), (99, 121), (106, 118), (114, 116.6), (122, 118.4), (131, 124), (139, 130), (144, 138), (147, 146), (147.8, 160), (143, 167.6), (136, 175), (127, 181.6), (118, 187), (110, 184), (100, 176), (90, 161), (87.2, 148)]
SHANK = [(147.8, 160), (158, 168), (161, 177), (161.4, 192), (162, 205), (160, 211), (157, 213.6), (154, 211), (149, 203), (143, 194), (137, 188), (118, 187), (127, 181.6), (136, 175), (143, 167.6)]
FAN_NEAR = [(161, 177), (164, 166), (172, 158), (200, 154), (218, 180), (218, 204), (208, 228), (186, 238), (172, 237), (166, 229.4), (160, 223), (157, 221), (153, 225.4), (146, 229), (138, 230.4), (128, 230), (118, 214), (124, 198), (130, 188), (137, 188), (143, 194), (149, 203), (154, 211), (157, 213.6), (160, 211), (162, 205), (161.4, 192)]
FOOT = [(110, 232), (128, 230), (138, 230.4), (146, 229), (153, 225.4), (157, 221), (160, 223), (166, 229.4), (172, 237), (160, 248), (140, 256), (110, 256)]
THIGH_FAR = [(28, 134), (42, 126), (60, 121), (64, 126), (67, 138), (73, 150), (82, 157.4), (89, 159), (84, 164), (76, 168), (69, 168), (62, 167.6), (58, 170), (50, 182), (40, 180), (30, 168)]
SHANK_FAR = [(58, 170), (62, 167.6), (69, 168), (75, 167.4), (78, 174), (81, 180), (78, 188), (70, 195), (62, 202), (58.6, 203), (60, 194), (61.6, 188), (56, 183.6), (50, 182)]
FAN_FAR = [(81, 180), (84, 172), (92, 166), (100, 172), (112, 178), (116, 192), (112, 208), (102, 224), (88, 230), (68, 232), (60, 226), (57, 221), (54.4, 214), (46, 214.4), (38, 218), (26, 214), (22, 200), (28, 186), (44, 181), (56, 183.6), (61.6, 188), (60, 194), (58.6, 203), (62, 202), (70, 195), (78, 188)]
FOOT_FAR = [(6, 214), (28, 212), (38, 217), (46, 214.4), (54.4, 213), (57, 221), (60, 226), (50, 230), (20, 242), (6, 242)]
TAIL_A_AREA = [(110, 0), (160, 0), (164, 30), (174, 44), (180, 53), (189, 66), (199, 75), (204, 79), (209, 85), (217, 90), (219.6, 95), (219.6, 108), (216.4, 118), (208, 127), (199, 126.6), (190, 90), (150, 86), (110, 60)]
TAIL_AREA = [(138, 127), (150, 130), (196, 125), (199, 126.6), (208, 127), (216.4, 118), (219.6, 108), (219.6, 95), (217, 90), (209, 85), (204, 79), (199, 75), (189, 66), (180, 53), (174, 44), (164, 30), (160, 0), (256, 0), (256, 160), (148.4, 160), (147, 146), (144, 138)]


def clear(src, *spots):
    """Il bianco dello sfondo rimasto chiuso fra le parti."""
    rgb = src[..., :3]
    pale = (rgb.min(-1) > 0.62) & (rgb.max(-1) - rgb.min(-1) < 0.1)
    for spot in spots:
        src[(poly_mask(spot) > 0.5) & pale] = 0.0


def build_parts(src):
    clear(src, [(104, 102), (120, 104), (124, 116), (108, 112)], [(33, 131), (41, 131), (41, 142), (33, 142)], [(134, 186), (142, 186), (142, 194), (134, 194)], [(76, 70), (84, 70), (84, 76), (76, 76)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    tail = new("tail_b", ["hips", *TRUNK, *TAIL_B])
    h.limb(tail, [(126, 134), (140, 130), (158, 137), (158, 149), (142, 149.6), (128, 147)], RUST, 3.4)
    branch = new("tail_a", ["tail2", *TAIL_A])
    h.limb(branch, [(204, 96), (218, 90), (222, 104), (218, 122), (206, 136), (188, 142), (180, 138), (190, 128), (202, 118)], SHADE, 3.4)
    body = new("body", ["body", "hips", "chest", "head"])
    h.limb(body, [(40, 96), (54, 84), (72, 80), (90, 84), (108, 100), (126, 114), (140, 127), (147, 142), (146, 158), (134, 168), (116, 171), (98, 168), (84, 160), (72, 148), (65, 128), (56, 114), (46, 107)], FUR, 3.4,
           ([(44, 104), (66, 100), (84, 106), (93, 122), (92, 142), (98, 168), (84, 160), (72, 148), (65, 128), (56, 114)], CREAM), ([(44, 100), (72, 100), (80, 106), (72, 118), (60, 118)], GREY))
    head = new("head", ["head"])
    h.limb(head, [(28, 90), (40, 76), (56, 66), (68, 70), (70, 80), (62, 92), (50, 99), (36, 99)], FUR, 3.4)
    ear_f, horn = new("ear_far", ["ear_far"]), new("horn", ["horn"])
    h.limb(ear_f, [(36, 64), (48, 62), (48, 72), (42, 75), (36, 72)], SHADE, 0.0)
    h.limb(horn, [(48, 62), (58, 56), (64, 60), (60, 70), (50, 70)], (200, 130, 84), 0.0)
    ear_n = new("ear_near", ["ear_near"])
    up, low = new("whisk_up", ["whisk_up"]), new("whisk_low", ["whisk_low"])
    arm = new("arm_near", ["chest", "arn1", "arn2"])
    h.limb(arm, [(64, 88), (74, 82), (86, 84), (88, 92), (78, 99), (68, 99)], FUR, 3.4)
    arm_f = new("arm_far", ["chest", "arf1", "arf2"])
    h.limb(arm_f, [(40, 106), (48, 99), (58, 104), (60, 113), (52, 119), (43, 116)], DEEP, 3.4)
    ham = new("thigh", ["ham_near"])
    h.limb(ham, [(92, 132), (105, 120), (121, 120), (136, 130), (144, 143), (145, 158), (137, 172), (124, 181), (108, 178), (95, 166), (89.6, 149)], (232, 200, 146), 3.4)
    shank = new("shank", ["hn2"])
    h.limb(shank, [(96, 160), (106, 154), (120, 158), (140, 163), (153, 171), (159, 188), (160, 208), (156, 212), (149, 201), (138, 189), (120, 181), (103, 175), (95, 168)], SHADE, 3.4)
    line = Part("show_knee", ["ham_near"], BLOCK, INK).reach(outlined=False)
    h.Brush(line, (0, 0), 1.0).stroke([(121, 184), (128, 180), (136, 174), (143, 166.6), (147, 159)], 2.0)
    foot = new("foot", ["hn3"])
    h.limb(foot, [(134, 240), (142, 231), (150, 219), (153, 208), (162, 207), (169, 219), (169, 233), (159, 242), (145, 247)], (190, 128, 82), 3.4)
    fan = new("fan", ["fan_near"])
    h.limb(fan, [(145, 200), (157, 191), (167, 199), (166, 214), (150, 214)], FAN, 0.0)
    ham_f = new("thigh_far", ["ham_far"])
    h.limb(ham_f, [(44, 128), (60, 122), (74, 126), (86, 138), (90, 152), (82, 166), (66, 173), (50, 179), (39, 173), (33, 154), (36, 138)], (196, 144, 76), 3.4)
    # Con la gamba tesa il ginocchio si allontana dalla coscia: questo pezzo, nascosto dietro, si allunga con l'osso e riempie il vuoto.
    knee_f = Part("show_knee_far", ["hf1"], BLOCK, INK).reach(outlined=False)
    h.limb(knee_f, [(60, 136), (76, 144), (74, 158), (62, 172), (50, 180), (38, 177), (36, 166), (44, 152)], (180, 128, 66), 3.4)
    shank_f = new("shank_far", ["hf2"])
    h.limb(shank_f, [(38, 166), (48, 160), (64, 163), (76, 170), (81, 181), (73, 193), (62, 203), (57, 202), (58, 191), (50, 184), (40, 176)], DEEP, 3.4)
    foot_f = new("foot_far", ["hf3"])
    h.limb(foot_f, [(34, 222), (44, 214), (51, 206), (55, 198), (63, 198), (69, 210), (67, 220), (55, 229), (40, 233)], (180, 118, 74), 3.4)
    fan_f = new("fan_far", ["fan_far"])
    h.limb(fan_f, [(48, 190), (58, 183), (67, 193), (67, 206), (52, 207)], (240, 170, 50), 0.0)
    rig_cut.share(src, [(up, WHISK_UP), (low, WHISK_LOW), (ear_n, EAR_NEAR), (head, HEAD), (arm, ARM), (shank, SHANK), (fan, FAN_NEAR), (foot, FOOT), (ham, THIGH), (body, None), (arm_f, ARM_FAR),
                        (ham_f, THIGH_FAR), (shank_f, SHANK_FAR), (fan_f, FAN_FAR), (foot_f, FOOT_FAR), (tail, TAIL_AREA), (branch, TAIL_A_AREA), (ear_f, EAR_FAR), (horn, HORN)], INK_MAX, 3.4)
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill(smooth_shape([(28, 84), (32, 80), (40, 78), (44, 79.4), (42, 85), (37, 88.8), (31, 88.4)]), (222, 186, 128)).stroke([(28.6, 86), (35, 87.4), (42, 84)], 1.9)
    mouth = Part("show_mouth", ["mouth"], BLOCK, INK).fill(smooth_shape([(17, 94), (24, 92), (33, 95), (33, 101), (27, 105.4), (20, 102)]), (92, 26, 28)).fill(smooth_shape([(22, 101), (28, 99), (32, 101), (27, 104.4)]), (226, 116, 110)).fill([(19, 93.6), (25, 93), (23, 98), (20.6, 97)], (252, 248, 240)).stroke([(17, 94), (20, 102), (27, 105.4), (33, 101), (33, 95)], 2.4)
    sand = rig_hopper_sand
    paint = {"arc": sand.crescent, "drill": sand.funnel, "whirl": sand.whirl, "crown": sand.crown, "ridge": sand.low_wave}
    effects = {n: draw(Part(f"show_{n}", [n], 1.0, INK), CORNER[n]) for n, draw in paint.items()}
    parts = [effects["crown"], effects["arc"], branch, tail, knee_f, shank_f, ham_f, foot_f, fan_f, h.double("shank_tip", ["hf2"], shank_f, BLOCK, (1.0, 1.0, 1.0)), arm_f, body, shank, ham, line, foot, fan, h.double("shank_end", ["hn2"], shank, BLOCK, (1.0, 1.0, 1.0)), ear_f, horn, head, ear_n, lid, mouth, low, up, arm,
             effects["ridge"], effects["whirl"], effects["drill"]]
    # Lo stinco esce da dietro la coscia, ma la sua punta sta davanti al ventaglio: solo quella e' ricalcata davanti.
    ys = np.mgrid[0:768, 0:768][0] / 3.0
    for part in parts:
        if part.name == "show_shank_end":
            part.under[ys < 190] = 0.0
        elif part.name == "show_shank_tip":
            part.under[ys < 186] = 0.0
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        along = (x - 84) * 0.75 + (y - 112) * 0.66      # dalle spalle (0) al bacino
        back, front, neck = step(22, 46, along), step(18, -6, along), step(66, 48, x)
        w.put("hips", back).put("head", front * neck * 0.6).put("chest", front * (1 - neck * 0.6)).put("body", np.maximum(1 - back - front, 0.0))
    elif part.name == "tail_b":
        w.chain([*TRUNK, *TAIL_B], 6.0)
        root = step(154, 142, x) * step(110, 126, y)
        w.w *= (1 - root)[:, None]
        w.add("hips", root)
    elif part.name == "tail_a":
        w.chain(["tail2", *TAIL_A], 6.0)
    elif part.name.startswith("arm"):
        root, up, low = part.bones
        top, elbow = (step(86, 76, x), step(97, 107, x)) if part.name == "arm_near" else (step(116, 105, y), step(116, 124, y))
        w.put(root, top).put(up, (1 - top) * (1 - elbow)).put(low, (1 - top) * elbow)


# I punti che possono toccare terra, ognuno col suo osso (le code e i piedi ci pensano da soli).
EDGE = [((12, 88), "head"), ((22, 101), "head"), ((40, 102), "head"), ((43, 54), "ear_far"), ((53, 60), "ear_near"), ((80, 50), "head"), ((104, 62), "head"), ((60, 120), "chest"), ((74, 150), "body"), ((92, 80), "chest"), ((112, 104), "body"),
        ((98, 172), "hips"), ((122, 184), "hips"), ((148, 146), "hips"), ((138, 126), "hips"), ((122, 106), "arn2"), ((32, 139), "arf2")]


# Quanto resta grande la coda nei gesti in cui non lo regge da terra: intera frusterebbe a ogni mossa.
CALM = {"soffia": 0.7, "incita": 0.7, "colpito": 0.6, "balza": 0.6, "esulta": 0.7, "sussulta": 0.7, "trionfa": 0.75, "posa": 0.75}


def clips():
    four = Four(BONES, hip=(118, 142), shoulder=(66, 100), middle=(100, 128))
    trunk = h.Tail(BONES, TRUNK, rig_hopper_fighter.TRUNK, high=[11, 11])
    up = ("body", "hips", *TRUNK)
    a = h.Tail(BONES, TAIL_A, rig_hopper_fighter.BRANCH, up=up, high=[12, 13, 16, 18, 16])
    b = h.Tail(BONES, TAIL_B, rig_hopper_fighter.BRANCH, up=up, high=[14, 15, 17, 18, 16])
    feet = {"hn": h.Foot((158, 212), (121, 250), (162, 238)), "hf": h.Foot((60, 203), (14, 234), (58, 227))}
    return rig_hopper_fighter.clips(h.Hopper(four, BONES, {"trunk": trunk, "ta": a, "tb": b}, feet, CALM), BONES, EDGE, SIZES)
