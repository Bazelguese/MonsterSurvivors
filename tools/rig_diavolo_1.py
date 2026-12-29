"""Ricetta del diavolo spinoso, stadio 1: il cucciolo tondo. Testa e corpo sono una pelle sola che si piega; mandibola, zampe, coda
e ogni spina sono pezzi a parte. Si sforna con python3 tools/rig_bake.py diavolo_1."""

import numpy as np

import rig_cut
import rig_devil
import rig_devil_pup
import rig_dots
import rig_moves
import rig_quills
from rig_core import Part, smooth_shape, step
from rig_devil import Thorn
from rig_four import Four

NAME = "diavolo_1"
PICTURE = "diavolo_1"
BLOCK = 3.0
INK = (26, 17, 9)
INK_MAX = 0.17
INK_REACH = 3.6
ROLES = rig_moves.ROLES
DARK = (62, 124, 44)
LID = (151, 211, 32)
MOUTH = (92, 34, 30)

# Le spine: nome, osso che la porta, dove nasce, la punta, un poligono che contiene solo lei.
THORNS = [Thorn(*t) for t in [
    ("horn_far", "head", (30, 144), (16, 118), [(8, 112), (22, 112), (38, 134), (38, 147), (22, 149), (12, 136)]),
    ("horn_near", "head", (72, 152), (89, 127), [(62, 141), (74, 133), (84, 124), (95, 124), (95, 140), (84, 150), (80, 159), (73, 159), (66, 153), (62, 153)]),
    ("cheek1", "neck", (95, 175), (108, 175), [(93, 168), (112, 168), (112, 183), (93, 183)]),
    ("cheek2", "head", (88, 189), (105, 194), [(84, 184), (107, 184), (107, 199), (91, 199), (84, 193)]),
    ("cheek3", "head", (74, 200), (85, 210), [(70, 198), (84, 198), (89, 204), (89, 213), (81, 213), (70, 206)]),
    ("far1", "head", (12, 172), (3, 171), [(0, 166), (12.4, 166), (12.4, 178), (0, 178)]),
    ("far2", "head", (15, 185), (3, 189), [(0, 182), (15.4, 182), (15.4, 193), (0, 193)]),
    ("far3", "head", (20, 194), (10, 200), [(8, 192), (21, 192), (21, 202), (8, 204)]),
    ("back1", "neck", (66, 119), (66, 101), [(56, 98), (76, 98), (76, 118), (68, 122), (56, 122)]),
    ("back2", "chest", (99, 119), (102, 101), [(90, 98), (109, 98), (109, 119), (90, 120)]),
    ("back3", "body", (127, 124), (138, 116), [(121, 110), (142, 110), (142, 129), (131, 129), (129, 125), (121, 125)]),
    ("back4", "body", (150, 141), (163, 131), [(145, 126), (168, 126), (168, 142), (160, 146), (150, 144), (149, 138), (145, 137)]),
    ("back5", "hips", (170, 163), (182, 153), [(164, 150), (186, 150), (186, 160), (177, 168), (167, 168), (167, 157)]),
    ("back6", "hips", (186, 177), (195, 170), [(181, 168), (197, 168), (197, 178), (192, 181), (185, 181)]),
    ("side1", "chest", (116, 156), (136, 146), [(112, 142), (138, 142), (138, 154), (131, 160), (128, 166), (118, 162), (112, 158)]),
    ("side2", "body", (147, 173), (164, 164), [(142, 161), (166, 161), (166, 170), (158, 178), (147, 178), (142, 173)]),
    ("side3", "hips", (165, 186), (180, 180), [(160, 176), (181, 176), (181, 184), (176, 190), (164, 191), (160, 185)]),
    ("side4", "hips", (174, 201), (173, 194), [(168.6, 193), (178, 194), (181, 202), (168.6, 202)]),
    ("arm1", "fn1", (119, 206), (125, 197), [(113, 195), (129, 195), (129, 209), (113, 209)]),
    ("arm2", "fn2", (127, 218), (139, 217), [(124.6, 210), (141, 210), (141, 221), (132, 225), (124.6, 224)]),
    ("leg1", "hn1", (156, 206), (157, 201), [(149, 198), (162, 198), (160, 205), (157, 209), (149, 209)]),
    ("leg2", "hn1", (189, 211), (196, 201), [(183, 198), (199, 198), (199, 212), (194, 216), (186, 214)]),
    ("leg3", "hn2", (194, 222), (203, 217), [(191.6, 214), (206, 214), (206, 224), (191.6, 224)]),
    ("tail_a", "tail1", (206, 186), (208, 175), [(201, 172), (214, 172), (214, 186), (210, 190), (201, 187)]),
    ("tail_b", "tail2", (226, 180), (225, 169), [(219, 166), (231, 166), (231, 181), (219, 181)]),
    ("tail_c", "tail3", (241, 170), (241, 160), [(235, 157), (248, 157), (248, 167), (242, 172), (237, 172)]),
    ("tail_d", "tail3", (240, 192), (249, 195), [(237.4, 185), (252, 185), (252, 201), (238, 202)]),
    ("tail_e", "tail1", (213, 203), (214, 211), [(204, 198), (221, 198), (221, 211), (214, 213), (210, 208), (204, 208)]),
    ("tail_f", "tail2", (230, 203), (236, 207), [(225.4, 201), (240, 200), (240, 211), (225.4, 211)]),
]]

