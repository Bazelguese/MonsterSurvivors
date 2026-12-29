"""Ricetta di Batuffoco (montone, stadio 1): il batuffolo di lana rossa col ciuffo di fuoco sulla fronte. La testa e' meta'
di lui: dondola sulle zampette, il fuoco guizza. Si sforna con python3 tools/rig_bake.py batuffoco."""

import numpy as np

import rig_dots
import rig_heavy
import rig_moves
import rig_ram_lamb
from rig_core import Part, dust, over, smooth_shape, step
from rig_ram import Ram
from rig_ram_roll import limber

NAME = "agnello_1"
PICTURE = "agnello_1"
BLOCK = 3.0
INK = (36, 6, 6)
INK_MAX = 0.155
INK_REACH = 5.5
SPUR = 7.0
TIDY = True
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
FACE, FACE_DARK = (64, 54, 64), (44, 30, 36)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (150, 200), (140, 150)),
    ("hips", "body", (180, 200), (200, 150)),
    ("chest", "body", (124, 200), (104, 150)),
    ("head", "chest", (112, 150), (60, 120)),
    ("flame1", "head", (70, 84), (72, 58)), ("flame2", "flame1", (72, 58), (78, 22)),
    ("ear_near", "head", (118, 152), (146, 150)), ("ear_far", "head", (30, 150), (4, 150)),
    ("lid_far", "head", (37, 161), (39, 180)), ("lid_near", "head", (89, 159), (89, 181)),
    ("tail1", "hips", (222, 116), (246, 106)),
    ("fn1", "chest", (130, 192), (131, 216)), ("fn2", "fn1", (131, 216), (130, 236)), ("fn3", "fn2", (130, 236), (116, 248)),
    ("ff1", "chest", (92, 188), (92, 212)), ("ff2", "ff1", (92, 212), (90, 232)), ("ff3", "ff2", (90, 232), (76, 244)),
    ("hn1", "hips", (214, 188), (216, 214)), ("hn2", "hn1", (216, 214), (214, 234)), ("hn3", "hn2", (214, 234), (196, 246)),
    ("hf1", "hips", (166, 190), (167, 212)), ("hf2", "hf1", (167, 212), (165, 230)), ("hf3", "hf2", (165, 230), (150, 241)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("flame1", 0.2, 150.0, 9.0), ("flame2", 0.5, 100.0, 7.0), ("tail1", 0.4, 140.0, 8.0), ("ear_near", 0.4, 150.0, 9.0), ("ear_far", 0.4, 150.0, 9.0)]

TAIL = [(211, 84), (243, 84), (256, 104), (256, 128), (242, 134), (232, 132), (229, 116), (218, 109), (212, 99)]
FLAME = [(46, 54), (45, 38), (56, 32), (63, 35), (65, 18), (78, 17), (89, 32), (88.5, 44), (87, 50), (85, 58), (88, 72), (84, 84), (70, 88), (54, 84), (48, 74), (51, 60)]
# La testa e' tagliata a filo, riga compresa: dietro c'e' lana, che resta al corpo.
HEAD = [(88.5, 44), (89, 35), (97, 35), (101, 38), (106, 50), (112, 66), (120, 84), (126, 104), (125, 118), (121, 126), (118, 136), (122, 136.5), (125, 139), (130, 141.5), (139, 141.8), (139, 145), (148.2, 145.6), (148.2, 154.6), (144, 157), (141, 161), (139, 164.2), (134.2, 164.2), (134.2, 167), (122, 167), (120, 165), (118, 169), (115, 172), (113, 178), (108, 181.5), (105, 184), (102, 187), (99, 190), (92, 190.5), (89, 194), (70, 194), (60, 197), (44, 188), (30, 172), (25, 163), (12, 163), (0, 154), (0, 144), (9, 138), (6, 118), (9, 112), (6, 92), (18, 78), (22, 66), (34, 60), (46, 52), (46, 34), (66, 16), (80, 16)]
# L'orlo della lana, da davanti a dietro: le zampe escono da sotto.
HEM = [(66, 211), (72, 216), (80, 219), (92, 219), (98, 215), (103, 217), (109, 215), (112, 214), (118, 219), (126, 222), (134, 220), (140, 215), (146, 219), (152, 218), (158, 213), (166, 212), (174, 214), (182, 211), (190, 212), (198, 216), (206, 216), (212, 213), (218, 208), (228, 206), (234, 202)]
TOPS = [(x, y + 1.7) for x, y in HEM]
FRONT = [(111, 256), (115, 220)] + [p for p in TOPS if 116 < p[0] < 147] + [(148, 224), (147, 240), (142, 256)]
FRONT_FAR = [(68, 252), (75, 222)] + [p for p in TOPS if 79 < p[0] < 104] + [(108, 222), (110, 236), (102, 252)]
HIND = [(188, 254), (188, 222)] + [p for p in TOPS if p[0] > 194] + [(234, 240), (228, 254)]
HIND_FAR = [(145, 249), (147, 226), (149, 218)] + [p for p in TOPS if 151 < p[0] < 186] + [(184, 234), (172, 249)]


