"""Ricetta della fregata, stadio 1: un pulcino tondo che e' quasi tutto sacca. La sacca e' un pezzo solo, intero anche dietro il corpo, e si
gonfia da dove e' attaccata; sotto ha la pelle floscia della gola, che si vede solo quando si svuota. La fiamma dentro e' fatta di due strati
(il fuoco e il suo cuore) piu' uno che esce solo quando divampa. Si sforna con python3 tools/rig_bake.py fregata_1."""

import numpy as np

import rig_cut
import rig_dots
import rig_frigate_balloon
import rig_moves
from rig_core import Part, ellipse, grid, poly_mask, smooth_shape, spread, step, wipe
from rig_four import Four
from rig_frigate import AMBER, CREAM, FIRE, ORANGE, RED, Tiny, clean, fire, heal, soft, tiny

NAME = "fregata_1"
PICTURE = "fregata_1"
BLOCK = 2.0
INK = (3, 2, 4)
INK_MAX = 0.085
INK_REACH = 4.0
SPUR = 6.0
CRUMBS = 5
PLUME, DARK, SOOT, SHINE = (56, 53, 63), (45, 42, 49), (34, 30, 33), (92, 78, 98)
SAC, SAC_DARK, SAC_DEEP, SKIN, FOLD = (236, 52, 76), (204, 32, 58), (150, 20, 44), (188, 40, 62), (120, 16, 38)
HORN, HORN_DARK, GUM = (182, 140, 118), (140, 98, 84), (110, 20, 34)
ROLES = rig_moves.ROLES

