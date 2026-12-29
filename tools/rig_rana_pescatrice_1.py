"""Ricetta della rana pescatrice, stadio 1: il pesciolino tondo con una lunghissima antenna e una goccia di luce in punta. L'antenna e'
nove ossa in fila; la goccia ha di ricambio quella spenta e quella abbagliante; luccichio e fulmine sono disegnati nuovi.
Si sforna con python3 tools/rig_bake.py rana_pescatrice_1."""

import numpy as np

import rig_angler as lure
import rig_angler_baby
import rig_moves
from rig_core import Part, ellipse, near_to, poly_mask, smooth_shape, step
from rig_dots import sweep
from rig_float import Float

NAME = "rana_pescatrice_1"
PICTURE = "rana_pescatrice_1"
BLOCK = 1.0
INK = (2, 2, 9)
INK_MAX = 0.13
FLOATS = True
GOLD, SHADE = (238, 200, 60), (186, 131, 48)
ROLES = rig_moves.ROLES
LEGS = []

# Dove si piega l'antenna, dalla fronte alla goccia.
ROD = [(70, 136), (100, 121), (124, 105), (142, 82), (149, 56), (143, 32), (128, 15), (105, 7), (82, 16), (66, 53)]
RODS = [f"rod{k}" for k in range(1, 10)]
DROP = (66, 47)
BONES = [
    ("body", None, (108, 180), (108, 122)),
    ("snout", "body", (62, 186), (22, 184)), ("belly", "body", (80, 198), (80, 226)),
    ("tail1", "body", (146, 184), (180, 178)), ("tail2", "tail1", (180, 178), (206, 170)), ("tail3", "tail2", (203, 172), (222, 164)),
    ("up", "tail3", (214, 160), (232, 130)), ("low", "tail3", (214, 176), (232, 194)),
    ("dorsal", "body", (156, 154), (172, 140)), ("finfar", "body", (93, 224), (98, 240)),
    ("fin", "body", (113, 206), (130, 228)), ("fin2", "fin", (130, 228), (146, 249)),
    ("eye_far", "body", (38, 158), (30, 158)), ("lid_far", "eye_far", (35, 145), (35, 170)),
    ("pupil", "body", (80, 183), (80, 172)), ("lid_near", "body", (80.5, 168), (80.5, 198)),
    ("lid_gape", "snout", (43, 188), (43, 206)),
    *[(name, "body" if k == 0 else RODS[k - 1], ROD[k], ROD[k + 1]) for k, name in enumerate(RODS)],
    ("glint", "rod9", DROP, (66, 24)), ("bolt", "body", (8, 40), (148, 40)),
    ("show_off8", "rod8", ROD[8], ROD[7]), ("show_off9", "rod9", ROD[8], ROD[9]),
    ("show_lit8", "rod8", ROD[8], ROD[7]), ("show_lit9", "rod9", ROD[8], ROD[9]),
]
LOOSE = [("rod6", 0.1, 150.0, 11.0), ("rod7", 0.14, 130.0, 10.0), ("rod8", 0.18, 120.0, 9.0), ("rod9", 0.22, 110.0, 9.0), ("up", 0.2, 130.0, 10.0), ("low", 0.2, 130.0, 10.0), ("fin2", 0.25, 120.0, 9.0), ("finfar", 0.2, 130.0, 9.0), ("dorsal", 0.1, 160.0, 10.0)]

