"""Ricetta di Fornacio (scarabeo, stadio 2): lo scarabeo di ferro col guscio che brucia dentro e le antenne lunghe.
Sei zampe a palo che pianta per terra. Si sforna con python3 tools/rig_bake.py fornacio."""

import rig_bug
import rig_heavy
from rig_core import Part, smooth_shape, step
from rig_heavy import more

NAME = "scarabeo_2"
PICTURE = "scarabeo_2"
BLOCK = 1.0
INK = (8, 0, 2)
INK_MAX = 0.068
SPUR = 7.0
TIDY = True
METAL, METAL_DARK = (58, 56, 66), (32, 28, 30)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (150, 176), (120, 150)),
    ("hips", "body", (176, 176), (208, 170)),
    ("chest", "body", (136, 176), (108, 170)),
    ("head", "chest", (106, 160), (44, 168)),
    ("ear_near", "head", (72, 146), (68, 96)), ("ear_near2", "ear_near", (68, 96), (96, 38)),
    ("ear_far", "head", (56, 142), (16, 92)), ("ear_far2", "ear_far", (16, 92), (32, 32)),
    ("lid_near", "head", (88, 164), (89, 181)),
    ("shell", "body", (120, 164), (206, 120)),
    ("fn1", "chest", (128, 182), (128, 208)), ("fn2", "fn1", (128, 208), (129, 230)), ("fn3", "fn2", (129, 230), (131, 252)),
    ("ff1", "chest", (48, 188), (42, 202)), ("ff2", "ff1", (42, 202), (38, 216)), ("ff3", "ff2", (38, 216), (20, 232)),
    ("mn1", "body", (174, 180), (184, 202)), ("mn2", "mn1", (184, 202), (188, 222)), ("mn3", "mn2", (188, 222), (200, 242)),
    ("mf1", "body", (80, 180), (80, 196)), ("mf2", "mf1", (80, 196), (80, 208)), ("mf3", "mf2", (80, 208), (68, 220)),
    ("hn1", "hips", (208, 178), (220, 198)), ("hn2", "hn1", (220, 198), (228, 216)), ("hn3", "hn2", (228, 216), (246, 230)),
    ("hf1", "hips", (120, 186), (116, 200)), ("hf2", "hf1", (116, 200), (114, 208)), ("hf3", "hf2", (114, 208), (108, 217)),
]
LEGS = [(f"{n}1", f"{n}2", f"{n}3", -1 if n[0] != "h" else 1) for n in ("fn", "ff", "mn", "mf", "hn", "hf")]
LOOSE = [("ear_near", 0.3, 130.0, 9.0), ("ear_near2", 0.5, 100.0, 8.0), ("ear_far", 0.3, 130.0, 9.0), ("ear_far2", 0.5, 100.0, 8.0)]

