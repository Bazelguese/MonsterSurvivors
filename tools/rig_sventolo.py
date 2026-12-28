"""Ricetta di Sventolo (clamidosauro, stadio 2): ritto, col collare spalancato a ventaglio attorno alla testa e il vento che ne
esce. Il collare si chiude e si apre dal collo; ogni ricciolo di vento e' un pezzo a parte. Si sforna con
python3 tools/rig_bake.py sventolo."""

import numpy as np

import rig_cut
import rig_lizard_show
import rig_moves
from rig_core import Part, ellipse, grid, near_to, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "clamidosauro_2"
PICTURE = "clamidosauro_2"
BLOCK = 1.0
INK = (2, 3, 6)
INK_MAX = 0.14
INK_REACH = 6.0
SPUR = 9.0
TIDY = True
CRUMBS = 6
SKIN, SKIN_DARK = (172, 194, 226), (84, 124, 176)
BLUE, TEAL, PALE, BELLY = (44, 84, 132), (32, 96, 118), (200, 200, 230), (140, 148, 184)
ROLES = rig_moves.ROLES
DISC = (117, 80)

BONES = [
    ("body", None, (130, 212), (118, 184)),
    ("chest", "body", (120, 190), (92, 152)),
    ("neck", "chest", (94, 150), (90, 118)),
    ("frill", "neck", (100, 112), (112, 20)),
    ("head", "neck", (98, 114), (76, 78)),
    ("jaw", "head", (108, 102), (52, 104)),
    ("lid", "head", (98, 70), (98, 98)),
    ("gust1", "chest", (60, 48), (12, 48)), ("gust2", "chest", (182, 44), (232, 44)), ("gust3", "chest", (124, 90), (246, 60)), ("gust4", "chest", (178, 114), (230, 106)),
    ("tail1", "body", (156, 204), (182, 220)), ("tail2", "tail1", (182, 220), (212, 220)), ("tail3", "tail2", (212, 220), (228, 194)),
    ("arm1", "chest", (106, 156), (112, 180)), ("arm2", "arm1", (112, 180), (82, 181)),
    ("armf1", "chest", (80, 160), (70, 172)), ("armf2", "armf1", (70, 172), (46, 176)),
    ("hn1", "body", (152, 194), (150, 220)), ("hn2", "hn1", (150, 220), (164, 240)), ("hn3", "hn2", (164, 240), (146, 249)),
    ("hf1", "body", (104, 192), (102, 214)), ("hf2", "hf1", (102, 214), (104, 226)), ("hf3", "hf2", (104, 226), (82, 230)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail2", 0.12, 150.0, 10.0), ("tail3", 0.2, 130.0, 9.0)]

FRILL = [(68, 26), (74, 14), (90, 9), (110, 0), (122, 4), (138, 10), (152, 9), (158, 20), (170, 34), (186, 46), (187, 66), (192, 90), (194, 114), (182, 126), (170, 144), (162, 151), (140, 151), (124, 155), (120, 150), (102, 150), (92, 143), (84, 139), (80, 141), (74, 146), (68, 142), (54, 128), (42, 116), (46, 106), (44, 98), (52, 48), (60, 46)]
FAN = [(78, 18), (122, 7), (163, 28), (186, 70), (184, 112), (158, 143), (116, 149), (76, 138), (55, 118), (57, 62)]
HEAD = [(41, 78), (50, 68), (60, 63), (72, 59), (90, 61), (110, 61), (119, 70), (134, 76), (138, 84), (132, 91), (138, 100), (134, 110), (122, 120), (108, 112), (98, 107), (88, 102), (78, 99), (66, 100), (58, 94), (48, 94), (41, 92)]
JAW = [(42, 93), (58, 94), (66, 100), (78, 99), (88, 102), (98, 107), (108, 104), (114, 110), (122, 119), (112, 118), (80, 118), (62, 112), (45, 104)]
# La parte che il disegno copre: collo e gola sotto il collare, il fianco dietro braccio e zampa.
NECK = smooth_shape([(74, 154), (77, 134), (82, 114), (94, 105), (106, 110), (112, 128), (119, 150), (112, 162), (90, 164)])
THROAT = smooth_shape([(76, 156), (78, 136), (83, 117), (91, 112), (95, 126), (94, 146), (96, 164), (92, 176), (82, 176)])
TRUNK = smooth_shape([(80, 178), (84, 162), (110, 152), (136, 170), (158, 186), (166, 200), (158, 212), (134, 218), (106, 208), (88, 194)])
LOW = smooth_shape([(80, 178), (92, 184), (112, 189), (134, 196), (150, 200), (163, 204), (154, 214), (134, 218), (108, 210), (88, 196)])
GUST1 = [(6, 40), (14, 30), (36, 20), (64, 24), (72, 26), (68, 38), (61, 48), (56, 52), (54, 72), (30, 70), (6, 54)]
GUST2 = [(180, 47), (186, 30), (204, 30), (236, 36), (236, 58), (222, 58), (200, 51), (182, 50)]
GUST3 = [(118, 90), (136, 85), (148, 74), (162, 70), (178, 72), (192, 77), (210, 66), (230, 60), (230, 50), (238, 45), (246, 54), (249, 64), (236, 78), (220, 90), (219, 96), (200, 92), (140, 95), (130, 95)]
GUST4 = [(175, 113), (192, 112), (210, 106), (216, 98), (232, 97), (233, 110), (220, 117), (190, 118), (176, 117)]
SMALL = [(143, 96), (156, 95), (170, 102), (166, 107), (150, 104)]
ARM = [(98, 150), (108, 150), (112, 158), (116, 170), (118, 182), (116, 187), (100, 188), (82, 189), (79, 181), (84, 173), (93, 170), (101, 172)]
FAR_ARM = [(40, 172), (48, 163), (66, 161), (72, 158), (76, 168), (78, 181), (68, 185), (54, 188), (42, 182)]
LEG = [(140, 196), (148, 186), (158, 189), (164, 196), (160, 208), (160, 216), (169, 226), (171, 234), (177, 246), (176, 253), (158, 255), (141, 251), (142, 240), (155, 234), (149, 224), (139, 214), (139, 204)]
FAR_LEG = [(83, 196), (88, 189), (94, 197), (104, 208), (112, 213), (112, 230), (99, 238), (83, 236), (78, 226), (82, 216), (94, 214), (87, 208)]
TAIL = [(159, 192), (166, 190), (180, 205), (192, 211), (206, 210), (216, 205), (221, 193), (228, 190), (236, 196), (236, 208), (227, 223), (214, 233), (196, 239), (176, 235), (166, 228), (158, 212)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=4.5)
    # Il grigio fra un ricciolo e l'altro e' un avanzo dello sfondo: via.
    airy = np.max([poly_mask(shape) for shape in (GUST1, GUST2, GUST3, GUST4)], 0) > 0.5
    gray = (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.075) & (src[..., :3].min(-1) > 0.68) & (src[..., 2] < src[..., 0] + 0.055)
    src[..., 3] *= ~(airy & gray)
    x, y = grid()
    disc = np.hypot((x - DISC[0]) / 78.0, (y - DISC[1]) / 79.0) < 1.0
    around_ = (((x > 178) & (y < 126)) | ((x < 62) & (y < 73) & (y > 18))) & ~disc & ~airy
    src[..., 3] *= ~around_
    sand = (src[..., 0] > 0.45) & (src[..., 0] > src[..., 2] + 0.02)
    src[..., 3] *= ~(airy & ~disc & ~sand)
    blue = lambda c: c[..., 2] > c[..., 0] + 0.04
    gusts = []
    for name, shapes in (("gust1", [GUST1]), ("gust2", [GUST2]), ("gust3", [GUST3]), ("gust4", [GUST4, SMALL])):
        gust = new(name, [name]).reach(outlined=False, exact=True, grow=0.0)
        inside = np.max([poly_mask(shape) for shape in shapes], 0) > 0.5
        gust.take_mask(src, inside & (sand | ~disc) & (src[..., :3].max(-1) > 0.4))
        gusts.append(gust)
    gone = np.max([g.real[..., 3] for g in gusts], 0) > 0.5
    front = gone | rig_cut.area_of([HEAD, JAW])
    armf = new("arm_far", ["armf1", "armf2"]).fill(smooth_shape([(64, 176), (68, 162), (80, 153), (91, 160), (88, 175), (76, 183)]), TEAL)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(87, 206), (89, 190), (101, 179), (115, 184), (119, 200), (113, 215), (101, 219)]), TEAL)
    tail = new("tail", ["tail1", "tail2", "tail3"]).fill(smooth_shape([(142, 210), (144, 194), (156, 185), (170, 192), (176, 210), (168, 226), (152, 222)]), SKIN).fill(smooth_shape([(144, 210), (156, 208), (170, 214), (172, 226), (152, 223)]), BELLY)
    hn, arm = new("hind_near", ["body", "hn1", "hn2", "hn3"]), new("arm", ["chest", "arm1", "arm2"]).reach(outlined=False)
    head = new("head", ["head"])
    jaw = new("jaw", ["jaw"]).fill(smooth_shape([(96, 100), (102, 88), (116, 86), (128, 94), (130, 108), (120, 117), (104, 116)]), BLUE)
    jaw.fill([(50, 96), (56, 84), (74, 80), (94, 84), (108, 94), (106, 107), (88, 108), (66, 104)], (110, 36, 60))
    # Il collare gira e si chiude: sotto la testa e il vento e' fatto dei suoi stessi spicchi.
    fan = (poly_mask(FRILL) > 0.5) & disc & (src[..., 3] > 0.5) & ~front
    frill = new("frill", ["frill"])
    turns = (30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180)
    fan &= ~rig_cut.area_of([(68, 112), (106, 112), (106, 150), (68, 150)])
    wheel = disc & (poly_mask(smooth_shape(FAN)) > 0.5)
    clean = fan & ~near_to(rig_cut.area_of([HEAD, JAW]), 7.0) & ~near_to(gone, 2.5)
    loose = fan & ~near_to(rig_cut.area_of(JAW), 9.0) & ~near_to(gone, 2.5)
    frill.under = rig_cut.spin(src, DISC, [clean, loose], wheel, turns)
    frill.under[np.hypot(x - DISC[0], y - DISC[1]) < 24] = (0.42, 0.44, 0.62, 1.0)
    # Attorno ai riccioli di vento il collare non tiene il loro filo color sabbia, ne' i buchi dello sfondo tolto.
    edge = near_to(gone, 1.8) & ~gone & ~rig_cut.area_of([HEAD, JAW]) & (frill.under[..., 3] > 0.5)
    src[edge] = frill.under[edge]
    body = new("body", ["neck", "chest", "body"]).fill(NECK, SKIN).fill(TRUNK, SKIN).fill(THROAT, PALE).fill(LOW, BELLY)
    # L'ombra del collare sul petto, a collare chiuso, sarebbe una riga azzurra attorno al collo.
    rig_cut.repaint(src, [(93, 146), (122, 148), (122, 156), (94, 156)], SKIN, lambda c: (c[..., 2] > c[..., 0] + 0.13) & (c[..., 2] > 0.4))
    rig_cut.repaint(src, [(96, 150.4), (117, 150.4), (117, 153), (96, 153)], SKIN, lambda c: c.max(-1) < 0.6)
    rig_cut.repaint(src, [(76, 138), (95, 138), (95, 149), (76, 149)], PALE, lambda c: c.min(-1) > 0.35)
    rig_cut.share(src, [(head, HEAD), (jaw, JAW), (frill, FRILL), (arm, ARM), (hn, LEG), (body, None), (tail, TAIL), (hf, FAR_LEG), (armf, FAR_ARM)], wide=5.5, crumb=60.0, even=1.2, lines={"arm": 7.0, "jaw": 9.5, "head": 7.5}, without=gone)
    dark = lambda c: c.max(-1) < 0.62
    rig_cut.touch_up(src, body, [(91, 181), (121, 181), (123, 193), (91, 193)], BELLY, dark)
    rig_cut.touch_up(src, body, [(97, 149), (117, 149), (117, 154), (97, 154)], SKIN, dark)
    rig_cut.touch_up(src, body, [(93, 158), (107, 158), (112, 176), (93, 176)], SKIN, dark)
    rig_cut.touch_up(src, arm, [(95, 144), (122, 144), (122, 153), (95, 153)], SKIN, dark)
    rig_cut.touch_up(src, frill, [(88, 118.5), (113, 118.5), (113, 124), (88, 124)], (176, 178, 214), dark)
    lid = new("lid", ["lid"])
    lid.fill(ellipse(98.5, 84.5, 14.6, 13.6), SKIN)
    lid.fill(ellipse(98.5, 89, 13.4, 8.8), SKIN_DARK)
    # Chiusa e' una riga quasi dritta: ad arco sembrerebbe un sorriso.
    lid.stroke([(98.5 + 12.6 * a, 84.5 + 13.6 * (0.62 - 0.14 * a * a)) for a in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 3.4)
    return [armf, hf, tail, body, hn, arm, frill] + gusts[:2] + [gusts[3], jaw, head, lid, gusts[2]]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = step(158, 132, y)
        low = step(168, 204, 0.45 * x + 0.75 * y)
        w.put("neck", up).put("chest", (1 - up) * (1 - low)).put("body", (1 - up) * low)
    elif part.name == "hind_near":
        w.leg(part.bones[1:], -6.0, 3.0)
        top = step(214, 194, y)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name == "hind_far":
        w.leg(part.bones, -6.0, 3.0)
    elif part.name == "arm":
        w.chain(part.bones[1:], 5.0)
        top = step(166, 152, y)
        w.w *= (1 - top)[:, None]
        w.put("chest", top)
    elif part.name == "tail":
        w.chain(part.bones, 8.0)
    else:
        w.chain(part.bones, 5.0)


def clips():
    return rig_lizard_show.clips(Four(BONES, middle=(116, 176), shoulder=(94, 160), whip=[0.3, 0.35, 0.35]), BONES, PICTURE)
