"""Ricetta del granchio scultore, stadio 3: la montagna. Un guscio di arenaria grande come una collina, sei zampe a zoccolo e due falci segnate di
rosso, una per parte, che si guardano. Le braccia sono a coppe, una dentro l'altra: ogni segmento gira nella sua. Le falci si chiudono sul dito
scuro, che sta dietro la lama. Si sforna con python3 tools/rig_bake.py granchio_3."""

import numpy as np

import rig_bug
import rig_crab as crab
import rig_dots
import rig_wasp
from rig_ant import Shell
from rig_core import Part, aside_bones, ellipse, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "granchio_3"
PICTURE = "granchio_3"
BLOCK = 1.0
INK = (12, 9, 8)
INK_MAX = 0.15
SPUR = 9.0
TIDY = True
CRUMBS = 5
SAND, PALE, OCHRE, UMBER, DEEP, SEAM = (206, 150, 58), (232, 190, 116), (176, 118, 46), (120, 76, 38), (84, 54, 30), (58, 38, 24)
CREAM, RUST, SHADE = (232, 202, 146), (190, 98, 62), (110, 68, 38)
BLACK = ((38, 32, 30), (66, 53, 49), (112, 92, 84))
HOOF = ((44, 35, 33), (66, 53, 49), (98, 80, 74))
NIGHT = ((22, 19, 18), (30, 26, 25), (42, 36, 34))
BELLY = (186, 170, 142)
STALK = ((92, 48, 40), (134, 78, 66), (168, 108, 92))
AMBER = (240, 146, 22)
ROLES = rig_bug.ROLES
FLOOR = 252.0

SANDS = {"orb": (50, 44), "puff": (160, 56)}      # dove sta il perno di ogni effetto nel foglio, dipinto alla sua misura vera
ASIDE = tuple(SANDS)      # da fermi stanno di lato, fuori dal foglio (rig_core)
BONES = [
    ("body", None, (140, 190), (140, 110)),
    ("shell", "body", (166, 178), (150, 60)),
    ("head", "body", (120, 166), (84, 160)),
    ("jaw", "head", (92, 168), (88, 184)),
    ("eye_near", "head", (97, 154), (95.4, 134)), ("ball_near", "eye_near", (95.4, 133), (96, 121)),
    ("eye_far", "head", (77, 159), (70, 142)), ("ball_far", "eye_far", (70, 141), (68.6, 129)),
    ("pupil_near", "ball_near", (96, 127.4), (100, 127.4)), ("pupil_far", "ball_far", (68, 135), (72, 135)),
    ("lid_near", "ball_near", (96, 119.4), (96, 134)), ("lid_far", "ball_far", (69, 128), (69, 142)),
    ("an0", "body", (160, 172), (181, 156)), ("an1", "an0", (181, 156), (204, 131)), ("an2", "an1", (204, 131), (208, 100)), ("an3", "an2", (208, 100), (180, 14)),
    ("nip_near", "an3", (189, 80), (128, 54)),
    ("af0", "body", (92, 182), (76, 182)), ("af1", "af0", (76, 182), (42, 173)), ("af2", "af1", (42, 173), (27, 153)), ("af3", "af2", (27, 153), (62, 64)),
    ("nip_far", "af3", (32, 119), (61, 86)),
    ("fn1", "body", (168, 189), (190, 200)), ("fn2", "fn1", (190, 200), (191, 222)), ("fn3", "fn2", (191, 222), (170, 252)),
    ("mn1", "body", (199, 186), (218, 197)), ("mn2", "mn1", (218, 197), (226, 219)), ("mn3", "mn2", (226, 219), (208, 250)),
    ("hn1", "body", (213, 188), (236, 199)), ("hn2", "hn1", (236, 199), (246, 220)), ("hn3", "hn2", (246, 220), (233, 250)),
    ("ff1", "body", (82, 203), (57, 206)), ("ff2", "ff1", (57, 206), (42, 223)), ("ff3", "ff2", (42, 223), (41, 252)),
    ("mf1", "body", (92, 202), (74, 206)), ("mf2", "mf1", (74, 206), (64, 220)), ("mf3", "mf2", (64, 220), (68, 250)),
    ("hf1", "body", (118, 202), (102, 208)), ("hf2", "hf1", (102, 208), (98, 222)), ("hf3", "hf2", (98, 222), (110, 246)),
    *aside_bones(SANDS),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("mn1", "mn2", "mn3", 1), ("hn1", "hn2", "hn3", 1), ("ff1", "ff2", "ff3", -1), ("mf1", "mf2", "mf3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ball_near", 0.24, 120.0, 8.0), ("ball_far", 0.24, 110.0, 8.0)]

