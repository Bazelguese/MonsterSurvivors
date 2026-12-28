"""Ricetta del cuculo, stadio 2: un rapace rosa e spelacchiato, posato ad ali spalancate, che strilla. Ogni penna grande ha il suo osso,
cosi' l'ala si chiude davvero; il becco si chiude dal gancio di sotto. Si sforna con python3 tools/rig_bake.py cuculo_2."""

import numpy as np

import rig_cuckoo_actor
import rig_dots
import rig_moves
from rig_core import RES, Part, dust, ellipse, near_to, smooth_shape, step, wipe
from rig_float import off_ground
from rig_four import Four

NAME = "cuculo_2"
PICTURE = "cuculo_2"
BLOCK = 1.0
INK = (3, 13, 6)
INK_MAX = 0.1
PINK = (221, 132, 146)
DUSK = (168, 92, 109)
SLATE = (47, 53, 66)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (106, 248), (106, 180)),
    ("chest", "body", (106, 200), (78, 156)),
    ("head", "chest", (74, 156), (46, 132)),
    ("beak", "head", (40, 139), (4, 138)),
    ("jaw", "head", (48, 158), (20, 191)),
    ("crest", "head", (56, 129), (91, 114)),
    ("lid_near", "head", (48, 130), (48, 149)),
    ("ruff", "chest", (104, 146), (120, 98)),
    ("na", "chest", (110, 162), (152, 146)), ("nb", "na", (152, 146), (176, 118)),
    ("n1", "nb", (172, 112), (178, 84)), ("n2", "nb", (186, 106), (219, 63)), ("n3", "nb", (192, 104), (251, 70)), ("n4", "nb", (190, 114), (251, 106)), ("n5", "nb", (184, 128), (231, 127)),
    ("n6", "na", (174, 143), (208, 147)), ("n7", "na", (163, 156), (204, 157)), ("n8", "na", (147, 171), (176, 173)), ("n9", "na", (134, 181), (170, 182)), ("n10", "na", (122, 188), (154, 193)),
    ("fa", "chest", (66, 142), (42, 112)), ("f1", "fa", (32, 106), (33, 81)), ("f2", "fa", (42, 104), (65, 64)), ("f3", "fa", (56, 98), (92, 70)), ("f4", "fa", (60, 102), (89, 88)),
    ("tail1", "body", (134, 204), (166, 207)), ("tail2", "tail1", (166, 207), (204, 203)),
    ("hn1", "body", (118, 200), (133, 221)), ("hn2", "hn1", (133, 221), (135, 241)), ("hn3", "hn2", (135, 241), (116, 248)),
    ("hf1", "body", (86, 200), (77, 221)), ("hf2", "hf1", (77, 221), (83, 238)), ("hf3", "hf2", (83, 238), (56, 243)),
]
LEGS = [("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("crest", 0.35, 150.0, 9.0), ("tail1", 0.15, 150.0, 11.0), ("tail2", 0.25, 120.0, 9.0)] + [(name, 0.12, 150.0, 11.0) for name in ("n2", "n3", "n4", "n5", "n6", "n7", "f2", "f3")]

WING = [(104, 156), (113, 155.4), (122, 152.6), (131, 149.8), (138, 147), (141, 144), (147, 137), (149, 134), (151, 126), (154, 114), (157, 103), (164, 103), (168, 90), (173, 79), (181, 81), (181, 94), (186, 82), (190, 74), (206, 66), (214, 60), (223, 60), (222, 66), (212, 80), (206, 86), (220, 82), (232, 79), (246, 68), (255, 67), (252, 76), (246, 86), (236, 95), (234, 101), (222, 104.5), (240, 105), (250, 102), (255, 103), (253, 109), (246, 114), (239, 118), (222, 119), (216, 123), (234, 124), (234, 128), (224, 133), (208, 138), (200, 142), (208, 142), (211, 147), (210, 151), (198, 154), (206, 155), (206, 160), (196, 166), (184, 170), (178, 170), (178, 174), (172, 178), (171, 183), (160, 187.4), (150, 188.6), (156, 190.4), (156, 195.6), (148, 197.2), (140, 196.4), (132, 198), (124, 196.6), (114, 194.8), (99, 195), (96, 192.6), (107, 189), (101, 184.6), (109, 180), (99.6, 175), (107, 169), (98, 164), (106, 160)]
FAR = [(20, 126), (19, 96), (28, 82), (34, 77), (38, 80), (44, 68), (52, 62), (68, 61), (62, 74), (55, 80), (55, 85), (62, 81), (70, 74), (80, 69), (95, 68), (90, 76), (80, 84), (92, 85), (91, 91), (84, 95.6), (77, 97), (74, 98.6), (72.6, 101.6), (69, 104), (63, 106), (58.6, 108.6), (55.4, 113), (55, 108.6), (52, 108.6), (49.4, 112.6), (45.6, 117), (45.8, 122), (44, 122.6), (36, 122.2), (32, 123.4), (29.4, 126.4), (27, 128.6)]
HEAD = [(27.4, 130.2), (29.4, 126.4), (32, 123.4), (36, 122.2), (43, 121.8), (44, 123), (46.4, 124.4), (49, 125.6), (52, 125.6), (55, 124.6), (58, 122.8), (66, 121), (70, 119.6), (76, 116), (85, 112.4), (93, 112.4), (93, 116.6), (88, 121), (82, 125), (76, 128), (72, 130.4), (76, 130.8), (84, 131.2), (84, 135.4), (80, 137.6), (74, 139.4), (72, 140), (73.6, 145), (74, 148.4), (70.4, 148.6), (70, 150.4), (78.8, 150.4), (78.6, 153), (77, 154.6), (80, 154.8), (80, 157.6), (76, 158.6), (76, 160.2), (73, 160.4), (66, 161.6), (61, 164.8), (60.4, 168), (57, 170.6), (53, 172.4), (50, 170), (46, 171), (44.4, 169), (45.6, 164.4), (48, 161.6), (50, 158), (50, 153), (47, 151.4), (40, 148.6), (38.6, 147), (40, 142), (38.4, 138), (36, 134), (33, 131.4)]
BEAK = [(1, 141.5), (1, 134), (4, 130.4), (10, 128.6), (20, 127.4), (26, 128.4), (28, 129.6), (33, 131.2), (36, 134), (38.4, 138), (40, 142), (39.4, 147), (37, 146.6), (35, 144), (31, 143.4), (26, 142.2), (20, 140.6), (14, 140.2), (8, 141.2)]
JAW = [(44.6, 168), (44.4, 171.6), (42, 174.4), (38, 178.4), (34, 182), (34, 184.6), (30, 187.6), (25, 191), (23, 194), (19, 194), (17, 191), (17, 185), (20, 185), (21, 187), (24, 185.4), (29, 181), (34, 176.4), (39, 172.4)]
MOUTH = [(12, 139.4), (20, 139), (40, 141), (41, 147), (48, 150.6), (51, 153), (51, 159), (48, 162.6), (46, 168.8), (39, 173), (34, 177), (29, 182), (24, 186), (21, 188), (17, 188), (17.6, 180), (20, 174), (22.6, 166), (22.6, 158), (21, 150), (18, 145.6)]
TAIL = [(147, 197.4), (186, 197), (189, 194.6), (193, 195), (194.6, 199), (207, 199.6), (207, 203), (192, 210), (192, 213.4), (195.6, 213.6), (195, 218), (180, 222.8), (172, 223), (171, 226), (160, 221.8), (148, 217.4), (142, 212.4), (139, 208), (138.6, 203), (140, 197)]
LEG = [(98, 194), (104, 192), (114, 192.6), (124, 195), (132, 197.6), (140, 196.6), (139, 208), (137, 212), (136.6, 219), (142, 219), (142, 237), (153, 237), (154, 246), (147, 253), (138, 254), (134, 256), (112, 256), (110, 245), (115, 239), (128, 239), (128, 233), (118, 232), (108, 229), (101, 222), (101.4, 219.6), (102, 208), (100, 200)]
LEG_FAR = [(59.6, 209), (62, 208), (66, 212), (72, 217), (84, 218.6), (89.4, 220), (92, 227), (89, 232), (89, 235), (95, 235), (95, 246), (84, 249), (66, 250), (49, 248), (49, 236), (60, 233), (73, 233), (75, 231), (66, 230), (58, 224), (57, 212)]


def build_parts(src):
    dust(src)
    wipe(src, [(202, 120), (220, 120), (220, 129), (202, 129)], [(136, 134), (150, 134), (150, 147), (136, 147)], [(143, 186), (151, 186), (151, 199), (143, 199)], [(176, 209), (194, 209), (194, 216), (176, 216)])
    # Il filo chiaro di carta rimasto sul bordo diventa contorno.
    whole = src[..., 3] > 0.05
    rgb = src[..., :3]
    pale = whole & near_to(~whole, 1.7) & (rgb.max(-1) - rgb.min(-1) < 0.1) & (rgb.min(-1) > 0.32)
    # Anche i granelli chiari rimasti in mezzo, tranne la luce dell'occhio.
    grey = whole & (rgb.max(-1) - rgb.min(-1) < 0.12) & (rgb.min(-1) > 0.4)
    grey[int(128 * RES):int(150 * RES), int(38 * RES):int(58 * RES)] = False
    src[pale | grey, :3] = np.array(INK) / 255.0
    own = {"keeps": True, "grow": 4.0, "line": 3.0}
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: c.max(-1) > 0.55
    far = new("wing_far", ["fa", "f1", "f2", "f3", "f4"]).reach(**own).take(src, FAR)
    far.fill(smooth_shape([(30, 118), (48, 106), (62, 114), (80, 140), (74, 156), (56, 150), (36, 132)]), DUSK)
    tail = new("tail", ["tail1", "tail2"]).reach(outlined=False, **own).take(src, TAIL).fill(smooth_shape([(144, 199), (130, 194), (118, 204), (126, 214), (144, 213)]), DUSK)
    leg_far = new("leg_far", ["hf1", "hf2", "hf3"]).reach(**own).take(src, LEG_FAR).fill(smooth_shape([(62, 212), (66, 196), (84, 190), (98, 200), (96, 216), (84, 222), (68, 222)]), (110, 62, 76))
    # La riga nera in cima alla coscia e' dell'ala: quando l'ala si alza non deve restare li'.
    skin = src.copy()
    seam = skin[..., :3].max(-1) < 0.3
    seam[int(199.5 * RES):] = False
    skin[seam, :3] = np.array(DUSK) / 255.0
    leg = new("leg", ["hn1", "hn2", "hn3"]).reach(outlined=False, **own).take(skin, LEG).fill(smooth_shape([(101, 202), (104, 184), (120, 179), (128, 187), (129, 199)]), DUSK)
    wing = new("wing", ["na", "nb", "n1", "n2", "n3", "n4", "n5", "n6", "n7", "n8", "n9", "n10"]).reach(keeps=True, grow=3.0).take(src, WING)
    head = new("head", ["head", "crest"]).reach(keeps=True, grow=2.0).take(src, HEAD)
    head.fill(smooth_shape([(34, 130), (24, 131), (18, 136), (28, 142), (42, 148)]), PINK)
    mouth = new("mouth", ["beak", "jaw"]).reach(outlined=False, keeps=True, grow=3.0).take(src, MOUTH).fill(smooth_shape([(22, 136), (40, 136), (54, 148), (56, 162), (44, 174), (24, 190), (20, 186), (40, 160)]), (196, 0, 92))
    jaw = new("jaw", ["jaw"]).reach(outlined=False, keeps=True, grow=2.0).take(src, JAW).fill(ellipse(46.5, 165, 3.5, 5), (112, 60, 80))
    beak = new("beak", ["beak"]).reach(keeps=True, grow=0.0).take(src, BEAK)
    body = new("body", ["body", "chest", "ruff", "head"])
    body.reach(**own)
    body.fill(smooth_shape([(44, 176), (44, 156), (52, 138), (70, 124), (92, 112), (116, 116), (136, 138), (146, 160), (146, 186), (138, 206), (118, 216), (92, 216), (66, 210), (50, 196)]), DUSK)
    body.fill(smooth_shape([(56, 172), (60, 152), (80, 132), (110, 128), (122, 146), (112, 166), (90, 180), (70, 184)]), PINK)
    # Sotto l'ala il fianco ha le sue penne: si vede quando l'ala si alza.
    for x, y, long, c in ((112, 158, 24, (196, 112, 127)), (121, 170, 22, (196, 112, 127)), (106, 172, 22, (206, 120, 134)), (116, 184, 24, (140, 78, 95)), (126, 186, 17, (140, 78, 95)), (104, 188, 20, (140, 78, 95)), (112, 199, 26, SLATE), (128, 199, 13, SLATE), (98, 201, 16, SLATE)):
        body.fill([(x - 5, y - 3), (x + 2, y - 5), (x + 0.6 * long, y + 1), (x + long, y + 9), (x + 0.55 * long, y + 7), (x + 0.4 * long, y + 10), (x + 0.2 * long, y + 5), (x - 2, y + 4)], c)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, tail, leg_far, leg, wing, head, mouth, jaw, beak])
    # In basso e' dritta: anche a meta' l'occhio e' tagliato da una riga. Chiusa copre tutto il rosso.
    lid = new("lid", ["lid_near"])
    lid.fill([(37.8, 140), (39.6, 133.6), (43, 130.4), (49, 129.6), (54, 132), (57.4, 137), (57.4, 143), (54.6, 148.6), (41.6, 148.6), (38.8, 145)], PINK)
    lid.fill([(38.6, 142.6), (57.4, 142.6), (54.6, 148.6), (41.6, 148.6)], (190, 108, 124))
    lid.stroke([(40.6, 146.2), (45, 147.2), (51, 147.2), (55.4, 146)], 2.8)
    # L'ala vicina sta davanti a tutto: ci si ripara la testa.
    parts = [far, tail, leg_far, body, leg, mouth, jaw, head, beak, lid, wing]
    rig_dots.sweep(src, parts)
    return parts


