"""Ricetta di Scavatorpio (scorpione, stadio 3): la macchina da miniera, con le lastre rivettate, i pistoni nelle zampe e la
palla chiodata in fondo alla coda, che ha un peso suo: parte tardi e quando cala non si ferma.
Si sforna con python3 tools/rig_bake.py scavatorpio."""

import rig_bug
import rig_heavy
import rig_scorpion
import rig_scorpion_machine
from rig_core import Part, dust, ellipse, smooth_shape
from rig_four import Four

NAME = "scorpione_3"
PICTURE = "scorpione_3"
BLOCK = 1.5
INK = (2, 2, 2)
INK_MAX = 0.055
SPUR = 9.0
TIDY = True
# Con la coda colpisce calando la palla (il gesto di "hit").
ROLES = {**rig_bug.ROLES, "tail": rig_bug.ROLES["hit"]}

BONES = [
    ("body", None, (130, 204), (130, 150)),
    ("hips", "body", (146, 190), (166, 150)),
    ("chest", "body", (116, 196), (100, 150)),
    ("head", "chest", (102, 156), (68, 140)),
    ("lid", "head", (86, 146), (86, 158)),
    ("t1", "hips", (172, 164), (198, 154)), ("t2", "t1", (198, 152), (210, 126)), ("t3", "t2", (212, 126), (215, 102)), ("ball", "t3", (213, 102), (204, 56)),
    ("kn1", "chest", (118, 170), (114, 202)), ("kn2", "kn1", (110, 206), (62, 238)),
    ("kf1", "chest", (78, 176), (54, 180)), ("kf2", "kf1", (50, 182), (18, 214)),
    ("fn1", "chest", (128, 180), (128, 210)), ("fn2", "fn1", (128, 210), (126, 232)), ("fn3", "fn2", (126, 232), (142, 243)),
    ("ff1", "chest", (82, 174), (67, 197)), ("ff2", "ff1", (67, 197), (70, 214)), ("ff3", "ff2", (70, 214), (58, 221)),
    ("mn1", "body", (146, 182), (165, 208)), ("mn2", "mn1", (165, 208), (163, 226)), ("mn3", "mn2", (163, 226), (178, 236)),
    ("hn1", "hips", (170, 178), (190, 193)), ("hn2", "hn1", (190, 193), (188, 214)), ("hn3", "hn2", (188, 214), (204, 226)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", 1), ("mn1", "mn2", "mn3", -1), ("hn1", "hn2", "hn3", -1)]
LOOSE = [("t2", 0.06, 150.0, 12.0), ("t3", 0.08, 130.0, 11.0), ("ball", 0.12, 110.0, 9.0)]

# I pezzi veri, seguiti lungo il bordo di fuori della loro riga nera: il contorno resta tutto a chi e' davanti.
TAIL = [(174, 149), (180, 142), (191, 141), (192, 134), (201, 128), (200, 108), (214, 104), (231, 99), (230, 109), (226, 118), (228, 121), (227, 130), (220, 139), (219, 150), (212, 156), (211, 164), (205, 172), (195, 180), (182, 182), (175, 176)]
BALL = [(158, 96), (168, 87), (169, 82), (168, 68), (175, 60), (172, 48), (168, 37), (172, 35), (180, 41), (188, 46), (203, 40), (217, 42), (228, 34), (234, 29), (237, 31), (236, 44), (233, 55), (240, 65), (242, 70), (255, 75), (255, 79), (243, 84), (240, 92), (238, 98), (239, 104), (234, 105), (228, 103), (218, 109), (206, 114), (193, 112), (182, 104), (177, 102), (165, 100)]
HEAD = [(55, 137), (57, 128), (66, 123), (78, 119), (88, 118), (97, 122), (106, 131), (110, 143), (109, 153), (103, 161), (92, 166), (80, 167), (68, 166), (61, 162), (60, 155), (55, 149)]
ARM = [(108, 178), (111, 169), (119, 165), (127, 167), (133, 174), (134, 183), (129, 193), (128, 202), (122, 210), (113, 212), (104, 211), (100, 206), (101, 199), (100, 190), (104, 183)]
CLAW = [(47, 235), (52, 231), (62, 233), (66, 229), (66, 224), (71, 220), (71, 211), (76, 204), (86, 201), (96, 202), (101, 207), (108, 208), (113, 213), (114, 226), (108, 237), (101, 244), (92, 246), (84, 253), (74, 256), (62, 252), (52, 247), (47, 240)]
ARM_FAR = [(48, 176), (51, 166), (58, 162), (66, 165), (76, 167), (80, 178), (74, 187), (66, 191), (56, 192), (54, 182)]
CLAW_FAR = [(2, 188), (10, 179), (18, 174), (24, 175), (28, 170), (36, 168), (42, 173), (50, 174), (56, 181), (57, 190), (54, 201), (46, 208), (41, 209), (42, 217), (36, 227), (27, 230), (21, 227), (20, 233), (14, 236), (6, 231), (1, 218), (2, 206), (7, 196)]
FRONT = [(117, 242), (118, 232), (120, 220), (117, 214), (118, 207), (124, 207), (127, 200), (127, 192), (133, 192), (133, 205), (137, 210), (136, 218), (132, 222), (133, 230), (143, 238), (143, 245), (134, 248), (124, 247)]
FRONT_FAR = [(54, 222), (57, 216), (64, 213), (64, 203), (58, 200), (58, 194), (64, 190), (70, 181), (80, 184), (82, 192), (76, 198), (76, 214), (71, 224), (66, 225), (58, 226)]
MID = [(143, 192), (147, 185), (156, 187), (163, 196), (173, 203), (174, 212), (168, 216), (169, 225), (179, 231), (179, 239), (168, 241), (153, 238), (152, 228), (156, 220), (154, 211), (150, 203)]
HIND = [(170, 184), (174, 178), (186, 181), (194, 187), (200, 189), (200, 197), (194, 202), (194, 214), (205, 220), (206, 227), (198, 230), (179, 227), (177, 219), (179, 206), (180, 200), (173, 194)]
BODY = [(60, 170), (63, 158), (88, 117), (103, 105), (122, 104), (150, 107), (162, 117), (174, 128), (175, 148), (176, 176), (178, 182), (172, 192), (160, 193), (150, 203), (134, 203), (126, 200), (100, 196), (90, 192), (76, 190), (68, 182)]
LIMB, TRUNK = (30, 34, 42), (22, 26, 32)      # le parti nascoste: zampe, corpo
PLATE, RUST_DARK = (66, 72, 86), (72, 32, 22)  # la lamiera e la ruggine in ombra


def build_parts(src):
    dust(src)

    def piece(name, bones, real, hidden=None, color=LIMB):
        """Quello che si vede, e sotto il resto della sua forma, tonda, col suo contorno."""
        part = Part(name, bones, BLOCK, INK)
        part.keeps, part.grow = True, 0.0
        if hidden:
            part.fill(smooth_shape(hidden), color, 4.0)
        return part.take(src, real)
    leg = lambda name, title, real, hidden: piece(title, [f"{name}{k}" for k in (1, 2, 3)], real, hidden)
    ball = piece("ball", ["ball"], BALL)
    tail = piece("tail", ["t1", "t2", "t3"], TAIL, [(154, 168), (154, 154), (164, 146), (180, 146), (190, 158), (188, 174), (176, 180), (162, 178)], RUST_DARK)
    tail.fill(ellipse(214, 98, 13, 16), LIMB, 4.0)
    ff = leg("ff", "front_far", FRONT_FAR, [(63, 196), (66, 180), (74, 170), (86, 170), (90, 180), (84, 194), (74, 200)])
    ff.fill(ellipse(68, 220, 9.5, 5.5), LIMB, 4.0)
    ff.take(src, FRONT_FAR)
    afar = piece("arm_far", ["kf1"], ARM_FAR, [(48, 184), (50, 176), (60, 168), (76, 166), (86, 172), (86, 184), (74, 190), (56, 192)])
    hn = leg("hn", "hind", HIND, [(160, 182), (166, 172), (178, 172), (188, 182), (182, 194), (168, 193)])
    mn = leg("mn", "mid", MID, [(136, 190), (142, 178), (154, 178), (162, 190), (156, 202), (144, 203)])
    fn = leg("fn", "front", FRONT, [(119, 214), (118, 195), (121, 180), (130, 175), (138, 184), (137, 204), (134, 216)])
    far = piece("claw_far", ["kf2"], CLAW_FAR)
    arm = piece("arm", ["kn1", "kn2"], ARM, ellipse(105, 209, 9, 9), RUST_DARK)
    claw = piece("claw", ["kn2"], CLAW)
    head = piece("head", ["head"], HEAD)
    body = Part("body", ["chest", "body", "hips"], BLOCK, INK)
    body.keeps, body.grow = True, 0.0
    body.fill(smooth_shape([(66, 174), (68, 152), (80, 130), (104, 112), (140, 110), (168, 136), (177, 162), (168, 187), (132, 199), (90, 191)]), TRUNK, 4.0)
    # Il collo sotto la testa: due lastre, che si vedono quando la testa si alza o si abbassa.
    body.fill(smooth_shape([(80, 146), (88, 128), (104, 122), (112, 134), (108, 152), (92, 160)]), PLATE, 2.6)
    body.fill(smooth_shape([(70, 172), (74, 158), (86, 156), (98, 164), (94, 178), (80, 182)]), LIMB, 2.6)
    body.take_rest(src, BODY, [tail, ff, afar, ball, far, hn, mn, fn, arm, claw, head])
    # La palla sta davanti a tutto: quando cala picchia davanti alla testa.
    # La zampa lontana e' tutta scura e sottile: resta fuori, se no la chela davanti le porta via lo stinco.
    rig_scorpion.slivers([tail, afar, body, far, hn, mn, fn, arm, head, ball], src, INK_MAX)
    parts = [tail, ff, afar, body, far, hn, mn, fn, arm, claw, head]
    # La palpebra: chiusa e' una riga quasi dritta, inclinata come l'occhio.
    lid = Part("lid", ["lid"], BLOCK / 2, INK)
    lid.fill([(79, 154), (84, 150), (90, 147.5), (92.5, 148.5), (92, 153), (86, 157), (80, 157.5)], (52, 57, 68))
    lid.stroke([(79.5, 156), (86, 154.4), (92.5, 151)], 2.2)
    return parts + [lid, ball]


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (140, 172), (128, 92))
    elif part.name in ("tail", "arm"):
        w.chain(part.bones, 6.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_scorpion_machine.clips(Four(BONES, down=42.0, splay=(30.0, 24.0, -26.0, -26.0), hip=(166, 180)))
    rig_scorpion.above(made, [("body", (130, 204)), ("chest", (116, 196)), ("kn1", (118, 170)), ("kn2", (110, 206))], [(60, 253), (78, 255), (94, 246), (103, 243), (110, 235), (113, 226)], ("kn1", "kn2"), low=1.0)
    return rig_scorpion.above(made, [("body", (130, 204)), ("chest", (116, 196)), ("kf1", (78, 176)), ("kf2", (50, 182))], [(16, 234), (30, 229)], ("kf1", "kf2"), low=-3.0)
