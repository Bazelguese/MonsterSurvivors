"""Ricetta di Silurago (barracuda, stadio 2): il barracuda lungo con quattro anelli di corrente infilati sul corpo.
L'onda gli corre dalla testa alla coda e gli anelli le vanno dietro. Si sforna con python3 tools/rig_bake.py silurago."""

import numpy as np

import rig_barracuda_needle
import rig_moves
from rig_core import Part, poly_mask, step, wipe
from rig_float import Float, off_ground

NAME = "barracuda_2"
PICTURE = "barracuda_2"
BLOCK = 1.0
INK = (0, 26, 26)
INK_MAX = 0.115
SPUR = 6.0
TIDY = True
FLOATS = True
STEEL, STEEL_DARK = (108, 120, 160), (72, 84, 120)
THROAT = (0, 14, 8)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (100, 194), (100, 168)),
    ("head", "body", (82, 194), (6, 186)),
    ("jaw", "head", (54, 205), (14, 212)),
    ("lid", "head", (50, 178), (50, 190)),
    ("s1", "body", (112, 194), (144, 194)), ("s2", "s1", (146, 194), (178, 193)), ("s3", "s2", (180, 193), (212, 190)), ("tail", "s3", (214, 189), (248, 188)),
    ("r1", "body", (74, 192), (74, 140)), ("r2", "s1", (120, 193), (120, 158)), ("r3", "s2", (156, 192), (156, 162)), ("r4", "s3", (196, 190), (196, 162)),
]
LOOSE = [("tail", 0.3, 120.0, 9.0)]

TRUNK = [(2, 184), (30, 173), (56, 166), (80, 166), (112, 169), (150, 175), (186, 180), (216, 183), (222, 190), (216, 197), (190, 202), (168, 209), (130, 217), (100, 221), (76, 221), (56, 218), (30, 215), (10, 209), (12, 190)]
RINGS = {
    "r1": [(70, 132), (82, 132), (90, 146), (96, 156), (100, 166), (98, 186), (110, 187), (108, 202), (98, 202), (95, 214), (86, 222), (76, 236), (80, 246), (72, 256), (68, 246), (66, 242), (54, 240), (46, 228), (46, 216), (58, 216), (66, 226), (76, 218), (84, 204), (85, 178), (78, 172), (80, 164), (70, 160), (62, 166), (52, 168), (52, 158), (58, 148), (68, 146)],
    "r2": [(112, 156), (116, 148), (128, 144), (128, 154), (128, 160), (136, 168), (140, 180), (144, 190), (142, 206), (134, 212), (130, 230), (118, 238), (108, 238), (98, 226), (98, 218), (108, 217), (114, 224), (124, 214), (128, 196), (120, 188), (118, 178), (126, 178), (124, 172), (118, 169), (106, 170), (108, 160)],
    "r3": [(136, 164), (142, 156), (152, 154), (156, 160), (166, 158), (176, 156), (176, 166), (176, 178), (184, 188), (178, 196), (174, 216), (172, 232), (160, 228), (150, 236), (140, 236), (134, 226), (144, 224), (144, 212), (158, 212), (164, 204), (167, 184), (160, 174), (146, 176), (136, 172)],
    "r4": [(184, 172), (190, 164), (200, 158), (208, 158), (208, 168), (212, 172), (208, 180), (208, 200), (212, 206), (212, 216), (200, 214), (196, 224), (188, 216), (184, 214), (184, 204), (194, 200), (198, 188), (194, 180), (184, 182)],
}
# La meta' di ogni anello che passa dietro al corpo: nel disegno non si vede, ma quando l'anello si allarga deve esserci.
BEHIND = {
    "r1": [(66, 157), (59, 162), (51, 171), (45, 185), (43, 200), (46, 213), (52, 223), (57, 229)],
    "r2": [(118, 163), (112, 166), (105, 174), (100, 187), (99, 203), (101, 215), (106, 224), (111, 229)],
    "r3": [(150, 168), (144, 171), (139, 180), (137, 192), (140, 205), (146, 213), (152, 218)],
    "r4": [(195, 172), (190, 177), (186, 184), (184, 191), (186, 200), (190, 206), (195, 209)],
}
JAW = [(8, 216), (11, 206), (15, 199), (19, 198), (22, 206), (25, 200), (29, 205), (33, 200), (37, 204.5), (46, 206), (54, 203), (62, 206), (66, 214), (60, 222), (40, 220.5), (20, 218)]
MOUTH = [(12, 184), (20, 185), (38, 191), (52, 200), (55, 205), (46, 208), (14, 208)]


