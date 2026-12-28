"""Ricetta di Ferruga (tartaruga, stadio 1): testa grossa col becco, guscio a piastre rigido, coda
corta. Nel disegno le zampe sono tre: la quarta sta nascosta dietro quella di dietro.
Si sforna con python3 tools/rig_bake.py ferruga."""

import rig_heavy
import rig_moves
import rig_turtle
import rig_turtle_cub
from rig_core import Part, cut, ellipse, moved, smooth_shape, step

NAME = "tartaruga_1"
PICTURE = "tartaruga_cyborg_1"
BLOCK = 1.0
INK = (4, 5, 7)
INK_MAX = 0.10
SPUR = 5.2
INK_REACH = 7.0
RED = (92, 2, 26)
STEEL = (96, 100, 112)
STEEL_DARK = (44, 46, 54)

BONES = [
    ("body", None, (160, 190), (125, 190)),
    ("hips", "body", (185, 188), (210, 184)),
    ("chest", "body", (115, 190), (85, 190)),
    ("head", "chest", (100, 152), (30, 140)),
    ("jaw", "head", (76, 158), (18, 164)),
    ("crest", "head", (96, 118), (108, 100)),
    ("lid_near", "head", (69, 113.5), (69, 137)),
    ("tail1", "hips", (212, 184), (232, 192)),
    ("tail2", "tail1", (232, 192), (249, 166)),
    ("fn1", "chest", (120, 190), (126, 214)),
    ("fn2", "fn1", (126, 214), (120, 234)),
    ("fn3", "fn2", (120, 234), (95, 244)),
    ("ff1", "chest", (56, 188), (56, 206)),
    ("ff2", "ff1", (56, 206), (50, 222)),
    ("ff3", "ff2", (50, 222), (26, 230)),
    ("hn1", "hips", (194, 194), (198, 212)),
    ("hn2", "hn1", (198, 212), (194, 228)),
    ("hn3", "hn2", (194, 228), (172, 237)),
    ("hf1", "hips", (190, 184), (194, 202)),
    ("hf2", "hf1", (194, 202), (190, 218)),
    ("hf3", "hf2", (190, 218), (168, 227)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail1", 0.2, 130.0, 12.0), ("tail2", 0.4, 100.0, 10.0), ("crest", 0.15, 260.0, 16.0)]

HEAD = [(0, 90), (112, 90), (109, 100), (106, 106), (101, 113), (101, 120), (108, 124), (122, 126), (122, 134), (113, 141), (115, 150), (111, 160), (107, 172), (96, 181), (84, 185), (60, 187), (40, 182), (0, 182)]
JAW = [(8, 146), (14, 144), (18, 148), (18, 155), (24, 157.5), (28, 161), (45, 161), (59, 158.5), (64, 152), (71, 150), (80, 154), (87, 163), (83, 171), (75, 173), (67, 178), (40, 183), (18, 180), (6, 166)]
MOUTH = [(9, 139), (20, 139), (42, 141), (64, 149), (66, 153), (60, 158.5), (45, 161), (28, 161), (24, 157.5), (19, 156), (18, 148), (10, 145)]
SHELL = [(104, 124), (106, 104), (110, 94), (118, 83), (136, 83), (136, 92), (150, 83), (162, 85), (162, 98), (178, 96), (190, 98), (189, 114), (208, 115), (209, 135), (217, 140), (217, 150), (212, 156), (217, 162), (215, 172), (207, 182), (197, 189), (172, 194.5), (150, 192.5), (130, 185), (118, 175), (108, 165), (106, 150)]
TAIL = [(211, 158), (220, 154), (256, 154), (256, 200), (234, 215), (218, 215), (217, 204), (214, 191), (204, 184), (214, 172)]
HIND = [(154, 250), (154, 222), (170, 212), (172, 200), (176, 193), (196, 188), (207, 186), (214, 192), (219, 204), (221, 214), (221, 250)]
# La quarta zampa e' una copia di questa: solo la zampa, senza il lembo di pancia che le sta davanti.
HIND_ALONE = [(157, 246), (155, 230), (160, 221), (164, 212), (169, 206), (171, 199), (178, 192), (190, 189), (203, 190), (212, 198), (217, 208), (219, 222), (217, 236), (206, 246)]
FRONT = [(78, 256), (78, 232), (94, 220), (100, 212), (99, 200), (104, 186), (116, 178), (128, 180), (141, 188), (147, 196), (148, 224), (147, 242), (128, 254)]
FRONT_FAR = [(12, 242), (12, 220), (28, 210), (31, 190), (38, 182), (48, 184), (60, 196), (72, 211), (76, 220), (70, 242)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(197, 178), (204, 164), (217, 156), (228, 168), (228, 208), (218, 214), (204, 206)]))
    tail.like = lambda rgb: rgb.max(-1) < 0.27
    tail.take(src, TAIL)
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND_ALONE), -4, -10, (0.62, 0.62, 0.66))
    parts.append(hf)

    ff = new("front_far", ["chest", "ff1", "ff2", "ff3"]).reach(smooth_shape([(35, 200), (43, 184), (55, 174), (70, 180), (76, 200), (66, 214)]))
    ff.grow = 1.5      # niente tallone nascosto: da piegata spunterebbe sotto la pancia
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    # Collo, petto e pancia: continuano sotto la testa e sotto il guscio.
    belly = new("belly", ["chest", "body", "hips", "head"])
    belly.reach(smooth_shape([(46, 184), (54, 160), (70, 136), (90, 112), (108, 100), (126, 112), (132, 150), (170, 170), (206, 170), (213, 192), (200, 209), (176, 221), (150, 226), (122, 225), (100, 221), (78, 212)]))
    belly.like = lambda rgb: rgb.max(-1) < 0.27      # niente riflessi delle unghie
    belly.grow = 1.5      # di piu', davanti alla zampa ne spunterebbe un pezzetto
    belly.take_rest(src, [(36, 172), (214, 172), (214, 226), (74, 226), (60, 206)], [tail, ff])
    parts.append(belly)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(178, 200), (180, 184), (194, 174), (208, 180), (214, 198), (198, 210)]), outlined=False)
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(102, 194), (106, 176), (120, 166), (136, 174), (144, 194), (124, 206)]), outlined=False)      # niente riga nascosta: sulla pancia sembrerebbe un gancio
    fn.take(src, FRONT)
    parts.append(fn)

    shell = new("shell", ["body"]).reach(smooth_shape([(103, 130), (105, 118), (111, 111), (124, 106), (134, 130), (132, 178), (120, 178), (108, 168), (103, 150)]), grow=4.0)
    shell.take(src, SHELL)
    parts.append(shell)

    # Il fondo rosso segue la mascella, se no chiudendosi spunterebbe di sotto.
    mouth = new("mouth", ["head", "jaw"]).reach(keeps=True)
    mouth.fill([(12, 143), (40, 142), (66, 149), (76, 158), (66, 171), (26, 172), (15, 162)], RED, 2.0)
    mouth.take(src, MOUTH)
    parts.append(mouth)
    jaw = new("jaw", ["jaw"])
    jaw.reach(smooth_shape([(66, 156), (76, 150), (88, 156), (90, 168), (76, 174)]))
    jaw.take(src, JAW)
    parts.append(jaw)
    head = new("head", ["head", "crest", "jaw"])
    head.take(src, HEAD, [JAW, MOUTH])
    parts.append(head)

    # La saracinesca della lampada.
    lid = Part("lid_near", ["lid_near"], BLOCK, INK)
    lid.fill(ellipse(69, 125.5, 10.5, 11.5), STEEL, 2.0)
    lid.stroke([(60, 124), (78, 124)], 1.6, STEEL_DARK)
    parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "belly":
        rig_heavy.trunk(w, (166, 200), (136, 104))
        up = step(182, 160, w.y) * step(122, 104, w.x) * 0.7
        w.w *= (1 - up)[:, None]
        w.add("head", up)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "head":
        back = step(94, 112, w.x) * step(128, 112, w.y) * 0.7
        # La pelle sotto il mento va dietro alla mascella.
        chin = step(170, 180, w.y) * step(84, 58, w.x)
        w.put("crest", back).put("jaw", chin).put("head", 1 - back - chin)
    elif part.name == "mouth":
        low = step(151, 160, w.y) * step(74, 62, w.x)
        w.put("jaw", low).put("head", 1 - low)
    else:
        rig_turtle.pillar(w, part.bones[-3:])
        if part.name == "front_far":
            # La spalla resta attaccata al petto: girando con la gamba spunterebbe davanti, sotto il mento.
            held = step(210, 190, w.y) * 0.9
            w.w *= (1 - held)[:, None]
            w.add("chest", held)


def clips():
    return rig_turtle_cub.clips(rig_turtle.Shell(BONES, bite=22.0, gape=12.0, wide=1.4, down=16.0, splay=(30.0, 24.0, -24.0, -20.0), whip=(0.5, 0.5)))
