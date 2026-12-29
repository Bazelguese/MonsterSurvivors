"""Ricetta del pesce palla, stadio 1: il pesciolino tondo cogli aculei morbidi e la coda a ventaglio grande quanto lui.
Ogni aculeo e' un pezzo; gli occhi si spalancano, la bocca a bacio si apre in una O. Si sforna con python3 tools/rig_bake.py pescepalla_1."""

import numpy as np

import rig_moves
import rig_puffer_shy
from rig_core import Part, ellipse, smooth_shape, step, wipe
from rig_dots import sweep
from rig_float import Float
from rig_spines import Coat, Spine, above_ground, blend, crust, snug, swell, wedge

NAME = "pescepalla_1"
PICTURE = "pescepalla_1"
CRUMBS = 6
BLOCK = 1.0
INK = (1, 16, 22)
FLOATS = True
SKIN, DEEP, THROAT, BELLY = (77, 142, 204), (27, 73, 124), (3, 30, 58), (103, 128, 183)
ROLES = rig_moves.ROLES
LEGS = []
CENTER = (100, 160)

SPINES = [
    Spine("a1", "snout", (45, 110), (46, 94), [(35, 110), (36, 92), (43, 88), (51, 90), (54, 98), (50, 103), (48, 112), (43, 114)]),
    Spine("a2", "body", (65, 103), (72, 79), [(57, 107), (58, 97), (62, 87), (66, 76), (72, 73), (80, 76), (81.5, 84), (77, 92), (75, 98), (72, 101), (66, 104)]),
    Spine("a5", "body", (71, 114), (76, 103), [(64, 113), (69, 105), (73, 101), (77, 100), (79, 104), (77, 112), (73, 114), (71, 119), (68, 121), (67, 116)]),
    Spine("a4", "body", (106, 96), (121, 80), [(98, 97), (99, 88), (104, 84), (111, 76), (119, 72), (127, 73), (129.5, 80), (126, 87), (121, 92), (117, 94), (116, 99), (108, 100), (100, 98)]),
    Spine("a6", "body", (105, 112), (121, 100), [(95, 117), (98, 109), (108, 102), (117, 98), (122, 97.5), (125, 100), (122, 106), (118, 112), (115, 119), (111, 117), (103, 117)]),
    Spine("a7", "body", (138, 113), (157, 110), [(132, 113), (140, 108.5), (150, 107.5), (158, 107.5), (160.5, 110), (158, 115), (154, 119), (150, 121), (142, 119), (135, 116)]),
    Spine("a8", "body", (137, 146), (155, 150), [(131, 142), (133, 138), (139, 139), (142, 142), (147, 143), (154, 145), (158.5, 149), (156, 154), (149, 156), (140, 154), (133, 152), (137, 147)]),
    Spine("a9", "body", (166, 162), (183, 169), [(159, 157), (166, 154), (172, 156), (175, 158), (181, 158.5), (187, 162), (190, 169), (188, 176), (182, 180), (176, 178), (172, 175), (169, 172), (164, 167)]),
    Spine("a20", "belly", (143, 213), (152, 221), [(136, 217), (141, 211), (149, 212), (153, 214), (156, 218), (156, 222), (153, 225.5), (147, 224), (142, 221)]),
    Spine("a18", "belly", (111, 225), (116, 235), [(103, 226), (108, 223), (116, 222), (118, 227), (121, 231), (122.5, 235), (118, 241), (110, 241), (104, 235)]),
    Spine("a13", "belly", (105, 208), (114, 221), [(98, 208), (103, 204), (108, 203), (112, 206), (112, 212), (116, 218), (117, 222), (113, 224), (106, 221), (101, 215)]),
    Spine("a11", "body", (102, 180), (112, 193), [(95, 177), (100, 175), (105, 177), (108, 181), (113, 187), (116, 192), (114, 196.5), (109, 195), (103, 190), (99, 186)]),
    Spine("a14", "belly", (70, 216), (74, 233), [(63, 213), (68, 212), (73, 214), (77, 218), (79, 222), (80.5, 228), (81.5, 234), (79, 240), (71, 241), (65, 236), (62, 227), (61, 220)]),
    Spine("a12", "belly", (62, 191), (66, 203), [(56, 190), (60, 187), (64, 188), (66, 194), (68, 191), (69, 193), (68.5, 203), (66, 206), (61, 204), (57, 197)]),
    Spine("a15", "belly", (44, 205), (46, 217), [(40, 200), (44, 202), (48, 208), (50, 211), (51, 217), (52, 221), (46, 224), (37, 223), (33, 216), (35, 204)]),
    Spine("a16", "snout", (31, 186), (30, 195), [(29, 183), (33, 182), (36, 186), (35, 192), (34, 200), (27, 202), (21, 198), (21, 187), (26, 186)]),
]
INSIDE = ("a5", "a6", "a7", "a8", "a11", "a12", "a13")      # quelli in mezzo al corpo: davanti a tutto

