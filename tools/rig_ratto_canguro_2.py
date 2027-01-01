"""Ricetta del ratto canguro, stadio 2: seduto, con due cosce tonde come molle a spirale e la coda che si divide in due pennacchi con una zampetta in cima.
Dietro la coscia vicina c'e' il sedere intero, sotto ogni coscia la sua gamba; la coscia lontana e' tonda anche dove la copre la pancia.
Si sforna con python3 tools/rig_bake.py ratto_canguro_2."""

import numpy as np

import rig_cut
import rig_dots
import rig_hopper as h
import rig_hopper_sand
import rig_hopper_spring
import rig_moves
from rig_core import Part, aside_bones, find_line, smooth_shape, step
from rig_four import Four

NAME = "ratto_canguro_2"
PICTURE = "ratto_canguro_2"
BLOCK = 2 / 3
INK = (6, 4, 4)
INK_MAX = 0.25
ROLES = rig_moves.ROLES
FUR, SHADE, BROWN = (225, 182, 118), (178, 124, 58), (82, 57, 44)
CREAM, GREY = (238, 229, 212), (186, 170, 159)
BALL, BALL_MID, BALL_DARK = (225, 181, 114), (194, 141, 64), (158, 103, 30)
RUST, RUST_LIGHT, GOLD, YELLOW, WHITE = (150, 86, 30), (219, 144, 72), (214, 158, 64), (250, 212, 94), (236, 203, 166)

CORNER = {"geyser": (128, 220), "crown": (128, 200), "mound": (128, 200)}      # dove sta il perno di ogni effetto nel suo foglio
ASIDE = tuple(CORNER)      # i loro punti, da fermi, stanno fuori dal foglio (rig_core)
SIZES = {"geyser": 0.94, "crown": 1.28, "mound": 0.96}      # quanto e' grande nel foglio rispetto alla misura che i gesti chiamano 1