EYE_NEAR = [(88, 126), (89, 121), (95, 119), (101.6, 120), (102.4, 128), (101, 131.6), (100, 138), (99, 146), (100, 152), (101, 155), (99, 157), (95, 156), (92, 150), (91, 140), (91.6, 131.6)]
EYE_FAR = [(62.6, 134), (63, 129), (70, 128), (75, 131), (75, 138), (73.8, 141), (75, 147), (77.6, 152), (80, 156), (79.4, 161), (75, 161), (71.6, 156), (69, 149), (66.4, 141), (62.6, 139)]
PUPIL_NEAR = [(94.4, 125.4), (97.8, 125.4), (97.8, 129.2), (94.4, 129.2)]
PUPIL_FAR = [(65.8, 133.6), (70.4, 133.6), (70.4, 136.4), (65.8, 136.4)]
PALM_NEAR = [(116, 38), (120, 26), (130, 11), (164, 8), (196, 14), (214, 26), (225.6, 60), (228, 79), (227, 89), (223.6, 96), (219, 103), (212, 105), (203.6, 104), (196, 100.6), (195.4, 91.4), (188, 90.4), (181.6, 84), (176.4, 76), (173, 68), (171.4, 62.6), (171.4, 50), (168, 42.4), (158, 34.4), (144, 31.4), (128, 33.4), (122, 38)]
NIP_NEAR = [(123, 50), (128, 50), (133, 57), (142, 66), (155, 69), (168, 66), (172, 62), (173, 68), (176.4, 76), (181.6, 84), (188, 91), (187, 93), (176, 92), (160, 90), (146, 89), (138, 82), (130, 74), (126, 66)]
A2 = [(189, 99), (196, 100.6), (203.6, 104), (212, 105), (219, 103), (223, 97), (227, 101.6), (224.6, 109), (223, 114), (220, 121), (216.4, 129), (209, 137), (203, 141.4), (194, 138), (186, 131), (185.6, 124), (188, 112)]
A1 = [(176, 132), (180, 124), (185.6, 123.6), (186, 131), (194, 138), (203, 141.4), (211, 135), (213, 146), (206, 153), (198, 160), (190, 166), (180, 168), (172, 164), (168, 157), (168, 150), (172, 143)]
A0 = [(164, 143.6), (172, 143), (168, 150), (168, 157), (172, 164), (180, 168), (190, 166), (194.6, 162), (195, 170), (188, 175.6), (174, 181), (163, 182), (157, 176), (151, 168), (151, 161), (157, 153), (162.6, 147)]
PALM_FAR = [(40, 52), (48, 58), (62, 60), (66, 66), (62, 70.6), (50, 72), (44, 78), (37, 90), (36, 100), (38, 106), (42.6, 110), (36, 111), (34, 116), (35, 123), (38, 131), (42, 135), (49, 132), (48, 139), (41, 146), (38, 150), (36, 152.6), (31, 156.6), (24, 157.6), (18.6, 155.6), (16, 150), (6, 140), (0, 128), (1, 108), (5, 88), (16, 69), (30, 58)]
NIP_FAR = [(58.6, 83), (62, 85), (68, 98), (67.4, 114), (62, 122), (52, 131), (42, 135), (38, 131), (35, 123), (34, 116), (36, 111), (42.6, 110), (50, 109), (56, 104), (58.6, 94)]
F2 = [(14, 152), (18.6, 155.6), (24, 157.6), (31, 156.6), (36, 152.6), (38, 148), (42, 148), (46, 160), (46, 170), (42, 177), (34, 176), (26, 172), (16, 162), (13, 158)]
F1 = [(46, 163), (52, 163), (50, 170), (47.4, 177), (51, 185), (57, 190), (54, 194), (44, 190), (30, 184), (28, 175), (34, 176), (42, 177), (46, 170)]
FANG_A = [(79, 168.6), (83, 169.6), (88, 176), (91, 181), (90, 186.4), (86, 184), (81, 179), (79, 174)]
FANG_B = [(94, 166.6), (99.4, 166.6), (100.6, 174), (99, 183), (95, 185), (90, 181), (89.4, 175), (91, 170)]
FACE = [(48, 180), (47.6, 170), (54, 163), (59, 163), (57, 151), (62, 151), (67, 160), (75, 161), (75, 154.4), (96, 154.4), (99, 157), (101, 148), (106, 143), (109, 146), (109, 149), (118, 147.6), (126, 140.6), (134, 133), (146, 130), (153, 135.6), (160, 141), (167, 143), (158, 153), (151, 161), (146, 168), (137, 173), (130, 171.4), (120, 170.6), (110, 170.4), (109, 174), (103, 174.6), (98, 170), (96, 166), (91, 169), (88, 171.4), (79, 170), (79, 180), (71, 180), (66, 180), (64, 186), (57, 189), (51, 185)]
BELLY_CUT = [(57.6, 190), (64, 185.4), (72, 183.4), (84, 186), (92, 187), (98, 184.6), (108, 177), (120, 174), (130, 175.4), (142, 180.6), (152, 185.6), (163, 184), (166, 189), (163, 194), (164, 201), (170, 206), (176.4, 208), (177, 220), (170, 223), (158, 228), (120, 229), (104, 225), (92, 220), (80, 216.6), (70, 212.6), (62, 204), (56.6, 198)]
FN_DOME = [(162.6, 194), (166, 187), (172, 183), (184, 180), (192, 179.6), (198, 186), (200, 193), (196, 194), (192, 191), (184, 194), (179, 199), (175.4, 207), (170, 206), (164, 201)]
FN_THIGH = [(175.6, 208), (180, 199), (185, 194), (192, 191), (198, 195), (204.6, 204), (207, 212), (206, 223), (202, 226), (200, 220.4), (190, 218.6), (184, 221.6), (180, 227), (175.6, 222)]
FN_SHIN = [(178, 226), (184, 221.6), (190, 218.6), (199, 219.6), (203, 224), (202, 234), (196, 244), (184, 250.6), (166, 255), (170, 243), (176, 233)]
MN_THIGH = [(206, 194), (212, 190.6), (222, 190.6), (227, 196), (233, 203), (238, 210), (237, 215), (231, 215), (224, 217), (219, 222), (212, 222), (209.6, 213), (206.6, 205)]
MN_SHIN = [(215.4, 226), (219, 222), (224, 217), (231, 215), (237, 216.6), (237.6, 230), (233.4, 238), (222, 247), (208, 252), (205.6, 248), (212, 240), (215, 233)]
HN_THIGH = [(226, 191), (237, 191.6), (255, 210), (251, 218), (246, 217), (240, 220), (237, 216), (238, 210), (233, 203)]
HN_SHIN = [(238.6, 222), (240, 220), (246, 217), (254, 220), (253.6, 230), (249, 240), (237, 252), (231, 252), (233.4, 238), (237.4, 231)]
FF_UPPER = [(51, 199.6), (58, 194), (62, 204), (72, 212.6), (63, 216), (61, 216), (60, 208)]
FF_THIGH = [(31, 216), (34, 209), (44, 200), (51, 199.6), (60, 208), (62, 217), (56, 225), (50, 230), (46, 226), (42, 221), (34, 222)]
FF_SHIN = [(26, 228), (30, 222), (34, 221), (42, 221), (46, 226), (50, 231), (46, 240), (43, 254), (38, 254), (28, 242)]
MF = [(55, 225), (62, 216), (72, 212.6), (81, 215), (78, 225), (71, 226), (71, 240), (69, 252), (64, 251), (57, 238), (54.6, 231)]
HF = [(89.6, 218), (93, 219), (106, 224.4), (111, 228), (112.4, 247), (106, 246), (95, 237), (92.6, 231), (90, 226)]

