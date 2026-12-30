"""Ricetta del gipeto, stadio 1: un pulcino d'avvoltoio con la testa che pesa piu' di lui. Le ossa che ha addosso (due fra le piume
della testa, una legata alla caviglia) sono pezzi a parte, rigidi. La testa scende fino al collare arruffato in un pezzo solo, cosi'
piegando il collo non si apre nessun taglio. Si sforna con python3 tools/rig_bake.py gipeto_1."""

import numpy as np

import rig_cut
import rig_dots
import rig_moves
import rig_vulture_chick
from rig_core import Part, cut, ellipse, poly_mask, smooth_shape, step, wipe
from rig_four import Four

NAME = "gipeto_1"
PICTURE = "gipeto_1"
BLOCK = 2.0
INK = (4, 8, 18)
INK_MAX = 0.115
INK_REACH = 5.0
SPUR = 8.0
CRUMBS = 5
SLATE, SLATE_DARK, CHAR, TAIL = (70, 85, 97), (56, 70, 82), (51, 51, 54), (44, 52, 66)
PINK, PINK_DARK, FLESH, MOUTH = (221, 168, 190), (204, 134, 162), (190, 96, 112), (92, 26, 44)
SKIN, FOLD = (219, 167, 188), (182, 112, 146)
ROLES = rig_moves.ROLES