EAR_FAR = [(0, 62), (16, 30), (30, 25), (40, 29), (41, 54), (28, 80), (31, 96), (42, 114), (44, 121), (58, 131), (65, 136), (60, 143), (50, 147), (36, 139), (20, 126), (5, 100), (1, 80)]
EAR_NEAR = [(53, 66), (66, 58), (74, 42), (84, 32), (102, 32), (108, 38), (106, 56), (96, 72), (81, 86), (77, 100), (79, 127), (85, 134), (86, 141), (77, 146), (76, 153), (68, 153), (66, 140), (61, 132), (57, 112), (52, 106)]
HEAD = [(60, 134), (76, 130), (99, 132), (107, 140), (110, 156), (107, 168), (108, 180), (98, 190), (76, 195.5), (56, 193), (42, 184), (37, 176), (37, 164), (46, 152), (48, 142)]
SHELL = [(80, 128), (96, 112), (106, 105), (126, 105), (140, 97), (156, 98), (162, 105), (170, 102), (190, 117), (206, 132), (213, 146), (219, 160), (222, 178), (206, 174), (190, 172), (172, 173), (160, 178), (146, 168), (134, 161), (112, 161), (108, 138), (98, 132)]
FRONT = [(110, 252), (113, 218), (117, 186), (123, 174), (134, 174), (142, 185), (146, 206), (150, 238), (134, 256), (118, 250)]
MID = [(166, 200), (164, 184), (172, 172), (183, 173), (193, 186), (201, 202), (205, 222), (212, 248), (196, 247), (169, 238), (173, 206)]
HIND = [(186, 192), (188, 182), (198, 172), (213, 169), (227, 182), (237, 196), (245, 220), (256, 232), (250, 237), (224, 236), (209, 226), (211, 204), (206, 196), (198, 200)]
FRONT_FAR = [(12, 238), (14, 228), (26, 216), (31, 188), (44, 178), (56, 188), (62, 196), (55, 210), (55, 226), (44, 236)]
MID_FAR = [(62, 226), (65, 212), (69, 204), (69, 188), (93, 188), (97, 214), (88, 224)]
HIND_FAR = [(103, 219), (105, 206), (110, 196), (122, 200), (120, 220)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    leg = lambda name, shape, root: new(name, [f"{name}{k}" for k in (1, 2, 3)]).reach(smooth_shape(root)).take(src, shape)
    parts = [leg("hf", HIND_FAR, [(110, 204), (112, 180), (124, 176), (132, 190), (124, 206)]), leg("mf", MID_FAR, [(68, 200), (68, 176), (82, 170), (94, 178), (94, 200)]), leg("ff", FRONT_FAR, [(32, 198), (38, 176), (52, 172), (64, 184), (56, 204)])]
    belly = new("belly", ["chest", "body", "hips"])
    belly.reach(smooth_shape([(44, 182), (50, 164), (84, 150), (120, 146), (170, 150), (206, 160), (214, 180), (196, 200), (150, 206), (110, 202)]))
    belly.take_rest(src, [(104, 158), (134, 156), (220, 168), (214, 190), (190, 206), (140, 210), (104, 202)], parts)
    parts.append(belly)
    ear = new("ear_far", ["ear_far", "ear_far2"])
    ear.take(src, EAR_FAR)
    parts.append(ear)
    shell = new("shell", ["shell"]).reach(smooth_shape([(78, 156), (84, 136), (100, 122), (112, 116), (140, 112), (180, 126), (204, 160), (176, 176), (130, 170), (106, 164)]))
    shell.take(src, SHELL)
    parts.append(shell)
    parts += [leg("hn", HIND, [(192, 188), (198, 166), (214, 162), (226, 178), (218, 200)]), leg("mn", MID, [(162, 192), (166, 166), (180, 164), (192, 180), (184, 204)]), leg("fn", FRONT, [(114, 194), (118, 168), (130, 164), (142, 176), (142, 200)])]
    head = new("head", ["head"])
    head.take(src, HEAD)
    parts.append(head)
    near = new("ear_near", ["ear_near", "ear_near2"])
    near.take(src, EAR_NEAR)
    parts.append(near)
    lid = new("lid_near", ["lid_near"])
    lid.fill([(75, 172), (86, 166), (100, 163), (101, 172), (97, 180), (84, 181), (78, 178)], METAL_DARK)
    lid.fill([(75, 172), (86, 166), (100, 163), (100, 170), (94, 176), (80, 177)], METAL)
    lid.stroke([(77, 178), (86, 181), (97, 180), (101, 172)], 2.0)
    parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "belly":
        rig_heavy.trunk(w, (172, 206), (134, 104))
    elif part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_bug.clips(rig_bug.walk(0.6, 30.0, 12.0), rig_bug.walk(0.4, 46.0, 15.0, 0.5, lean=3.0), rig_bug.walk(0.3, 54.0, 20.0, 0.28, 1.2, flight=7.0, lean=4.0), down=30.0, nod=10.0, chin=8.0,
                         gains={"ear_near.giro": 0.9, "chest.giro": 0.25, "hips.giro": 0.25, "chiama:head.giro": 0.62, "galoppa:hn.x": 0.8})
    made["galoppa"]["tracks"]["hn.x"] = made["galoppa"]["tracks"]["hn.x"] + 7.0
    # Attacca con le corna basse, caricando tutto il corpo.
    more(made, "morde", head_giro=[(0, 0), (0.3, -12), (0.45, 16), (0.7, 12), (1.0, 0), (1.15, 0)], body_x=[(0, 0), (0.32, -6), (0.46, 6), (0.7, 5), (1.0, 0), (1.15, 0)])
    # Il guscio si apre un poco quando chiama e quando aiuta.
    more(made, "chiama", shell_giro=[(0, 0), (0.12, 0), (0.28, 9), (0.86, 8), (1.05, 0), (1.3, 0)])
    more(made, "incita", shell_giro=[(0, 0), (0.55, 0), (0.68, 11), (0.84, 4), (0.98, 9), (1.2, 0), (1.5, 0)])
    return made
