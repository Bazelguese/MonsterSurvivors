"""Ricetta del grillo lottatore, stadio 1: il cucciolo saltatore. Una testa tonda con due occhi enormi, un corpo corto, quattro zampette
e due zampe da salto piegate a Z col ginocchio che brucia. Si sforna con python3 tools/rig_bake.py grillo_1."""

import rig_ant
import rig_bug
import rig_cricket
import rig_cricket_spring
import rig_cut
import rig_moves
import rig_dots
from rig_core import Part, ellipse, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "grillo_1"
PICTURE = "grillo_1"
BLOCK = 3.15
INK = (18, 5, 9)
INK_MAX = 0.125
SPUR = 9.0
TIDY = True
RED, DEEP, ORANGE = (250, 66, 40), (184, 38, 24), (255, 102, 28)
CREAM, SAND = (238, 220, 192), (164, 132, 92)
BARK, LEG, SHADE = (112, 64, 58), (78, 44, 41), (54, 27, 22)
FLAME, GLOW, EMBER = (255, 246, 12), (255, 158, 0), (255, 50, 16)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (158, 214), (158, 176)),
    ("hips", "body", (164, 192), (206, 186)),
    ("chest", "body", (150, 194), (126, 184)),
    ("head", "chest", (124, 168), (76, 138)),
    ("ear_near", "head", (80, 116), (76, 68)), ("ear_near2", "ear_near", (76, 68), (98, 32)), ("ear_near3", "ear_near2", (98, 32), (129, 8)),
    ("ear_far", "head", (56, 116), (30, 86)), ("ear_far2", "ear_far", (30, 86), (36, 42)), ("ear_far3", "ear_far2", (36, 42), (61, 7)),
    ("lid_near", "head", (103, 119), (103, 152)), ("lid_far", "head", (43, 121), (43, 151)), ("lid_low_near", "head", (103, 171.6), (103, 149)), ("lid_low_far", "head", (43, 165.4), (43, 148)),
    ("fn1", "chest", (143, 197), (142, 220)), ("fn2", "fn1", (142, 220), (139, 243)), ("fn3", "fn2", (139, 243), (139, 252)),
    ("ff1", "chest", (87, 190), (78, 208)), ("ff2", "ff1", (78, 208), (70, 227)), ("ff3", "ff2", (70, 227), (66, 233)),
    ("mn1", "body", (164, 198), (168, 220)), ("mn2", "mn1", (168, 220), (174, 240)), ("mn3", "mn2", (174, 240), (176, 249)),
    ("mf1", "chest", (101, 198), (101, 214)), ("mf2", "mf1", (101, 214), (103, 229)), ("mf3", "mf2", (103, 229), (103, 236)),
    ("hn1", "hips", (184, 193), (211, 135)), ("hn2", "hn1", (211, 135), (217, 228)), ("hn3", "hn2", (217, 228), (232, 232)),
    ("hf1", "hips", (128, 188), (149, 129)), ("hf2", "hf1", (149, 129), (168, 226)), ("hf3", "hf2", (168, 226), (178, 232)),
    ("fire_n", "hn1", (211, 135), (211, 106)), ("lick_n1", "fire_n", (203, 119), (201, 97)), ("lick_n2", "fire_n", (217, 116), (217, 84)),
    ("fire_f", "hf1", (149, 129), (147, 102)), ("lick_f1", "fire_f", (139, 112), (139, 81)), ("lick_f2", "fire_f", (154, 110), (155, 91)),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("ff1", "ff2", "ff3", 1), ("mn1", "mn2", "mn3", -1), ("mf1", "mf2", "mf3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near2", 0.2, 150.0, 10.0), ("ear_near3", 0.36, 120.0, 9.0), ("ear_far2", 0.2, 150.0, 10.0), ("ear_far3", 0.36, 120.0, 9.0)]