BONES = [
    ("body", None, CENTER, (100, 100)),
    ("snout", "body", (68, 158), (34, 156)), ("belly", "body", (98, 186), (98, 232)),
    ("mouth", "snout", (62, 157), (36, 157)), ("lid_gape", "mouth", (53, 157), (53, 168)),
    ("eye_near", "body", (100.5, 146.5), (100.5, 128)), ("glint", "eye_near", (94, 140), (94, 132)), ("lid_near", "eye_near", (100.5, 125.5), (100.5, 167.5)),
    ("eye_far", "snout", (34, 131), (34, 116)), ("glint_far", "eye_far", (32, 125), (32, 119)), ("lid_far", "eye_far", (35, 113.5), (31, 149)),
    ("fin", "body", (131, 176), (166, 189)), ("finfar", "snout", (28, 171), (5, 170)),
    ("low1", "body", (166, 195), (195, 210)), ("low2", "belly", (137, 226), (156, 248)), ("dors", "body", (142, 101), (152, 72)),
    ("tail1", "body", (164, 142), (186, 135)), ("tail2", "tail1", (186, 135), (244, 128)), ("up", "tail2", (190, 128), (206, 56)), ("low", "tail2", (190, 141), (228, 172)),
] + [s.bone() for s in SPINES]
LOOSE = [("up", 0.22, 120.0, 9.0), ("low", 0.22, 110.0, 9.0), ("dors", 0.25, 150.0, 10.0), ("low1", 0.3, 120.0, 9.0), ("low2", 0.3, 110.0, 9.0), ("finfar", 0.25, 130.0, 9.0), ("belly", 0.12, 160.0, 9.0)]

# Il contorno del corpo da solo, anche dove aculei, occhio e pinne lo coprono.
BALL = smooth_shape([(23, 150), (24, 168), (27, 185), (35, 203), (48, 218), (62, 228), (80, 233), (100, 235), (120, 231), (138, 222.5), (152, 214), (163, 205), (170, 190), (174.5, 172), (175.5, 152), (171.5, 134), (163, 120),
                     (150, 107), (134, 97), (118, 90), (100, 84), (80, 84), (62, 92), (48, 102), (38, 112), (28, 125), (24, 138)])
