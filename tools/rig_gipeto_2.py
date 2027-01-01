"""Ricetta del gipeto, stadio 2: un avvoltoio ragazzo che si crede un re. Il collare e' fatto di costole, ognuna un pezzo a parte e rigido, che
balla per conto suo; anche le due ossa della spalla, quella fra i capelli e l'anello alla caviglia. Il collo nudo e' un pezzo solo con la
testa, e scende dietro le costole: puo' rientrare nel collare senza lasciare buchi. Si sforna con python3 tools/rig_bake.py gipeto_2."""

import numpy as np

import rig_cut
import rig_dots
import rig_moves
import rig_vulture_king
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four
from rig_vulture import feathers

NAME = "gipeto_2"
PICTURE = "gipeto_2"
BLOCK = 2.7
INK = (4, 4, 8)
INK_MAX = 0.09
INK_REACH = 5.0
SPUR = 8.0
CRUMBS = 5
SLATE, SLATE_DARK, CHAR, CHAR_DARK = (70, 82, 97), (48, 57, 69), (38, 35, 44), (28, 26, 33)
PINK, RED, RED_DARK, WINE = (240, 192, 214), (198, 92, 120), (138, 52, 74), (84, 22, 40)
ROLES = rig_moves.ROLES

NEAR_FEATHERS = [("wna", (204, 112), (247, 172)), ("wnb", (202, 137), (246, 204)), ("wnc", (188, 148), (238, 228))]
FAR_FEATHERS = [("wfa", (32, 122), (26, 225)), ("wfb", (47, 140), (55, 206)), ("wfc", (63, 146), (71, 199)), ("wfd", (80, 144), (84, 184))]
RIBS = [("rib1", (89, 77), (66, 91)), ("rib2", (88, 83), (82, 113)), ("rib3", (98, 84), (97, 120)), ("rib4", (107, 83), (114, 120)), ("rib5", (118, 77), (129, 110)), ("rib6", (124, 70), (147, 89))]
BONES = [
    ("body", None, (132, 172), (124, 130)),
    ("chest", "body", (128, 140), (114, 96)),
    ("neck", "chest", (106, 88), (99, 62)),
    ("neck2", "neck", (99, 62), (92, 36)),
    ("head", "neck2", (90, 34), (50, 28)),
    ("jaw", "head", (58, 50), (36, 56)),
    ("hair", "head", (88, 20), (84, 0)),
    ("beard", "head", (68, 46), (70, 66)),
    ("bone_hair", "head", (101, 27), (123, 24)),
    ("lid", "head", (72, 25), (72, 45)),
    *[(name, "chest", a, b) for name, a, b in RIBS],
    ("shoulder2", "chest", (132, 69), (144, 58)),
    ("shoulder1", "chest", (148, 74), (188, 80)),
    ("wn1", "chest", (142, 92), (172, 118)), ("wn2", "wn1", (172, 118), (204, 136)),
    *[(name, "wn2", a, b) for name, a, b in NEAR_FEATHERS],
    ("wf1", "chest", (98, 122), (66, 116)), ("wf2", "wf1", (66, 116), (38, 94)),
    *[(name, "wf2", a, b) for name, a, b in FAR_FEATHERS],
    ("tail1", "body", (166, 166), (186, 200)),
    ("hn1", "body", (149, 160), (158, 191)), ("hn2", "hn1", (158, 191), (158, 224)), ("hn3", "hn2", (158, 224), (130, 243)),
    ("anklet", "hn2", (158, 211), (178, 211)),
    ("hf1", "body", (110, 164), (117, 192)), ("hf2", "hf1", (117, 192), (98, 219)), ("hf3", "hf2", (98, 219), (66, 243)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(name, 0.12, 150.0, 11.0) for name, *_ in NEAR_FEATHERS + FAR_FEATHERS] + [(name, 0.14, 260.0 - 12 * k, 9.0) for k, (name, *_) in enumerate(RIBS)] \
    + [("shoulder1", 0.08, 240.0, 11.0), ("shoulder2", 0.12, 260.0, 10.0), ("bone_hair", 0.2, 230.0, 9.0), ("hair", 0.2, 170.0, 10.0), ("beard", 0.25, 160.0, 9.0), ("anklet", 0.2, 220.0, 8.0), ("tail1", 0.12, 170.0, 12.0)]

BONE_HAIR = [(99.6, 24), (105, 22), (107, 16.4), (109, 12), (122, 12), (126, 26), (126, 34.6), (118, 38), (109, 38), (104, 33.6), (99.6, 32)]
JAW = [(34, 54), (37, 53), (42, 50.6), (57.4, 50.6), (57.4, 57.6), (52, 62), (44, 60), (34, 60)]
HEAD = [(16, 72), (16, 38), (50, 0), (112, 0), (112, 16), (106, 20), (100, 30), (103.4, 40), (102.4, 50), (103.6, 57), (107.4, 60.6), (111, 64), (110.6, 71), (107, 74.4), (91, 74.4), (89, 72), (84, 70), (78, 68), (60, 68), (40, 64)]
RIB = {
    "rib1": [(60, 95), (60, 84), (76, 72), (90, 72.4), (90, 80.4), (83, 80.4), (76.4, 87), (75.6, 95)],
    "rib2": [(75.6, 95), (76.4, 88), (81, 80.4), (92, 80.4), (92, 90), (88.6, 100), (88.6, 114), (86, 116), (80, 114), (75, 109)],
    "rib3": [(89, 108), (89, 98), (92, 90), (92, 82), (103.6, 82), (103.6, 92), (102.6, 100), (102.6, 122.6), (95, 122.6), (91, 114)],
    "rib4": [(104, 81.4), (112, 81.4), (119, 88), (120.4, 100), (120.4, 122.6), (109, 122.6), (109, 108), (106.4, 96), (103.6, 92)],
    "rib5": [(112.6, 82), (114.6, 74.6), (123, 74.6), (127, 82), (129.6, 90), (129.6, 103), (132, 105), (132, 112.4), (126, 112.4), (121, 99), (118.8, 89), (113, 85)],
    "rib6": [(120.6, 76), (121.4, 67), (131, 66.6), (142.6, 72), (147, 80), (148.4, 91.4), (142, 91.4), (133, 85), (126, 81), (122.6, 76)],
}
SHOULDER2 = [(129, 68), (129.6, 57), (144.6, 55), (146, 72), (140, 72.4)]
SHOULDER1 = [(144.4, 60), (147, 54), (160, 56), (194, 72), (194, 86), (184, 87.6), (170, 85.6), (156, 87), (153, 93.6), (148, 93.6), (146.6, 80)]
WING_NEAR = [(129, 88), (147, 88), (156, 84), (188, 84), (256, 150), (256, 242), (232, 238), (194, 192), (180, 166), (170, 157), (160, 146), (148, 131), (138, 117), (131, 110), (129, 104)]
WING_FAR = [(0, 80), (62, 84), (74, 110), (80, 111), (87, 112), (87, 132), (91, 138), (91, 188), (74, 214), (0, 236)]
TAIL_AT = [(165, 184), (168, 166), (173, 159), (182, 164), (198, 186), (198, 208), (180, 212), (165, 204)]
LEG = [(136, 163), (138, 148), (146, 140), (153, 147), (160, 152), (163, 160), (163, 170), (167, 180), (164, 190), (165, 203), (182, 206), (182, 224), (200, 230), (200, 256), (118, 256), (118, 228), (142, 222), (140, 210), (128, 204), (125, 182), (132, 178), (135, 172)]
LEG_FAR = [(91.4, 155), (95, 150), (100, 150), (103, 158), (108, 162), (113, 168.6), (120.6, 168.6), (122, 176), (125, 182), (124, 198), (118, 208), (112, 220), (124, 222), (124, 236), (90, 250), (40, 250), (40, 224), (76, 204), (104, 204), (104, 196), (91.4, 182)]
ANKLET = [(143, 204.6), (181, 204.6), (181, 216), (170, 219), (150, 219), (143, 217)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.4, grow=0.0)
    tufts = lambda part, places, light, dark: [part.fill([(x - 7, y - 6), (x + 6, y - 5), (x + 8, y + 4), (x + 4, y + 2), (x + 1, y + 9), (x - 2, y + 3), (x - 7, y + 5)], light if (x + y) % 3 else dark) for x, y in places]
    bone_hair = new("bone_hair", ["bone_hair"])
    ribs = {name: new(name, [name]) for name, *_ in RIBS}
    shoulder2, shoulder1 = new("shoulder2", ["shoulder2"]), new("shoulder1", ["shoulder1"])
    head = new("head", ["head", "neck2", "neck", "hair", "beard"])
    head.fill(smooth_shape([(92, 12), (104, 14), (110, 22), (108, 32), (98, 34), (92, 26)]), SLATE)
    head.fill(smooth_shape([(88, 68), (100, 62), (111, 68), (116, 84), (112, 102), (102, 108), (92, 102), (87, 86)]), RED_DARK)
    head.fill(smooth_shape([(97, 70), (107, 68), (109, 84), (106, 98), (99, 98), (96, 84)]), RED)
    jaw = new("jaw", ["jaw", "head"]).reach(outlined=False)
    jaw.fill(smooth_shape([(38, 54), (42, 47), (52, 44), (62, 45), (64, 52), (54, 56)]), WINE)
    wing_near = new("wing_near", ["wn1", "wn2"] + [f[0] for f in NEAR_FEATHERS])
    wing_near.fill(smooth_shape([(132, 96), (136, 80), (150, 72), (170, 74), (184, 86), (178, 98), (150, 100)]), SLATE_DARK)
    wing_far = new("wing_far", ["wf1", "wf2"] + [f[0] for f in FAR_FEATHERS])
    wing_far.fill(smooth_shape([(78, 116), (92, 110), (108, 114), (114, 130), (110, 150), (98, 164), (86, 168), (80, 150)]), CHAR)
    body = new("body", ["body", "chest"])
    # La schiena sotto l'ala: penne scure a ciuffi, non una macchia; e il petto continua sotto le costole.
    body.fill(smooth_shape([(112, 78), (118, 62), (134, 54), (148, 62), (162, 82), (172, 108), (178, 136), (178, 160), (168, 174), (146, 160), (130, 130)]), CHAR)
    tufts(body, ((140, 78), (152, 92), (142, 100), (160, 108), (150, 116), (168, 126), (156, 134), (170, 146), (160, 154)), SLATE_DARK, CHAR_DARK)
    body.fill(smooth_shape([(90, 128), (90, 104), (96, 92), (108, 86), (122, 90), (134, 104), (138, 124), (120, 132)]), PINK)
    body.fill(smooth_shape([(86, 92), (92, 78), (104, 74), (122, 74), (130, 86), (128, 98), (122, 92), (116, 102), (110, 92), (104, 102), (98, 92), (92, 104)]), CHAR)
    # Il pelo del collare continua dietro il collo: se il collo si allunga o si piega, sotto non resta un buco.
    body.fill(smooth_shape([(88, 82), (89, 70), (93, 60), (100, 55), (108, 54), (118, 60), (120, 74), (112, 84), (98, 86)]), CHAR)
    tufts(body, ((97, 66), (107, 62), (103, 75), (113, 72)), SLATE_DARK, CHAR_DARK)
    body.fill(smooth_shape([(130, 160), (138, 144), (152, 142), (164, 156), (168, 176), (160, 188), (140, 186), (130, 176)]), CHAR)
    tail = new("tail", ["tail1", "body"])
    tail.fill(smooth_shape([(156, 160), (166, 146), (180, 156), (194, 176), (196, 192), (180, 200), (164, 196)]), CHAR)
    leg = new("leg_near", ["hn1", "hn2", "hn3"])
    leg.fill(smooth_shape([(152, 222), (152, 200), (156, 192), (163, 194), (166, 206), (166, 224), (160, 228)]), RED_DARK)
    leg_far = new("leg_far", ["hf1", "hf2", "hf3"])
    leg_far.fill(smooth_shape([(94, 166), (98, 148), (112, 142), (126, 150), (131, 168), (126, 184), (112, 186)]), CHAR)
    anklet = new("anklet", ["anklet"])
    # Il petto e' rosa, le zampe rosse: chi ci sta sopra (costole, anello, cosce, ala) si prende solo il suo.
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    pink = (b - g > 0.05) & (r > 0.52) & (r - g > 0.08)
    flesh = (r - g > 0.22) & (r > 0.3)
    own = lambda points, no: (poly_mask(points) > 0.5) & ~no
    rig_cut.share(src, [(bone_hair, BONE_HAIR), *[(ribs[n], own(RIB[n], pink)) for n in ("rib6", "rib5", "rib4", "rib3", "rib2", "rib1")], (shoulder2, SHOULDER2), (shoulder1, SHOULDER1), (jaw, JAW), (head, HEAD), (wing_near, WING_NEAR), (anklet, own(ANKLET, flesh)), (leg, LEG), (body, None), (leg_far, own(LEG_FAR, pink & (np.arange(src.shape[0])[:, None] < 190 * 3))), (tail, TAIL_AT), (wing_far, own(WING_FAR, pink))],
                  INK_MAX, 4.4)
    lid = new("lid", ["lid"]).reach(outlined=False)
    lid.fill(ellipse(72, 34.4, 11.4, 9.6), RED)
    lid.stroke([(62, 37.6), (67, 38.6), (73, 38.6), (81, 36.6)], 2.8, (40, 8, 20))
    parts = [wing_far, tail, leg_far, body, leg, anklet, wing_near, jaw, head, lid, bone_hair, shoulder1, shoulder2, *[ribs[n] for n in ("rib1", "rib2", "rib3", "rib4", "rib5", "rib6")]]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("head", "jaw"):
        t = y + 1.6 * (np.minimum(x, 98) - 92)
        top, low = step(54, 36, t), step(54, 78, t)
        rest = 1.0
        if part.name == "jaw":
            w.put("jaw", step(64, 56, x)).put("head", 1 - step(64, 56, x))
            return
        hair = 0.8 * step(14, 3, y) * step(66, 76, x) * top
        beard = step(48, 58, y) * step(82, 76, x) * step(56, 60, x) * top
        w.put("hair", hair).put("beard", beard).put("head", top - hair - beard).put("neck", low * (1 - top)).put("neck2", (1 - top) * (1 - low))
    elif part.name == "body":
        down = step(130, 164, y)
        w.put("chest", 1 - down).put("body", down)
    elif part.name == "tail":
        out = step(164, 186, y + 0.4 * (x - 176))
        w.put("tail1", out).put("body", 1 - out)
    elif part.name == "wing_near":
        feathers(w, x, y, NEAR_FEATHERS, ("wn1", "wn2"), ((158, 106), (184, 124)))
    elif part.name == "wing_far":
        feathers(w, x, y, FAR_FEATHERS, ("wf1", "wf2"), ((78, 120), (52, 106)))
    elif part.name.startswith("leg"):
        w.leg(part.bones, -4.0, 3.0)
    else:
        w.chain(part.bones, 3.0)


def clips():
    return rig_moves.softly(rig_vulture_king.clips(Four(BONES, middle=(132, 168), shoulder=(120, 150)), BONES, LEGS, PICTURE), BONES, pronto=0.45)
