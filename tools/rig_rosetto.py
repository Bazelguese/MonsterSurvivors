"""Ricetta di Rosetto (axolotl, stadio 1): tondo e sorridente, con sei ciuffi di branchie che non stanno mai fermi.
Il disegno guarda a destra (FLIPPED); le misure qui sotto sono quelle del disegno. Si sforna con python3 tools/rig_bake.py rosetto."""

import numpy as np

import rig_heavy
import rig_moves
import rig_bat
import rig_axolotl_smile
import rig_dots
import rig_swim
from rig_core import Part, dust, ellipse, smooth_shape, step
from rig_four import Four, curve

NAME = "axolotl_1"
PICTURE = "axolotl_1"
FLIPPED = True
BLOCK = 1.0
INK = (34, 0, 6)
INK_MAX = 0.17
INK_REACH = 7.0
SPUR = 8.0
TIDY = True
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
PINK, WINE, LIPS = (255, 124, 161), (92, 12, 34), (182, 66, 94)
BACK, FLANK, NECK, SHADE = (226, 80, 117), (250, 90, 134), (238, 80, 122), (197, 73, 104)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (132, 200), (132, 150)),
    ("hips", "body", (120, 192), (90, 184)),
    ("chest", "body", (140, 196), (172, 180)),
    ("head", "chest", (156, 160), (206, 140)),
    ("lid_near", "head", (157, 125), (157, 142)), ("lid_far", "head", (206, 125), (206, 142)), ("lid_mouth", "head", (182, 142), (182, 159)),
    ("g1", "head", (132, 110), (98, 58)), ("g2", "head", (130, 120), (62, 108)), ("g3", "head", (130, 142), (76, 150)),
    ("f1", "head", (210, 112), (206, 58)), ("f2", "head", (218, 122), (244, 108)), ("f3", "head", (218, 146), (230, 168)),
    ("tail1", "hips", (88, 186), (46, 206)), ("tail2", "tail1", (46, 206), (6, 210)),
    ("fn1", "chest", (138, 184), (126, 208)), ("fn2", "fn1", (126, 208), (127, 232)), ("fn3", "fn2", (127, 232), (138, 246)),
    ("ff1", "chest", (188, 188), (196, 210)), ("ff2", "ff1", (196, 210), (198, 228)), ("ff3", "ff2", (198, 228), (210, 240)),
    ("hn1", "hips", (96, 190), (90, 212)), ("hn2", "hn1", (90, 212), (84, 228)), ("hn3", "hn2", (84, 228), (90, 240)),
    ("hf1", "hips", (160, 198), (160, 214)), ("hf2", "hf1", (160, 214), (160, 226)), ("hf3", "hf2", (160, 226), (170, 235)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("g1", 0.25, 110.0, 8.0), ("g2", 0.3, 100.0, 8.0), ("g3", 0.3, 100.0, 8.0), ("f1", 0.25, 110.0, 8.0), ("f2", 0.3, 100.0, 8.0), ("f3", 0.3, 100.0, 8.0), ("tail1", 0.2, 120.0, 10.0), ("tail2", 0.4, 90.0, 8.0)]

