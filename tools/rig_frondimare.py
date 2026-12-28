"""Ricetta di Frondimare (cavalluccio, stadio 2): il cavalluccio travestito da alga. Ogni ciuffo di fronde e' un pezzo e le sa
chiudere attorno a se'. Si sforna con python3 tools/rig_bake.py frondimare."""

import rig_moves
import rig_seahorse_disguise
from rig_core import Part, grid, smooth_shape, step
from rig_float import Float, off_ground

NAME = "cavalluccio_2"
PICTURE = "cavalluccio_2"
BLOCK = 1.0
INK = (6, 14, 4)
INK_MAX = 0.13
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
CRUMBS = 6
MINT, BLUE, BLUE_DARK = (124, 224, 168), (44, 98, 176), (18, 60, 122)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (146, 222), (136, 204)),
    ("trunk", "body", (118, 198), (112, 134)),
    ("head", "trunk", (118, 116), (78, 92)),
    ("snout", "head", (82, 106), (58, 112)),
    ("tuft_far", "head", (90, 62), (92, 8)), ("tuft_near", "head", (118, 64), (134, 12)),
    ("fin", "head", (136, 72), (164, 66)),
    ("look", "head", (111, 92), (111, 84)),
    ("lid_near", "head", (112, 76), (112, 106)),
    ("chest1", "trunk", (104, 124), (78, 136)), ("chest2", "trunk", (90, 182), (70, 152)),
    ("back", "trunk", (128, 184), (150, 116)),
    ("c1", "body", (124, 198), (146, 212)), ("c2", "c1", (146, 212), (174, 200)), ("c3", "c2", (174, 200), (166, 176)), ("c4", "c3", (166, 176), (154, 188)),
    ("leaf_r", "c3", (176, 206), (180, 144)), ("leaf_m", "c1", (144, 218), (143, 252)), ("leaf_s", "c2", (164, 216), (167, 236)), ("leaf_l", "body", (128, 220), (94, 210)),
]
LOOSE = [("tuft_far", 0.25, 120.0, 8.0), ("tuft_near", 0.3, 110.0, 8.0), ("back", 0.2, 120.0, 8.0), ("leaf_r", 0.3, 100.0, 8.0), ("leaf_m", 0.3, 100.0, 8.0), ("leaf_l", 0.3, 100.0, 8.0), ("chest1", 0.2, 120.0, 8.0), ("chest2", 0.2, 120.0, 8.0)]

TUFT_FAR = [(56, 42), (76, 42), (76, 36), (78, 19), (86, 19), (86, 9), (94, 1), (104, 3), (105, 20), (107, 26), (104, 31), (105, 36), (102, 46), (101, 62), (92, 63), (82, 66), (76, 72), (68, 70), (64, 62), (56, 56)]
TUFT_NEAR = [(101, 62), (102, 46), (105, 36), (104, 31), (107, 25), (112, 25), (112, 19), (120, 14), (124, 9), (130, 5), (139, 7), (139, 24), (150, 21), (152, 30), (158, 36), (155, 44), (152, 49), (140, 49), (133, 51), (132, 58), (137, 62), (128, 66), (119, 71), (109, 71), (108, 65)]
FIN = [(132, 51), (140, 49), (152, 49), (157, 48), (157, 60), (170, 61), (169, 72), (160, 74), (165, 94), (150, 94), (140, 95), (139, 78), (130, 74), (129, 65), (137, 62)]
HEAD = [(76, 72), (82, 66), (92, 63), (101, 62), (108, 65), (109, 71), (119, 71), (128, 66), (129, 65), (130, 74), (139, 78), (140, 95), (142, 104), (134, 108), (132, 118), (125, 112), (118, 117), (108, 118), (104, 121), (88, 121), (82, 128), (70, 130), (58, 122), (54, 112), (54, 101), (60, 95), (62, 80), (64, 72)]
CHEST_TOP = [(74, 128.2), (82.4, 128.2), (83, 123), (86, 121.5), (106, 121), (106, 132), (98, 138), (94, 144), (90, 151), (88, 158), (85, 155), (82, 151.5), (78, 149.5), (77, 146), (74, 146), (73, 138)]
CHEST_LOW = [(65, 146), (77, 146), (78, 149.5), (82, 151.5), (85, 154), (89, 152.5), (88, 156), (86, 159), (86, 170), (90, 178), (93, 187), (79, 188), (76, 181), (66, 178)]
BACK = [(134, 108), (138, 102), (153, 102), (153, 113), (158, 113), (158, 134), (154, 135), (155, 157), (148, 159), (145.2, 173), (145.2, 183), (140.5, 184), (140.5, 194), (135, 193.5), (133.5, 189.5), (122, 189), (118, 180), (112, 176), (110, 166), (112, 160), (118, 150), (116, 142), (113, 134), (122, 134), (124, 122), (130, 118)]
LEAF_R = [(151, 171), (151, 158), (155, 139), (166, 139), (167, 131), (177, 131), (178, 141), (187, 141), (187, 158), (199, 158), (199, 168), (195, 176), (201, 178), (201, 208), (194, 214), (188, 223), (176, 221), (170, 219), (168, 212), (174, 200), (178, 186), (180, 178), (174, 172), (164, 168)]
LEAF_M = [(133, 222), (134, 216), (150, 216), (154, 223), (156, 232), (154, 247), (149, 256), (137, 256), (133, 246), (125, 241), (127, 230)]
LEAF_S = [(154, 222), (160, 219), (170, 216), (176, 219), (175, 230), (169, 240), (160, 238), (156, 232)]
LEAF_L = [(86, 205), (98, 199), (112, 200), (118, 205), (124, 212), (130, 217), (134, 222), (131, 232), (124, 234), (118, 229), (106, 230), (93, 223), (95, 215)]
IRIS = [(103, 85), (107, 84), (107, 82), (117, 82), (117, 85), (119, 86), (119, 99), (117, 101), (106, 101), (103, 98)]