# La palla di fuoco, disegnata in piccolo in un angolo vuoto: (quanto, un suo punto, dove va).
BALL = (0.4, (92, 62), (190, 24))
BONES = [
    ("body", None, (150, 224), (150, 170)),
    ("head", "body", (170, 134), (140, 60)),
    ("jaw", "head", (98, 80), (52, 66)),
    ("lid", "head", (149, 73), (149, 106)),
    ("nape", "head", (196, 106), (216, 106)),
    ("sac", "body", (130, 134), (96, 134)), ("sac2", "sac", (84, 138), (24, 138)),
    ("fire", "sac2", (90, 178), (90, 118)), ("core", "fire", (90, 170), (90, 130)), ("lick", "sac2", (90, 178), (90, 90)),
    ("tail1", "body", (206, 150), (250, 146)), ("tail2", "body", (208, 172), (250, 186)),
    ("wn1", "body", (170, 152), (190, 172)), ("wn2", "wn1", (190, 172), (226, 192)),
    ("wf1", "body", (60, 178), (12, 150)),
    ("hn1", "body", (164, 184), (174, 204)), ("hn2", "hn1", (174, 204), (156, 222)), ("hn3", "hn2", (156, 224), (152, 250)),
    ("hf1", "body", (124, 184), (134, 204)), ("hf2", "hf1", (134, 204), (112, 220)), ("hf3", "hf2", (112, 222), (90, 242)),
    # Il fuoco che esce: disegnato in alto, lo porta al suo posto rig_frigate.carry.
    ("ball", "body", tiny((92, 62), *BALL), tiny((92, 30), *BALL)), ("puff", "body", (200, 60), (200, 36)), ("puff2", "body", (200, 60), (200, 36)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("nape", 0.14, 240.0, 9.0), ("tail1", 0.2, 200.0, 9.0), ("tail2", 0.2, 190.0, 9.0), ("wn2", 0.12, 230.0, 10.0)]

JAW = [(40, 51), (47, 47.6), (54, 49.4), (62, 57), (69, 66), (78, 76), (86, 82), (87, 87), (68, 87), (60, 77), (52, 76), (51, 64)]
WING = [(124, 152), (134, 143), (147, 136), (176, 136), (185, 144), (190, 158), (204, 165), (223, 170), (223, 177.6), (214, 180.6), (220, 182), (231, 190), (224, 200), (184.6, 200), (185, 207), (168, 206), (144, 195), (132, 181), (124, 171)]
FOOT_NEAR = [(127, 228), (150, 226), (166, 221), (178, 219), (179, 232), (188, 256), (126, 256)]
FOOT_FAR = [(70, 217), (81, 218), (84, 222.6), (116, 222.6), (126, 224), (129.6, 229), (131, 238), (108, 250), (70, 250)]
TAIL_UP = [(210, 138), (256, 138), (256, 158), (228, 164), (217, 166), (211, 158)]
TAIL_LOW = [(219, 160), (232, 166), (256, 180), (256, 192), (224, 188), (217, 181), (223, 177), (223, 170)]
WING_FAR = [(0, 134), (18, 134), (18, 156), (26, 172), (40, 188), (50, 194), (48, 199), (30, 196), (0, 170)]
LEFT = [(0, 58), (50, 58), (54, 76), (60, 80), (60, 190), (64, 194.5), (46, 197), (0, 197)]
SACK = [(18, 90), (40, 76), (56, 74), (68, 84), (122, 80), (120, 88), (118, 99), (134, 99), (136, 108), (130, 120), (139, 121), (139, 131), (156, 126), (157, 137), (147, 138), (133, 144), (124, 152), (124, 170), (134, 181), (126, 188), (110, 180), (108, 194), (84, 206), (68, 196), (48, 194), (20, 156), (14, 120)]


def build_parts(src):
    wipe(src, [(34, 78), (46, 78), (46, 86), (34, 86)], [(203, 97), (209, 97), (209, 101), (203, 101)], [(219, 161), (228, 161), (228, 189), (219, 189)])
    clean(src)
    # Lo scalino grigio rimasto dello sfondo, accanto alla sacca.
    x, y = grid()
    src[((x < 42) & (y > 74) & (y < 84)) | ((x > 196) & (y < 82)), 3] = 0.0
    new = lambda name, bones, line=3.0: Part(name, bones, BLOCK, INK).reach(line=line, grow=0.0)
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    red = (poly_mask(SACK) > 0.5) & (r - g > 0.3) & (src[..., 3] > 0.5)
    hot = (r > 0.7) & (g - b > 0.03) & (x > 54) & (x < 121) & (y > 112) & (y < 181) & (src[..., 3] > 0.5)
    heart = hot & (g > 0.6)
    trunk = new("trunk", ["body", "head", "nape"])
    trunk.fill(smooth_shape([(126, 152), (140, 136), (164, 130), (194, 132), (208, 148), (216, 168), (214, 186), (202, 202), (184, 212), (146, 212), (128, 190), (122, 170)]), DARK)
    trunk.fill(smooth_shape([(128, 184), (150, 192), (184, 196), (206, 190), (198, 208), (170, 214), (140, 212)]), SOOT)
    for px, py in ((148, 158), (168, 166), (188, 160), (158, 180), (180, 182)):
        trunk.stroke([(px - 5, py - 2), (px, py + 3), (px + 5, py - 2)], 2.0, SOOT)
    # Sotto la mandibola il becco di sopra ha il suo orlo.
    trunk.reach([(44, 46), (58, 48), (70, 62), (82, 76), (88, 84), (80, 84), (66, 66), (54, 54)]).stroke([(46, 50.4), (55, 51), (63, 58), (70, 67), (78, 77), (86, 84.6)], 3.2, INK)
    jaw = new("jaw", ["jaw"], 2.6)
    maw = Part("maw", ["head", "jaw"], BLOCK, INK).reach(line=2.0, grow=0.0)
    maw.fill(smooth_shape([(54, 56), (66, 58), (84, 68), (112, 72), (114, 84), (84, 84), (62, 74)]), GUM)
    sack = Part("sack", ["sac", "sac2"], 0.0, INK).reach(line=3.6, grow=0.0)     # liscia: gonfia, a quadretti sembrerebbe un poligono
    sack.reach(ellipse(88, 137, 69, 69, 120))
    sack.fill(ellipse(88, 137, 70, 70, 160), SAC)
    globe = (x - 88) ** 2 + (y - 137) ** 2 < 70 ** 2
    near_edge = spread(~((src[..., 3] > 0.5) & (r > 0.82)), 3.0)     # il rosso scurito dall'orlo non fa da campione
    sack.under = heal(src, globe | red | hot, hot | ~red | near_edge, 120)
    sack.under = soft(sack.under, globe & (~red | near_edge) & ~hot)
    # L'ombra del becco sulla sacca: quando la testa si alza resterebbe li' come una riga.
    shade = red & (y > 78) & (y < 96) & (x > 62) & (x < 128) & near_edge
    src[shade, :3] = sack.under[shade, :3]
    # La piega scura finisce a punta, sotto il becco: tagliata dritta si vedrebbe quando la testa si alza.
    tip = (poly_mask(smooth_shape([(58, 86), (64, 79), (76, 74), (71, 82), (65, 92), (61, 99), (58, 96)], 6)) > 0.5) & (y > 70)
    sack.under[tip, :3] = np.array((160, 25, 50)) / 255
    light = (poly_mask(smooth_shape([(58, 76), (66, 71), (76, 70), (66, 77), (60, 83)], 6)) > 0.5) & ~tip
    sack.under[light, :3] = np.array((250, 72, 92)) / 255
    src[(tip | light) & (x > 61.5) & red, :3] = sack.under[(tip | light) & (x > 61.5) & red, :3]
    deep = step(0.25, 1.0, ((x - 70) * 0.75 + (y - 128) * 0.66) / 70)[..., None] * (~red)[..., None] * (~hot)[..., None]
    sack.under[..., :3] = sack.under[..., :3] * (1 - 0.3 * deep) + np.array(SAC_DEEP) / 255 * 0.3 * deep
    flame = Part("flame", ["fire"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    flame.take_mask(src, hot & ~heart)
    flame.under = heal(src, hot, heart)
    core = Part("core", ["core"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    core.take_mask(src, heart)
    lick = Part("show_lick", ["lick"], BLOCK, INK).reach(outlined=False)
    fire(lick, [((86, 174), (62, 104), 44, 0.1), ((96, 174), (120, 108), 42, -0.12), ((90, 178), (92, 84), 60, 0.06)], ((255, 122, 84), (255, 160, 104), (255, 206, 140)), ((1.0, 1.0), (0.7, 0.78), (0.42, 0.5)))
    # La pelle della gola: dal becco alla pancia, grinzosa. Si vede quando la sacca e' vuota.
    skin = Part("skin", ["head", "body"], BLOCK, INK).reach(line=3.0, grow=0.0)
    breast = Part("breast", ["head", "body"], BLOCK, INK).reach(line=3.0, grow=0.0)
    breast.fill(smooth_shape([(108, 90), (136, 92), (158, 120), (160, 180), (140, 210), (106, 212), (84, 200), (76, 178), (82, 150), (98, 122)]), DARK)
    for px, py in ((100, 146), (92, 168), (112, 176), (100, 194), (122, 150)):
        breast.stroke([(px - 5, py - 2), (px, py + 3), (px + 5, py - 2)], 2.0, SOOT)
    skin.fill(smooth_shape([(78, 84), (92, 80), (120, 82), (140, 100), (146, 130), (140, 156), (122, 168), (104, 160), (92, 136), (82, 108)]), SKIN)
    for fold in ([(88, 88), (102, 118), (108, 152)], [(102, 88), (118, 118), (120, 156)], [(116, 88), (132, 116), (132, 150)]):
        skin.stroke(fold, 2.6, FOLD)
        skin.stroke([(a + 3.0, c) for a, c in fold], 2.0, SAC)
    wing = new("wing", ["wn1", "wn2"])
    near, far = new("leg_near", ["hn1", "hn2", "hn3"]), new("leg_far", ["hf1", "hf2", "hf3"])
    # Le gambette: nere, si vedono solo quando salta o si allunga.
    near.fill(smooth_shape([(154, 188), (164, 180), (176, 186), (182, 204), (168, 216), (168, 232), (150, 232), (150, 218), (164, 206)]), DARK)
    far.fill(smooth_shape([(114, 188), (124, 180), (136, 186), (142, 204), (128, 214), (124, 230), (104, 230), (106, 216), (124, 204)]), SOOT)
    near.fill(ellipse(156, 230, 13, 7), DARK)
    far.fill(ellipse(112, 226, 13, 7), SOOT)
    up, low = new("tail_up", ["tail1"]), new("tail_low", ["tail2"])
    up.fill(smooth_shape([(196, 144), (214, 141), (226, 146), (224, 158), (212, 162), (196, 158)]), DARK)
    low.fill(smooth_shape([(196, 166), (214, 163), (228, 170), (226, 184), (212, 184), (196, 180)]), DARK)
    other = new("wing_far", ["wf1"])
    other.fill(smooth_shape([(6, 146), (18, 136), (34, 144), (62, 160), (84, 168), (86, 182), (62, 194), (44, 194), (24, 184)]), SOOT)
    rig_cut.share(src, [(wing, (poly_mask(WING) > 0.5) & ~red), (jaw, (poly_mask(JAW) > 0.5) & ~red), (trunk, None), (sack, red | ((poly_mask(LEFT) > 0.5) & (poly_mask(WING_FAR) < 0.5))), (near, FOOT_NEAR), (far, FOOT_FAR), (up, TAIL_UP), (low, TAIL_LOW), (other, WING_FAR)], INK_MAX, 3.6, even=0.5, without=hot)
    # Le briciole d'orlo rimaste in mezzo alla sacca, di solito sotto il corpo: gonfiandosi si vedrebbero.
    crumbs = (sack.real[..., 3] > 0.5) & (src[..., 0] < 0.5) & (np.hypot(x - 88, y - 137) < 64) & ~hot & ((x > 100) | (y > 190))
    sack.real[crumbs, 3] = 0.0
    # Il rosso della sacca sfumato nell'orlo di chi le sta davanti: diventa orlo.
    warm = lambda c: (c[..., 0] - c[..., 1] > 0.06) & (c[..., 0] - c[..., 2] > 0.02)
    rig_cut.touch_up(src, jaw, [JAW], INK, lambda c: c[..., 0] - c[..., 1] > 0.3)
    for part in (wing, trunk):
        rig_cut.touch_up(src, part, [[(116, 84), (134, 86), (134, 106), (160, 118), (160, 206), (50, 206), (50, 190), (116, 180)]], INK, warm)
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(smooth_shape([(130, 78), (138, 72), (152, 71), (161, 77), (165, 90), (163, 104), (156, 109), (149, 104), (141, 92), (131, 86)]), (62, 60, 69))
    lid.fill(smooth_shape([(136, 74), (150, 72.6), (160, 78), (158, 84), (144, 81)]), (74, 71, 82))
    lid.stroke([(136, 88), (146, 92), (154, 95), (163, 97)], 3.0, (12, 10, 14))
    # La palla di fuoco: tonda davanti, con le lingue che le restano indietro.
    ball = Tiny("show_ball", "ball", BLOCK, INK, *BALL)
    fire(ball, [((80, 48), (170, 20), 36, -0.16), ((78, 62), (204, 48), 56, 0.10), ((82, 82), (182, 88), 40, 0.18)])
    for tone, much in zip(FIRE, (36, 30, 22, 13)):
        ball.fill(ellipse(76 - (36 - much) * 0.25, 66, much, much * 0.96), tone)
    puff = Part("show_puff", ["puff"], BLOCK, INK).reach(outlined=False)
    other_puff = Part("show_puff2", ["puff2"], BLOCK, INK).reach(outlined=False)
    for one, (dx, dy) in ((puff, (0, 0)), (other_puff, (2, 3))):
        one.tones = [(118, 96, 104), (160, 134, 138), (208, 182, 178)]
        for tone, much, lift in ((one.tones[0], 1.0, 0), (one.tones[1], 0.8, -3), (one.tones[2], 0.5, -6)):
            for a, c, q in ((186, 66, 15), (204, 56, 19), (220, 66, 14), (202, 72, 14)):
                one.fill(ellipse(a + dx, c + dy + lift, q * much, q * much), tone)
    parts = [other, up, low, far, near, breast, skin, sack, flame, lick, core, maw, trunk, jaw, wing, lid, ball.part, puff, other_puff]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        head = step(152, 106, y)
        tuft = step(194, 206, x) * step(78, 86, y) * step(136, 128, y)
        w.put("nape", tuft).put("head", head * (1 - tuft)).put("body", (1 - head) * (1 - tuft))
    elif part.name == "sack":
        far = step(142, 96, x)
        w.put("sac2", far).put("sac", 1 - far)
    elif part.name in ("skin", "breast"):
        head = step(150, 92, y)
        w.put("head", head).put("body", 1 - head)
    elif part.name == "maw":
        # Il bordo di sotto va con la mandibola, quello di sopra col becco.
        low = step(-3, 4, y - np.interp(x, [54, 70, 86, 112], [60, 68, 78, 80]))
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "wing":
        tip = step(176, 206, x)
        w.put("wn2", tip).put("wn1", 1 - tip)
    elif part.name.startswith("leg"):
        a, b, c = part.bones
        foot = step(222, 228, y) if part.name == "leg_near" else step(218, 224, y)
        w.chain([a, b], 5.0, 1 - foot).add(c, foot)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_frigate_balloon.clips(Four(BONES, down=24.0, middle=(150, 150), hip=(150, 188), shoulder=(110, 190)), BONES)
