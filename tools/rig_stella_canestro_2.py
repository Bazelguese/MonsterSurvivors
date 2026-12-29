"""Ricetta della stella canestro, stadio 2: un cuscinetto su tre zampotte, col musetto che sorride, e tre braccia lunghe che finiscono in spirali.
Ogni braccio e' un tubo tagliato in due (fuori e dentro la spirale). Si sforna con python3 tools/rig_bake.py stella_canestro_2."""

import numpy as np

import rig_basket as bk
import rig_basket_glow as glow
import rig_core
import rig_cut
import rig_moves
from rig_core import Part, aside_bones, ellipse, step
from rig_core import curve as through
from rig_dots import sweep

NAME = "stella_canestro_2"
PICTURE = "stella_canestro_2"
BLOCK = 2.5
INK = (20, 13, 20)
PINK, LIGHT, MAUVE, DUSK, RING, ROSE = (241, 188, 208), (246, 214, 230), (172, 126, 169), (150, 96, 134), (130, 66, 155), (232, 128, 166)
ROLES = rig_moves.ROLES

MIDDLE = {
    "a": [(78, 182), (64, 167), (54, 150), (56, 130), (50, 116), (35, 114), (20, 108), (14, 95), (17, 80), (25, 65), (38, 57), (49, 63), (50, 76), (43, 82), (36.5, 80), (35.5, 74)],
    "b": [(112, 176), (105, 142), (99, 120), (96, 100), (99, 84), (110, 74), (125, 68), (143, 60), (154, 47), (157, 32), (150, 15), (135, 8), (118, 11), (107, 24), (110, 38), (122, 43), (133, 37), (135, 28), (127, 24)],
    "c": [(149, 172), (157, 155), (172, 138), (195, 123), (218, 112), (235, 98), (240, 78), (232, 60), (212, 52), (194, 58), (187, 73), (191, 88), (203, 91), (213, 84), (213, 76), (207, 73)],
}
MOST = {"a": [(0, 13), (0.1, 14), (0.7, 13), (0.86, 8), (1, 6.4)], "b": [(0, 18), (0.2, 19), (0.3, 18), (0.45, 14), (1, 13)], "c": [(0, 15), (0.1, 16), (1, 13)]}
FIXED = {"a": 0.16, "b": 0.14, "c": 0.07}
COUNT = {"a": 17, "b": 19, "c": 19}
HOLD = {"a": "head", "b": "body", "c": "body"}
solid = rig_core.load_source(PICTURE)[..., 3] > 0.5
ARMS = {k: bk.Arm(k, MIDDLE[k], solid, MOST[k], COUNT[k], HOLD[k], FIXED[k]) for k in "abc"}
# Da che osso comincia la spirale, e dove il tubo si taglia in due.
for k, first in (("a", 8), ("b", 7), ("c", 6)):
    ARMS[k].first = first
CUT = {k: [ARMS[k].at[n] for n in at] for k, at in (("a", (11, 15)), ("b", (12, 16)), ("c", (12, 16)))}

EYES = {"near": (105.4, 182.6, 14.4, 13.2), "far": (56.4, 181.0, 11.2, 12.4)}
LIDS = {"lid_near": (*EYES["near"], 185.5), "lid_far": (*EYES["far"], 185.0)}
BONES = [("body", None, (128, 236), (128, 200)),
         ("head", "body", (122, 206), (62, 196)), ("hips", "body", (158, 206), (198, 200)),
         *ARMS["a"].rows(), *ARMS["b"].rows(), *ARMS["c"].rows(),
         ("tail1", "hips", (196, 182), (201, 166)), ("tail2", "tail1", (201, 166), (212, 154)), ("tail3", "tail2", (212, 154), (228, 154)),
         ("nub1", "hips", (198, 194), (209, 188)), ("nub2", "nub1", (209, 188), (219, 180)),
         ("fn3", None, (139, 249), (128, 250)), ("ff3", None, (54, 239), (44, 240)), ("hn3", None, (196, 244), (184, 246)),
         ("eye_near", "head", (105.6, 182), (105.6, 172)), ("eye_far", "head", (55.8, 181.4), (55.8, 172)),
         ("lid_near", "head", (105.6, 170.2), (105.6, 193.8)), ("lid_far", "head", (55.8, 169.8), (55.8, 193.0))]
PAINTED = {"gust": (216, 128), "bud": (128, 128)}
ASIDE = HIDDEN = tuple(PAINTED)      # da fermi stanno fuori dal foglio (rig_core)
BONES += aside_bones(PAINTED)
EFFECTS = {b[0]: b[2] for b in BONES[-len(PAINTED):]}
LEGS = []
LOOSE = [("tail2", 0.14, 160.0, 11.0), ("tail3", 0.2, 130.0, 9.0), ("nub1", 0.12, 180.0, 12.0), ("nub2", 0.18, 150.0, 10.0)]

