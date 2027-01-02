"""Ricetta del casuario, stadio 2: un corridore a righe, collo a esse, braccine, coda da dinosauro e un corno di cristallo.
La coscia vicina sta davanti al corpo e in alto si fonde con lui (stesso osso); testa e collo sono un pezzo solo, tagliato sul petto.
Si sforna con python3 tools/rig_bake.py casuario_2."""

import rig_cassowary_runner
import rig_cut
import rig_dots
import rig_moves
from rig_cassowary import Strider, give, lids, maw
from rig_core import Part, ellipse, smooth_shape, step

NAME = "casuario_2"
PICTURE = "casuario_2"
BLOCK = 2.0
INK = (6, 2, 0)
INK_MAX = 0.1
INK_REACH = 5.0
SPUR = 7.0
CRUMBS = 6
FUR, DARK, SAND, CREAM, SHIN, FARSHIN = (82, 67, 45), (57, 45, 28), (186, 153, 103), (228, 187, 146), (60, 46, 30), (54, 41, 25)
HEAD, RED = (80, 65, 47), (120, 40, 26)
DEEP, CHEEK, SHUT = (78, 24, 18), (92, 75, 50), (12, 6, 2)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (126, 176), (126, 140)),
    ("chest", "body", (112, 142), (62, 138)),
    ("n1", "chest", (64, 124), (62, 110)), ("n2", "n1", (62, 110), (63, 99)), ("n3", "n2", (63, 99), (66, 88)),
    ("head", "n3", (68, 84), (50, 20)),
    ("jaw", "head", (62, 87), (38, 90)),
    ("lid_near", "head", (67, 54.4), (67, 73)), ("lid_near_low", "head", (67, 80.6), (67, 73)), ("lid_far", "head", (24.6, 51.6), (24.6, 67)), ("lid_far_low", "head", (24.6, 74), (24.6, 67)),
    ("arm", "chest", (84, 144), (78, 176)), ("armf", "chest", (53, 142), (40, 174)),
    ("tail1", "body", (148, 134), (172, 124)), ("tail2", "tail1", (172, 124), (194, 112)), ("tail3", "tail2", (194, 112), (216, 101)), ("tail4", "tail3", (216, 101), (240, 88)),
    ("hn1", "body", (127, 146), (147, 197)), ("hn2", "hn1", (147, 197), (144, 226)), ("hn3", "hn2", (144, 226), (116, 246)),
    ("hf1", "body", (98, 148), (98, 197)), ("hf2", "hf1", (98, 197), (96, 221)), ("hf3", "hf2", (96, 221), (66, 238)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail2", 0.12, 150.0, 12.0), ("tail3", 0.2, 130.0, 11.0), ("tail4", 0.3, 120.0, 10.0), ("arm", 0.25, 190.0, 11.0), ("armf", 0.25, 180.0, 11.0)]

BIRD = [(0, 0), (120, 0), (120, 80), (86, 92), (80, 96), (77.6, 100), (76.4, 108), (77.4, 114), (79.4, 121), (40, 121), (50, 100), (46, 94), (30, 94), (0, 94)]
JAW = [(36, 87.0), (62.5, 87.0), (62.5, 90), (52, 92.6), (46, 94), (36, 94)]
ARM = [(69, 170), (69.5, 161), (72, 157), (78, 152.6), (80, 147), (84, 143.5), (90, 143), (93, 150), (93, 156), (88, 159), (86.5, 170), (86.5, 176), (80, 176), (78, 178), (71, 178)]
ARM_FAR = [(36, 130), (43, 130), (45.4, 137), (45.4, 146), (49, 153), (53, 158.6), (60, 162), (56, 184), (24, 184), (24, 154), (38, 146)]
LEG = [(105, 184), (103.6, 160), (105, 146), (109, 134), (114, 127), (148.6, 127), (149.6, 140), (147.6, 154), (144, 166), (152, 170), (170, 200), (170, 256), (100, 256), (110, 238), (111, 226), (132, 216), (126, 202), (110, 192)]
LEG_FAR = [(60, 166), (66, 168), (70, 180), (84, 178.4), (100, 178.4), (103, 182), (112, 196), (110, 216), (111, 238), (104, 250), (48, 250), (48, 230), (72, 216), (80, 202), (58, 184)]


def build_parts(src):
    grey = lambda c: (c.max(-1) > 0.3) & (c.max(-1) - c.min(-1) < 0.12)
    rig_cut.repaint(src, [(101.2, 150), (105, 150), (105.4, 184), (101.2, 184)], INK, lambda c: c.max(-1) > 0.38)
    rig_cut.repaint(src, [(66, 150), (78, 150), (78, 163), (66, 163)], SAND, grey)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.0, grow=0.0)
    leg, leg_far = new("leg_near", ["body", "hn1", "hn2", "hn3"]), new("leg_far", ["hf1", "hf2", "hf3"])
    leg_far.fill(smooth_shape([(62, 178), (66, 156), (82, 142), (99, 142), (107, 154), (105, 168), (100, 180), (84, 190)]), FARSHIN)
    leg.fill(smooth_shape([(106, 142), (118, 134), (147, 134), (149, 150), (144, 168), (124, 182), (110, 182), (103.4, 168), (103, 150)]), DARK)
    leg.stroke([(103, 146), (101.8, 160), (102.4, 174), (104, 182)], 3.0, INK)
    arm, arm_far = new("arm_near", ["chest", "arm"]), new("arm_far", ["armf"])
    arm_far.fill(smooth_shape([(42, 150), (44, 136), (54, 132), (66, 138), (66, 154), (54, 164), (44, 160)]), DARK)
    body = new("body", ["body", "chest", "tail1", "tail2", "tail3", "tail4"])
    # Sotto la coscia, il braccio e il collo il corpo continua: bruno sopra, pancia chiara sotto.
    under = [(60, 150), (70, 136), (100, 122), (152, 122), (154, 150), (150, 168), (132, 175), (104, 176), (82, 174), (68, 168)]
    body.fill(smooth_shape(under), FUR)
    body.fill(smooth_shape([(66, 152), (76, 150), (86, 158), (104, 158), (124, 156), (152, 148), (150, 168), (132, 175), (104, 176), (82, 174), (68, 168)]), SAND)
    body.fill(smooth_shape([(50, 128), (51, 117), (57, 111), (68, 109), (77, 111), (82, 120), (80, 134), (54, 134)]), SAND)
    body.fill(smooth_shape([(66, 134), (66, 116), (70, 110), (79, 111), (84, 122), (82, 134)]), DARK)
    bird = new("bird", ["chest", "n1", "n2", "n3", "head"])
    jaw = new("jaw", ["jaw"])
    jaw.fill([(50, 93.4), (56, 86), (70, 82), (73, 86), (71, 90.6), (66, 92.4), (60, 93.6)], SAND)
    jaw.fill([(63, 90), (63, 80), (48, 80), (38, 84), (37, 90)], RED)
    jaw.outlined = False
    mouth = maw(["head", "jaw"], [(40, 81), (56, 78.4), (66, 80), (67, 88), (62, 91), (54, 91.4), (41, 90)], DEEP, BLOCK, INK)
    rig_cut.share(src, [(jaw, JAW), (arm, ARM), (leg, LEG), (bird, BIRD), (body, None), (arm_far, ARM_FAR), (leg_far, LEG_FAR)], INK_MAX, 4.2, even=0.6)
    give(src, leg, [body], [(101.8, 164), (106, 164), (106, 176), (101.8, 176)])
    give(src, leg_far, [body], [(84, 177.6), (102.6, 177.6), (103, 184), (84, 184)])
    give(src, arm_far, [body], [(38, 126), (44.0, 126), (45, 140), (45, 151), (38, 152)])
    eyes = lids("lid_near", smooth_shape([(53.6, 72), (54.4, 63), (60, 56.4), (68, 54.4), (74, 57.6), (77.6, 65), (78.6, 72), (73, 74.6), (66.6, 75), (60, 74.4)]), smooth_shape([(53.6, 72.6), (60, 72), (67, 72.4), (73, 72), (79.4, 72), (77, 77.4), (71, 80.4), (63, 80.6), (56.6, 77.6)]),
                [(55.4, 73), (61, 74), (67, 74.4), (73, 73.8), (78.4, 72.6)], HEAD, CHEEK, BLOCK / 2, SHUT)
    eyes += lids("lid_far", ellipse(24.6, 60.6, 6.2, 9.0), smooth_shape([(19, 67), (30, 67), (29, 72), (24.6, 74), (20, 72)]), [(19.6, 67.4), (24.4, 68.2), (29.6, 67.4)], HEAD, HEAD, BLOCK / 2, SHUT, 2.6)
    parts = [leg_far, arm_far, body, mouth, jaw, bird, leg, arm, *eyes]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bird":
        body, head = step(112, 122, y), step(96, 86, y)
        head = head + (1 - head) * step(56, 48, x) * step(102, 94, y)
        w.chain(["n1", "n2", "n3"], 5.0, (1 - head) * (1 - body))
        w.put("chest", body).put("head", head)
    elif part.name == "mouth":
        low = step(83, 88, y)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "body":
        front = step(128, 84, x + 0.15 * (y - 140))
        tail = step(142, 164, x + 0.3 * (120 - y))
        w.chain(["tail1", "tail2", "tail3", "tail4"], 9.0, tail)
        w.put("chest", front * (1 - tail)).put("body", (1 - front) * (1 - tail))
    elif part.name == "leg_near":
        up = step(154, 128, y)
        solid = step(214, 223, y)
        w.chain(["hn1", "hn2"], 6.0, (1 - up) * (1 - solid))
        w.put("hn3", solid).put("body", up)
    elif part.name == "leg_far":
        solid = step(210, 219, y)
        w.chain(["hf1", "hf2"], 6.0, 1 - solid).add("hf3", solid)
    elif part.name == "arm_near":
        up = step(152, 144, y)
        w.put("chest", up).put("arm", 1 - up)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_moves.softly(rig_cassowary_runner.clips(Strider(BONES, neck=("n1", "n2", "n3"), middle=(124, 136), shoulder=(98, 200), whip=(0.34, 0.26, 0.22, 0.18), late=0.035), PICTURE), BONES, teme=0.55)
