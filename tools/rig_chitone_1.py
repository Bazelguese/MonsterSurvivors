"""Ricetta del chitone, stadio 1: un ciottolo fatto di cinque file di placche una sotto l'altra, col piede scuro a frange tutt'attorno,
due dentoni neri e la linguetta. In piu' due disegni nascosti: la palla (si appallottola come un onisco) e la pianta del piede (da
rovesciato). Si sforna con python3 tools/rig_bake.py chitone_1."""

import numpy as np

import rig_chiton
import rig_chiton_pebble
import rig_cut
import rig_dots
import rig_moves
from rig_core import RES, SIDE, Part, curve, ellipse, poly_mask, smooth_shape, step

NAME = "chitone_1"
PICTURE = "chitone_1"
BLOCK = 2.667
INK = (18, 14, 17)
INK_MAX = 0.13
TIDY = True
LIGHT, GREY, SHINE = (186, 182, 186), (170, 168, 174), (238, 231, 233)
SHADE, DARK = (127, 136, 160), (78, 92, 112)
FOOT, FOOT_DARK, FOOT_LIGHT = (78, 78, 87), (44, 45, 53), (112, 113, 122)
TONGUE, TONGUE_DARK, TONGUE_LIGHT = (255, 138, 136), (205, 84, 88), (255, 170, 184)
MOUTH = (30, 18, 22)
ROLES = {**rig_moves.ROLES, "hit": "raschia", "gallop": "rotola"}

BONES = [
    ("body", None, (130, 250), (130, 170)),
    ("r3", "body", (190, 214), (150, 120)),
    ("r2", "r3", (158, 222), (110, 135)),
    ("head", "r2", (124, 226), (72, 170)),
    ("r4", "body", (208, 206), (195, 110)),
    ("r5", "r4", (230, 186), (240, 130)),
    ("k1", "head", (44, 246), (44, 222)), ("k2", "r2", (104, 250), (104, 226)), ("k3", "r3", (158, 246), (158, 222)), ("k4", "r4", (202, 230), (202, 206)), ("k5", "r5", (238, 196), (244, 172)),
    ("mouth", "head", (60, 206), (60, 230)),
    ("t1", "head", (59, 214), (58, 234)),
    ("u1", "head", (59, 212), (59, 197)), ("u2", "u1", (59, 197), (59, 182)), ("u3", "u2", (59, 182), (59, 167)), ("u4", "u3", (59, 167), (59, 150)),
    ("tf", "head", (39, 201), (38, 231)), ("tn", "head", (80, 209), (78, 237)),
    ("ef", "head", (34, 185), (34, 177)), ("en", "head", (103.5, 207), (103.5, 199)),
    ("lid_far", "head", (34, 176), (34, 194)), ("lid_near", "head", (103.5, 197), (103.5, 217)),
    ("lid_sole", "body", (128, 253), (128, 214)),
    ("ball", "body", (128, 180), (128, 108)),      # non si chiama show_: deve potersi stringere
]
LEGS = []
LOOSE = []

# Dove passa la riga nera fra una fila di placche e l'altra.
L1 = [(16, 153), (32, 147), (50, 144), (54, 147), (62, 142), (74, 142), (88, 146), (98, 149), (107, 155), (113, 164), (118, 167), (126, 168), (133, 174), (138, 186), (143, 198), (145.4, 212), (141, 222), (133, 230), (122, 234), (106, 233), (96, 228)]
L2 = [(56, 111), (85, 112), (118, 112), (128, 117), (138, 125), (148, 137), (153, 145), (163, 147), (172, 157), (180, 172), (185, 190), (187.4, 204), (180, 210), (165, 216), (145, 217)]
L3 = [(74, 111), (90, 101), (106, 94), (130, 94), (138, 97), (160, 97.6), (172, 104), (182, 112), (192, 123), (203, 138), (212, 152), (217, 170), (219, 181), (212, 193), (200, 202), (187, 206)]
L4 = [(136, 86), (180, 86), (204, 93), (213, 103), (220, 112), (228, 124), (238, 138), (242, 150), (242, 166), (236, 175), (226, 179), (219, 181)]
LIP = [(12, 207), (24, 208), (34, 206), (44, 205), (52, 208), (62, 211), (72, 213), (84, 219), (94, 226), (102, 230)]
TEETH = {"tf": [(30, 201), (35, 198.6), (47, 198.6), (50.6, 205), (50.6, 215), (47, 222), (47, 228), (45.6, 233.4), (36, 233.4), (31, 224), (28.4, 218), (28.4, 204)],
         "tn": [(75, 205), (86, 205), (90, 209), (93, 213), (93, 226), (88, 233), (84, 236), (82, 239), (67.6, 239), (67.6, 232), (71, 224), (70, 212)]}