# I tagli seguono il contorno di ognuno, pixel per pixel: cosi' nessuno si porta via il nero del vicino.
HIND = [(88, 189.6), (90, 194.6), (97, 195), (101, 200), (101.4, 208), (106, 205.6), (108.6, 208), (109.6, 212), (100, 224), (96, 229), (99, 235), (99, 242), (92, 243), (87, 243), (78, 247), (70, 246), (70, 243), (61, 243), (61, 232.4), (66, 231), (76, 226), (77.4, 221.6), (73, 221.8), (73.6, 211), (80, 199)]
FRONT = [(132, 174.6), (138, 176), (145, 178.6), (149, 186), (147.4, 193.6), (150, 194), (150, 200), (143, 210.8), (137, 211), (137, 215), (142, 215), (143, 226), (149, 233.6), (153, 238), (153, 247), (147, 248), (147, 253), (140, 255), (134, 251), (130, 256), (124, 256), (118, 249), (106, 249), (105, 238), (112.4, 229), (112.4, 214), (117, 213), (117, 203), (122, 190)]
HIND_FAR = [(150, 215.4), (156, 214.4), (169, 211), (169, 207), (174, 208), (174, 221), (181.4, 228.6), (178, 238), (170, 241), (163, 240.6), (160, 238), (150, 238), (148.6, 232), (151, 226), (141, 215.6)]
FRONT_FAR = [(177.6, 200.4), (183, 193), (190.4, 184), (198, 184), (202, 194), (207, 203), (208, 212), (208, 221), (216, 227), (222, 235), (222, 247), (206, 246), (202, 249), (196, 249), (190, 244), (178, 243), (178, 236), (182, 229.6), (181, 218), (179.6, 210), (177, 206)]
HEAD = [(136.6, 106), (138, 103), (140, 101.4), (150, 97), (160, 95.4), (171, 95.4), (174, 100), (182, 101), (191, 102.6), (191, 98), (199, 102), (206, 107), (212, 115.6), (215, 121), (218, 130), (220, 136), (222.8, 146), (222.8, 153), (217, 163), (212, 167), (206, 166), (204.6, 172.6), (196.4, 174), (191, 170.2), (170, 169.4), (150, 172), (146, 172), (136, 167.4), (129, 161), (130, 156), (130, 152), (128, 140), (128, 128), (128, 112), (134, 110), (136.6, 106), (133, 98)]
G1 = [(72, 80), (72, 54), (78, 50), (78, 43), (98, 43), (104, 48), (112, 49), (114, 52), (122, 52), (130, 62), (130, 66), (135, 66), (138, 71), (138, 86), (135.6, 88.6), (137.8, 99), (138, 103), (136.6, 106), (134, 110), (128, 112), (128, 113), (119, 111.5), (113, 106), (110, 100), (104, 95), (98, 88), (79, 88), (80, 80)]
G2 = [(49, 117), (49, 104), (60, 97), (64, 96), (64, 91), (79, 88), (98, 88), (104, 95), (110, 100), (113, 106), (119, 111.5), (128, 113), (128, 128), (112, 129.6), (106, 131), (97, 129.8), (94, 132.4), (86, 134.4), (86, 131.8), (76, 133), (70, 130), (69, 127), (61, 128), (57, 123), (57, 117)]
G3 = [(76, 133), (86, 131.8), (86, 134.4), (94, 132.4), (97, 129.8), (106, 131), (112, 129.6), (128, 128), (128, 140), (130, 152), (130, 156), (129, 161), (127, 161.8), (126.8, 167), (124, 172.4), (119, 172), (116, 168.6), (111, 176.8), (107, 176.8), (104.6, 174), (103, 168.6), (96, 174.4), (90.6, 174.2), (87, 170), (86.8, 163), (80, 167.4), (74, 171), (67, 170.6), (67, 158), (68.4, 150), (66, 149), (66, 142)]
F1 = [(181, 64), (181, 52), (188, 48), (214, 48), (221, 58), (226, 66), (233, 67), (233, 98), (228, 102), (223, 104), (222.6, 113), (214, 116), (212, 115.6), (206, 107), (199, 102), (191, 98), (191, 95.4), (185, 92.6), (187, 92), (187, 85), (183, 84), (182, 78), (182, 68)]
F2 = [(233, 97), (236, 94), (245, 94), (247, 98), (253, 98), (255, 105), (255.6, 113), (255.6, 122), (253, 130), (246, 130), (246, 137), (241, 140.6), (228, 140.8), (224, 139), (224, 135), (220, 135.6), (218, 130), (215, 121), (212, 115.6), (214, 116), (222.6, 113), (223, 104), (228, 102)]
F3 = [(220, 135.6), (224, 135), (224, 139), (228, 140.8), (241, 140.6), (245.6, 151), (245.6, 165), (241, 169), (235, 169), (233, 174), (226, 181), (220, 181), (217.6, 176.6), (215, 178), (208, 178), (204, 173), (206, 166), (212, 167), (217, 163), (222.8, 153), (222.8, 146)]


