"""Ricetta di Galoppino (cavalluccio, stadio 1): il cavalluccio di mare seduto sul ricciolo della coda. La pupilla e' un pezzo
a se': gli occhi guardano ognuno dove vuole. Si sforna con python3 tools/rig_bake.py galoppino."""

import rig_moves
import rig_seahorse_spring
from rig_core import Part, smooth_shape, step
from rig_float import Float, off_ground

NAME = "cavalluccio_1"
PICTURE = "cavalluccio_1"
BLOCK = 4.0
INK = (2, 4, 0)
INK_MAX = 0.13
INK_REACH = 7.0
TIDY = True
MINT, BLUE, BLUE_DARK = (112, 228, 180), (38, 76, 212), (24, 50, 136)
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (166, 250), (156, 222)),
    ("trunk", "body", (142, 208), (140, 134)),
    ("head", "trunk", (138, 122), (84, 78)),
    ("snout", "head", (82, 108), (46, 122)),
    ("fin", "head", (136, 48), (186, 26)),
    ("look", "head", (116, 88), (116, 78)),
    ("lid_near", "head", (118, 62), (118, 106)),
    ("lid_far", "head", (54, 68), (54, 98)),
    ("c1", "body", (146, 220), (172, 238)), ("c2", "c1", (172, 238), (204, 220)), ("c3", "c2", (204, 220), (200, 184)), ("c4", "c3", (200, 184), (180, 196)),
]
LOOSE = [("fin", 0.3, 160.0, 9.0)]

HEAD = [(82, 28), (128, 27), (141, 34), (149, 46), (153, 60), (157, 77), (162, 84), (162, 104), (156, 110), (147, 113), (140, 116), (126, 119), (115, 125), (110, 131), (84, 133), (82, 142), (56, 146), (40, 134), (36, 120), (36, 106), (42, 97), (42, 76), (48, 64), (57, 58), (60, 46), (70, 36)]
FIN = [(100, 29.5), (100, 20), (106, 15), (120, 3), (140, 3), (140, 11), (184, 11), (184, 28), (201, 38), (201, 52), (192, 58), (193, 82.6), (157, 82.6), (157, 77), (153, 60), (149, 46), (141, 34), (128, 27)]
IRIS = [(103, 74), (111, 74), (111, 70), (115, 70), (115, 69), (120, 69), (120, 73), (125, 73), (125, 82), (129, 82), (129, 91), (125, 91), (125, 99), (107, 99), (107, 95), (103, 95)]

# La punta arrotolata: si taglia a meta' della riga nera che la divide dal resto del ricciolo, e in alto di traverso alla coda.
CURL = [(172, 160), (190, 160), (198, 172), (192, 191), (190.3, 206), (186, 210), (178, 213), (168, 213), (163, 206), (161, 197), (163, 186), (168, 180), (172, 172.5)]
TAIL = [(120, 218), (132, 212), (140, 206), (152, 204), (156, 198), (163, 190), (166, 168), (178, 166), (256, 160), (256, 256), (120, 256)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    blue = lambda c: c[..., 2] > c[..., 1] * 1.4
    fin = new("fin", ["fin"]).reach(smooth_shape([(116, 40), (118, 20), (146, 24), (160, 50), (162, 76), (140, 70)]))
    fin.take(src, FIN)
    fin.exact = True      # il gradino nero fra pinna e nuca resta alla testa
    head = new("head", ["head", "snout"])
    head.take(src, HEAD)
    head.fill([(100, 70), (132, 70), (132, 100), (100, 100)], MINT)
    # Il ricciolo e' un pezzo a parte, dietro la schiena: quando si srotola non tira con se' il contorno che hanno in comune.
    tail = new("tail", ["trunk", "c1", "c2", "c3", "c4"]).reach(smooth_shape([(128, 226), (122, 212), (132, 198), (142, 200), (148, 214), (146, 234)]), like=blue)
    tail.take(src, TAIL)
    tail.stroke([(163, 218), (172, 219.5), (180, 218.5), (186, 212.5), (191, 205), (191, 192)], 5.0)      # il bordo di dentro del ricciolo, sotto la punta
    # La punta ha il suo pezzo: srotolandosi si stacca dal giro di fuori, e non si tira dietro il nero in mezzo.
    curl = new("curl", ["c3", "c4"]).reach(like=blue, keeps=True)
    curl.take(src, CURL)
    body = new("body", ["trunk"]).reach(smooth_shape([(120, 134), (116, 104), (132, 88), (148, 98), (152, 124), (140, 140)]), like=blue)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [fin, head, tail, curl])
    iris = new("iris", ["look"]).reach(keeps=True, outlined=False)
    iris.take(src, IRIS)
    near = new("lid_near", ["lid_near"])
    near.fill([(98, 70), (106, 62), (130, 62), (140, 70), (140, 105), (137, 108), (100, 108), (97, 105)], BLUE)
    near.stroke([(104, 105), (131, 105)], 4.0)
    far = new("lid_far", ["lid_far"])
    far.fill([(49, 70), (59, 70), (59, 96), (49, 96)], BLUE)
    far.stroke([(50, 95), (58, 95)], 4.0)
    return [fin, tail, curl, body, head, iris, near, far]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        tip = step(92, 74, x) * step(92, 104, y)
        w.put("snout", tip).put("head", 1 - tip)
    elif part.name == "tail":
        # La radice sta con la schiena, il resto si arrotola un osso dopo l'altro.
        root = (1 - step(200, 222, y)) * (1 - step(154, 164, x))
        w.chain(["c1", "c2", "c3"], 3.0, 1 - root)
        w.put("trunk", root)
        tip = (1 - step(184, 206, x)) * (1 - step(186, 198, y))
        w.put("c4", tip * w.w[:, w.index["c3"]]).put("c3", (1 - tip) * w.w[:, w.index["c3"]])
    elif part.name == "curl":
        tip = 1 - step(184, 206, x) * (1 - step(186, 198, y))
        w.put("c4", tip).put("c3", 1 - tip)


def clips():
    made = rig_seahorse_spring.clips(Float(BONES, hip=(166, 250), shoulder=(166, 250), middle=(140, 140)))
    return off_ground(made, BONES, PICTURE, extra=[((201, 45), "fin"), ((193, 84), "fin"), ((184, 11), "fin"), ((210, 246), "c2"), ((150, 252), "c1"), ((219, 205), "c3"), ((190, 169), "c3"), ((214, 180), "c3"), ((168, 185), "c4"), ((170, 206), "c4")])
