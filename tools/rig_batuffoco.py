"""Ricetta di Batuffoco (montone, stadio 1): il batuffolo di lana rossa col ciuffo di fuoco sulla fronte. La testa e' meta'
di lui: dondola sulle zampette, il fuoco guizza. Si sforna con python3 tools/rig_bake.py batuffoco."""

import numpy as np

import rig_heavy
import rig_moves
import rig_ram
from rig_core import Part, dust, smooth_shape, step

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
FLAME = [(46, 54), (45, 38), (56, 32), (63, 35), (65, 18), (78, 17), (90, 34), (90, 48), (86, 58), (88, 72), (84, 84), (70, 88), (54, 84), (48, 74), (51, 60)]
HEAD = [(90, 34), (100, 38), (106, 50), (112, 66), (120, 84), (126, 104), (126, 122), (132, 136), (149, 144), (149, 158), (142, 167), (124, 167), (115, 178), (106, 188), (92, 195), (60, 195), (44, 188), (30, 172), (25, 163), (12, 163), (0, 154), (0, 144), (9, 138), (6, 118), (9, 112), (6, 92), (18, 78), (22, 66), (34, 60), (46, 52), (46, 34), (66, 16), (80, 16)]
FRONT = [(111, 252), (112, 230), (113, 218), (120, 208), (142, 208), (147, 218), (146, 240), (142, 255), (120, 256)]
FRONT_FAR = [(70, 251), (71, 234), (76, 222), (74, 212), (84, 206), (106, 206), (110, 216), (108, 234), (102, 251)]
HIND = [(190, 252), (190, 236), (198, 228), (198, 214), (212, 202), (233, 202), (233, 240), (225, 253), (196, 254)]
HIND_FAR = [(145, 247), (145, 222), (152, 208), (180, 206), (185, 214), (182, 230), (172, 248), (150, 248)]


def build_parts(src):
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    dark = lambda c: c.max(-1) < 0.3
    leg = lambda name, title, shape, x, y: new(title, [f"{name}{k}" for k in (1, 2, 3)]).reach(smooth_shape([(x - 15, y + 26), (x - 16, y), (x, y - 12), (x + 16, y), (x + 15, y + 26)]), like=dark).take(src, shape)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(204, 118), (208, 100), (222, 96), (232, 112), (224, 128)]))
    tail.take(src, TAIL)
    parts = [tail, leg("hf", "hind_far", HIND_FAR, 166, 196), leg("ff", "front_far", FRONT_FAR, 92, 194), leg("hn", "hind_near", HIND, 214, 192), leg("fn", "front_near", FRONT, 130, 196)]
    head = new("head", ["head", "chest", "ear_near", "ear_far"]).reach(smooth_shape([(46, 84), (48, 58), (58, 46), (78, 42), (94, 48), (96, 84), (72, 94)]))
    head.take(src, HEAD)
    flame = new("flame", ["flame1", "flame2"]).take(src, FLAME)
    body = new("body", ["chest", "body", "hips"])
    wool = lambda c: c[..., 0] > c[..., 2] * 1.8
    body.reach(smooth_shape([(74, 206), (62, 176), (66, 110), (84, 62), (110, 50), (130, 90), (130, 160), (110, 206)]), like=wool)
    body.take_rest(src, [(0, 0), (256, 0), (256, 224), (0, 224)], parts + [head, flame])
    parts += [body, head, flame]
    near = new("lid_near", ["lid_near"])
    near.fill([(73, 165), (84, 162), (102, 156), (103, 172), (97, 181), (82, 182), (75, 174)], FACE)
    near.stroke([(76, 176), (84, 181), (97, 180), (102, 172)], 2.6)
    far = new("lid_far", ["lid_far"])
    far.fill([(31, 160), (38, 164), (46, 168), (46, 181), (39, 180), (32, 170)], FACE_DARK)
    far.stroke([(33, 171), (38, 178), (45, 180)], 2.6)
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
    return rig_ram.clips((0.56, 22.0, 9.0, 0.62, 1.5), down=11.0, gallop=1.0, out=20.0, gains={"head.giro": 0.5, "chest.giro": 0.25, "hips.giro": 0.25, "body.y": 0.45, "body.giro": 0.6}, butt=0.7, low=0.4)
