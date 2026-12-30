"""Ricetta della fregata, stadio 2: un pirata lungo e sottile che pende dalle ali. L'ala vicina e' in due pezzi, il braccio con le penne corte
e la mano con quelle lunghe, cosi' si chiude come un ventaglio senza schiacciarsi al polso; quella lontana ha intera anche la parte che nel
disegno e' coperta. La sacca pende dalla gola: sopra segue la testa, sotto si gonfia. Si sforna con python3 tools/rig_bake.py fregata_2."""

import numpy as np

import rig_cut
import rig_dots
import rig_frigate_pirate
import rig_moves
from rig_core import Part, ellipse, grid, poly_mask, smooth_shape, spread, step
from rig_float import Float
from rig_frigate import FIRE, Tiny, clean, heal, jet, soft

NAME = "fregata_2"
PICTURE = "fregata_2"
BLOCK = 2.0
INK = (3, 2, 4)
INK_MAX = 0.05
INK_REACH = 4.0
SPUR = 6.0
CRUMBS = 5
FLOATS = True
COAL, COAL_DARK, SLATE, BARK, FAR, FAR_LIGHT = (33, 30, 38), (21, 18, 24), (56, 54, 68), (42, 30, 35), (18, 18, 27), (26, 27, 39)
WINE, FLESH, SAC, GUM = (139, 33, 55), (196, 100, 112), (226, 54, 74), (96, 16, 34)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (120, 158), (120, 120)),
    ("neck", "body", (92, 146), (68, 140)),
    ("head", "neck", (68, 140), (40, 142)),
    ("jaw", "head", (58, 147), (16, 176)),
    ("lid", "head", (53, 132), (53, 146)),
    ("cr1", "head", (46, 132), (47, 108)), ("cr2", "head", (56, 126), (70, 91)), ("cr3", "head", (64, 126), (87, 94)), ("cr4", "head", (68, 132), (101, 112)),
    ("sac", "neck", (82, 150), (84, 181)),
    ("fire", "sac", (84, 178), (82, 150)), ("core", "fire", (83, 174), (83, 160)),
    ("wn1", "body", (128, 146), (126, 72)), ("wn2", "wn1", (127, 71), (250, 4)),
    ("wf1", "body", (122, 136), (106, 78)), ("wf2", "wf1", (107, 77), (138, 26)),
    ("tail0", "body", (150, 176), (180, 190)), ("tail1", "tail0", (178, 180), (251, 210)), ("tail2", "tail0", (170, 196), (229, 252)),
    ("claw1", "body", (143, 172), (160, 178)), ("claw2", "body", (133, 184), (147, 196)),
    ("blow", "body", (98, 28), (6, 28)), ("blow2", "body", (98, 28), (6, 28)),
]
LEGS = []
LOOSE = [("cr1", 0.16, 210.0, 9.0), ("cr2", 0.16, 200.0, 9.0), ("cr3", 0.18, 190.0, 9.0), ("cr4", 0.18, 190.0, 9.0), ("sac", 0.2, 150.0, 8.0), ("tail1", 0.14, 150.0, 9.0), ("tail2", 0.14, 140.0, 9.0),
         ("claw1", 0.2, 220.0, 8.0), ("claw2", 0.2, 220.0, 8.0), ("wn2", 0.07, 190.0, 12.0), ("wf2", 0.07, 190.0, 12.0)]

HAND = [(112, 66), (118, 64), (128, 54), (138, 46.6), (150, 36), (180, 0), (256, 0), (256, 100), (170, 100), (147, 92), (141, 86), (136.6, 77), (128, 74), (117, 70)]
ARM = [(116.6, 69), (128, 73.4), (136.6, 77), (141, 86), (146, 91), (158, 100), (166, 160), (160, 165), (150, 162), (138, 154.6), (125, 147), (112, 141.6), (109.6, 138.6), (112, 132), (128.6, 119), (124, 100)]
JAW = [(57, 143.6), (62, 147), (59, 152), (50, 156.6), (40, 162), (24, 174), (12, 186), (12, 178), (16, 174), (30, 164.6), (42, 156), (52, 148)]
HEAD = [(0, 140), (36, 100), (60, 84), (104, 84), (104, 118), (94, 134), (86, 134), (74, 140.6), (66, 146), (59, 146.6), (52, 147.6), (42, 156), (30, 164.6), (16, 174), (12, 178), (16, 204), (0, 204)]
SACK = [(59, 146), (66, 146), (72, 145), (80, 149), (88, 155), (96, 161), (103, 164), (106, 170), (102, 178), (90, 184), (76, 184), (64, 172), (62, 156), (50, 157)]
UNDER = [(58, 153), (64, 155), (69, 170), (80, 180), (99, 180), (99, 186), (74, 188), (58, 176)]     # l'orlo di sotto della sacca
CLAW1 = [(138, 170), (146, 168.6), (152, 168), (158, 172), (160, 178), (156, 184), (148, 184), (140, 178)]
CLAW2 = [(130, 182), (136, 181), (146, 184), (152, 190), (149, 199), (138, 199)]
TAIL = [(158, 164), (152, 172), (149, 184), (149, 194), (160, 212), (222, 256), (256, 256), (256, 196), (180, 160)]
WING_FAR = [(94, 60), (104, 54), (124, 22), (146, 22), (146, 40), (126, 56), (117, 66), (118, 80), (124, 104), (128, 119), (118, 124), (106, 100), (94, 84)]