BONES = [
    ("body", None, (112, 240), (112, 170)), ("chest", "body", (112, 205), (82, 190)), ("hips", "body", (150, 208), (186, 200)),
    ("neck", "chest", (106, 188), (84, 178)), ("head", "neck", (88, 190), (30, 176)),
    ("jaw", "head", (84, 212), (28, 200)),
    ("lid_far", "head", (22, 151), (22, 187)), ("lid_near", "head", (68.5, 155), (68.5, 195)),
    ("tail1", "hips", (188, 194), (212, 192)), ("tail2", "tail1", (212, 192), (232, 186)), ("tail3", "tail2", (232, 186), (249, 168)),
    ("fn1", "chest", (105, 199), (125, 218)), ("fn2", "fn1", (125, 218), (114, 238)), ("fn3", "fn2", (114, 238), (100, 246)),
    ("ff1", "chest", (56, 200), (59, 219)), ("ff2", "ff1", (59, 219), (38, 230)), ("ff3", "ff2", (38, 230), (22, 235)),
    ("hn1", "hips", (174, 201), (163, 221)), ("hn2", "hn1", (163, 221), (188, 234)), ("hn3", "hn2", (188, 234), (176, 240)),
    ("hf1", "hips", (156, 202), (143, 219)), ("hf2", "hf1", (143, 219), (164, 230)), ("hf3", "hf2", (164, 230), (166, 238)),
] + [t.bone() for t in THORNS]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [(t.name, 0.14, 240.0, 9.0) for t in THORNS if t.name.startswith(("back", "side"))] + [("tail1", 0.12, 160.0, 9.0), ("tail2", 0.2, 140.0, 8.0), ("tail3", 0.26, 130.0, 8.0)]