SHELL_CUT = [(64, 163), (63, 152), (74, 152), (78, 140), (80, 100), (100, 60), (124, 48), (150, 44), (240, 60), (254, 100), (254, 178), (226, 186), (205, 186), (190, 174), (160, 176), (120, 168), (96, 160), (78, 160)]


def strata(part):
    """L'arenaria dietro la falce, dietro il braccio e dietro il muso: gli stessi strati a onde, interi fino all'orlo, e la conchiglia finita."""
    part.fill([(64, 163), (70, 154), (80, 146), (100, 140), (100, 168), (72, 166)], SAND)
    part.fill(smooth_shape([(150, 49), (160, 53), (168, 50), (180, 51), (196, 54), (212, 63), (226, 76), (233, 88), (235, 98), (243, 108), (242, 124), (247, 137), (240, 152), (239, 164), (226, 176), (222, 184), (190, 186), (150, 186), (120, 184), (92, 176), (84, 150), (100, 110), (128, 72)]), SAND)
    rows = [(59, PALE, 4), (65, OCHRE, 5), (74, PALE, 4), (80, OCHRE, 6), (90, PALE, 4), (97, UMBER, 4), (106, PALE, 5), (113, OCHRE, 6), (122, UMBER, 4), (130, PALE, 5), (138, OCHRE, 6), (147, UMBER, 5), (156, PALE, 4), (163, OCHRE, 6), (172, UMBER, 9)]
    for k, (y, color, wide) in enumerate(rows):
        start = 172 if y < 66 else 88 if y > 110 else 104
        wave = [(x, y + 4.4 * np.sin(x * 0.062 + 0.7 * np.sin(y * 0.4)) + 0.12 * (x - 190)) for x in np.linspace(start, 230 if y < 100 else 237, 30)]
        part.stroke(wave, wide, color)
        if k % 2 == 1:
            part.stroke([(a, b + wide * 0.6) for a, b in wave], 1.8, SEAM)
    # La conchiglia: il giro che il braccio copre.
    part.fill(ellipse(187, 114, 19, 24), SEAM)
    part.fill(ellipse(187, 114, 17, 22), OCHRE)
    for turn in np.linspace(-1.5, 1.5, 9):
        part.stroke([(187 + 6 * np.cos(turn), 114 + 8 * np.sin(turn)), (187 + 17 * np.cos(turn + 0.16), 114 + 22 * np.sin(turn + 0.16))], 1.5, SEAM)
        part.stroke([(187 + 8 * np.cos(turn + 0.18), 114 + 10 * np.sin(turn + 0.18)), (187 + 15 * np.cos(turn + 0.3), 114 + 19 * np.sin(turn + 0.3))], 2.4, PALE)
    part.fill(ellipse(187, 114, 7, 9), UMBER)
    return part