CORNER = np.array([48.0, 158.0])


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        tuft = np.maximum(step(60, 74, x) * step(130, 126, y), step(70, 78, x) * step(142, 138, y))
        w.put("crest", tuft).put("head", 1 - tuft)
    elif part.name == "mouth":
        # Fra il becco di sopra e il gancio di sotto, ad angolo attorno alla commessura.
        a = np.degrees(np.arctan2(y - CORNER[1], CORNER[0] - x))
        down = step(-22, 46, a)
        w.put("beak", 1 - down).put("jaw", down)
    elif part.name == "body":
        up = step(208, 178, y + 0.25 * (x - 80))
        hackle = step(0, 22, (x - 84) * 0.45 + (132 - y) * 0.9) * step(150, 128, y)
        nape = 0.6 * step(76, 58, x) * step(132, 122, y)
        hackle = hackle * (1 - nape)
        w.put("head", nape).put("ruff", hackle).put("chest", up * (1 - hackle - nape)).put("body", (1 - up) * (1 - hackle - nape))
    elif part.name in ("wing", "wing_far"):
        w.chain(part.bones, 5.0)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name in ("leg", "leg_far"):
        w.leg(part.bones, -7.0, 0.0)


def clips():
    r = Four(BONES, hip=(118, 206), shoulder=(84, 206), middle=(106, 176), down=16.0)
    made = rig_cuckoo_actor.clips(r)
    for name, clip in made.items():
        off_ground({name: clip}, BONES, PICTURE, room={"cade": -13.0, "si_rialza": -23.0, "piomba": -20.0}.get(name, 0.0), legs=LEGS, extra=[((96, 214), "body"), ((130, 212), "body"), ((64, 208), "chest")])
    return rig_cuckoo_actor.turned(made)
