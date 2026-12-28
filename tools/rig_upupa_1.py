"""Ricetta dell'upupa, stadio 1: un pulcino tondo con la testa a piccone (becco lungo davanti, fiamma lunga dietro). Testa e fiamma
sono un pezzo solo, cosi' non c'e' nessun taglio; dietro la fiamma ci sono altre lingue uguali, ripiegate, che si vedono solo
quando la cresta si apre a ventaglio. Si sforna con python3 tools/rig_bake.py upupa_1."""

import numpy as np

import rig_dots
import rig_hoopoe_chick
import rig_moves
from rig_core import Part, cut, ellipse, poly_mask, smooth_shape, step
from rig_four import Four
from rig_float import lay_down

NAME = "upupa_1"
PICTURE = "upupa_1"
BLOCK = 1.0
INK = (32, 19, 1)
INK_MAX = 0.14
INK_REACH = 6.0
SPUR = 9.0
TIDY = True
CRUMBS = 5
SKIN, SKIN_DARK, RUST, CLAW = (244, 127, 36), (178, 76, 45), (137, 57, 37), (61, 40, 36)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (150, 206), (138, 176)),
    ("chest", "body", (142, 184), (118, 158)),
    ("neck", "chest", (124, 162), (120, 138)),
    ("head", "neck", (122, 138), (110, 104)),
    ("beak", "head", (96, 126), (30, 160)),
    ("jaw", "head", (98, 129), (36, 158)),
    ("lid", "head", (114.5, 97), (114.5, 121)),
    ("crest1", "head", (116, 92), (142, 52)), ("crest2", "crest1", (142, 52), (174, 28)), ("crest3", "crest2", (174, 28), (216, 6)),
    ("tuft1", "head", (96, 78), (97, 47)), ("tuft2", "head", (86, 96), (78, 76)),
    ("lick1", "crest1", (134, 72), (168, 58)), ("lick2", "crest1", (132, 86), (165, 76)),
    ("fan1", "head", (116, 92), (190, 18)), ("fan2", "head", (116, 92), (190, 18)), ("fan3", "head", (116, 92), (190, 18)), ("fan4", "head", (116, 92), (190, 18)),
    ("wing1", "chest", (146, 164), (180, 190)), ("wing2", "wing1", (180, 190), (216, 212)),
    ("wingf", "chest", (138, 164), (206, 208)),
    ("tail1", "body", (188, 216), (228, 226)),
    ("hn1", "body", (160, 204), (166, 222)), ("hn2", "hn1", (166, 222), (156, 239)), ("hn3", "hn2", (156, 239), (124, 249)),
    ("hf1", "body", (130, 200), (136, 214)), ("hf2", "hf1", (136, 214), (126, 228)), ("hf3", "hf2", (126, 228), (94, 236)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("crest2", 0.16, 140.0, 9.0), ("crest3", 0.24, 120.0, 8.0), ("lick1", 0.2, 150.0, 10.0), ("lick2", 0.2, 150.0, 10.0), ("tail1", 0.25, 160.0, 11.0)]

