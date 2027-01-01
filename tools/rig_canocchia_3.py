"""Ricetta della canocchia, stadio 3: piantata su quattro zampe magre, due clave rosse enormi, le spalle di corazza e dietro il ventaglio a occhi.
Il ventaglio e' fatto di nove raggi rigidi, ognuno intero fino al centro: si apre e si raccoglie come uno vero. Si sforna con python3 tools/rig_bake.py canocchia_3."""

import numpy as np

import rig_ant
import rig_bug
import rig_cut
import rig_dots
import rig_mantis
import rig_mantis_champion
from rig_core import Part, curve, ellipse, near_to, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "canocchia_3"
PICTURE = "canocchia_3"
BLOCK = 5.0 / 3.0
INK = (4, 4, 8)
INK_MAX = 0.16
SPUR = 9.0
TIDY = True
CRUMBS = 5
BLUE, SKY, TEAL, DEEP, NAVY, NIGHT = (42, 110, 150), (64, 160, 204), (40, 160, 168), (46, 68, 100), (40, 55, 76), (30, 38, 56)
CORAL, RED, MAROON, PLUM = (255, 108, 103), (176, 65, 67), (140, 38, 44), (90, 24, 34)
CREAM, SAND, STONE = (251, 246, 209), (179, 169, 141), (68, 80, 86)
GREEN = (62, 140, 60)
ROLES = {**rig_bug.ROLES, "prowl": "incede"}      # da élite

HUB = (160, 106)      # il centro del ventaglio
# I raggi, da davanti a dietro: la penna rossa (punta, dove passa, quanto e' larga, il suo occhio) e quella azzurra che le sta sopra (punta, dove passa, larga, colore).
RAYS = {
    "ray1": ((109, 89), (118, 97), 18, (114.5, 95, 3.4, 5.6), (119, 97), (127, 101), 12, NAVY),
    "ray2": ((116, 52), (122, 71), 22, (120, 72, 4.4, 7.4), (128, 69), (132, 86), 15, BLUE),
    "ray3": ((131, 27), (135, 47), 24, (131, 49, 5.4, 8.6), (136, 53), (142, 71), 14, DEEP),
    "ray4": ((158, 4), (153, 27), 24, (151, 30, 8.0, 12.0), (151, 40), (152, 58), 12, TEAL),
    "ray5": (None, None, 0, None, (178, 3), (170, 40), 32, SKY),
    "ray6": ((205, 4), (199, 30), 30, (198, 30, 9.6, 13.6), (194, 41), (185, 61), 21, TEAL),
    "ray7": ((234, 34), (221, 54), 34, (218, 54, 10.4, 11.4), (207, 58), (194, 74), 22, BLUE),
    "ray8": ((244, 80), (225, 88), 34, (221, 89, 9.0, 10.0), (212, 86), (198, 98), 22, BLUE),
    "ray9": ((234, 118), (214, 121), 28, (213, 120, 8.0, 8.4), (208, 114), (196, 121), 25, TEAL),
}

