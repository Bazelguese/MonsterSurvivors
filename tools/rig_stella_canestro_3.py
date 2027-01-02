"""Ricetta della stella canestro, stadio 3: il corpo sta quasi fermo e sorride; le tre braccia grosse sono tre serpenti con una bocca in cima, ognuna per
conto suo. Le bocche sono la punta del braccio che si svasa, dipinta in tre aperture. Si sforna con python3 tools/rig_bake.py stella_canestro_3."""

import numpy as np

import rig_basket as bk
import rig_basket_glow as glow
import rig_core
import rig_cut
import rig_moves
from rig_core import Part, aside_bones, ellipse, step
from rig_core import curve as through
from rig_dots import sweep

NAME = "stella_canestro_3"
PICTURE = "stella_canestro_3"
BLOCK = 2.0
INK = (8, 6, 14)
PINK, LIGHT, MAUVE, PLUM = (255, 146, 186), (255, 184, 216), (168, 78, 134), (104, 42, 104)
NAVY, NIGHT, RING, PALE, SHADE = (72, 64, 116), (44, 34, 76), (72, 30, 146), (222, 178, 208), (146, 110, 156)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

MIDDLE = {
    "m": [(112, 178), (118, 156), (125, 134), (127, 116), (114, 99), (97, 84), (83, 66), (82, 46), (96, 32), (116, 28), (133, 36), (138, 50), (130, 60), (116, 58), (100, 57)],
    "l": [(92, 172), (86, 154), (74, 138), (50, 131), (28, 120), (20, 103), (22, 86), (32, 72), (46, 66), (57, 74), (60, 88), (54, 95), (46, 91), (37, 89)],
    "r": [(138, 176), (150, 158), (170, 144), (194, 142), (211, 130), (207, 112), (194, 96), (190, 80), (199, 68), (216, 64), (230, 72), (233, 86), (227, 92), (220, 89), (210, 88)],
    "s": [(86, 178), (68, 170), (54, 164), (47, 155), (38, 155)],
    "t": [(114, 142), (102, 127), (91, 117), (84, 109), (88, 103)],
    "u": [(144, 142), (151, 122), (158, 106), (156, 92), (147, 84)],
    "v": [(160, 180), (182, 174), (202, 187), (221, 189), (232, 176), (231, 158), (239, 145), (248, 149)],
}
MOST = {"m": [(0, 22), (0.2, 18), (0.3, 16), (0.42, 13), (0.55, 11), (0.75, 9), (0.86, 11), (1, 12)], "l": [(0, 16), (0.3, 15), (0.5, 11), (0.75, 8), (0.88, 10), (1, 10)], "r": [(0, 20), (0.25, 13), (0.45, 11), (0.6, 10), (0.8, 8), (0.9, 10), (1, 10)],
        "s": [(0, 10), (0.5, 7), (1, 5)], "t": [(0, 9), (1, 5)], "u": [(0, 9), (0.6, 5), (1, 5)], "v": [(0, 14), (0.3, 12), (0.6, 6), (1, 5)]}
FIXED = {"m": 0.12, "l": 0.12, "r": 0.12, "s": 0.2, "t": 0.2, "u": 0.2, "v": 0.15}
COUNT = {"m": 15, "l": 14, "r": 14, "s": 6, "t": 6, "u": 6, "v": 10}
FIRST = {"m": 6, "l": 5, "r": 6, "s": 3, "t": 3, "u": 3, "v": 6}
SNAKES, SIDES = "mlr", "stuv"
solid = rig_core.load_source(PICTURE)[..., 3] > 0.5
ARMS = {k: bk.Arm(k, MIDDLE[k], solid, MOST[k], COUNT[k], "body", FIXED[k], tight=30.0) for k in MIDDLE}
HEAD = {"m": (118, 57, 18.6, 14.6), "l": (48.4, 90, 11.6, 13.4), "r": (220.6, 88.6, 11.4, 12.4)}
MAW = {"m": (113.4, 56, 9.6, 8.4), "l": (46.2, 89.6, 6.6, 8.8), "r": (220.2, 88, 6.0, 7.4)}
JAWS = {}
for k, first in FIRST.items():
    ARMS[k].first = first
