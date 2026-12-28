"""Ricetta di Gemmaleo (leone, stadio 1): il leoncino seduto col bocciolo in testa e il collare di foglie. Il bocciolo
dondola, il collare segue la testa. Si sforna con python3 tools/rig_bake.py gemmaleo."""

import numpy as np

import rig_cut
import rig_dots
import rig_heavy
import rig_lion_cub
import rig_moves
from rig_core import RES, SIDE, Part, curve, ellipse, smooth_shape, spread, step, wipe
from rig_four import Four

NAME = "leone_1"
PICTURE = "leone_1"
BLOCK = 2.5
INK = (28, 10, 2)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
FUR, FUR_DARK, EDGE = (160, 224, 64), (84, 138, 66), (70, 32, 36)
LEG, SHADE, LEAF, CHEST, PAW_DARK, BROW = (150, 210, 66), (54, 92, 46), (18, 88, 22), (154, 188, 104), (104, 136, 70), (112, 172, 66)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (136, 200), (120, 176)),
    ("hips", "body", (152, 200), (170, 196)),
    ("chest", "body", (120, 196), (104, 170)),
    ("ruff", "chest", (106, 148), (106, 176)),
    ("head", "chest", (106, 138), (80, 104)),
    ("bud1", "head", (108, 60), (112, 36)), ("bud2", "bud1", (112, 36), (120, 8)),
    ("ear_near", "head", (142, 90), (150, 64)), ("ear_far", "head", (60, 84), (54, 54)),
    ("lid_far", "head", (65, 95), (65, 116)), ("lid_near", "head", (111, 95), (111, 122)),
    ("tail1", "hips", (188, 211), (212, 208)), ("tail2", "tail1", (212, 208), (213, 184)), ("tail3", "tail2", (213, 184), (200, 142)),
    ("fn1", "chest", (128, 180), (128, 208)), ("fn2", "fn1", (128, 208), (124, 232)), ("fn3", "fn2", (124, 232), (102, 246)),
    ("ff1", "chest", (80, 184), (80, 206)), ("ff2", "ff1", (80, 206), (76, 226)), ("ff3", "ff2", (76, 226), (58, 238)),
    ("hn1", "hips", (160, 188), (172, 210)), ("hn2", "hn1", (172, 210), (168, 230)), ("hn3", "hn2", (168, 230), (146, 242)),
    ("hf1", "body", (112, 190), (116, 206)), ("hf2", "hf1", (116, 206), (112, 220)), ("hf3", "hf2", (112, 220), (96, 230)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("bud1", 0.2, 150.0, 10.0), ("bud2", 0.4, 110.0, 8.0), ("ruff", 0.3, 140.0, 10.0), ("tail1", 0.3, 120.0, 10.0), ("tail2", 0.5, 100.0, 9.0), ("tail3", 0.6, 80.0, 8.0)]

BUD = [(66, 30), (80, 34), (80, 22), (98, 8), (112, 2), (135, 2), (137, 32), (165, 33), (165, 42), (150, 53.5), (141, 60), (131, 64.5), (126, 65), (118, 59), (108, 60), (98, 65), (94, 75), (90, 68), (84, 59), (76, 60), (73, 50), (66, 46)]
HEAD = [(41, 80), (41, 65), (46, 54), (56, 46), (72, 47), (76, 60), (84, 59), (90, 68), (94, 75), (98, 65), (108, 60), (118, 59), (126, 65), (131, 64.5), (136, 60), (150, 58.5), (158, 63), (167, 68), (167, 88), (161, 100), (154, 104), (156, 110), (150, 116), (146, 126), (140, 130), (134, 137), (118, 144.5), (80, 144.5), (66, 137), (58, 126), (56, 112), (56, 98), (50, 92)]
TAIL = [(186, 208), (200, 205), (208, 202), (208, 190), (192, 182), (182, 172), (181, 160), (190, 160), (190, 142), (198, 132), (208, 132), (209, 150), (218, 150), (226, 164), (226, 174), (222, 182), (222, 206), (212, 220), (190, 222)]
FRONT = [(116, 176), (124, 166), (134, 162), (142, 172), (142, 184), (146, 192), (152, 200), (145, 209), (143, 226), (137, 236), (136, 248), (130, 254), (104, 254), (93, 250), (93, 236), (98, 231), (110, 229), (114, 214), (117.5, 206), (117.5, 186)]
FRONT_FAR = [(68, 174), (78, 178), (82, 186), (90, 198), (98, 208), (98, 216), (94, 224), (92, 238), (86, 243), (60, 244), (50, 240), (50, 222), (56, 216), (64, 214), (64, 194)]
HIND_FAR = [(98, 212), (113, 212), (114, 218), (110, 229), (98, 231), (93, 234), (92, 226), (96, 220)]
HIND = [[(142, 178), (134, 166), (134, 157), (142, 157), (158, 164), (166, 170), (178, 180), (190, 196), (192, 220), (186, 236), (174, 250), (148, 250), (140, 242), (137, 236), (143, 226), (145, 209), (152, 200), (146, 192)], [(178, 174), (184, 174), (194, 188), (194, 206), (178, 206)], [(134, 230), (143, 230), (143, 246), (134, 246)]]
BREAST = [(78, 164), (124, 160), (120, 180), (118, 212), (98, 212), (90, 202), (80, 188)]


