"""Ricetta di Mascardo (furetto, stadio 2). Il disegno e' preso in mezzo a un balzo: da fermo le
zampe vanno messe a terra (STANCE), e il corpo scende con loro.
Si sforna con python3 tools/rig_bake.py mascardo."""

import numpy as np

import rig_moves
from rig_moves import keys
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
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("tail1", 0.25, 90.0, 9.0), ("tail2", 0.5, 70.0, 7.0), ("tail3", 0.75, 55.0, 6.0), ("tail4", 1.0, 45.0, 5.0),
         ("ear_near", 0.6, 170.0, 13.0), ("flame", 0.35, 130.0, 11.0), ("flame2", 0.8, 90.0, 9.0)]

TAIL = [(152.5, 184), (152.5, 180), (175, 180), (188, 172), (198, 164), (256, 150), (256, 200), (206, 219), (178.5, 217), (175.5, 213), (171, 209.6), (164, 204.3), (157.5, 202.3), (155.5, 197), (152.5, 190.5)]
HIND_FAR = [(113, 221), (114.5, 217), (118, 214.2), (122, 211.8), (128, 210), (138, 209.8), (140.5, 214), (139.5, 222), (132, 231), (112, 230)]
FRONT_FAR = [(24, 221), (32, 218), (50, 218.5), (55.5, 221.5), (58.5, 226), (60.5, 230), (60, 236), (40, 242), (24, 242)]
THIGH = [(146.5, 187.5), (150, 190), (153.5, 195), (158, 202.5), (165, 204.5), (171, 210), (176, 216), (180, 224), (178, 233), (154, 233), (154, 222),
         (160, 219), (158, 218), (150, 220), (145, 217), (140, 211), (136.8, 205), (136, 199), (137.5, 193), (141, 189)]
FRONT_NEAR = [(80, 209), (76.5, 216), (75, 224), (74.5, 228), (69, 232), (61, 241), (48, 243), (48, 256), (80, 256), (92, 236), (90, 226), (89.5, 219), (93, 212), (90, 206), (85, 205)]
LIP = [(6, 203), (12, 206), (19, 209.3), (26, 210.6), (31, 209.8), (35, 207.5), (40, 207)]
HEAD = [(0, 140), (84, 140), (84, 174), (78.5, 180), (77.5, 189), (72, 190.5), (69.6, 195), (67.6, 201), (63.5, 207), (57, 210.5), (51, 213.5), (49, 219), (0, 219)]


def is_leg(c):
    return (c[..., 1] < 0.35) & (c[..., 0] < 0.45)


def is_fur(c):
    return c[..., 1] > 0.4


SPUR = 4.6      # niente punte di contorno nella parte nascosta
INK_MAX = 0.13  # le zampe sono quasi nere: con piu' di cosi' passerebbero per contorno, e il corpo se le porterebbe via


def paint(src, spot, color, over=0.0):
    """Ricolora una macchiolina del disegno (con over, solo i pixel piu' chiari di cosi')."""
    src[(poly_mask(spot) > 0.5) & (src[..., :3].max(-1) >= over), :3] = np.array(color, np.float32) / 255.0


