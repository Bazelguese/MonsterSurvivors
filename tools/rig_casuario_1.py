"""Ricetta del casuario, stadio 1: un pulcino tondo a righe su due zampe grosse, col collo dritto e una punta di cristallo in testa.
Testa e collo sono un pezzo solo davanti al corpo; dove il collo entra nel petto i due pezzi seguono lo stesso osso, cosi' il taglio non si vede.
Si sforna con python3 tools/rig_bake.py casuario_1."""

import rig_cassowary_chick
import rig_cut
import rig_dots
import rig_moves
from rig_cassowary import Strider, give, lids, maw
from rig_core import Part, ellipse, smooth_shape, step

NAME = "casuario_1"
PICTURE = "casuario_1"
BLOCK = 2.0
INK = (4, 3, 2)
INK_MAX = 0.085
INK_REACH = 3.4
SPUR = 5.0
CRUMBS = 6
BROWN, BARK, CREAM, SAND = (72, 59, 38), (44, 31, 24), (233, 216, 165), (178, 156, 138)
HEAD, LEG, LEG_DARK, LEG_LIGHT, BEAK, RED = (93, 74, 49), (155, 105, 33), (118, 76, 24), (206, 142, 42), (142, 118, 74), (112, 42, 30)
DEEP, LID, CHEEK, SHUT, SOOT = (74, 24, 18), (205, 184, 146), (174, 152, 131), (26, 17, 10), (22, 15, 10)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (140, 196), (140, 150)),
    ("chest", "body", (120, 156), (88, 134)),
    ("n1", "chest", (84, 122), (82, 106)), ("n2", "n1", (82, 106), (81, 92)), ("n3", "n2", (81, 92), (81, 78)),
    ("head", "n3", (82, 74), (74, 16)),
    ("jaw", "head", (70, 74), (42, 76)),
    ("lid_near", "head", (85.5, 39), (85.5, 60)), ("lid_near_low", "head", (85.5, 71), (85.5, 60)), ("lid_far", "head", (39.4, 37), (39.4, 52)), ("lid_far_low", "head", (39.4, 59), (39.4, 52)),
    ("tail1", "body", (196, 156), (222, 158)),
    ("fluff", "body", (150, 90), (150, 120)),
    ("stub", "body", (112, 150), (108, 170)),
    ("hn1", "body", (166, 170), (174, 204)), ("hn2", "hn1", (174, 204), (170, 230)), ("hn3", "hn2", (170, 230), (146, 246)),
    ("hf1", "body", (112, 168), (119, 201)), ("hf2", "hf1", (119, 201), (115, 226)), ("hf3", "hf2", (115, 226), (90, 240)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail1", 0.3, 170.0, 9.0)]

BIRD = [(20, 0), (120, 0), (120, 70), (102, 77), (98.6, 84), (97, 94), (95.6, 98), (95.6, 106), (97.6, 111), (100.6, 116), (103, 119.4), (54, 119.4), (64, 96), (66, 84), (60, 80.5), (28, 80.5)]
JAW = [(40, 72.6), (70.5, 73.2), (71.5, 79.5), (40, 79.5)]
LEG_NEAR = [(152, 196.4), (160, 196.6), (171, 196.6), (175, 193.4), (181, 189), (190, 189), (196, 256), (124, 256), (124, 232), (150, 220)]
LEG_FAR = [(94, 189.4), (107, 189.4), (108, 193.6), (131, 195.6), (133, 200), (130, 249), (68, 249), (68, 226), (92, 214), (101, 198)]


def clean_belly(src):
    """Via le righe marroni spezzate sulla pancia; la riga in fondo, dove si attaccano le zampe, diventa di un colore solo. Resta qualche ciuffo."""
    brown = lambda c: (c.max(-1) < 0.62) & (c[..., 0] - c[..., 2] > 0.13)
    marks = lambda c: abs(c * 255 - (177, 155, 137)).max(-1) > 14
    box = lambda x0, y0, x1, y1: [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    rig_cut.repaint(src, box(66.4, 141, 72.4, 154.4), CREAM, brown)
    rig_cut.repaint(src, [box(68, 154.4, 91, 163.4), box(98, 154, 114.4, 170)], (177, 155, 137), brown)
    rig_cut.repaint(src, [(130, 184.6), (138, 184.6), (153, 194), (153, 196.2), (140, 196.2), (130, 190)], (177, 155, 137), marks)
    rig_cut.repaint(src, [box(92, 184, 134.6, 197), box(157, 195.6, 171.4, 198.8)], SOOT, lambda c: (c.max(-1) < 0.5) & (c.max(-1) - c.min(-1) < 0.19))
    rig_cut.repaint(src, box(60, 76.6, 74, 86), (134, 110, 92), brown)
    rig_cut.repaint(src, box(185, 176, 195, 188), SOOT, brown)
    rig_cut.repaint(src, [box(x + dx, y + dy, x + dx + 2, y + dy + 2) for x, y in ((102, 172), (128, 180), (156, 176)) for dx, dy in ((0, 0), (2, 2), (4, 0))], (156, 134, 116), lambda c: c.max(-1) > 0)


def build_parts(src):
    clean_belly(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=2.6, grow=0.0)
    near, far = new("leg_near", ["hn1", "hn2", "hn3"]), new("leg_far", ["hf1", "hf2", "hf3"])
    # La coscia corta, tutta dentro le piume: si vede quando la zampa si alza.
    near.fill(smooth_shape([(154, 204), (151, 186), (156, 170), (168, 164), (180, 172), (184, 190), (182, 206), (170, 200)]), LEG_DARK)
    near.fill(smooth_shape([(157, 204), (156, 188), (161, 176), (170, 174), (176, 186), (177, 204)]), LEG)
    far.fill(smooth_shape([(104, 200), (100, 184), (103, 168), (114, 162), (126, 170), (130, 188), (128, 202), (116, 198)]), LEG_DARK)
    far.fill(smooth_shape([(107, 200), (105, 186), (108, 174), (117, 172), (123, 184), (124, 200)]), LEG)
    body = new("body", ["body", "chest", "tail1", "fluff", "stub"])
    # Le spalle, sotto il collo: petto crema davanti, bruno dietro.
    body.fill(smooth_shape([(60, 124), (64, 113), (76, 108), (92, 107), (101, 110), (108, 120), (98, 132), (72, 132)]), CREAM)
    body.fill(smooth_shape([(88, 130), (86, 114), (90, 108), (99, 109), (108, 119), (108, 132)]), BARK)
    bird = new("bird", ["chest", "n1", "n2", "n3", "head"])
    bird.fill([(65, 79), (67, 75), (72, 74), (73, 84), (66, 84)], SAND)
    jaw = new("jaw", ["jaw"])
    jaw.fill([(60, 78.6), (66, 70), (84, 70), (84, 82), (72, 82), (66, 80)], (177, 155, 137))
    jaw.fill([(71, 76), (71, 65), (60, 65), (46, 67), (44, 75)], RED)
    jaw.outlined = False
    mouth = maw(["head", "jaw"], [(47, 66.4), (62, 64), (75, 66), (76, 76), (60, 76.6), (47, 75.6)], DEEP, BLOCK, INK)
    rig_cut.share(src, [(jaw, JAW), (bird, BIRD), (body, None), (near, LEG_NEAR), (far, LEG_FAR)], INK_MAX, 2.6, even=0.5)
    # La riga scura sotto la pancia e' tutta del corpo.
    give(src, body, [near, far], [(90, 180), (190, 180), (184, 191), (176, 196), (171, 198.4), (152, 198.4), (132, 198.4), (131, 196.4), (112, 196.4), (106, 193.4), (100, 191), (92, 191)], dark=0.3)
    give(src, far, [body], [(93.5, 189), (98, 188.6), (101.5, 190.6), (104, 200), (92, 200)])
    eyes = lids("lid_near", smooth_shape([(69.5, 60), (70, 51), (76, 42.5), (86, 38.8), (95, 41), (100.4, 49), (101, 60), (93, 61.4), (85, 61.8), (77, 61.4)]), smooth_shape([(69.5, 60), (77, 58.6), (85, 58.8), (93, 58.4), (101, 59.4), (98, 66), (91, 71), (81, 71), (73, 66.4)]),
                [(71.4, 60), (78, 61), (85, 61.3), (92, 61), (99.4, 60)], LID, CHEEK, BLOCK / 2, SHUT)
    eyes += lids("lid_far", ellipse(39.4, 45.6, 6.4, 8.6), smooth_shape([(33.4, 52), (45.6, 52), (44.6, 57), (39.4, 59), (34, 57)]), [(34, 52.2), (39, 53), (45, 52.2)], HEAD, HEAD, BLOCK / 2, SHUT, 2.4)
    parts = [far, near, body, mouth, jaw, bird, *eyes]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bird":
        body, head = step(110, 120, y), step(86, 74, y)
        head = head + (1 - head) * step(66, 58, x) * step(92, 84, y)
        w.chain(["n1", "n2", "n3"], 5.0, (1 - head) * (1 - body))
        w.put("chest", body).put("head", head)
    elif part.name == "mouth":
        low = step(69, 74, y)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "body":
        front = step(156, 106, x + 0.25 * (y - 140))
        tail = step(190, 208, x) * step(132, 148, y)
        top = 0.7 * step(120, 92, y) * step(112, 134, x)
        w.put("chest", front * (1 - tail)).put("tail1", tail).put("fluff", (1 - front) * (1 - tail) * top)
        w.put("body", (1 - front) * (1 - tail) * (1 - top))
    elif part.name.startswith("leg"):
        ankle = 232 if part.name == "leg_near" else 228
        solid = step(ankle - 12, ankle - 4, y)
        w.chain(part.bones[:2], 5.0, 1.0 - solid).add(part.bones[2], solid)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_cassowary_chick.clips(Strider(BONES, neck=("n1", "n2", "n3"), middle=(134, 142), shoulder=(112, 200)), PICTURE)