def build_parts(src):
    dust(src)
    rig_bat.clean_rim(src, INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    pink = lambda c: c[..., 0] > 0.7
    own = {"like": pink, "keeps": True, "line": 5.0, "grow": 5.0}
    soft = {"like": pink, "keeps": True, "outlined": False, "grow": 5.0}
    leg = lambda name, title, shape, root, how: new(title, [f"{name}{k}" for k in (1, 2, 3)]).reach(root, **how).take(src, shape)
    gill = lambda name, shape, root, how: new(name, [name]).reach(root, **how).take(src, shape)
    f1, f2, f3 = gill("f1", F1, ellipse(206, 113, 11, 11), own), gill("f2", F2, ellipse(213, 126, 9, 8), own), gill("f3", F3, ellipse(212, 150, 10, 10), own)
    hf = leg("hf", "hind_far", HIND_FAR, ellipse(160, 206, 11, 12), own)
    ff = leg("ff", "front_far", FRONT_FAR, ellipse(184, 188, 12, 14), own)
    # Zampe e branchie vicine sono un colore solo con il corpo e la testa: dove si attaccano continuano senza bordo.
    hn = leg("hn", "hind", HIND, ellipse(96, 197, 10, 9), soft)
    fn = leg("fn", "front", FRONT, ellipse(136, 186, 11, 10), soft)
    g1, g2, g3 = gill("g1", G1, smooth_shape([(120, 104), (128, 98), (138, 106), (142, 116), (134, 122), (124, 116)]), soft), gill("g2", G2, ellipse(132, 121, 11, 8), soft), gill("g3", G3, ellipse(133, 143, 11, 12), soft)
    head = new("head", ["head"]).reach(keeps=True).take(src, HEAD)
    # Corpo e coda sono un pezzo solo: la schiena non ha giunture. Sotto le zampe e la testa continua, dipinto a mano.
    body = new("body", ["chest", "body", "hips", "tail1", "tail2"])
    body.reach(smooth_shape([(62, 158), (78, 138), (98, 114), (116, 95), (132, 86), (150, 84), (170, 91), (182, 91), (192, 97), (199, 110), (202, 128), (201, 146), (197, 168), (196, 184), (188, 192), (176, 204), (150, 212), (120, 212), (106, 212), (92, 224), (76, 229), (60, 230), (60, 190)]), keeps=True, line=5.0, grow=4.0)
    body.fill([(56, 150), (84, 124), (118, 88), (140, 80), (172, 86), (190, 94), (208, 120), (206, 180), (140, 180), (110, 184), (56, 184)], BACK)
    body.fill([(74, 172), (88, 160), (112, 156), (134, 160), (150, 166), (196, 166), (194, 184), (176, 206), (110, 214), (76, 226), (70, 196)], FLANK)
    body.fill([(136, 150), (190, 150), (196, 170), (176, 180), (150, 176), (138, 168)], NECK)
    body.fill([(108, 198), (118, 196), (140, 201), (178, 200), (172, 214), (110, 216), (76, 232), (60, 232), (76, 214), (98, 208)], SHADE)
    body.take_rest(src, [(0, 160), (60, 140), (70, 128), (128, 80), (176, 78), (185, 92.6), (191, 95.4), (192, 104), (198, 168), (198, 184), (190.4, 184), (177, 206), (169, 211), (150, 215.4), (108, 215), (78, 234), (60, 240), (0, 240)], [f1, f2, f3, hf, ff, hn, fn, g1, g2, g3, head])
    # Il bordo scuro della testa dietro ai ciuffi lontani: si vede solo quando loro si spostano.
    rim = new("rim", ["head"])
    rim.outlined = False
    rim.stroke([(172, 99), (191, 101), (199, 104.5), (206, 109.5), (211, 117), (214, 124), (217, 134), (219, 146), (218.6, 153), (214, 161), (207, 165)], 9.0, INK)
    parts = [rim, f1, f2, f3, hf, ff, body, hn, fn, g2, g1, g3, head]
    # Occhi chiusi: una riga quasi dritta, senza sorriso.
    for name, (cx, cy, rx, ry) in (("lid_near", (157, 133.5, 8.4, 8.6)), ("lid_far", (206.5, 133, 5.4, 7.8))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy + 1.5, rx + 0.8, ry + 1.5), PINK)
        lid.stroke([(cx - 0.95 * rx, cy + 0.6), (cx - 0.3 * rx, cy + 1.8), (cx + 0.3 * rx, cy + 1.8), (cx + 0.95 * rx, cy + 0.6)], 3.0, WINE)
        parts.append(lid)
    # La bocca di chi sta male: copre il sorriso con la pelle della faccia e ci mette una riga quasi dritta, un po' in giu' ai lati.
    mouth = new("lid_mouth", ["lid_mouth"])
    mouth.fill([(151.5, 143.6), (212, 143.6), (212, 151), (206, 155), (196, 157.6), (182, 158.4), (168, 157.8), (158, 155), (151.5, 150)], PINK)
    mouth.stroke([(162, 153), (170, 151.4), (182, 151), (194, 151.4), (202, 153)], 4.6, LIPS)
    parts.append(mouth)
    rig_dots.sweep(src, parts)
    return parts


# Quando si spegne il sorriso (secondi : 0 = sorride, 1 = no). In tutti gli altri movimenti sorride.
SAD = {"colpito": ".02:0 .05:1 .7:1 .76:0", "cade": ".02:0 .05:1 1.0:1", "si_rialza": "0:1 .84:1 .92:0", "stanco": "0:1 3.4:1"}


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (120, 92), (132, 168))
        # Dietro le anche comincia la coda.
        back, tip = step(96, 66, w.x), step(56, 36, w.x)
        w.w *= (1 - back)[:, None]
        w.add("tail1", back * (1 - tip)).add("tail2", back * tip)
    elif len(part.bones) == 3:
        w.leg(part.bones, -4.0, 2.0)


def clips():
    # Il disegno guarda a destra: per i conti le ossa si specchiano.
    flip = [(name, parent, (256 - x, y), (256 - u, v)) for name, parent, (x, y), (u, v) in BONES]
    made = rig_axolotl_smile.clips(Four(flip, down=22.0, splay=(22.0, 18.0, -14.0, -10.0), whip=[0.4, 0.6]))
    for name, clip in made.items():
        like = np.asarray(clip["tracks"]["lid_near.lungo"], float)
        clip["tracks"]["lid_mouth.lungo"] = curve(clip["seconds"], SAD[name]) if name in SAD else np.zeros_like(like)
    made = rig_swim.open_eyes(made)
    # Le palpebre crescono con la testa: se no, a guance gonfie, sotto la riga spunta il bordo dell'occhio.
    for clip in made.values():
        tracks = clip["tracks"]
        for side in ("largo", "lungo"):
            for lid in ("lid_near", "lid_far", "lid_mouth"):
                if f"head.{side}" in tracks and f"{lid}.{side}" in tracks:
                    tracks[f"{lid}.{side}"] = (1.0 + np.asarray(tracks[f"{lid}.{side}"], float)) * (1.0 + np.asarray(tracks[f"head.{side}"], float)) - 1.0
    return made
