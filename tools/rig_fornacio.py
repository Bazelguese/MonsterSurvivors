"""Ricetta di Fornacio (scarabeo, stadio 2): lo scarabeo di ferro col guscio che brucia dentro e le antenne lunghe.
Sei zampe a palo che pianta per terra. Si sforna con python3 tools/rig_bake.py fornacio."""

import rig_bug
import rig_heavy
import rig_scarab_runner
from rig_core import Part, smooth_shape
from rig_four import Four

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
    ("lid_near", "head", (88, 160), (89, 184)),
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


# La piastra dietro, sotto la crepa: e' del guscio, non della zampa.
PLATE = [(185.5, 160), (190, 153), (203, 146), (214, 156), (220, 168), (218, 174.5), (204, 171), (192, 168), (185.5, 168)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    dark = lambda c: c.max(-1) < 0.2          # i colori della pancia e delle zampe in ombra: niente grigi chiari ne' brace
    iron = lambda c: (c[..., 0] < c[..., 2] + 0.06) & (c.max(-1) < 0.35)
    leg = lambda name, shape, root, **how: new(name, [f"{name}{k}" for k in (1, 2, 3)]).reach(smooth_shape(root), **how).take(src, shape)
    parts = [leg("hf", HIND_FAR, [(105, 206), (106, 186), (114, 176), (126, 178), (132, 194), (126, 210), (110, 216)], like=dark, grow=0.0), leg("mf", MID_FAR, [(69, 202), (68, 176), (82, 170), (94, 178), (93, 202)], like=dark, grow=0.0), leg("ff", FRONT_FAR, [(33, 198), (38, 176), (52, 172), (62, 184), (57, 202)], like=dark, grow=0.0)]
    belly = new("belly", ["chest", "body", "hips"])
    # Sotto finisce con una linea liscia: quando le zampe si spostano non restano denti.
    belly.reach(smooth_shape([(60, 184), (56, 168), (84, 150), (120, 146), (170, 142), (204, 148), (216, 172), (198, 194), (168, 203), (140, 205), (112, 202), (84, 194)]), like=dark, grow=0.0)
    belly.take_rest(src, [(104, 158), (134, 156), (220, 168), (214, 190), (190, 206), (140, 210), (104, 202)], parts)
    parts.append(belly)
    ear = new("ear_far", ["ear_far", "ear_far2"])
    ear.take(src, EAR_FAR)
    parts.append(ear)
    plate = new("plate", ["shell"]).reach(smooth_shape([(184, 158), (200, 150), (214, 160), (218, 176), (210, 186), (190, 184), (182, 172)]), like=dark, grow=0.0)
    plate.take(src, PLATE)
    parts.append(plate)
    shell = new("shell", ["shell"]).reach(smooth_shape([(80, 154), (84, 136), (100, 122), (112, 116), (140, 112), (170, 126), (180, 150), (170, 172), (130, 168), (106, 162)]), like=iron, grow=0.0)
    shell.take(src, SHELL, [PLATE])
    parts.append(shell)
    parts += [leg("hn", HIND, [(190, 190), (194, 170), (208, 164), (222, 176), (216, 198)], like=dark, grow=0.0), leg("mn", MID, [(164, 192), (167, 170), (180, 168), (190, 182), (184, 202)], grow=0.0), leg("fn", FRONT, [(118, 194), (120, 172), (130, 168), (140, 176), (140, 198)], grow=0.0)]
    head = new("head", ["head"]).reach(smooth_shape([(50, 150), (58, 138), (72, 131), (88, 130), (92, 144), (74, 156), (58, 160)]), grow=0.0)
    head.take(src, HEAD)
    parts.append(head)
    near = new("ear_near", ["ear_near", "ear_near2"])
    near.take(src, EAR_NEAR)
    parts.append(near)
    # La palpebra: copre l'occhio col suo contorno; chiuso e' una riga dritta, storta come il sopracciglio.
    lid = new("lid_near", ["lid_near"])
    shape = [(68.5, 166), (80, 162), (91, 160), (101, 160), (102.5, 170), (101, 179), (96, 184), (84, 184), (76, 181), (69, 177)]
    lid.fill(shape, METAL)
    lid.stroke([(75, 179), (88, 176.5), (100, 172)], 3.2)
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
    return rig_scarab_runner.clips(Four(BONES, down=30.0, splay=(16.0, 14.0, -14.0, -10.0)))