BONES = [
    ("body", None, (124, 206), (122, 184)),
    ("chest", "body", (112, 174), (110, 120)),
    ("head", "chest", (89, 100), (88, 80)),
    ("eye_near", "head", (89, 77), (91, 62)), ("ball_near", "eye_near", (91, 60), (96, 40)),
    ("eye_far", "head", (82, 77), (74, 61)), ("ball_far", "eye_far", (73, 59), (62, 42)),
    ("lid_near", "ball_near", (95, 33), (95, 57)), ("lid_far", "ball_far", (61, 33), (61, 58)),
    ("barb1", "head", (80, 92), (66, 99)), ("barb2", "barb1", (64, 100), (48, 106)),
    ("pad_near", "chest", (134, 120), (110, 122)), ("pad_far", "chest", (72, 122), (44, 122)),
    ("arm_near", "chest", (134, 128), (136, 162)), ("club_near", "arm_near", (137, 163), (112, 206)),
    ("arm_far", "chest", (70, 134), (59, 158)), ("club_far", "arm_far", (58, 158), (34, 200)),
    ("limb_near", "chest", (114, 148), (102, 192)), ("limb_far", "chest", (86, 168), (72, 205)),
    ("show_near1", "club_near", (108, 208), (108, 222)), ("show_near2", "club_near", (108, 208), (108, 224)), ("show_near3", "club_near", (108, 208), (108, 230)),
    ("show_far1", "club_far", (26, 200), (26, 214)), ("show_far2", "club_far", (26, 200), (26, 216)), ("show_far3", "club_far", (26, 200), (26, 222)),
    ("show_orba1", "club_near", (125, 192), (125, 184)), ("show_orba2", "club_near", (125, 192), (125, 184)),
    ("show_orbb1", "club_far", (34, 182), (34, 175)), ("show_orbb2", "club_far", (34, 182), (34, 175)),
    ("show_orbc1", "limb_near", (99, 200), (99, 192)),
    ("back", "chest", (146, 126), (158, 86)),
    ("tail1", "body", (156, 134), (160, 168)),
    ("flap_a", "tail1", (174, 144), (195, 156)), ("flap_b", "tail1", (166, 162), (186, 176)), ("flap_c", "tail1", (156, 176), (164, 196)),
    ("fan", "back", HUB, (171, 60)),
    *((name, "fan", HUB, (tip or blue)) for name, (tip, _, _, _, blue, *_) in RAYS.items()),
    ("ff1", "body", (92, 189), (84, 213)), ("ff2", "ff1", (84, 213), (80, 230)), ("ff3", "ff2", (80, 230), (62, 238)),
    ("hf1", "body", (112, 199), (114, 217)), ("hf2", "hf1", (114, 217), (111, 228)), ("hf3", "hf2", (111, 228), (97, 231)),
    ("fn1", "body", (128, 202), (128, 224)), ("fn2", "fn1", (128, 224), (132, 241)), ("fn3", "fn2", (132, 241), (146, 249)),
    ("hn1", "body", (143, 200), (147, 220)), ("hn2", "hn1", (147, 220), (152, 232)), ("hn3", "hn2", (152, 232), (167, 237)),
]
LEGS = [("ff1", "ff2", "ff3", 1), ("hf1", "hf2", "hf3", 1), ("fn1", "fn2", "fn3", -1), ("hn1", "hn2", "hn3", -1)]
LOOSE = [("barb1", 0.25, 120.0, 9.0), ("barb2", 0.4, 110.0, 8.0), ("ball_near", 0.14, 220.0, 11.0), ("ball_far", 0.14, 200.0, 11.0),
         ("flap_a", 0.3, 120.0, 9.0), ("flap_b", 0.3, 110.0, 9.0), ("flap_c", 0.3, 130.0, 9.0), ("limb_near", 0.1, 160.0, 11.0), ("limb_far", 0.1, 150.0, 11.0)]

