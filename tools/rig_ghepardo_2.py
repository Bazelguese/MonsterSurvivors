"""Ricetta del ghepardo, stadio 2: il giovane che non sa stare fermo. E' disegnato in piena corsa, tutto disteso: da fermo si
raccoglie e posa le zampe sotto di se' (lo spostamento sta in rig_cheetah_dash). Il ciuffo di fuoco sta dietro la testa; la coda e'
il suo timone. Si sforna con python3 tools/rig_bake.py ghepardo_2."""

import numpy as np

import rig_cheetah
import rig_cheetah_dash
import rig_cut
import rig_dots
import rig_moves
from rig_core import Part, curve, smooth_shape, step
from rig_four import Four

NAME = "ghepardo_2"
PICTURE = "ghepardo_2"
BLOCK = 1.09
INK = (0, 0, 0)
INK_MAX = 0.2
INK_REACH = 4.3
SPUR = 6.0
TIDY = True
CRUMBS = 5
ROLES = rig_moves.ROLES

FUR, FUR_DARK, SPOT = (206, 82, 50), (94, 36, 32), (72, 54, 48)
FIRE, FIRE_LIGHT, CREAM, SHADE = (226, 86, 48), (255, 184, 80), (226, 210, 184), (92, 62, 56)
BOLT, BOLT_LIGHT = (255, 255, 24), (255, 255, 178)

TONGUE, TONGUE_DARK = (226, 108, 112), (158, 58, 66)

