"""Ricetta di Elmuga (tartaruga, stadio 2): corna sul guscio, coda corazzata lunga, becco e mascella
di metallo. La quarta zampa, che nel disegno non c'e', sta nascosta dietro quella di dietro.
Si sforna con python3 tools/rig_bake.py elmuga."""

import rig_heavy
import rig_moves
import rig_turtle
import rig_turtle_machine
from rig_core import Part, cut, ellipse, moved, smooth_shape, step

NAME = "tartaruga_2"
PICTURE = "tartaruga_cyborg_2"
BLOCK = 1.0
INK = (8, 9, 12)
INK_MAX = 0.10
SPUR = 5.2
INK_REACH = 6.0
RED = (92, 14, 26)
STEEL = (112, 112, 128)
STEEL_DARK = (40, 46, 66)

BONES = [
    ("body", None, (140, 200), (105, 200)),
    ("hips", "body", (165, 198), (190, 196)),
    ("chest", "body", (102, 200), (70, 200)),
    ("head", "chest", (90, 170), (20, 160)),
    ("jaw", "head", (66, 175), (18, 179)),
    ("crest", "head", (78, 146), (98, 150)),
    ("lid_near", "head", (60.5, 141), (60.5, 163)),
    ("tail1", "hips", (184, 190), (208, 186)),
    ("tail2", "tail1", (208, 186), (230, 178)),
    ("tail3", "tail2", (230, 178), (250, 150)),
    ("fn1", "chest", (104, 194), (112, 216)),
    ("fn2", "fn1", (112, 216), (106, 236)),
    ("fn3", "fn2", (106, 236), (82, 245)),
    ("ff1", "chest", (48, 196), (50, 212)),
    ("ff2", "ff1", (50, 212), (44, 226)),
    ("ff3", "ff2", (44, 226), (24, 232)),
    ("hn1", "hips", (168, 200), (174, 216)),
    ("hn2", "hn1", (174, 216), (170, 230)),
    ("hn3", "hn2", (170, 230), (148, 237)),
    ("hf1", "hips", (162, 190), (168, 206)),
    ("hf2", "hf1", (168, 206), (164, 220)),
    ("hf3", "hf2", (164, 220), (142, 227)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail1", 0.12, 140.0, 13.0), ("tail2", 0.25, 110.0, 11.0), ("tail3", 0.4, 90.0, 9.0), ("crest", 0.1, 300.0, 18.0)]

HEAD = [(0, 114), (76, 114), (76, 126), (92, 126), (93, 141), (104, 147), (103, 156), (97, 160), (106, 165), (104, 172), (98, 176), (97, 182), (90, 191), (78, 197), (56, 199.5), (40, 197), (28, 193.5), (0, 193.5)]
JAW = [(10, 168), (15, 166), (19, 171), (22, 174), (40, 174.5), (56, 173), (62, 170), (70, 175), (72, 184), (65, 189), (40, 191), (28, 190), (14, 184), (12, 176)]
MOUTH = [(13, 165), (20, 165), (38, 165), (46, 167), (59, 169.5), (60, 172.5), (50, 175), (24, 175), (19, 171)]
SHELL = [(78, 130), (78, 112), (92, 90), (110, 86), (110, 132), (112, 116), (124, 96), (142, 93), (142, 106), (138, 128), (146, 110), (164, 102), (165, 116), (158, 138), (170, 146), (178, 153), (193, 153), (193, 166), (191, 178), (181, 190), (160, 199.5), (140, 201.5), (120, 197), (106, 186), (99, 176), (96, 160), (90, 144)]
TAIL = [(172, 192), (184, 182), (190, 170), (192, 164), (206, 160), (212, 148), (256, 140), (256, 182), (232, 204), (206, 212), (189, 212), (186, 202)]
HIND = [(135, 248), (135, 228), (146, 219), (151, 214), (150, 204), (158, 198), (176, 194), (187, 201), (191, 212), (194, 228), (190, 243), (170, 249)]
# La zampa di dietro senza la riga della pancia: e' quella che si copia per la quarta zampa.
HIND_ALONE = [(135, 248), (135, 229), (141, 224.5), (149, 222), (152, 213), (152, 205), (158, 198), (176, 194), (187, 201), (191, 212), (194, 228), (190, 243), (170, 249)]
FRONT = [(68, 256), (68, 234), (84, 222), (88, 210), (85, 198), (90, 186), (100, 181), (112, 185), (124, 193), (131, 204), (130, 228), (126, 247), (112, 256)]
FRONT_FAR = [(12, 242), (12, 220), (24, 211), (26, 198), (32, 191), (48, 194), (56, 203), (64, 214), (67, 222), (62, 242)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2", "tail3"]).reach(smooth_shape([(166, 184), (182, 172), (196, 172), (200, 202), (184, 208), (168, 200)]))
    tail.take(src, TAIL)
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND_ALONE), 1, -6, (0.62, 0.62, 0.66))
    parts.append(hf)

    ff = new("front_far", ["chest", "ff1", "ff2", "ff3"]).reach(smooth_shape([(32, 206), (38, 190), (49, 181), (62, 188), (67, 208), (58, 220)]))
    ff.grow = 1.5      # niente tallone nascosto: da piegata spunterebbe sotto la pancia
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    belly = new("belly", ["chest", "body", "hips", "head"])
    belly.reach(smooth_shape([(44, 200), (46, 178), (58, 154), (76, 136), (94, 130), (110, 142), (120, 176), (150, 184), (184, 178), (190, 200), (184, 212), (168, 220), (148, 224.5), (118, 225), (96, 224), (78, 219), (60, 210)]))
    belly.like = lambda rgb: rgb.max(-1) < 0.3      # niente riflessi delle unghie
    belly.grow = 2.0
    belly.take_rest(src, [(28, 184), (190, 184), (190, 224.6), (88, 224.6), (62, 215)], [tail, ff])
    parts.append(belly)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(154, 206), (156, 190), (168, 180), (182, 186), (190, 204), (172, 216)]), outlined=False)
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(88, 200), (92, 182), (104, 172), (120, 180), (128, 200), (108, 212)]), outlined=False)      # niente riga nascosta: sulla pancia sembrerebbe un gancio
    fn.take(src, FRONT)
    parts.append(fn)

    shell = new("shell", ["body"]).reach(smooth_shape([(80, 132), (92, 126), (106, 136), (112, 160), (112, 186), (102, 182), (92, 168), (82, 150)]), grow=4.0)
    shell.take(src, SHELL)
    parts.append(shell)

    # Il fondo rosso e la pelle sotto il mento seguono la mascella, che si chiude davvero.
    mouth = new("mouth", ["head", "jaw"]).reach(keeps=True)
    mouth.fill([(14, 167), (38, 166), (60, 169), (68, 176), (60, 185), (26, 186), (16, 178)], RED, 2.0)
    mouth.take(src, MOUTH)
    parts.append(mouth)
    jaw = new("jaw", ["jaw"]).reach(smooth_shape([(56, 176), (64, 168), (76, 172), (78, 184), (66, 188)]))
    jaw.take(src, JAW)
    parts.append(jaw)
    head = new("head", ["head", "crest", "jaw"])
    head.take(src, HEAD, [JAW, MOUTH])
    parts.append(head)

    lid = Part("lid_near", ["lid_near"], BLOCK, INK)
    lid.fill(ellipse(60.5, 152.5, 10.0, 11.0), STEEL, 2.0)
    lid.stroke([(52, 151), (69, 151)], 1.6, STEEL_DARK)
    parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "belly":
        rig_heavy.trunk(w, (146, 180), (122, 92))
        up = step(200, 178, w.y) * step(108, 90, w.x) * 0.7
        w.w *= (1 - up)[:, None]
        w.add("head", up)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "head":
        back = step(84, 98, w.x) * 0.7
        chin = step(187, 194, w.y) * step(80, 56, w.x)
        w.put("crest", back).put("jaw", chin).put("head", 1 - back - chin)
    elif part.name == "mouth":
        low = step(171, 178, w.y) * step(66, 57, w.x)
        w.put("jaw", low).put("head", 1 - low)
    else:
        rig_turtle.pillar(w, part.bones[-3:])
        if part.name == "front_far":
            # La spalla resta attaccata al petto: girando con la gamba spunterebbe davanti, sotto il mento.
            held = step(214, 196, w.y) * 0.9
            w.w *= (1 - held)[:, None]
            w.add("chest", held)


def clips():
    return rig_turtle_machine.clips(rig_turtle.Shell(BONES, bite=11.0, gape=6.0, wide=2.0, down=15.0, splay=(15.0, 26.0, -22.0, -18.0), whip=(0.3, 0.32, 0.38), late=0.02))
