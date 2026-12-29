"""Ricetta della stella canestro, stadio 1: una stellina cicciotta che sorride. Il corpo e' un cuscino tondo; le braccia di sopra e quelle ai lati sono
tubi col ricciolo in punta, le tre di sotto fanno da piedi. Il musetto (occhi e bocca) sta su un osso suo: resta dritto anche quando lei gira
come una trottola. Si sforna con python3 tools/rig_bake.py stella_canestro_1."""

import numpy as np

import rig_basket as bk
import rig_basket_glow as glow
import rig_core
import rig_cut
import rig_moves
from rig_core import Part, aside_bones, ellipse, step
from rig_core import curve as through
from rig_dots import sweep

NAME = "stella_canestro_1"
PICTURE = "stella_canestro_1"
BLOCK = 2.9
INK = (18, 14, 20)
PINK, LIGHT, MAUVE, DUSK = (244, 170, 212), (250, 186, 222), (212, 126, 174), (160, 72, 134)
ROLES = rig_moves.ROLES
HEART = (112, 165)      # il mezzo della stella: ci gira attorno, e il musetto pure

MIDDLE = {
    "p": [(86, 134), (70, 114), (64, 94), (67, 76), (62, 62), (50, 57), (39, 60), (37, 68)],
    "q": [(126, 134), (140, 106), (157, 86), (174, 68), (180, 50), (173, 36), (161, 38), (158, 48)],
    "r": [(156, 134), (182, 133), (210, 131), (231, 122), (241, 106), (238, 92), (227, 86), (217, 92), (219, 100)],
    "t": [(72, 168), (44, 171), (24, 179), (12, 174), (11, 164), (18, 157)],
    "w": [(186, 196), (212, 209), (232, 207), (243, 196), (241, 183), (232, 179)],
}
MOST = {"p": [(0, 22), (0.45, 18), (0.65, 12), (1, 10)], "q": [(0, 30), (0.3, 27), (0.5, 17), (0.7, 12), (1, 10)], "r": [(0, 25), (0.35, 22), (0.55, 14), (0.7, 12), (1, 10)], "t": [(0, 17), (0.4, 13), (1, 8)], "w": [(0, 20), (0.3, 16), (0.6, 9), (1, 7)]}
FIXED = {"p": 0.2, "q": 0.25, "r": 0.2, "t": 0.2, "w": 0.2}
COUNT = {"p": 11, "q": 12, "r": 12, "t": 9, "w": 9}
FIRST = {"p": 5, "q": 6, "r": 6, "t": 4, "w": 4}
solid = rig_core.load_source(PICTURE)[..., 3] > 0.5
ARMS = {k: bk.Arm(k, MIDDLE[k], solid, MOST[k], COUNT[k], "hn3" if k == "w" else "body", FIXED[k], tight=30.0) for k in MIDDLE}
ARMS["r"].hooks = {2: 20, 3: 20, 4: 19, 5: 16}      # qui ha un ricciolo che pende
for k, first in FIRST.items():
    ARMS[k].first = first
CUT = {k: [ARMS[k].at[n]] for k, n in (("p", 8), ("q", 9), ("r", 9))}

EYES = {"near": (118.4, 180.4, 15.0, 16.4), "far": (57.6, 169.6, 11.6, 17.4)}
LIDS = {"lid_near": (118.4, 180.4, 16.6, 17.8, 184.0), "lid_far": (57.8, 169.8, 12.6, 18.6, 173.5)}
BONES = [("body", None, HEART, (112, 120)), ("face", "body", HEART, (88, 180)),
         ("fn3", None, (106, 248), (96, 249)), ("ff3", None, (22, 215), (14, 215)), ("hn3", None, (204, 220), (190, 221)),
         *[row for k in "pqrtw" for row in ARMS[k].rows()],
         ("eye_near", "face", (118.4, 180.4), (118.4, 166)), ("eye_far", "face", (57.6, 169.6), (57.6, 154)),
         ("lid_near", "face", (118.4, 162.6), (118.4, 198.2)), ("lid_far", "face", (57.8, 151.2), (57.8, 188.4))]