BONES = [
    ("body", None, (122, 206), (122, 176)),
    ("hips", "body", (142, 196), (168, 186)),
    ("chest", "body", (108, 198), (82, 188)),
    ("neck", "chest", (84, 194), (60, 188)),
    ("head", "neck", (56, 190), (20, 192)),
    ("crest", "head", (46, 168), (56, 152)),
    ("f1", "crest", (34, 162), (42, 147)), ("f2", "crest", (50, 160), (68, 141)), ("f3", "crest", (64, 164), (85, 146)), ("f4", "crest", (72, 168), (90, 163)),
    ("ear_near", "head", (54, 178), (58, 166)), ("ear_far", "head", (18, 170), (15, 162)),
    ("lid_far", "head", (9, 182), (9, 198)), ("lid_near", "head", (32, 178), (32, 203)),
    ("show_tongue", "head", (22, 203), (24, 222)),
    ("show_spark", "head", (70, 160), (80, 145)),
    ("tail1", "hips", (166, 180), (184, 182)), ("tail2", "tail1", (184, 182), (202, 184)), ("tail3", "tail2", (202, 184), (220, 183)), ("tail4", "tail3", (220, 183), (236, 180)), ("tail5", "tail4", (236, 180), (252, 175)),
    ("show_tip", "tail5", (248, 176), (252, 160)),
    ("fn1", "chest", (84, 199), (66, 221)), ("fn2", "fn1", (66, 221), (46, 241)), ("fn3", "fn2", (46, 241), (28, 246)),
    ("ff1", "chest", (66, 200), (44, 217)), ("ff2", "ff1", (44, 217), (22, 233)), ("ff3", "ff2", (22, 233), (6, 236)),
    ("hn1", "hips", (163, 194), (186, 211)), ("hn2", "hn1", (186, 211), (202, 228)), ("hn3", "hn2", (202, 228), (209, 236)),
    ("hf1", "hips", (146, 192), (155, 213)), ("hf2", "hf1", (155, 213), (166, 226)), ("hf3", "hf2", (166, 226), (173, 232)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("f1", 0.4, 140.0, 9.0), ("f2", 0.45, 120.0, 9.0), ("f3", 0.45, 120.0, 9.0), ("f4", 0.4, 140.0, 9.0), ("ear_near", 0.2, 200.0, 12.0),
         ("tail3", 0.12, 150.0, 10.0), ("tail4", 0.2, 130.0, 9.0), ("tail5", 0.3, 120.0, 9.0)]

HEAD = [(0, 158), (22, 158), (21.5, 170), (28, 167), (34, 164.4), (44, 164.4), (46, 166), (49, 166), (52, 163.4), (61, 163.4), (64, 168), (66, 173), (65, 180), (60, 185), (58.5, 192), (56, 198), (52, 204), (48, 208.5), (43, 214), (0, 214)]
CREST = [(18, 172), (22, 158), (30, 136), (96, 136), (96, 166), (84, 168.4), (76, 169), (73, 172), (62, 174)]
TAIL = [(164, 166), (256, 162), (256, 196), (176, 196), (172, 186), (168, 183), (165, 178), (163, 173)]
FRONT = [(66, 218), (67, 206), (70, 197), (75, 191), (84, 188), (93, 191), (99, 197), (102, 202), (94, 211), (87, 217), (88, 225), (50, 256), (24, 256), (24, 236), (43, 236), (64, 222)]
HIND = [(149, 204), (156, 196), (166, 189), (174, 191), (180, 200), (184, 204), (193, 203), (217, 222), (217, 241), (199, 241), (184, 220.5), (166, 220), (158, 214)]
FRONT_FAR = [(43, 207), (52, 203), (60, 210), (67, 217), (62, 222), (24, 244), (0, 244), (0, 225), (18, 225), (24, 228)]
HIND_FAR = [(124, 211), (137, 202), (146, 203), (154, 209), (163, 216), (172, 219), (180, 226), (180, 237), (164, 237), (150, 221), (132, 220)]

CELLS = rig_cheetah.Cells(3.2665, (0.05, 0.95))


def zigzag(part, points):
    """Una saetta piccola, coi suoi due gialli e il bordo scuro."""
    part.stroke(points, 5.4)
    part.stroke(points, 3.2, BOLT)
    return part.stroke(points, 1.2, BOLT_LIGHT)


def build_parts(src):
    rig_cut.erase(src, [(41.6, 145.6), (45, 145.6), (45, 149), (41.6, 149)], [(40, 149), (42, 149), (42, 151), (40, 151)], [(61.4, 146.5), (64.4, 146.5), (64.4, 150), (61.4, 150)],
                  [(76.8, 163), (79, 163), (79, 165.6), (76.8, 165.6)], [(83.4, 167.2), (85.4, 167.2), (85.4, 169.4), (83.4, 169.4)], [(27.6, 237.4), (29, 237.4), (29, 240), (27.6, 240)], [(171.4, 186), (174, 186), (174, 188), (171.4, 188)])
    drawing = src.copy()
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.0)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(130, 214), (133, 196), (143, 184), (156, 186), (163, 200), (160, 216), (150, 219)]), FUR_DARK)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(44, 214), (52, 200), (62, 190), (74, 190), (79, 201), (72, 212), (56, 219)]), FUR_DARK)
    tail = new("tail", ["hips", "tail1", "tail2", "tail3", "tail4", "tail5"]).fill(smooth_shape([(150, 176), (160, 172), (172, 174), (174, 183), (162, 186), (152, 184)]), FUR)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    fn = new("front_near", ["chest", "fn1", "fn2", "fn3"])
    body = new("body", ["hips", "body", "chest", "neck"])
    # Il collo sotto la testa, il petto sotto la spalla, il groppone sotto la coscia.
    body.fill(smooth_shape([(96, 178), (84, 170), (66, 172), (48, 174), (38, 184), (40, 198), (52, 208), (66, 214), (84, 222), (100, 222), (104, 200)]), FUR)
    body.fill(smooth_shape([(58, 196), (46, 194), (42, 200), (52, 208), (66, 215), (84, 222), (98, 222), (98, 214), (80, 211), (68, 204)]), CREAM)
    body.fill(smooth_shape([(50, 206), (66, 212), (84, 217), (98, 219), (98, 224), (82, 224), (62, 217), (48, 210)]), SHADE)
    body.fill(smooth_shape([(144, 190), (160, 180), (172, 184), (175.5, 194), (172, 203), (160, 207), (146, 203)]), FUR)
    body.stroke([(62, 186), (56, 181), (50, 184), (44, 180)], 3.0, BOLT)
    for x, y in ((78, 200), (88, 208), (158, 198), (165, 201), (72, 192)):
        body.fill(smooth_shape([(x - 3, y), (x, y - 3), (x + 3, y), (x, y + 3)]), SPOT)
    crest = new("crest", ["head", "crest", "f1", "f2", "f3", "f4"]).fill(smooth_shape([(22, 172), (28, 160), (46, 156), (66, 160), (78, 168), (74, 178), (56, 182), (34, 180)]), FIRE)
    crest.fill(smooth_shape([(26, 172), (34, 162), (60, 162), (70, 168), (60, 176), (36, 176)]), FIRE_LIGHT)
    head = new("head", ["head", "ear_far", "ear_near"])
    rig_cut.share(src, [(head, HEAD), (crest, CREST), (fn, FRONT), (hn, HIND), (body, None), (tail, TAIL), (ff, FRONT_FAR), (hf, HIND_FAR)], 0.2, 3.6)
    whole = [head, fn, hn, crest, body, tail, ff, hf]
    yellow = lambda c: (c[..., 0] > 0.75) & (c[..., 1] > 0.75) & (c[..., 2] < 0.8)
    gifts = [(head, [(43, 188), (59, 188), (59, 201), (43, 201)], yellow), (head, [(30, 206), (45.6, 206), (45.6, 209.3), (38, 211.5), (30, 213)], rig_cheetah.dark), (ff, [(43.4, 209.4), (45.6, 209.4), (45.6, 206), (50, 206), (50, 216), (38, 216), (38, 213)], rig_cheetah.dark), (body, [(61, 212.5), (66.4, 212.5), (66.4, 218.8), (61, 216.8)], rig_cheetah.dark), (body, [(59, 176), (95, 176), (95, 194), (59, 194)], yellow)]
    rig_cheetah.finish(src, drawing, whole, CELLS, gifts, plain=(fn, hn, head), line=2.6)
    lids = [rig_cheetah.lid("lid_far", [(4.5, 186), (7, 183), (12, 186), (15, 188), (15.4, 195), (12, 197), (6, 196), (4.5, 192)], curve([(5.5, 193), (10, 194), (14.5, 194)]), FUR, INK, 2.2),
            rig_cheetah.lid("lid_near", [(20, 190), (26, 186.6), (33, 184), (39, 179.6), (45, 179.4), (45.4, 191), (42, 198), (36, 201), (28, 200), (22, 196)], curve([(25.5, 197.5), (31, 197), (37, 195.6), (42.5, 193.4)]), FUR, INK, 2.8)]
    sparks = [zigzag(Part("show_spark", ["show_spark"], BLOCK, INK), [(60, 158), (68, 150), (66, 144), (78, 138), (76, 132), (84, 127)]),
              zigzag(Part("show_tip", ["show_tip"], BLOCK, INK), [(246, 166), (252, 160), (247, 155), (254, 149), (249, 144)])]
    # La lingua fuori, quando ha finito il fiato.
    tongue = Part("show_tongue", ["show_tongue"], BLOCK, INK).fill([(17.5, 204), (28.5, 203), (30, 214), (29, 220), (25, 223.5), (20.5, 221.5), (18, 216)], TONGUE, 2.4)
    tongue.fill([(22.4, 206), (24.4, 206), (25.4, 215), (23.4, 215)], TONGUE_DARK)
    ff.ink_reach = head.ink_reach = 0.0     # il loro contorno ce l'hanno gia': niente rametti presi dai vicini
    ff.under[rig_cut.area_of([(34, 200), (45.6, 200), (45.6, 211), (34, 214)]), 3] = 0.0
    parts = [hf, ff, tail, sparks[1], body, sparks[0], crest, hn, fn, head, tongue] + lids
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rear, front, high = step(118, 156, x), step(124, 92, x), step(88, 64, x)
        w.put("hips", rear).put("chest", np.maximum(front - high, 0.0) * (1 - rear)).put("neck", high)
        w.put("body", np.maximum(1 - rear - front, 0.0))
    elif part.name == "head":
        far, near = step(22, 14, x) * step(172, 165, y), step(50, 56, x) * step(178, 168, y)
        w.put("ear_far", far).put("ear_near", near).put("head", 1 - far - near)
    elif part.name == "crest":
        up = np.interp(x, [20, 34, 46, 62, 74, 92], [172, 166, 166, 168, 170, 171]) - y
        root, free = step(5, -2, up), step(4, 15, up)
        w.w[:, [w.index[b] for b in ("f1", "f2", "f3", "f4")]] = rig_cheetah.closest(x, y, [b for b in BONES if b[0] in ("f1", "f2", "f3", "f4")], 6.0) * (free * (1 - root))[:, None]
        w.add("crest", (1 - free) * (1 - root)).add("head", root)
    elif part.name == "tail":
        w.chain(part.bones[1:], 5.0)
        root = step(178, 164, x)
        w.w *= (1 - root)[:, None]
        w.add("hips", root)
    elif part.name == "front_near":
        top = step(206, 191, y)
        knee, heel = step(76, 58, x - 0.3 * (y - 221)), step(50, 40, x - 0.3 * (y - 241))
        w.put("chest", top).put("fn1", (1 - top) * (1 - knee)).put("fn2", (1 - top) * knee * (1 - heel)).put("fn3", (1 - top) * knee * heel)
    elif part.name == "hind_near":
        top = step(9, -7, (x - 163) * 0.75 + (y - 197) * 0.65)
        knee, heel = step(178, 194, x + 0.2 * (y - 211)), step(196, 206, x + 0.3 * (y - 228))
        w.put("hips", top).put("hn1", (1 - top) * (1 - knee)).put("hn2", (1 - top) * knee * (1 - heel)).put("hn3", (1 - top) * knee * heel)
    elif part.name == "front_far":
        # La zampa e' disegnata quasi distesa: chi e' piede lo dice la x, se no le dita si sciolgono.
        knee, heel = step(54, 36, x - 0.3 * (y - 217)), step(28, 20, x - 0.3 * (y - 233))
        w.put("ff1", 1 - knee).put("ff2", knee * (1 - heel)).put("ff3", knee * heel)
    else:
        w.leg(part.bones, -5.0, 3.0)


def clips():
    return rig_moves.softly(rig_cheetah_dash.clips(Four(BONES, middle=(118, 196), whip=[0.16, 0.18, 0.2, 0.22, 0.24], late=0.025), BONES, PICTURE), BONES, teme=0.55)