PINK = [(47.4, 218), (60, 218), (70, 220), (70, 231.6), (66, 236), (52, 236), (47.4, 229)]
EYES = {"ef": [(26, 177), (43, 177), (43, 194), (28, 194), (28, 189), (25, 188), (25, 182)], "en": ellipse(103.4, 207, 10.4, 10.4)}


def ball(x, y):
    """La palla: otto placche a spicchio, una sopra l'altra, e in mezzo le frange del piede."""
    cx, cy, big, plates = 128.0, 180.0, 73.0, 8
    r, a = np.hypot(x - cx, y - cy), np.arctan2(y - cy, x - cx)
    swirl = a / (2 * np.pi) * plates - 0.75 * (1 - r / big)
    u = swirl % 1.0
    edge = big * (1.0 - 0.075 * u ** 1.6)
    hub = 23.0 + 2.6 * np.cos(9 * a + 0.4)
    v = (r - hub) / (edge - hub)
    rgb = np.empty(x.shape + (3,), np.float32)
    rgb[:] = LIGHT
    arc = np.maximum(r, 1.0) * 2 * np.pi / plates      # quanto e' largo lo spicchio qui
    rgb[(v < 0.36) | (u > 0.80) | (v > 0.93)] = SHADE
    rgb[(v > 0.60) & (v < 0.84) & (u > 0.16) & (u < 0.36)] = SHINE
    rgb[(u * arc > 3.4) & (u * arc < 6.6)] = DARK
    rgb[u * arc <= 3.4] = INK
    rgb[r < hub + 3.4] = INK
    rgb[r < hub] = FOOT
    rgb[(r < hub - 3) & (np.cos(9 * a + 0.4) > 0.55)] = FOOT_LIGHT
    rgb[r < 15.5] = FOOT_DARK
    rgb[r < 7] = INK
    rgb[r > edge - 3.6] = INK
    return rgb / 255.0, r <= edge


def sole(part):
    """La pianta del piede, che si vede da rovesciato: un ovale molle con le grinze, dentro la cintura di frange."""
    oval = lambda rx, ry, dy=0.0: [(132 + x * 0.985 + y * 0.17, 212 + dy - x * 0.12 + y * 0.985) for x, y in ellipse(0, 0, rx, ry)]
    a = np.linspace(0, 2 * np.pi, 721)
    away = np.concatenate([[0], np.cumsum(np.hypot(np.diff(114 * np.cos(a)), np.diff(37 * np.sin(a))))])
    rim = []
    for k in range(160):      # le frange, larghe uguali tutt'attorno
        t = np.interp(away[-1] * k / 160, away, a)
        out = 2.6 if k % 8 < 4 else -2.6
        x, y = (114 + out) * np.cos(t), (37 + out) * np.sin(t)
        rim.append((132 + x * 0.985 + y * 0.17, 212 - x * 0.12 + y * 0.985))
    part.fill(rim, FOOT_DARK, 4.0)
    part.fill(oval(103, 29), FOOT)
    part.fill(oval(86, 19, -1.0), FOOT_LIGHT)
    part.fill(oval(80, 15, 2.0), (94, 95, 104))
    for x in (-60, -34, -8, 18, 44, 68):
        mid, tall = 212 - 0.12 * x, 15 - 0.055 * abs(x)
        part.stroke(curve([(132 + x - 5, mid - tall), (132 + x + 5, mid), (132 + x, mid + tall)]), 2.8, FOOT)
    return part