HEAD = [(60, 80), (60, 0), (230, 0), (230, 60), (150, 130), (141, 138), (134, 142.5), (125, 140.5), (116, 141.5), (107, 140.5), (103, 139), (94, 136), (92, 128), (72, 116)]
BEAK = [(20, 166), (20, 150), (56, 126), (78, 118), (88, 116.6), (94, 118), (98, 121), (104, 123), (106, 126), (100, 128.6), (94, 128.2), (84, 129.6), (74, 132.4), (64, 135.8), (56, 140.4), (46, 146.6), (38, 154), (34, 160), (32, 166)]
JAW = [(100, 128.6), (94, 128.2), (84, 129.6), (74, 132.4), (64, 135.8), (56, 140.4), (46, 146.6), (38, 154), (34, 160), (32, 166), (40, 160), (60, 150), (80, 141), (96, 140.4), (99, 137), (97, 134), (95, 131)]
WING = [(131, 176), (134, 169), (138, 164), (140, 157), (147, 153), (151, 147), (158, 147), (172, 155), (190, 169), (206, 190), (218, 206), (218, 214.5), (205, 215.6), (190, 215.6), (172, 215), (160, 212.6), (150, 210.6), (140, 208), (134, 201), (130, 192), (128.5, 184)]
TAIL = [(187, 215.4), (205, 215.6), (218, 214.4), (232, 218), (234, 234), (208, 234), (188, 222)]
THIGH = [(134, 214), (137, 209.4), (146, 209), (160, 212.6), (172, 215), (187, 215.4), (192, 219), (192, 226), (184, 232), (170, 236), (156, 234.6), (146, 231), (137, 226)]
FOOT = [(114, 238), (122, 235), (134, 231), (141, 229), (146, 231), (156, 234.6), (170, 236), (174, 238), (172, 246), (150, 252), (138, 256), (112, 254)]
THIGH_FAR = [(112, 214), (116, 211), (122, 213), (131, 218), (137, 226), (134, 230), (120, 227)]
FOOT_FAR = [(84, 242), (84, 226), (96, 220), (113, 222), (120, 227), (134, 230), (134, 232), (122, 236), (116, 240), (100, 244)]
BLADE = [(100, 92), (104, 66), (98, 56), (104, 46), (124, 28), (142, 14), (156, 4), (172, 4), (172, 14), (198, 0), (222, 0), (220, 14), (190, 34), (180, 48), (162, 52), (152, 60), (134, 72), (122, 84), (118, 96)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.6)
    # I puntini di riga persi nella pelle, che piegandosi il collo si vedrebbero camminare.
    for spot in ([(131, 160), (137, 160), (137, 168), (131, 168)], [(126, 119.6), (132, 119.6), (132, 126), (126, 126)], [(124, 139), (134, 138), (134, 145), (124, 145)]):
        here = (poly_mask(spot) > 0.5) & (src[..., :3].max(-1) < 0.36)
        src[here, :3] = np.array(SKIN_DARK) / 255.0
    beak = new("beak", ["beak"]).reach(keeps=True, grow=0.0).take(src, BEAK)
    # Il becco si apre lungo la sua riga scura: sotto c'e' la gola.
    jaw = new("jaw", ["jaw"]).reach(keeps=True, grow=0.0)
    jaw.fill(smooth_shape([(104, 134), (104, 123), (92, 122), (76, 128), (60, 135), (46, 145), (56, 146), (80, 138)]), (120, 34, 26))
    jaw.fill(smooth_shape([(118, 134), (116, 122), (104, 120), (96, 126), (98, 134), (106, 138)]), SKIN_DARK)
    jaw.take(src, JAW)
    wing = new("wing_near", ["wing1", "wing2"]).reach(keeps=True, grow=0.0)
    wing.take(src, WING).take_mask(src, (src[..., :3].max(-1) < 0.3) & (poly_mask([(134, 207), (190, 212), (188, 219), (170, 218.6), (150, 214), (138, 213)]) > 0.5))
    far_wing = new("show_wing", ["wingf"])
    far_wing.under = cut(src, WING)
    far_wing.under[..., :3] *= 0.72
    fans = []
    for k, tone in enumerate((0.96, 0.92, 0.9, 0.86)):
        fan = new(f"show_fan{k + 1}", [f"fan{k + 1}"])
        fan.under = cut(src, BLADE)
        fan.under[..., :3] *= np.array((1.0, tone, tone))
        fans.append(fan)
    head = new("head", ["head", "crest1", "crest2", "crest3", "tuft1", "tuft2", "lick1", "lick2"]).reach(grow=0.0)
    head.fill(smooth_shape([(80, 116), (84, 112), (100, 116), (108, 124), (106, 134), (98, 138), (92, 128)]), SKIN_DARK)
    head.take(src, HEAD, minus=(BEAK, JAW))
    thigh = new("thigh_near", ["body", "hn1"]).reach(smooth_shape([(136, 214), (142, 200), (160, 196), (180, 202), (188, 216), (170, 224), (148, 222)]), grow=0.0, like=lambda c: c[..., 0] > 0.6)
    # La riga fra coscia e ala e' dell'ala: alla coscia resta solo la pelle.
    dark = src[..., :3].max(-1) < 0.3
    edge = dark & (poly_mask([(130, 205), (192, 205), (192, 219), (170, 218.6), (150, 214), (138, 213), (134, 219), (130, 219)]) > 0.5)
    thigh.take_mask(src, (poly_mask(THIGH) > 0.5) & ~edge)
    foot = new("foot_near", ["hn2", "hn3"]).reach(grow=0.0, keeps=True)
    foot.fill(smooth_shape([(150, 240), (151, 226), (158, 212), (168, 212), (172, 222), (166, 232), (167, 241), (158, 246)]), CLAW, 3.6)
    foot.take(src, FOOT)
    thigh_far = new("thigh_far", ["body", "hf1"]).fill(smooth_shape([(114, 216), (112, 204), (122, 196), (140, 198), (146, 210), (140, 224), (126, 224)]), RUST).take(src, THIGH_FAR)
    foot_far = new("foot_far", ["hf2", "hf3"]).reach(grow=0.0, keeps=True)
    foot_far.fill(smooth_shape([(116, 230), (120, 220), (130, 208), (140, 208), (142, 217), (134, 224), (133, 232), (124, 236)]), CLAW, 3.6)
    foot_far.take(src, FOOT_FAR)
    tail = new("tail", ["tail1"]).reach(keeps=True, grow=0.0).fill(smooth_shape([(192, 222), (172, 212), (170, 200), (186, 200), (206, 210), (214, 220)]), (24, 24, 20), 3.0).take(src, TAIL)
    body = new("body", ["body", "chest", "neck"]).reach(grow=0.0)
    body.fill(smooth_shape([(105, 152), (104, 134), (108, 118), (122, 110), (136, 116), (142, 134), (144, 150), (124, 156)]), SKIN_DARK)
    body.fill(smooth_shape([(128, 160), (136, 146), (150, 150), (166, 160), (182, 178), (192, 200), (192, 218), (178, 228), (156, 230), (138, 224), (126, 204)]), SKIN_DARK)
    body.fill(smooth_shape([(128, 166), (140, 160), (156, 168), (166, 186), (164, 206), (144, 212), (128, 200)]), (206, 98, 40))
    body.take_rest(src, [(60, 130), (256, 130), (256, 256), (60, 256)], [beak, jaw, wing, head, thigh, foot, thigh_far, foot_far, tail])
    lid = new("lid", ["lid"])
    lid.fill(ellipse(114.5, 109.5, 10.2, 12.0), SKIN)
    lid.fill(ellipse(114.5, 113.0, 9.4, 8.0), (222, 104, 36))
    lid.stroke([(105.8, 112.4), (110, 113.2), (114.5, 113.4), (119, 113.0), (123, 112.0)], 3.0)
    parts = fans[::-1] + [far_wing, tail, foot_far, thigh_far, body, foot, thigh, wing, jaw, head, beak, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        # Quanto si e' dentro la fiamma, lungo la sua linea; le lingue di dietro e i ciuffi davanti fanno da se'.
        along = (x - 116) * 0.70 + (92 - y) * 0.71
        flame = step(-4, 26, along)
        l1 = step(136, 152, x) * step(50, 56, y - 0.0 * x) * step(74, 68, y) * step(0, 6, y - (152 - x) * 0.55 - 50)
        l2 = step(134, 152, x) * step(68, 74, y) * step(94, 88, y)
        t1 = step(80, 58, y) * step(108, 98, x)
        t2 = step(98, 84, y) * step(94, 84, x) * (1 - t1)
        rest = np.clip(1 - l1 - l2 - t1 - t2, 0, 1)
        c3, c2 = step(80, 112, along), step(34, 66, along)
        crest = flame * rest
        w.put("lick1", l1).put("lick2", l2).put("tuft1", t1).put("tuft2", t2)
        w.put("crest3", crest * c3).put("crest2", crest * (c2 - c2 * c3)).put("crest1", crest * (1 - c2) * (1 - c3)).put("head", (1 - flame) * rest)
    elif part.name == "body":
        up = step(154, 136, y)
        low = step(172, 208, y + 0.25 * (x - 130))
        w.put("neck", up).put("chest", (1 - up) * (1 - low)).put("body", (1 - up) * low)
    elif part.name.startswith("thigh"):
        w.put(part.bones[1], step(204, 228, y) * 0.55).put("body", 1 - step(204, 228, y) * 0.55)
    elif part.name.startswith("foot"):
        ankle = [b for b in BONES if b[0] == part.bones[1]][0][2][1]
        solid = step(ankle - 9, ankle - 1, y)
        w.put(part.bones[1], solid).put(part.bones[0], 1 - solid)
    elif part.name == "wing_near":
        w.chain(part.bones, 3.0)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return lay_down(rig_hoopoe_chick.clips(Four(BONES, middle=(140, 176), shoulder=(122, 190)), BONES, LEGS, PICTURE), 15.0)
