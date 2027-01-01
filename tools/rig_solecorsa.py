"""Ricetta di Solecorsa (clamidosauro, stadio 3): un bestione corazzato che porta un sole attorno alla testa. Il collare di fuoco e'
un pezzo solo che si apre e si chiude, dietro la testa e davanti alle spalle, intero anche dove non si vede; dietro ce n'e' un altro,
la fiammata, che si vede solo quando divampa. Si sforna con
python3 tools/rig_bake.py solecorsa."""

import numpy as np

import rig_knees
import rig_cut
import rig_lizard_sun
import rig_moves
from rig_core import RES, SIDE, Part, around, ellipse, grid, near_to, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "clamidosauro_3"
PICTURE = "clamidosauro_3"
BLOCK = 1.0
INK = (2, 3, 5)
INK_MAX = 0.13
INK_REACH = 6.5
SPUR = 9.0
TIDY = True
CRUMBS = 4
ROLES = rig_moves.ROLES
SUN = (106, 84)

BONES = [
    ("body", None, (128, 206), (122, 176)),
    ("chest", "body", (122, 178), (100, 144)),
    ("neck", "chest", (90, 146), (88, 116)),
    ("sun", "neck", SUN, (106, 14)), ("blaze", "neck", SUN, (106, 14)),
    ("gust1", "neck", (54, 112), (28, 92)), ("gust2", "neck", (102, 118), (194, 66)),
    ("head", "neck", (92, 112), (76, 74)),
    ("tail1", "body", (160, 180), (200, 158)), ("tail2", "tail1", (200, 158), (218, 116)), ("tail3", "tail2", (218, 116), (217, 72)), ("tail4", "tail3", (217, 72), (206, 34)),
    ("arm1", "chest", (128, 154), (138, 178)), ("arm2", "arm1", (138, 178), (110, 204)),
    ("armf1", "chest", (66, 148), (58, 172)), ("armf2", "armf1", (58, 172), (38, 190)),
    ("hn1", "body", (158, 178), (152, 214)), ("hn2", "hn1", (152, 214), (174, 228)), ("hn3", "hn2", (174, 228), (168, 240)),
    ("hf1", "body", (88, 184), (76, 212)), ("hf2", "hf1", (76, 212), (90, 234)), ("hf3", "hf2", (90, 234), (64, 246)),
]
LEGS = [("hf1", "hf2", "hf3", 1), ("hn1", "hn2", "hn3", 1)]
LOOSE = [("tail3", 0.12, 110.0, 9.0), ("tail4", 0.2, 100.0, 8.0)]

PALE, SHADE, GRAY = (207, 215, 235), (155, 166, 205), (92, 104, 120)
SLATE, BLUE, TEAL = (68, 82, 94), (50, 102, 146), (38, 84, 120)

