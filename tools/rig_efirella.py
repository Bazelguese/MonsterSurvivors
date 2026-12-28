"""Ricetta di Efirella, la medusa a stella (stadio 2). La stella e' un pezzo solo con sei punte che si
chiudono e si aprono; l'occhio guarda in giro da dietro il bordo; sotto, sette tentacoli corti.
Si sforna con python3 tools/rig_bake.py efirella."""

import numpy as np

import rig_jelly
from rig_core import Part, ellipse, grid, poly_mask, segment_distance, smooth_shape, step, wipe
from rig_jelly import ROLES

NAME = "medusa_ciclope_2"
PICTURE = "medusa_ciclope_2"
BLOCK = 1.5
INK = (0, 12, 24)
INK_MAX = 0.17
SPUR = 5.0
DEEP = (0, 40, 84)
MID = (0, 66, 134)
PALE = (140, 180, 246)
SCLERA = (152, 188, 242)
LID = (66, 104, 176)
LID_DARK = (44, 74, 140)

# Dal piu' lontano: linea di mezzo (attacco, due snodi, punta), mezza grossezza, colore della punta.
TENTACLES = {
    "t2": ([(104, 168), (105, 184), (107, 198), (110, 208)], 7.0, DEEP),
    "t4": ([(130, 168), (133, 188), (135, 204), (137, 215)], 6.0, DEEP),
    "t7": ([(201, 140), (204, 156), (206, 172), (207, 186)], 7.5, MID),
    "t6": ([(194, 140), (195, 172), (193, 200), (191, 226)], 7.5, PALE),
    "t5": ([(150, 188), (154, 210), (158, 226), (162, 240)], 8.5, PALE),
    "t1": ([(86, 178), (88, 200), (91, 215), (95, 226)], 8.5, PALE),
    "t3": ([(115, 172), (120, 200), (128, 224), (138, 246)], 10.0, PALE),
}
BONES = [
    ("body", None, (118, 130), (118, 80)),
    ("bell", "body", (118, 120), (118, 60)),
    ("horn1", "bell", (84, 86), (66, 50)),
    ("horn2", "bell", (166, 86), (190, 52)),
    ("rim1", "bell", (62, 130), (6, 154)),
    ("rim2", "bell", (76, 166), (56, 204)),
    ("rim3", "bell", (160, 168), (180, 212)),
    ("rim4", "bell", (184, 120), (250, 120)),
    ("eye", "bell", (111, 121), (111, 90)),
    ("lid", "bell", (117, 70), (117, 164)),
]
for _name, (_line, _, _) in TENTACLES.items():
    BONES += [(f"{_name}a", "body", _line[0], _line[1]), (f"{_name}b", f"{_name}a", _line[1], _line[2]), (f"{_name}c", f"{_name}b", _line[2], _line[3])]
FLOATS = True
LEGS = []
LOOSE = [(f"{t}{k}", much, spring, brake) for t in TENTACLES for k, much, spring, brake in (("a", 0.2, 90.0, 10.0), ("b", 0.5, 65.0, 8.0), ("c", 0.8, 45.0, 6.5))]

# Il bordo di sotto della stella: da li' in giu' sono tentacoli.
STAR = [(0, 40), (256, 40), (256, 149), (213, 151.5), (200, 151), (194, 156), (190, 168), (190, 190), (190, 206), (184, 214), (176, 217.5), (166, 217), (156, 211), (146, 203),
        (137, 193), (126, 185), (116, 183), (104, 186), (92, 194), (84, 205), (78, 210), (0, 210)]
GLOBE = smooth_shape([(116.5, 75.5), (140, 78), (160, 87), (171, 99), (174.5, 113), (171, 129), (161, 144), (145, 155), (126, 160.5), (104, 161), (84, 157), (69, 148), (60.5, 134), (58.5, 120), (63, 104), (74, 90), (93, 79)])
HOOD = smooth_shape([(117, 69), (140, 71), (163, 80), (178, 98), (182, 116), (177, 134), (163, 152), (141, 164), (117, 168), (92, 166), (70, 157), (55, 142), (50, 128), (53, 115), (60, 102), (69, 90), (80, 80), (97, 71)])
EYES = [ellipse(111, 121, 32.5, 32.5), ellipse(118, 121.5, 32.5, 31.5)]  # l'iride e la sua ombra


