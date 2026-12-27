"""Ricetta di Gigliofuso (scarabeo, stadio 3): lo scarabeo che vola con le ali di fuoco e il giglio di fiamma sulla
schiena. Sta sospeso come i colibri': le ali di fuoco battono fitte, le elitre appena, le zampe pendono.
Si sforna con python3 tools/rig_bake.py gigliofuso."""

import numpy as np

import rig_bird
import rig_worm
from rig_bird import Bird
from rig_core import Part, ellipse, poly_mask, smooth_shape, step, wipe
from rig_moves import RATE

NAME = "scarabeo_3"
PICTURE = "scarabeo_3"
BLOCK = 1.0
INK = (4, 4, 5)
INK_MAX = 0.075
SPUR = 6.0
TIDY = True
FLOATS = True
STEEL, STEEL_DARK = (62, 76, 100), (34, 38, 48)
ROLES = rig_bird.ROLES
LEGS = []

# Le zampe: coscia, ginocchio, punta, contorno.
KNEES = {
    "l1": ((80, 184), (50, 190), (46, 240), [(38, 226), (37, 210), (40, 196), (44, 180), (50, 184), (56, 186), (66, 180), (76, 176), (86, 182), (80, 192), (66, 197), (58, 199), (57, 210), (50, 218), (48, 230), (54, 242), (42, 242)]),
    "l2": ((70, 192), (68, 202), (70, 236), [(58, 212), (60, 197), (70, 194), (78, 196), (77, 206), (72, 220), (76, 236), (68, 238), (62, 226)]),
    "l3": ((96, 188), (94, 200), (93, 228), [(86, 206), (87, 194), (94, 189), (102, 193), (100, 202), (96, 214), (97, 228), (90, 228)]),
    "l4": ((106, 180), (110, 196), (108, 252), [(94, 186), (96, 176), (108, 173), (118, 182), (122, 196), (123, 204), (116, 212), (112, 226), (117, 240), (110, 256), (104, 254), (107, 242), (103, 236), (106, 218), (100, 200), (99, 194)]),
    "l5": ((122, 184), (138, 198), (150, 248), [(114, 184), (114, 176), (124, 176), (132, 188), (142, 192), (148, 202), (146, 214), (148, 228), (153, 236), (153, 246), (146, 250), (142, 240), (136, 236), (130, 214), (126, 204), (120, 198)]),
    "l6": ((138, 184), (160, 190), (176, 234), [(132, 182), (138, 176), (146, 182), (158, 188), (158, 183), (168, 190), (173, 204), (172, 214), (178, 224), (178, 236), (172, 236), (162, 218), (154, 208), (152, 202), (142, 197), (134, 190)]),
}
BONES = [
    ("body", None, (112, 160), (108, 130)),
    ("head", "body", (92, 152), (54, 166)),
    ("crest", "body", (116, 132), (116, 92)), ("tip", "crest", (118, 92), (122, 60)),
    ("core", "body", (108, 159), (108, 150)),
    ("lid", "head", (72, 154), (72, 165)),
    ("er", "body", (124, 154), (228, 94)), ("el", "body", (62, 138), (12, 72)),
    ("fr1", "body", (150, 148), (252, 112)), ("fr2", "body", (142, 156), (234, 152)),
    ("fl1", "body", (56, 138), (4, 88)), ("fl2", "body", (54, 148), (16, 128)),
]
for _name, (_a, _b, _c, _) in KNEES.items():
    BONES += [(f"{_name}a", "body", _a, _b), (f"{_name}b", f"{_name}a", _b, _c)]
LOOSE = [("crest", 0.25, 120.0, 9.0), ("tip", 0.5, 90.0, 7.0), ("er", 0.1, 170.0, 12.0), ("el", 0.1, 170.0, 12.0)] + [(f"{name}b", 0.4, 110.0, 8.0) for name in KNEES]
BIRD = Bird(wings=[(("fr1",), 1.0, 22.0, 0.7, 0.0), (("fr2",), 1.0, 19.0, 0.6, 0.35), (("fl1",), -1.0, 22.0, 0.7, 0.1), (("fl2",), -1.0, 19.0, 0.6, 0.45), (("er",), 1.0, 4.0, 0.6, 0.2), (("el",), -1.0, 4.0, 0.6, 0.3)],
            beats=11, legs=[f"{name}b" for name in KNEES], hover=10.0, down=10.0, limp=-30.0, dive=28.0, size=1.0)

FIRE = {"fl1": [(0, 82), (8, 85), (26, 98), (42, 112), (60, 136), (56, 144), (44, 134), (22, 112)], "fl2": [(14, 125), (36, 127), (60, 142), (54, 150), (40, 154), (26, 146)],
        "fr1": [(146, 152), (152, 146), (176, 133), (212, 119), (256, 107), (253, 117), (232, 133), (206, 147), (176, 150)], "fr2": [(138, 160), (146, 152), (164, 149), (226, 147), (239, 152), (226, 163), (196, 171), (170, 167), (152, 161)]}
