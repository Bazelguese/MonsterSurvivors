"""Ricetta del casuario, stadio 3: un ariete nero col muso a cuneo sotto un elmo di cristallo, artigli e mazza di cristallo.
Nero su nero: i tagli passano dentro il pelo e i due lati seguono lo stesso osso. Elmo, mazza e unghie sono rigidi: un osso solo ciascuno.
Si sforna con python3 tools/rig_bake.py casuario_3."""

import rig_cassowary_ram
import rig_cut
import rig_dots
import rig_moves
from rig_cassowary import Strider, give, lids, maw, no_halo
from rig_core import Part, ellipse, smooth_shape, step

NAME = "casuario_3"
PICTURE = "casuario_3"
BLOCK = 2.0
INK = (3, 2, 2)
INK_MAX = 0.05
INK_REACH = 5.6
SPUR = 7.0
CRUMBS = 6
FUR, DARK, PALE, RED = (53, 45, 39), (26, 24, 22), (124, 98, 82), (110, 36, 26)
DEEP, LIDS = (66, 20, 16), (46, 39, 34)
ROLES = {**rig_moves.ROLES, "tail": "coda"}      # da élite

BONES = [
    ("body", None, (140, 186), (140, 150)),
    ("chest", "body", (128, 156), (96, 150)),
    ("n1", "chest", (106, 146), (96, 144)), ("n2", "n1", (96, 144), (87, 142)),
    ("head", "n2", (86, 141), (30, 150)),
    ("jaw", "head", (82, 149), (42, 152)),
    ("helm", "head", (78, 126), (6, 142)),
    ("lid_near", "head", (69, 121.4), (69, 137.6)), ("lid_near_low", "head", (69, 144.2), (69, 137.6)),
    ("arm", "chest", (109, 160), (104, 184)), ("armf", "chest", (80, 160), (74, 186)),
    ("tail1", "body", (166, 142), (184, 131)), ("tail2", "tail1", (184, 131), (199, 123)), ("tail3", "tail2", (199, 123), (212, 117)),
    ("club", "tail3", (210, 118), (250, 104)),
    ("hn1", "body", (146, 158), (165, 203)), ("hn2", "hn1", (165, 203), (161, 228)), ("hn3", "hn2", (161, 228), (134, 247)),
    ("hf1", "body", (112, 164), (124, 177)), ("hf2", "hf1", (124, 177), (120, 220)), ("hf3", "hf2", (120, 220), (90, 236)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail2", 0.08, 120.0, 13.0), ("tail3", 0.12, 110.0, 12.0), ("arm", 0.2, 170.0, 12.0), ("armf", 0.2, 160.0, 12.0)]

HELM = [(0, 140), (28, 148), (30, 141.4), (42, 138.6), (53, 135.6), (57, 127.4), (62, 121), (70, 118.6), (78, 121), (83, 126.6), (100, 129), (106, 128.6), (112, 121), (118, 114), (146, 60), (146, 40), (120, 44), (0, 120)]
BIRD = [(20, 118), (96, 118), (99, 132), (97, 146), (93, 155), (87, 156), (84, 154.4), (66, 156), (20, 157)]
JAW = [(37.4, 149.4), (60, 149.3), (77, 149.2), (81.4, 150), (81.4, 153), (72, 157), (37.4, 157)]
CLUB = [(194, 92), (258, 78), (258, 142), (208, 142), (209.6, 129), (214.4, 124), (215.6, 117.6), (212, 112.6), (205, 112), (198, 112.4), (194, 110)]
ARM = [(94, 186), (94.6, 172), (97, 165), (102, 160.6), (112, 160), (118.4, 164), (120.4, 170), (117, 175), (116, 182), (112, 186)]
ARM_FAR = [(60, 164), (70, 161), (76, 157), (79, 160), (82, 169), (86.4, 176), (88, 186), (60, 190)]
LEG = [(131, 190), (127.4, 178), (126.6, 166), (129, 158), (133, 150), (139, 142), (160, 140), (165, 150), (163.6, 164), (164, 176), (170, 184), (180, 200), (182, 256), (120, 256), (121, 243), (127, 236), (131.4, 229), (136, 222.6), (152, 218), (150, 206), (134, 196)]
LEG_FAR = [(92, 183), (110, 186), (116, 182.4), (124, 182.4), (127, 192), (140, 200), (134, 222), (131, 228), (126, 236), (119, 243), (116, 246), (78, 246), (78, 226), (96, 210), (112, 204), (94, 190)]


def build_parts(src):
    no_halo(src, INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.6, grow=0.0)
    leg, leg_far = new("leg_near", ["body", "hn1", "hn2", "hn3"]), new("leg_far", ["hf1", "hf2", "hf3"])
    leg.fill(smooth_shape([(129, 178), (128, 164), (136, 153), (152, 150), (163, 156), (164, 172), (158, 186), (140, 188)]), DARK)
    leg_far.fill(smooth_shape([(92, 182), (94, 168), (104, 158), (118, 158), (128, 168), (127, 180), (121, 192), (104, 194)]), DARK)
    leg.stroke([(128, 152), (126.6, 166), (127.2, 180), (131, 189)], 3.0, INK)
    leg_far.fill([(126, 221), (137, 225), (134, 237), (127, 246), (117, 240)], INK)
    arm, arm_far = new("arm_near", ["chest", "arm"]), new("arm_far", ["armf"])
    arm_far.fill(smooth_shape([(70, 166), (72, 156), (80, 151), (90, 154), (92, 166), (86, 174), (76, 172)]), DARK)
    body = new("body", ["body", "chest", "tail1", "tail2", "tail3"])
    body.fill(smooth_shape([(80, 160), (79, 144), (86, 132), (104, 122), (140, 122), (166, 136), (168, 160), (162, 173), (140, 182), (118, 183), (98, 179), (86, 172)]), DARK)
    body.fill(smooth_shape([(116, 176), (124, 171), (144, 171), (163, 164), (164, 171), (142, 181), (120, 182)]), PALE)
    # La coda continua dentro la mazza.
    body.fill(smooth_shape([(196, 116), (206, 109), (218, 108), (226, 114), (222, 122), (208, 130), (196, 132)]), FUR)
    bird = new("bird", ["chest", "n1", "n2", "head"])
    bird.fill(smooth_shape([(36, 140), (52, 124), (70, 112), (90, 114), (100, 124), (96, 136), (70, 140)]), DARK)
    # La mandibola e' quella vera del disegno (la striscia chiara sotto il becco), incernierata sotto l'occhio; il resto sta nascosto dietro la guancia.
    jaw = new("jaw", ["jaw"]).reach(keeps=True)
    jaw.fill([(62, 154.4), (66, 146), (88, 143), (93, 148), (91, 155), (72, 156.4)], DARK)
    jaw.fill([(44, 149.8), (50, 146.4), (66, 144.4), (80, 145), (80, 150)], RED)
    jaw.outlined = False
    mouth = maw(["head", "jaw"], [(49, 142.4), (60, 139), (80, 141), (84, 146), (82, 152.4), (60, 152.8), (44, 152.4), (53, 147.6)], DEEP, BLOCK, INK)
    helm, club = new("helm", ["helm"]), new("club", ["club"])
    rig_cut.share(src, [(helm, HELM), (jaw, JAW), (club, CLUB), (arm, ARM), (leg, LEG), (bird, BIRD), (body, None), (arm_far, ARM_FAR), (leg_far, LEG_FAR)], INK_MAX, 5.0, even=0.6)
    give(src, jaw, [bird], [(36.8, 150.6), (44, 148.6), (44, 157), (36.8, 157)])
    give(src, leg_far, [body], [(110, 183.6), (127, 183.6), (127, 192), (110, 192)])
    eyes = lids("lid_near", smooth_shape([(57.6, 137), (58.4, 129), (63, 123.4), (70, 121.4), (76.6, 123.6), (80.6, 130), (81, 137), (75, 139), (69, 139.4), (63, 139)]), smooth_shape([(57.6, 137), (63, 136.6), (69, 137), (75, 136.6), (81, 136.4), (79, 141.4), (74, 144), (65, 144.2), (59.6, 141.8)]),
                [(59.4, 137.4), (64, 138.4), (69.4, 138.8), (75, 138.2), (80, 137)], LIDS, LIDS, BLOCK / 2, (0, 0, 0))
    parts = [leg_far, arm_far, body, club, mouth, jaw, bird, *eyes, helm, leg, arm]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bird":
        along = x + 0.35 * (y - 142)
        body, head = step(91, 98, along), step(89, 82, along)
        w.chain(["n1", "n2"], 4.0, (1 - head) * (1 - body))
        w.put("chest", body).put("head", head)
    elif part.name == "mouth":
        low = step(145, 150, y)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "body":
        front = step(150, 112, x + 0.15 * (y - 150))
        tail = step(160, 178, x + 0.3 * (136 - y))
        w.chain(["tail1", "tail2", "tail3"], 6.0, tail)
        w.put("chest", front * (1 - tail)).put("body", (1 - front) * (1 - tail))
    elif part.name == "leg_near":
        up = step(166, 142, y)
        solid = step(214, 223, y)
        w.chain(["hn1", "hn2"], 6.0, (1 - up) * (1 - solid))
        w.put("hn3", solid).put("body", up)
    elif part.name == "leg_far":
        solid = step(206, 214, y)
        w.chain(["hf1", "hf2"], 5.0, 1 - solid).add("hf3", solid)
    elif part.name == "arm_near":
        up = step(168, 160, y)
        w.put("chest", up).put("arm", 1 - up)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_cassowary_ram.clips(Strider(BONES, neck=("n1", "n2"), middle=(134, 150), shoulder=(112, 200), whip=(0.4, 0.34, 0.26), late=0.045), PICTURE)
