"""Ricetta di Gigliofuso (scarabeo, stadio 3): lo scarabeo che vola con le ali di fuoco e il giglio di fiamma sulla
schiena. Sta sospeso come i colibri': le ali di fuoco battono fitte, le elitre appena, le zampe pendono.
Si sforna con python3 tools/rig_bake.py gigliofuso."""

import numpy as np

import rig_moves
import rig_scarab_lily
from rig_core import Part, ellipse, poly_mask, smooth_shape, step, wipe
from rig_float import Float, off_ground

NAME = "scarabeo_3"
PICTURE = "scarabeo_3"
BLOCK = 1.0
INK = (4, 4, 5)
INK_MAX = 0.075
SPUR = 6.0
TIDY = True
FLOATS = True
STEEL, STEEL_DARK = (62, 76, 100), (34, 38, 48)
# Da elite: il passo pesante (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}
LEGS = []

# Le zampe: coscia, ginocchio, punta, contorno.
KNEES = {
    "l1": ((80, 184), (50, 190), (46, 240), [(38, 226), (37, 210), (40, 196), (44, 180), (50, 184), (56, 186), (66, 180), (76, 176), (81, 180), (79, 188), (74, 191), (66, 197), (58, 199), (57, 210), (50, 218), (48, 230), (54, 242), (42, 242)]),
    "l2": ((84, 187), (71, 198), (70, 236), [(58, 212), (60, 197), (68, 193), (74, 189), (80, 184), (88, 184), (88, 192), (84, 196), (79, 199), (77, 206), (75, 218), (74, 226), (77, 238), (68, 239), (61, 226)]),
    "l3": ((96, 188), (94, 200), (93, 228), [(85, 212), (85, 200), (90, 189), (100, 189), (102, 198), (99.5, 203), (97, 214), (99, 230), (91, 231), (86, 218)]),
    "l4": ((106, 180), (110, 196), (108, 252), [(94, 186), (96, 176), (108, 173), (118, 182), (122, 196), (123, 204), (116, 212), (112, 226), (117, 240), (110, 256), (104, 254), (107, 242), (103, 236), (106, 218), (100, 200), (99, 194)]),
    "l5": ((122, 184), (138, 198), (150, 248), [(114, 184), (114, 176), (124, 176), (132, 188), (142, 192), (148, 202), (146, 214), (148, 228), (153, 236), (153, 246), (146, 250), (142, 240), (136, 236), (130, 214), (126, 204), (120, 198)]),
    "l6": ((138, 184), (160, 190), (176, 234), [(132, 182), (138, 176), (146, 182), (158, 188), (158, 183), (168, 190), (173, 204), (172, 214), (178, 224), (178, 236), (172, 236), (162, 218), (154, 208), (152, 202), (142, 197), (134, 190)]),
}
BONES = [
    ("body", None, (112, 160), (108, 130)),
    ("head", "body", (92, 152), (54, 166)),
    ("crest", "body", (116, 132), (116, 92)), ("tip", "crest", (118, 92), (122, 60)), ("petal_l", "crest", (112, 120), (78, 92)), ("petal_m", "crest", (114, 118), (88, 72)), ("petal_n", "crest", (122, 118), (152, 78)), ("petal_r", "crest", (124, 120), (166, 90)),
    ("core", "body", (108, 159), (108, 150)),
    ("lid", "head", (73, 152), (73, 171)),
    ("er", "body", (124, 154), (228, 94)), ("el", "body", (62, 138), (12, 72)),
    ("fr1", "body", (150, 148), (252, 112)), ("fr2", "body", (142, 156), (234, 152)),
    ("fl1", "body", (56, 138), (4, 88)), ("fl2", "body", (54, 148), (16, 128)),
]
for _name, (_a, _b, _c, _) in KNEES.items():
    BONES += [(f"{_name}a", "body", _a, _b), (f"{_name}b", f"{_name}a", _b, _c)]
LOOSE = [("crest", 0.25, 120.0, 9.0), ("tip", 0.5, 90.0, 7.0), ("er", 0.1, 170.0, 12.0), ("el", 0.1, 170.0, 12.0)] + [(f"{name}b", 0.4, 110.0, 8.0) for name in KNEES]

FIRE = {"fl1": [(0, 82), (8, 85), (26, 98), (42, 112), (60, 136), (56, 144), (44, 134), (22, 112)], "fl2": [(14, 125), (36, 127), (60, 142), (54, 150), (40, 154), (26, 146)],
        "fr1": [(146, 152), (152, 146), (176, 133), (212, 119), (256, 107), (253, 117), (232, 133), (206, 147), (176, 150)], "fr2": [(138, 160), (146, 152), (164, 149), (226, 147), (239, 152), (226, 163), (196, 171), (170, 167), (152, 161)]}