EYE_FAR = [(52, 38), (57, 32), (69, 32), (76, 38), (78, 50), (79.5, 58), (83.5, 68), (84, 77), (77, 77), (73, 66), (68, 61), (60, 58), (53, 53)]
EYE_NEAR = [(81, 40), (85, 34), (91, 31.6), (99, 31.6), (105, 36), (107, 44), (105.4, 52), (101, 56.4), (96, 57), (96, 62), (94, 64), (94, 77), (84.4, 77), (85, 64), (82, 58)]
FACE = [(66, 72), (112, 72), (112, 108), (104, 140), (108, 200), (84, 200), (84, 172), (70, 150)]
HEAD = [(63, 74), (84, 73), (96, 73), (104, 77), (109, 86), (112, 100), (107, 107.4), (101, 106), (96, 98), (91, 92), (84, 96), (77, 90), (71, 84)]
BARB = [(80, 88), (82, 94), (76, 98), (68, 104), (60, 106), (51, 113), (47, 112), (49, 107), (46, 106), (48, 99), (60, 98), (68, 94), (76, 89)]
PAD_FAR = [(35.4, 119), (51, 118), (60, 110), (71, 104), (72.5, 112), (70.6, 121), (72.4, 139.4), (60, 138.8), (58.6, 146), (53, 145.8), (45, 134), (40, 127)]
PAD_NEAR = [(98.6, 118), (104, 107), (111, 101.6), (118, 101.6), (127, 107), (135, 112.4), (144, 118), (152, 124.6), (170.6, 124), (171, 128), (164, 138), (156, 145.6), (142, 147.4), (142, 141), (109, 141), (103, 135), (98.6, 129)]
ARM_FAR = [(59, 139), (72.6, 139), (74, 147), (69, 151), (67.8, 164.4), (60, 163.6), (51, 157.4), (52, 150), (57, 146)]
CLUB_FAR = [(47, 147), (51, 151), (53, 158.6), (62, 163.8), (63.4, 180), (60, 190), (58, 194), (58, 201), (46, 212), (20, 211), (9, 196), (10, 176), (20, 160), (34, 149)]
ARM_NEAR = [(127, 141), (141, 141), (143.6, 146.6), (147, 156), (147.8, 163), (142, 167.8), (133, 168), (125, 165), (125, 158), (126.4, 148)]
CLUB_NEAR = [(127, 164.6), (133, 167.8), (142, 167.6), (148, 162.8), (152.4, 172), (154.8, 186), (153.8, 200), (149, 208), (149, 211), (142, 214), (138, 220.6), (120, 223), (106, 221), (95, 207), (95, 199), (103, 198), (112, 188), (118, 175)]
LIMB_NEAR = [(110, 143), (119, 144), (124.6, 150), (126.5, 165), (118, 175), (111, 189), (104, 197.4), (98, 193), (98, 181), (104.6, 176), (105, 164), (109, 156), (109, 148)]
LIMB_FAR = [(79, 163), (86, 164), (87, 171), (89, 176), (88, 186), (82, 198), (77, 208.6), (70, 208.6), (66, 200), (62, 190), (67, 177)]
FF = [(89, 187), (98, 196), (92, 210), (91, 222), (86, 234), (78, 241), (57, 241), (57, 235), (66, 231), (76, 225), (78, 214), (80, 202)]
HF = [(106, 219), (118, 220), (117, 229), (113, 234), (93, 234), (93, 229), (99, 225.6), (106, 226)]
FN = [(121.6, 221), (133.4, 221), (134.4, 234), (141, 240), (154, 245), (155, 252), (146, 255), (137, 253), (126.6, 246), (122.6, 230)]
HN = [(141, 217), (147, 211), (150.4, 211), (152.6, 218), (154.4, 228), (163, 231), (174, 233), (174, 239), (160, 241), (150, 236), (144.6, 228), (144.6, 219)]
DRAPE = [(170, 124), (176, 128), (181, 137), (177, 142), (172, 150), (170, 158), (165, 166), (160, 174), (153, 170), (148, 160), (144.6, 148), (156, 145), (165, 137)]
FLAP_A = [(178, 137.6), (186, 137.6), (194, 145), (197.4, 155), (192, 161), (182, 158), (177, 152), (173, 157), (170, 152), (175, 144)]
FLAP_B = [(170, 156), (178, 158.6), (184, 167), (187, 174), (182, 180), (170, 179), (166, 172), (163, 172), (167, 160)]
FLAP_C = [(152.6, 170), (160, 173), (167, 183), (170, 194), (162, 193), (159, 199), (153.6, 196), (153, 185)]
BELLY = [(68, 102), (80, 90), (98, 90), (104, 106), (100, 118), (104, 134), (112, 139), (145, 139), (150, 150), (146, 166), (124, 168), (118, 178), (110, 200), (92, 206), (84, 192), (84, 172), (66, 158), (66, 140), (70, 122)]
DOME = [(129, 108), (134, 96), (142, 86), (152, 77.4), (162, 77.4), (170, 86), (180, 95), (184, 108), (184.6, 122), (182, 134), (177, 137.4), (171, 125), (152, 124.6), (144, 118), (135, 112.6)]
REDS = {
    "ray1": [(107, 90), (110, 83), (118, 81.6), (123, 86), (123, 92), (120, 102.6), (112, 102.6), (108.6, 97)],
    "ray2": [(110.6, 85), (110.6, 62), (113, 52), (117, 50), (121, 53), (124, 57), (132, 60), (133, 68), (124, 71), (123, 84.6), (118, 82)],
    "ray3": [(119.6, 52), (120, 38), (126, 29), (131, 25.6), (137, 27), (139.6, 34), (145, 45), (145.4, 60), (136, 54), (133, 60), (124, 57)],
    "ray4": [(137, 31), (139, 18), (150, 5), (156, 2.6), (165, 3), (167.6, 12), (164, 20), (158, 29), (157, 38), (148, 41.6), (145.6, 45), (141, 36)],
    "ray6": [(185.6, 10), (192, 3), (205, 2.6), (214, 13), (218, 22), (218.6, 33), (210, 42), (206, 54), (200, 57), (197, 46), (190, 39), (188.6, 28)],
    "ray7": [(217, 32), (222, 29.6), (231, 29.6), (240, 40), (241, 56), (236, 66), (231, 70), (220, 73), (204, 83), (208, 72), (208, 58), (202, 56), (208, 50), (212, 40)],
    "ray8": [(204, 83.6), (212, 78), (222, 71), (234, 68.6), (242, 75), (245.6, 84), (243, 94), (236, 102), (228, 106), (212, 107), (207, 104.6), (210, 98), (212, 85)],
    "ray9": [(198, 110), (210, 106), (229, 106), (235.6, 113), (233, 124), (225, 133), (212, 137), (194, 137.6), (192, 135), (206, 128), (208, 118), (211, 109)],
}
BLUES = {
    "ray1": [(119, 103), (120.4, 95), (125, 95), (132, 102), (130.6, 107), (125, 107.4)],
    "ray2": [(123.6, 71), (129, 69), (134, 76), (138.6, 88), (133, 98), (130, 101), (124, 92)],
    "ray3": [(133, 60), (136, 52.6), (142, 58), (147, 70), (150.4, 78), (144, 84), (140, 87), (134, 74)],
    "ray4": [(146.6, 44), (151, 39), (155.4, 41), (156.4, 58), (157.6, 76.4), (151, 78.6), (146, 68), (145.8, 54)],
    "ray5": [(170, 9), (178, 1.4), (184, 4), (186, 12), (188, 24), (188, 38), (180, 46), (172, 58), (167, 74), (164, 78), (158.6, 76), (156, 56), (155, 42), (159, 28)],
    "ray6": [(172, 59), (180, 47), (190, 38.6), (196, 44), (197.4, 54), (192, 64), (180, 76), (172, 86), (165, 78), (168, 70)],
    "ray7": [(176, 84), (184, 76), (194, 64), (202, 56.6), (208.6, 58), (208.6, 72), (200, 84), (190, 90), (180, 92), (173, 87)],
    "ray8": [(180, 93), (190, 90), (202, 84), (212.6, 83.6), (210.6, 98), (204, 104.6), (198, 109), (186, 109), (182, 100)],
    "ray9": [(184, 109), (198, 110), (212, 107.6), (209, 118), (206, 128), (204, 135), (190, 135), (185, 126)],
}