def eyelid(src, cx, cy, rx, ry):
    """La palpebra: tonda, col metallo che c'e' attorno all'occhio (a ogni riga i colori dei due lati), e una riga sola quasi dritta."""
    def metal(x, y, way):
        for far in range(1, 12):      # il primo quadretto fuori dall'occhio che non sia riga
            row = np.clip((y * RES).astype(int), 0, SIDE - 1)
            col = np.clip(((cx + way * (rx + far)) * RES * np.ones_like(x)).astype(int), 0, SIDE - 1)
            rgb = src[row, col, :3] * 255
            if far == 1:
                out, bad = rgb.copy(), rgb.max(-1) < 90
            else:
                out[bad], bad = rgb[bad], bad & (rgb.max(-1) < 90)
        out[bad] = SHADE
        return out

    def paint(x, y):
        rgb = np.where((x < cx)[..., None], metal(x, y, -1), metal(x, y, 1))
        rgb[(np.abs(y - cy - 1.6) < 1.7) & (np.abs(x - cx) < 0.7 * rx)] = INK
        return rgb / 255.0, ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0
    return rig_chiton.blocky(paint)


def build_parts(src):
    rig_chiton.tidy(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    foot = new("foot", ["k1", "k2", "k3", "k4", "k5"])
    foot.fill(smooth_shape([(10, 212), (16, 176), (50, 146), (110, 122), (170, 108), (218, 116), (244, 146), (246, 184), (226, 208), (188, 222), (140, 240), (84, 244), (34, 236)]), FOOT_DARK)
    foot.fill(smooth_shape([(12, 214), (30, 204), (60, 206), (98, 226), (100, 240), (60, 243), (28, 232)]), FOOT)
    r2, r3, r4, r5 = (new(name, [name]) for name in ("r2", "r3", "r4", "r5"))
    # Ogni fila continua larga sotto quella davanti: placche che scorrono, mai una fessura.
    r2.fill([(20, 150), (60, 110), (120, 112), (160, 147), (187, 204), (146, 217), (128, 214), (112, 214), (92, 196), (64, 176), (30, 172)], SHADE, 3.4)
    r3.fill([(80, 108), (104, 95), (150, 97), (206, 142), (219, 182), (187, 206), (166, 202), (146, 182), (122, 162), (96, 136), (78, 124)], SHADE, 3.4)
    r4.fill([(128, 92), (180, 88), (206, 95), (242, 150), (240, 172), (219, 181), (196, 176), (176, 150), (150, 124), (124, 108)], SHADE, 3.4)
    r5.fill([(196, 92), (236, 112), (252, 150), (244, 162), (226, 172), (212, 150), (198, 126), (186, 106)], SHADE, 3.4)
    head = new("head", ["head"])
    head.fill([(22, 192), (100, 192), (104, 226)] + LIP[::-1][1:-1], SHADE)
    head.stroke(curve(LIP), 4.0)
    head.fill([(38, 190), (44, 190), (44, 203), (38, 203)], SHADE)
    for spot in (ellipse(34, 185, 11, 11), ellipse(103.4, 207, 12, 12)):
        head.fill(spot, SHADE)
    head.fill([(99, 196), (117, 196), (117, 212), (99, 212)], LIGHT)
    eyes = {name: new(name, [name]) for name in EYES}
    teeth = {name: new(name, [name]) for name in TEETH}
    mouth, pink = new("mouth", ["mouth"]), new("tongue", ["t1"])
    mouth.fill(smooth_shape([(34, 200), (60, 196), (86, 206), (88, 222), (74, 232), (58, 234), (42, 230), (32, 216)]), INK)
    mouth.fill(smooth_shape([(40, 202), (60, 200), (80, 208), (81, 220), (70, 227), (58, 228.6), (46, 225), (39, 215)]), MOUTH)
    # La lingua lunga, disegnata a parte e dritta in su: esce solo quando assaggia o raschia. In mezzo il solco, coi dentini.
    lick = new("lid_tongue", ["u1", "u2", "u3", "u4"])
    lick.fill(smooth_shape([(49, 214), (48, 190), (47, 166), (50, 152), (59, 147), (68, 152), (71, 166), (70, 190), (69, 214)]), INK)
    lick.fill(smooth_shape([(52, 215), (51.4, 190), (50.6, 167), (53, 155), (59, 151), (65, 155), (67.6, 167), (66.8, 190), (66, 215)]), TONGUE)
    lick.fill([(52, 212), (54.8, 212), (54.6, 160), (52, 164)], TONGUE_LIGHT)
    lick.fill([(58, 214), (61, 214), (61, 164), (58, 164)], TONGUE_DARK)
    for y in (164, 175, 186, 197):
        lick.fill([(56, y + 3), (63, y + 3), (59.5, y - 3)], INK)
    # Prima i pezzi piccoli, presi interi; poi le placche e il piede si dividono pelle e righe.
    taken = np.zeros(src.shape[:2], bool)
    for part, points in [(eyes[n], EYES[n]) for n in EYES] + [(teeth[n], TEETH[n]) for n in TEETH] + [(pink, PINK), (mouth, [(49, 206), (62, 210), (73, 211), (71, 222), (47, 222), (47, 206)])]:
        mask = (poly_mask(points) > 0.5) & ~taken & (src[..., 3] > 0.5)
        part.take_mask(src, mask)
        part.keeps, part.grow = True, 0.0
        taken |= mask
    rig_cut.share(src, [(head, L1 + [(94, 224), (60, 211), (30, 207), (0, 207), (0, 153)]), (r2, L2 + [(128, 214), (90, 200), (0, 200), (0, 111)]), (r3, L3 + [(150, 200), (60, 160), (60, 111)]),
                        (r4, L4 + [(150, 210), (120, 110), (120, 86)]), (r5, [(200, 88), (256, 88), (256, 158), (243, 160), (241, 172), (200, 178)]), (foot, None)],
                  ink_max=INK_MAX, wide=4.6, crumb=9.0, without=taken, even=0.8)
    rig_cut.repaint(src, [(36, 193.4), (46, 193.4), (46, 198), (36, 198)], SHADE, lambda rgb: rgb.max(-1) < 0.35)
    rig_chiton.clean_cuts(src, [r5, r4, r3, r2, head], 0.41, 4.4, SHADE)
    lids = []
    for side, (cx, cy, rx, ry) in (("far", (34, 185, 11.6, 11.6)), ("near", (103.4, 207, 12.6, 12.2))):
        lid = new("lid_" + side, ["lid_" + side])
        lid.under = eyelid(src, cx, cy, rx, ry)
        lids.append(lid)
    under = sole(new("lid_sole", ["lid_sole"]))
    rolled = new("show_ball", ["ball"])
    rolled.under = rig_chiton.blocky(ball)
    parts = [foot, r5, r4, r3, r2, mouth, pink, head, eyes["ef"], eyes["en"]] + lids + [under, lick, teeth["tf"], teeth["tn"], rolled]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name == "foot":
        w.chain(part.bones, 3.0)
    else:
        w.chain(part.bones, 4.0)


HULL = {
    "k1": [(14, 226), (30, 238), (52, 249)], "k2": [(84, 252), (120, 252), (137, 253)], "k3": [(150, 249), (168, 249)], "k4": [(196, 240), (216, 229)], "k5": [(240, 210), (252, 184), (250, 196)],
    "head": [(38, 234), (76, 239), (8, 180), (12, 164), (24, 150), (50, 143), (74, 141)], "r2": [(34, 134), (62, 111), (90, 110)], "r3": [(78, 108), (106, 93), (130, 92)],
    "r4": [(140, 88), (180, 88), (206, 95)], "r5": [(222, 104), (246, 124), (253, 150)],
}


def clips():
    return rig_chiton_pebble.clips(rig_chiton.Body(BONES, HULL, (128, 180)))
