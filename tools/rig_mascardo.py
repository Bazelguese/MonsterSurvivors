"""Ricetta di Mascardo (furetto, stadio 2). Il disegno e' preso in mezzo a un balzo: da fermo le
zampe vanno messe a terra (STANCE), e il corpo scende con loro.
Si sforna con python3 tools/rig_bake.py mascardo."""

import numpy as np

import rig_ferret_evolve as evolve
import rig_moves
from rig_core import Part, curve, ellipse, poly_mask, step, wipe

NAME = "furetto_2"
PICTURE = "furetto_mascherato_2"

INK = (10, 10, 7)
RED = (146, 41, 20)
DARK = (69, 38, 31)
LEG = (56, 40, 35)
FUR = (161, 134, 115)
ORANGE = (247, 154, 51)
MASK_DARK = (143, 40, 18)
MUZZLE = (94, 63, 52)
MOUTH = (84, 16, 20)
TONGUE = (214, 92, 90)
TOOTH = (255, 240, 222)
BLOCK = 0.67

BONES = [
    ("body", None, (112, 206), (90, 206)),
    ("hips", "body", (134, 202), (156, 200)),
    ("chest", "body", (96, 206), (76, 206)),
    ("neck", "chest", (80, 204), (66, 200)),
    ("head", "neck", (66, 198), (30, 190)),
    ("jaw", "head", (39, 206), (12, 212)),
    ("ear_near", "head", (68, 187), (62, 177)),
    ("flame", "head", (36, 178), (52, 164)),
    ("flame2", "flame", (52, 164), (72, 160)),
    ("lid_near", "head", (39, 191), (39, 204)),
    ("lid_far", "head", (10, 189), (10, 199)),
    ("tail1", "hips", (150, 197), (176, 200)),
    ("tail2", "tail1", (176, 200), (202, 196)),
    ("tail3", "tail2", (202, 196), (228, 186)),
    ("tail4", "tail3", (228, 186), (252, 162)),
    ("fn1", "chest", (84, 208), (82, 229)),
    ("fn2", "fn1", (82, 229), (67, 244)),
    ("fn3", "fn2", (67, 244), (54, 248)),
    ("ff1", "chest", (66, 220), (49, 226)),
    ("ff2", "ff1", (49, 226), (39, 226)),
    ("ff3", "ff2", (39, 226), (33, 236)),
    ("hn1", "hips", (147, 201), (162, 209)),
    ("hn2", "hn1", (162, 209), (170, 221)),
    ("hn3", "hn2", (170, 221), (159, 227)),
    ("hf1", "hips", (138, 200), (134, 212)),
    ("hf2", "hf1", (134, 212), (128, 219)),
    ("hf3", "hf2", (128, 219), (118, 225)),
]
ROLES = {**rig_moves.ROLES, "gather": evolve.GATHER, "emerge": evolve.EMERGE}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("tail1", 0.25, 90.0, 9.0), ("tail2", 0.5, 70.0, 7.0), ("tail3", 0.75, 55.0, 6.0), ("tail4", 1.0, 45.0, 5.0),
         ("ear_near", 0.6, 170.0, 13.0), ("flame", 0.35, 130.0, 11.0), ("flame2", 0.8, 90.0, 9.0)]

TAIL = [(149, 184), (157, 184), (175, 186), (188, 180), (198, 170), (256, 150), (256, 200), (206, 219), (178, 216), (171, 210), (165, 204.5), (157.5, 202.5), (153, 194), (147.5, 188.5)]
HIND_FAR = [(114, 220), (118, 214.5), (121, 211.5), (134, 209), (140, 214), (139.5, 222), (132, 231), (112, 230)]
FRONT_FAR = [(24, 218), (50, 218), (54, 220), (58, 224), (62.5, 229), (60, 236), (40, 242), (24, 242)]
THIGH = [(146.5, 187.5), (150, 190), (153.5, 195), (158, 202.5), (165, 204.5), (171, 210), (176, 216), (180, 224), (178, 233), (154, 233), (154, 222),
         (160, 219), (158, 218), (150, 220), (145, 217), (140, 211), (136.8, 205), (136, 199), (137.5, 193), (141, 189)]
