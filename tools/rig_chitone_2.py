"""Ricetta del chitone, stadio 2: una colonna. Otto placche una sotto l'altra, dal collo alla coda, ognuna un pezzo suo che scorre e
si apre; la pancia ad anelli dietro, la base larga, il cappuccio con le due zanne, la bocca col fondo intero e la lingua a quattro
ossa. Si sforna con python3 tools/rig_bake.py chitone_2."""

import numpy as np

import rig_chiton
import rig_chiton_tower
import rig_cut
import rig_dots
import rig_moves
from rig_core import Part, curve, ellipse, near_to, poly_mask, smooth_shape

NAME = "chitone_2"
PICTURE = "chitone_2"
BLOCK = 1.0
INK = (12, 11, 14)
INK_MAX = 0.24
TIDY = True
LIGHT, SHADE, SHINE = (181, 178, 171), (129, 127, 147), (236, 236, 236)
BELLY, BELLY_LIGHT = (42, 41, 47), (62, 72, 84)
TONGUE, TONGUE_DARK = (236, 143, 158), (194, 84, 96)
MOUTH = (92, 32, 50)
ROLES = {**rig_moves.ROLES, "hit": "raschia", "gallop": "molleggia"}

BONES = [
    ("body", None, (150, 249), (150, 215)),
    ("c5", "body", (122, 214), (118, 178)), ("c4", "c5", (118, 178), (116, 146)), ("c3", "c4", (116, 146), (112, 112)), ("c2", "c3", (112, 112), (104, 82)), ("c1", "c2", (104, 82), (90, 52)),
    ("head", "c1", (90, 52), (50, 20)),
    ("p5", "c5", (124, 172), (146, 192)), ("p4", "c4", (118, 140), (138, 158)), ("p3", "c3", (116, 108), (138, 124)), ("p2", "c2", (106, 76), (128, 92)), ("p1", "c1", (92, 38), (106, 70)),
    ("p6", "body", (152, 208), (182, 196)), ("p7", "p6", (180, 210), (210, 196)), ("p8", "p7", (208, 212), (234, 180)), ("tip", "p8", (218, 158), (206, 126)),
    ("s3", "c3", (80, 124), (66, 132)), ("s4", "c4", (80, 152), (62, 164)), ("s5", "c5", (80, 184), (64, 196)),
    ("k1", "body", (92, 238), (72, 226)), ("k2", "body", (146, 247), (146, 225)), ("k3", "body", (190, 243), (190, 222)), ("k4", "body", (222, 232), (228, 210)),
    ("jaw", "head", (70, 52), (62, 118)),
    ("g1", "head", (52, 54), (49, 72)), ("g2", "g1", (49, 72), (45, 90)), ("g3", "g2", (45, 90), (39, 106)), ("g4", "g3", (39, 106), (31, 122)),
    ("ff", "head", (22, 38), (22, 60)), ("fn", "head", (57, 38), (52, 60)),
    ("ef", "head", (23, 23), (23, 17)), ("en", "head", (57.6, 23), (57.6, 17)),
    ("lid_far", "head", (23, 17.6), (23, 29)), ("lid_near", "head", (57.6, 17.4), (57.6, 29)),
]
LEGS = []
LOOSE = []

# La riga che separa una placca da quella che ci va sotto.
HOOD = [(68, 6), (75, 12), (80, 17), (84, 23), (88, 29), (91.4, 36), (91.4, 44), (89, 50), (86, 57), (84, 64), (82.4, 71), (82, 80), (81, 87), (79, 92), (76, 99), (73, 108), (68, 114), (60, 121), (54, 123)]
L1 = [(119, 36), (122, 44), (122, 60), (119.6, 66), (117, 73), (113, 80), (107, 86), (103, 90), (98, 93), (91, 93), (90, 86), (82, 86)]
L2 = [(141, 70), (142, 76), (141.4, 84), (140.4, 92), (138, 98), (133, 106), (130, 109.6), (120, 110), (113, 112), (107, 112), (107, 105), (104, 97), (103, 88)]
L3 = [(156, 118), (154, 122), (150, 128), (143, 134), (136, 140), (130, 141.4), (112, 141), (111, 136), (115, 128), (115, 118), (116, 110)]
L4 = [(159, 144), (158, 149), (155, 158), (150, 163), (145, 169), (137, 176), (130, 177), (122, 175), (112, 172), (111, 168), (115, 158), (116, 146), (118, 140)]
L5 = [(169, 154), (171, 163), (169.4, 175), (167, 184), (161, 194), (155, 202), (150, 211), (128, 211), (126, 202), (122, 190), (122, 174)]
L6 = [(180, 158), (188, 168), (192, 178), (193.4, 190), (192, 200), (189, 212), (184, 224), (178, 231), (171, 230), (160, 223), (149, 211)]
L7 = [(198, 159), (208, 164), (215, 170), (220, 180), (222.4, 188), (224, 200), (222, 212), (217, 226), (200, 225), (185, 222)]
L8 = [(203, 150), (212, 147.4), (220, 149), (228, 153), (236, 160), (256, 160), (256, 201), (234, 201), (222, 208)]
FANGS = {"ff": [(12, 40), (16, 35.6), (26, 35.6), (30, 39), (32.4, 43), (32.4, 48), (29, 51), (29, 60), (24, 62), (17, 61), (12, 54)],
         "fn": [(46, 40), (50, 35.6), (60, 35.6), (64, 41), (65, 47), (62, 53), (58, 58), (52, 61), (45.6, 61), (45.6, 44)]}