CURL = [(145.2, 183), (145.2, 173), (151, 169), (153, 166), (190, 166), (190, 193), (168, 193), (166, 197), (160, 200), (152, 200), (146, 197.5), (142.5, 192)]
TAIL = [(110, 190), (124, 190), (133.5, 189.5), (135, 193.5), (140.5, 194), (142.5, 192), (146, 197.5), (152, 200), (160, 200), (166, 197), (168, 193), (190, 193), (190, 230), (110, 230)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    leaf = lambda c: (c[..., 2] < c[..., 1] * 0.45) & (c[..., 0] > c[..., 1] * 0.4)
    blue = lambda c: c[..., 2] > c[..., 1] * 1.3
    def frond(name, shape, root, bones=None):
        part = new(name, bones or [name]).reach(smooth_shape(root), like=leaf, grow=0.0 if name == "chest" else 3.0 if name == "chest_low" else 6.0)
        # Le due davanti si tengono anche il nero e il grigio del loro bordo, senza la pelle chiara della pancia.
        dark = lambda c: leaf(c) | (c.max(-1) < INK_MAX) | (c.max(-1) - c.min(-1) < 0.06)
        return part.take_like(src, shape, dark if name in ("chest", "chest_low") else leaf)
    fin = new("fin", ["fin"]).reach(smooth_shape([(118, 74), (124, 60), (140, 58), (146, 74), (140, 86), (126, 88)]))
    fin.take(src, FIN)
    # Le due foglie davanti sono due pezzi, ognuna col suo bordo: aprendosi non si stirano una con l'altra.
    chest_low = frond("chest_low", CHEST_LOW, [(82, 182), (84, 160), (92, 150), (110, 152), (112, 172), (106, 186), (94, 189)], ["chest2"])
    chest = frond("chest", CHEST_TOP, [(88, 154), (90, 142), (100, 126), (114, 124), (116, 146), (106, 158), (94, 158)], ["chest1"])
    chest_low.exact = chest.exact = True      # il nero sotto il mento resta alla testa
    right = frond("leaf_r", LEAF_R, [(168, 214), (164, 200), (170, 186), (182, 186), (186, 206), (180, 218)])
    right.reach(smooth_shape([(156, 178), (164, 170), (180, 172), (186, 186), (180, 206), (166, 200)]))      # dietro il ricciolo: stringendosi non lascia un vuoto
    middle = frond("leaf_m", LEAF_M, [(132, 224), (134, 210), (144, 204), (154, 210), (156, 226), (144, 232)])
    small = frond("leaf_s", LEAF_S, [(154, 224), (156, 210), (166, 206), (176, 212), (174, 226), (164, 230)])
    left = frond("leaf_l", LEAF_L, [(116, 224), (118, 208), (130, 202), (140, 210), (138, 224), (128, 230)])
    head = new("head", ["head", "snout"]).reach(smooth_shape([(76, 74), (80, 58), (96, 50), (116, 54), (130, 60), (134, 76), (110, 84)]), like=blue)
    head.take(src, HEAD)
    head.fill([(102, 80), (120, 80), (120, 102), (102, 102)], MINT)
    back = frond("back", BACK, [(118, 186), (116, 170), (126, 160), (138, 166), (140, 184), (130, 194)])
    far = frond("tuft_far", TUFT_FAR, [(74, 66), (78, 54), (92, 50), (102, 58), (98, 68), (84, 72)])
    near = frond("tuft_near", TUFT_NEAR, [(104, 68), (106, 54), (122, 50), (134, 56), (132, 68), (116, 74)])
    head.take_rest(src, [(50, 55), (145, 55), (145, 104), (110, 116), (50, 116)], [head, fin, far, near, back])
    back.reach(ink_reach=10.0)
    parts = [fin, chest, chest_low, right, middle, small, left]
    # Il ricciolo e' un pezzo e la coda un altro: nel disegno si toccano, e srotolandosi il nero in mezzo si stirerebbe in tante punte.
    curl = new("curl", ["c3", "c4"]).reach(smooth_shape([(158, 192), (176, 184), (182, 194), (179, 207), (168, 213), (157, 209)]), like=blue, grow=0.0)
    curl.take_rest(src, CURL, parts + [head, back])
    curl.exact = True
    tail = new("tail", ["trunk", "c1", "c2", "c3"]).reach(smooth_shape([(108, 198), (103, 188), (109, 177), (121, 172), (133, 177), (138, 190), (133, 202), (122, 206)]), like=blue, grow=0.0)
    tail.take_rest(src, TAIL, parts + [head, back, curl])
    tail.exact = True
    # L'ultima riga verde della pancia va con la pancia: sulla coda, quando si piega, restava una lineetta in vita.
    xx, yy = grid()
    belly = (yy < 194) & (xx > 106) & (xx < 126.5) & (tail.real[..., 1] > tail.real[..., 2])
    tail.real[belly, 3] = 0.0
    body = new("body", ["trunk"]).reach(smooth_shape([(104, 134), (104, 106), (118, 92), (132, 102), (134, 124), (124, 140)]), smooth_shape([(112, 184), (108, 160), (112, 136), (124, 126), (136, 134), (138, 160), (134, 184), (124, 192)]), like=blue)
    body.take_rest(src, [(84, 122), (108, 112), (126, 106), (134, 112), (150, 120), (150, 178), (134, 186), (133, 200), (100, 200), (84, 180)], parts + [head, back, far, near, tail, curl])
    iris = new("iris", ["look"]).reach(keeps=True, outlined=False)
    iris.take(src, IRIS)
    lid = new("lid_near", ["lid_near"])
    lid.fill([(96, 79), (103, 73), (121, 73), (128, 79), (128, 100), (121, 106), (103, 106), (96, 100)], BLUE)
    lid.fill([(96, 95), (128, 95), (128, 100), (121, 106.5), (103, 106.5), (96, 100)], BLUE_DARK)
    lid.stroke([(100, 101), (106, 104.5), (119, 104.5), (125, 101)], 2.0)
    return parts + [curl, tail, body, back, head, iris, lid, far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        tip = step(88, 72, x) * step(90, 102, y)
        w.put("snout", tip).put("head", 1 - tip)
    elif part.name == "tail":
        root = (1 - step(186, 204, y)) * (1 - step(135.5, 139.5, x))
        w.chain(["c1", "c2", "c3"], 3.0, 1 - root)
        w.put("trunk", root)
    elif part.name == "curl":
        w.chain(part.bones, 3.0)


def clips():
    made = rig_seahorse_disguise.clips(Float(BONES, hip=(146, 222), shoulder=(146, 222), middle=(130, 140)))
    return off_ground(made, BONES, PICTURE, extra=[((143, 253), "leaf_m"), ((90, 208), "leaf_l"), ((168, 238), "leaf_s"), ((160, 222), "c2"), ((190, 220), "leaf_r"), ((157, 116), "back"), ((165, 94), "fin")])
