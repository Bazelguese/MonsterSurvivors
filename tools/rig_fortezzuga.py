"""Ricetta di Fortezzuga (tartaruga, stadio 3): la bocca e' una tagliola spalancata, con la lampada
appesa al suo tubo. Si chiude da tutte e due le parti: il muso scende (snout), la mascella sale.
Si sforna con python3 tools/rig_bake.py fortezzuga."""

import rig_heavy
import rig_moves
import rig_turtle
import rig_turtle_fort
import rig_turtle_evolve as evolve
from rig_core import Part, smooth_shape, step

NAME = "tartaruga_3"
PICTURE = "tartaruga_cyborg_3"
BLOCK = 1.0
INK = (12, 13, 12)
INK_MAX = 0.11
SPUR = 5.2
INK_REACH = 6.0
RED = (92, 14, 14)
STEEL = (62, 82, 94)
STEEL_DARK = (30, 38, 42)

BONES = [
    ("body", None, (140, 190), (105, 190)),
    ("hips", "body", (170, 188), (200, 184)),
    ("chest", "body", (112, 190), (80, 190)),
    ("head", "chest", (98, 162), (56, 164)),
    ("snout", "head", (92, 146), (22, 124)),
    ("jaw", "head", (86, 164), (28, 194)),
    ("lid_near", "snout", (76, 127), (76, 143)),
    ("lure1", "head", (56, 166), (34, 166)),
    ("lure2", "lure1", (34, 166), (14, 168)),
    ("lure3", "lure2", (14, 168), (11, 196)),
    ("tail1", "hips", (202, 184), (222, 182)),
    ("tail2", "tail1", (222, 182), (238, 176)),
    ("tail3", "tail2", (238, 176), (251, 158)),
    ("fn1", "chest", (120, 200), (124, 216)),
    ("fn2", "fn1", (124, 216), (118, 232)),
    ("fn3", "fn2", (118, 232), (98, 244)),
    ("ff1", "chest", (58, 200), (60, 212)),
    ("ff2", "ff1", (60, 212), (56, 224)),
    ("ff3", "ff2", (56, 224), (36, 230)),
    ("hn1", "hips", (184, 196), (190, 212)),
    ("hn2", "hn1", (190, 212), (188, 226)),
    ("hn3", "hn2", (188, 226), (172, 236)),
    ("hf1", "hips", (150, 194), (152, 206)),
    ("hf2", "hf1", (152, 206), (150, 217)),
    ("hf3", "hf2", (150, 217), (138, 224)),
]
ROLES = {**rig_moves.ROLES, "emerge": evolve.EMERGE}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("lure1", 0.15, 110.0, 10.0), ("lure2", 0.4, 80.0, 8.0), ("lure3", 0.8, 60.0, 5.0), ("tail1", 0.1, 150.0, 13.0), ("tail2", 0.22, 120.0, 11.0), ("tail3", 0.35, 100.0, 9.0)]