# I bernoccoli troppo piccoli per avere un osso: restano al corpo.
BUMPS = [[(88, 74), (104, 74), (104, 90), (88, 90)], [(19, 150), (30, 150), (30, 164), (19, 164)], [(90, 228), (103, 228), (103, 242), (90, 242)], [(156, 192), (174, 192), (174, 211), (156, 211)]]
EYE_FAR = [(20, 140), (22, 124), (30, 114), (40, 112.5), (44.5, 116), (44.5, 126), (41.5, 137), (37, 146), (33, 149.3), (27, 148)]
MOUTH = [(34, 157), (34, 150), (38, 145), (46, 141), (56, 140.5), (65, 143), (72, 148), (77, 156), (77.5, 165), (74, 171), (66, 174), (60, 172.5), (54, 169), (47, 168), (40, 165), (36, 161)]
TAIL = [(166, 125), (170, 120.8), (174, 116), (176, 110), (179, 100), (180, 60), (184, 36), (256, 36), (256, 186), (215, 186), (190, 160), (180, 162), (175.5, 158), (175, 150), (173, 142), (170, 132)]
BACK = [(130, 93), (128.5, 87), (132, 77), (140, 69.5), (150, 64), (158, 64), (163, 70), (161, 84), (164, 86), (169, 92), (168, 102), (165, 108), (160, 110), (153, 107.5), (146, 103.3), (136, 97.7), (129, 94.5)]
LOW1 = [(164, 188), (169, 182), (178, 179), (190, 183), (199, 194), (203, 206), (202, 220), (196, 225), (180, 225), (168, 221), (160, 213), (157, 209), (160, 207.5), (168, 208.5), (171, 205), (168, 198)]
LOW2 = [(126, 236), (126.5, 230), (130, 226), (137, 220.5), (146, 224), (153, 225.5), (156, 221), (162, 220), (168, 230), (169, 244), (162, 254), (150, 256), (138, 252), (129, 243)]
FIN_FAR = [(0, 172), (2, 163), (14, 157), (24, 157), (28, 163), (29, 172), (31, 183), (24, 188), (10, 186), (0, 180)]
FIN = [(126, 178), (128, 172), (138, 169), (150, 170), (160, 177), (168, 185), (169, 190), (164, 196), (150, 202), (140, 204), (134, 200), (129, 190)]

# I punti che possono toccare terra, ognuno col suo osso.
EDGE = [((s.tip[0], s.tip[1]), s.name) for s in SPINES if s.name not in INSIDE] + [((192, 42), "up"), ((184, 37), "up"), ((226, 62), "up"), ((249, 110), "up"), ((250, 150), "low"), ((226, 180), "low"), ((200, 212), "low1"), ((160, 252), "low2"), ((4, 170), "finfar"),
        ((158, 66), "dors"), ((96, 235), "belly"), ((60, 228), "belly"), ((130, 228), "belly"), ((100, 84), "body"), ((70, 86), "body"), ((130, 96), "body"), ((174, 150), "body"), ((165, 195), "body"), ((24, 140), "snout"), ((30, 185), "snout"), ((38, 112), "snout"), ((22, 135), "eye_far")]


