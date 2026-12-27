"""Ricetta di Falovello (montone, stadio 2): il montone in carica con la criniera di fuoco, che va dalla fronte alla
schiena e ondeggia. Si sforna con python3 tools/rig_bake.py falovello."""

import numpy as np

import rig_heavy
import rig_moves
import rig_ram
from rig_core import Part, dust, smooth_shape, step, wipe
from rig_moves import RATE

NAME = "agnello_2"
PICTURE = "agnello_2"
BLOCK = 2.0
INK = (22, 16, 20)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
FACE = (64, 64, 72)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (164, 196), (158, 150)),
    ("hips", "body", (196, 190), (214, 150)),
    ("chest", "body", (140, 196), (124, 150)),
    ("head", "chest", (118, 158), (78, 190)),
    ("mane1", "head", (80, 168), (74, 116)), ("mane2", "chest", (98, 104), (118, 70)), ("mane3", "mane2", (118, 70), (164, 44)),
    ("lid_near", "head", (103, 176), (104, 189)),
    ("tail1", "hips", (228, 132), (236, 108)),
    ("fn1", "chest", (158, 180), (160, 210)), ("fn2", "fn1", (160, 210), (156, 236)), ("fn3", "fn2", (156, 236), (138, 248)),
    ("ff1", "chest", (106, 190), (88, 214)), ("ff2", "ff1", (88, 214), (82, 232)), ("ff3", "ff2", (82, 232), (62, 243)),
    ("hn1", "hips", (214, 160), (240, 198)), ("hn2", "hn1", (240, 198), (242, 220)), ("hn3", "hn2", (242, 220), (226, 232)),
    ("hf1", "hips", (194, 176), (186, 204)), ("hf2", "hf1", (186, 204), (178, 220)), ("hf3", "hf2", (178, 220), (168, 230)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("mane1", 0.15, 150.0, 9.0), ("mane2", 0.3, 120.0, 8.0), ("mane3", 0.5, 90.0, 7.0), ("tail1", 0.4, 140.0, 8.0)]

TAIL = [(213, 118), (216, 106), (228, 104), (240, 104), (248, 120), (247, 134), (238, 143), (232, 137), (225, 125)]
FLAME = [(46, 104), (60, 97), (61, 84), (67, 80), (71, 66), (84, 60), (84, 78), (91, 66), (99, 60), (107, 50), (118, 46), (129, 47), (126, 53), (132, 57), (144, 54), (148, 43), (166, 40), (163, 56), (173, 55), (173, 68), (164, 77), (166, 82), (158, 80), (150, 83), (141, 80), (132, 87), (124, 88), (112, 91), (109, 99), (102, 108), (106, 116), (98, 121), (92, 126), (92, 140), (88, 150), (92, 158), (84, 166), (70, 172), (60, 160), (58, 142), (60, 130), (56, 118), (46, 112)]
SPARK = [(130, 30), (160, 28), (160, 40), (142, 49), (130, 47)]
HEAD = [(0, 148), (16, 149), (20, 146), (17, 134), (25, 121), (34, 119), (44, 119), (43, 110), (54, 112), (62, 122), (80, 116), (94, 122), (97, 134), (99, 142), (108, 132), (124, 122), (144, 121), (159, 131), (168, 148), (168, 162), (161, 175), (148, 183), (136, 184), (135, 175), (124, 178), (119, 180), (117, 191), (106, 198), (99, 206), (93, 214), (72, 215), (65, 205), (60, 186), (48, 185), (36, 181), (22, 166), (0, 154)]
FRONT = [(131, 256), (131, 244), (139, 235), (142, 220), (143, 198), (150, 199), (158, 204), (166, 202), (174, 196), (177, 206), (173, 220), (168, 230), (168, 242), (160, 254), (146, 256)]
FRONT_FAR = [(56, 250), (56, 240), (63, 233), (62, 226), (72, 214), (74, 208), (92, 206), (100, 206), (103, 213), (95, 222), (93, 236), (86, 248)]
HIND_FAR = [(171, 234), (166, 226), (174, 216), (177, 198), (188, 193), (199, 187), (197, 201), (181, 222), (178, 232)]
HIND = [(206, 188), (203, 168), (210, 156), (213, 140), (210, 124), (206, 114), (218, 116), (226, 126), (237, 140), (240, 160), (238, 176), (253, 190), (253, 218), (256, 230), (249, 239), (222, 238), (222, 228), (230, 216), (229, 203), (216, 197)]


def build_parts(src):
    dust(src, 30)
    wipe(src, [(46, 111), (53, 111), (53, 117), (46, 117)], [(41, 152), (47, 152), (47, 160), (41, 160)], [(123, 50), (128, 50), (128, 55), (123, 55)], [(165, 78), (170, 78), (170, 83), (165, 83)], [(139, 212), (145, 212), (145, 218), (139, 218)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    red = lambda c: (c[..., 0] > c[..., 2] * 1.9) & (c[..., 1] < 0.32)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(208, 136), (212, 120), (226, 114), (236, 128), (228, 146)]))
    tail.take(src, TAIL)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(178, 206), (180, 176), (196, 166), (210, 178), (200, 204)]), like=red).take(src, HIND_FAR)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(78, 218), (84, 194), (104, 178), (120, 190), (108, 212), (94, 222)]), like=red).take(src, FRONT_FAR)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"]).reach(smooth_shape([(192, 180), (190, 146), (204, 128), (216, 150), (218, 188), (206, 196)]), like=red).take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(144, 206), (142, 178), (158, 164), (176, 178), (176, 206)]), like=red).take(src, FRONT)
    head = new("head", ["head"]).reach(smooth_shape([(56, 160), (56, 120), (72, 104), (92, 112), (100, 140), (92, 170)]), like=red, outlined=False)
    head.take(src, HEAD)
    flame = new("mane", ["mane1", "mane2", "mane3"])
    flame.take(src, FLAME).take(src, SPARK)
    parts = [tail, hf, ff, hn, fn]
    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(94, 196), (76, 164), (70, 124), (92, 90), (130, 72), (164, 74), (170, 130), (164, 190), (130, 206)]), like=red)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], parts + [head, flame])
    parts += [body, head, flame]
    lid = new("lid_near", ["lid_near"])
    lid.fill([(95, 184), (100, 177), (112, 175), (113, 183), (106, 189), (96, 189)], FACE)
    lid.stroke([(96, 188), (106, 188), (112, 183)], 2.0)
    return parts + [lid]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (176, 214), (158, 118))
    elif part.name == "mane":
        w.chain(part.bones, 3.0)
    elif part.name == "hind_near":
        # In cima e' il fianco: la coscia comincia a muoversi piu' sotto.
        rump = step(160, 124, y)
        w.leg(part.bones[1:], -6.0, 3.0)
        w.w *= (1 - rump)[:, None]
        w.put("hips", rump)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    made = rig_ram.clips((0.72, 32.0, 12.0, 0.63, 1.2), down=26.0, gains={"head.giro": 0.55}, flame=("mane2", "mane3"), butt=0.9, low=0.2)
    for title, clip in made.items():
        n = int(round(clip["seconds"] * RATE)) + 1
        times = max(int(round(clip["seconds"] * 3)), 1)
        clip["tracks"]["mane1.giro"] = 2.2 * np.sin(2 * np.pi * times * np.linspace(0, 1, n))
    return made
