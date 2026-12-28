"""Ricetta di Pipiferro (pipistrello, stadio 1): non vola ancora. Cammina a balzi sulle due falci d'acciaio, come fanno i
pipistrelli a terra coi polsi, e con quelle colpisce. Si sforna con python3 tools/rig_bake.py pipiferro."""

import numpy as np

import rig_bat
import rig_bat_perch
import rig_bug
import rig_dots
from rig_core import Part, dust, ellipse, smooth_shape, step
from rig_four import Four

NAME = "pipistrello_1"
PICTURE = "pipistrello_1"
BLOCK = 1.6
INK = (0, 0, 0)
INK_MAX = 0.05
INK_REACH = 8.0
SPUR = 9.0
TIDY = True
FUR = (66, 62, 69)
ROLES = rig_bug.ROLES
LEGS = []

BONES = [
    ("body", None, (116, 236), (116, 160)),
    ("head", "body", (108, 146), (92, 84)),
    ("ear_near", "head", (118, 84), (170, 22)), ("ear_far", "head", (54, 74), (80, 6)),
    ("lid_near", "head", (108, 108), (108, 138)), ("lid_far", "head", (41, 102), (41, 130)),
    ("tail1", "body", (156, 166), (240, 182)),
    ("blade_near", "body", (123, 156), (126, 243)), ("blade_far", "body", (47, 156), (27, 224)),
    ("hn3", None, (166, 230), (140, 250)), ("hf3", None, (86, 226), (62, 240)),
]
LOOSE = [("ear_near", 0.35, 130.0, 9.0), ("ear_far", 0.35, 120.0, 9.0), ("tail1", 0.08, 130.0, 10.0)]

# I tagli passano dove finisce il contorno di ognuno, pixel per pixel: cosi' nessuno si porta via il nero del vicino.
HEAD = [(0, 0), (182, 0), (182, 60), (170, 92), (179, 94), (177, 104), (172, 111), (167, 112), (160, 118), (152, 121.5), (147, 122), (140, 124), (134, 127), (127, 130), (123, 136), (118, 140), (112, 144), (108, 147), (100, 149), (84, 151), (66, 152), (56, 152.5), (46, 153), (36, 150.5), (18, 142), (4, 130), (4, 116), (0, 104)]
EAR_FAR = [(18, 78), (18, 60), (56, 6), (80, -2), (88, -2), (88, 43), (86, 47), (80, 50.8), (68, 58.6), (67.2, 48.2), (59, 48.2), (48, 56), (41, 66), (39, 72), (39, 80), (35, 86), (32, 84), (31.4, 79), (24, 78)]
EAR_NEAR = [(103.4, 52), (105.4, 48.6), (105.4, 43), (170, 8), (184, 10), (184, 60), (172, 86), (164.2, 95), (158, 96), (150, 97.4), (145, 99.6), (144.6, 92), (151.2, 80), (151.2, 72), (148, 70.2), (136, 70.2), (128, 73), (122, 76), (116, 79), (108, 79), (98.6, 76), (101, 69), (103.4, 61)]
TUFT = [(114.8, 80), (119, 77), (125, 74.2), (128, 73), (136, 70.2), (148, 70.2), (151.2, 72), (151.2, 80), (144.6, 92), (145, 99.6), (150, 97.4), (158, 96), (164.2, 95), (180, 94), (178, 104), (172, 111), (167, 112), (160, 118), (150, 120), (141, 117), (135, 108), (131, 96), (124, 93.4), (115, 92)]
BLADE = [(105.5, 155), (106.5, 150), (110, 145.5), (114, 143.5), (122.4, 144.5), (122.4, 153.4), (129.5, 153.4), (134.2, 159), (137, 161), (145, 161), (145, 182), (143.4, 182), (143.4, 186), (142, 190.5), (140.5, 197), (138, 204), (136, 212), (134.4, 220), (134.4, 244), (122, 244), (117, 238), (113, 230), (112, 222), (110, 214), (108, 205), (106, 197)]
BLADE_FAR = [(35, 149), (46, 150), (51, 153), (50.4, 160), (49.6, 170), (55, 171), (58.6, 176), (58.6, 182), (55, 190), (49, 196.5), (42, 206), (36, 215), (31, 228), (20, 228), (20, 190), (27, 165)]
FOOT = [(146.5, 212), (150, 212), (160, 217), (172, 223), (179, 229), (180.8, 233), (181, 246), (170, 252), (132, 256), (132, 248), (138, 238), (146, 231), (143.5, 228), (143.5, 215)]
FOOT_FAR = [(70, 214.5), (78, 217), (92, 219), (102.4, 223), (104, 236), (84, 244), (54, 245), (54, 236), (61, 223)]
CHEST, BELLY, WING, WING_LOW = (30, 27, 31), (54, 49, 56), (80, 75, 83), (54, 48, 55)