EYES = {"ef": [(20.6, 19.6), (27.4, 19.6), (27.4, 27), (20.6, 27)], "en": [(53.4, 19), (62.4, 19), (62.4, 27.6), (53.4, 27.6)]}
LICK = [(46, 56), (60, 57), (66, 52), (66, 70), (60, 70), (60, 77), (65, 78), (58, 80), (58, 87), (64, 88), (58, 90), (57, 95), (62, 98), (55, 101), (54, 107), (59, 111), (54, 119), (48, 124), (40, 128), (28, 128), (16, 120), (16, 109), (24, 106), (32, 103), (37, 92), (40, 76), (40, 62)]
DARK = [(80, 84), (103, 88), (118, 110), (117, 140), (120, 176), (127, 208), (118, 213), (108, 221), (96, 222), (86, 215), (78, 206), (78, 140), (72, 110)]
NUBS = [ellipse(64, 73.6, 6, 4.6), ellipse(63.6, 83.4, 6, 4.6), ellipse(63, 93.4, 6, 4.8), ellipse(59, 105, 5.6, 5)]


def build_parts(src):
    rig_chiton.tidy(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    base = new("base", ["k1", "k2", "k3", "k4"])
    base.fill(smooth_shape([(84, 214), (120, 200), (180, 206), (226, 200), (232, 216), (214, 232), (180, 240), (130, 242), (90, 236)]), BELLY)
    spines = {name: new("spine_" + name, [name]) for name in ("s3", "s4", "s5")}
    for (name, part), y in zip(spines.items(), (126, 154, 185)):
        part.fill([(72, y - 16), (96, y - 14), (96, y + 14), (72, y + 12)], SHADE, 2.4)
    plates = {f"p{k}": new(f"p{k}", [f"p{k}"]) for k in range(1, 9)}
    # Sotto quella davanti ogni placca continua liscia; dal lato della pancia sale dritta dal suo orlo vero, senza sporgere: cosi' quando
    # la colonna si alza si vede un orlo solo, e davanti c'e' la pancia.
    under = {"p1": [(66, 8), (92, 10), (112, 26), (110, 60), (100, 84), (84, 86), (74, 64), (62, 34)],
             "p2": [(99, 30), (120, 36), (138, 62), (136, 92), (124, 104), (112, 104), (106, 96), (102, 74), (99, 50)],
             "p3": [(114, 62), (140, 68), (154, 96), (150, 120), (136, 134), (122, 132), (118, 118), (115, 104), (112, 82)],
             "p4": [(122, 96), (150, 100), (158, 128), (152, 152), (136, 168), (124, 166), (118, 156), (119, 142), (119, 116)],
             "p5": [(127, 128), (154, 124), (166, 150), (166, 176), (150, 200), (136, 204), (129, 194), (125, 178), (125, 150)],
             "p6": [(142, 154), (170, 152), (188, 170), (190, 200), (178, 222), (160, 218), (144, 206), (134, 180)],
             "p7": [(160, 160), (196, 158), (216, 174), (220, 200), (212, 222), (186, 220), (168, 210), (160, 184)],
             "p8": [(188, 162), (208, 150), (232, 158), (240, 180), (234, 200), (212, 208), (196, 206), (184, 184)]}
    # Quelle della colonna stanno in un pezzo a parte, dietro la pancia: fra due placche aperte si vede la pelle scura, mai un bordo nascosto.
    behind = {}
    for name, points in under.items():
        if name in ("p2", "p3", "p4", "p5"):
            behind[name] = new("under_" + name, [name]).fill(smooth_shape(points), SHADE, 2.8)
        else:
            plates[name].fill(smooth_shape(points), SHADE, 2.8)
    tip = new("tip", ["tip"])
    tip.fill(smooth_shape([(204, 138), (226, 140), (238, 158), (236, 176), (220, 178), (206, 168), (200, 152)]), SHADE, 2.8)
    belly = new("belly", ["c5", "c4", "c3", "c2", "c1"])
    belly.fill(smooth_shape([(74, 66), (80, 44), (96, 34), (112, 44), (126, 68), (134, 110), (136, 150), (140, 190), (134, 222), (106, 232), (84, 224), (78, 190), (78, 140), (76, 100)]), BELLY, 2.6)
    for y in (92, 106, 122, 138, 156, 177, 199, 220):
        belly.stroke(curve([(82, y - 9), (96, y), (112, y), (134, y - 10)]), 2.2, (28, 27, 32))
    far, near, throat = new("far", ["jaw"]), new("cheek", ["jaw"]), new("mouth", ["jaw"])
    throat.fill(smooth_shape([(30, 30), (66, 28), (71, 60), (69, 90), (66, 110), (58, 121.6), (46, 122.6), (33, 114), (28, 96), (30, 60)]), INK)
    throat.fill(smooth_shape([(33, 32), (64, 30), (68, 60), (66, 90), (61, 108), (47, 116.6), (35, 109), (31, 94), (33, 60)]), (70, 26, 42))
    throat.fill(smooth_shape([(37, 34), (60, 34), (63, 60), (61, 84), (54, 98), (44, 98), (37, 84), (36, 60)]), (46, 16, 28))
    palate = new("palate", ["head"])      # il palato: resta alla testa quando la bocca si chiude, cosi' dietro le zanne non c'e' mai un buco
    palate.fill(smooth_shape([(20, 34), (40, 32), (66, 34), (69, 48), (66, 60), (50, 63), (34, 61), (25, 52), (19, 44)]), INK)
    palate.fill(smooth_shape([(24, 36), (40, 34), (64, 36), (66, 48), (63, 57), (50, 60), (36, 58), (28, 50)]), (46, 16, 28))
    far.fill([(28, 38), (40, 38), (40, 62), (36, 104), (27, 106)], SHADE, 2.6)
    near.fill(smooth_shape([(66, 34), (86, 32), (86, 58), (80, 84), (70, 106), (62, 112), (62, 90), (66, 60)]), SHADE)
    near.outlined = False      # sopra la guancia c'e' il cappuccio: un orlo li' sotto sarebbe una riga che va e viene
    dome = new("hood", ["head"])
    dome.fill([(14, 28), (30, 24), (62, 26), (68, 40), (66, 46), (46, 42), (30, 42), (14, 42)], SHADE)
    dome.fill(ellipse(23.4, 23, 6, 6), LIGHT)
    dome.fill(ellipse(57.8, 23, 7, 6.6), LIGHT)
    fangs = {n: new("fang_" + n, [n]) for n in FANGS}
    fangs["fn"].fill([(48, 34), (64, 34), (64, 46), (50, 46)], INK)
    fangs["ff"].fill([(15, 34), (30, 34), (30, 46), (16, 46)], INK)
    eyes = {n: new(n, [n]) for n in EYES}
    lick = new("lick", ["g1", "g2", "g3", "g4"])
    lick.fill(smooth_shape([(41, 48), (52, 42), (65, 47), (67, 60), (67, 86), (63, 104), (56, 118), (44, 126), (30, 124), (34, 108), (38, 92), (40, 70)]), INK)
    lick.fill(smooth_shape([(43, 50), (52, 45), (62, 49), (64, 60), (64, 84), (60, 102), (53, 115), (42, 123), (33, 120), (38, 108), (42, 92), (43, 70)]), TONGUE_DARK)
    lick.fill([(43, 58), (52, 54), (59, 62), (58, 86), (52, 104), (42, 106), (42, 90)], TONGUE)
    taken = np.zeros(src.shape[:2], bool)
    nubs = np.zeros(src.shape[:2], bool)
    for spot in NUBS:
        nubs |= poly_mask(spot) > 0.5
    for part, points in [(eyes[n], EYES[n]) for n in EYES] + [(fangs[n], FANGS[n]) for n in FANGS] + [(lick, LICK)]:
        mask = (poly_mask(points) > 0.5) & ~taken & (src[..., 3] > 0.5)
        if part is lick:
            pinkish = (src[..., 0] - src[..., 1]) > 0.10
            ink = src[..., :3].max(-1) < 0.20
            tip_line = np.zeros_like(mask)
            tip_line[int(106 * src.shape[0] / 256):] = True
            mask &= pinkish & (src[..., 0] > 0.42) | ~nubs & tip_line & (ink | (src[..., :3].min(-1) > 0.6))
        part.take_mask(src, mask)
        part.keeps, part.grow = True, 0.0
        taken |= mask
    # Il fondo rosso della bocca, e la pancia e la base, scure quasi come le righe: si danno a mano, lasciando alle placche la loro riga.
    tone = src[..., :3].max(-1)
    whole = src[..., 3] > 0.5
    pale = whole & (tone > 0.36)
    for part, points in ((throat, [(30, 42), (68, 42), (70, 100), (58, 118), (26, 110), (30, 62)]), (belly, DARK), (base, [(60, 206), (256, 196), (256, 256), (60, 256)])):
        mask = (poly_mask(points) > 0.5) & whole & ~taken
        mask &= src[..., 0] - src[..., 1] > 0.08 if part is throat else (tone < 0.36) & ~near_to(pale, 3.0)
        part.take_mask(src, mask)
        part.keeps, part.grow = True, 0.0
        taken |= mask
    rest = [(near, [(67, 54), (88, 54)] + HOOD[9:] + [(54, 118), (56, 100), (56, 88), (57, 72), (68, 68)]),
            (far, [(24, 50), (32, 50), (38, 60), (38, 74), (37, 86), (34, 98), (28, 106), (14, 108), (14, 66), (28, 62)]),
            (dome, HOOD[:8] + [(88, 54.6), (68, 55), (68, 44), (46, 41.4), (28, 41.4), (14, 42), (0, 42), (0, 0), (68, 0)]),
            (throat, [(28, 40), (68, 40), (68, 100), (56, 118), (28, 110)])]
    rest += [(plates["p1"], L1 + [(60, 86), (60, 0), (119, 0)]), (plates["p2"], L2 + [(100, 60), (110, 20), (141, 20)]), (plates["p3"], L3 + [(110, 90), (120, 50), (156, 60)]),
             (plates["p4"], L4 + [(120, 100), (165, 100)]), (plates["p5"], L5 + [(130, 140), (165, 140)]), (plates["p6"], L6 + [(140, 190), (160, 140), (180, 150)]),
             (plates["p7"], L7 + [(180, 200), (182, 150), (198, 150)]), (plates["p8"], L8 + [(214, 190), (196, 160), (194, 155)]), (tip, [(196, 116), (256, 116), (256, 172), (200, 156)]),
             (spines["s3"], [(56, 106), (81, 106), (81, 140), (56, 140)]), (spines["s4"], [(56, 140), (81, 140), (81, 171), (56, 171)]), (spines["s5"], [(56, 171), (81, 171), (81, 203), (56, 203)])] 
    rig_cut.share(src, rest, ink_max=INK_MAX, wide=3.4, crumb=8.0, without=taken, even=0.6)
    lids = []
    for side, (cx, cy, rx, ry) in (("far", (23.6, 23.2, 5.0, 5.4)), ("near", (57.8, 23, 6.0, 5.8))):
        lid = new("lid_" + side, ["lid_" + side])
        lid.fill([(cx - rx, cy - ry), (cx + rx, cy - ry), (cx + rx, cy + ry), (cx - rx, cy + ry)] if side == "near" else [(22.4, 17.8), (28.4, 17.6), (28.4, 28.6), (19.8, 28.6), (19.8, 21)], LIGHT)
        lid.stroke([(cx - (0.8 if side == "near" else 0.5) * rx, cy + 1.4), (cx + 0.8 * rx, cy + 1.4)], 2.4)
        lids.append(lid)
    parts = [base] + list(spines.values()) + [tip] + [plates[f"p{k}"] for k in (8, 7, 6)] + [behind[f"p{k}"] for k in (5, 4, 3, 2)] + [belly] + [plates[f"p{k}"] for k in (5, 4, 3, 2, 1)] + [palate, far, throat, lick, near, dome, fangs["ff"], fangs["fn"], eyes["ef"], eyes["en"]] + lids
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    w.chain(part.bones, 16.0 if part.name == "belly" else 14.0 if part.name == "base" else 6.0)


HULL = {
    "k1": [(64, 238), (70, 241), (90, 240)], "k2": [(120, 246), (140, 252), (158, 252)], "k3": [(178, 246), (192, 247), (202, 238)], "k4": [(216, 238), (228, 224), (236, 214)],
    "head": [(10, 36), (16, 24), (34, 9), (50, 3), (66, 4)], "jaw": [(28, 104), (56, 120), (70, 112)], "p1": [(92, 10), (108, 24)], "p2": [(124, 42), (140, 66)], "p3": [(146, 82), (156, 104)], "p4": [(158, 126), (159, 144)],
    "p8": [(242, 170), (244, 198)], "tip": [(202, 122), (220, 132), (236, 152)], "c5": [(82, 212)],
}


def clips():
    return rig_chiton_tower.clips(rig_chiton.Body(BONES, HULL, (150, 150)))