EL_FAR = [(7, 74), (12, 68), (30, 74), (52, 92), (67, 108), (67, 122), (65, 138), (58, 145), (50, 136), (44, 116), (38, 112), (30, 106), (18, 92)]
EL_NEAR = [(116, 151), (123, 132), (142, 111), (170, 98), (204, 89), (230, 89), (236, 96), (229, 105), (217, 114), (207, 121), (194, 127.5), (180, 133), (166, 141), (152, 153), (140, 161), (124, 161)]
FLOWER = [(62, 86), (84, 92), (79, 68), (90, 70), (108, 80), (120, 57), (127, 62), (142, 40), (154, 42), (155, 56), (146, 66), (158, 64), (153, 74), (162, 71), (160, 86), (152, 92), (180, 86), (174, 100), (150, 114), (140, 124), (127, 136), (120, 146), (112, 140), (104, 130), (92, 118), (80, 114), (72, 104)]
FLAME = [(124, 60), (134, 46), (146, 38), (158, 40), (156, 60), (160, 71), (150, 74), (138, 82), (131, 88), (127, 76)]
PISTIL = [(119, 57), (112, 66), (108.5, 78), (109, 88), (113, 98), (108, 97), (98, 94), (93.5, 98), (94, 108), (98, 117), (104, 122), (118, 126), (132, 124), (138, 118), (142, 108), (142, 99), (132, 101), (121, 109), (125, 98), (129, 86), (129.5, 76), (126, 66), (123, 58)]
# Ogni petalo di lato: la sua forma, e dove continua sotto quelli davanti.
PETALS = {
    "petal_l": ([(60, 84), (72, 85), (86, 92), (97, 100), (97, 112), (104, 124), (90, 120), (76, 114), (66, 100)], [(64, 88), (74, 90), (88, 97), (104, 102), (118, 116), (116, 126), (104, 124), (90, 118), (78, 112), (69, 102)]),
    "petal_r": ([(180, 84), (166, 85), (152, 92), (141, 100), (140, 110), (132, 124), (140, 126), (152, 116), (168, 106), (178, 96)], [(144, 100), (134, 104), (122, 116), (124, 126), (134, 124), (144, 114)]),
    "petal_m": ([(78, 65), (90, 69), (102, 78), (109, 86), (114, 102), (117, 111), (106, 101), (97, 97), (93, 99), (86, 92), (82, 82)], [(98, 94), (108, 88), (117, 104), (118, 122), (108, 116), (98, 104)]),
    "petal_n": ([(162, 70), (148, 74), (136, 82), (128, 90), (123, 102), (121, 111), (131, 102), (142, 99), (152, 93), (158, 84)], [(140, 98), (130, 88), (121, 104), (118, 122), (128, 118), (140, 106)]),
}
HORN_FAR = [(33, 104), (36, 97), (42, 103), (45, 118), (54, 134), (63, 142), (60, 150), (50, 146), (40, 126)]
HORN_NEAR = [(63, 130), (67, 104), (72, 95), (77, 99), (75, 112), (74, 132), (79, 147), (76, 155), (66, 151)]
HEAD = [(47, 152), (56, 145), (70, 134), (80, 131.5), (90, 134), (97, 142), (97, 154), (90, 166), (76, 172), (62, 179), (56, 182), (52, 172)]
JAW = [(58, 182), (60, 173), (78, 166), (89, 164), (88, 169), (78, 176), (66, 180)]
CORE = (108, 159.5, 11.5, 12.5)


# Dove le ali di fuoco continuano sotto le elitre, la testa e il corpo.
ROOTS = {"fl1": [(24, 100), (38, 108), (50, 120), (64, 140), (56, 148), (42, 134), (30, 116)], "fl2": [(40, 132), (54, 138), (64, 148), (56, 156), (42, 152)],
         "fr1": [(142, 158), (146, 146), (164, 134), (186, 126), (200, 126), (190, 142), (164, 152)], "fr2": [(134, 160), (142, 151), (160, 149), (172, 156), (160, 164), (142, 166)]}