BONES = [
    ("body", None, (112, 196), (112, 160)),
    ("hips", "body", (130, 186), (150, 180)),
    ("chest", "body", (100, 166), (84, 140)),
    ("head", "chest", (84, 142), (46, 134)),
    ("snout", "head", (22, 146), (4, 146)), ("cheek", "head", (62, 152), (62, 168)), ("mouth", "head", (29, 152), (29, 162)),
    ("ear_near", "head", (70, 126), (80, 94)), ("ear_far", "head", (38, 108), (40, 90)),
    ("lid_near", "head", (46, 129), (46, 147)), ("lid_far", "head", (17, 130), (17, 139)),
    ("arn1", "chest", (90, 153), (91, 168)), ("arn2", "arn1", (91, 168), (72, 183)),
    ("arf1", "chest", (62, 160), (54, 170)), ("arf2", "arf1", (54, 170), (46, 184)),
    ("tail1", "hips", (160, 196), (192, 208)), ("tail2", "tail1", (192, 208), (222, 198)), ("tail3", "tail2", (222, 198), (233, 172)), ("tail4", "tail3", (233, 172), (226, 142)),
    ("ta1", "tail4", (222, 144), (196, 116)), ("ta2", "ta1", (196, 116), (172, 84)), ("ta3", "ta2", (172, 84), (165, 48)), ("ta4", "ta3", (165, 48), (166, 20)),
    ("tb1", "tail4", (226, 142), (218, 108)), ("tb2", "tb1", (218, 108), (211, 74)), ("tb3", "tb2", (211, 74), (217, 44)), ("tb4", "tb3", (217, 44), (226, 18)),
    ("hn1", "hips", (130, 170), (112, 203)), ("hn2", "hn1", (112, 203), (168, 228)), ("hn3", "hn2", (168, 228), (92, 247)),
    ("ham_near", "hn1", (130, 170), (130, 200)), ("frill_near", "hn2", (158, 216), (190, 219)),
    ("hipf", "body", (60, 172), (60, 160)),
    ("hf1", "hipf", (60, 172), (47, 201)), ("hf2", "hf1", (47, 201), (92, 222)), ("hf3", "hf2", (92, 222), (22, 238)),
    ("ham_far", "hf1", (60, 172), (60, 200)), ("frill_far", "hf2", (84, 214), (106, 216)),
    ("over_a2", "body", (196, 116), (172, 84)), ("over_a3", "over_a2", (172, 84), (165, 48)), ("over_a4", "over_a3", (165, 48), (166, 20)),
    ("over_b2", "body", (218, 108), (211, 74)), ("over_b3", "over_b2", (211, 74), (217, 44)), ("over_b4", "over_b3", (217, 44), (226, 18)),
    ("still", "body", (112, 196), (112, 186)), *aside_bones(CORNER, "still"),
]
LEGS = [("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
TRUNK, TAIL_A, TAIL_B = [f"tail{k}" for k in range(1, 5)], [f"ta{k}" for k in range(1, 5)], [f"tb{k}" for k in range(1, 5)]
LOOSE = [("over_a4", 0.2, 120.0, 9.0), ("over_b4", 0.2, 120.0, 9.0), ("over_a3", 0.1, 120.0, 9.0), ("over_b3", 0.1, 120.0, 9.0),
         ("ta4", 0.2, 120.0, 9.0), ("tb4", 0.2, 120.0, 9.0), ("ta3", 0.1, 120.0, 9.0), ("tb3", 0.1, 120.0, 9.0), ("ear_near", 0.2, 200.0, 13.0), ("ear_far", 0.2, 200.0, 13.0), ("frill_near", 0.3, 130.0, 9.0), ("frill_far", 0.3, 130.0, 9.0),
         ("ham_near", 0.08, 160.0, 8.0), ("ham_far", 0.08, 160.0, 8.0)]

EAR_NEAR = [(58, 101), (66, 94), (72, 88), (88, 88), (91.6, 98), (91.6, 116), (90, 122), (85, 127), (76, 130.5), (66, 131.4), (64, 127), (60.6, 124), (60.6, 114), (63.6, 112), (63.6, 106.6), (58.6, 105)]
EAR_FAR = [(22, 84), (56, 84), (56, 104), (50, 105), (40, 106.4), (34, 110), (24, 111.5)]
HEAD = [(0, 112), (24, 111.5), (34, 110), (40, 106), (56, 104), (58, 100), (92, 90), (92, 118), (88, 125), (78, 130.6), (66, 131), (65.5, 137), (73, 137.6), (79, 140), (84, 143), (87, 147), (89.6, 150), (74, 150.4), (77, 153), (81, 157), (81.8, 166), (75, 166), (74, 172), (66, 173), (57, 170), (44, 168), (28, 170), (0, 158)]
ARM = [(82, 152), (92, 149.5), (95, 155), (95.4, 163), (94.4, 169), (88, 174.5), (81, 179.5), (80.5, 185), (74, 191), (66, 190.6), (61, 185), (61, 180.5), (67, 175.5), (73.5, 173), (75.5, 166), (81, 166)]
ARM_FAR = [(40, 173), (45, 168.5), (58, 168.5), (57, 172), (53, 175), (52.6, 185), (47, 189.6), (39, 189.6), (38, 180)]
BALL_NEAR = [(121, 148.4), (139, 148.4), (146, 151.6), (153, 153), (157, 157), (161.4, 170), (163.4, 185), (162.4, 197), (158, 205), (150, 208.6), (142, 213.6), (134, 217.5), (122, 218.4), (110, 215), (102, 208), (98, 198), (96, 186), (97, 172), (101, 162), (109, 153)]
SHIN = [(134, 218), (142, 214), (150, 209), (152, 214), (152, 221), (145, 226), (138, 226.6), (132, 222)]
FRILL = [(151, 209), (157, 206.5), (165, 207), (178, 209.6), (190, 211.6), (192, 217), (192, 236), (172, 236), (163, 231), (157, 227.5), (152, 224), (151, 214)]
FOOT = [(86, 233), (114, 230), (131, 229.6), (140, 227), (145, 225.6), (152, 225), (158, 228), (163, 231), (172, 236), (172, 246), (130, 256), (86, 256)]
BALL_FAR = [(28, 164), (80, 164), (75.4, 190), (78, 198), (81.6, 203), (79, 207), (70, 211), (56, 213.6), (44, 209), (34, 202), (28, 192)]
SHIN_FAR = [(58, 214), (70, 211), (79, 207), (83, 209), (80, 216), (74, 219), (66, 219.6)]
FRILL_FAR = [(80, 212), (84, 207.4), (109, 208), (109, 230), (92, 231), (86, 227), (80, 218)]
FOOT_FAR = [(14, 221), (48, 219), (66, 218.6), (76, 218), (84, 222), (88, 228), (92, 232), (92, 238), (14, 246)]
TAIL_AREA = [(162, 182), (166, 176), (200, 150), (217, 141), (212, 132), (206, 125), (204, 117), (200, 111), (194, 104), (186, 96), (181, 88), (183, 80), (187, 76), (187, 8), (256, 8), (256, 214), (210, 226), (194, 219), (191, 211.4), (178, 209.4), (166, 207.2), (161, 204), (163, 194)]
BRANCH_A = [(140, 10), (187, 10), (187, 76), (183, 80), (181, 88), (186, 96), (194, 104), (200, 111), (204, 117), (206, 125), (212, 132), (217, 141), (208, 146), (140, 110)]


def build_parts(src):
    ink = (src[..., 3] > 0.5) & find_line(src, src[..., 3] > 0.5, INK_MAX)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False)
    tail = new("tail_b", ["hips", *TRUNK, *TAIL_B])
    h.limb(tail, [(144, 180), (158, 183), (172, 194), (190, 199), (208, 196), (220, 188), (228, 198), (216, 211), (198, 217), (180, 214), (164, 209), (150, 208), (140, 198)], RUST)
    h.limb(tail, [(200, 108), (212, 100), (214, 128), (222, 146), (214, 150), (206, 134)], GOLD, 0.0)
    branch = new("tail_a", ["tail4", *TAIL_A])
    h.limb(branch, [(176, 70), (187, 78), (193, 96), (208, 114), (222, 132), (234, 150), (230, 162), (216, 156), (202, 140), (186, 122), (172, 104)], (176, 122, 38))
    body = new("body", ["body", "hips", "chest", "head"])
    h.limb(body, [(66, 118), (80, 104), (100, 98), (120, 102), (138, 116), (150, 134), (158, 156), (162, 178), (160, 198), (150, 212), (128, 217), (104, 214), (86, 208), (76, 192), (66, 172), (62, 146)], FUR, 4.0,
           ([(60, 140), (92, 137), (106, 132), (120, 138), (112, 156), (112, 184), (124, 214), (104, 214), (86, 208), (76, 192), (64, 170)], CREAM), ([(66, 172), (92, 172), (110, 160), (112, 186), (124, 216), (104, 214), (86, 208), (76, 192)], GREY))
    head = new("head", ["head", "snout", "cheek"])
    h.limb(head, [(58, 104), (72, 98), (86, 108), (92, 124), (90, 138), (82, 148), (66, 150), (56, 130)], FUR)
    head.fill(smooth_shape([(24, 112), (38, 106), (56, 104), (56, 116), (36, 122)]), FUR)
    ear_n, ear_f = new("ear_near", ["ear_near"]), new("ear_far", ["ear_far"])
    h.limb(ear_f, [(28, 104), (52, 101), (50, 114), (40, 120), (28, 116)], FUR)
    arm = new("arm_near", ["chest", "arn1", "arn2"])
    h.limb(arm, [(80, 150), (90, 146), (97, 154), (97, 166), (90, 172), (80, 168), (77, 158)], BALL_MID)
    arm_f = new("arm_far", ["chest", "arf1", "arf2"])
    h.limb(arm_f, [(52, 160), (64, 154), (72, 162), (66, 174), (56, 180), (46, 178), (44, 170)], SHADE)
    ball = new("ball", ["ham_near"])
    h.limb(ball, [(118, 150), (138, 150), (154, 158), (161, 176), (160, 196), (148, 209), (130, 215), (112, 212), (101, 198), (98, 180), (104, 162)], BALL_MID, 3.6)
    thigh = Part("show_thigh", ["hn1"], BLOCK, INK)
    h.limb(thigh, [(118, 166), (132, 160), (144, 168), (142, 182), (128, 196), (118, 207), (109, 208), (107, 200), (112, 184)], BALL_DARK)
    shin = new("shin", ["hn2"])
    h.limb(shin, [(104, 206), (110, 199), (120, 200), (138, 208), (154, 212), (168, 222), (172, 230), (164, 237), (150, 234), (130, 226), (110, 215)], (150, 100, 46), 3.6, ([(110, 203), (120, 203), (140, 212), (158, 218), (150, 222), (128, 216)], (178, 124, 60)))
    foot = new("foot", ["hn3"])
    h.limb(foot, [(120, 234), (138, 230), (156, 222), (168, 222), (177, 229), (174, 238), (158, 243), (134, 248), (118, 248)], (160, 110, 60))
    frill = new("frill", ["frill_near"])
    frill.fill(smooth_shape([(146, 212), (156, 206), (170, 210), (172, 224), (164, 231), (150, 228)]), GOLD, 3.4).fill(smooth_shape([(152, 214), (162, 211), (170, 216), (168, 226), (158, 225)]), YELLOW)
    # La gamba lontana.
    ball_f = new("ball_far", ["ham_far"])
    h.limb(ball_f, [(50, 160), (66, 160), (80, 168), (87, 182), (85, 198), (74, 208), (58, 211), (43, 205), (35, 192), (34, 176), (40, 166)], BALL_MID, 3.6, ([(70, 164), (84, 178), (84, 198), (74, 207), (60, 210), (74, 190)], BALL_DARK))
    thigh_f = Part("show_thigh_far", ["hf1"], BLOCK, INK)
    h.limb(thigh_f, [(50, 170), (60, 163), (71, 170), (70, 182), (59, 194), (52, 204), (45, 204), (43, 198), (47, 184)], (122, 78, 26))
    shin_f = new("shin_far", ["hf2"])
    h.limb(shin_f, [(39, 204), (45, 197), (54, 199), (68, 207), (82, 209), (94, 216), (98, 224), (91, 230), (78, 227), (60, 220), (44, 212)], (140, 94, 44))
    foot_f = new("foot_far", ["hf3"])
    h.limb(foot_f, [(48, 226), (66, 222), (82, 216), (94, 216), (101, 223), (98, 231), (84, 235), (62, 239), (46, 240)], (160, 110, 60))
    frill_f = new("frill_far", ["frill_far"])
    frill_f.fill(smooth_shape([(74, 212), (84, 206), (94, 210), (96, 222), (90, 228), (78, 225)]), GOLD, 3.4)
    rig_cut.share(src, [(foot, FOOT), (ball, BALL_NEAR), (shin, SHIN), (frill, FRILL), (ear_n, EAR_NEAR), (head, HEAD), (arm, ARM), (arm_f, ARM_FAR), (foot_f, FOOT_FAR), (ball_f, BALL_FAR), (shin_f, SHIN_FAR), (frill_f, FRILL_FAR), (body, None), (tail, TAIL_AREA), (branch, BRANCH_A), (ear_f, EAR_FAR)], INK_MAX, 3.9)
    # Le mani della coda che passano davanti: una copia, che si accende solo quando gli coprono gli occhi o gli cadono sul petto.
    over_a, over_b = (h.double(n, bones, piece, BLOCK, (1.0, 1.0, 1.0)) for n, bones, piece in (("over_a", ["over_a2", "over_a3", "over_a4"], branch), ("over_b", ["over_b2", "over_b3", "over_b4"], tail)))
    ys, xs = np.mgrid[0:768, 0:768] / 3.0
    over_a.under[ys > 98] = 0.0
    over_b.under[ys > 90] = 0.0
    # Le scaglie di sfondo rimaste sopra al piede lontano spariscono.
    crumb = (foot_f.real[..., 3] > 0.5) & (xs < 67) & (ys < 219.4)
    foot_f.real[crumb] = 0.0
    lid = Part("lid_near", ["lid_near"], BLOCK, INK).fill(smooth_shape([(38, 134), (46, 129), (54, 128), (57, 136), (54, 142), (48, 146.6), (40, 145), (37, 139)]), (160, 112, 70)).stroke([(38.6, 138.4), (46, 139.8), (55, 138.4)], 2.7)
    lid_f = Part("lid_far", ["lid_far"], BLOCK, INK).fill(h.disc(16.6, 134, 4.8, 0.8), (150, 104, 64)).stroke([(13.4, 134.6), (20, 134.4)], 2.2)
    mouth = Part("show_mouth", ["mouth"], BLOCK, INK).fill(smooth_shape([(19, 154), (27, 151.6), (36, 151.6), (35, 159), (29, 163.6), (22, 161)]), (92, 26, 28)).fill(smooth_shape([(24, 159.6), (30, 157.4), (34, 158.8), (30, 162.4), (26, 161.8)]), (226, 116, 110)).fill([(21, 153.6), (25, 152.4), (23.4, 157)], (250, 246, 236))
    effects = {n: getattr(rig_hopper_sand, n)(Part(f"show_{n}", [n], 1.0, INK), CORNER[n]) for n in CORNER}
    parts = [effects["crown"], branch, tail, thigh_f, frill_f, shin_f, ball_f, foot_f, ear_f, arm_f, body, thigh, frill, shin, ball, foot, arm, head, lid_f, lid, mouth, ear_n, over_a, over_b, effects["geyser"], effects["mound"]]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        # Curvo: in alto davanti il petto, in basso dietro il bacino.
        along = (x - 84) * 0.55 + (y - 140) * 0.75
        back, front, neck = step(34, 62, along), step(30, 4, along), step(78, 62, x) * step(176, 150, y)
        w.put("hips", back).put("head", front * neck * 0.6).put("chest", front * (1 - neck * 0.6)).put("body", np.maximum(1 - back - front, 0.0))
    elif part.name == "tail_b":
        w.chain([*TRUNK, *TAIL_B], 6.0)
        root = step(176, 160, x) * step(150, 170, y)
        w.w *= (1 - root)[:, None]
        w.add("hips", root)
    elif part.name == "tail_a":
        w.chain(["tail4", *TAIL_A], 6.0)
    elif part.name.startswith("show_over"):
        w.chain(part.bones, 6.0)
    elif part.name == "head":
        nose = step(26, 14, x) * step(128, 138, y)
        puff = 0.9 * step(1.0, 0.35, np.hypot((x - 60) / 30.0, (y - 156) / 16.0)) * (1 - nose)
        w.put("snout", nose).put("cheek", puff).put("head", 1 - nose - puff)
    elif part.name.startswith("arm"):
        root, up, low = part.bones
        top, elbow = (step(158, 149, y), step(164, 173, y)) if part.name == "arm_near" else (step(164, 156, y), step(168, 176, y))
        w.put(root, top).put(up, (1 - top) * (1 - elbow)).put(low, (1 - top) * elbow)


# I punti che possono toccare terra, ognuno col suo osso (la coda e i piedi ci pensano da soli).
EDGE = [((4, 146), "head"), ((8, 156), "head"), ((30, 168), "head"), ((40, 86), "ear_far"), ((78, 90), "ear_near"), ((91, 110), "ear_near"), ((82, 206), "body"), ((104, 216), "body"), ((130, 228), "hips"), ((152, 214), "hips"),
        ((100, 96), "chest"), ((125, 104), "body"), ((148, 128), "hips"), ((160, 156), "hips"), ((163, 190), "hips"), ((60, 212), "hipf"), ((45, 188), "arf2"), ((70, 190), "arn2")]


# Quanto resta grande la coda nei gesti in cui non lo regge da terra: intera frusterebbe a ogni mossa.
CALM = {"soffia": 0.7, "incita": 0.7, "colpito": 0.6, "balza": 0.6, "esulta": 0.7, "sussulta": 0.7, "chiama": 0.75}


def clips():
    four = Four(BONES, hip=(130, 172), shoulder=(84, 160), middle=(112, 176))
    trunk = h.Tail(BONES, TRUNK, rig_hopper_spring.TRUNK, high=[11, 13, 15, 23])
    up = ("body", "hips", *TRUNK)
    a = h.Tail(BONES, TAIL_A, rig_hopper_spring.BRANCH, up=up, high=[17, 20, 20, 18])
    b = h.Tail(BONES, TAIL_B, rig_hopper_spring.BRANCH, up=up, high=[33, 38, 26, 19])
    feet = {"hn": h.Foot((168, 228), (94, 250), (166, 243)), "hf": h.Foot((92, 222), (22, 241), (90, 234))}
    return rig_hopper_spring.clips(h.Hopper(four, BONES, {"trunk": trunk, "ta": a, "tb": b}, feet, CALM), BONES, EDGE, SIZES)
