"""Ricetta di Tifoclo, il colibri' che sotto e' una tromba d'aria (stadio 3). Ogni penna delle ali e' un osso;
il vortice si torce e i suoi anelli di vento girano attorno.
Si sforna con python3 tools/rig_bake.py tifoclo."""

import rig_bird
import rig_bird_storm
from rig_bird import Bird
from rig_core import Part, ellipse, poly_mask, step

NAME = "colibri_vortice_3"
PICTURE = "colibri_vortice_3"
BLOCK = 1.0
INK = (16, 13, 0)
INK_MAX = 0.17
INK_REACH = 4.0
SPUR = 5.0
TIDY = True
NAVY = (40, 46, 60)
FACE = (212, 219, 238)
# Da elite: come avanza (prowl).
ROLES = {**rig_bird.ROLES, "prowl": "incede"}
FLOATS = True
LEGS = []

# Le penne: attacco, punta, contorno, e quanto sentono l'ala.
RIGHT = {
    "f1": ((127, 100), (126, 40), [(119, 98), (118, 90), (121, 60), (123, 38), (130, 38), (133, 58), (138, 58), (137, 80), (133, 90), (131, 103), (127, 103)], 0.45),
    "f2": ((141, 104), (165, 40), [(134, 104), (136, 98), (150, 64), (161, 37), (169, 37), (169, 72), (160, 90), (153, 100), (146, 105), (143, 107)], 0.62),
    "f3": ((146, 112), (208, 52), [(143, 107), (146, 105), (160, 92), (204, 48), (212, 48), (211, 62), (203, 80), (172, 104), (160, 107.5), (154, 112), (148, 115)], 0.78),
    "f4": ((149, 118), (241, 82), [(148, 115), (154, 112), (160, 107.5), (200, 92), (236, 79), (244, 79), (244, 90), (219, 104), (219, 112), (180, 121), (152, 122), (150, 120)], 0.92),
    "f5": ((150, 127), (253, 122), [(150, 122), (175, 121.5), (205, 119), (240, 118), (256, 117), (256, 126), (226, 137), (210, 142), (170, 139), (156, 134), (150, 133)], 1.05),
}
LEFT = {
    "g1": ((68, 102), (48, 68), [(46, 65), (52, 66), (60, 77), (66, 84), (66, 104), (60, 103), (50, 92), (54, 88), (46, 72)], 0.6),
    "g2": ((64, 112), (24, 94), [(20, 91), (28, 91), (46, 99), (66, 105), (68, 112), (48, 121), (42, 118), (34, 114), (34, 109), (22, 98)], 0.8),
    "g3": ((66, 131), (12, 128), [(8, 125), (36, 124.5), (56, 122), (60, 126), (62, 136), (56, 138), (44, 143), (30, 141), (32, 136), (22, 136), (9, 130)], 1.0),
}
BEAK = [(1, 154), (2, 151), (8, 147), (24, 134), (40, 122.5), (56, 109), (64, 103.5), (72, 97), (77, 98), (81, 105), (80, 111), (72, 117), (64, 122.5), (56, 127.5), (40, 138.5), (24, 149), (8, 155.5)]
BONES = [
    ("body", None, (112, 140), (108, 112)),
    ("head", "body", (98, 112), (82, 84)),
    ("crest", "head", (88, 74), (96, 38)),
    ("lid", "head", (89, 87), (89, 104)),
    ("twist1", "body", (118, 158), (128, 190)),
    ("twist2", "twist1", (128, 190), (145, 220)),
    ("twist3", "twist2", (145, 220), (163, 246)),
    ("gust1", "twist1", (124, 184), (124, 204)),
    ("gust2", "twist2", (145, 218), (145, 236)),
    ("gust3", "twist3", (161, 242), (161, 254)),
]
for _name, (_root, _tip, _, _) in {**RIGHT, **LEFT}.items():
    BONES.append((_name, "body", _root, _tip))
LOOSE = [("crest", 0.2, 120.0, 5.0), ("twist2", 0.12, 70.0, 7.0), ("twist3", 0.2, 60.0, 6.0)]
LOOSE += [(name, 0.15, 160.0, 12.0) for name in (*RIGHT, *LEFT)]
BIRD = Bird(wings=[((n,), 1.0, 26.0 * v[3], v[3], 0.22 * i) for i, (n, v) in enumerate(RIGHT.items())] + [((n,), -1.0, 26.0 * v[3], v[3], 0.2 + 0.22 * i) for i, (n, v) in enumerate(LEFT.items())],
            beats=6, hover=8.0, down=46.0, twister=True, limp=-46.0, dive=36.0, ruffle=0.22)