PAINTED = {"disk": (128, 128), "seed": (128, 128)}
ASIDE = HIDDEN = tuple(PAINTED)      # da fermi stanno fuori dal foglio (rig_core)
BONES += aside_bones(PAINTED, "face")      # il musetto resta dritto anche quando lei gira
EFFECTS = {b[0]: b[2] for b in BONES[-len(PAINTED):]}
LEGS = []
LOOSE = []

ARM_Q = [(94, 101.6), (92, 90), (140, 10), (200, 10), (196, 70), (181, 96), (175.4, 101), (171, 106.4), (164, 110), (150, 108), (130, 103.4), (104, 102)]
ARM_R = [(174.4, 106), (200, 102), (205, 70), (256, 70), (256, 150), (222, 164), (204, 161.6), (190, 160), (181, 157), (177, 151), (174, 136), (173, 120)]
ARM_P = [(12, 40), (84, 40), (88, 90), (92, 101), (87, 104.4), (80, 109), (74, 114), (67, 121), (62, 127.6), (59, 130.4), (38, 130.4), (38, 84), (12, 84)]
ARM_T = [(0, 150), (44, 146), (48.4, 150), (48.4, 176), (44, 179), (36, 184), (28, 190.6), (16, 194), (0, 190)]
FOOT_U = [(4, 224), (4, 200), (17, 192), (28, 190), (36, 184), (44, 179), (48.6, 176), (49, 190), (52, 197), (57, 205), (63, 212), (67, 219), (60, 224)]
FOOT_V = [(106.4, 226), (106, 214), (112, 207), (120, 201.6), (128, 196.4), (140, 194.6), (147, 191.6), (156, 190.6), (165, 195), (169, 203), (171.4, 212), (172, 222), (160, 238), (120, 256), (90, 256), (90, 230)]
ARM_W = [(207, 160.6), (190, 160.6), (182, 162), (177, 167), (172, 178), (169, 188), (167, 196), (169, 203), (171.4, 212), (172, 226), (256, 230), (256, 168), (222, 168), (214, 176), (212, 164)]
MOUTH = [(72.6, 177.6), (78, 177.6), (80, 181), (87, 180.6), (93.6, 180.6), (93.6, 185), (90, 189), (76, 189), (72.6, 185)]


