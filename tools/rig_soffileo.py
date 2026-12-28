"""Ricetta di Soffileo (leone, stadio 2): il leone col soffione al posto della criniera. La criniera ondeggia attorno al
muso e si gonfia quando soffia. Si sforna con python3 tools/rig_bake.py soffileo."""

import numpy as np

import rig_cut
import rig_dots
import rig_heavy
import rig_lion_seed
import rig_moves
from rig_core import Part, curve, cut, ellipse, grid, moved, smooth_shape, step
from rig_four import Four

NAME = "leone_2"
PICTURE = "leone_2"
BLOCK = 2.5
INK = (22, 8, 4)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
FUR, FUR_DARK, EDGE = (166, 194, 58), (62, 88, 34), (40, 20, 20)
OLIVE, PALE, MOSS = (128, 158, 46), (166, 172, 190), (32, 64, 26)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (146, 172), (120, 160)),
    ("hips", "body", (160, 172), (190, 168)),
    ("chest", "body", (128, 172), (90, 166)),
    ("head", "chest", (100, 140), (50, 116)),
    ("puff", "head", (68, 116), (68, 50)),
    ("lid_far", "head", (34, 101), (34, 117)), ("lid_near", "head", (71, 103), (71, 124)),
    ("tail1", "hips", (180, 140), (208, 154)), ("tail2", "tail1", (208, 154), (244, 128)),
    ("fn1", "chest", (112, 170), (114, 204)), ("fn2", "fn1", (114, 204), (114, 232)), ("fn3", "fn2", (114, 232), (92, 246)),
    ("ff1", "chest", (70, 172), (66, 206)), ("ff2", "ff1", (66, 206), (62, 226)), ("ff3", "ff2", (62, 226), (44, 238)),
    ("hn1", "hips", (176, 154), (196, 206)), ("hn2", "hn1", (196, 206), (200, 226)), ("hn3", "hn2", (200, 226), (182, 238)),
    ("hf1", "hips", (150, 164), (154, 202)), ("hf2", "hf1", (154, 202), (152, 218)), ("hf3", "hf2", (152, 218), (136, 228)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("puff", 0.12, 110.0, 8.0), ("tail1", 0.3, 120.0, 10.0), ("tail2", 0.6, 90.0, 8.0)]

TAIL = [(178, 132), (186, 136), (206, 144), (213, 146), (213, 136), (222, 136), (222, 124), (232, 124), (236, 112), (246, 112), (248, 142), (254, 146), (252, 156), (242, 158), (242, 167), (226, 167), (210, 162), (192, 161), (186, 156), (183, 146)]
HIND_FAR = [(137, 184), (150, 178), (160, 182), (166, 190), (168, 200), (163, 204), (164, 216), (160, 228), (150, 233), (126, 233), (126, 226), (137, 220), (148, 212), (150, 206), (142, 205), (138, 196)]
FRONT_FAR = [(46, 176), (50, 168), (66, 170), (74, 182), (84, 192), (97, 193), (90, 201), (86, 212), (80, 232), (72, 245), (42, 244), (39, 238), (40, 226), (47, 222), (47, 212), (38, 202), (38, 193), (46, 193)]
FRONT = [(97, 164), (106, 158), (120, 158), (128, 164), (134, 172), (134, 196), (135, 200), (135, 208), (147, 208), (147, 211), (136, 220), (136, 232), (130, 248), (122, 254), (94, 254), (88, 246), (88, 234), (97, 231), (102, 226), (98, 204), (98, 186)]
HIND = [(150, 160), (158, 144), (170, 132), (180, 138), (186, 158), (192, 174), (193, 160), (202, 162), (202, 168), (206, 163), (214, 165), (214, 178), (226, 177), (224, 192), (216, 202), (226, 202), (224, 213), (214, 218), (219, 236), (210, 245), (182, 245), (177, 236), (180, 224), (186, 222), (184, 214), (176, 213), (172, 202), (166, 190), (158, 176)]
BODY = [(66, 160), (112, 150), (132, 128), (138, 120), (178, 122), (190, 140), (188, 190), (160, 188), (128, 184), (100, 197), (80, 194)]
MANE = [(0, 58), (20, 38), (60, 16), (92, 16), (122, 32), (142, 56), (152, 80), (154, 98), (149, 118), (143, 126), (138, 132), (140, 140), (136, 150), (126, 158), (116, 162), (109.5, 159), (110, 170), (103, 170), (97, 166), (94, 175), (78, 175), (72, 175), (66, 173), (60, 172), (56, 178), (40, 177), (38, 166), (28, 168), (22, 158), (14, 151), (14, 136), (4, 136), (4, 120), (0, 112)]