# La pelle di ognuno: la riga nera attorno se la dividono da soli (rig_cut), quella grigia di dentro la dice il poligono.
HEAD = [(46, 92), (47, 82), (49, 76), (57, 75), (62, 69), (68, 69), (74, 67), (90, 67), (104, 69), (108, 75), (118, 75), (119, 85), (123, 94), (124, 99), (122, 109), (120, 119), (104, 118), (100, 120), (90, 122), (84, 127), (79, 122), (72, 120), (58, 114), (49, 106), (46, 100)]
THROAT = [(72, 124), (78, 121), (84, 127), (90, 122), (100, 119), (107, 126), (103, 131), (92, 137), (87, 143), (84, 145.5), (79, 145), (76, 135)]
GUST1 = [(24, 100), (28, 88), (41, 79), (43, 92), (47, 107), (54, 117), (40, 115), (28, 108)]
GUST2 = [(97, 118), (104, 115), (122, 117), (134, 111), (146, 99), (162, 92), (178, 82), (176, 70), (184, 64), (198, 60), (199, 66), (192, 76), (198, 88), (194, 100), (182, 112), (164, 124), (140, 131), (120, 130), (108, 126)]
RING = [(36, 50), (60, 6), (110, 0), (150, 8), (178, 40), (180, 80), (178, 118), (168, 136), (152, 148), (138, 153), (118, 153), (102, 151), (92, 143), (78, 143), (68, 141), (50, 138), (36, 124), (38, 114), (40, 80), (36, 66)]
ARM = [(111, 142), (111.5, 149), (113.5, 156), (115, 163), (110, 169), (106, 175), (98, 181), (93, 187), (93, 195), (97, 198), (100, 194.5), (103.5, 193.5), (104, 206), (107, 209), (110, 205), (113, 200), (117, 200), (117.5, 206), (120, 209), (124, 206), (129, 198), (131, 192), (139, 187), (145, 178), (144.5, 173), (142, 168), (141.5, 158), (137, 150), (134, 142)]
FAR_ARM = [(56, 136), (62.5, 138), (62, 158), (66, 166), (71, 171), (66, 184), (56, 184), (54, 193), (46, 195), (30, 194), (25, 190), (25, 172), (31, 166), (37, 158), (39, 150), (50, 145)]
LEG = [(145.5, 179), (147, 174), (152, 167.5), (158, 166), (164, 169.5), (169, 173.5), (172, 177), (172.5, 184), (176, 193), (177, 200), (180, 201), (184, 226), (190, 236), (182, 245), (160, 245), (159, 231), (149, 230), (139, 216), (137, 212), (134, 207), (134, 199), (137.5, 190), (140, 184.5)]
FAR_LEG = [(76, 178), (84, 179), (91, 187), (97, 198), (104, 206), (103, 212), (110, 217), (107, 250), (80, 256), (55, 250), (56, 236), (76, 231), (75, 224), (60, 216), (57, 204), (63, 188)]
TAIL = [(170, 152), (184, 146), (197, 134), (204, 118), (207, 90), (206, 60), (199, 36), (206, 26), (218, 32), (226, 50), (232, 80), (234, 110), (230, 140), (221, 168), (206, 191), (184, 204), (177, 200), (173, 184), (172, 174)]