def build_parts(src):
    # La riga fra coscia e coda comincia un filo dopo: il suo inizio, sulla groppa, resterebbe li' quando la coscia parte.
    paint(src, [(142.5, 186.6), (148.5, 186.8), (151, 190.2), (149, 192), (143, 189)], RED)
    paint(src, [(52, 220.5), (57, 220.5), (57, 225), (52, 225)], INK, 0.45)
    wipe(src, [(64, 155.5), (68, 155.5), (68, 158), (64, 158)], [(72, 160.5), (76, 160.5), (76, 163.5), (72, 163.5)], [(74, 169), (77, 169), (77, 171.5), (74, 171.5)],
         [(114, 217), (120, 217), (117, 222), (114, 222)], [(135, 211), (140, 211), (140, 214.5), (135, 214.5)])
    parts = []
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"], BLOCK, INK)
    tail.reach(curve([(152, 188), (143, 190), (139, 196), (141, 203), (150, 206.5), (168, 209.5), (170, 200), (152, 188)]), like=is_fur, exact=True)
    tail.take(src, TAIL)
    parts.append(tail)

    hf = Part("hind_far", ["hf1", "hf2", "hf3"], BLOCK, INK)
    hf.reach(curve([(123, 215), (124.5, 207), (129, 201), (137, 199), (142, 203), (142, 209), (137, 216), (130, 219), (123, 215)]), line=3.2, exact=True)
    hf.like = is_leg
    hf.take(src, HIND_FAR)
    parts.append(hf)

    ff = Part("front_far", ["ff1", "ff2", "ff3"], BLOCK, INK)
    ff.reach([(52, 222), (56, 213), (66, 210), (74, 215), (74, 226), (62, 232), (56, 232)], line=3.2, exact=True)
    ff.like = is_leg
    ff.take(src, FRONT_FAR)
    parts.append(ff)

    body = Part("body", ["hips", "chest", "neck", "head"], BLOCK, INK).reach(grow=2.0, line=3.6)
    # Il collo continua sotto la testa, fino a dietro la maschera.
    body.reach(curve([(78, 191), (70, 190), (60, 191), (52, 196), (49, 205), (52, 213), (62, 214), (76, 202), (78, 191)]), [(72, 206), (94, 206), (94, 227.5), (84, 230), (72, 231)], curve([(136, 190), (147, 186.8), (153, 190), (155.5, 197), (151, 205), (136, 205), (136, 190)]))
    body.take_rest(src, [(30, 189.5), (77.5, 189.5), (82, 184), (170, 176), (170, 236), (40, 236)], [tail, hf, ff])
    parts.append(body)

    hn = Part("hind_near", ["hn1", "hn2", "hn3"], BLOCK, INK)
    hn.take(src, THIGH)
    parts.append(hn)

    fn = Part("front_near", ["fn1", "fn2", "fn3"], BLOCK, INK)
    fn.take(src, FRONT_NEAR)
    parts.append(fn)

    mouth = Part("mouth", ["head", "jaw"], BLOCK, INK).reach(keeps=True, line=1.6)
    mouth.fill([(9, 203), (20, 206), (30, 206), (40, 204), (42, 210), (34, 214), (22, 213), (11, 209)], MOUTH, 2.0)
    mouth.fill([(19, 211), (28, 209), (36, 210), (32, 213.5), (22, 213)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"], BLOCK, INK).reach(keeps=True, line=0.8)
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
         "fn.x": 0.7, "ff.x": 0.55, "body.x": 0.6, "hips.x": 0.7, "morde:body.x": 0.3, "morde:body.giro": 0.4, "morde:body.y": 0.2, "morde:hf.giro": 0.2, "morde:hf.y": 0.0, "morde:hips.y": 0.0, "morde:hips.x": 0.3, "morde:hips.giro": 0.4, "corre:hips.giro": 0.3, "corre:hips.y": 0.0, "corre:hips.x": 0.45, "corre:body.y": 0.3, "corre:body.giro": 0.5,
         "piomba:fn.y": 0.45, "piomba:ff.y": 0.45, "piomba:fn.giro": 0.4, "piomba:ff.giro": 0.4}


def lunge():
    """Il tiro di uno spadaccino: si acquatta indietro e lancia il fuoco in affondo, tutto disteso. Momenti come nel tiro comune."""
    clip = rig_moves.breathe()
    s = clip["seconds"]
    k = lambda *p: keys(s, p)
    shake = [(0.37 + 0.05 * i, -17.0 + (1.6 if i % 2 else -1.6)) for i in range(5)]
    clip["tracks"].update({
        "body.x": k((0, 0), (0.18, -17), (0.25, -20), (0.34, 24), (0.62, 19), (0.95, 0), (s, 0)),
        "body.y": k((0, 0), (0.24, -13), (0.34, -3), (0.62, -5), (0.95, 0), (s, 0)), "body.giro": k((0, 0), (0.24, 9), (0.34, -5), (0.62, -2), (0.95, 0), (s, 0)),
        "hips.x": k((0, 0), (0.24, 5), (0.34, -7), (0.62, -5), (0.95, 0), (s, 0)), "chest.x": k((0, 0), (0.24, -5), (0.34, 8), (0.62, 5), (0.95, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.24, -10), (0.34, 22), (0.62, 18), (0.95, -2), (s, 0)), "head.giro": k((0, 0), (0.24, 10), (0.33, -18), *shake, (0.95, 2), (s, 0)),
        "tail1.giro": k((0, 0), (0.24, 26), (0.36, -10), (0.62, -4), (s, 0)), "tail2.giro": k((0, 0), (0.26, 16), (0.41, -12), (0.66, 0), (s, 0)),
        "tail3.giro": k((0, 0), (0.28, 10), (0.46, -12), (0.72, 6), (s, 0)), "tail4.giro": k((0, 0), (0.31, 10), (0.52, -14), (0.78, 8), (s, 0)),
        "fn.x": k((0, 0), (0.25, 0), (0.34, 26), (0.66, 26), (0.88, 0), (s, 0)), "fn.y": k((0, 0), (0.25, 0), (0.29, 14), (0.34, 0), (0.66, 0), (0.77, 8), (0.88, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.25, 0), (0.35, 24), (0.62, 20), (0.9, 0), (s, 0)), "hf.giro": k((0, 0), (0.25, 0), (0.35, 24), (0.62, 20), (0.9, 0), (s, 0))})
    return clip


def play_bow():
    """La gioia: si abbassa davanti, zampe avanti e coda alta che sventola, poi scatta su."""
    s = 0.66
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "tracks": {
        "body.giro": k((0, 0), (0.15, 15), (0.4, 14), (0.53, -7), (s, 0)), "body.y": k((0, 0), (0.15, -9), (0.4, -8), (0.53, 5), (s, 0)),
        "body.x": k((0, 0), (0.15, -7), (0.4, -7), (0.53, 4), (s, 0)), "hips.y": k((0, 0), (0.15, 4), (0.4, 4), (0.53, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.15, -16), (0.4, -15), (0.53, 4), (s, 0)), "head.giro": k((0, 0), (0.15, -8), (0.23, 0), (0.31, -9), (0.4, -2), (0.53, -4), (s, 0)),
        "jaw.giro": k((0, 0), (0.15, 26), (0.38, 22), (0.55, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.13, 0.7), (0.4, 0.7), (0.55, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.13, 0.7), (0.4, 0.7), (0.55, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.15, -14), (0.4, -10), (0.55, 8), (s, 0)),
        "flame.lungo": k((0, 0), (0.18, 0.3), (0.42, 0.16), (0.55, 0.3), (s, 0)), "flame.giro": k((0, 0), (0.15, 8), (0.3, -4), (0.42, 6), (0.56, -8), (s, 0)),
        "tail1.giro": k((0, 0), (0.14, 30), (0.23, 18), (0.32, 32), (0.41, 20), (0.54, 6), (s, 0)), "tail2.giro": k((0, 0), (0.17, 22), (0.26, 4), (0.35, 22), (0.44, 6), (s, 0)),
        "tail3.giro": k((0, 0), (0.19, 18), (0.28, -4), (0.37, 18), (0.47, -2), (s, 0)), "tail4.giro": k((0, 0), (0.21, 16), (0.31, -10), (0.4, 16), (0.5, -6), (s, 0)),
        "fn.x": k((0, 0), (0.13, 14), (0.42, 14), (0.55, 0), (s, 0)), "fn.y": k((0, 0), (0.07, 7), (0.14, 0), (0.42, 0), (0.48, 8), (0.55, 0), (s, 0)),
        "ff.x": k((0, 0), (0.15, 14), (0.44, 14), (0.57, 0), (s, 0)), "ff.y": k((0, 0), (0.09, 7), (0.16, 0), (0.44, 0), (0.5, 8), (0.57, 0), (s, 0))}}


