"""Ricetta di Ciclomeda, la medusa-ciclope (stadio 3). La campana che si stringe e si
allarga coi suoi quattro lembi, l'occhio che guarda in giro, dieci tentacoli a tre ossa che
arrivano sempre un po' dopo. Si sforna con python3 tools/rig_bake.py medusa."""

import numpy as np

import rig_jelly
from rig_core import RES, Part, creep, ellipse, grid, poly_mask, segment_distance, spread, step, wipe
from rig_float import lay_down

# Da elite: come avanza (prowl).
ROLES = {**rig_jelly.ROLES, "prowl": "incede"}
NAME = "medusa_ciclope_3"
PICTURE = "medusa_ciclope_3"
BLOCK = 2.0

INK = (0, 0, 0)
NAVY = (59, 73, 121)
DEEP = (24, 33, 62)
MID = (72, 95, 150)
LID_DARK = (46, 58, 101)
PALE = (140, 166, 242)
SCLERA = (148, 172, 248)

# Tentacoli, dal piu' lontano: linea di mezzo (attacco, due snodi, punta), mezza grossezza, colore.
TENTACLES = {
    "t11": ([(134, 146), (137, 162), (139, 176), (140, 190)], 6.0, MID),
    "t5": ([(112, 140), (112, 168), (113, 198), (118, 224)], 7.0, MID),
    "t4": ([(101, 140), (101, 162), (101, 182), (102, 201)], 8.0, PALE),
    "t9": ([(178, 140), (186, 162), (194, 184), (202, 205)], 9.5, MID),
    "t7": ([(150, 150), (155, 176), (161, 196), (168, 213)], 8.5, MID),
    "t1": ([(46, 122), (43, 152), (32, 178), (14, 201)], 10.5, PALE),
    "t10": ([(186, 120), (192, 150), (214, 180), (240, 203)], 11.5, PALE),
    "t8": ([(168, 150), (176, 178), (186, 204), (198, 226)], 10.5, PALE),
    "t3": ([(88, 142), (87, 176), (86, 206), (79, 240)], 9.5, MID),
    "t2": ([(64, 148), (59, 180), (46, 208), (25, 234)], 13.0, PALE),
    "t6": ([(120, 142), (123, 176), (132, 210), (143, 243)], 14.0, PALE),
}
BONES = [
    ("body", None, (116, 118), (116, 60)),
    ("bell", "body", (116, 118), (116, 30)),
    ("rim1", "bell", (48, 100), (14, 122)),
    ("rim2", "bell", (68, 132), (60, 166)),
    ("rim3", "bell", (156, 130), (158, 166)),
    ("rim4", "bell", (182, 98), (226, 114)),
    ("eye", "bell", (101, 93), (101, 70)),
    ("lid", "bell", (108, 44), (108, 106)),
    ("lid_low", "bell", (108, 142), (108, 106)),
]
for _name, (_line, _, _) in TENTACLES.items():
    BONES += [(f"{_name}a", "body", _line[0], _line[1]), (f"{_name}b", f"{_name}a", _line[1], _line[2]), (f"{_name}c", f"{_name}b", _line[2], _line[3])]
FLOATS = True
LEGS = []
LOOSE = [(f"{t}{k}", much, spring, brake) for t in TENTACLES for k, much, spring, brake in (("a", 0.2, 80.0, 9.0), ("b", 0.5, 55.0, 7.0), ("c", 0.9, 38.0, 5.5))]

BELL = [(6, 127), (6, 108), (18, 94), (27, 78), (38, 62), (52, 42), (64, 32), (80, 21), (97, 14), (132, 14), (152, 22), (170, 34), (188, 50), (202, 70), (208, 86),
        (222, 90), (233, 104), (233, 116), (222, 133), (197, 133), (194, 128), (182, 129), (175.5, 138), (175.5, 160), (170, 170.5), (148, 170.5), (142, 167),
        (134, 157), (122, 149.5), (99, 149.5), (88, 156), (76, 167), (71, 170.5), (52, 170.5), (47, 166), (47, 138), (44, 133.5), (38, 137.5), (24, 137.5)]