def build_parts(src):
    rig_core.CELL = 3
    bk.bare(src, [*EYES.values()])
    rig_core.wipe(src, [(157, 57), (165, 57), (165, 61), (157, 61)])
    for k, zone, start in (("p", ARM_P, 74), ("q", ARM_Q, 92), ("r", ARM_R, 92)):
        bk.rounded(ARMS[k], src, rig_cut.area_of(zone), INK, start)
    whole = src[..., 3] > 0.5
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = new("skin", ["body"])
    fn, ff, hn = new("fn", ["fn3", "body"]), new("ff", ["ff3", "body"]), new("hn", ["body", "hn3", *ARMS["w"].names])
    tube = {k: [new(f"arm_{k}_{n}", ["body", *ARMS[k].names]) for n in range(2 if k in CUT else 1)] for k in "pqrt"}
    eyes = [new("eye_near", ["eye_near"]), new("eye_far", ["eye_far"])]
    mouth = new("mouth", ["face"])
    cuts = [(eyes[0], ellipse(118.4, 180.4, 18.8, 19.8)), (eyes[1], ellipse(57.8, 169.6, 12.6, 18.4)), (mouth, MOUTH), (fn, FOOT_V), (hn, ARM_W), (tube["q"][0], ARM_Q), (tube["r"][0], ARM_R),
            (tube["p"][0], ARM_P), (tube["t"][0], ARM_T), (ff, FOOT_U), (skin, None)]
    drawing = src.copy()
    rig_cut.share(src, cuts, ink_max=0.3, wide=3.6, even=0.6)
    eyes[1].take_mask(src, whole & rig_cut.area_of(ellipse(58, 169.6, 11.6, 18.0)))      # con tutto il suo bordo, anche dove tocca il contorno
    for k in CUT:
        bk.sliced(ARMS[k], drawing, whole, tube[k], CUT[k])
    # Il cuscino continua dappertutto sotto le braccia, coi suoi contorni.
    skin.fill(through([(54, 134), (76, 111), (104, 100), (136, 99), (160, 106), (176, 122), (184, 146), (188, 172), (186, 196), (172, 214), (146, 224), (112, 227), (80, 222), (62, 212), (51, 190), (50, 160), (54, 134)], 8), PINK, line=3.2)
    skin.fill(through([(150, 108), (166, 116), (176, 134), (182, 160), (182, 190), (170, 209), (146, 219), (128, 220), (150, 206), (164, 180), (164, 140), (150, 108)], 8), MAUVE)
    skin.fill(through([(70, 212), (100, 218), (140, 219), (168, 209), (150, 220.6), (112, 223.6), (84, 219.6), (70, 212)], 8), DUSK)
    for cx, cy, rx, ry in EYES.values():
        skin.fill(ellipse(cx, cy, rx + 5, ry + 5), PINK)
    skin.fill([(70, 174), (96, 174), (96, 192), (70, 192)], PINK)
    skin.stroke(through([(54, 134), (50, 160), (51, 190), (62, 212)], 8), 3.0)
    # Le radici che si vedono solo quando si spostano.
    tube["p"][0].fill([(56, 132), (92, 100), (104, 122), (74, 146)], MAUVE)
    tube["t"][0].fill([(46, 150), (76, 156), (78, 184), (46, 178)], MAUVE)
    ff.fill([(48, 176), (84, 190), (90, 214), (64, 216)], DUSK)
    fn.fill([(120, 204), (164, 196), (166, 212), (124, 216)], PINK)
    lids = [bk.eyelid("lid_near", *LIDS["lid_near"], PINK, LIGHT, PINK, INK, tilt=0.4), bk.eyelid("lid_far", *LIDS["lid_far"], PINK, LIGHT, PINK, INK, tilt=-0.4)]
    parts = [*tube["p"][::-1], *tube["t"], ff, skin, *tube["r"][::-1], *tube["q"][::-1], hn, fn, eyes[1], eyes[0], mouth, *lids,
             glow.disk(new("show_disk", ["disk"]), PAINTED["disk"]), glow.kiss(new("show_seed", ["seed"]), PAINTED["seed"])]
    for part in parts:
        if not part.name.startswith(("lid", "show")):
            bk.crisp(part)
    sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name.startswith("arm_"):
        k, n = part.name[4], int(part.name[-1])
        arm = ARMS[k]
        start, end = CUT[k][n - 1] - 8 if n else 0.0, CUT[k][n] + 1 if k in CUT and n < len(CUT[k]) else None
        share = {"q": lambda: step(0, 34, 0.45 * (x - 138) - 0.89 * (y - 108)), "r": lambda: step(174, 204, x), "p": lambda: step(0, 26, -0.7 * (x - 78) - 0.7 * (y - 118)), "t": lambda: step(56, 38, x)}[k]()
        arm.weigh(w, share, start, end)
        w.add("body", 1 - share)
        return
    if part.name == "hn":
        out, down = step(214, 228, x), step(172, 206, 0.6 * x + 0.4 * y + 6)
        ARMS["w"].weigh(w, out)
        w.add("hn3", down * (1 - out))
        w.add("body", (1 - down) * (1 - out))
        return
    down = 0.0 * y
    if part.name == "fn":
        down = step(200, 238, y)
    elif part.name == "ff":
        down = step(60, 30, x)
    w.add(part.name + "3", down) if part.name in ("fn", "ff") else None
    w.add("body", 1 - down)


def clips():
    rig_core.CELL = 5
    import rig_basket_cub
    return rig_basket_cub.clips(BONES, ARMS, EFFECTS, LIDS, solid, HEART)