def turned(img, center, degrees):
    """L'immagine girata attorno a un punto."""
    x, y = grid()
    a = np.deg2rad(degrees)
    dx, dy = x - center[0], y - center[1]
    sx = np.round((center[0] + dx * np.cos(a) - dy * np.sin(a)) * RES).astype(int)
    sy = np.round((center[1] + dx * np.sin(a) + dy * np.cos(a)) * RES).astype(int)
    out = img[np.clip(sy, 0, SIDE - 1), np.clip(sx, 0, SIDE - 1)].copy()
    out[..., 3] *= (sx >= 0) & (sy >= 0) & (sx < SIDE) & (sy < SIDE)
    return out


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=4.5)
    x, y = grid()
    warm = src[..., 0] > src[..., 2] + 0.12
    white = (src[..., :3].min(-1) > 0.72) & (src[..., 2] < src[..., 0] + 0.012)
    round_ = np.hypot(x - SUN[0], y - SUN[1])
    # Due sbavature grigie del disegno: una sta nel fuoco, l'altra in cima alla schiena.
    rig_cut.repaint(src, [(105, 124), (111, 124), (111, 129), (106, 129)], (255, 84, 4), lambda c: c[..., 2] > c[..., 0])
    rig_cut.repaint(src, [(136, 146), (142, 147), (142, 151), (136, 151)], SHADE, lambda c: (c.min(-1) > 0.3) & (c.max(-1) - c.min(-1) < 0.4))
    warm = src[..., 0] > src[..., 2] + 0.12
    gust1 = new("gust1", ["gust1"]).reach(outlined=False, exact=True, grow=0.0)
    gust1.take_mask(src, (poly_mask(GUST1) > 0.5) & (src[..., 1] > 0.6))
    gust2 = new("gust2", ["gust2"]).reach(outlined=False, exact=True, grow=0.0)
    gust2.take_mask(src, (poly_mask(GUST2) > 0.5) & (src[..., 1] > 0.6) & (src[..., 2] > 0.55))
    gusts = np.max([gust1.real[..., 3], gust2.real[..., 3]], 0) > 0.5
    face = rig_cut.area_of([HEAD]) & ~near_to(~rig_cut.area_of([HEAD]), 4.0)
    # Fuori dalla testa e sopra le spalle e' tutto sole, anche i riccioli bianchi e le scintille staccate.
    halo = (y < 134) & (x < 184) & (round_ < 106) & ~near_to(rig_cut.area_of([HEAD, THROAT]), 3.5)
    flame = (poly_mask(RING) > 0.5) & (warm | (white & (round_ < 84)))
    flame = (flame | halo) & ~gusts & ~face & (src[..., 3] > 0.5) & (src[..., :3].max(-1) > 0.4)
    ring = new("ring", ["sun"]).reach(outlined=False, exact=True, grow=0.0)
    ring.keeps = True
    ring.take_mask(src, flame)
    # Il collare si apre e si chiude: dietro la testa e le spalle dev'essere intero, fatto delle sue stesse fiamme.
    ring.under = around(src, SUN, flame, (poly_mask(ellipse(SUN[0], SUN[1], 88, 88)) > 0.5) & (src[..., 3] > 0.5) & ~flame)
    ring.under[round_ < 26] = (1.0, 0.86, 0.62, 1.0)
    # Il filo sfumato contro testa e vento non si allarga col collare.
    edge = flame & near_to(gusts | rig_cut.area_of([HEAD, THROAT]) | (src[..., :3].max(-1) < 0.3), 2.4) & (ring.under[..., 3] < 0.5) & ~near_to(src[..., 3] < 0.5, 3.0)
    good = flame & ~edge
    ring.under = around(src, SUN, good, (poly_mask(ellipse(SUN[0], SUN[1], 88, 88)) > 0.5) & (src[..., 3] > 0.5) & ~good)
    ring.under[round_ < 26] = (1.0, 0.86, 0.62, 1.0)
    src[edge] = ring.under[edge]
    # La fiammata di dietro: le stesse fiamme, girate di un quarto perche' le punte escano fra quelle davanti.
    blaze = new("blaze", ["blaze"]).reach(outlined=False, exact=True, grow=0.0)
    blaze.keeps = True
    whole = np.where(ring.real[..., 3:] > 0.5, ring.real, ring.under)
    blaze.under = turned(whole, SUN, 100.0)
    # Le parti nascoste, a tinte piatte: cio' che si scopre quando il sole si rimpicciolisce o un braccio si alza.
    armf = new("arm_far", ["armf1", "armf2"]).fill(smooth_shape([(53, 160), (54, 144), (66, 137), (78, 146), (79, 164), (66, 176)]), PALE)
    hf = new("hind_far", ["body", "hf1", "hf2", "hf3"])
    tail = new("tail", ["body", "tail1", "tail2", "tail3", "tail4"]).fill(smooth_shape([(146, 186), (150, 164), (166, 154), (184, 158), (186, 192), (164, 204)]), PALE).fill(smooth_shape([(146, 186), (166, 184), (188, 182), (186, 196), (164, 204)]), SHADE)
    hn = new("hind_near", ["body", "hn1", "hn2", "hn3"])
    arm = new("arm", ["chest", "arm1", "arm2"]).reach(outlined=False).fill(ellipse(126, 151, 14.5, 13.5), PALE)
    arm.stroke([(112, 150), (113, 144), (117, 140), (121, 138)], 2.6, GRAY).stroke([(121, 138), (127, 137.4), (133, 139.5), (138, 144), (140, 150), (141, 154)], 4.6)
    head = new("head", ["head"]).fill(smooth_shape([(80, 112), (100, 108), (121, 108), (121, 117), (108, 122), (92, 124), (80, 122)]), SLATE)
    throat = new("throat", ["neck"]).reach(outlined=False).fill(smooth_shape([(76, 128), (76, 112), (90, 104), (106, 110), (107, 124), (92, 134)]), BLUE)
    body = new("body", ["neck", "chest", "body"]).fill(smooth_shape([(62, 156), (72, 132), (80, 114), (94, 108), (106, 116), (112, 134), (120, 152), (92, 162)]), SHADE)
    body.fill(smooth_shape([(62, 160), (68, 140), (100, 132), (134, 143), (162, 160), (175, 186), (166, 210), (130, 213), (100, 208), (76, 192)]), SHADE)
    body.fill(smooth_shape([(98, 134), (134, 144), (162, 161), (172, 176), (152, 174), (120, 160), (104, 150)]), PALE)
    rig_cut.share(src, [(head, HEAD), (arm, ARM), (throat, THROAT), (hn, LEG), (hf, FAR_LEG), (body, None), (tail, TAIL), (armf, FAR_ARM)], ink_max=0.13, wide=5.5, crumb=12.0, even=1.0, without=flame | gusts)
    # Le briciole di riga e di fuoco rimaste sui pezzi.
    dark, hot = (lambda c: c.max(-1) < 0.6), (lambda c: c[..., 0] > c[..., 2] + 0.04)
    rig_cut.touch_up(src, body, [(113, 166), (146, 158), (146, 203), (113, 203)], SHADE, dark)
    rig_cut.touch_up(src, body, [(140, 160), (172, 164), (172, 200), (140, 200)], SHADE, dark)
    rig_cut.touch_up(src, body, [(58, 136), (150, 136), (150, 156), (58, 156)], SHADE, hot)
    rig_cut.touch_up(src, hn, [(132, 168), (149, 168), (149, 200), (132, 200)], GRAY, lambda c: c.max(-1) < 0.3)
    rig_cut.touch_up(src, arm, [(105, 138), (142, 138), (142, 158), (105, 158)], PALE, hot)
    rig_cut.touch_up(src, armf, [(50, 134), (72, 134), (72, 148), (50, 148)], INK, hot)
    rig_cut.touch_up(src, throat, [(70, 118), (110, 118), (110, 134), (70, 134)], BLUE, lambda c: hot(c) | (c.min(-1) > 0.45))
    rig_cut.touch_up(src, head, [(96, 114), (124, 114), (124, 122), (96, 122)], SLATE, hot)
    rig_cut.touch_up(src, head, [(40, 64), (64, 64), (64, 122), (40, 122)], INK, hot)
    return [blaze, armf, tail, body, hn, hf, arm, ring, throat, head, gust1, gust2]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = step(146, 122, y)
        low = step(150, 190, 0.35 * (x - 60) + 0.8 * y + 8)
        w.put("neck", up).put("chest", (1 - up) * (1 - low)).put("body", (1 - up) * low)
    elif part.name == "hind_near":
        # Il piede finisce alla caviglia, di sbieco: il ginocchio tondo gli sta accanto e va con la gamba.
        foot, top = step(-6, 8, (x - 160) + (y - 228)), step(204, 178, y)
        w.chain(part.bones[1:3], 3.0, 1.0 - foot).add("hn3", foot)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name == "hind_far":
        w.leg(part.bones[1:], -6.0, 3.0)
        top = step(204, 178, y)
        w.w *= (1 - top)[:, None]
        w.put("body", top)
    elif part.name == "arm":
        w.chain(part.bones[1:], 5.0)
        top = step(166, 152, y)
        w.w *= (1 - top)[:, None]
        w.put("chest", top)
    elif part.name == "tail":
        w.chain(part.bones[1:], 9.0)
        root = step(178, 156, x)
        w.w *= (1 - root)[:, None]
        w.put("body", root)
    else:
        w.chain(part.bones, 5.0)


def clips():
    return rig_knees.lifted(rig_lizard_sun.clips(Four(BONES, middle=(118, 170), shoulder=(100, 156), whip=[0.25, 0.25, 0.25, 0.25]), BONES, PICTURE), BONES, LEGS, ("schiva", "cade", "si_rialza"), 16.0)