def on_guard():
    """Il trionfo: il saluto del duellante. Si raccoglie, poi una zampa avanti come una lama, muso alto e coda dritta."""
    s = 1.12
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "tracks": {
        "body.x": k((0, 0), (0.2, -15), (0.38, 8), (0.82, 7), (1.0, 0), (s, 0)), "body.y": k((0, 0), (0.2, -10), (0.38, 6), (0.82, 5), (1.0, -3), (s, 0)),
        "body.giro": k((0, 0), (0.2, 5), (0.38, -16), (0.82, -14), (1.0, 3), (s, 0)), "hips.y": k((0, 0), (0.2, 3), (0.4, -4), (0.82, -4), (1.0, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.2, 12), (0.4, -14), (0.82, -12), (1.0, 4), (s, 0)), "neck.lungo": k((0, 0), (0.2, -0.08), (0.42, 0.16), (0.82, 0.1), (s, 0)),
        "head.giro": k((0, 0), (0.2, 10), (0.4, -10), (0.5, 4), (0.6, 6), (0.82, 4), (1.0, 2), (s, 0)),
        "jaw.giro": k((0, 0), (0.3, 0), (0.4, 38), (0.56, 30), (0.66, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.18, 0.6), (0.38, 0.1), (0.7, 0.35), (0.9, 0.3), (s, 0)), "lid_far.lungo": k((0, 0), (0.18, 0.6), (0.38, 0.1), (0.7, 0.35), (0.9, 0.3), (s, 0)),
        "ear_near.giro": k((0, 0), (0.2, -20), (0.42, 12), (0.82, 8), (s, 0)),
        "flame.lungo": k((0, 0), (0.2, -0.05), (0.42, 0.5), (0.6, 0.26), (0.76, 0.4), (1.0, 0.05), (s, 0)), "flame.giro": k((0, 0), (0.2, -8), (0.42, 12), (0.6, 0), (0.78, 8), (s, 0)),
        "tail1.giro": k((0, 0), (0.2, -10), (0.42, 34), (0.82, 30), (s, 0)), "tail2.giro": k((0, 0), (0.23, -10), (0.47, 24), (0.62, 14), (0.84, 18), (s, 0)),
        "tail3.giro": k((0, 0), (0.26, -10), (0.51, 22), (0.67, 4), (0.87, 12), (s, 0)), "tail4.giro": k((0, 0), (0.29, -12), (0.55, 24), (0.72, -6), (0.9, 10), (s, 0)),
        "fn.x": k((0, 0), (0.24, 0), (0.4, 34), (0.82, 32), (1.0, 0), (s, 0)), "fn.y": k((0, 0), (0.24, 0), (0.4, 40), (0.54, 34), (0.68, 40), (0.82, 36), (1.0, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.24, 0), (0.32, 34), (0.42, -34), (0.82, -30), (0.94, 16), (1.02, 0), (s, 0))}}