ARM = [(94, 203), (100, 198.6), (112, 198), (116, 206), (122, 209), (127, 212), (127, 222), (130, 224), (134, 234), (137, 240), (140, 244), (140, 256), (84, 256), (84, 240), (91, 239), (96.6, 234), (100, 227), (106, 223), (100, 220), (97, 217)]
ARM_FAR = [(24.4, 208), (36, 208.6), (40, 212), (45.4, 215), (46, 219), (50.6, 226), (52, 237), (46, 242), (30, 244), (8, 240), (8, 226), (15, 218), (15, 209)]
LEG = [(152.4, 206), (158, 201), (170, 201), (181, 201), (186, 200), (188, 204), (199, 216), (203, 226), (213, 230), (213, 243), (202, 248), (173, 250), (172.6, 243), (170, 232), (160, 230), (158, 226), (155, 222)]
LEG_FAR = [(163, 234), (170, 232), (172.4, 240), (172.4, 246), (163, 246)]
TAIL = [(189.4, 180), (203, 180), (203, 168), (256, 150), (256, 224), (200, 224), (200, 212), (197, 200), (191.4, 199), (190, 190)]
JAW = [(23, 193), (51, 192.6), (54, 196), (60, 200), (64, 204), (70, 208), (74, 211), (84, 210.6), (84, 214), (74, 214), (45, 214), (40, 211), (36, 208.6), (31, 206), (24, 203)]
# Fin dove ogni pezzo continua sotto quelli che ha davanti: il profilo intero, come se le spine e le zampe non ci fossero.
SHAPES = {
    "skin": [[(15, 193), (12, 176), (13, 160), (18, 148), (27, 143), (36, 134), (46, 121), (62, 113), (76, 109.6), (104, 110), (118, 116), (136, 128), (148, 137), (158, 147), (170, 159), (182, 172), (190, 184), (192, 204), (186, 222), (166, 234), (150, 238), (138, 241), (118, 241), (96, 240), (78, 238), (60, 233), (50, 222), (44, 213), (36, 206), (27, 197)]],
    "jaw": [[(24, 194), (54, 194), (84, 209), (92, 210), (92, 216), (45, 216), (30, 207)]],
    "tail": [[(178, 183), (202, 181), (216, 180), (232, 177), (240, 168), (248, 168), (250, 184), (240, 198), (230, 208), (214, 216), (200, 216), (180, 208)]],
    "front_near": [smooth_shape([(98, 205), (106, 197), (117, 197), (124, 206), (128, 217), (121, 230), (106, 224)])],
    "hind_near": [smooth_shape([(154, 210), (160, 200), (176, 198), (192, 204), (200, 218), (190, 226), (166, 226)])],
    "front_far": [], "hind_far": [], "mouth": [],
}
EYES = [[(53, 155), (89, 155), (89, 197), (53, 197)], [(12, 150), (36, 150), (36, 188), (12, 188)]]
EDGES = {}


