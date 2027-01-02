"""Ricetta del grillo lottatore, stadio 2: il giovane lottatore. Testa grossa con due mandibole roventi, collare scuro, antenne
lunghissime a segmenti, due abbozzi d'ala sul dorso, zampe davanti piantate e ginocchia dietro in fiamme.
Si sforna con python3 tools/rig_bake.py grillo_2."""

import rig_bug
import rig_cricket
import rig_cricket_wrestler
import rig_cut
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "grillo_2"
PICTURE = "grillo_2"
BLOCK = 2.566
CELLS = (2.566, 1.0, 2.2)       # i quadretti del disegno: lato, e da dove cominciano
INK = (38, 10, 18)
INK_MAX = 0.17
SPUR = 7.0
TIDY = True
RED, DEEP, HOT = (228, 52, 32), (190, 48, 38), (255, 86, 44)
CREAM, SAND = (255, 236, 178), (224, 164, 122)
LEG, BARK, SHADE = (82, 48, 46), (110, 72, 66), (60, 30, 32)
WINE = (176, 48, 40)
FLAME, GLOW, EMBER = (255, 226, 24), (255, 150, 26), (255, 88, 14)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (150, 206), (150, 166)),
    ("hips", "body", (166, 182), (200, 178)),
    ("chest", "body", (142, 182), (108, 152)),
    ("head", "chest", (97, 142), (50, 130)),
    ("jaw_near", "head", (76, 145), (50, 166)), ("jaw_far", "head", (34, 138), (38, 164)),
    ("ear_near", "head", (67, 110), (61, 74)), ("ear_near2", "ear_near", (61, 74), (80, 42)), ("ear_near3", "ear_near2", (80, 42), (118, 23)), ("ear_near4", "ear_near3", (118, 23), (163, 30)),
    ("ear_far", "head", (44, 108), (25, 82)), ("ear_far2", "ear_far", (25, 82), (26, 48)), ("ear_far3", "ear_far2", (26, 48), (54, 14)), ("ear_far4", "ear_far3", (54, 14), (100, 11)),
    ("lid_near", "head", (75, 113.6), (75, 132)), ("lid_far", "head", (37, 113), (37, 130)), ("lid_low_near", "head", (75, 144.8), (75, 130)), ("lid_low_far", "head", (37, 135.6), (37, 128)),
    ("bud_near", "body", (122, 164), (120, 138)), ("bud_rear", "hips", (150, 178), (148, 156)),
    ("fn1", "chest", (130, 177), (154, 197)), ("fn2", "fn1", (154, 197), (158, 230)), ("fn3", "fn2", (158, 230), (160, 252)),
    ("ff1", "chest", (86, 180), (68, 196)), ("ff2", "ff1", (68, 196), (54, 210)), ("ff3", "ff2", (54, 210), (36, 226)),
    ("mf1", "chest", (110, 192), (101, 200)), ("mf2", "mf1", (101, 200), (95, 206)), ("mf3", "mf2", (95, 206), (88, 213)),
    ("hn1", "hips", (172, 174), (209, 126)), ("hn2", "hn1", (209, 126), (202, 214)), ("hn3", "hn2", (202, 214), (228, 226)),
    ("hf1", "hips", (146, 182), (136, 126)), ("hf2", "hf1", (136, 126), (161, 232)), ("hf3", "hf2", (161, 232), (172, 238)),
    ("fire_n", "hn1", (209, 124), (211, 98)), ("lick_n", "fire_n", (211, 101), (213, 76)),
    ("fire_f", "hf1", (138, 120), (142, 94)), ("lick_f", "fire_f", (142, 97), (147, 68)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", 1), ("mf1", "mf2", "mf3", 1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("ear_near3", 0.1, 150.0, 12.0), ("ear_near4", 0.16, 120.0, 11.0), ("ear_far3", 0.1, 150.0, 12.0), ("ear_far4", 0.16, 120.0, 11.0)]

EAR_FAR = [(0, 0), (105, 0), (105, 15), (70, 17), (45, 40), (36, 70), (36, 84), (46, 96), (50.5, 98), (50.5, 102), (47.5, 102), (47.5, 110), (37, 110), (30, 100), (0, 90)]
EAR_NEAR = [(50, 60), (90, 24), (120, 14), (170, 14), (170, 36), (110, 36), (74, 62), (69, 82), (70, 92), (72.6, 92), (72.6, 112), (62.6, 112), (62.6, 98), (60, 98), (60, 92), (50, 86)]
FLAME_NEAR = [(186, 70), (230, 70), (230, 118), (218, 118), (218, 127), (208.5, 127), (208.5, 123), (206, 123), (201, 122), (199, 118), (192, 118)]
FLAME_FAR = [(124, 60), (160, 60), (160, 115), (124, 115)]
JAW_NEAR = [(68, 141), (80, 142), (81, 156), (76, 162), (66, 168), (64, 173), (44, 173), (44, 158), (58, 156), (64, 146)]
JAW_FAR = [(18, 134), (30, 134), (40, 138), (40, 144), (37, 150), (43, 158), (44, 168), (18, 168)]
HEAD = [(10, 90), (81.5, 90), (81.5, 98), (91, 100), (91, 105), (94, 109), (97, 112), (99.5, 116), (101, 120), (101, 134), (99, 136), (95.5, 139), (92.5, 142), (90, 147), (85, 150), (80, 151.6), (66, 153), (30, 153), (10, 140)]
FF = [(60, 182), (73, 176), (80, 176), (85, 179), (91, 182), (91, 184.5), (83, 187), (76, 198), (71, 212), (71, 226), (62, 234), (10, 236), (10, 206), (44, 204)]
MF = [(78, 202), (88, 199), (90, 193), (97, 193), (102, 198), (109, 200), (113, 201), (113, 210), (106, 211), (99, 216), (78, 216)]
FN = [(126.5, 173.5), (134, 174), (149, 189), (149, 191), (160, 191), (160, 203), (166, 210), (171, 218), (171, 226), (188, 230), (188, 256), (174, 256), (164, 246), (158, 258), (140, 258), (140, 228), (151, 226), (152, 208), (149, 203), (145, 196.5), (139, 191), (131, 184), (126.5, 180)]
THIGH = [(186, 116), (216, 118), (218, 126), (214, 128), (210, 135), (205, 138), (201.5, 143), (200, 150), (198, 157), (193, 163), (191, 172), (187, 178), (179, 185), (175, 187.5), (162, 187.5), (157, 181), (154.5, 173), (156, 166), (160, 158), (165, 151), (171, 145), (176, 139), (181, 132), (185, 126)]
SHANK = [(214, 124), (222, 124), (222, 150), (218, 158), (216, 163), (232, 160), (232, 174), (222, 181), (219, 186), (223, 190), (223, 200), (218, 208), (242, 210), (242, 228), (232, 238), (208, 238), (190, 230), (190, 214), (187, 209), (187, 194), (191.5, 193), (194, 186), (196, 176), (200.6, 160), (203, 148), (200, 140), (206, 133)]
KNEE_FAR = [(120.8, 114), (152, 114), (152, 122), (150, 128), (147, 134), (144, 137), (144, 155), (134.6, 155), (134.6, 142), (126, 140), (121.6, 135.6), (119.4, 131), (119.4, 124)]


def build_parts(src):
    # Lo sfondo rimasto nei buchi fra coscia, stinco e spine, e una scintilla che stava per aria.
    pale = lambda c: (c.min(-1) > 0.5) & (c.max(-1) - c.min(-1) < 0.22)
    for hole in ([(194, 140), (208, 140), (208, 164), (194, 164)], [(208, 186), (218, 186), (218, 196), (208, 196)], [(208, 203), (218, 203), (218, 211), (208, 211)], [(224, 220), (232, 220), (232, 229), (224, 229)]):
        rig_cricket.dig(src, hole, pale)
    rig_cut.erase(src, [(127, 85), (134.6, 85), (134.6, 95.6), (127, 95.6)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(shade=0.97, line=3.9)
    leg = lambda name: new(name, [f"{name}{k}" for k in (1, 2, 3)])
    ears = {side: new(f"ear_{side}", [f"ear_{side}"] + [f"ear_{side}{k}" for k in (2, 3, 4)]) for side in ("near", "far")}
    head, body = new("head", ["head"]), new("body", ["body", "chest", "hips", "bud_near", "bud_rear"])
    jaw_n, jaw_f = new("jaw_near", ["jaw_near"]), new("jaw_far", ["jaw_far"])
    fn, ff, mf = (leg(n) for n in ("fn", "ff", "mf"))
    thigh, shank = new("thigh_near", ["hn1"]), new("shank_near", ["hn2", "hn3"])
    thigh_far, shank_far = new("thigh_far", ["hf1"]), new("shank_far", ["hf2", "hf3"])
    fire_n, fire_f = new("fire_near", ["fire_n", "lick_n"]), new("fire_far", ["fire_f", "lick_f"])
    fire_n.outlined = fire_f.outlined = False
    rig_cricket.carve(src, [(ears["far"], EAR_FAR), (ears["near"], EAR_NEAR), (fire_n, FLAME_NEAR), (fire_f, FLAME_FAR), (jaw_n, JAW_NEAR), (jaw_f, JAW_FAR), (head, HEAD), (ff, FF), (fn, FN), (mf, MF), (thigh, THIGH), (shank, SHANK),
                            (thigh_far, KNEE_FAR), (body, None)], bright=0.35, cells=CELLS)
    # La testa sotto le antenne e dietro le mandibole.
    head.fill([(38, 112), (46, 101), (60, 98.6), (74, 98.6), (78, 112), (66, 118), (44, 118)], HOT)
    head.stroke([(37, 112), (44, 103), (54, 99), (76, 99)], 3.9)
    head.fill([(66, 140), (84, 138), (84, 149), (66, 149)], DEEP, 3.9)
    head.fill([(29, 130), (42, 130), (42, 146), (36, 144), (30, 138)], HOT, 3.9)
    jaw_n.fill(smooth_shape([(68, 146), (74, 139), (81, 143), (80, 152), (70, 156)]), (196, 20, 24), 3.9)
    jaw_f.fill(smooth_shape([(28, 142), (32, 134), (39, 137), (39, 146), (32, 148)]), (196, 20, 24), 3.9)
    # Il corpo e' un pezzo solo: continua dentro la testa, sotto la coscia e dietro lo stinco.
    body.fill(smooth_shape([(84, 122), (96, 106), (112, 110), (124, 124), (130, 140), (120, 164), (96, 172), (80, 168), (74, 152)]), LEG, 3.9)
    body.fill(smooth_shape([(124, 150), (140, 148), (158, 158), (178, 154), (194, 158), (200, 176), (196, 194), (180, 204), (150, 208), (124, 200), (112, 180)]), DEEP, 3.9)
    body.fill(smooth_shape([(126, 186), (150, 192), (176, 188), (194, 176), (196, 190), (180, 202), (150, 206), (126, 200)]), SAND)
    for small, cap in ((fn, [(124, 176), (130, 170), (138, 175), (138, 184), (130, 186)]), (ff, [(78, 184), (82, 174), (92, 175), (93, 186), (86, 190)]), (mf, [(98, 200), (102, 190), (114, 187), (116, 198), (110, 206)])):
        small.fill(smooth_shape(cap), WINE, 3.9)
    fn.fill(smooth_shape([(146, 194), (150, 188), (160, 188), (163, 198), (160, 206), (150, 204)]), LEG, 3.9)
    # La zampa da salto vicina: lo stinco gira nel ginocchio, sotto la testa della coscia.
    shank.fill(smooth_shape([(200, 132), (204, 121), (212, 119), (219, 124), (220, 142), (204, 148)]), LEG, 3.9)
    thigh.fill(smooth_shape([(194, 130), (202, 120), (213, 118), (217, 126), (210, 136), (200, 142)]), DEEP, 3.9)
    # Quella lontana: si vede solo il ginocchio, il resto e' dietro il corpo e dietro la zampa davanti.
    thigh_far.fill(smooth_shape([(122, 122), (138, 116), (149, 122), (150, 140), (156, 168), (156, 188), (142, 193), (134, 180), (128, 150), (120, 134)]), WINE, 3.9)
    shank_far.fill([(130, 121), (140, 119.5), (146, 124), (144, 132), (139.6, 139), (139.6, 153), (148, 158), (154, 168), (159, 190), (164, 224), (176, 232), (176, 241), (157, 241), (155, 226), (147, 192), (137, 168), (128, 152), (126, 138), (125, 128)], SHADE, 3.9)       # stretto dove nel disegno c'e' solo la coscia
    for flame, (cx, cy) in ((fire_n, (208, 121)), (fire_f, (138, 119))):
        flame.fill(smooth_shape([(cx - 9, cy - 10), (cx + 9, cy - 10), (cx + 8, cy), (cx + 2, cy + 6), (cx - 5, cy + 5), (cx - 9, cy - 1)]), GLOW)
        flame.fill(smooth_shape([(cx - 5, cy - 12), (cx + 6, cy - 12), (cx + 5, cy - 2), (cx, cy + 3), (cx - 4, cy - 1)]), FLAME)
    # Le palpebre coprono anche il cerchio nero dell'occhio.
    lids = rig_cricket.eyes(new, {"top": ellipse(75.6, 129.2, 15.4, 16.8, start=3.0, end=6.42), "low": ellipse(75.6, 129.2, 15.4, 16.8, start=-0.12, end=3.26) + [(60.4, 130), (90.8, 130)],
                                  "line": [(68.4, 131), (75.6, 132), (83, 131)], "wide": 3.5, "shadow": [(69, 132), (82.4, 132), (80, 135.8), (71, 135.8)],
                                  "side": [([(91, 124), (87.4, 124), (87.4, 133), (91, 133)], [(91, 129), (87, 129), (84.6, 135), (81.6, 138.4), (77, 141), (70, 142), (70, 146), (91, 146)], DEEP)]},
                             {"top": [(30, 130), (30, 119.4), (33, 116.4), (36, 113), (42.2, 113), (42.2, 130)], "low": [(30, 128), (42.2, 128), (42.2, 133), (39, 135.6), (32.4, 135.6), (30, 131)],
                              "line": [(31.4, 127.6), (37.8, 128.4)], "wide": 3.4, "shadow": [(32.4, 129), (39, 129), (39, 132.6), (32.4, 132.6)]}, HOT, (222, 66, 38))
    # Le righe altrui rimaste al corpo: un angolo di coscia e il bordo della zampa davanti.
    rig_cut.touch_up(src, body, [(193, 156), (202, 156), (202, 168), (193, 168)], DEEP, lambda c: c[..., 0] > 0.5)
    rig_cut.touch_up(src, body, [(136, 184), (142, 184), (152, 193), (152, 204), (146, 204), (136, 191)], SAND, lambda c: c.max(-1) < 0.5)
    return [fire_f, shank_far, thigh_far, mf, ff, body, fire_n, shank, thigh, fn, jaw_f, head, *lids, jaw_n, ears["far"], ears["near"]]


def weigh(part, w):
    if part.name == "body":
        fore, rear = step(150, 122, w.x), step(152, 184, w.x)
        bump = lambda x, y, r: step(r + 5, r - 5, ((w.x - x) ** 2 + (w.y - y) ** 2) ** 0.5)
        one, two = bump(121, 151, 12), bump(147, 167, 9)
        rest = 1 - one - two
        w.put("chest", fore * rest).put("hips", rear * rest).put("body", (1 - fore - rear) * rest).put("bud_near", one).put("bud_rear", two)
    elif part.name.startswith("ear"):
        w.chain(part.bones, 5.0)
    elif part.name.startswith("fire"):
        w.chain(part.bones, 8.0)
    elif part.name.startswith("shank"):
        foot = w.bones[w.index[part.bones[1]]][2][1]
        solid = step(foot - 7, foot + 1, w.y)
        w.put(part.bones[1], solid).put(part.bones[0], 1 - solid)
    elif len(part.bones) == 1:
        w.put(part.bones[0], 1.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


# I bordi che toccano terra.
HULL = {"head": [(27, 116), (24, 150), (40, 152), (70, 170), (96, 148), (101, 122), (90, 101), (60, 98)], "chest": [(80, 172), (90, 192), (112, 204), (124, 206), (104, 106), (126, 124)],
        "body": [(134, 208), (156, 209), (142, 150)], "hips": [(180, 204), (198, 196), (200, 160)]}


def clips():
    r = Four(BONES, down=30.0, middle=(138, 176), hip=(172, 180), shoulder=(112, 178))
    return rig_moves.softly(rig_cricket_wrestler.clips(r, rig_cricket.Body(BONES, LEGS), HULL), BONES, teme=0.55)