def slip():
    """La schivata dello spadaccino: niente salti. Scivola indietro a filo di terra, il muso ritirato e gli occhi fissi, una zampa
    davanti resta tesa come una lama e la coda fa da contrappeso; poi torna in guardia battendo il piede. Momenti come nella comune."""
    s = 0.55
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.03, 5), (0.1, -32), (0.13, -35), (0.25, -33), (0.35, 5), (0.42, 0), (s, 0)),
        "body.y": k((0, 0), (0.03, 2), (0.1, -14), (0.25, -16), (0.35, 1), (0.4, -4), (s, 0)),
        "body.giro": k((0, 0), (0.1, 11), (0.25, 12), (0.35, -3), (0.44, 0), (s, 0)), "hips.x": k((0, 0), (0.09, -8), (0.13, 7), (0.25, 6), (0.35, 0), (s, 0)),
        "hips.y": k((0, 0), (0.12, 3), (0.25, 3), (0.35, 0), (s, 0)), "chest.x": k((0, 0), (0.1, -5), (0.25, -5), (0.35, 4), (0.44, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.1, -22), (0.25, -20), (0.35, 6), (0.44, 0), (s, 0)), "neck.lungo": k((0, 0), (0.1, -0.16), (0.25, -0.14), (0.35, 0.12), (0.44, 0), (s, 0)),
        "head.giro": k((0, 0), (0.1, -1), (0.25, -3), (0.35, 3), (0.44, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.06, 0.5), (0.34, 0.5), (0.46, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.06, 0.5), (0.34, 0.5), (0.46, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.08, -22), (0.28, -16), (0.38, 8), (s, 0)),
        "flame.giro": k((0, 0), (0.07, 14), (0.14, -10), (0.27, -4), (0.36, 14), (0.45, -4), (s, 0)), "flame.lungo": k((0, 0), (0.08, 0.3), (0.2, -0.05), (0.35, 0.28), (0.46, 0), (s, 0)),
        "tail1.giro": k((0, 0), (0.05, -16), (0.13, 22), (0.26, 24), (0.36, -12), (0.45, 3), (s, 0)), "tail2.giro": k((0, 0), (0.07, -10), (0.15, 14), (0.27, 12), (0.38, -12), (0.47, 3), (s, 0)),
        "tail3.giro": k((0, 0), (0.09, -8), (0.17, 10), (0.28, 2), (0.4, -10), (s, 0)), "tail4.giro": k((0, 0), (0.11, -8), (0.19, 10), (0.3, -6), (0.42, -10), (s, 0)),
        # La lama resta dov'era, tesa; l'altra e le due dietro fanno un passo secco indietro, e un passo avanti.
        "fn.x": k((0, 0), (0.05, 0), (0.12, 12), (0.27, 12), (0.33, 10), (0.375, 0), (s, 0)), "fn.y": k((0, 0), (0.05, 0), (0.09, 10), (0.13, 3), (0.27, 3), (0.325, 20), (0.375, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.05, 0), (0.12, -16), (0.27, -14), (0.32, 14), (0.375, 0), (s, 0)),
        "ff.x": k((0, 0), (0.03, 0), (0.1, -26), (0.27, -26), (0.34, 0), (s, 0)), "ff.y": k((0, 0), (0.03, 0), (0.065, 8), (0.1, 0), (0.27, 0), (0.305, 8), (0.34, 0), (s, 0)),
        "hn.x": k((0, 0), (0.01, 0), (0.08, -26), (0.28, -26), (0.35, 0), (s, 0)), "hn.y": k((0, 0), (0.01, 0), (0.045, 8), (0.08, 0), (0.28, 0), (0.315, 8), (0.35, 0), (s, 0)),
        "hf.x": k((0, 0), (0.04, 0), (0.11, -22), (0.26, -22), (0.33, 0), (s, 0)), "hf.y": k((0, 0), (0.04, 0), (0.075, 8), (0.11, 0), (0.26, 0), (0.295, 8), (0.33, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.13, 0.36), "tracks": t}