def build_parts(src):
    dust(src)
    rig_bat.clean_rim(src, INK)
    # Un quadratino bianco rimasto fra il ciuffo e l'orecchio.
    src[139:147, 310:317, :3] = 0.0
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    thick = {"line": 8.0, "grow": 3.0, "keeps": True}
    far = new("blade_far", ["blade_far"]).reach(ellipse(45, 150, 9, 10), **thick).take(src, BLADE_FAR)
    hf = new("foot_far", ["hf3"]).reach(ellipse(86, 215, 15, 14), **thick).take(src, FOOT_FAR)
    hn = new("foot", ["hn3"]).reach(ellipse(161, 212, 15, 14), **thick).take(src, FOOT)
    ear_far = new("ear_far", ["ear_far"]).reach(smooth_shape([(26, 80), (30, 66), (44, 52), (60, 48), (78, 48), (80, 60), (72, 78), (56, 90), (34, 92)]), **thick).take(src, EAR_FAR)
    ear_near = new("ear_near", ["ear_near"]).reach(smooth_shape([(116, 84), (124, 70), (150, 66), (166, 84), (166, 100), (150, 106), (130, 102)]), **thick).take(src, EAR_NEAR)
    tuft = new("tuft", ["head"]).reach(keeps=True).take(src, TUFT)
    head = new("head", ["head"]).reach(smooth_shape([(96, 78), (102, 60), (116, 58), (134, 64), (152, 78), (160, 94), (150, 104), (120, 100)]), line=7.0, grow=0.0, keeps=True).take(src, HEAD, (EAR_FAR, EAR_NEAR, TUFT))
    near = new("blade", ["blade_near"]).reach(keeps=True).take(src, BLADE)
    body = new("body", ["body", "tail1"])
    # La groppa sotto la testa si scopre quando e' a terra: curva, coi suoi ciuffi, mai una riga dritta.
    ruff = [(41, 146), (52, 124), (70, 120), (82, 102), (90, 115), (102, 111), (118, 91), (126, 109), (138, 106), (156, 88), (161, 107), (169, 111), (178, 124), (182, 150)]
    body.reach([(43, 168)] + ruff + [(184, 226), (165, 227), (146, 227), (126, 225.5), (96, 225), (80, 220), (66, 209), (53, 197), (47, 184)], line=8.0, grow=6.0)
    # Sotto la falce vicina: il petto da una parte, l'ala dall'altra, coi loro colori e senza un taglio dritto.
    body.fill([(100, 140), (150, 140), (150, 218), (100, 218)], CHEST)
    body.fill([(100, 170), (122, 170), (128, 184), (130, 200), (120, 204), (100, 196)], BELLY)
    body.fill([(118, 139), (150, 139), (150, 192), (140, 188), (133, 180), (127, 166), (121, 152)], WING)
    body.fill([(140, 188), (150, 192), (150, 206), (143, 200), (138, 193)], WING_LOW)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [far, hf, hn, ear_far, head, ear_near, tuft, near])
    parts = [hf, hn, body, far, ear_far, head, ear_near, tuft]
    # Palpebre: sopra il colore della fronte, sotto quello della guancia; la riga e' quasi dritta.
    for name, (cx, cy, rx, ry), low in (("lid_near", (108.5, 123, 13.5, 14.2), (52, 46, 53)), ("lid_far", (41, 116, 12, 14.5), (66, 61, 69))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), low)
        lid.fill([(x, min(y, cy)) for x, y in ellipse(cx, cy, rx, ry)], (80, 74, 83))
        lid.stroke([(cx - 0.78 * rx, cy + 2.0), (cx - 0.3 * rx, cy + 4.0), (cx + 0.3 * rx, cy + 4.0), (cx + 0.78 * rx, cy + 2.0)], 4.5)
        parts.append(lid)
    parts.append(near)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x = w.x
    if part.name == "body":
        wag = step(150, 206, x)
        w.put("tail1", wag).put("body", 1 - wag)


def clips():
    # Le punte delle falci si muovono come due zampe davanti; poi le falci ci si voltano senza stirarsi.
    tips = [("fn3", None, (126, 243), (126, 250)), ("ff3", None, (27, 224), (27, 231))]
    made = rig_bat_perch.clips(Four(BONES + tips, down=17.0, whip=[1.0]))
    rig_bug.leash(made, {"hn": (158, 212), "hf": (86, 214)}, 8.0, pivot=(116, 236))
    rig_bat.wings_up(made, (116, 236), (156, 166), [(246, 206), (226, 237), (204, 237)], low=3.0)
    return rig_bat.open_eyes(rig_bat.stilts(made, {"fn": ("blade_near", (123, 156), (126, 243)), "ff": ("blade_far", (47, 156), (27, 224))}, (116, 236)))