def build_parts(src):
    # Buchi del disegno fra una zampa e l'altra, e una scheggia grigia accanto alla coda.
    rig_cut.erase(src, [(165, 203), (171, 203), (172, 212), (165, 211)], [(212, 135), (216.5, 135), (216.5, 142), (212, 142)])
    pale = lambda c: c[..., 2] > 0.42
    rig_cut.repaint(src, [(105, 196), (110, 196), (110, 210), (105, 210)], FUR_DARK, pale)
    rig_cut.repaint(src, [(134, 189), (139, 189), (139, 194), (134, 194)], INK, pale)
    rig_cut.repaint(src, [(136, 199), (143.5, 199), (143.5, 207), (136, 207)], MOSS, lambda c: c[..., 1] > 0.4)
    rgb = src[..., :3]
    green = (rgb[..., 1] > 1.35 * rgb[..., 2]) & (rgb[..., 1] > 0.2)
    x, y = grid()
    fluff = rig_cut.area_of(MANE) & ~(green & (np.hypot((x - 66) / 58.0, (y - 106) / 48.0) > 1.0))
    mine = lambda points: rig_cut.area_of(points) & ~fluff
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.8)
    tail = new("tail", ["tail1", "tail2"]).fill(smooth_shape([(164, 146), (172, 136), (184, 138), (194, 146), (192, 158), (176, 158)]), MOSS)
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -46, -12, (0.5, 0.55, 0.5))
    hf.under[(y < 168) & (np.hypot(x - 137, y - 168) > 21.0), 3] = 0.0      # in cima sparisce dietro la schiena
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(52, 200), (52, 172), (60, 158), (72, 154), (84, 162), (88, 184), (86, 204), (68, 212)]), FUR_DARK)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    fn = Part("front_near", ["chest", "fn1", "fn2", "fn3"], BLOCK, INK).reach(outlined=False).fill(smooth_shape([(100, 190), (100, 160), (108, 146), (120, 146), (130, 158), (133, 186), (116, 198)]), OLIVE)
    body = new("body", ["chest", "body", "hips"]).fill(smooth_shape([(70, 168), (72, 148), (92, 138), (118, 136), (146, 135), (178, 136), (187, 160), (182, 186), (160, 188), (148, 178), (128, 184), (98, 190), (80, 186)]), OLIVE)
    body.fill(smooth_shape([(74, 176), (75, 164), (90, 160), (110, 164), (120, 176), (112, 188), (96, 191), (82, 187)]), PALE)
    mane = Part("mane", ["puff", "head"], BLOCK, INK)
    rig_cut.share(src, [(mane, None), (fn, mine([FRONT, [(134, 203), (140, 203), (140, 208), (134, 208)]])), (hn, [HIND, [(168, 198), (180, 198), (180, 216), (168, 216)]]), (body, mine(BODY)), (ff, mine(FRONT_FAR)), (hf, HIND_FAR), (tail, TAIL)], 0.15, 4.6, lines={"mane": 0.0}, even=0.6)
    # Schegge chiare della pancia rimaste sulle zampe lontane, e scure della zampa davanti rimaste sul petto.
    rig_cut.touch_up(src, ff, [(58, 168), (72, 168), (100, 190), (100, 200), (84, 200), (60, 180)], FUR_DARK, pale)
    rig_cut.touch_up(src, hf, [(130, 176), (170, 176), (170, 200), (130, 200)], MOSS, pale)
    rig_cut.touch_up(src, body, [(90, 166), (101, 166), (101, 188), (90, 188)], PALE, lambda c: c.max(-1) < 0.5)
    parts = [tail, hf, ff, body, hn, fn, mane]
    # A occhi chiusi resta una riga quasi dritta: non un sorriso.
    for name, (cx, cy, rx, ry) in (("lid_far", (34, 110, 6.8, 11.0)), ("lid_near", (71, 115, 12.4, 14.2))):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(ellipse(cx, cy, rx, ry), FUR)
        lid.stroke(curve([(cx - 0.96 * rx, cy + 0.4 * ry), (cx - 0.4 * rx, cy + 0.42 * ry), (cx + 0.4 * rx, cy + 0.42 * ry), (cx + 0.96 * rx, cy + 0.4 * ry)]), 2.8, EDGE)
        parts.append(lid)
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (146, 178), (134, 100))
    elif part.name == "mane":
        # Il muso e' rigido; piu' ci si allontana, piu' e' soffione.
        far = np.hypot((x - 66) / 58.0, (y - 108) / 42.0)
        soft = step(0.9, 1.5, far)
        w.put("puff", soft).put("head", 1 - soft)
    elif part.name == "tail":
        w.chain(part.bones, 4.0)
    elif part.name in ("hind_near", "front_near"):
        # In cima coscia e spalla sono tutt'uno col corpo: li' si muovono con lui, e il taglio non si apre.
        root, up, low, foot = part.bones
        top, knee, heel = ((196, 156), (200, 214), (226, 238)) if part.name == "hind_near" else ((190, 158), (198, 212), (232, 244))
        top, knee, heel = step(*top, y), step(*knee, y), step(*heel, y)
        w.put(root, top).put(up, (1 - top) * (1 - knee)).put(low, (1 - top) * knee * (1 - heel)).put(foot, (1 - top) * knee * heel)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    return rig_lion_seed.clips(Four(BONES, down=26.0, splay=(24.0, 18.0, -14.0, -10.0)))