FN = [(117, 205), (122, 196), (128, 191), (143, 191), (150.4, 194.6), (157, 202), (159.4, 212), (159.4, 236), (156, 241), (151, 250), (147, 256), (118, 256), (118, 244), (122, 238), (130.5, 236), (128.4, 230), (120, 222.6), (116.4, 217)]
HN = [(166, 206), (171, 199), (178, 193.5), (190, 191.5), (199, 197), (207, 203), (213, 212), (214, 232), (209, 246), (201, 251), (181, 251), (180, 235), (190, 233), (192, 231), (178, 230), (173.4, 227), (168.4, 222), (165.6, 217)]
FF = [(36, 252), (36, 208), (49, 202), (53.5, 204), (57, 210), (62, 215.4), (68, 221), (74.4, 226), (69, 252)]
TAIL = [(188.4, 171), (192, 158), (204, 140), (238, 140), (238, 163), (212, 172), (207.6, 178), (204, 186), (197, 184), (193, 176)]
NUB = [(200, 186), (205, 184), (212, 174), (226, 174), (226, 193), (206, 202), (200, 199)]
ARM_A = [(0, 40), (62, 40), (73, 125), (73, 148), (69.6, 151.6), (66, 155), (61, 159.6), (57, 163), (54.6, 167), (30, 169), (0, 130)]
ARM_B = [(80, 143.6), (76, 0), (168, 0), (168, 60), (130, 82), (124, 138), (120.4, 141), (97, 141), (95.6, 143.4)]
ARM_C = [(152, 181.6), (144, 181), (140, 178.6), (135.8, 172), (135.6, 149), (145, 139), (150, 60), (175, 30), (256, 30), (256, 130), (180, 146), (171, 159), (167, 166), (165.6, 172), (163, 177.6), (157.6, 181)]