EAR_NEAR = [(68, 0), (140, 0), (140, 20), (86, 70), (82, 72), (82, 101), (82, 104), (85, 104), (85, 120), (88.4, 120), (88.4, 123.2), (85, 123.2), (85, 126.4), (78.6, 126.4), (78.6, 120), (75.4, 120), (75.4, 107), (72, 107), (68.8, 101)]
EAR_FAR = [(10, 0), (68, 0), (68, 30), (40, 66), (40, 88), (50, 100), (54, 104), (54, 107), (60, 107), (60, 117), (62.8, 117), (62.8, 126.4), (56.4, 126.4), (56.4, 123.2), (53.2, 123.2), (53.2, 120), (46, 120), (43.6, 118), (43.6, 113), (34, 108), (10, 90)]
FLAME_NEAR = [(192, 78), (232, 78), (232, 128), (225, 131), (222, 136.2), (218.4, 136.2), (218.4, 129.8), (215, 129.8), (215, 126.6), (202.6, 126.6), (202.6, 129.8), (199.4, 129.8), (199.4, 127), (192, 127)]
FLAME_FAR = [(128, 76), (162, 76), (162, 121), (155.2, 121), (155.2, 123.2), (145.6, 123.2), (145.6, 117), (139, 117), (139, 120), (135.8, 120), (135.8, 117), (128, 117)]
HEAD = [(20, 122), (44, 118), (44, 98), (108, 98), (126.4, 108), (126.4, 113.8), (130, 113.8), (130, 117), (133, 117), (133, 120), (136, 120), (136, 126.8), (139.2, 126.8), (139.2, 129.8), (142.2, 129.8), (142.2, 158), (139.2, 158), (139.2, 164.4), (136, 164.4), (136, 167.6), (133, 167.6), (133, 170.8), (130, 170.8), (130, 174), (126.6, 174), (126.6, 177.2), (120, 177.2), (120, 180.2), (104, 180.2), (104, 183.6), (94.4, 183.6), (94.4, 186.6), (60, 186.6), (20, 160)]
THIGH = [(212.2, 120), (212.2, 155), (208.9, 155), (208.9, 170.6), (205.6, 170.6), (205.6, 179.8), (202.6, 179.8), (202.6, 189.8), (199.4, 189.8), (199.4, 196), (196.2, 196), (196.2, 202.4), (193.2, 202.4), (193.4, 205.8), (183.8, 205.8), (183.8, 209), (171, 209), (168, 205.8), (168, 183.4), (171, 183.4), (171, 174), (174.2, 174), (174.2, 164.4), (177.2, 164.4), (177.2, 154.8), (180.6, 154.8), (180.6, 148.4), (183.8, 148.4), (183.8, 145.2), (187, 145.2), (187, 138.8), (190.2, 138.8), (190.2, 135.8), (193.4, 135.8), (193.4, 132.6), (196.4, 132.6), (196.4, 120)]
SHANK_FAR = [(145.6, 121), (158, 121), (166, 136), (166, 148.2), (142, 148.2), (142, 123.2), (145.6, 123.2)]
# Le zampe si ritagliano lungo i quadretti del disegno, col loro bordo: la pancia ha la stessa riga nera.
SHANK = [(212.2, 120), (222, 120), (240, 139), (240, 240), (206, 240), (206, 221.4), (209, 221.4), (209, 156), (212.2, 156)]
KNEE_FAR = [(130, 117), (145.6, 117), (145.6, 123.2), (142, 123.2), (142, 130), (136, 128), (130, 121)]
FN = [(139.2, 196.2), (142.4, 196.2), (142.4, 193), (145.8, 193), (145.8, 196.2), (149, 196.2), (149, 199.6), (152, 199.6), (152, 237.6), (148.8, 237.6), (148.8, 256), (134, 256), (134, 243.6), (133, 243.6), (133, 234.2), (129, 234.2), (129, 218.4), (133, 218.4), (133, 205.8), (136, 205.8), (136, 199.6), (139.2, 199.6)]
MN = [(158, 193), (164.2, 193), (164.2, 196.2), (167.6, 196.2), (167.6, 199.4), (171, 199.4), (171, 209), (177.4, 209), (177.4, 221.6), (180.4, 221.6), (180.4, 231), (184, 231), (184, 240.6), (180.6, 240.6), (180.6, 256), (171, 256), (171, 247), (167.6, 247), (167.6, 240.6), (164.6, 240.6), (164.6, 237.6), (161.4, 237.6), (161.4, 231), (158, 231)]
FF = [(60, 236), (60, 215.2), (66, 215.2), (66, 208.8), (69, 208.8), (69, 202.6), (72.4, 202.6), (72.4, 199.4), (75.6, 199.4), (75.6, 196.2), (78.6, 196.2), (78.6, 193), (82, 193), (82, 186.6), (91.4, 186.6), (91.4, 209), (88.4, 209), (88.4, 221.8), (82, 221.8), (82, 228), (78.8, 228), (78.8, 236)]
MF = [(91.4, 196.4), (97, 199.4), (100.6, 202), (104, 208.8), (110, 212), (114, 214.8), (114, 228), (110.6, 228), (110.6, 234), (107.4, 234), (107.4, 240), (97.6, 240), (97.6, 231), (94.6, 231), (94.6, 218.4), (88.4, 218.4), (88.4, 209), (91.4, 209)]