EL_FAR = [(7, 74), (12, 68), (30, 74), (52, 92), (67, 108), (67, 122), (65, 138), (58, 145), (50, 136), (44, 116), (38, 112), (30, 106), (18, 92)]
EL_NEAR = [(116, 151), (123, 132), (142, 111), (170, 98), (204, 89), (230, 89), (236, 96), (226, 107), (196, 127), (176, 141), (150, 155), (138, 161), (124, 161)]
FLOWER = [(62, 86), (84, 92), (79, 68), (90, 70), (108, 80), (120, 57), (127, 62), (142, 40), (154, 42), (155, 56), (146, 66), (158, 64), (153, 74), (162, 71), (160, 86), (152, 92), (180, 86), (174, 100), (150, 114), (140, 124), (127, 136), (120, 146), (112, 140), (104, 130), (92, 118), (80, 114), (72, 104)]
HORN_FAR = [(33, 104), (36, 97), (42, 103), (45, 118), (54, 134), (63, 142), (60, 150), (50, 146), (40, 126)]
HORN_NEAR = [(63, 130), (67, 104), (72, 95), (77, 99), (75, 112), (74, 132), (79, 147), (76, 155), (66, 151)]
HEAD = [(47, 152), (56, 145), (70, 134), (80, 131.5), (90, 134), (97, 142), (97, 154), (90, 166), (76, 172), (62, 179), (56, 182), (52, 172)]
CORE = (108, 159.5, 11.5, 12.5)


def build_parts(src):
    wipe(src, [(60, 178), (70, 178), (70, 183), (60, 183)], [(96, 200), (103, 200), (103, 206), (96, 206)])
    # La scintilla staccata a sinistra se la porta l'ala.
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    warm = lambda c: (c[..., 0] > 0.36) & (c[..., 0] > c[..., 2] + 0.12)
    parts = []
    for name in ("fl2", "fl1"):
        wing = new(name, [name]).reach(outlined=False, grow=9.0)
        wing.take_mask(src, ((poly_mask(FIRE[name]) > 0.5) | (poly_mask([(8, 110), (22, 114), (22, 125), (8, 120)]) > 0.5) * (name == "fl1")) & warm(src[..., :3]))
        parts.append(wing)
    far = new("elytra_far", ["el"]).reach(smooth_shape([(50, 124), (58, 112), (72, 122), (78, 142), (66, 152), (54, 142)]))
    far.take(src, EL_FAR)
    parts.append(far)
    flower = new("flower", ["crest", "tip"]).reach(smooth_shape([(98, 124), (116, 112), (134, 124), (132, 146), (116, 154), (102, 144)]), outlined=False)
    flower.take_mask(src, (poly_mask(FLOWER) > 0.5) & warm(src[..., :3]))
    parts.append(flower)
    for name in ("l2", "l3"):
        parts.append(new(name, [f"{name}a", f"{name}b"]).take(src, KNEES[name][3]))
    for name in ("fr1", "fr2"):
        wing = new(name, [name]).reach(outlined=False, grow=10.0)
        wing.take_mask(src, (poly_mask(FIRE[name]) > 0.5) & warm(src[..., :3]))
        parts.append(wing)
    core = new("core", ["core"]).reach(outlined=False, grow=0.0, keeps=True)
    core.take_mask(src, (poly_mask(ellipse(*CORE)) > 0.5) & (src[..., 0] > 0.5))
    body = new("body", ["body"])
    body.fill(ellipse(CORE[0], CORE[1], CORE[2] + 2, CORE[3] + 2), (96, 34, 10))
    legs = [new(name, [f"{name}a", f"{name}b"]).take(src, KNEES[name][3]) for name in ("l1", "l6", "l5", "l4")]
    body.take_rest(src, [(66, 116), (92, 112), (112, 132), (120, 148), (160, 156), (160, 172), (148, 186), (130, 192), (96, 198), (74, 192), (62, 176), (74, 140)], parts + legs + [core])
    parts.append(body)
    parts += legs
    near = new("elytra_near", ["er"]).reach(smooth_shape([(112, 158), (116, 140), (134, 130), (144, 142), (136, 162), (122, 168)]))
    near.take(src, EL_NEAR)
    parts.append(near)
    parts.append(core)
    head = new("head", ["head"])
    for shape in (HORN_FAR, HEAD, HORN_NEAR):
        head.take(src, shape)
    parts.append(head)
    lid = new("lid", ["lid"])
    lid.fill([(65, 164), (69, 158), (79, 155), (79, 162), (72, 167), (67, 167)], STEEL_DARK)
    lid.fill([(65, 162), (69, 157), (79, 154.5), (78, 160), (70, 164)], STEEL)
    parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "flower":
        w.chain(part.bones, 6.0)
    else:
        w.chain(part.bones, 3.0)


def clips():
    made = rig_worm.flicker(rig_bird.clips(BIRD), ("crest", "tip"), 0.6)
    # Il cuore batte.
    for title, clip in made.items():
        n = int(round(clip["seconds"] * RATE)) + 1
        beat = 0.12 * np.maximum(np.sin(2 * np.pi * max(round(clip["seconds"] * 1.4), 1) * np.linspace(0, 1, n)), 0.0) * (1.0 if title != "cade" else np.clip(1 - np.linspace(0, 1, n) / 0.5, 0, 1))
        clip["tracks"]["core.lungo"] = clip["tracks"]["core.largo"] = beat
    return made