ARMS["v"].hooks = {6: 9, 7: 11, 8: 11, 9: 9}      # la punta ha un ricciolo che pende
for k in SNAKES:        # l'ultimo osso e' la testa: rigida, dal collo al muso
    arm, (cx, cy, rx, _) = ARMS[k], HEAD[k]
    arm.head_room = {"m": 23.0, "l": 22.0, "r": 22.0}[k]
    arm.hooks = {"m": {8: 13, 9: 18, 10: 14, 11: 14}, "l": {5: 20, 6: 19, 7: 26, 8: 19}, "r": {}}[k]
    arm.joints[-2], arm.joints[-1] = (cx + rx * 0.9, cy), (cx - rx, cy)
    near = lambda p: float(arm.s[np.hypot(*(arm.mid - np.array(p)).T)[len(arm.s) // 2:].argmin() + len(arm.s) // 2])
    arm.at[-2] = near((cx + rx * 0.9, cy))
    arm.at[1:-1] = np.minimum(arm.at[1:-1], arm.at[-2] - 3.0 * np.arange(arm.count - 2, -1, -1))
    arm.joints[1:-2] = np.stack([np.interp(arm.at[1:-2], arm.s, arm.mid[:, c]) for c in (0, 1)], 1)
    gap = np.diff(arm.joints, axis=0)
    arm.gap, arm.way = np.hypot(*gap.T), np.degrees(np.unwrap(np.arctan2(-gap[:, 1], gap[:, 0])))
    arm.bend = np.diff(arm.way)
    JAWS[k] = bk.Jaws(arm, MAW[k], (cx + rx * 0.75, cy), {"m": 1.0, "l": 0.94, "r": 0.94}[k])

EYES = {"near": (112.6, 204.4, 6.2, 6.4), "far": (83.6, 203.6, 5.6, 6.0)}
LIDS = {"lid_near": (112.4, 204.0, 7.6, 7.4, 206.0), "lid_far": (83.6, 203.2, 7.0, 7.2, 205.2)}
BONES = [("body", None, (118, 232), (118, 180)), ("top", "body", (118, 196), (118, 160)),
         ("fn3", None, (152, 250), (142, 251)), ("ff3", None, (44, 238), (32, 236)), ("hn3", None, (195, 241), (185, 243)), ("hf3", None, (104, 238), (96, 239)),
         *[row for k in ARMS for row in ARMS[k].rows()], *[row for k in SNAKES for row in JAWS[k].rows()],
         ("lid_near", "body", (112.4, 196.6), (112.4, 211.4)), ("lid_far", "body", (83.6, 196), (83.6, 210.4))]
BONES = [(n, "top" if p == "body" and n in ("m0", "l0", "r0", "t0", "u0") else p, a, b) for n, p, a, b in BONES]
for k in "mlrtu":
    ARMS[k].parent = "top"
PAINTED = {"wave": (214, 128), "egg": (128, 128)}
TEETH = {name: (128, 128) for k in SNAKES for name in JAWS[k].painted}
ASIDE = HIDDEN = (*PAINTED, *TEETH)      # da fermi stanno fuori dal foglio (rig_core)
BONES += aside_bones(PAINTED)
EFFECTS = {b[0]: b[2] for b in BONES[-len(PAINTED):]}
for k in SNAKES:
    BONES += aside_bones({JAWS[k].jaw: (128, 128)})
    BONES += aside_bones({name: TEETH[name] for name in JAWS[k].painted}, JAWS[k].jaw)
LEGS = []
LOOSE = []

BULB = {"m": [(98.8, 45), (106, 40.6), (122, 40.6), (128, 45.4), (132.6, 51), (133.6, 57), (131, 64), (124, 72), (106, 72), (98.8, 64)],
        "l": [(35, 77), (38, 74), (45, 73.4), (50.5, 76), (52.6, 80), (54.6, 84), (56, 90), (55.6, 97), (57, 105), (48, 105), (39, 98), (35, 92)],
        "r": [(208, 78), (212, 74.6), (219, 73.6), (224, 77), (227.2, 83), (229, 89), (228, 96), (231, 103), (216, 103), (209, 96)]}
ARM_M = [(91, 173), (92, 160), (97, 148), (103, 139), (108, 131), (112, 124), (112, 110), (95, 98), (74, 82), (70, 50), (84, 20), (105, 6), (128, 6), (150, 20), (150, 56), (136, 70), (120, 76), (112, 75), (128, 87), (143, 108), (143, 136), (138, 143), (130.6, 151.6), (126.4, 158), (125, 163), (123.6, 172), (110, 172)]
ARM_R = [(124.6, 172), (126, 162.6), (128, 158), (132, 152), (139, 144), (146, 134), (160, 129), (188, 128), (197, 120), (196, 112), (180, 94), (180, 66), (205, 58), (212, 45), (226, 45), (227, 62), (250, 68), (246, 80), (239, 92), (232, 102), (224, 104), (208, 101), (213, 107), (224, 124), (220, 142), (206, 154), (176, 159), (165, 164), (161, 169), (155, 178), (148, 181.6), (143, 178), (141, 172)]
ARM_L = [(104.6, 139), (99, 148), (93, 160), (91.6, 170), (90, 178), (82, 181), (80.4, 170), (78.4, 163), (76, 156), (70, 150), (54, 145), (30, 138), (12, 124), (8, 104), (0, 90), (0, 74), (14, 74), (20, 84), (24, 70), (18, 56), (22, 38), (40, 38), (40, 52), (46, 54), (56, 52), (64, 70), (68, 90), (62, 104), (44, 108), (52, 113), (70, 116), (88, 120), (99, 130)]
SIDE_S = [(28, 146), (56, 146), (72, 157), (78, 160), (80, 166), (81.4, 176), (81.4, 186), (76, 184), (70, 178), (52, 176), (28, 166)]
SIDE_T = [(78, 98), (96, 98), (98, 110), (112, 118), (113, 126), (109, 133), (105, 140), (100, 131), (88, 119), (78, 116)]
SIDE_U = [(143.6, 137), (143.6, 120), (146, 114), (149, 108), (151, 103), (142, 90), (143, 76), (160, 76), (168, 96), (178, 96), (178, 112), (164, 114), (163.4, 131), (152, 133), (148, 137)]
SIDE_V = [(161.4, 167), (170, 162), (186, 160), (206, 176), (222, 178), (224, 150), (238, 134), (256, 134), (256, 162), (242, 162), (242, 186), (222, 200), (206, 200), (190, 186), (182, 184.6), (173, 189), (171, 194), (163, 192), (158.4, 184), (158, 176)]
FOOT_FF = [(20, 216), (38, 216), (42, 204), (64, 193), (73, 194), (76.4, 200), (76.4, 212), (75, 216), (79.6, 223), (82, 229), (70, 229), (56, 246), (24, 246)]
FOOT_FN = [(121, 203), (126, 197), (134, 193), (147, 193), (158, 199), (166, 211), (170, 219), (171, 238), (160, 256), (136, 256), (140, 246), (146, 244), (143, 236), (142, 230), (132, 225), (125, 218), (121, 212)]
FOOT_HN = [(166.6, 212), (168, 204), (170, 192.4), (190, 192), (204, 207), (210, 220), (208, 240), (200, 248), (180, 248), (182, 236), (188, 232), (184, 229), (172, 229), (171, 219)]
FOOT_HF = [(88, 231.6), (94, 230.6), (99, 233), (108, 236), (113, 237), (113, 244), (92, 244)]


def build_parts(src):
    rig_core.CELL = 3
    bk.bare(src, [*EYES.values(), *MAW.values()], 0.08)
    whole = src[..., 3] > 0.5
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = new("skin", ["body", "top"])
    feet = {k: new(k, [f"{k}3", "body"]) for k in ("fn", "ff", "hn", "hf")}
    tube = {k: new(f"arm_{k}", ["body", "top", *(ARMS[k].names if k in SIDES else ARMS[k].names[:-1])]) for k in ARMS}
    bulbs = {k: new(f"{k}bulb", [JAWS[k].bulb]) for k in SNAKES}
    maws = {k: new(f"{k}maw", [JAWS[k].mouth]) for k in SNAKES}
    caps = {k: new(f"{k}cap", [JAWS[k].bulb]) for k in SNAKES}
    cuts = [(bulbs[k], BULB[k]) for k in SNAKES]
    cuts += [(feet["fn"], FOOT_FN), (tube["m"], ARM_M), (tube["r"], ARM_R), (tube["l"], ARM_L), (feet["ff"], FOOT_FF), (feet["hf"], FOOT_HF), (tube["v"], SIDE_V), (tube["s"], SIDE_S), (tube["t"], SIDE_T), (tube["u"], SIDE_U), (feet["hn"], FOOT_HN), (skin, None)]
    drawing = src.copy()
    rig_cut.share(src, cuts, ink_max=0.16, wide=2.8, even=0.5)
    for k in SNAKES:
        # La bocca del bulbo e' un pezzo a se': si stringe e si allarga; sotto c'e' la pelle.
        cx, cy, rx, ry = MAW[k]
        zone, inside = rig_cut.area_of(BULB[k]) & whole, rig_cut.area_of(ellipse(cx, cy, rx + 1.2, ry + 1.2))
        for part in (bulbs[k], maws[k]):
            part.real, part.keeps, part.grow, part.outlined, part.exact = None, True, 0.0, False, True
        bulbs[k].take_mask(drawing, zone & ~inside)
        maws[k].take_mask(drawing, zone & inside)
        bulbs[k].fill(ellipse(cx, cy, rx + 3, ry + 3), NIGHT)
        caps[k].fill(ellipse(*HEAD[k], 40), NAVY, line=2.6)
        a = ARMS[k]
        tube[k].under = a.skin(a.at[a.first + 2], a.at[-2] + 3, [(-1, NAVY), (0.45, NIGHT)], INK, 2.4, BLOCK)       # dove la spirale e' stretta il collo e' rifatto intero
        tip = a.joints[-2]        # il collo finisce tondo sotto la testa
        tube[k].fill(ellipse(tip[0], tip[1] - 1, 7.0, 8.0), NAVY)
    # Il corpo continua sotto le braccia e le zampe.
    skin.fill(through([(80, 196), (84, 180), (94, 168), (112, 160), (134, 162), (150, 172), (160, 186), (168, 200), (170, 216), (166, 226), (140, 232), (100, 220), (80, 206)], 8), MAUVE, line=2.6)
    skin.fill([(86, 184), (100, 170), (136, 170), (146, 190), (150, 222), (122, 220), (90, 200)], PINK)
    skin.fill([(122, 200), (150, 200), (166, 214), (164, 224), (142, 231), (126, 222)], MAUVE)
    skin.fill([(116, 176), (123, 160), (132, 149), (140, 140), (150, 143), (152, 176)], MAUVE)      # la pelle fra il braccio di mezzo e quello di destra
    skin.stroke(through([(120, 206), (122, 216), (131, 225), (142, 232)], 6), 2.4)
    skin.stroke([(168, 208), (170, 218), (166, 226), (150, 233), (140, 234)], 2.6)
    tube["l"].fill([(84, 178), (94, 156), (112, 160), (108, 184)], MAUVE)
    for k in "tu":
        tube[k].under = ARMS[k].skin(0, 16, [(-1, PLUM), (-0.2, MAUVE)], INK)
    tube["s"].fill(through([(76, 164), (92, 160), (106, 168), (106, 182), (92, 190), (76, 184)], 6), PLUM)
    tube["v"].fill([(142, 164), (166, 166), (166, 192), (142, 190)], PLUM)
    feet["ff"].fill([(72, 196), (90, 198), (92, 224), (76, 227)], MAUVE)
    feet["hn"].fill([(150, 192), (172, 192), (174, 228), (150, 226)], MAUVE)
    feet["hf"].fill(through([(98, 238), (90, 226), (92, 208), (106, 200), (118, 208), (116, 226), (110, 238)], 6), PLUM)
    feet["fn"].fill([(122, 200), (140, 192), (152, 196), (140, 214)], PINK)
    skin_low = (196, 104, 156)
    lids = [bk.eyelid("lid_near", *LIDS["lid_near"], skin_low, (214, 124, 172), skin_low, INK, tilt=0.3), bk.eyelid("lid_far", *LIDS["lid_far"], skin_low, (214, 124, 172), skin_low, INK, tilt=-0.3)]
    snake = lambda k: [caps[k], tube[k], bulbs[k], maws[k], *(glow.maw(new(f"show_{n}", [n]), TEETH[n], q) for n, q in zip(JAWS[k].painted, JAWS[k].STEPS))]
    parts = [feet["hf"], tube["t"], tube["u"], tube["s"], tube["v"], feet["hn"], *snake("l"), feet["ff"], skin, *lids, *snake("r"), *snake("m"), feet["fn"],
             glow.breath(new("show_wave", ["wave"]), PAINTED["wave"]), glow.egg(new("show_egg", ["egg"]), PAINTED["egg"])]
    for part in parts:
        if not part.name.startswith(("lid", "show")):
            bk.crisp(part)
    sweep(src, parts)
    return parts


ROOT = {"m": lambda x, y: step(168, 138, y), "l": lambda x, y: np.where(y < 112, 1.0, step(100, 82, x + 0.25 * (170 - y))), "r": lambda x, y: step(0, 34, 0.75 * (x - 140) - 0.66 * (y - 168)),
        "s": lambda x, y: step(82, 66, x), "t": lambda x, y: step(0, 14, -(x - 108) * 0.7 - (y - 134) * 0.7), "u": lambda x, y: step(138, 120, y), "v": lambda x, y: step(160, 182, x)}


NECK = {"m": (114, 140, 52, 73.5), "l": (48, 70, 76, 109), "r": (214, 238, 74, 106)}


def weigh(part, w):
    x, y = w.x, w.y
    high = step(196, 170, y)
    if part.name.startswith("arm_"):
        k = part.name[4]
        arm, share = ARMS[k], ROOT[k](x, y)
        if k in SNAKES:     # il collo si ferma all'attacco della testa
            far = np.minimum(arm.along(x, y, 0.0, arm.at[-2] + 2), arm.at[-2] - 1.5)
            x0, x1, y0, y1 = NECK[k]        # la punta del collo sfiora la base della spirale: resta del collo
            pull = arm.shares(np.where((x > x0) & (x < x1) & (y > y0) & (y < y1), np.maximum(far, arm.at[-2] - 2 - 0.55 * np.maximum(y1 - 4 - y, 0)), far))
            pull[:, -2] += pull[:, -1]
            for name, value in zip(arm.names[:-1], pull.T):
                w.add(name, value * share)
        elif k == "v":      # la punta del ricciolo sfiora il braccio: resta della punta
            far = arm.along(x, y, 0.0, arm.at[-1])
            for name, value in zip(arm.names, arm.shares(np.where((x > 240) & (y > 149), arm.at[-1] - 1, far)).T):
                w.add(name, value * share)
        else:
            arm.weigh(w, share)
        base = high if arm.parent == "top" else 0 * y
        w.add("top", base * (1 - share))
        w.add("body", (1 - base) * (1 - share))
        return
    if part.name in ("fn", "ff", "hn", "hf"):
        down = {"fn": lambda: step(206, 242, y), "ff": lambda: step(204, 234, y) * step(80, 66, x), "hn": lambda: step(200, 236, y) * step(162, 176, x), "hf": lambda: step(228, 237, y)}[part.name]()
        w.add(part.name + "3", down)
        w.add("body", 1 - down)
        return
    w.add("top", high)
    w.add("body", 1 - high)


def clips():
    rig_core.CELL = 5
    import rig_basket_hunt
    return rig_basket_hunt.clips(BONES, ARMS, EFFECTS, LIDS, JAWS)
