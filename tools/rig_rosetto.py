"""Ricetta di Rosetto (axolotl, stadio 1): tondo e sorridente, con sei ciuffi di branchie che non stanno mai fermi.
Il disegno guarda a destra (FLIPPED); le misure qui sotto sono quelle del disegno. Si sforna con python3 tools/rig_bake.py rosetto."""

import rig_heavy
import rig_moves
import rig_scorpion
from rig_core import Part, dust, ellipse, smooth_shape
from rig_heavy import heavy_walk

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
PINK, WINE = (255, 124, 158), (92, 12, 34)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (132, 200), (132, 150)),
    ("hips", "body", (120, 192), (90, 184)),
    ("chest", "body", (140, 196), (172, 180)),
    ("head", "chest", (156, 160), (206, 140)),
    ("lid_near", "head", (157, 124), (157, 142)), ("lid_far", "head", (206, 124), (206, 142)),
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

TAIL = [(0, 202), (22, 198), (40, 186), (56, 170), (66, 154), (76, 158), (84, 176), (85, 194), (80, 208), (80, 222), (66, 230), (44, 234), (28, 234), (8, 222)]
HIND = [(60, 242), (62, 231), (74, 227), (79, 220), (77, 208), (82, 195), (92, 191), (102, 196), (110, 206), (106, 214), (97, 225), (99, 239), (88, 245), (74, 247)]
FRONT = [(105, 248), (107, 236), (116, 230), (117, 208), (121, 194), (128, 182), (136, 175), (146, 177), (150, 188), (143, 202), (139, 212), (141, 227), (151, 234), (152, 247), (142, 253), (126, 255), (112, 250)]
HIND_FAR = [(147, 238), (149, 228), (154, 220), (143, 213), (149, 206), (170, 203), (175, 208), (175, 222), (182, 230), (180, 237), (168, 240), (156, 238)]
FRONT_FAR = [(175, 203), (184, 192), (191, 176), (199, 188), (206, 206), (208, 222), (220, 231), (221, 245), (204, 248), (190, 246), (178, 240), (181, 231), (185, 222), (182, 210)]
HEAD = [(127, 112), (134, 106), (146, 99), (160, 96), (190, 96), (204, 101), (214, 114), (219, 130), (222, 148), (216, 160), (206, 167), (186, 171), (160, 171), (146, 170), (134, 166), (127, 156)]
G1 = [(72, 78), (72, 58), (78, 44), (98, 44), (112, 49), (126, 55), (137, 68), (137, 84), (129, 90), (131, 104), (128, 112), (118, 112), (110, 106), (102, 97), (92, 91), (82, 88), (80, 78)]
G2 = [(48, 116), (48, 104), (66, 92), (82, 88), (92, 91), (102, 97), (110, 106), (118, 112), (128, 112), (128, 127), (112, 130), (92, 128), (78, 133), (68, 126), (58, 127)]
G3 = [(66, 150), (68, 138), (78, 133), (92, 128), (112, 130), (128, 127), (128, 160), (122, 172), (112, 177), (92, 175), (84, 167), (70, 172), (66, 160)]
F1 = [(180, 48), (206, 48), (220, 50), (225, 66), (233, 68), (233, 96), (223, 101), (222, 112), (218, 122), (214, 116), (204, 102), (190, 98), (186, 84), (182, 82)]
F2 = [(222, 100), (236, 94), (255, 96), (255, 126), (246, 129), (244, 141), (234, 139), (222, 132), (217, 122), (222, 112)]
F3 = [(219, 133), (234, 139), (243, 150), (245, 166), (232, 169), (226, 179), (212, 177), (204, 171), (216, 160), (222, 146)]


def build_parts(src):
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    pink = lambda c: c[..., 0] > 0.7
    thick = {"line": 5.0, "grow": 6.0}
    leg = lambda name, title, shape, root: new(title, [f"{name}{k}" for k in (1, 2, 3)]).reach(root, like=pink, **thick).take(src, shape)
    gill = lambda name, shape, root: new(name, [name]).reach(root, like=pink, **thick).take(src, shape)
    f1, f2, f3 = gill("f1", F1, ellipse(206, 112, 11, 12)), gill("f2", F2, ellipse(214, 124, 10, 9)), gill("f3", F3, ellipse(212, 150, 11, 11))
    hf = leg("hf", "hind_far", HIND_FAR, ellipse(160, 200, 14, 13))
    ff = leg("ff", "front_far", FRONT_FAR, ellipse(182, 188, 16, 16))
    tail = new("tail", ["tail1", "tail2"]).reach(ellipse(92, 184, 20, 20), like=pink, **thick).take(src, TAIL)
    hn = leg("hn", "hind", HIND, ellipse(96, 192, 19, 17))
    fn = leg("fn", "front", FRONT, ellipse(136, 182, 17, 16))
    # Le branchie vicine sono un colore solo con la testa: sotto di lei continuano senza bordo.
    near = lambda name, shape, root: new(name, [name]).reach(root, like=pink, outlined=False, grow=6.0).take(src, shape)
    g1, g2, g3 = near("g1", G1, smooth_shape([(116, 98), (128, 94), (142, 104), (146, 116), (134, 124), (120, 118)])), near("g2", G2, ellipse(136, 121, 13, 11)), near("g3", G3, ellipse(136, 143, 13, 14))
    head = new("head", ["head"]).take(src, HEAD)
    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(80, 178), (94, 146), (112, 118), (126, 98), (140, 89), (156, 88), (178, 102), (198, 140), (196, 178), (180, 204), (140, 210), (106, 208), (84, 200)]), like=pink, **thick)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [f1, f2, f3, hf, ff, tail, hn, fn, g1, g2, g3, head])
    parts = [f1, f2, f3, hf, ff, tail, body, hn, fn, g2, g1, g3, head]
    for name, (cx, cy, rx, ry), size in (("lid_near", (157, 133.5, 8.4, 8.6), 3.0), ("lid_far", (206.5, 133, 5.4, 7.8), 3.0)):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), PINK)
        lid.stroke(ellipse(cx, cy - 2, rx * 0.9, ry * 0.8, 20, 0.4, 2.74), size, WINE)
        parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (120, 92), (132, 168))
    elif part.name == "tail":
        w.chain(part.bones, 6.0)
    elif len(part.bones) == 3:
        w.leg(part.bones, -4.0, 2.0)


def clips():
    made = rig_heavy.clips(down=22.0, nod=8.0, chin=8.0, rump=0.0, walk=heavy_walk(0.6, 26.0, 11.0, 0.62, 1.8), turn=0.5, out=22.0, gallop=1.0, gains={"head.giro": 0.55, "chest.giro": 0.35, "hips.giro": 0.35, "tail1.giro": 0.7, "tail2.giro": 0.9})
    return rig_scorpion.whip(made, [("g1", 12.0, -16.0, -14.0), ("g2", 12.0, -16.0, 10.0), ("g3", 12.0, -14.0, 14.0), ("f1", -8.0, 12.0, 14.0), ("f2", -10.0, 14.0, 18.0), ("f3", -8.0, 8.0, 6.0)], 1.5, 0.006)
