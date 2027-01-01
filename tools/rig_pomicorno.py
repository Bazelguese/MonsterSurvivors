"""Ricetta di Pomicorno (montone, stadio 3): la testa dura, con le corna di pietra enormi e il ciuffo che brucia in mezzo.
Tutto il peso e' davanti: la testa si muove poco e si porta dietro il corpo. Si sforna con python3 tools/rig_bake.py pomicorno."""

import numpy as np

import rig_dots
import rig_heavy
import rig_moves
import rig_ram_stone
from rig_core import RES, Part, dust, over, poly_mask, smooth_shape, step, wipe
from rig_ram import Ram

NAME = "agnello_3"
PICTURE = "agnello_3"
BLOCK = 2.0
INK = (4, 4, 4)
INK_MAX = 0.06
SPUR = 6.0
TIDY = True
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (160, 190), (156, 140)),
    ("hips", "body", (192, 184), (212, 140)),
    ("chest", "body", (140, 190), (124, 140)),
    ("head", "chest", (128, 150), (100, 186)),
    ("flame1", "head", (86, 146), (82, 114)), ("flame2", "flame1", (82, 114), (74, 78)),
    ("show_cracks", "head", (128, 150), (100, 186)),      # le crepe delle corna spente
    ("lid_near", "head", (109, 166), (109, 176)), ("lid_far", "head", (79, 176), (79, 183)),
    ("tail1", "hips", (226, 126), (246, 118)),
    ("fn1", "chest", (188, 166), (180, 204)), ("fn2", "fn1", (180, 204), (174, 232)), ("fn3", "fn2", (174, 232), (150, 248)),
    ("ff1", "chest", (92, 178), (64, 210)), ("ff2", "ff1", (64, 210), (54, 226)), ("ff3", "ff2", (54, 226), (34, 238)),
    ("hn1", "hips", (222, 152), (242, 184)), ("hn2", "hn1", (242, 184), (242, 212)), ("hn3", "hn2", (242, 212), (220, 226)),
    ("hf1", "hips", (184, 172), (174, 198)), ("hf2", "hf1", (174, 198), (166, 212)), ("hf3", "hf2", (166, 212), (154, 222)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", 1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("flame1", 0.2, 150.0, 9.0), ("flame2", 0.5, 100.0, 7.0), ("tail1", 0.4, 140.0, 8.0)]

TAIL = [(224, 113), (232, 114), (238, 113), (246, 113), (247, 124), (241, 130), (240, 138), (232, 138), (228, 130)]
HIND_FAR = [(150, 225), (151, 212), (160, 207), (166, 200), (170, 206), (170, 222), (158, 226)]
HIND = [(222, 190), (221.5, 185), (230.5, 184.5), (232, 180.5), (238.5, 176.5), (238.5, 173.5), (236.5, 171.5), (241.5, 169), (252, 170), (254, 182), (249, 192), (251, 204), (256, 208), (251, 226), (244, 234), (228, 235), (213, 232), (213, 218), (223, 211), (230, 208), (229, 194)]
FRONT_FAR = [(27, 241), (27, 228), (36, 221), (46, 216), (56, 208), (58, 192), (65, 190.5), (70, 190.5), (73, 187.5), (77, 187), (79, 190), (80, 195), (88, 196.5), (91, 200), (92, 203.5), (92, 211), (77, 219), (71, 230), (63, 239), (48, 244)]
FRONT = [(142, 255), (142, 242), (152, 232), (160, 228), (159, 212), (164, 208), (164, 197.5), (163.5, 192), (166.5, 190.5), (168, 186.5), (175, 187), (179.5, 182.5), (188, 181.5), (189.5, 173.5), (193.5, 171.5), (192, 163), (192, 157), (195, 158), (196, 168), (201, 178), (202, 183), (205, 190), (201, 206), (190, 217), (190, 232), (185, 243), (182, 255)]
HORN = [(94, 114), (98, 106.5), (103, 100), (111, 97.5), (117, 88), (128, 82), (148, 85), (165, 92), (177, 103), (186, 116), (187, 150), (181, 170), (172, 182), (158, 183), (149, 172), (148, 160), (152, 150), (154, 134), (148, 126), (142, 126), (137, 140), (131, 146), (124, 152), (112, 156), (100, 152), (97, 140), (95, 126)]
# La lana che gira con le corna: quella dentro il ricciolo e la barba.
WOOL = [(122, 163), (116, 176), (111, 184), (110, 197), (103, 201), (92.6, 203), (92, 213), (99, 213), (102, 217), (106, 217), (111, 211), (113, 204), (116.5, 203), (118.5, 196), (123, 189), (128, 186), (140, 187.5), (158, 187.5), (158, 183), (149, 172), (148, 160), (152, 150), (154, 134), (148, 126), (142, 126), (137, 140), (131, 146), (124, 152), (134, 157), (134, 163), (128, 165)]
FLAME = [(66, 75), (76, 75), (84, 83), (84, 65), (92, 64), (92, 76), (89, 86), (94, 92), (98, 99), (96, 108), (88, 112), (86, 118), (94, 124), (96, 138), (99, 146), (92, 152), (85, 153), (78, 144), (66, 142), (60, 132), (55, 120), (61, 115), (66, 124), (72, 122), (72, 110), (78, 104), (76, 92), (72, 84)]
HEAD = [(0, 146), (3, 130), (11, 118), (23, 106), (36, 98), (54, 97), (66, 103), (74, 103), (78, 112), (90, 116), (100, 112), (106, 140), (116, 154), (134, 149), (135, 160), (129, 164), (131, 172), (124, 186), (117, 200), (109, 215), (102, 218), (94.5, 212), (94.5, 203.5), (91, 200), (86, 192), (76, 182), (66, 174), (57, 160), (54, 150), (46, 148), (41, 148), (40, 160), (49, 172), (53, 184), (51, 197), (40, 206), (28, 206), (14, 197), (6, 186), (10, 182), (24, 190), (26, 186), (15, 178), (7, 164), (7, 156)]


def cold(head, horn):
    """Le crepe accese delle corna, gli stessi pixel ma spenti: si vedono solo quando e' a terra."""
    x = (np.arange(head.shape[1]) + 0.5) / RES
    y = ((np.arange(head.shape[0]) + 0.5) / RES)[:, None]
    far = (poly_mask(HEAD) > 0.5) & (x < 84) & ((x < 52) | (y < np.where(x < 62, 152, 136)))
    out = over(head * far[..., None], horn * (poly_mask(HORN) > 0.5)[..., None])
    hot = (out[..., 0] > 0.7) | (out[..., 0] > 0.5) & (out[..., 0] > out[..., 2] * 2.3) | (out[..., 0] > 0.36) & (out[..., 0] > out[..., 1] * 2.1)
    out[..., :3] = out[..., :3].mean(-1, keepdims=True) * np.array([0.5, 0.37, 0.33])
    out[..., 3] *= hot
    return out


def build_parts(src):
    dust(src)
    wipe(src, [(58, 166), (62, 166), (62, 172), (58, 172)], [(91, 202), (95, 202), (95, 209), (91, 209)], [(72, 95), (77, 95), (77, 100), (72, 100)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    coal = lambda c: (c.max(-1) < 0.32) & (c.max(-1) - c.min(-1) < 0.08)
    red = lambda c: (c[..., 0] > c[..., 2] * 1.9) & (c[..., 0] > c[..., 1] * 1.9)
    stone = lambda c: (c[..., 0] < 0.65) & (c[..., 0] > c[..., 2] * 1.15) & (c[..., 0] < c[..., 1] * 1.7)
    tail = new("tail", ["tail1"]).reach(smooth_shape([(212, 134), (216, 116), (228, 112), (236, 126), (228, 140)]))
    tail.take(src, TAIL)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(157, 213), (163, 197), (172, 178), (186, 164), (200, 172), (195, 192), (182, 204), (170, 221)]), (31, 30, 34), 3.4).take(src, HIND_FAR)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(63, 202), (67, 178), (90, 162), (108, 170), (108, 188), (93, 205), (80, 212)]), like=coal).take(src, FRONT_FAR)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(216, 184), (208, 150), (222, 138), (240, 154), (250, 180), (236, 194)]), like=coal).take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(168, 196), (172, 178), (188, 160), (200, 164), (202, 190), (184, 204)]), like=coal).take(src, FRONT)
    # Sotto la fiamma le due corna si toccano: una fronte di pietra, tonda, con la sua riga.
    head = new("head", ["head"]).reach(outlined=False)
    head.fill(smooth_shape([(56, 124), (62, 114), (72, 109), (84, 112), (98, 114), (112, 122), (124, 136), (124, 158), (92, 162), (62, 150)]), (66, 48, 41), 3.0)
    head.fill(smooth_shape([(66, 118), (74, 114), (83, 117), (84, 126), (76, 130), (67, 126)]), (92, 68, 56))
    head.stroke([(84, 113), (86, 122), (80, 131), (84, 142)], 1.6, (34, 24, 22))
    head.take(src, HEAD)
    horn = new("horn", ["head"]).reach(exact=True).take(src, HORN).take(src, WOOL)
    flame = new("flame", ["flame1", "flame2"]).take(src, FLAME)
    cracks = new("show_cracks", ["show_cracks"]).reach(outlined=False, grow=0.0, keeps=True)
    cracks.under = cold(head.real, horn.real)
    parts = [tail, hf, hn, ff]
    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(66, 190), (64, 160), (70, 116), (84, 84), (120, 70), (170, 80), (196, 110), (200, 160), (184, 190), (150, 192), (124, 190), (114, 198), (100, 203), (84, 201), (70, 196)]), like=red)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], parts + [fn, head, horn, flame])
    for leg in (hf, ff, hn, fn):
        leg.keeps = True        # tagliate giuste: il contorno della lana resta alla lana
    rig_dots.sweep(src, [tail, hf, hn, ff, body, fn, head, horn, flame])
    # Gli occhi chiusi: pelle scura come li' attorno e una riga sola, quasi dritta.
    near = Part("lid_near", ["lid_near"], 1.0, INK)
    near.fill([(103.5, 173), (107.5, 169.5), (110.5, 165.5), (114.5, 165.5), (115, 171), (113, 176), (104, 176.5)], (30, 30, 32), 0.0)
    near.stroke([(103.5, 175), (109, 174.8), (115, 173)], 2.0)
    far = Part("lid_far", ["lid_far"], 1.0, INK)
    far.fill([(75, 176), (79, 176), (84, 179.5), (83.5, 182.5), (78, 182), (75, 179.5)], (30, 30, 32), 0.0)
    far.stroke([(75, 179.8), (84, 181.4)], 2.0)
    return parts + [body, fn, head, horn, cracks, flame, near, far]


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (176, 214), (160, 120))
    elif part.name == "flame":
        w.chain(part.bones, 4.0)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    return rig_ram_stone.clips(Ram(BONES, ("flame1", "flame2"), low=0.45, burn=0.42, down=36.0, splay=(42.0, 34.0, -34.0, -20.0)))