def build_parts(src):
    wipe(src, [(154, 208), (168, 208), (168, 221), (154, 221)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    own = lambda name, bones, shape: new(name, bones).reach(keeps=True, grow=0.0, outlined=False).take(src, shape)
    tail = new("tail", ["tail1", "tail2", "up", "low"]).reach(smooth_shape([(150, 137), (162, 130), (174, 126), (178, 130), (178, 154), (164, 156), (150, 150)]), keeps=True, line=2.2, shade=0.9).take(src, TAIL)
    back = new("dors", ["dors"]).reach(smooth_shape([(128, 96), (138, 91), (152, 100), (151, 111), (143, 109), (133, 104)]), keeps=True, line=3.0).take(src, BACK)
    low1 = new("low1", ["low1"]).reach(smooth_shape([(152, 196), (164, 184), (176, 186), (176, 206), (164, 214), (154, 208)]), keeps=True, line=5.0).take(src, LOW1)
    low2 = new("low2", ["low2"]).reach(smooth_shape([(122, 222), (132, 210), (150, 212), (158, 224), (146, 232), (130, 234)]), keeps=True, line=5.0).take(src, LOW2)
    far = new("finfar", ["finfar"]).reach(smooth_shape([(16, 162), (30, 158), (42, 164), (42, 180), (30, 186), (18, 182)]), keeps=True, line=5.0).take(src, FIN_FAR)
    spines = {s.name: own(s.name, [s.name], s.shape) for s in SPINES}
    for part in spines.values():
        part.bones = ["body", part.name]
    eye_far = own("eye_far", ["eye_far"], EYE_FAR)
    eye = own("eye_near", ["eye_near"], ellipse(100.6, 146.4, 20.6, 20.6))
    eye.fill(ellipse(94, 140, 11, 11), (27, 58, 91))
    eye_far.fill(ellipse(32, 125, 8, 9), (27, 58, 91))
    glint = own("glint", ["glint"], ellipse(93.3, 140, 8.6, 8.6))
    glint_far = own("glint_far", ["glint_far"], [(27, 131), (27, 126), (31, 119.5), (36, 118.6), (38, 122), (37, 127), (33, 130.5), (29, 131.5)])
    mouth = own("mouth", ["mouth"], MOUTH)
    gape = new("lid_gape", ["lid_gape"])
    gape.fill(ellipse(53, 157, 13.5, 13.0), INK).fill(ellipse(53, 157.4, 10.5, 10.0), THROAT).fill(ellipse(53, 162.5, 7.0, 4.0), (62, 84, 142))
    fin = own("fin", ["fin"], FIN)
    lid = new("lid_near", ["lid_near"])
    lid.fill(ellipse(100.5, 146.5, 21.2, 21.2), SKIN).stroke([(81, 155.6), (92, 154.6), (109, 154.8), (120, 156.4)], 3.2)
    lid_far = new("lid_far", ["lid_far"])
    lid_far.fill(EYE_FAR, INK).fill([(27, 140), (28, 127), (33, 119.5), (40, 117), (42.5, 119), (42, 127), (39, 136), (35, 144), (32, 146), (28, 145)], SKIN).stroke([(27, 136.5), (34, 135.4), (41, 135.8)], 2.8)
    front = [spines[n] for n in INSIDE]
    edge = [p for n, p in spines.items() if n not in INSIDE]
    body = new("body", ["body", "snout", "belly"]).reach(BALL, grow=0.0, line=5.0, shade=1.0)
    for name in ("a13", "a14", "a15", "a18", "a20"):
        body.fill(next(s.shape for s in SPINES if s.name == name), BELLY)
    body.fill([(p[0], max(p[1], 185.5)) for p in FIN], BELLY).fill([(p[0], min(p[1], 185.5)) for p in FIN], DEEP)
    others = [tail, back, low1, low2, far, eye_far, eye, mouth, fin] + front + edge
    crust(src, others, [BALL] + BUMPS, near=0.0)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], others)
    parts = [tail, back, far, low2, low1, body] + edge + [eye_far, glint_far, lid_far, mouth, gape, eye, glint, lid] + front + [fin]
    sweep(src, parts)
    return parts


def skin(x, y):
    """Quanto la pelle segue il muso, la pancia e il resto."""
    snout = 0.9 * step(84, 44, x) * step(206, 170, y)
    belly = 0.9 * step(176, 222, y) * (1 - snout)
    return {"snout": snout, "belly": belly, "body": 1 - snout - belly}


def weigh(part, w):
    spine = next((s for s in SPINES if s.name == part.name), None)
    if spine:
        blend(w, spine, skin(w.x, w.y))
    elif part.name == "body":
        for bone, much in skin(w.x, w.y).items():
            w.put(bone, much)
    else:
        # Il ventaglio: la radice e' rigida; il resto si apre e si chiude a raggiera, tanto piu' quanto un raggio e' lontano dal mezzo.
        far = np.hypot(w.x - 184, w.y - 136)
        root = np.where(w.x < 184, step(36, 22, far) * step(188, 178, w.x), 0.4 * step(12, 3, far))
        out = (1 - root) * step(6, 20, far)
        high, down = wedge(w.x, w.y, (184, 136), 4, 82), wedge(w.x, w.y, (184, 136), -4, -46)
        w.put("tail1", root).put("up", out * high).put("low", out * down).put("tail2", (1 - root) - out * (high + down))


def clips():
    made = rig_puffer_shy.clips(Float(BONES, hip=(166, 160), shoulder=(48, 170), middle=(100, 160), whip=[0.5, 0.8], late=0.035), Coat(SPINES, CENTER))
    snug(made, "lid_near", "eye_near", 21.0, 29.5, 20.0)
    snug(made, "lid_far", "eye_far", 18.0, 22.5, 8.0, 0.42)
    return above_ground(swell(made, ["snout", "belly"]), BONES, EDGE, lying=9.0)