def pass_on(giver, taker, points):
    """Un pezzetto che il taglio ha dato al vicino sbagliato."""
    mine = (poly_mask(points) > 0.5) & (giver.real[..., 3] > 0.5)
    taker.real[mine] = giver.real[mine]
    giver.real[mine] = 0


def build_parts(src):
    # Nella zanna davanti il disegno ha un taglietto trasparente: si chiude col suo bianco.
    hole = (poly_mask([(59.6, 154.6), (60.8, 154.6), (62.4, 158), (64, 162), (63.4, 167), (61, 165.4), (60, 160)]) > 0.5) & ((src[..., 3] < 0.95) | (src[..., 1] > src[..., 0] + 0.04))
    src[hole] = (0.93, 0.91, 0.86, 1.0)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.95, line=2.6)
    one = lambda name, bone=None: new(name, [bone or name])
    shell, void, head, belly, fang_a, fang_b = one("shell"), one("void", "body"), one("head"), one("belly", "body"), one("fang_a", "jaw"), one("fang_b", "jaw")
    eye_near, eye_far = new("eye_near", ["eye_near", "ball_near"]), new("eye_far", ["eye_far", "ball_far"])
    pupil_near, pupil_far = one("pupil_near"), one("pupil_far")
    a0, a1, a2, palm_near, nip_near = one("cup_near", "an0"), one("arm_near", "an1"), one("wrist_near", "an2"), one("palm_near", "an3"), one("nip_near")
    f0, f1, f2, palm_far, nip_far = one("cup_far", "af0"), one("arm_far", "af1"), one("wrist_far", "af2"), one("palm_far", "af3"), one("nip_far")
    dome, fn2, fn3 = one("dome", "fn1"), one("fn2"), one("fn3")
    mn1, mn2, mn3, hn1, hn2, hn3 = (one(n) for n in ("mn1", "mn2", "mn3", "hn1", "hn2", "hn3"))
    ff1, ff2, ff3, mf1, mf2, mf, hf1, hf2, hf = (one(n) for n in ("ff1", "ff2", "ff3", "mf1", "mf2", "mf3", "hf1", "hf2", "hf3"))
    strata(shell)
    # Il buio fra il guscio e il ventre, da un capo all'altro, e il dorso scuro da cui escono le zampe di dietro.
    void.fill(smooth_shape([(56, 176), (72, 160), (100, 154), (150, 152), (200, 164), (226, 178), (234, 190), (228, 200), (206, 210), (170, 212), (120, 208), (76, 206), (60, 196)]), (27, 23, 22))
    void.fill(smooth_shape([(188, 182), (212, 180), (228, 186), (231, 194), (216, 204), (198, 204), (190, 194)]), BLACK[1])
    # Il muso dietro gli occhi e le zanne.
    head.fill(smooth_shape([(60, 164), (72, 156), (96, 155), (112, 150), (122, 156), (118, 170), (100, 172), (84, 171), (68, 178), (58, 178)]), SHADE)
    head.fill(smooth_shape([(72, 157), (84, 155), (100, 156), (108, 152), (112, 160), (100, 163), (84, 162), (74, 163)]), RUST)
    head.fill(smooth_shape([(140, 134), (156, 140), (166, 144), (164, 152), (150, 164), (138, 172), (128, 168)]), SHADE)
    # Il ventre sale intero dietro le zanne e dietro la prima zampa.
    belly.fill(smooth_shape([(62, 190), (78, 180), (100, 178), (124, 174), (150, 182), (176, 188), (188, 200), (184, 216), (160, 222), (120, 222), (80, 214), (64, 202)]), BELLY)
    belly.fill(smooth_shape([(74, 184), (90, 181), (108, 177), (104, 187), (88, 189), (76, 189)]), (238, 230, 214))
    belly.stroke([(160, 226), (178, 220.4), (187, 208)], 2.6)
    # Le braccia: ogni palla intera dentro la coppa di prima.
    a0.fill(ellipse(172, 163, 21, 18), INK)
    a0.fill(ellipse(172, 163, 18.6, 15.6), BLACK[1])
    a0.fill(ellipse(178, 158, 13, 11), NIGHT[1])
    crab.limb(a1, (181, 154), (200, 134), 15.0, 15.4, BLACK)
    a1.fill(ellipse(201, 132, 12, 10), NIGHT[1])
    crab.limb(a2, (203, 128), (208, 106), 14.4, 16.0, BLACK)
    a2.fill(ellipse(208, 102, 13.6, 8.6), NIGHT[1])
    palm_near.fill(smooth_shape([(172, 60), (184, 56), (200, 66), (206, 84), (198, 96), (186, 90), (176, 76)]), CREAM)
    nip_near.fill(smooth_shape([(166, 66), (178, 64), (192, 70), (198, 80), (194, 89), (182, 92), (166, 90)]), BLACK[1])
    nip_near.stroke([(166, 66.6), (178, 64), (192, 70), (198, 80), (194, 89), (182, 92), (166, 91)], 2.8)
    crab.limb(f0, (96, 182), (76, 182), 11.0, 10.6, BLACK)
    crab.limb(f1, (78, 182), (46, 176), 10.4, 10.8, BLACK)
    f1.fill(ellipse(41, 173, 8, 8.4), NIGHT[1])
    crab.limb(f2, (39, 172), (28, 156), 10.4, 11.6, BLACK)
    f2.fill(ellipse(27, 154, 9.4, 5.6), NIGHT[1])
    palm_far.fill(smooth_shape([(26, 100), (38, 108), (42, 118), (42, 130), (32, 130), (24, 116)]), (150, 118, 76))
    nip_far.fill(smooth_shape([(44, 109), (34, 107), (24, 111), (21, 120), (26, 129), (38, 133), (48, 130)]), BLACK[1])
    nip_far.stroke([(44, 109.4), (34, 107), (24, 111), (21, 120), (26, 129), (38, 133), (48, 131)], 2.8)
    # Le zampe: anche, cosce e zoccoli tondi dove si infilano uno sotto l'altro.
    crab.limb(dome, (170, 190), (188, 197), 12.4, 11.4, HOOF)
    crab.limb(fn2, (190, 200), (191, 216), 13.0, 13.4, HOOF)
    crab.limb(fn3, (191, 219), (190, 230), 10.4, 11.0, HOOF)
    crab.limb(mn1, (199, 188), (218, 198), 11.0, 11.6, HOOF)
    crab.limb(mn2, (218, 197), (226, 214), 12.4, 11.4, HOOF)
    crab.limb(mn3, (226, 217), (226, 228), 10.0, 9.6, HOOF)
    crab.limb(hn1, (213, 189), (236, 200), 10.0, 10.6, HOOF)
    crab.limb(hn2, (235, 199), (244, 213), 10.8, 8.6, HOOF)
    crab.limb(hn3, (245, 219), (244, 228), 7.8, 7.8, HOOF)
    crab.limb(ff1, (84, 203), (58, 206), 10.4, 9.6, HOOF)
    crab.limb(ff2, (55, 208), (44, 218), 10.6, 9.6, HOOF)
    crab.limb(ff3, (41, 221), (39, 230), 8.6, 9.6, HOOF)
    crab.limb(mf1, (92, 202), (74, 206), 9.6, 9.6, NIGHT)
    crab.limb(mf2, (74, 206), (65, 219), 9.6, 8.4, NIGHT)
    crab.limb(mf, (65, 219), (66, 230), 8.4, 7.0, NIGHT)
    crab.limb(hf1, (118, 202), (102, 208), 9.6, 9.6, NIGHT)
    crab.limb(hf2, (102, 208), (99, 221), 9.6, 8.6, NIGHT)
    crab.limb(hf, (99, 220), (103, 232), 8.4, 7.0, NIGHT)
    eye_near.fill(ellipse(96, 127, 3.6, 3.4), AMBER)
    eye_far.fill(ellipse(68.4, 135, 3.8, 3.2), AMBER)
    rig_wasp.carve(src, [(pupil_near, PUPIL_NEAR), (pupil_far, PUPIL_FAR), (mf, MF), (hf, HF)],
                   [(eye_near, EYE_NEAR), (eye_far, EYE_FAR), (palm_near, PALM_NEAR), (nip_near, NIP_NEAR), (a2, A2), (a1, A1), (a0, A0), (palm_far, PALM_FAR), (nip_far, NIP_FAR), (f2, F2),
                    (fang_a, FANG_A), (fang_b, FANG_B), (head, FACE), (f1, F1), (dome, FN_DOME), (fn2, FN_THIGH), (fn3, FN_SHIN), (belly, BELLY_CUT), (mn2, MN_THIGH), (mn3, MN_SHIN), (hn2, HN_THIGH), (hn3, HN_SHIN),
                    (ff2, FF_THIGH), (ff3, FF_SHIN), (ff1, FF_UPPER), (void, [(188, 178), (196, 170), (206, 181), (226, 184), (234, 190), (232, 200), (200, 212), (192, 188)]), (shell, SHELL_CUT)],
                   ink_max=INK_MAX, wide=2.6, crumb=8.0, even=0.6)
    pass_on(f2, f1, [(45, 169), (51, 167), (52, 181), (44, 181)])
    pass_on(ff2, ff1, [(56.6, 196), (62, 195), (68, 210), (62, 211)])
    parts = [hf1, hf2, hf, mf1, mf2, mf, f0, f1, f2, nip_far, palm_far, ff1, ff3, ff2, hn1, hn3, hn2, mn1, mn3, mn2, shell, void, belly, fn3, fn2, dome, fang_a, fang_b, head, a0, a1, a2, eye_far, pupil_far, eye_near, pupil_near]
    for name, (x, y), wide in (("lid_near", (96, 126.6), 7.6), ("lid_far", (69, 134.8), 7.4)):
        parts.append(crab.eyelid(new(name, [name]), x, y, wide, 7.0, STALK, line=2.0))
    parts += [nip_near, palm_near]
    orb = new("show_orb", ["orb"])
    crab.ball(orb, *SANDS["orb"], 28.0)
    puff = new("show_puff", ["puff"])
    crab.cloud(puff, *SANDS["puff"], 40.0)
    parts += [orb, puff]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    root, tip = (151, 134) if part.name == "eye_near" else (156, 142)
    top = step(root, tip, w.y)
    w.put(part.bones[1], top).put(part.bones[0], 1 - top)


HULL = {"body": [(60, 200), (70, 212), (92, 219), (120, 226), (158, 227), (176, 218), (226, 182), (239, 165), (247, 136), (233, 84), (150, 49), (128, 60), (88, 100), (84, 128)], "head": [(48, 178), (57, 188), (60, 153)],
        "ball_near": [(89, 126), (96, 120), (102, 126)], "ball_far": [(63, 134), (69, 128), (75, 134)]}


def clips():
    import rig_crab_mountain
    return rig_crab_mountain.clips(Four(BONES, down=18.0, middle=(140, 150), hip=(210, 190), shoulder=(80, 190)), Shell(BONES), HULL, LEGS, BONES)
