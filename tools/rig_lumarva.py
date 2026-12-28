"""Ricetta di Lumarva (falena, stadio 1): il bruco con la candela in testa. Avanza a onda, la fiamma lo segue
in ritardo e non sta mai ferma. Si sforna con python3 tools/rig_bake.py lumarva."""

import rig_snail
import rig_moves
import rig_moth_candle
from rig_core import Part, ellipse, smooth_shape, step, wipe
from rig_float import Float

NAME = "falena_1"
PICTURE = "falena_1"
BLOCK = 1.0
INK = (34, 18, 4)
INK_MAX = 0.15
SPUR = 6.0
TIDY = True
SKIN, SKIN_DARK = (62, 50, 58), (46, 34, 38)
ROLES = rig_moves.ROLES
LEGS = []
MARKS = (66, 116, 160, 198)

BONES = [
    ("body", None, (140, 212), (105, 200)),
    ("s1", "body", (66, 224), (40, 226)), ("s2", "body", (116, 222), (80, 222)), ("s3", "body", (160, 214), (120, 218)), ("s4", "body", (198, 206), (160, 212)), ("s5", "s4", (218, 204), (250, 202)),
    ("f1", None, (86, 236), (74, 250)), ("ff1", None, (16, 226), (6, 240)), ("f2", None, (152, 232), (144, 244)), ("g2", None, (185, 228), (178, 240)), ("f3", None, (212, 218), (206, 230)),
    ("leaf", "body", (86, 200), (20, 196)),
    ("flame1", "leaf", (61, 121), (60, 96)), ("flame2", "flame1", (62, 94), (66, 62)),
    ("lid_far", "leaf", (21.5, 169), (21.5, 208)), ("lid_near", "leaf", (70.5, 168.5), (70.5, 211)),
]
LOOSE = [("flame1", 0.35, 120.0, 9.0), ("flame2", 0.7, 90.0, 7.0), ("s5", 0.5, 90.0, 8.0)]

HEAD = [(4, 200), (6, 180), (14, 164), (28, 148), (38, 140), (38, 120.5), (60, 121.5), (82, 119), (82, 132), (90, 140), (99, 146), (110, 151), (112, 158), (111.5, 164), (111.5, 178), (109, 191), (106, 201), (99, 210), (90, 218), (79, 225), (60, 228), (40, 228), (26, 225), (14, 218)]
FLAME = [(36, 60), (92, 60), (92, 100), (82, 119.5), (60, 121), (38, 121)]
FEET = {
    "ff1": [(0, 244), (1, 228), (8, 216), (16, 213), (24, 221), (30, 236), (22, 246)],
    "f1": [(66, 256), (67, 244), (73, 233), (84, 228.5), (95, 231), (103, 240), (99, 250), (86, 256)],
    "f2": [(139, 250), (141, 230), (150, 224.5), (160, 228), (165, 240), (157, 250)],
    "g2": [(173, 236), (176, 223), (186, 219.5), (196, 222), (202, 221), (202, 230), (197, 240), (186, 246), (176, 242)],
    "f3": [(204, 220), (208, 214.5), (214, 212.5), (221, 214), (226, 226), (219, 236), (207, 233), (203.5, 229)],
}


def build_parts(src):
    wipe(src, [(50, 82), (56, 82), (56, 88), (50, 88)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    # Sotto, la fiamma finisce stretta attorno allo stoppino: piu' larga spunterebbe di fianco alla candela quando si alza.
    flame = new("flame", ["flame1", "flame2"]).reach(ellipse(60, 122, 11, 7), outlined=False, grow=0.0)
    flame.take(src, FLAME)
    parts.append(flame)
    ff = new("ff1", ["ff1", "s1"]).reach(ellipse(26, 229, 20, 11), grow=0.0)
    ff.take(src, FEET["ff1"])
    parts.append(ff)
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5"])
    # Sotto la testa il collo si abbassa piano (niente punta alla nuca); dietro i piedini la pancia finisce diritta.
    slab.reach(smooth_shape([(22, 228), (20, 204), (36, 182), (68, 166), (90, 155), (106, 151), (120, 153), (126, 190), (116, 226), (70, 236)]),
               [(70, 224), (108, 220), (108, 240.5), (72, 240.5)], [(136, 220), (163, 220), (163, 235), (136, 237.5)], [(173, 220), (197, 218), (197, 228), (176, 235)], [(200, 212), (221, 208), (221, 217), (202, 227)], grow=0.0)
    slab.take(src, [(8, 210), (60, 150), (100, 140), (256, 140), (256, 226), (190, 244), (100, 244), (10, 244)], [HEAD] + list(FEET.values()))
    parts.append(slab)
    for name in ("f3", "g2", "f2", "f1"):
        foot = new(name, [name, "s1", "s2", "s3", "s4"]).reach(exact=name == "f3")
        foot.take(src, FEET[name])
        parts.append(foot)
    head = new("head", ["leaf"])
    head.take(src, HEAD)
    parts.append(head)
    # Occhi chiusi: la palpebra copre anche il cerchio nero, e resta solo una riga corta quasi dritta.
    for name, (cx, cy, rx, ry), line in (("lid_far", (21.5, 188.5, 11.8, 20.5), [(14, 200), (21, 201), (28, 200)]), ("lid_near", (70.5, 190, 20.2, 22.8), [(58, 201.5), (70, 203), (83, 201)])):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), SKIN_DARK)
        lid.fill([(x, min(y, cy + 0.6 * ry)) for x, y in ellipse(cx, cy, rx, ry)], SKIN)
        lid.stroke(line, 2.6)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(216, 236, x)
        rig_snail.slab_weights(w, MARKS, 1 - end)
        w.add("s5", end)
    elif part.name == "flame":
        w.chain(part.bones, 4.0)
    elif part.name in FEET:
        down = step(*{"ff1": (214, 228), "f1": (226, 238), "f2": (224, 236), "g2": (220, 232), "f3": (210, 222)}[part.name], y)
        w.add(part.name, down)
        rest = {b: 0.0 for b in part.bones[1:]}
        if len(rest) == 1:
            w.add("s1", 1 - down)
        else:
            rig_snail.slab_weights(w, MARKS, 1 - down)




def clips():
    return rig_moth_candle.clips(Float(BONES, hip=(200, 220), shoulder=(70, 230), middle=(140, 220)))
