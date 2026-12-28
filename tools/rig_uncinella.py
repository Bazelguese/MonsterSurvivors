"""Ricetta di Uncinella (lumaca-felce, stadio 2): il germoglio di felce sulla schiena e' cresciuto a uncino.
Faccia, mantello e felce sono un pezzo solo che si piega: nessun taglio, nessun buco. Attacca srotolando
la felce addosso come una frusta. Si sforna con python3 tools/rig_bake.py uncinella."""

import numpy as np

import rig_snail
import rig_snail_eyes
from rig_moves import keys
from rig_core import Part, smooth_shape, step, wipe
from rig_snail import late

NAME = "lumaca_felce_2"
PICTURE = "lumaca_felce_2"
BLOCK = 2.34
INK = (22, 36, 4)
ROLES = rig_snail.ROLES
LEGS = []
MARKS = (62, 100, 145, 196)

BONES = [
    ("body", None, (135, 214), (100, 205)),
    ("s1", "body", (62, 220), (45, 222)), ("s2", "body", (100, 226), (66, 224)), ("s3", "body", (145, 230), (105, 230)), ("s4", "body", (196, 222), (155, 226)), ("s5", "s4", (208, 212), (234, 205)),
    ("f1", None, (66, 220), (54, 230)), ("f2", None, (126, 234), (116, 250)), ("f3", None, (206, 226), (208, 238)),
    ("leaf", "body", (112, 204), (62, 192)),
    ("horn", "leaf", (54, 184), (36, 172)),
    ("fern1", "body", (176, 192), (184, 150)), ("fern2", "fern1", (184, 150), (200, 108)), ("fern3", "fern2", (200, 108), (198, 62)), ("fern4", "fern3", (198, 58), (150, 48)),
    ("kf", "leaf", (56, 182), (54, 160)), ("ef", "kf", (53, 158), (40, 124)), ("sfp", "ef", (43, 122), (38, 98)),
    ("kn", "leaf", (92, 182), (92, 164)), ("en", "kn", (92, 162), (88, 128)), ("snp", "en", (91, 126), (92, 98)),
    ("pf", "ef", (36, 144), (36, 138)), ("pn", "en", (86, 149), (86, 143)),
    ("lid_far", "ef", (36, 125), (36, 161)), ("lid_near", "en", (86, 128), (86, 166)),
]
LOOSE = [("kf", 0.45, 120.0, 9.0), ("ef", 0.5, 130.0, 9.0), ("sfp", 0.9, 110.0, 7.0), ("kn", 0.4, 130.0, 9.0), ("en", 0.5, 120.0, 8.0), ("snp", 0.9, 100.0, 7.0),
         ("fern2", 0.18, 90.0, 10.0), ("fern3", 0.28, 80.0, 9.0), ("fern4", 0.4, 80.0, 8.0), ("horn", 0.5, 110.0, 8.0), ("s5", 0.6, 80.0, 7.0)]

EYE_FAR = [(16, 92), (38, 92), (43, 101), (50, 95), (59, 97), (57, 121), (60, 130), (65, 134), (65, 152), (58, 154), (47, 157), (43, 161), (28, 163), (20, 152), (18, 134), (26, 122), (33, 120), (32, 116), (22, 112), (16, 104)]
STALK_FAR = [(44, 158), (49, 153), (61, 151), (64, 162), (66, 172), (62, 181), (52, 181), (48, 172), (44, 164)]
EYE_NEAR = [(75, 92), (87, 93), (98, 108), (113, 105), (115, 118), (106, 128), (112, 136), (112, 152), (106, 157), (98, 161), (90, 165), (76, 165.3), (71, 162), (68, 158), (66, 154), (66, 138), (73, 128), (84, 124), (84, 120), (75, 112)]
STALK_NEAR = [(82, 163), (90, 163), (101, 157), (107, 160), (104, 168), (103, 176), (97, 182), (86, 181), (85, 170)]
PLANT = [(28, 162), (110, 156), (112, 143), (138, 143), (138, 120), (150, 108), (160, 92), (166, 90), (140, 90), (126, 72), (126, 0), (240, 0), (240, 176), (222, 178), (222, 198), (212, 203), (204, 200), (192, 199), (170, 200), (174, 208), (160, 208), (158, 221), (140, 221),
         (137, 214), (135, 227), (124, 229), (118, 218), (115, 206), (111, 206), (110, 216), (92, 216), (88, 212), (76, 214), (66, 214), (58, 208), (38, 208), (38, 190), (50, 186), (28, 182)]