def build_parts(src):
    wipe(src, [(74, 179), (78, 179), (78, 188), (74, 188)])
    parts = []
    x, y = grid()
    spots = np.stack([x.ravel(), y.ravel()], 1)
    names = list(TENTACLES)
    # Ogni pixel sotto la campana va al tentacolo a cui e' piu' vicino, contando quanto e' grosso.
    far = np.stack([np.min([segment_distance(spots, line[k], line[k + 1]) for k in range(3)], 0) / wide for line, wide, _ in TENTACLES.values()])
    owner = far.argmin(0).reshape(x.shape)
    below = poly_mask(BELL) <= 0.5
    for k, name in enumerate(names):
        line, wide, color = TENTACLES[name]
        part = Part(name, [f"{name}{b}" for b in "abc"], BLOCK, INK)
        # Sotto: il tentacolo intero, scuro all'attacco e chiaro in punta come gli altri.
        part.stroke(line, wide * 2)
        part.stroke(line, wide * 2 - 7.0, DEEP)
        part.stroke(line[1:], wide * 2 - 7.0, NAVY if color == PALE else DEEP)
        part.stroke(line[2:], wide * 2 - 7.0, color)
        part.exact = name == "t1"   # la riga fra lui e la campana e' della campana
        if color == MID:
            part.like = lambda rgb: rgb.max(-1) < 0.72   # quelli lontani sono scuri: niente azzurro dei vicini
        part.take_mask(src, (owner == k) & below)
        parts.append(part)
    # L'occhio sta dietro la campana, che ha un buco: iride e palpebra non escono mai dal bordo.
    hole, iris = rig_jelly.clean_eye(src, eye_hole(src), poly_mask(EYE) > 0.5, 0.7)
    white = Part("white", ["bell"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    white.fill(ellipse(109, 91, 65, 51), SCLERA)
    white.take_mask(src, hole & ~iris)
    parts.append(white)
    eye = Part("eye", ["eye"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    eye.take_mask(src, iris)
    parts.append(eye)
    parts += rig_jelly.lids(BLOCK, INK, ellipse(109, 91, 65, 51, 72), (109, 91), 102, 6.0, 56, NAVY, LID_DARK, DEEP, MID)
    bell = Part("bell", ["bell", "rim1", "rim2", "rim3", "rim4"], BLOCK, INK).reach(outlined=False, grow=2.5)
    bell.take_mask(src, (poly_mask(BELL) > 0.5) & ~hole)
    parts.append(bell)
    return parts


def eye_hole(src):
    """Dove si vede l'occhio: l'azzurro chiaro attorno all'iride, iride compresa."""
    room = poly_mask(ellipse(110, 91, 62, 48)) > 0.5
    light = room & (src[..., 2] > 0.80) & (src[..., 1] > 0.5)
    start = poly_mask(ellipse(101, 93, 30, 28)) > 0.5
    # Un pixel piu' largo: il filo chiaro del bordo resta dietro, col bianco.
    return spread(creep(start, light, 60 * RES) | start | (poly_mask(EYE) > 0.5), RES)


EYE = [(70, 86), (74, 77), (80, 68), (88, 64), (111, 64), (120, 70), (129, 80), (132.5, 86), (132.5, 100), (127, 111), (118, 118.5), (111, 122), (94, 122), (84, 117), (74, 108), (70, 100)]


EYE = [(101.5 + (px - 101.5) * 1.05, 93 + (py - 93) * 1.05) for px, py in EYE]  # compreso tutto il bordo nero


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "bell":
        rims = {"rim1": step(56, 24, x) * step(84, 108, y), "rim4": step(176, 208, x) * step(82, 104, y),
                "rim2": step(128, 158, y) * step(98, 80, x) * step(40, 54, x), "rim3": step(128, 158, y) * step(130, 146, x) * step(186, 176, x)}
        total = sum(rims.values())
        for name, value in rims.items():
            w.put(name, value * 0.9)
        w.put("bell", 1 - total * 0.9)
    else:
        w.chain(part.bones, 3.0)


# Stesa a terra: un ventaglio, quelli davanti lontani in avanti, quelli in mezzo verso chi guarda. t4, t5 e t11 restano sotto.
GROUND = {
    "t1": [(16, 170), (-14, 186), (-44, 194)], "t2": [(38, 186), (6, 202), (-24, 216)], "t3": [(70, 188), (52, 206), (36, 221)],
    "t6": [(104, 184), (88, 199), (72, 212)], "t7": [(140, 186), (142, 204), (146, 219)], "t8": [(178, 186), (188, 202), (200, 217)],
    "t9": [(196, 180), (216, 194), (238, 206)], "t10": [(214, 162), (246, 176), (276, 186)],
    "t4": [(96, 170), (94, 178), (92, 186)], "t5": [(112, 170), (114, 178), (116, 186)], "t11": [(134, 170), (134, 178), (134, 186)]}


def clips():
    return lay_down(rig_jelly.clips(sorted(TENTACLES, key=lambda t: TENTACLES[t][0][3][0]), down=27.0, splay=20.0, ground=GROUND, bones=BONES, hunts=True), 13.0, rises=(0.0, 0.1))