def build_parts(src):
    wipe(src, [(96, 196), (101, 196), (101, 210), (96, 210)], [(136, 201), (143, 201), (143, 209), (136, 209)])
    parts = []
    x, y = grid()
    spots = np.stack([x.ravel(), y.ravel()], 1)
    far = np.stack([np.min([segment_distance(spots, line[k], line[k + 1]) for k in range(3)], 0) / wide for line, wide, _ in TENTACLES.values()])
    owner = far.argmin(0).reshape(x.shape)
    iris = np.maximum(poly_mask(EYES[0]), poly_mask(EYES[1])) > 0.5
    star = poly_mask(STAR) > 0.5
    globe, iris = rig_jelly.clean_eye(src, poly_mask(GLOBE) > 0.5, iris)
    for k, (name, (line, wide, color)) in enumerate(TENTACLES.items()):
        # Sono gia' disegnati interi qui sotto: allargarsi ancora farebbe solo riccioli neri.
        part = Part(name, [f"{name}{b}" for b in "abc"], BLOCK, INK).reach(grow=0.0)
        part.stroke(line, wide * 2)
        part.stroke(line, wide * 2 - 7.0, DEEP)
        part.stroke(line[1:], wide * 2 - 7.0, MID if color == PALE else DEEP)
        part.stroke(line[2:], wide * 2 - 9.0, color)
        part.take_mask(src, (owner == k) & ~star)
        parts.append(part)
    white = Part("white", ["bell"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    white.fill(ellipse(117, 118, 62, 47), SCLERA)
    white.take_mask(src, globe & ~iris)
    eye = Part("eye", ["eye"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    eye.take_mask(src, iris)
    lid = Part("lid", ["lid"], BLOCK, INK)
    # A sinistra la stella e' stretta: la palpebra arriva fin quasi al suo bordo di fuori, se no il suo orlo prende luce.
    lid.fill(HOOD, LID_DARK)
    lid.fill([(px, min(py, 108 + (py - 108) * 0.82)) for px, py in HOOD], LID)
    # La riga dell'occhio chiuso: piu' in alto del bordo, se no la copre la stella.
    lid.stroke(ellipse(117, 113, 44, 34, 30, 0.08 * np.pi, 0.92 * np.pi), 4.0, (22, 46, 100))
    bell = Part("bell", ["bell", "rim1", "rim2", "rim3", "rim4", "horn1", "horn2"], BLOCK, INK).reach(outlined=False, grow=2.5)
    bell.take_mask(src, star & ~globe)
    return parts + [white, eye, lid, bell]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name != "bell":
        w.chain(part.bones, 3.0)
        return
    # Ogni punta segue il suo osso, sempre di piu' andando verso la fine.
    tips = {"horn1": step(92, 62, y) * step(108, 84, x), "horn2": step(92, 62, y) * step(146, 172, x),
            "rim1": step(66, 34, x) * step(112, 132, y) * step(186, 166, y), "rim4": step(182, 214, x) * step(88, 106, y) * step(166, 150, y),
            "rim2": step(162, 194, y) * step(104, 82, x) * step(36, 52, x), "rim3": step(166, 200, y) * step(136, 156, x)}
    total = np.maximum(sum(tips.values()), 1.0)
    for name, value in tips.items():
        w.put(name, value / total * 0.95)
    w.put("bell", 1 - sum(value / total for value in tips.values()) * 0.95)


def clips():
    made = rig_jelly.clips(["t1", "t2", "t3", "t4", "t5", "t6", "t7"], down=26.0, splay=24.0, young=True)
    for title in ("cade", "si_rialza"):
        t = made[title]["tracks"]
        # Questi due, da stesa, rientrano sotto la stella: schiacciati li' fuori erano solo un ciuffo nero.
        t["t4a.y"] = -26.0 * np.asarray(t["t4a.lungo"])
        t["t5a.y"] = -20.0 * np.asarray(t["t5a.lungo"])
    return made