def build_parts(src):
    wipe(src, [(60, 178), (70, 178), (70, 183), (60, 183)], [(96, 200), (103, 200), (103, 206), (96, 206)])
    # La scintilla staccata a sinistra se la porta l'ala.
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    warm = lambda c: (c[..., 0] > 0.36) & (c[..., 0] > c[..., 2] + 0.12)
    cold = lambda c: ~((c[..., 0] > 0.3) & (c[..., 0] > c[..., 2] + 0.1))      # ferro e pancia: mai fuoco nelle parti nascoste
    inside = lambda *shapes: np.max([poly_mask(shape) for shape in shapes], 0) > 0.5
    parts = []
    for name in ("fl2", "fl1"):
        wing = new(name, [name]).reach(smooth_shape(ROOTS[name]), outlined=False, grow=0.0, like=warm)
        wing.take_mask(src, ((poly_mask(FIRE[name]) > 0.5) | (poly_mask([(8, 110), (22, 114), (22, 125), (8, 120)]) > 0.5) * (name == "fl1")) & warm(src[..., :3]))
        parts.append(wing)
    far = new("elytra_far", ["el"]).reach([(18, 84), (32, 78), (52, 94), (66, 108), (72, 122), (76, 142), (66, 152), (55, 145), (42, 126), (28, 105)], grow=0.0, like=cold, keeps=True)
    far.take_mask(src, inside(EL_FAR) & cold(src[..., :3]))
    parts.append(far)
    # Il giglio a petali: la fiamma dietro, i quattro di lato ognuno col suo osso, davanti quello in mezzo coi due piccoli e il gambo.
    fire = inside(FLOWER) & (warm(src[..., :3]) | (src[..., 0] > 0.55) & (src[..., 0] > src[..., 2] - 0.03))
    flame = new("flame", ["crest", "tip"]).reach(smooth_shape([(128, 84), (138, 82), (138, 100), (128, 112), (122, 104)]), outlined=False, grow=0.0, like=lambda c: warm(c) & (c[..., 0] > 0.8), shade=1.0)
    parts.append(flame.take_mask(src, fire & inside(FLAME)))
    for name, (shape, under) in PETALS.items():
        petal = new(name, [name, "crest"]).reach(smooth_shape(under), outlined=False, grow=0.0, like=warm, shade=0.92)
        parts.append(petal.take_mask(src, fire & inside(shape)))
    flower = new("flower", ["crest", "tip"]).reach(smooth_shape([(98, 124), (116, 112), (134, 124), (132, 146), (116, 154), (102, 144)]), outlined=False, grow=3.0, like=warm, shade=0.92)
    parts.append(flower.take_mask(src, fire & ~inside(FLAME, *[shape for shape, _ in PETALS.values()]) | fire & inside(PISTIL)))
    # Le due zampe in ombra: strette in mezzo, tengono il loro contorno, se no la punta se la prende la vicina.
    for name, root in (("l2", [(76, 196), (76, 188), (82, 182), (90, 182), (92, 189), (84, 196)]), ("l3", [(88, 200), (88, 186), (96, 182), (104, 188), (100, 202)])):
        parts.append(new(name, [f"{name}a", f"{name}b"]).reach(smooth_shape(root), grow=0.0, keeps=True).take(src, KNEES[name][3]))
    for name in ("fr1", "fr2"):
        wing = new(name, [name]).reach(smooth_shape(ROOTS[name]), outlined=False, grow=0.0, like=warm)
        wing.take_mask(src, (poly_mask(FIRE[name]) > 0.5) & warm(src[..., :3]))
        parts.append(wing)
    core = new("core", ["core"]).reach(outlined=False, grow=0.0, keeps=True, exact=True)
    core.take_mask(src, (poly_mask(ellipse(*CORE)) > 0.5) & (src[..., 0] > 0.5))
    body = new("body", ["body"]).reach(smooth_shape([(76, 146), (76, 128), (92, 116), (106, 126), (114, 146), (110, 168), (84, 170)]), smooth_shape([(74, 180), (82, 164), (112, 150), (146, 150), (160, 160), (157, 176), (140, 188), (110, 194), (86, 190)]), grow=0.0, like=cold)
    body.fill(ellipse(CORE[0], CORE[1], CORE[2] + 2, CORE[3] + 2), (96, 34, 10))
    legs = [new(name, [f"{name}a", f"{name}b"]).reach(ellipse(*KNEES[name][0], 7, 7), grow=0.0).take(src, KNEES[name][3]) for name in ("l1", "l6", "l5", "l4")]
    body.take_rest(src, [(66, 116), (92, 112), (112, 132), (120, 148), (160, 156), (160, 172), (148, 186), (130, 192), (96, 198), (74, 192), (62, 176), (74, 140)], parts + legs + [core])
    parts.append(body)
    parts += legs
    near = new("elytra_near", ["er"]).reach(smooth_shape([(112, 158), (116, 140), (134, 130), (144, 142), (136, 162), (122, 168)]), grow=0.0, like=cold, keeps=True)      # la fodera scura e' sua, non dell'ala di fuoco
    petal = inside(FLOWER) & (src[..., 0] > 0.55) & (src[..., 0] > src[..., 2] - 0.03)      # il bianco dei petali resta al giglio
    near.take_mask(src, inside(EL_NEAR) & cold(src[..., :3]) & ~petal)
    parts.append(near)
    parts.append(core)
    head = new("head", ["head"]).reach(grow=0.0)
    for shape in (HORN_FAR, JAW, HEAD, HORN_NEAR):
        head.take(src, shape)
    parts.append(head)
    lid = new("lid", ["lid"])
    lid.fill([(63, 168), (65.5, 158), (72, 153), (81, 151.5), (82, 160), (77, 168), (67, 171)], STEEL)
    lid.stroke([(67, 166), (79, 161)], 2.0)
    parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "flower":
        w.chain(part.bones, 6.0)
    elif part.name == "flame":
        base = step(96, 72, w.y)
        w.add("tip", 0.35 + 0.65 * base).add("crest", 0.65 * (1 - base))
    elif part.name in PETALS:
        w.add(part.name, 1.0)
    else:
        w.chain(part.bones, 3.0)


def clips():
    made = rig_scarab_lily.clips(Float(BONES, hip=(136, 172), shoulder=(84, 172), middle=(112, 164)))
    return off_ground(made, BONES, PICTURE)