def quill(tip, by, wide, root=2.6):
    """La forma intera di una penna, dal centro del ventaglio alla punta passando dal suo mezzo: stretta in fondo, larga dov'e' disegnata."""
    line = np.array(curve([HUB, ((HUB[0] + by[0]) / 2, (HUB[1] + by[1]) / 2), by, tip], 8), float)
    way = np.gradient(line, axis=0)
    side = np.stack([-way[:, 1], way[:, 0]], 1) / np.hypot(*way.T)[:, None]
    t = np.linspace(0, 1, len(line))
    half = np.interp(t, [0, 0.33, 0.55, 0.72, 0.88, 0.96, 1.0], [root, 0.27 * wide, 0.42 * wide, 0.5 * wide, 0.4 * wide, 0.24 * wide, 0.1])
    return [tuple(p) for p in line + side * half[:, None]] + [tuple(p) for p in (line - side * half[:, None])[::-1]]


def build_parts(src):
    # I puntini bianchi rimasti dallo sfondo di partenza: fuori si tolgono, fra una zampa e il ventre diventano ombra.
    white = (src[..., 3] > 0.2) & (src[..., :3].min(-1) > 0.68) & (np.ptp(src[..., :3], axis=-1) < 0.2)
    for kept in (EYE_FAR, EYE_NEAR, BARB, CLUB_FAR, CLUB_NEAR, FACE):
        white &= poly_mask(kept) < 0.5
    out = white & near_to(src[..., 3] < 0.05, 6.0)
    src[out, 3] = 0.0
    src[white & ~out, :3] = np.array(NIGHT) / 255.0
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.95, line=3.0)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ff, hf, fn, hn = (leg(n) for n in ("ff", "hf", "fn", "hn"))
    eye_far, eye_near = new("eye_far", ["eye_far", "ball_far"]), new("eye_near", ["eye_near", "ball_near"])
    head, barb = new("head", ["head"]), new("barb", ["barb1", "barb2"])
    pad_near, pad_far, arm_near, arm_far, club_near, club_far, limb_near, limb_far = (new(n, [n]) for n in ("pad_near", "pad_far", "arm_near", "arm_far", "club_near", "club_far", "limb_near", "limb_far"))
    belly = new("belly", ["body", "chest"])
    dome, drape = new("dome", ["back"]), new("drape", ["tail1"])
    flap = {k: new(f"flap_{k}", [f"flap_{k}"]) for k in "abc"}
    red = {n: new(f"red_{n}", [n]) for n in REDS}
    blue = {n: new(f"blue_{n}", [n]) for n in BLUES}
    # Ogni penna e' intera fino al centro, sotto le altre: chiudendo il ventaglio non si vede mai un taglio.
    for name, (tip, by, wide, spot, end, past, thick, color) in RAYS.items():
        if tip:
            red[name].fill(quill(tip, by, wide), MAROON, 2.6)
            x, y, w, h = spot
            red[name].fill(ellipse(x, y, w + 1.8, h + 1.8), NIGHT)
            red[name].fill(ellipse(x, y, w, h), GREEN)
            red[name].fill(ellipse(x, y + 1.0, 0.7 * w, 0.7 * h), NAVY)
        blue[name].fill(quill(end, past, thick, 3.4), color, 2.6)
    # Il bacino, che di solito sta dietro la clava vicina, e la schiena dietro spalla, braccio e zampette piegate.
    belly.fill(smooth_shape([(80, 120), (92, 106), (112, 108), (134, 112), (150, 124), (157, 142), (155, 162), (151, 184), (149, 202), (141, 214), (125, 218), (108, 215), (94, 205), (86, 192), (84, 172), (74, 156), (74, 136)]), NAVY, 3.0)
    belly.fill(smooth_shape([(112, 140), (136, 138), (150, 150), (150, 166), (134, 170), (112, 164)]), DEEP)
    belly.fill(smooth_shape([(106, 170), (130, 173), (151, 170), (150, 184), (130, 189), (104, 186)]), BLUE)
    belly.fill(smooth_shape([(100, 191), (128, 193), (150, 189), (148, 206), (128, 213), (102, 208)]), DEEP)
    belly.fill(smooth_shape([(112, 174), (126, 175), (138, 174), (137, 180), (124, 182), (111, 181)]), SKY)
    belly.fill(smooth_shape([(112, 195), (126, 197), (137, 195), (134, 201), (122, 203), (111, 201)]), BLUE)
    belly.stroke([(100, 168), (126, 171), (152, 168)], 2.2)
    belly.stroke([(98, 189), (126, 192), (152, 187)], 2.2)
    belly.fill(smooth_shape([(88, 172), (100, 168), (106, 180), (104, 196), (97, 200), (90, 192)]), SAND)
    belly.fill(smooth_shape([(78, 100), (90, 92), (104, 98), (108, 112), (100, 128), (80, 128)]), NIGHT, 2.6)
    head.fill(smooth_shape([(84, 78), (98, 78), (107, 88), (108, 98), (98, 98), (90, 92), (82, 90)]), DEEP, 2.4)
    barb.fill(ellipse(82, 91.4, 5.0, 4.6), DEEP, 2.2)
    # La cupola della schiena scende sotto la spalla; le falde continuano dietro il braccio.
    dome.fill(smooth_shape([(134, 96), (148, 82), (164, 80), (178, 94), (183, 112), (182, 130), (166, 138), (144, 134), (130, 124), (126, 110)]), BLUE, 3.0)
    drape.fill(smooth_shape([(146, 118), (166, 116), (180, 126), (180, 138), (172, 152), (166, 166), (158, 174), (149, 170), (142, 152), (140, 132)]), BLUE, 3.0)
    for k, points in (("a", [(166, 134), (178, 136), (188, 142), (190, 152), (178, 152), (166, 146)]), ("b", [(158, 152), (170, 156), (178, 164), (178, 174), (166, 172), (158, 164)]), ("c", [(148, 164), (160, 172), (165, 184), (160, 194), (151, 190), (146, 176)])):
        flap[k].fill(smooth_shape(points), NIGHT, 2.8)
    # Le braccia partono da sotto la spalla e finiscono tonde dentro la clava.
    arm_near.fill(smooth_shape([(122, 146), (122, 128), (132, 118), (144, 124), (147, 140), (146, 160), (136, 170), (126, 162)]), STONE, 3.0)
    arm_near.fill(smooth_shape([(128, 144), (130, 128), (137, 126), (139, 146)]), SAND)
    arm_near.fill(ellipse(137, 164, 9.4, 8.4), RED, 3.0)
    arm_far.fill(smooth_shape([(58, 146), (62, 134), (70, 124), (79, 126), (80, 138), (74, 150), (66, 156)]), STONE, 3.0)
    arm_far.fill(ellipse(58.6, 158, 7.0, 6.6), RED, 3.0)
    limb_near.fill(smooth_shape([(106, 148), (109, 139), (117, 137), (124, 143), (126, 156), (124, 170), (116, 184), (108, 194), (102, 190), (105, 172)]), DEEP, 3.0)
    limb_far.fill(smooth_shape([(76, 168), (84, 158), (94, 162), (95, 174), (88, 188), (78, 190)]), DEEP, 3.0)
    for part, points in ((ff, [(84, 200), (86, 188), (94, 183), (101, 188), (99, 200), (91, 212)]), (hf, [(107, 221), (105, 200), (112, 192), (120, 200), (119, 221), (113, 225)]), (fn, [(121, 223), (121, 203), (128, 195), (135, 203), (135, 224), (128, 228)]), (hn, [(140, 216), (136, 201), (143, 193), (151, 201), (153, 218), (147, 222)])):
        part.fill(smooth_shape(points), NAVY if part is not fn else BLUE, 3.0)
    pads = [(eye_near, EYE_NEAR), (eye_far, EYE_FAR), (barb, BARB), (head, HEAD), (club_near, CLUB_NEAR), (club_far, CLUB_FAR), (pad_near, PAD_NEAR), (pad_far, PAD_FAR), (arm_near, ARM_NEAR), (arm_far, ARM_FAR), (limb_near, LIMB_NEAR), (limb_far, LIMB_FAR),
            (ff, FF), (hf, HF), (fn, FN), (hn, HN), (dome, DOME), (drape, DRAPE), (flap["a"], FLAP_A), (flap["b"], FLAP_B), (flap["c"], FLAP_C)]
    fan = [(blue[n], BLUES[n]) for n in ("ray5", "ray4", "ray6", "ray3", "ray7", "ray2", "ray8", "ray1", "ray9")] + [(red[n], REDS[n]) for n in ("ray4", "ray6", "ray3", "ray7", "ray2", "ray8", "ray1", "ray9")]
    rig_cut.share(src, pads + fan + [(belly, BELLY)], ink_max=INK_MAX, wide=3.6, crumb=8.0, even=0.8)
    for part in (club_near, club_far, arm_near, arm_far):
        rig_mantis.clean_rim(src, part, INK_MAX)
    parts = [p for p, _ in reversed(fan)] + [flap["c"], flap["b"], flap["a"], drape, dome, hf, hn, fn, ff, belly, limb_far, arm_far, pad_far, limb_near, arm_near, pad_near, barb, eye_far, eye_near, head, club_far, club_near]
    for name, (x, y, wide, tall) in (("lid_near", (95.4, 44.0, 11.6, 12.6)), ("lid_far", (61.6, 44.4, 9.4, 13.0))):
        lid = new(name, [name])
        lid.fill(ellipse(x, y, wide, tall), NIGHT)
        lid.fill(ellipse(x, y - 0.8, wide - 1.7, tall - 2.2), (126, 118, 176))      # lilla: sul blu delle penne si deve vedere
        lid.stroke([(x - 0.84 * wide, y + 2.6), (x, y + 3.4), (x + 0.84 * wide, y + 2.6)], 2.6)
        parts.insert(parts.index(head), lid)
    for side, (x, y) in (("near", (108, 208)), ("far", (26, 200))):
        parts += rig_mantis.bubble(new, f"show_{side}", x, y, 10.0, 18.0)
    # Le bolle che girano attorno alle clave: la stessa bolla davanti e dietro a tutto, se ne vede una per volta. La terza sta fra le manine.
    for name, size, (x, y), sides in (("orba", 6.4, (125, 192), (1, 2)), ("orbb", 5.4, (34, 182), (1, 2)), ("orbc", 7.0, (99, 200), (1,))):
        for k in sides:
            orb = new(f"show_{name}{k}", [f"show_{name}{k}"])
            for r, color in ((size + 1.6, rig_mantis.SPRAY), (size, rig_mantis.FOAM), (size - 2.0, rig_mantis.WATER)):
                orb.fill(ellipse(x + 0.3 * (size - r), y + 0.3 * (size - r), r, r), color)
            parts.insert(len(parts) if k == 1 else parts.index(flap["c"]), orb)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "belly":
        up = step(184, 166, y)
        w.put("chest", up).put("body", 1 - up)
    elif part.name.startswith("eye"):
        top = step(65, 55, y) if part.name == "eye_near" else step(64, 54, y)
        w.put(part.bones[1], top).put(part.bones[0], 1 - top)
    elif part.name == "barb":
        tip = step(68, 60, x)
        w.put("barb2", tip).put("barb1", 1 - tip)
    else:
        w.leg(part.bones, -3.0, 2.0)


HULL = {"head": [(64, 76), (96, 73), (110, 90), (106, 106)], "chest": [(84, 112), (74, 150), (150, 130), (152, 150)], "body": [(86, 190), (96, 206), (126, 219), (152, 206)], "pad_near": PAD_NEAR, "pad_far": PAD_FAR,
        "club_near": CLUB_NEAR, "club_far": CLUB_FAR, "back": DOME, "tail1": DRAPE, "ball_near": EYE_NEAR[:9], "ball_far": EYE_FAR[:6]}
HANGS = {"ff": "body", "hf": "body", "fn": "body", "hn": "body"}


def clips():
    return rig_mantis_champion.clips(Four(BONES, down=18.0, middle=(118, 160), whip=[1.0], hip=(118, 230), shoulder=(118, 230)), rig_ant.Shell(BONES), HULL, HANGS)