# Gli anelli di vento: dietro il corpo i lobi, davanti la fascia bianca.
GUST1 = [[(66, 164), (86, 164), (86, 170), (94, 178), (95, 184), (105, 188), (108, 193), (113, 194), (113, 200), (86, 205), (66, 204)],
         [(145, 142), (176, 142), (177, 168), (168, 178), (158, 182), (162, 184), (162, 193), (154, 196), (152, 180), (145, 174), (149, 166), (148, 154)]]
BAND1 = [(112, 193), (128, 190), (140, 182), (147, 175), (152, 172), (166, 166), (160, 178), (150, 180), (136, 188), (124, 195), (113, 199)]
GUST2 = [[(96, 216), (96, 204), (116, 200), (120, 206), (127, 212), (128, 217), (136, 220), (140, 226), (147, 229), (152, 232), (140, 239), (140, 246), (116, 246), (108, 226)],
         [(156, 196), (184, 196), (184, 216), (170, 226), (160, 230), (158, 222), (156, 214), (155, 204)], [(174, 224), (180, 224), (180, 234), (174, 234)]]
BAND2 = [(146, 229), (150, 225), (160, 219), (166, 222), (160, 230), (152, 234), (144, 236)]
GUST3 = [[(142, 240), (156, 239), (162, 247), (166, 247), (166, 240), (164, 233), (180, 231), (180, 250), (160, 256), (142, 252)]]

# La tromba d'aria sotto le due fasce bianche.
UNDER = [[(108, 190), (124, 186), (145, 172), (151, 168), (155, 176), (156, 184), (140, 194), (122, 202), (114, 200)],
         [(140, 224), (156, 214), (161, 219), (165, 229), (158, 236), (150, 236), (144, 231)]]


def build_parts(src):
    ink = src[..., :3].max(-1) < 0.13

    def lobes(name, bone, shapes):
        part = Part(name, [bone], BLOCK, (92, 100, 116)).reach(outlined=False, grow=8.0, keeps=True)
        for shape in shapes:
            part.take_mask(src, (poly_mask(shape) > 0.5) & ~ink)
        return part

    feather = lambda name, spec, inner: Part(name, [name], BLOCK, INK).reach(inner, line=3.4, grow=6.0).take(src, spec[2])
    right = [feather(n, v, ellipse(v[0][0], v[0][1], 8, 8)) for n, v in RIGHT.items()]
    left = [feather(n, v, ellipse(v[0][0], v[0][1], 6, 6)) for n, v in LEFT.items()]
    back = [lobes("gust1b", "gust1", GUST1), lobes("gust2b", "gust2", GUST2), lobes("gust3b", "gust3", GUST3)]
    front = [lobes("gust1", "gust1", [BAND1]), lobes("gust2", "gust2", [BAND2])]
    beak = Part("beak", ["head"], BLOCK, INK).reach(line=3.4, grow=5.0, ink_reach=2.2).take(src, BEAK)
    body = Part("body", ["body", "head", "crest", "twist1", "twist2", "twist3"], BLOCK, INK).reach(*UNDER, line=3.4, grow=0.0, shade=0.95)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], back + right + left + front + [beak])
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill([(81, 100), (82, 93), (86, 87.5), (92, 85), (96.5, 87), (97, 94), (94, 101), (89, 105.5), (83, 105)], FACE)
    lid.stroke([(82, 100), (89, 98.6), (96, 95.5)], 2.6, NAVY)
    return back + right[::-1] + left + [body, lid, beak] + front


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        # Testa: sopra una linea che scende dalla nuca al becco.
        edge = 112 + (110 - x) * 0.28
        # In alto le penne del ciuffo vanno piu' indietro della nuca: anche le loro punte seguono la testa.
        back = 20 * step(98, 84, y)
        up = step(edge + 6, edge - 8, y) * step(118 + back, 104 + back, x)
        tuft = up * step(80, 58, y)
        d1, d2, d3 = step(152, 172, y), step(184, 202, y), step(216, 230, y)
        down = 1 - up
        w.put("crest", tuft).put("head", up - tuft).put("twist3", down * d3).put("twist2", down * (d2 - d3)).put("twist1", down * (d1 - d2)).put("body", down * (1 - d1))


def clips():
    return rig_bird.clips(BIRD, None, rig_bird_storm.own)