def build_parts(src):
    # Granelli grigi dello sfondo rimasti fra le zampette.
    rig_cut.erase(src, [(68.8, 230.8), (76, 230.8), (76, 235), (68.8, 235)], [(87.6, 214.8), (91.8, 214.8), (91.8, 217.6), (87.6, 217.6)], [(66.4, 100.6), (69, 100.6), (69, 104), (66.4, 104)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.97, line=4.6)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ears = {side: new(f"ear_{side}", [f"ear_{side}", f"ear_{side}2", f"ear_{side}3"]) for side in ("near", "far")}
    head, body = new("head", ["head"]), new("body", ["body", "chest", "hips"])
    fn, mn, ff, mf = (leg(n) for n in ("fn", "mn", "ff", "mf"))
    thigh, shank = new("thigh_near", ["hn1"]), new("shank_near", ["hn2", "hn3"])
    thigh_far, shank_far = new("thigh_far", ["hf1"]), new("shank_far", ["hf2", "hf3"])
    fire_n, fire_f = new("fire_near", ["fire_n", "lick_n1", "lick_n2"]), new("fire_far", ["fire_f", "lick_f1", "lick_f2"])
    # Fra le due zampe vicine si vede un ritaglio di pancia tutto a puntini: diventa pancia pulita.
    rig_cut.repaint(src, [(152, 196), (158, 196), (158, 202.6), (152, 202.6)], DEEP, lambda c: c[..., 0] < 9)
    rig_cut.repaint(src, [(152, 202.6), (158, 202.6), (158, 221.4), (152, 221.4)], SAND, lambda c: c[..., 0] < 9)
    rig_cut.repaint(src, [(202.6, 205.6), (209, 205.6), (209, 211.8), (202.6, 211.8)], INK, lambda c: c.max(-1) < 0.45)
    # Antenne, zampe e fiamme si ritagliano a mano: le loro righe si confondono con quelle di testa e pancia.
    fire_n.outlined = fire_f.outlined = False
    taken = rig_cricket.carve(src, [(ears["near"], EAR_NEAR), (ears["far"], EAR_FAR), (fire_n, FLAME_NEAR), (fire_f, FLAME_FAR), (thigh, THIGH), (shank, SHANK), (head, HEAD), (fn, FN), (mn, MN), (ff, FF), (mf, MF), (thigh_far, KNEE_FAR)])
    # La fronte sotto le antenne.
    head.fill([(46, 124), (46, 118), (54, 108), (62, 104), (72, 101), (90, 101), (90, 128), (46, 128)], RED)
    head.fill([(54, 112), (90, 108), (90, 128), (54, 128)], ORANGE)
    head.stroke([(38, 122), (45, 119), (52, 110.5), (60, 105.5), (70, 103.4), (92, 102.8)], 4.8)
    # Il corpo e' un barilotto intero: continua dentro la testa, sotto la coscia e dietro lo stinco.
    body.fill(smooth_shape([(112, 172), (120, 156), (138, 151), (160, 152), (184, 155), (204, 164), (218, 180), (221, 196), (212, 209), (190, 219), (160, 222), (126, 219), (104, 207), (96, 190)]), DEEP, 4.8)
    body.fill(smooth_shape([(116, 172), (124, 160), (150, 156), (184, 160), (202, 170), (206, 182), (186, 190), (150, 190), (124, 184)]), RED)
    body.fill(smooth_shape([(102, 196), (112, 184), (124, 186), (138, 200), (170, 206), (206, 201), (208, 206), (188, 215), (160, 218), (126, 214), (106, 205)]), SAND)
    # La zampa da salto vicina: lo stinco gira nel ginocchio, sotto la testa della coscia.
    shank.fill(smooth_shape([(203, 138), (207, 129), (214, 128), (221, 134), (222, 150), (209, 152)]), LEG, 4.6)
    shank.fill([(209, 148), (213, 148), (213, 162), (209, 162)], INK)
    thigh.fill([(208, 134), (216, 134), (216, 144), (208, 150)], LEG, 3.0)
    # Quella lontana: nel disegno si vede solo il ginocchio, il resto e' dietro il corpo e dietro la zampa di mezzo.
    thigh_far.fill(smooth_shape([(150, 122), (157, 130), (152, 146), (145, 170), (138, 196), (124, 199), (116, 190), (122, 172), (134, 144), (141, 127)]), SHADE, 4.6)
    shank_far.fill([(141, 128), (150, 124), (158, 132), (162, 150), (169, 178), (173, 206), (176, 224), (181, 229), (181, 236), (162, 236), (160, 214), (154, 182), (146, 150)], SHADE, 4.6)
    for flame, (cx, cy) in ((fire_n, (211, 133)), (fire_f, (149, 127))):
        flame.fill(smooth_shape([(cx - 11, cy - 12), (cx + 10, cy - 12), (cx + 9, cy), (cx + 2, cy + 6), (cx - 5, cy + 5), (cx - 10, cy - 1)]), GLOW)
        flame.fill(smooth_shape([(cx - 6, cy - 14), (cx + 7, cy - 14), (cx + 6, cy - 2), (cx, cy + 3), (cx - 5, cy - 1)]), FLAME)
    for small, cap in ((fn, [(138, 196), (143, 188), (149, 192), (150, 206), (136, 206)]), (mn, [(159, 200), (163, 189), (169, 191), (171, 208), (160, 208)]),
                       (ff, [(82, 196), (84, 184), (92, 181), (98, 188), (94, 200), (88, 206)]), (mf, [(94, 204), (97, 194), (104, 193), (110, 202), (111, 216), (96, 216)])):
        small.fill(smooth_shape(cap), LEG, 4.6)
    rig_cut.share(src, [(body, None), (shank_far, SHANK_FAR)],
                  ink_max=INK_MAX, wide=6.4, crumb=9.0, even=1.0, without=taken)
    # Le scaglie di riga rimaste alla pancia lungo la coscia e le zampe.
    dark = lambda c: c.max(-1) < 0.5
    rig_cut.touch_up(src, body, [(164, 172), (173, 172), (173, 190), (164, 190)], RED, dark)
    rig_cut.touch_up(src, body, [(164, 190), (170, 190), (170, 201), (164, 201)], DEEP, dark)
    rig_cut.touch_up(src, body, [(131.6, 203), (134.4, 203), (134.4, 218), (131.6, 218)], SAND, dark)
    # Le palpebre coprono anche il cerchio nero dell'occhio.
    lids = rig_cricket.eyes(new, {"top": ellipse(104, 145.4, 25.4, 27.8, start=3.05, end=6.38), "low": ellipse(104, 145.4, 25.4, 27.8, start=-0.1, end=3.24) + [(79, 149), (129, 149)],
                                  "line": [(91.5, 150), (104, 150.4), (116.5, 150)], "wide": 4.2, "shadow": [(93, 151), (115, 151), (113, 156.6), (96, 156.6)],
                                  "side": [([(129, 134), (125.6, 134), (125.6, 152), (129, 152)], [(129, 147), (122.6, 147), (122.6, 156), (119.6, 162), (112, 165), (92, 168), (92, 173), (129, 173)], DEEP)]},
                             {"top": [(35.4, 151), (35.4, 137), (38.4, 130), (41.6, 121), (53, 121), (53, 151)], "low": [(35.4, 148), (53, 148), (53, 165.4), (44.6, 165.4), (41.4, 161), (38.4, 158), (35.4, 153)],
                              "line": [(37.4, 150), (46.6, 151)], "wide": 4.2, "shadow": [(38.4, 151), (47, 151), (47, 156), (38.4, 156)]}, RED, (212, 50, 32))
    parts = [fire_f, thigh_far, shank_far, mf, ff, body, mn, fn, fire_n, shank, thigh, head, *lids, ears["far"], ears["near"]]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name == "body":
        fore, rear = step(156, 122, w.x), step(158, 196, w.x)
        w.put("chest", fore).put("hips", rear).put("body", 1 - fore - rear)
    elif part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    elif part.name.startswith("fire"):
        # Ogni lingua va con la sua punta; la base resta col ginocchio.
        root, one, two = part.bones
        middle = (w.bones[w.index[one]][3][0] + w.bones[w.index[two]][3][0]) / 2
        low = w.bones[w.index[one]][2][1]
        up = step(low + 4, low - 12, w.y)
        right = step(middle - 5, middle + 5, w.x)
        w.put(one, up * (1 - right)).put(two, up * right).put(root, 1 - up)
    elif part.name.startswith("shank"):
        foot = w.bones[w.index[part.bones[1]]][2][1]
        solid = step(foot - 7, foot + 1, w.y)
        w.put(part.bones[1], solid).put(part.bones[0], 1 - solid)
    else:
        w.leg(part.bones, -5.0, 2.0)


# I bordi che toccano terra.
HULL = {"head": [(33, 136), (36, 160), (48, 174), (62, 183), (92, 186), (116, 180), (138, 158), (138, 128), (118, 104), (92, 101), (60, 106), (42, 120)],
        "chest": [(98, 200), (112, 214), (128, 221)], "body": [(150, 224), (166, 224), (150, 150), (170, 151)], "hips": [(190, 220), (212, 210), (222, 194), (204, 163)]}


def clips():
    r = Four(BONES, down=26.0, middle=(140, 172), hip=(176, 196), shoulder=(116, 194))
    return rig_moves.softly(rig_cricket_spring.clips(r, rig_cricket.Body(BONES, LEGS), HULL), BONES, teme=0.85)