FRONT_NEAR = [(80, 209), (76.5, 216), (75, 224), (74.5, 228), (69, 232), (61, 241), (48, 243), (48, 256), (80, 256), (92, 236), (90, 226), (89.5, 219), (93, 212), (90, 206), (85, 205)]
LIP = [(6, 203), (12, 206), (19, 209.3), (26, 210.6), (31, 209.8), (35, 207.5), (40, 207)]
HEAD = [(0, 140), (84, 140), (84, 174), (78.5, 180), (77.5, 189), (72, 190.5), (69.6, 195), (67.6, 201), (63.5, 207), (57, 210.5), (51, 213.5), (49, 219), (0, 219)]


def is_leg(c):
    return (c[..., 1] < 0.35) & (c[..., 0] < 0.45)


def is_fur(c):
    return c[..., 1] > 0.4


def build_parts(src):
    wipe(src, [(64, 155.5), (68, 155.5), (68, 158), (64, 158)], [(72, 160.5), (76, 160.5), (76, 163.5), (72, 163.5)], [(74, 169), (77, 169), (77, 171.5), (74, 171.5)],
         [(114, 217), (120, 217), (117, 222), (114, 222)], [(135, 211), (140, 211), (140, 214.5), (135, 214.5)])
    parts = []
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"], BLOCK, INK)
    tail.reach([(150, 188), (138, 190), (136, 200), (142, 209), (160, 212), (170, 210)], like=is_fur)
    tail.take(src, TAIL)
    parts.append(tail)

    hf = Part("hind_far", ["hf1", "hf2", "hf3"], BLOCK, INK)
    hf.reach([(119, 214), (124, 204), (130, 194), (142, 192), (147, 200), (141, 214)], line=3.2)
    hf.take_like(src, HIND_FAR, is_leg)
    parts.append(hf)

    ff = Part("front_far", ["ff1", "ff2", "ff3"], BLOCK, INK)
    ff.reach([(52, 222), (56, 213), (66, 210), (74, 215), (74, 226), (62, 232), (56, 232)], line=3.2)
    ff.take_like(src, FRONT_FAR, is_leg)
    parts.append(ff)

    body = Part("body", ["hips", "chest", "neck", "head"], BLOCK, INK).reach(grow=5.0, line=3.6)
    # Il collo continua sotto la testa, fino a dietro la maschera.
    body.reach([(72, 188), (60, 186), (50, 192), (46, 204), (50, 216), (62, 214), (76, 200)], [(72, 206), (94, 206), (94, 224), (76, 229)], [(136, 190), (150, 189), (158, 204), (150, 215), (136, 208)])
    body.take_rest(src, [(30, 176), (170, 176), (170, 236), (40, 236)], [tail, hf, ff])
    parts.append(body)

    hn = Part("hind_near", ["hn1", "hn2", "hn3"], BLOCK, INK)
    hn.take(src, THIGH)
    parts.append(hn)

    fn = Part("front_near", ["fn1", "fn2", "fn3"], BLOCK, INK)
    fn.take(src, FRONT_NEAR)
    parts.append(fn)

    mouth = Part("mouth", ["head", "jaw"], BLOCK, INK).reach(keeps=True)
    mouth.fill([(9, 203), (20, 206), (30, 206), (40, 204), (42, 210), (34, 214), (22, 213), (11, 209)], MOUTH, 2.0)
    mouth.fill([(19, 211), (28, 209), (36, 210), (32, 213.5), (22, 213)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"], BLOCK, INK).reach(keeps=True)
    fangs.fill([(13, 204), (18, 205.5), (16, 213.5)], TOOTH)
    fangs.fill([(28.5, 206), (33.5, 205), (30.5, 213.5)], TOOTH)
    fangs.fill([(21, 206), (24.5, 206), (22.7, 210)], TOOTH)
    parts.append(fangs)

    jaw = Part("jaw", ["jaw"], BLOCK, INK).reach(grow=4.0, line=2.4)
    jaw.like = lambda c: c[..., 1] > 0.55 * c[..., 0]
    jaw.take(src, LIP + [(46, 209), (50, 214), (49, 220), (4, 220), (2, 206)])
    parts.append(jaw)

    head = Part("head", ["head", "ear_near", "flame", "flame2"], BLOCK, INK)
    head.take(src, HEAD, [LIP + [(46, 209), (50, 214), (49, 220), (0, 220), (0, 203)]])
    parts.append(head)

    for name, ring, color, low in (
            ("lid_near", [(29.5, 199), (33, 194), (40, 190.5), (47.5, 190), (48, 197), (45, 203), (38, 205.5), (33, 204)], ORANGE, [(31, 200), (36, 204), (42, 203.5), (47, 197)]),
            ("lid_far", [(6.5, 190), (10, 188.5), (14, 193), (15, 198), (12, 200.5), (8, 197)], ORANGE, [(8, 197), (11.5, 199.5), (14.5, 197.5)])):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(curve(ring + [ring[0]], 5), color)
        lid.stroke(low, 2.2, MASK_DARK)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(98, 146, x)
        up = step(84, 66, x)
        nape = step(68, 56, x)
        w.put("neck", up * (1 - nape)).put("head", up * nape)
        w.put("hips", back * (1 - up)).put("chest", (1 - back) * (1 - up))
    elif part.name == "head":
        ear = step(9.5, 4.5, np.hypot(x - 66, y - 181)) * 0.8
        # La cresta: sopra la fascia bianca, sempre di piu' verso le punte.
        rise = (180 - y) - np.clip(x - 20, 0, 60) * 0.16
        fire = step(0, 16, rise) * step(12, 26, x + (180 - y) * 0.4)
        tip = step(44, 72, x) * fire
        w.put("flame", (fire - tip) * 0.75 * (1 - ear)).put("flame2", tip * 0.75 * (1 - ear)).put("ear_near", ear)
        w.put("head", 1 - ear - fire * 0.75 * (1 - ear))
    elif part.name == "mouth":
        low = step(205.5, 210, y) * step(42, 32, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "hind_near":
        w.leg(part.bones, -5.0, 0.0)
    elif part.name == "front_far":
        toe = step(44, 40, x)
        w.chain(part.bones[:2], 5.0, 1.0 - toe).add("ff3", toe)
    else:
        w.leg(part.bones, -5.0, 0.0)


# Quanto si sposta ogni cosa per stare in piedi (il disegno e' un balzo).
STANCE = {"body.y": -11.0, "body.giro": -8.0, "head.giro": 5.0, "tail1.giro": 6.0,
          "fn.y": -0.5, "ff.x": -14.0, "ff.y": -14.5, "ff.giro": -48.0, "hn.x": 9.0, "hn.y": -22.5, "hf.x": -13.0, "hf.y": -25.0}
GAINS = {"neck.giro": 0.5, "head.giro": 0.8, "body.y": 0.6, "body.giro": 0.7, "chest.y": 0.5, "fn.y": 0.7, "ff.y": 0.7, "hn.y": 0.7, "hf.y": 0.7,
         "fn.x": 0.7, "ff.x": 0.55, "body.x": 0.6, "hips.x": 0.7, "morde:body.x": 0.3, "morde:body.giro": 0.4, "morde:body.y": 0.2, "morde:hf.giro": 0.2, "morde:hf.y": 0.0, "morde:hips.y": 0.0, "morde:hips.x": 0.3, "morde:hips.giro": 0.4, "corre:hips.giro": 0.3, "corre:hips.y": 0.0, "corre:hips.x": 0.45, "corre:body.y": 0.3, "corre:body.giro": 0.5}


def clips():
    return rig_moves.tuned({**rig_moves.clips(down=16.0, nod=20.0, chin=3.0, rump=1.0), evolve.GATHER: evolve.bow(), evolve.EMERGE: evolve.lunge_out()}, GAINS, STANCE, 0.55)
