"""Ricetta di Magnetorpio (scorpione, stadio 2): coperto di cubi d'acciaio. Il grappolo in fondo alla coda picchia da sopra
la testa, le chele di cubi si alzano e calano con lei. Si sforna con python3 tools/rig_bake.py magnetorpio."""

import numpy as np

import rig_bug
import rig_heavy
import rig_scorpion
import rig_scorpion_magnet
from rig_core import Part, curve, dust, ellipse, smooth_shape, wipe
from rig_four import Four

NAME = "scorpione_2"
PICTURE = "scorpione_2"
BLOCK = 2.0
INK = (2, 2, 4)
INK_MAX = 0.075
SPUR = 7.0
TIDY = True
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
STEEL, STEEL_DARK = (74, 86, 112), (44, 54, 76)
LIMB, TRUNK = (44, 48, 58), (30, 34, 42)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (124, 200), (124, 160)),
    ("hips", "body", (140, 176), (164, 150)),
    ("chest", "body", (110, 190), (90, 166)),
    ("head", "chest", (110, 152), (84, 100)),
    ("lid_far", "head", (51, 127), (51, 149)), ("lid_near", "head", (109, 127), (109, 152)),
    ("t1", "hips", (166, 146), (206, 134)), ("t2", "t1", (206, 134), (218, 100)), ("t3", "t2", (217, 98), (220, 46)),
    ("kn1", "chest", (128, 166), (124, 190)), ("kn2", "kn1", (122, 192), (96, 210)),
    ("kf1", "chest", (70, 172), (50, 170)), ("kf2", "kf1", (44, 172), (28, 200)),
    ("fn1", "chest", (134, 168), (138, 200)), ("fn2", "fn1", (138, 200), (129, 230)), ("fn3", "fn2", (129, 230), (144, 247)),
    ("ff1", "chest", (82, 176), (62, 192)), ("ff2", "ff1", (62, 192), (64, 214)), ("ff3", "ff2", (64, 214), (52, 227)),
    ("mn1", "body", (156, 170), (180, 196)), ("mn2", "mn1", (180, 196), (173, 222)), ("mn3", "mn2", (173, 222), (192, 234)),
    ("hn1", "hips", (178, 160), (206, 180)), ("hn2", "hn1", (206, 180), (203, 206)), ("hn3", "hn2", (203, 206), (222, 218)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", 1), ("mn1", "mn2", "mn3", -1), ("hn1", "hn2", "hn3", -1)]
LOOSE = [("t2", 0.08, 140.0, 11.0), ("t3", 0.12, 120.0, 10.0), ("kn2", 0.1, 150.0, 11.0), ("kf2", 0.1, 150.0, 11.0)]

# I pezzi veri, seguiti lungo il bordo di fuori della loro riga nera: il contorno resta tutto a chi e' davanti.
TAIL = [(164.5, 134), (164, 124), (170, 116), (180, 116), (184, 119), (185, 113), (190, 111), (198, 111), (195, 104), (200, 97), (205, 95), (206, 90), (238, 96), (241, 108), (236, 117), (229, 123), (229, 131), (220, 138), (220, 145), (214, 154), (206, 157), (200, 164.5), (195, 164.5), (187, 158), (184.5, 152), (184.5, 145), (181, 138), (172, 136.5)]
BALL = [(207, 97), (206, 91), (196, 91), (189, 85), (189, 78), (193, 74), (186, 72), (185, 58), (200, 43), (208, 43), (218, 37), (231, 37), (237, 43), (239, 50), (246, 56), (247, 64), (256, 75), (256, 88), (247, 91), (238, 98.5), (224, 98.5)]
HEAD = [(41, 112), (46, 92), (62, 88), (80, 79), (94, 70), (108, 69), (120, 76), (134, 90), (144, 106), (148, 120), (144, 134), (142, 144), (130, 154), (112, 158), (94, 152), (80, 147), (70, 151), (58, 154), (48, 146), (44, 132)]
CLAW = [(82, 207), (84, 194), (89, 186), (96, 184), (104, 185), (107, 178), (113, 170), (121, 168.5), (134, 170), (139.5, 178), (143.5, 190), (143.5, 206), (137, 212), (131, 218), (123, 225), (114, 230), (104, 230.5), (97, 228), (90, 220), (92, 215), (100, 214), (99.5, 208), (96, 212), (89, 213)]
CLAW_FAR = [(0, 172), (5, 163), (16, 159), (24, 160), (26, 152), (36, 149), (44, 156), (54, 158.5), (59, 166), (61.5, 178), (59, 184), (53.5, 190), (53, 212), (40, 213), (38, 204), (34, 204), (34, 211), (26, 211), (16, 201), (6, 198), (0, 186)]
FRONT = [(141, 176), (147, 178), (150.5, 186), (151, 205), (145, 208), (138.5, 212), (139, 228), (149, 238), (150, 249), (145, 255), (131, 255), (121, 250), (118.5, 242), (119, 229), (128, 220)]
FRONT_FAR = [(48, 232), (47, 222), (51, 216), (57, 213), (56, 206), (53, 200), (50, 190), (57, 184), (66, 180), (77, 178.5), (89, 180), (87, 185), (79, 194), (74, 200), (74, 210), (79.5, 219), (77, 226), (69, 230), (60, 233)]
MID = [(149, 188), (147.5, 177), (151, 171), (159, 168.5), (168, 170), (177, 175.5), (187, 185), (192, 194), (191, 204), (185, 210), (185, 216), (191, 221), (199, 231), (193, 239), (178, 240), (167, 236), (164, 228), (166, 214), (167, 201), (160, 196)]
HIND = [(173, 176), (171.5, 166), (173, 157), (177, 154), (184, 156.5), (193, 163), (205, 167), (215, 173), (218, 181), (214, 194), (217, 203), (225, 208), (227, 216), (223, 223), (206, 223), (196, 219), (193, 208), (194, 187), (186, 182), (176, 178)]

BODY = [(60, 164), (58, 148), (72, 146), (96, 150), (118, 156), (134, 150), (143, 140), (143, 126), (150, 122), (164, 122), (166, 134), (180, 136), (187, 146), (188, 158), (174, 160), (172, 174), (152, 174), (148, 188), (140, 190), (134, 174), (112, 174), (98, 186), (62, 184), (60, 172)]


def build_parts(src):
    wipe(src, [(56, 160), (62, 160), (62, 169), (56, 169)], [(92, 181), (99, 181), (99, 186), (92, 186)], [(50, 200), (57, 200), (57, 207), (50, 207)], [(174, 175), (180, 175), (180, 181), (174, 181)])
    dust(src)

    def piece(name, bones, real, hidden=None, color=LIMB):
        """Quello che si vede, e sotto il resto della sua forma, tonda, col suo contorno."""
        part = Part(name, bones, BLOCK, INK)
        part.keeps, part.grow = True, 0.0
        if hidden:
            part.fill(smooth_shape(hidden), color, 4.0)
        return part.take(src, real)
    leg = lambda name, title, real, hidden: piece(title, [f"{name}{k}" for k in (1, 2, 3)], real, hidden)
    ball = piece("ball", ["t3"], BALL)
    tail = piece("tail", ["t1", "t2", "t3"], TAIL, [(152, 142), (158, 128), (172, 121), (190, 126), (190, 150), (178, 156), (162, 154)], STEEL_DARK)
    tail.fill(ellipse(218, 92, 15, 12), STEEL_DARK)
    ff = leg("ff", "front_far", FRONT_FAR, [(51, 198), (52, 184), (66, 172), (86, 164), (98, 170), (94, 182), (78, 192), (66, 206)])
    hn = leg("hn", "hind", HIND, [(170, 168), (171, 158), (178, 154), (190, 160), (188, 172), (178, 176)])
    mn = leg("mn", "mid", MID, [(147, 180), (150, 171), (158, 168), (170, 172), (170, 184), (156, 188)])
    fn = leg("fn", "front", FRONT, [(123, 232), (126, 212), (125, 194), (127, 176), (137, 168), (147, 175), (149, 196), (142, 210), (136, 232)])
    far = piece("claw_far", ["kf1", "kf2"], CLAW_FAR)
    head = piece("head", ["head"], HEAD)
    claw = piece("claw", ["kn1", "kn2"], CLAW)
    body = Part("body", ["chest", "body", "hips"], BLOCK, INK)
    body.keeps, body.grow = True, 0.0
    body.fill(smooth_shape([(57, 170), (62, 154), (86, 143), (112, 138), (134, 136), (154, 136), (176, 146), (184, 162), (170, 180), (128, 188), (80, 183)]), TRUNK, 4.0)
    # La groppa sotto la testa: due blocchi, che si vedono quando la testa si abbassa.
    body.fill(smooth_shape([(110, 149), (115, 142), (128, 139.5), (140, 141), (141, 149), (126, 154)]), STEEL_DARK, 2.6)
    body.fill(smooth_shape([(80, 154), (85, 147), (97, 143.5), (107, 146), (107, 153), (92, 157)]), STEEL_DARK, 2.6)
    body.take_rest(src, BODY, [tail, ff, ball, hn, mn, fn, far, head, claw])
    # Il grappolo sta davanti a tutto: quando cala picchia davanti alla testa.
    parts = rig_scorpion.slivers([tail, ff, body, hn, mn, fn, head, far, claw, ball], src, INK_MAX)[:-1]
    # Le palpebre: chiuse sono una riga quasi dritta.
    for name, (cx, cy, rx, ry) in (("lid_far", (51.5, 138, 5.4, 10.6)), ("lid_near", (109.4, 139.6, 10.8, 12.4))):
        lid = Part(name, [name], BLOCK / 2, INK)
        lid.fill(ellipse(cx, cy, rx, ry), STEEL_DARK)
        lid.fill([(cx - rx, cy + 3)] + ellipse(cx, cy, rx, ry, 20, np.pi, 2 * np.pi) + [(cx + rx, cy + 3)], STEEL)
        lid.stroke(curve([(cx - rx * 0.92, cy + 3), (cx, cy + 4.6), (cx + rx * 0.92, cy + 3)]), 2.6)
        parts.append(lid)
    return parts + [ball]


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (136, 166), (124, 90))
    elif part.name in ("tail", "claw", "claw_far"):
        w.chain(part.bones, 7.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    return rig_scorpion_magnet.clips(Four(BONES, down=41.0, splay=(34.0, 26.0, -26.0, -24.0), hip=(168, 164)))