FEATHERS = [("tail2", (182, 142), (201, 116)), ("tail3", (190, 148), (227, 140)), ("tail4", (190, 158), (232, 163)), ("tail5", (186, 168), (220, 183)), ("tail6", (178, 178), (200, 198))]
BONES = [
    ("body", None, (136, 192), (126, 166)),
    ("chest", "body", (130, 172), (116, 142)),
    ("neck", "chest", (118, 140), (112, 114)),
    ("head", "neck", (112, 108), (96, 60)),
    ("jaw", "head", (88, 87), (42, 92)),
    ("iris", "head", (97.5, 61.5), (97.5, 50)),
    ("lid", "head", (97.5, 43.5), (97.5, 80)), ("lid_skin", "head", (97.5, 38.6), (97.5, 84)),
    ("bone_top", "head", (114, 21), (114, 3)),
    ("bone_back", "head", (127, 27), (148, 40)),
    ("wing1", "chest", (134, 127), (166, 150)), ("wing2", "wing1", (166, 150), (202, 168)),
    ("wingf", "chest", (124, 130), (192, 170)),
    ("tail1", "body", (172, 164), (188, 158)),
    *[(name, "tail1", a, b) for name, a, b in FEATHERS],
    ("hn1", "body", (160, 186), (170, 209)), ("hn2", "hn1", (170, 209), (163, 233)), ("hn3", "hn2", (163, 233), (134, 246)),
    ("anklet", "hn2", (164, 221), (184, 221)),
    ("hf1", "body", (118, 186), (128, 210)), ("hf2", "hf1", (128, 210), (119, 231)), ("hf3", "hf2", (119, 231), (84, 243)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(name, 0.16, 170.0, 11.0) for name, *_ in FEATHERS] + [("wing2", 0.14, 170.0, 12.0), ("bone_top", 0.2, 260.0, 9.0), ("bone_back", 0.2, 230.0, 9.0), ("anklet", 0.2, 220.0, 8.0)]

BONE_TOP = [(105, 3), (121, 3), (121, 17), (117, 22), (112, 22), (105, 17)]
BONE_BACK = [(123, 19), (131, 20), (140, 26), (153, 27), (155, 40), (149, 51), (134, 51), (132, 42), (125, 35), (127, 28)]
SPLIT = [(34, 94), (39, 88.6), (46, 84), (54, 81.6), (62, 81.6), (70, 84), (80, 84), (86, 88), (92, 90.4), (104, 90.4), (112, 87), (118, 83)]
JAW = SPLIT + [(119, 88), (113, 94), (106, 101), (103, 109), (99, 120), (94, 120), (88, 112), (76, 106), (58, 98), (36, 98)]
HEAD = [(14, 60), (60, 0), (170, 0), (170, 60), (146, 60), (143, 84), (150, 84), (150, 97), (158, 98), (158, 108), (150, 111), (141, 113), (138, 115.5), (131, 120), (127, 124), (124, 128), (117, 128), (117, 140), (110, 138), (105, 133), (100, 141), (93.4, 141), (93.4, 122), (96, 120), (90, 110), (20, 112)]
WING = [(126, 124), (133, 117), (140, 114.6), (152, 114.6), (158, 118.6), (166, 121.6), (178, 125), (190, 131), (200, 133), (206.6, 138), (203, 146), (207, 157), (203, 168), (199, 172), (193, 178), (186, 189), (172, 190), (160, 188), (150, 179), (140, 168), (133, 160), (128, 148), (126, 138)]
TAIL_AT = [(176, 126), (176, 108), (210, 104), (244, 120), (244, 205), (196, 210), (181, 203), (174, 195), (168, 187), (184, 186)]
LEG = [(148, 198), (156, 196), (164, 194), (172, 200), (178, 208), (178, 228), (192, 234), (192, 256), (134.6, 256), (127, 250), (127, 234), (148, 232), (148, 214)]
LEG_FAR = [(104, 202), (112, 199), (124, 201), (134, 208), (138, 234), (134, 236), (127, 238), (127, 250), (120, 254), (70, 254), (70, 228), (104, 228), (112, 218)]
# Il corpo e' tutto quello che resta: si da' la sua parte per ultima, ma sta davanti alle zampe.
BODY_AT = [(66, 104), (90, 104), (96, 122), (94, 142), (120, 142), (126, 120), (140, 112), (150, 100), (170, 108), (178, 128), (170, 130), (140, 160), (166, 188), (174, 188), (184, 202), (176, 203), (170, 203), (165, 197), (159, 197), (157, 200), (150, 198.6), (150, 211), (120, 204), (112, 202), (106, 203), (66, 200)]
ANKLET = [(140, 208), (188, 208), (188, 233), (140, 233)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(line=4.2, grow=0.0)
    wipe(src, [(95, 9), (101, 9), (101, 14), (95, 14)], [(218, 148), (227, 148), (227, 156), (218, 156)], [(196, 186), (205, 186), (205, 195), (196, 195)])
    top, back = new("bone_top", ["bone_top"]), new("bone_back", ["bone_back"])
    iris = new("iris", ["iris"])
    head = new("head", ["head", "neck", "chest"])
    head.fill(smooth_shape([(100, 14), (112, 12.6), (124, 14), (131, 23), (138, 34), (141.6, 46), (141, 58), (128, 62), (112, 40), (100, 24)]), SLATE)
    head.fill(ellipse(97.5, 61.5, 15, 15), INK)
    jaw = new("jaw", ["jaw", "head", "neck", "chest"]).reach(outlined=False)
    jaw.fill(smooth_shape([(41, 92), (46, 80), (58, 72), (78, 74), (94, 78), (96, 88), (76, 90), (56, 88)]), MOUTH)
    jaw.fill(smooth_shape([(52, 86), (58, 80), (72, 80), (84, 84), (84, 90), (66, 88)]), FLESH)
    # Sotto la guancia, dove tocca il viso: se no girando la testa si aprono forellini.
    jaw.fill([(82, 80), (100, 78), (116, 78), (118, 88), (110, 96), (92, 95), (82, 90)], FLESH)
    wing = new("wing_near", ["wing1", "wing2"])
    tail = new("tail", ["tail1"] + [f[0] for f in FEATHERS])
    tail.fill(smooth_shape([(192, 124), (176, 132), (160, 146), (158, 166), (168, 184), (184, 190), (200, 178), (206, 160), (206, 140)]), TAIL)
    body = new("body", ["body", "chest", "neck"])
    body.fill(smooth_shape([(84, 134), (92, 112), (106, 98), (126, 92), (141, 98), (152, 106), (158, 116), (150, 140), (120, 150), (96, 146)]), SLATE_DARK)
    body.fill(smooth_shape([(96, 142), (102, 130), (116, 124), (126, 130), (130, 150), (120, 160), (102, 158)]), FLESH)
    body.fill(smooth_shape([(124, 140), (134, 116), (154, 110), (172, 120), (186, 136), (190, 158), (188, 180), (176, 198), (160, 196), (140, 172)]), CHAR)
    # Sotto l'ala: ciuffi di piume, non una macchia piatta.
    for x, y in ((146, 136), (162, 134), (177, 144), (154, 150), (170, 154), (183, 164), (152, 166), (166, 170), (180, 180), (164, 184)):
        body.fill([(x - 6, y - 5), (x + 5, y - 4), (x + 7, y + 3), (x + 3, y + 2), (x + 1, y + 7), (x - 2, y + 2), (x - 6, y + 4)], (58, 64, 73) if (x + y) % 3 else (43, 43, 47))
    leg = new("leg_near", ["hn1", "hn2", "hn3"])
    leg.fill(smooth_shape([(150, 206), (147, 190), (156, 180), (170, 184), (176, 198), (174, 210), (160, 212)]), FLESH)
    leg.fill(smooth_shape([(154, 236), (154, 226), (155, 206), (166, 200), (175, 208), (173, 226), (173, 238), (164, 242)]), FLESH)
    leg_far = new("leg_far", ["hf1", "hf2", "hf3"])
    leg_far.fill(smooth_shape([(108, 208), (105, 192), (116, 182), (130, 186), (134, 200), (132, 212), (120, 214)]), FLESH)
    leg_far.fill(smooth_shape([(112, 240), (122, 226), (132, 228), (136, 235), (144, 240), (144, 246), (132, 247), (120, 248)]), PINK_DARK)
    anklet = new("anklet", ["anklet"])
    # L'occhio resta com'e': il suo cerchio nero e' disegno, non contorno. L'osso della caviglia si riconosce dal colore.
    eye = (poly_mask(ellipse(97.5, 61.5, 11.6, 12.4)) > 0.5) & (src[..., 3] > 0.5)
    iris.take_mask(src, eye)
    ivory = (src[..., 0] - src[..., 1] < 0.12) & (src[..., :3].max(-1) > 0.4)
    rig_cut.share(src, [(top, BONE_TOP), (back, BONE_BACK), (head, (poly_mask(HEAD) > 0.5) & (poly_mask(JAW) <= 0.5)), (jaw, JAW), (wing, WING), (tail, TAIL_AT), (anklet, (poly_mask(ANKLET) > 0.5) & ivory), (body, BODY_AT), (leg, LEG), (leg_far, LEG_FAR)],
                  INK_MAX, 4.6, lines={"anklet": 5.2, "bone_top": 5.0, "bone_back": 5.0}, without=eye)
    far_wing = new("show_wing", ["wingf"])
    far_wing.under = cut(src, WING)
    far_wing.under[..., :3] *= 0.7
    # La palpebra chiude solo il dentro dell'occhio, del rosa della pelle: l'anello rosa scuro attorno resta.
    lid = new("lid", ["lid"]).reach(outlined=False)
    lid.fill(ellipse(97, 61.3, 18.2, 18.2), SKIN)
    lid.stroke([(84, 66), (90, 67), (97, 67.4), (104, 67), (110.4, 66)], 3.6, (70, 24, 48))
    # Chiuso del tutto l'anello non si vede piu': sotto la palpebra scende la pelle, che lo copre, con una piega chiara e due rughette all'angolo.
    skin = new("lid_skin", ["lid_skin"]).reach(outlined=False)
    skin.fill(ellipse(96.8, 61.2, 23.8, 23.4), SKIN)
    skin.stroke([(112.4, 63), (117, 60.4)], 2.0, FOLD)
    skin.stroke([(112.6, 69), (116.6, 70.6)], 2.0, FOLD)
    lid.stroke([(88, 56.6), (97, 55), (106, 56.6)], 2.2, (236, 194, 210))
    parts = [far_wing, tail, leg_far, leg, anklet, body, wing, jaw, head, iris, skin, lid, back, top]
    rig_dots.sweep(src, parts)
    return parts


def fan(w, x, y, chain, root, wide=5.0):
    """Le penne aperte a ventaglio: ogni punto va con la penna piu' vicina, tanto piu' quanto e' verso la punta."""
    near, along = [], []
    for _, a, b in chain:
        a, b = np.array(a, float), np.array(b, float)
        long = np.hypot(*(b - a))
        way = (b - a) / long
        u = (x - a[0]) * way[0] + (y - a[1]) * way[1]
        v = np.clip(u, 0, long)
        near.append(np.hypot(x - a[0] - v * way[0], y - a[1] - v * way[1]))
        along.append(u / long)
    near, along = np.array(near), np.array(along)
    soft = np.exp(-(((near - near.min(0)) / wide) ** 2))
    out = soft / soft.sum(0) * step(-0.1, 0.7, along)
    for k, one in enumerate(chain):
        w.put(one[0], out[k])
    w.put(root, np.clip(1 - out.sum(0), 0, 1))


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("head", "jaw", "body"):
        # Collo e collare: dalla testa al petto senza salti, uguale per tutti i pezzi che si toccano.
        t = y + 0.35 * (x - 110)
        top = step(122, 100, t)
        low = step(112, 136, t)
        middle = (1 - top) * (1 - low)
        if part.name == "body":
            down = step(158, 196, y + 0.2 * (x - 130))
            w.put("neck", 0.7 * step(134, 108, t)).put("chest", (1 - 0.7 * step(134, 108, t)) * (1 - down)).put("body", (1 - 0.7 * step(134, 108, t)) * down)
            return
        rest = 1.0
        if part.name == "jaw":
            rest = 1 - step(96, 74, x)
            w.put("jaw", 1 - rest)
        w.put("head", top * rest).put("neck", middle * rest).put("chest", (1 - top) * low * rest)
    elif part.name == "tail":
        fan(w, x, y, FEATHERS, "tail1")
    elif part.name.startswith("leg"):
        w.leg(part.bones, -5.0, 2.0)
    else:
        w.chain(part.bones, 3.0)


def clips():
    return rig_moves.softly(rig_vulture_chick.clips(Four(BONES, middle=(134, 170), shoulder=(124, 176)), BONES, LEGS, PICTURE), BONES, stanco=0.45, teme=0.5, pronto=0.45)