def leaves(src):
    """Le punte delle foglie del collare che scendono sul petto e sulle zampe: verde pieno, niente giallo dentro."""
    rgb = src[..., :3]
    green = rig_cut.area_of([(74, 150), (128, 150), (128, 176), (118, 184), (104, 194), (92, 192), (74, 186)]) & (rgb[..., 0] < 0.24) & (rgb[..., 1] - rgb[..., 0] > 0.17)
    return green | (spread(green, 3.4) & rig_cut.area_of([(83, 150), (117, 150), (116, 184), (104, 194), (92, 192), (83, 184)]) & (rgb[..., 0] < 0.5))


def squares(points):
    """Una forma disegnata coi quadretti del disegno."""
    size = int(BLOCK * RES * 2)
    ys, xs = np.arange(SIDE), np.arange(SIDE)
    mid = lambda v: np.minimum(((v * 2 // size) * size + size // 2) // 2, SIDE - 1)
    return rig_cut.area_of(points)[np.ix_(mid(ys), mid(xs))]


def build_parts(src):
    wipe(src, [(66, 45), (71, 45), (71, 50), (66, 50)], [(50, 94), (55, 94), (55, 99), (50, 99)], [(64, 172), (69, 172), (69, 178), (64, 178)])
    # La punta del gomito, che uscirebbe dalla zampa come uno spino.
    rig_cut.repaint(src, [(149.5, 192), (158, 192), (158, 207), (149.5, 207)], FUR_DARK, lambda c: c.max(-1) < 0.35)
    # La foglia di destra del bocciolo finisce a punta, col suo bordo sotto; il ciuffo piu' basso e' del collare.
    rim = squares(curve([(163, 37), (150, 50), (140, 57), (131, 60.5), (122, 61.5)]) + curve([(122, 65), (131, 64.5), (142, 60.5), (152, 53), (165, 40)])) & (src[..., 3] > 0.5)
    src[rim, :3] = [c / 255.0 for c in EDGE]
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.6)
    tail = new("tail", ["tail1", "tail2", "tail3"]).fill(smooth_shape([(168, 212), (176, 206), (194, 206), (196, 215), (180, 218), (170, 218)]), FUR_DARK)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(98, 214), (100, 198), (112, 184), (128, 182), (140, 194), (142, 214), (132, 228), (112, 232), (98, 230)]), SHADE)
    hf.fill(smooth_shape([(95, 229), (98, 222), (110, 220), (124, 221), (130, 226), (124, 232), (104, 232)]), PAW_DARK)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(71, 206), (70, 180), (76, 166), (88, 161), (98, 170), (99, 196), (97, 220), (84, 224)]), FUR_DARK)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).fill(smooth_shape([(141, 206), (142, 186), (152, 172), (168, 170), (182, 184), (180, 214), (166, 232), (144, 236), (140, 222)]), FUR_DARK)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).fill(smooth_shape([(117, 206), (116, 178), (120, 164), (131, 158), (142, 166), (147, 184), (147, 206), (138, 228), (120, 228)]), LEG)
    ruff = Part("ruff", ["ruff", "head"], BLOCK, INK).fill(smooth_shape([(56, 128), (60, 92), (86, 72), (134, 66), (148, 50), (162, 48), (170, 64), (169, 96), (158, 124), (128, 148), (82, 148)]), LEAF)
    body = new("body", ["chest", "body", "hips"]).fill(smooth_shape([(78, 178), (80, 148), (106, 134), (142, 140), (172, 164), (188, 194), (182, 222), (150, 230), (112, 214), (88, 198)]), FUR_DARK)
    # Fra collare e schiena, quando la testa si alza, si vedono altre foglie: non una gobba di pelo.
    body.fill([(116, 130), (150, 130), (186, 172), (186, 188), (178, 180), (172, 186), (166, 174), (158, 180), (152, 168), (144, 174), (138, 162), (128, 166), (124, 152), (112, 152)], LEAF)
    body.fill(smooth_shape([(81, 178), (84, 154), (104, 146), (124, 156), (128, 190), (118, 209), (104, 206), (90, 194)]), CHEST)
    head = new("head", ["head", "ear_near", "ear_far"]).fill(smooth_shape([(66, 76), (76, 60), (92, 53), (120, 52), (146, 58), (158, 72), (120, 84), (88, 84)]), BROW)
    bud = Part("bud", ["bud1", "bud2"], BLOCK, INK)
    tips = leaves(src)
    but = lambda shape: rig_cut.area_of(shape) & ~tips
    rig_cut.share(src, [(bud, BUD), (head, HEAD), (ruff, None), (fn, but(FRONT)), (hn, HIND), (body, but(BREAST)), (ff, but(FRONT_FAR)), (hf, HIND_FAR), (tail, TAIL)], 0.16, 4.6, even=0.6)
    tuft = rig_cut.area_of([(149, 57), (158, 50), (168, 43.5), (171, 66), (146, 66)]) & (bud.real[..., 3] > 0.5) & ~rim
    bud.real[tuft, 3] = 0.0
    ruff.take_mask(src, tuft)
    rig_cut.touch_up(src, body, [(84, 150), (117, 150), (117, 186), (100, 194), (90, 192), (84, 184)], CHEST, lambda c: c[..., 0] < 0.5)
    # Le righe marroni di chi sta davanti rimaste su chi sta dietro: quando si muove, comparirebbero in mezzo alla pelle.
    brown = lambda c: (c.max(-1) < 0.32) & (c[..., 1] < 0.2)
    for part, color, spot in ((body, CHEST, [(84, 150), (124, 150), (124, 212), (112, 206), (100, 206), (84, 190)]), (ff, FUR_DARK, [(78, 172), (97, 186), (97, 222), (92, 214), (77, 192)]), (ruff, LEAF, [(58, 98), (66, 66), (158, 66), (163, 96), (158, 122), (146, 140), (120, 149), (80, 149), (60, 136)]), (hn, FUR_DARK, [(141, 176), (150, 176), (158, 206), (153, 222), (144, 222)])):
        rig_cut.touch_up(src, part, spot, color, brown)
    rig_cut.touch_up(src, body, [(113, 178), (122, 178), (122, 214), (113, 214)], CHEST, lambda c: c[..., 1] < 0.62)
    parts = [tail, hf, ff, body, hn, fn, ruff, head, bud]
    # A occhi chiusi resta una riga quasi dritta, che scende appena in mezzo: non un sorriso.
    for name, (cx, cy, rx, ry) in (("lid_far", (65.5, 105.5, 8.0, 13.0)), ("lid_near", (110.5, 109.5, 14.6, 16.0))):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(ellipse(cx, cy, rx, ry), FUR)
        lid.stroke(curve([(cx - 0.96 * rx, cy + 0.45 * ry), (cx - 0.4 * rx, cy + 0.42 * ry), (cx + 0.4 * rx, cy + 0.42 * ry), (cx + 0.96 * rx, cy + 0.45 * ry)]), 3.0, EDGE)
        parts.append(lid)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (134, 166), (138, 104))
    elif part.name == "head":
        near = step(132, 142, x) * step(100, 84, y) * 0.9
        far = step(62, 54, x) * step(92, 78, y) * 0.9
        w.put("ear_near", near).put("ear_far", far).put("head", 1 - near - far)
    elif part.name == "ruff":
        low = step(120, 158, y)
        w.put("ruff", low).put("head", 1 - low)
    elif part.name in ("tail", "bud"):
        w.chain(part.bones, 4.0)
    elif part.name == "hind_near":
        # Seduto, la coscia resta attaccata al fianco: si muovono il davanti e il piede.
        foot = step(218, 234, y)
        top = step(200, 164, y) * (1 - foot)
        w.put("hn3", foot).put("hips", 0.45 * top).put("hn1", 1 - foot - 0.45 * top)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    return rig_lion_cub.clips(Four(BONES, down=24.0, splay=(18.0, 14.0, -10.0, 10.0)))