FEET = {"f1": [(44, 238), (46, 218), (58, 211), (69, 213), (74, 221), (84, 230), (84, 238)], "f2": [(100, 256), (104, 236), (112, 229), (138, 229), (150, 236), (146, 256)], "f3": [(196, 244), (196, 230), (206, 224), (220, 224), (220, 244)]}

# Ogni occhio: gambo, occhio, le loro forme, pupilla, palpebra (centro e raggi), grossezza del gambo.
EYES = (
    ("kf", "ef", STALK_FAR, EYE_FAR, "pf", [(33, 147.5), (33, 141.5), (34.5, 140), (38.5, 140), (38.5, 147.5)], "lid_far", (36, 143, 13.0, 14.5), 17.0),
    ("kn", "en", STALK_NEAR, EYE_NEAR, "pn", [(82, 154), (82, 144.5), (90.5, 144.5), (90.5, 151.5), (86, 151.5), (86, 154)], "lid_near", (86, 147, 12.5, 14.5), 17.0))


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    wipe(src, [(224, 70), (230, 70), (230, 77), (224, 77)], [(161, 110), (166, 110), (166, 117), (161, 117)], [(168, 95), (173, 95), (173, 101), (168, 101)], [(212, 134), (218, 134), (218, 140), (212, 140)],
         [(141, 26), (146, 26), (146, 31), (141, 31)], [(140, 67), (145, 67), (145, 71), (140, 71)], [(196, 169), (203, 169), (203, 176), (196, 176)], [(151, 124), (156, 124), (156, 130), (151, 130)])
    parts = []
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5"])
    slab.reach(smooth_shape([(60, 216), (66, 202), (100, 194), (150, 190), (196, 192), (216, 202), (210, 224), (150, 234), (100, 232), (66, 226)]), shade=0.94)
    slab.take(src, [(44, 256), (44, 206), (240, 196), (240, 256)], list(FEET.values()) + [PLANT])
    parts.append(slab)
    for name, shape in FEET.items():
        foot = new(name, [name, "s1", "s2", "s3", "s4"])
        # Dove il corpo lo copriva niente riga: spostandosi resterebbe un ciuffo nero sopra il piede.
        foot.reach(outlined=False)
        foot.take(src, shape, [PLANT])
        parts.append(foot)
    plant = new("plant", ["leaf", "horn", "body", "fern1", "fern2", "fern3", "fern4"])
    plant.reach(smooth_shape([(50, 178), (60, 168), (80, 168), (104, 166), (108, 184), (90, 196), (58, 194)]), shade=0.94)
    plant.take(src, PLANT)
    parts.append(plant)
    parts += rig_snail_eyes.eyes(src, BONES, BLOCK, INK, EYES, (64, 104, 72), (46, 74, 30), (112, 154, 44), (146, 190, 52), (240, 218, 182))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(212, 228, x)
        rig_snail.slab_weights(w, MARKS, 1 - end)
        w.add("s5", end)
    elif part.name in FEET:
        down = step(*{"f1": (212, 224), "f2": (226, 240), "f3": (222, 236)}[part.name], y)
        w.add(part.name, down)
        rig_snail.slab_weights(w, MARKS, 1 - down)
    elif part.name == "plant":
        # La faccia segue leaf, il mantello il corpo, e da li' in su comanda la felce.
        face = step(128, 96, x)
        horn = step(54, 40, x) * step(190, 182, y) * 0.9
        rise = step(188, 146, y + 0.35 * np.abs(x - 184)) * (1 - face)
        w.chain(["fern1", "fern2", "fern3", "fern4"], 3.0, rise)
        w.add("leaf", face * (1 - horn)).add("horn", face * horn).add("body", np.maximum(1 - face - rise, 0.0))
    elif part.name in ("ef", "en"):
        rig_snail.eye_weights(part, w, (126, 112))
    else:
        w.chain(part.bones, 2.0)


def plant(whip, curl, open_):
    """La felce: un osso dopo l'altro, sempre piu' in ritardo; la cima si arrotola e si srotola."""
    return {"fern1.giro": 0.22 * whip, "fern2.giro": late(0.26 * whip, 0.02), "fern3.giro": late(0.28 * whip, 0.045) + 0.25 * curl, "fern4.giro": late(0.24 * whip, 0.07) + 0.9 * curl - 6.0 * open_,
            "fern3.lungo": 0.04 * open_, "fern2.lungo": 0.03 * open_, "horn.giro": late(-0.3 * whip, 0.05)}