def build_parts(src):
    clean(src)
    x, y = grid()
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    new = lambda name, bones, line=3.2: Part(name, bones, BLOCK, INK).reach(line=line, grow=0.0)
    inside = poly_mask(SACK) > 0.5
    hot = inside & (g > 0.5) & (r > 0.85) & (x > 66) & (x < 98) & (src[..., 3] > 0.5)
    red = inside & (r - g > 0.18) & (r > 0.3) & (src[..., 3] > 0.5) | hot
    heart = hot & (g > 0.78)
    # Il corpo, intero anche sotto le ali, la testa e la sacca.
    body = new("body", ["body", "neck"])
    body.fill(smooth_shape([(60, 136), (76, 131), (96, 134), (120, 132), (142, 142), (160, 160), (166, 178), (152, 190), (128, 186), (106, 184), (92, 172), (80, 158), (64, 150)]), COAL)
    body.fill(smooth_shape([(80, 142), (100, 138), (120, 140), (138, 150), (146, 162), (126, 160), (100, 152)]), SLATE)
    body.fill(smooth_shape([(84, 156), (100, 160), (116, 172), (124, 184), (106, 183), (92, 174)]), FLESH)
    head = new("head", ["head", "cr1", "cr2", "cr3", "cr4", "neck"])
    head.fill(smooth_shape([(56, 134), (70, 130), (84, 134), (82, 144), (70, 148), (58, 147)]), COAL)
    jaw = new("jaw", ["jaw", "head"], 2.6)
    jaw.fill(smooth_shape([(44, 153), (54, 143), (68, 142), (72, 150), (60, 156)]), WINE)
    maw = Part("maw", ["head", "jaw"], BLOCK, INK).reach(line=2.0, grow=0.0)
    maw.fill(smooth_shape([(26, 166), (44, 153), (58, 143), (70, 142), (70, 152), (56, 155), (40, 163), (28, 170)]), GUM)
    sack = new("sack", ["sac", "neck", "head"])
    bag = smooth_shape([(58, 146), (72, 141), (88, 144), (104, 154), (108, 168), (100, 179), (84, 183), (71, 173), (64, 158)], 6)
    sack.reach(bag).fill(bag, SAC)
    globe = poly_mask(bag) > 0.5
    edge = spread(~((src[..., 3] > 0.5) & (r > 0.6)), 1.6)
    sack.under = heal(src, globe | red | hot, hot | ~red | edge, 120)
    sack.under = soft(sack.under, globe & (~red | edge) & ~hot, 5)
    deep = step(0.0, 1.0, ((x - 84) * 0.8 + (y - 158) * 0.3) / 24)[..., None] * (~red)[..., None]
    sack.under[..., :3] = sack.under[..., :3] * (1 - 0.4 * deep) + np.array((120, 20, 44)) / 255 * 0.4 * deep
    flame = Part("flame", ["fire"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    flame.take_mask(src, hot & ~heart)
    flame.under = heal(src, hot, heart)
    core = Part("core", ["core"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    core.take_mask(src, heart)
    # L'ala vicina: il polso e' tondo tutti e due i lati, cosi' si piega.
    hand, arm = new("wing_hand", ["wn2", "wn1"]), new("wing_arm", ["wn1", "wn2"])
    hand.fill(smooth_shape([(117, 66), (128, 60), (146, 66), (152, 82), (148, 94), (136, 92), (122, 84)]), COAL_DARK)
    hand.fill(ellipse(127, 71, 9, 9), BARK)
    arm.fill(smooth_shape([(116, 74), (117, 64), (126, 60), (136, 64), (140, 74), (146, 92), (134, 96), (120, 92)]), BARK)
    arm.fill(smooth_shape([(112, 134), (128, 122), (146, 130), (150, 150), (138, 160), (120, 156), (110, 146)]), SLATE)
    # Quella lontana: sotto continua con le sue penne.
    far = new("wing_far", ["wf1", "wf2"])
    far.fill(smooth_shape([(104, 74), (112, 58), (128, 40), (142, 34), (160, 34), (188, 38), (178, 50), (184, 56), (166, 62), (170, 70), (150, 74), (146, 88), (150, 104), (142, 118), (144, 134), (130, 146), (118, 140), (114, 116)]), FAR)
    far.fill(smooth_shape([(104, 76), (114, 64), (124, 74), (130, 104), (134, 130), (120, 138), (114, 112)]), FAR_LIGHT)
    for tip, root in (((184, 40), (140, 52)), ((180, 55), (140, 62)), ((164, 69), (138, 72))):
        far.stroke([root, tip], 1.8, FAR_LIGHT)
    tail = new("tail", ["tail0", "tail1", "tail2", "body"])
    tail.fill(smooth_shape([(128, 160), (146, 156), (166, 164), (172, 180), (164, 194), (148, 192), (132, 180)]), COAL_DARK)
    claw1, claw2 = new("claw1", ["claw1"], 2.6), new("claw2", ["claw2"], 2.6)
    for claw, at in ((claw1, (142, 171)), (claw2, (133, 183))):
        claw.fill(ellipse(*at, 6, 5), COAL_DARK)
    rig_cut.share(src, [(arm, ARM), (hand, HAND), (claw1, CLAW1), (claw2, CLAW2), (jaw, JAW), (head, HEAD), (body, None), (sack, red | (poly_mask(UNDER) > 0.5)), (tail, TAIL), (far, WING_FAR)], INK_MAX, 3.4, even=0.5, without=hot)
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(smooth_shape([(47, 134), (52, 131), (57, 132), (59.6, 137), (57, 143), (51, 144), (47, 141)]), (38, 34, 46))
    lid.stroke([(47.4, 139.6), (52, 140.6), (58, 139)], 2.0, (8, 6, 10))
    # Il getto: due strati, quello dietro piu' largo.
    back = Tiny("show_blow", "blow", BLOCK, INK, 0.43, (226, 62), (98, 28))
    jet(back, (226, 62), 204, 108, FIRE[:3], ((1.0, 1.0), (0.80, 0.90), (0.56, 0.74)))
    front = Tiny("show_blow2", "blow2", BLOCK, INK, 0.43, (226, 62), (98, 28))
    jet(front, (226, 62), 180, 54, FIRE[1:], ((1.0, 1.0), (0.74, 0.86), (0.44, 0.66)), lag=0.5)
    parts = [far, tail, claw1, claw2, sack, flame, core, body, maw, jaw, head, back.part, front.part, hand, arm, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        plumes = {"cr1": (47, 126), "cr2": (58, 121), "cr3": (70, 118), "cr4": (76, 124)}
        a = np.degrees(np.arctan2(140 - y, x - 54))
        far = step(17, 28, np.hypot(x - 54, y - 140))
        share = {"cr1": step(80, 92, a), "cr2": step(52, 58, a) * step(92, 80, a), "cr3": step(37, 42, a) * step(58, 52, a), "cr4": step(42, 37, a) * step(-6, 4, a)}
        rest = np.ones_like(x)
        for name, much in share.items():
            w.put(name, much * far)
            rest = rest - much * far
        back = step(72, 84, x) * step(131, 137, y)
        rest = np.clip(rest, 0, 1)
        w.put("head", rest * (1 - back)).put("neck", rest * back)
    elif part.name == "body":
        u = step(104, 74, x)
        w.put("neck", u).put("body", 1 - u)
    elif part.name == "sack":
        low = step(148, 158, y + (x - 60) * 0.1)
        front = step(74, 60, x)
        w.put("sac", low).put("head", (1 - low) * front).put("neck", (1 - low) * (1 - front))
    elif part.name == "jaw":
        back = step(54, 64, x)
        w.put("head", back).put("jaw", 1 - back)
    elif part.name == "maw":
        low = step(-3, 3, y - np.interp(x, [28, 44, 58, 70], [168, 158, 149, 147])) * step(66, 56, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "tail":
        fork = step(150, 186, x)
        upper = step(-7, 7, (x - 186) * 0.595 - (y - 192) * 0.804)
        far = step(166, 192, x)
        w.put("tail1", far * upper).put("tail2", far * (1 - upper)).put("tail0", (1 - far) * fork).put("body", (1 - far) * (1 - fork))
    elif part.name == "wing_far":
        hand = step(84, 66, y)
        w.put("wf2", hand).put("wf1", 1 - hand)
    elif part.name == "wing_arm":
        # L'attacco resta sul dorso: piegando l'ala non se ne vede il taglio.
        root = step(127, 115, x) * step(118, 130, y)
        w.put("body", root).put("wn1", 1 - root)
    else:
        w.put(part.bones[0], np.ones_like(x))


def clips():
    return rig_frigate_pirate.clips(Float(BONES, (150, 176), (100, 150), (125, 152)), BONES)