def advance():
    """Il balzo di chi va all'affondo: parte basso, vola piatto e dritto con una zampa puntata avanti, e tocca terra gia' in affondo,
    disteso da dietro a davanti; resta li' un attimo e si raccoglie. Momento: tocca terra."""
    s = 0.7
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, -12), (0.05, -13), (0.14, 6), (0.28, 7), (0.42, -10), (0.47, -15), (0.56, -12), (0.65, 1), (s, 0)),
        "body.x": k((0, -18), (0.05, -20), (0.16, 8), (0.3, 12), (0.42, 20), (0.56, 18), (0.66, -2), (s, 0)),
        "body.giro": k((0, 5), (0.12, -8), (0.28, -2), (0.42, 5), (0.56, 3), (0.65, -2), (s, 0)),
        "chest.x": k((0, -6), (0.14, 9), (0.3, 9), (0.42, 9), (0.56, 7), (0.66, 0), (s, 0)), "hips.x": k((0, 8), (0.14, -9), (0.3, -8), (0.42, -8), (0.56, -6), (0.66, 0), (s, 0)),
        "neck.giro": k((0, -14), (0.14, 14), (0.3, 12), (0.42, 14), (0.56, 10), (0.66, -2), (s, 0)), "neck.lungo": k((0, -0.12), (0.14, 0.14), (0.42, 0.18), (0.56, 0.12), (0.66, 0), (s, 0)),
        "head.giro": k((0, 8), (0.14, -8), (0.3, -12), (0.42, -20), (0.56, -14), (0.66, 0), (s, 0)),
        "lid_near.lungo": k((0, 0.5), (0.14, 0.35), (0.56, 0.4), (0.66, 0), (s, 0)), "lid_far.lungo": k((0, 0.5), (0.14, 0.35), (0.56, 0.4), (0.66, 0), (s, 0)),
        "ear_near.giro": k((0, -10), (0.12, -24), (0.4, -22), (0.52, 6), (s, 0)),
        "flame.giro": k((0, 6), (0.14, -14), (0.36, -10), (0.48, 12), (0.6, -4), (s, 0)), "flame.lungo": k((0, -0.05), (0.16, 0.35), (0.38, 0.28), (0.5, 0.05), (s, 0)),
        "tail1.giro": k((0, 14), (0.13, -12), (0.3, -8), (0.43, -4), (0.52, 16), (0.62, 4), (s, 0)), "tail2.giro": k((0, 8), (0.15, -12), (0.32, -8), (0.45, -8), (0.55, 16), (0.65, 0), (s, 0)),
        "tail3.giro": k((0, 4), (0.17, -12), (0.34, -8), (0.47, -14), (0.58, 14), (s, 0)), "tail4.giro": k((0, 2), (0.19, -14), (0.36, -10), (0.49, -18), (0.61, 12), (s, 0)),
        "fn.x": k((0, 0), (0.05, 0), (0.16, 36), (0.3, 40), (0.42, 42), (0.57, 42), (0.67, 0), (s, 0)), "fn.y": k((0, 0), (0.05, 0), (0.15, 30), (0.3, 28), (0.42, 0), (0.57, 0), (0.62, 12), (0.67, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.05, 0), (0.12, 16), (0.2, -20), (0.36, -22), (0.42, 0), (0.57, 0), (0.62, 14), (0.67, 0), (s, 0)),
        "ff.x": k((0, 0), (0.06, 0), (0.18, 6), (0.32, 8), (0.42, 14), (0.59, 14), (0.67, 0), (s, 0)), "ff.y": k((0, 0), (0.06, 0), (0.17, 22), (0.31, 24), (0.43, 0), (0.59, 0), (0.63, 8), (0.67, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.06, 0), (0.17, 40), (0.31, 40), (0.43, 0), (s, 0)),
        "hn.x": k((0, 0), (0.08, 0), (0.18, -30), (0.32, -30), (0.43, -18), (0.58, -18), (0.67, 0), (s, 0)), "hn.y": k((0, 0), (0.08, 0), (0.18, 12), (0.32, 16), (0.43, 0), (0.58, 0), (0.625, 8), (0.67, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.07, 0), (0.16, 44), (0.32, 44), (0.43, 20), (0.56, 18), (0.65, 0), (s, 0)),
        "hf.x": k((0, 0), (0.1, 0), (0.2, -26), (0.34, -24), (0.44, -12), (0.6, -12), (0.68, 0), (s, 0)), "hf.y": k((0, 0), (0.1, 0), (0.2, 12), (0.34, 16), (0.44, 0), (0.6, 0), (0.64, 7), (0.68, 0), (s, 0)),
        "hf.giro": k((0, 0), (0.09, 0), (0.18, 40), (0.34, 40), (0.44, 14), (0.58, 12), (0.66, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.42,), "tracks": t}


def clips():
    out = rig_moves.clips(down=16.0, nod=20.0, chin=3.0, rump=1.0)
    out.update({"soffia": lunge(), "esulta": play_bow(), "trionfa": on_guard(), "schiva": slip(), "balza": advance()})
    return rig_moves.tuned(out, GAINS, STANCE, 0.55)