SNAIL = rig_snail.Snail(plant, roll=(5.0, 5.0), wilt=(-160.0, 30.0, 0.0), sway=3.0)
# Da stesa la felce si piega di piu', finche' la punta si posa per terra.
DOWN = rig_snail.Snail(plant, roll=(5.0, 5.0), wilt=(-178.0, -4.0, 0.0), sway=3.0)


def pounce():
    """Il balzo addosso: si raccoglie con la felce arrotolata indietro, si stende in volo tutta lunga, e all'impatto
    la felce le passa sopra la testa e frusta giu' davanti. Preme un'altra volta, torna indietro con un saltello e si assesta."""
    s = 1.4
    clip = rig_snail.act(SNAIL, s, (0.3, 0.68, 0.88, 1.18),
        eyes=[(0, 0), (0.22, -0.5), (0.3, -0.45), (0.42, 0.45), (0.58, 0.3), (0.67, -0.6), (0.9, -0.5), (1.06, 0.3), (1.24, -0.1), (s, 0)],
        look=[(0, 0), (0.24, 14), (0.42, -34), (0.58, -22), (0.68, 26), (0.88, 18), (1.05, -14), (1.22, 5), (s, 0)],
        lids=[(0, 0), (0.2, 0.45), (0.3, 0.45), (0.42, 0.15), (0.6, 0.3), (0.67, 1), (0.86, 0.85), (1.02, 0), (s, 0)],
        bend=[(0, 0), (0.24, 7), (0.3, 5), (0.4, -19), (0.5, -8), (0.62, 14), (0.7, 13), (0.78, 7), (0.88, 11), (1.03, -11), (1.18, 3), (1.28, -1), (s, 0)],
        up=[(0, 0), (0.29, 0), (0.42, 12), (0.58, 16), (0.67, 5), (0.7, 1), (0.88, 1), (1.03, 15), (1.17, 0), (s, 0)],
        sink=[(0, 0), (0.24, 5), (0.3, 4), (0.36, 0), (1.17, 0), (1.22, 4), (1.32, 0), (s, 0)],
        ahead=[(0, 0), (0.27, -14), (0.42, 4), (0.68, 14), (0.78, 9), (0.88, 13), (1.18, 0), (s, 0)],
        bunch=[(0, 0), (0.24, 1.5), (0.3, 1.4), (0.42, -1.5), (0.57, -1.2), (0.7, 1.2), (0.78, 0.6), (0.88, 1.0), (1.02, -0.8), (1.2, 0.9), (1.3, -0.1), (s, 0)],
        whip=[(0, 0), (0.24, -50), (0.3, -56), (0.42, -86), (0.55, -66), (0.65, 162), (0.75, 122), (0.86, 158), (0.93, 138), (1.07, -24), (1.22, 10), (1.32, -2), (s, 0)],
        curl=[(0, 0), (0.24, 46), (0.32, 44), (0.46, -26), (0.56, 20), (0.66, -60), (0.76, -20), (0.87, -56), (1.05, 12), (1.24, -4), (s, 0)],
        open_=[(0, 0), (0.26, -0.45), (0.44, 0.5), (0.68, 0.7), (0.9, 0.3), (1.15, 0), (s, 0)],
        nod=[(0, 0), (0.26, 7), (0.42, -14), (0.58, -4), (0.69, 12), (0.88, 8), (1.05, -7), (1.2, 3), (s, 0)])
    t = clip["tracks"]
    t["body.lungo"] = keys(s, [(0, 0), (0.24, -0.13), (0.3, -0.11), (0.4, 0.06), (0.52, -0.04), (0.64, 0.02), (0.71, -0.14), (0.8, -0.04), (0.88, -0.1), (1.02, 0.07), (1.2, -0.08), (1.3, 0.01), (s, 0)])
    t["body.largo"] = keys(s, [(0, 0), (0.28, -0.05), (0.44, 0.09), (0.6, 0.06), (0.7, 0.0), (s, 0)])
    return clip


def clips():
    made = rig_snail.clips(SNAIL, rig_snail.lash(SNAIL, (-52.0, 158.0), (40.0, -52.0)))
    made["piomba"] = pounce()
    made["cade"] = rig_snail.fall(DOWN)
    made["si_rialza"] = rig_snail.rise(made["cade"])
    for title, clip in made.items():
        if not clip["loop"]:
            rig_snail_eyes.tread(clip, BONES, MARKS)
    return rig_snail_eyes.narrow(made, BONES, EYES)