def build_parts(src):
    dust(src)
    # L'orlo della lana e' suo: una riga scura tutta intera, cosi' quando una zampa si sposta la lana finisce li'.
    src[:] = over(src, Part("hem", (), 0.0, INK).stroke(HEM, 3.4).painted() * (src[..., 3:4] > 0.5))
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    dark = lambda c: c.max(-1) < 0.3
    leg = lambda name, title, shape, x, y: new(title, [f"{name}{k}" for k in (1, 2, 3)]).reach(smooth_shape([(x - 14, y + 30), (x - 15, y + 6), (x, y - 8), (x + 15, y + 6), (x + 14, y + 30)]), like=dark, shade=0.92).take(src, shape)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(204, 118), (208, 100), (222, 96), (232, 112), (224, 128)]))
    tail.take(src, TAIL)
    parts = [tail, leg("hf", "hind_far", HIND_FAR, 166, 196), leg("ff", "front_far", FRONT_FAR, 92, 194), leg("hn", "hind_near", HIND, 214, 192), leg("fn", "front_near", FRONT, 130, 196)]
    for part in parts[1:]:
        part.keeps = True
    head = new("head", ["head", "chest", "ear_near", "ear_far"]).reach(smooth_shape([(46, 84), (40, 66), (47, 54), (55, 47.5), (65, 43), (77, 40), (89, 38.5), (99, 39), (98, 84), (72, 94)]), like=lambda c: (c[..., 0] > 0.62) & (c[..., 0] > c[..., 2] * 1.8))   # sotto la fiamma c'e' lana pulita
    head.fill([(44, 66), (52, 54), (65, 46), (78, 43), (93, 43), (94, 80), (80, 92), (58, 92), (46, 84)], (182, 74, 58))
    head.take(src, HEAD)
    head.keeps = True
    flame = new("flame", ["flame1", "flame2"]).take(src, FLAME)
    body = new("body", ["chest", "body", "hips"])
    wool = lambda c: c[..., 0] > c[..., 2] * 1.8
    body.reach(smooth_shape([(76, 208), (62, 194), (62, 178), (54, 164), (58, 146), (50, 130), (56, 112), (56, 94), (66, 80), (70, 64), (84, 56), (92, 45), (104, 43), (116, 50), (132, 90), (134, 160), (110, 208)]), like=wool)
    body.take_rest(src, [(0, 0), (256, 0), (256, 224), (0, 224)], parts + [head, flame])
    parts += [body, head, flame]
    # Gli occhi chiusi: la palpebra copre l'occhio fino al sopracciglio, che resta l'unica riga, quasi dritta.
    near = Part("lid_near", ["lid_near"], 1.5, INK)
    near.fill([(73, 172), (80, 167), (86, 164), (94, 162), (96.5, 157), (104, 155), (104, 172), (97, 183), (80, 183), (74, 177)], FACE)
    far = Part("lid_far", ["lid_far"], 1.5, INK)
    far.fill([(30.5, 160), (35.5, 160), (36.5, 163.5), (44.5, 165.5), (45.5, 182), (40, 179.5), (32, 169.5)], FACE_DARK)
    # Una scheggia del bordo del muso era rimasta al corpo.
    chip = (slice(172 * 3, 180 * 3), slice(29 * 3, 35 * 3))
    head.real[chip] = over(head.real[chip], body.real[chip])
    body.real[chip] = 0.0
    rig_dots.sweep(src, parts)
    return parts + [far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (166, 206), (142, 104))
    elif part.name == "head":
        near, far = step(116, 134, x) * step(132, 142, y), step(32, 22, x) * step(134, 144, y)
        # La lana della nuca e' una sola con quella del dorso: vicino al taglio segue il petto, cosi' si piega e non si apre.
        nape = step(-34, 0, x - (90 + (y - 34) * 0.41)) * step(140, 116, y)
        # Il corno resta rigido: si inclina tutto della stessa parte.
        horn = step(80, 86, x) * step(120, 113, x) * step(66, 74, y) * step(116, 106, y)
        nape = nape * (1 - horn) + 0.42 * horn
        w.put("ear_near", near).put("ear_far", far).put("chest", nape).put("head", np.clip(1 - near - far - nape, 0, 1))
    elif part.name == "flame":
        w.chain(part.bones, 4.0)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    return rig_ram_lamb.clips(limber(Ram(BONES, ("flame1", "flame2"), low=0.72, down=28.0, splay=(38.0, 30.0, -34.0, -28.0)), BONES))