HEAD = [(10, 104), (46, 104), (53, 119), (66, 122.5), (84, 125), (92, 132), (98, 142), (99, 152), (92, 158), (83, 159), (76, 151), (70, 154), (62, 152), (61, 146), (59, 150.5), (54, 149), (52, 143), (50, 147), (44, 147), (43, 137), (40, 131), (27, 129.5), (25, 134), (32, 140), (32, 143), (38, 147), (37, 151), (42, 158), (42, 162), (34, 160), (28, 148), (20, 141), (10, 138)]
JAW = [(18, 184), (28, 186), (31, 189), (32, 180), (37, 179), (38, 171), (42, 170), (43, 181), (41, 188), (35, 193.5), (50, 193.5), (57, 191), (54, 179), (61, 181.5), (66, 186), (71, 179), (77, 170), (81, 162), (88, 158), (92, 168), (90, 181), (84, 191), (74, 199), (63, 203), (57, 209), (40, 209), (20, 198)]
MOUTH = [(22, 128), (46, 128), (80, 150), (85, 164), (68, 190), (50, 197), (26, 196), (30, 176), (38, 168), (36, 158)]
LURE = [(0, 178), (8, 176), (11, 166), (22, 159), (34, 160), (46, 164), (49, 158), (62, 157), (64, 174), (50, 175), (40, 173.5), (28, 169), (20, 171), (17, 178), (22, 184), (22, 200), (0, 203)]
SHELL = [(64, 126), (68, 118), (86, 104), (87, 92), (99, 73), (112, 73), (112, 98), (113, 92), (123, 74), (138, 69), (138, 96), (152, 77), (162, 77), (160, 104), (170, 91), (180, 91), (175, 114), (192, 136), (199, 152), (202, 166), (196, 172), (180, 182), (160, 186), (130, 183), (112, 170), (104, 158), (97, 142), (84, 128)]
TAIL = [(200, 160), (204, 152), (256, 152), (256, 178), (238, 192), (222, 202), (203, 209), (199, 200), (202, 186)]
FRONT = [(84, 256), (84, 238), (97, 226), (99, 216), (107, 212), (107, 202), (112, 195.5), (126, 195.5), (133, 204), (135, 218), (137, 222), (137, 238), (131, 252)]
HIND = [(163, 247), (163, 228), (171, 222), (172, 212), (178, 208), (175, 198), (184, 189.5), (194, 191), (201, 202), (207, 208), (207, 220), (213, 228), (211, 242), (186, 247)]
FRONT_FAR = [(26, 242), (26, 222), (36, 216), (42, 205), (56, 206.5), (72, 206), (76, 214), (76, 235), (60, 242)]
HIND_FAR = [(131, 213), (146, 211), (161, 209), (166, 214), (164, 224), (156, 234), (142, 234), (131, 228)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2", "tail3"]).reach(smooth_shape([(186, 176), (200, 162), (210, 172), (210, 200), (196, 204), (184, 194)]))
    tail.take(src, TAIL)
    parts.append(tail)

    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(134, 216), (138, 196), (150, 188), (162, 194), (165, 214), (150, 228)]))
    hf.take(src, HIND_FAR)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(44, 212), (46, 196), (58, 188), (72, 194), (76, 212), (60, 222)]))
    ff.grow = 1.5      # niente tallone nascosto: da piegata spunterebbe sotto la pancia
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    # Il corpo corazzato, col collo che continua sotto la mascella e sotto il muso.
    belly = new("belly", ["chest", "body", "hips", "head"])
    belly.reach(smooth_shape([(62, 200), (66, 176), (74, 150), (84, 132), (104, 132), (130, 166), (170, 176), (198, 164), (204, 184), (196, 204), (150, 212), (90, 212)]))
    belly.take_rest(src, [(56, 122), (112, 122), (204, 160), (206, 212), (160, 216), (100, 222), (72, 214), (56, 208)], [tail, hf, ff])
    parts.append(belly)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(176, 206), (176, 192), (186, 182), (198, 190), (204, 208), (188, 216)]))
    hn.take(src, HIND)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(108, 208), (108, 194), (120, 184), (132, 192), (134, 212), (120, 220)]))
    fn.take(src, FRONT)
    parts.append(fn)

    shell = new("shell", ["body"])
    shell.take(src, SHELL)
    parts.append(shell)

    mouth = new("mouth", ["snout", "jaw", "head"]).reach(keeps=True)
    mouth.fill([(28, 128), (50, 130), (84, 146), (90, 164), (76, 186), (56, 200), (32, 199), (40, 176), (42, 158)], RED)
    mouth.take(src, MOUTH)
    parts.append(mouth)
    lure = new("lure", ["lure1", "lure2", "lure3"]).reach(grow=0.0, keeps=True)
    lure.take(src, LURE)
    parts.append(lure)
    jaw = new("jaw", ["jaw"]).reach(smooth_shape([(78, 172), (82, 158), (94, 154), (98, 168), (90, 186)]), line=2.6)
    jaw.take(src, JAW)
    parts.append(jaw)
    head = new("head", ["snout", "head"]).reach(line=2.6)
    head.take(src, HEAD)
    parts.append(head)

    lid = Part("lid_near", ["lid_near"], BLOCK, INK)
    lid.fill([(68, 127), (83, 127), (84, 142), (69, 142)], STEEL, 1.6)
    lid.stroke([(70, 139), (82, 139)], 1.6, STEEL_DARK)
    parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "belly":
        rig_heavy.trunk(w, (150, 186), (134, 104))
        up = step(108, 90, x) * step(206, 188, y) * 0.8
        w.w *= (1 - up)[:, None]
        w.add("head", up)
    elif part.name in ("tail", "lure"):
        w.chain(part.bones, 3.0)
    elif part.name == "mouth":
        # In mezzo sta ferma, sopra segue il muso, sotto la mascella.
        up, low = step(166, 142, y), step(166, 186, y)
        w.put("snout", up).put("jaw", low).put("head", 1 - up - low)
    elif part.name == "head":
        back = step(84, 98, x)
        w.put("head", back).put("snout", 1 - back)
    else:
        w.leg(part.bones, -5.0, 1.0)


def clips():
    r = rig_turtle.Shell(BONES, bite=35.0, snout=19.0, wide=0.2, down=16.0, splay=(14.0, 10.0, -7.0, -5.0), whip=(0.3, 0.32, 0.38))
    return {**rig_turtle_fort.clips(r), evolve.EMERGE: evolve.raise_gates(r)}