def build_parts(src):
    # Lo sfondo rimasto in due angoli del contorno.
    rig_cut.erase(src, [(158.6, 140), (162, 140), (162, 143.4), (158.6, 143.4)], [(161.7, 231.7), (168.3, 231.7), (168.3, 235.4), (161.7, 235.4)])
    masks = rig_devil.pull(src, THORNS, INK_MAX, 4.6, shadow=3.2)
    thorns = rig_devil.pieces(src, THORNS, masks, BLOCK, INK)
    taken = np.any(list(masks.values()), 0)
    new = lambda name, *bones: Part(name, bones, BLOCK, INK)
    jaw, tail = new("jaw", "jaw").reach(line=0), new("tail", "hips", "tail1", "tail2", "tail3")
    arm, leg = new("front_near", "chest", "fn1", "fn2", "fn3"), new("hind_near", "hips", "hn1", "hn2", "hn3")
    skin = new("skin", "body", "chest", "hips", "neck", "head")
    arm_far = new("front_far", "ff1", "ff2", "ff3").fill(smooth_shape([(30, 214), (36, 202), (50, 198), (62, 206), (62, 222), (52, 234), (38, 232)]), DARK, 3.0)
    leg_far = new("hind_far", "hips", "hf1", "hf2", "hf3").fill(smooth_shape([(140, 220), (142, 208), (154, 202), (168, 208), (174, 220), (180, 232), (178, 242), (164, 243), (158, 232), (146, 230)]), DARK, 3.0)
    cuts = [(jaw, JAW), (arm, ARM), (leg, LEG), (skin, None), (tail, TAIL), (arm_far, ARM_FAR), (leg_far, LEG_FAR)]
    rig_cut.share(src, cuts, INK_MAX, 3.6, without=taken)
    rig_devil.hand_over(src, skin, [arm, leg, arm_far, leg_far, tail], INK_MAX)
    # Dentro la bocca: in alto segue la testa, in basso la mandibola, cosi' aprendola non resta un vuoto.
    mouth = Part("mouth", ["head", "jaw"], BLOCK, INK)
    mouth.fill([(24, 190), (52, 190), (66, 200), (84, 209), (84, 213), (45, 213), (30, 206), (24, 202)], MOUTH, 3.0)
    # Le palpebre riempiono il cerchio nero dell'occhio, che resta (e' la piega attorno); la riga di quando sono chiuse e' quasi dritta.
    lids = [Part("lid_near", ["lid_near"], BLOCK, INK).fill([(60, 156), (78, 156), (82, 159), (85, 162), (91, 168), (91, 185), (85, 190), (81, 192), (77, 195), (60, 195), (57, 192), (54, 189), (51, 186), (51, 165), (54, 162), (57, 159)], LID, 0.0).fill([(53, 176), (58, 176), (58, 179), (80, 179), (80, 176), (85, 176), (85, 179), (81, 182), (57, 182), (53, 179)], INK, 0.0),
            Part("lid_far", ["lid_far"], BLOCK, INK).fill([(20, 153), (36, 153), (40, 157), (40, 182), (36, 188), (20, 186), (15, 180), (15, 162)], LID, 0.0).fill([(15, 173), (18, 173), (18, 176), (33, 176), (33, 179), (18, 179), (15, 176)], INK, 0.0)]
    under = ["far1", "far2", "far3"]
    parts = [leg_far, tail] + [thorns[t.name] for t in THORNS if t.name.startswith("tail")] + [arm_far] + [thorns[n] for n in under] + [skin, mouth, jaw] \
        + [thorns[t.name] for t in THORNS if t.name.startswith(("back", "side", "cheek"))] + lids[::-1] + [thorns["horn_far"], thorns["horn_near"], leg] + [thorns[n] for n in ("leg1", "leg2", "leg3")] + [arm, thorns["arm1"], thorns["arm2"]]
    rig_dots.sweep(src, parts)
    parts = rig_devil.finish(src, parts, SHAPES, BLOCK, INK, INK_MAX, avoid=EYES)
    EDGES.update(rig_quills.rim(parts, skip=("front_near", "front_far", "hind_near", "hind_far", "arm1", "arm2", "leg1", "leg2", "leg3")))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "skin":
        fore = step(150, 105, x)
        back = step(130, 172, x)
        w.put("chest", fore).put("hips", back).put("body", np.maximum(1 - fore - back, 0.0))
        face = step(112, 74, x) * (1 - step(205, 224, y) * step(20, 44, x))
        w.w *= (1 - face)[:, None]
        w.put("head", face * step(100, 68, x)).put("neck", face * (1 - step(100, 68, x)))
    elif part.name == "mouth":
        low = np.clip((y - (189 + 0.62 * np.maximum(x - 50, 0))) / 14.0, 0, 1)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "tail":
        root = step(200, 186, x)
        w.chain(part.bones[1:], 4.0, 1 - root).add("hips", root)
    elif part.name == "front_far":
        w.leg(part.bones, -4.0, 3.0)
    else:
        w.leg(part.bones[1:], -4.0, 3.0)
        top = {"front_near": step(212, 198, y), "hind_near": step(214, 200, y), "hind_far": step(216, 204, y)}[part.name]
        w.w *= (1 - top)[:, None]
        w.add(part.bones[0], top)


def clips():
    import sys
    return rig_devil_pup.clips(Four(BONES, middle=(108, 178), shoulder=(82, 206), hip=(162, 206), whip=[0.4, 0.33, 0.27]), sys.modules[__name__])