BODY = smooth_shape([(19, 178), (22, 169), (30, 163), (38, 153), (44, 142), (56, 129), (74, 120), (85, 118.6), (94, 117.4), (103, 116.8), (110, 117.2), (116, 118.8), (122, 121.6), (128, 125), (135, 130.4), (145, 138.8), (156, 152), (166, 161), (180, 164), (196, 164.5), (209, 165.5), (212, 170), (200, 184), (180, 199), (160, 211.4), (150, 208), (137, 212.6), (126, 219.6), (112, 227.6), (90, 229), (66, 224), (42, 211), (25, 194)])
ANTENNA = [(40, -5), (170, -5), (170, 60), (152, 98), (118, 119.5), (113, 121), (107, 124), (101, 128), (92, 130.4), (83, 132.8), (74, 136.6), (67, 140), (64.6, 139.4), (70, 131), (77, 123.4), (80, 118), (100, 103), (122, 80), (45, 72)]
FLUKE = [(192, 124), (240, 124), (240, 202), (214, 202), (197, 189.5), (199.5, 184.5), (206, 178.5), (211.8, 172), (211.8, 167), (205, 166.8), (192, 166.8)]
DORSAL = [(150.5, 142.5), (152, 135), (176, 135), (177, 146), (169, 152), (169, 161), (161, 161), (154, 153)]
FIN = [(105, 208), (107, 202), (113, 199.5), (120, 202), (122, 206), (133, 208.5), (142.5, 214.4), (150, 224), (152, 252), (145, 256), (134, 252), (122, 241), (113, 228), (110, 216)]
FIN_FAR = [(82, 228.6), (104, 228.6), (103, 243), (92, 243)]
EYE_FAR = [(24, 143), (42, 143), (41, 152), (38, 158.5), (33, 164.5), (27, 168.5), (24, 168)]
EYE = ellipse(80.5, 183, 13.3, 14.8)


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    everywhere = [(-5, -5), (261, -5), (261, 261), (-5, 261)]
    fluke = new("fluke", ["tail2", "tail3", "up", "low"]).reach(smooth_shape([(188, 160), (200, 150), (214, 152), (216, 172), (208, 188), (194, 184)]), shade=1.0).take(src, FLUKE)
    dorsal = new("dorsal", ["dorsal"]).reach(smooth_shape([(152, 143), (158, 141), (167, 153), (164, 163), (157, 168), (150, 158)]), shade=1.0).take(src, DORSAL)
    finfar = new("finfar", ["finfar"]).reach(smooth_shape([(84, 216), (102, 216), (104, 232), (86, 232)]), shade=1.0).take(src, FIN_FAR)
    eye_far = new("eye_far", ["eye_far"]).reach(keeps=True, outlined=False, grow=0.0).fill(ellipse(37.5, 157, 11.0, 12.6), INK).take(src, EYE_FAR)
    lid_far = new("lid_far", ["lid_far"]).fill(ellipse(37.0, 157.2, 11.8, 13.2), INK).fill(ellipse(37.4, 157.4, 8.6, 10.2), GOLD).stroke([(28.4, 161), (38, 161.6)], 2.6)

    # L'occhio vicino: il nero resta dov'e', luce e riflesso viola ci scorrono dentro.
    eye = new("eye_near", ["body"]).reach(keeps=True, outlined=False, grow=0.0).fill(ellipse(80.5, 183, 12.0, 13.4), INK)
    inside = poly_mask(ellipse(80.5, 183, 11.2, 12.4)) > 0.5
    light = inside & (src[..., :3].max(-1) > 0.16)
    light = near_to(light, 0.8) & inside
    pupil = new("pupil", ["pupil"]).reach(keeps=True, outlined=False, grow=0.0).take_mask(src, light)
    eye.take_mask(src, (poly_mask(EYE) > 0.5) & ~light & (src[..., :3].max(-1) < 0.3))
    lid = new("lid_near", ["lid_near"]).fill(ellipse(80.5, 182, 14.4, 16.6), GOLD).fill([(66, 191.5), (95, 191.5), (91, 197), (80.5, 199), (71, 196)], SHADE).stroke([(69, 186.4), (80, 187.4), (92, 186.6)], 3.0)
    gape = new("lid_gape", ["lid_gape"])
    mouth = smooth_shape([(30, 185), (38, 189), (47, 189.5), (53, 187), (54, 195), (48, 203), (39, 202), (32, 195)])
    gape.fill(mouth, (58, 22, 40), 2.8).fill(ellipse(43.5, 199.5, 6.0, 3.0), (214, 104, 104))

    antenna = new("antenna", ["body"] + RODS).reach(shade=1.0).take(src, ANTENNA)
    fin = new("fin", ["fin", "fin2"]).reach(shade=1.0).take(src, FIN)
    body = new("body", ["body", "snout", "belly", "tail1", "tail2"]).reach(BODY, line=3.4, shade=1.0, ink_reach=0.6)     # il contorno ce l'ha gia': niente rametti presi da antenna e pinna
    # Le briciole d'oro e di crema lungo i tagli restano al corpo.
    warm = (src[..., 0] > src[..., 2] + 0.16) | (src[..., :3].min(-1) > 0.45)
    for part, zone in ((antenna, [(60, 100), (125, 100), (125, 145), (60, 145)]), (fin, [(100, 196), (141, 196), (141, 218), (116, 218), (100, 222)]), (fluke, [(190, 160), (212, 160), (212, 190), (190, 190)]), (dorsal, [(144, 140), (156, 146), (164, 158), (160, 164), (144, 150)])):
        part.real[..., 3] *= ~((poly_mask(zone) > 0.5) & warm)
    body.fill([(72, 127), (80, 124), (94, 123.6), (106, 126), (98, 132), (84, 137), (72, 140)], GOLD).fill([(104, 197), (122, 197), (122, 205.4), (104, 205.8)], SHADE).fill([(104, 205.8), (122, 205.4), (136, 207), (143, 216), (126, 222.6), (108, 226)], (202, 184, 163))
    others = [fluke, dorsal, finfar, eye_far, eye, pupil, antenna, fin]
    body.take_rest(src, everywhere, others)

    # Luci nuove: goccia spenta, goccia abbagliante, il luccichio che le sta dietro e il fulmine che ne esce.
    drop = [(94, 2), (94, 20), (80, 30), (82, 70), (48, 70), (48, 30), (70, 14), (84, 2)]
    off, lit = new("show_off", ["show_off8", "show_off9"]), new("show_lit", ["show_lit8", "show_lit9"])
    off.under, lit.under = lure.tinted(src, drop, lure.switched_off), lure.tinted(src, drop, lure.blazing)
    glint = new("show_glint", ["glint"])
    for long, short, color in ((42, 15, (240, 164, 26)), (37, 12.5, (255, 224, 92)), (30, 10.5, (255, 252, 226))):
        glint.fill(lure.star(DROP, long, short, 6, 14), color)
    bolt = new("show_bolt", ["bolt"])
    lure.bolt_shape(bolt, [(2, 40), (36, 21), (52, 55), (90, 25), (104, 53), (156, 38)], 17.0, [([(90, 27), (103, 9), (130, 6)], 7.0)])
    parts = [eye_far, lid_far, finfar, dorsal, fluke, body, eye, pupil, lid, gape, glint, bolt, antenna, off, lit, fin]
    sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name in ("antenna", "show_off", "show_lit"):
        names = RODS if part.name == "antenna" else [part.bones[0]] * 8 + [part.bones[1]]
        lure.strand_weights(w, names, ROD)
    elif part.name == "body":
        tail1, tail2 = step(132, 170, w.x), step(168, 196, w.x)
        snout = 0.8 * step(66, 30, w.x) * step(140, 172, w.y)
        belly = 0.8 * step(196, 224, w.y) * (1 - snout) * (1 - tail1)
        w.put("tail2", tail2).put("tail1", tail1 * (1 - tail2)).put("snout", snout).put("belly", belly)
        w.put("body", np.maximum(1 - tail1 - snout - belly, 0))
    elif part.name == "fluke":
        root = step(204, 192, w.x)
        up, low = step(160, 140, w.y) * (1 - root), step(174, 192, w.y) * (1 - root)
        w.put("tail2", root).put("up", up).put("low", low).put("tail3", 1 - root - up - low)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_angler_baby.clips(Float(BONES, hip=(186, 176), shoulder=(40, 184), middle=(104, 180), whip=[0.3, 0.45, 0.5], late=0.045), lure.Lure(RODS, ROD), BONES, PICTURE)