def build_parts(src):
    rig_core.CELL = 3       # le spirali girano strette: la maglia piu' fitta
    bk.bare(src, [*EYES.values()])
    rig_core.wipe(src, [(48, 164), (55, 164), (55, 172), (48, 172)], [(50, 195), (56, 195), (56, 201), (50, 201)], [(69, 221), (77, 221), (77, 227), (69, 227)])
    whole = src[..., 3] > 0.5
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = new("skin", ["body", "head", "hips"])
    fn, ff, hn = new("fn", ["fn3", "body", "head", "hips"]), new("ff", ["ff3", "body", "head", "hips"]), new("hn", ["hn3", "body", "head", "hips"])
    tail, nub = new("tail", ["hips", "tail1", "tail2", "tail3"]), new("nub", ["hips", "nub1", "nub2"])
    eyes = {k: new(f"eye_{k}", [f"eye_{k}"]) for k in EYES}
    tubes = {}
    for k, arm in ARMS.items():
        tubes[k] = [new(f"arm_{k}_{w}", arm.names) for w in range(3)]
    cuts = [(eyes["near"], ellipse(105.2, 182.8, 15.6, 14.4)), (eyes["far"], ellipse(56, 181, 12, 12.8))] + [(fn, FN), (hn, HN)]
    cuts += [(tubes["c"][0], ARM_C), (skin, [(55.6, 166), (58, 162.6), (62, 160), (66.4, 155.6), (71, 151.6), (75, 149), (84, 146), (92, 143.4), (96, 140.6), (121, 140.6), (124, 139), (138, 139), (150, 150), (168, 158), (186, 166), (199, 184), (203, 200), (200, 240), (70, 240), (72, 226), (60, 214), (52, 206), (44, 190), (44, 172)])]
    cuts += [(ff, FF)] + [(tubes["a"][0], ARM_A), (tubes["b"][0], ARM_B), (tail, TAIL), (nub, None)]
    for k, zone, start in (("a", ARM_A, 70), ("b", ARM_B, 80), ("c", ARM_C, 60)):
        bk.rounded(ARMS[k], src, rig_cut.area_of(zone), INK, start)
    whole = src[..., 3] > 0.5
    drawing = src.copy()
    rig_cut.share(src, cuts, ink_max=0.33, wide=3.4, even=0.6)
    for k, arm in ARMS.items():
        bk.sliced(arm, drawing, whole, tubes[k], CUT[k])
    # Dove le braccia di dietro spariscono sotto il corpo sono in ombra.
    shade = [(-1, DUSK), (-0.2, MAUVE)]
    tubes["a"][0].under = ARMS["a"].skin(0, 30, [(-1, MAUVE), (0.1, DUSK)], INK)
    tubes["b"][0].under = ARMS["b"].skin(0, 44, shade, INK)
    # Il corpo continua sotto gli occhi, sotto il braccio davanti e sotto le zampe.
    back = through([(130, 143), (140, 146), (150, 150), (160, 156), (170, 163)], 6)
    skin.fill(back + [(170, 196), (128, 196)], PINK)
    skin.fill(back + [(168, 170), (150, 160), (130, 156)], MAUVE).fill([(130, 143), (140, 146), (150, 150), (156, 156), (142, 154), (130, 153)], DUSK)
    skin.fill(ellipse(147, 175, 7, 6), RING).fill(ellipse(147, 175, 3.4, 2.8), LIGHT)
    skin.stroke(back, 3.0)
    skin.fill([(112, 190), (166, 190), (166, 236), (112, 238)], PINK).fill([(112, 219), (166, 212), (166, 236), (112, 238)], MAUVE).fill([(112, 230), (166, 226), (166, 236), (112, 238)], DUSK)
    skin.stroke([(108, 237.4), (134, 237), (152, 235), (168, 232)], 3.0)
    skin.fill([(164, 190), (196, 190), (200, 204), (197, 217), (186, 227), (164, 231)], PINK).fill([(164, 212), (199, 208), (196, 219), (186, 228), (164, 232)], MAUVE)
    skin.stroke(through([(196, 190), (200, 202), (198, 214), (188, 225), (174, 230)], 6), 3.0)
    for k, (cx, cy, rx, ry) in EYES.items():
        skin.fill(ellipse(cx, cy, rx + 3, ry + 3.4), PINK)
    skin.stroke([(47, 170), (45.6, 180), (47, 192)], 3.0)
    # La zampa lontana entra sotto la pancia, le codine sotto il sedere.
    skin.stroke(through([(47, 192), (51.6, 206), (60, 217), (72, 226), (88, 232)], 6), 3.0)
    ff.fill([(48, 200), (62, 196), (90, 200), (92, 214), (84, 226), (72, 230), (58, 226), (46, 212)], DUSK)
    tail.fill([(186, 172), (192, 166), (206, 178), (204, 192), (190, 192)], DUSK)
    nub.fill([(190, 190), (204, 186), (204, 201), (192, 203)], DUSK)
    lids = [bk.eyelid("lid_near", *LIDS["lid_near"], PINK, (244, 200, 216), PINK, INK, tilt=0.4),
            bk.eyelid("lid_far", *LIDS["lid_far"], PINK, (244, 200, 216), PINK, INK, tilt=-0.4, rim=(140, 215))]
    parts = [nub, tail, *tubes["b"][::-1], *tubes["a"][::-1], ff, skin, eyes["far"], eyes["near"], *lids, hn, fn, *tubes["c"][::-1]]
    parts += [glow.trumpet(new("show_gust", ["gust"]), PAINTED["gust"]), glow.gem(new("show_bud", ["bud"]), PAINTED["bud"])]
    for part in parts:
        if not part.name.startswith(("lid", "show")):
            bk.crisp(part)
    sweep(src, parts)
    return parts


def torso(x):
    head = step(140, 92, x)
    hips = step(146, 190, x)
    return {"head": head, "hips": hips, "body": 1 - head - hips}


def weigh(part, w):
    x, y = w.x, w.y
    if part.name.startswith("arm_"):
        k, n = part.name[4], int(part.name[-1])
        start, end = CUT[k][n - 1] - 8 if n else 0.0, CUT[k][n] + 1 if n < len(CUT[k]) else None
        ARMS[k].weigh(w, 1.0, start, end)
        return
    if part.name in ("tail", "nub"):
        root = step(203, 192, x - 0.6 * (y - 184)) if part.name == "tail" else step(206, 198, x)
        w.chain(part.bones[1:], 4.0, 1 - root)
        w.add("hips", root)
        return
    down = 0.0 * y
    if part.name in ("fn", "ff", "hn"):
        down = step(*{"fn": (204, 238), "ff": (212, 232), "hn": (204, 236)}[part.name], y)
        if part.name == "ff":
            down = down * step(84, 68, x)
        w.add(part.name + "3", down)
    for name, share in torso(x).items():
        w.add(name, share * (1 - down))


def clips():
    rig_core.CELL = 5
    import rig_basket_kind
    return rig_basket_kind.clips(BONES, ARMS, EFFECTS, LIDS)