def build_parts(src):
    wipe(src, [(73, 160), (78, 160), (78, 165), (73, 165)], [(112, 152), (116, 152), (116, 158), (112, 158)], [(150, 158), (155, 158), (155, 163), (150, 163)], [(174, 216), (180, 216), (180, 221), (174, 221)])
    warm = src[..., 0] > src[..., 2] + 0.05
    trunk = poly_mask(TRUNK) > 0.5
    fish = lambda c: (c[..., 0] < c[..., 2] + 0.02) & (c.max(-1) > 0.2)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    rings, behind = [], []
    taken = np.zeros(trunk.shape, bool)
    fins = np.zeros(trunk.shape, bool)
    for shape in ([(92, 150), (106, 144), (112, 158), (110, 172), (94, 170)], [(172, 176), (174, 168), (188, 166), (190, 184), (172, 182)], [(172, 206), (190, 202), (190, 218), (174, 214)], [(84, 218), (100, 218), (100, 240), (88, 232), (80, 226)]):
        fins |= poly_mask(shape) > 0.5
    for name, shape in RINGS.items():
        ring = new(name, [name]).reach(outlined=False, grow=0.0, keeps=True)
        inside = poly_mask(shape) > 0.5
        mask = inside & ~taken & (warm | (~trunk & ~fins))
        ring.take_mask(src, mask)
        taken |= mask
        rings.append(ring)
        half = new(f"{name}_behind", [name]).reach(outlined=False, grow=0.0, keeps=True)
        behind.append(half.band(BEHIND[name], (17, (0, 32, 24)), (11, (170, 151, 35)), (8, (250, 223, 50))))
    jaw = new("jaw", ["jaw"]).reach([(44, 209), (56, 206), (66, 208), (66, 218), (50, 217)], like=fish)
    jaw.take(src, JAW)
    mouth = new("mouth", ["head", "jaw"]).reach(keeps=True)
    mouth.fill([(15, 188), (36, 192), (56, 202), (56, 208), (18, 207)], THROAT)
    mouth.take(src, MOUTH, [JAW])
    body = new("body", ["head", "body", "s1", "s2", "s3", "tail"])
    body.reach([(44, 176), (80, 169), (112, 172), (150, 178), (186, 183), (212, 186), (212, 194), (186, 200), (150, 210), (112, 218), (76, 218), (54, 214), (58, 200)], like=fish)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], rings + [jaw, mouth])
    lid = new("lid", ["lid"])
    lid.fill([(40, 183), (48, 180), (60, 178), (59, 186), (50, 191), (44, 189)], STEEL_DARK)
    lid.fill([(40, 182), (48, 179), (60, 177), (58, 184), (46, 187)], STEEL)
    return behind + [mouth, body, jaw, lid] + rings


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        cuts = [(94, 70), (104, 122), (138, 156), (172, 190), (206, 222)]
        head, s1, s2, s3, tail = (step(a, b, x) for a, b in cuts)
        w.put("head", head).put("body", (1 - head) * (1 - s1)).put("s1", s1 * (1 - s2)).put("s2", s2 * (1 - s3)).put("s3", s3 * (1 - tail)).put("tail", tail)
    elif part.name == "mouth":
        low = step(196, 208, y)
        w.put("jaw", low).put("head", 1 - low)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return off_ground(rig_barracuda_needle.clips(Float(BONES, hip=(196, 190), shoulder=(60, 194), middle=(124, 194))), BONES, PICTURE, extra=[((74, 254), "r1"), ((120, 240), "r2"), ((156, 234), "r3"), ((196, 226), "r4")])
