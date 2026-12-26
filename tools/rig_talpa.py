"""PROVA: ricetta di Scavino, la talpa-geode (stadio 2). Quattro zampe pesanti, il busto di
pietra coi cristalli (ognuno rigido, attaccato alla base), la testa col collare e la trivella.
La trivella ha tre disegni di ricambio che, uno dopo l'altro, la fanno girare.
Si sforna con python3 tools/rig_bake.py talpa."""

import numpy as np

from rig_core import Part, poly_mask, segment_distance, step, wipe
from rig_moves import cycle, keys, paw, square, wave

NAME = "talpa_geode_2"
PICTURE = "talpa_geode_2"
BLOCK = 2.0

INK = (15, 13, 11)
FUR = (90, 71, 44)
FUR_LIGHT = (130, 112, 82)
FUR_DARK = (70, 56, 34)
ROCK = (100, 84, 78)
STEEL = (156, 136, 128)
STEEL_LIGHT = (226, 212, 204)
STEEL_DARK = (100, 84, 78)
SEAM = (44, 18, 18)

BONES = [
    ("body", None, (160, 186), (130, 170)),
    ("hips", "body", (196, 170), (226, 160)),
    ("chest", "body", (138, 160), (104, 150)),
    ("head", "chest", (118, 134), (64, 143)),
    ("drill", "head", (62, 144), (6, 152)),
    ("show_a", "head", (62, 144), (6, 152)),
    ("show_b", "head", (62, 144), (6, 152)),
    ("show_c", "head", (62, 144), (6, 152)),
    ("ruff", "head", (122, 112), (140, 104)),
    ("crest", "head", (100, 92), (118, 70)),
    ("c1", "chest", (98, 72), (97, 12)),
    ("c2", "body", (120, 78), (136, 24)),
    ("c3", "body", (148, 104), (174, 4)),
    ("c4", "body", (190, 84), (200, 38)),
    ("c5", "hips", (196, 102), (221, 56)),
    ("c6", "body", (166, 122), (176, 76)),
    ("fn1", "chest", (142, 158), (146, 194)),
    ("fn2", "fn1", (146, 194), (131, 226)),
    ("fn3", "fn2", (131, 226), (100, 242)),
    ("ff1", "chest", (78, 166), (72, 190)),
    ("ff2", "ff1", (72, 190), (55, 212)),
    ("ff3", "ff2", (55, 212), (20, 226)),
    ("hn1", "hips", (208, 166), (226, 192)),
    ("hn2", "hn1", (226, 192), (224, 212)),
    ("hn3", "hn2", (224, 212), (200, 230)),
    ("hf1", "body", (168, 170), (172, 192)),
    ("hf2", "hf1", (172, 192), (168, 210)),
    ("hf3", "hf2", (168, 210), (156, 218)),
]
ROLES = {"stand": "fermo", "go": "cammina", "hit": "trapana", "hurt": "colpito"}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
# I cristalli sono duri: tremano appena e si fermano subito.
LOOSE = [(c, 0.10, 520.0, 20.0) for c in ("c1", "c2", "c3", "c4", "c5", "c6")] + [("ruff", 0.35, 170.0, 13.0), ("crest", 0.35, 190.0, 13.0)]

DRILL = [(0, 168), (0, 146), (30, 128), (42, 125), (60, 125), (65, 132), (67, 158), (62, 166), (40, 166)]
HEAD = [(65, 168), (67, 158), (65, 132), (60, 125), (41, 125), (37, 116), (37, 99), (44, 96), (50, 97), (50, 82), (60, 79), (66, 82), (75, 66),
        (84, 62), (86, 88), (90, 88), (112, 69), (121, 67), (121.5, 103), (128, 98), (143, 98), (143, 118), (137, 122), (127, 126), (134, 128),
        (143, 135), (143, 141), (126, 142), (126, 158), (106, 159), (105, 178), (101, 184), (96, 180), (84, 166), (70, 171), (58, 171), (50, 178), (41, 178), (41, 164)]
CRYSTALS = {
    "c1": [(78, 72), (80, 40), (96, 9), (106, 18), (118, 40), (113, 64), (98, 65), (88, 73)],
    "c2": [(112, 66), (116, 44), (134, 21), (143, 27), (141, 44), (134, 62), (130, 78), (122, 77)],
    "c3": [(131, 78), (135, 60), (142, 34), (170, 1), (182, 2), (191, 40), (186, 74), (172, 74), (156, 92), (152, 107), (142, 106)],
    "c4": [(184, 76), (188, 50), (198, 36), (208, 40), (206, 60), (192, 72), (190, 84)],
    "c5": [(186, 102), (189, 76), (204, 62), (216, 54), (228, 56), (222, 84), (208, 102)],
    "c6": [(152, 118), (155, 96), (174, 75), (184, 80), (184, 104), (174, 125), (166, 125)],
}


def spinning(shift):
    """La trivella che gira: gli stessi colori, con le scanalature a spirale spostate."""
    part = Part("show_" + "abc"[shift], ["show_" + "abc"[shift]], BLOCK, INK)
    tip, top, low = np.array([4.0, 153.0]), np.array([63.0, 126.0]), np.array([64.0, 163.0])
    edge = lambda side, u: (tip[0] + (side[0] - tip[0]) * u, tip[1] + (side[1] - tip[1]) * u ** 0.72)
    rim = [edge(top, u) for u in np.linspace(0, 1, 9)] + [(67, 144)] + [edge(low, u) for u in np.linspace(1, 0, 9)]
    part.fill(rim, STEEL, 5.0)
    for k in range(-1, 5):
        u = (k + shift / 3.0) / 4.0
        cut = lambda v: min(max(v, 0.04), 0.97)
        a, b = edge(top, cut(u + 0.02)), edge(low, cut(u + 0.26))
        c, d = edge(low, cut(u + 0.40)), edge(top, cut(u + 0.14))
        if u < 0.97 and u + 0.4 > 0.05:
            part.fill([a, b, c, d], STEEL_DARK)
            part.stroke([a, b], 2.6, SEAM)
            part.stroke([edge(top, cut(u + 0.19)), tuple((np.array(edge(top, cut(u + 0.19))) + np.array(edge(low, cut(u + 0.45)))) / 2)], 2.6, STEEL_LIGHT)
    part.stroke(rim, 5.0)
    return part


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    wipe(src, [(204, 56), (209, 56), (209, 62), (204, 62)])
    parts = []
    # --- Zampa dietro lontana: si vede solo il piede, la coscia continua sotto la pancia.
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.fill([(154, 164), (184, 164), (181, 200), (178, 218), (152, 218), (157, 196)], FUR_DARK, 5.0)
    hf.take(src, [(150, 224), (156, 214), (164, 203), (166, 188), (182, 188), (182, 222)])
    parts.append(hf)
    # --- Zampa davanti lontana: la spalla sale sotto il collare.
    ff = new("front_far", ["ff1", "ff2", "ff3"])
    ff.fill([(50, 180), (58, 160), (80, 152), (98, 160), (92, 190), (74, 204), (44, 204)], FUR, 5.0)
    ff.take(src, [(8, 236), (8, 214), (30, 200), (40, 178), (50, 178), (58, 171), (70, 171), (84, 172), (94, 184), (94, 192), (84, 206), (76, 222), (66, 236)])
    parts.append(ff)

    # --- Busto: pietra e cristalli; sotto la testa e le zampe si completa.
    body = new("body", ["body"])
    body.fill([(70, 152), (74, 112), (92, 82), (124, 72), (160, 90), (200, 110), (222, 130), (222, 160), (186, 186), (120, 188), (84, 176)], FUR_DARK, 5.0)
    body.fill([(96, 90), (124, 78), (150, 100), (150, 150), (112, 150), (92, 118)], ROCK)
    # La roccia dietro la cresta: senza, quando la testa si abbassa si vede il cielo.
    body.fill([(78, 100), (80, 78), (84, 66), (98, 64), (112, 72), (112, 100)], ROCK)
    body.stroke([(120, 187), (150, 190), (182, 187)], 5.0)
    body.fill([(116, 150), (222, 150), (212, 168), (184, 183), (120, 184)], FUR_DARK)
    fn_hole = [(121, 143), (138, 141), (146, 151), (158, 153), (160, 174), (168, 190), (164, 256), (80, 256), (84, 236), (103, 204), (118, 191)]
    hn_hole = [(180.5, 162), (200, 150), (213, 150), (222, 164), (256, 172), (256, 256), (190, 256), (192, 212), (200, 206), (186, 196), (180.5, 182)]
    body.take(src, [(84, 60), (76, 72), (78, 40), (96, 6), (112, 20), (122, 30), (134, 18), (146, 24), (172, 0), (184, 0), (194, 34), (208, 34), (210, 52), (230, 52),
                    (226, 86), (234, 150), (226, 168), (180, 186), (180, 190), (164, 188), (120, 194), (92, 188), (82, 170), (96, 160)], [HEAD, fn_hole, hn_hole, DRILL])
    parts.append(body)

    hn = new("hind_near", ["hn1", "hn2", "hn3"])
    hn.take(src, hn_hole)
    parts.append(hn)
    fn = new("front_near", ["fn1", "fn2", "fn3"])
    fn.fill([(120, 150), (130, 134), (150, 138), (158, 152), (150, 170), (122, 170)], FUR, 0.0)
    fn.take(src, fn_hole)
    parts.append(fn)

    # --- Trivella (e i suoi ricambi), poi la testa sopra il suo attacco.
    drill = new("drill", ["drill"])
    drill.fill([(56, 128), (68, 130), (70, 158), (56, 162)], INK)
    drill.take(src, DRILL)
    parts.append(drill)
    parts += [spinning(k) for k in range(3)]
    head = new("head", ["head", "ruff", "crest"])
    head.take(src, HEAD)
    parts.append(head)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(176, 206, x)
        front = step(140, 108, x)
        w.put("hips", back).put("chest", front).put("body", np.maximum(1 - back - front, 0.0))
        # Ogni cristallo gira tutto insieme attorno alla sua base.
        for name, shape in CRYSTALS.items():
            near = inside(shape, w.p)
            w.w *= (1 - near)[:, None]
            w.add(name, near)
    elif part.name == "head":
        ruff = step(118, 138, x) * 0.8
        crest = step(92, 72, y) * 0.8 * (1 - ruff)
        w.put("ruff", ruff).put("crest", crest).put("head", 1 - ruff - crest)
    else:
        w.leg(part.bones, -4.0, 4.0)


def inside(shape, p):
    """1 dentro la forma, 0 da 4 pixel fuori in poi."""
    far = np.min([segment_distance(p, shape[k], shape[(k + 1) % len(shape)]) for k in range(len(shape))], 0)
    mask = poly_mask(shape)
    at = np.clip((p * mask.shape[0] / 256).astype(int), 0, mask.shape[0] - 1)
    return np.where(mask[at[:, 1], at[:, 0]] > 0.5, 1.0, np.clip(1 - far / 4.0, 0, 1))


def idle():
    s = 3.6
    k = lambda *p: keys(s, p)
    c = lambda f: cycle(s, f)
    return {"seconds": s, "loop": True, "tracks": {
        # Un respiro lento e pesante; annusa il terreno con la trivella, poi batte un'unghia.
        "body.y": c(wave(0.8, 0.25, 2)), "chest.y": c(wave(1.3, 0.28, 2)), "chest.lungo": c(wave(0.014, 0.25, 2)), "hips.y": c(wave(0.8, 0.36, 2)),
        "head.y": k((0, 0), (0.9, 1.5), (1.4, -4), (2.2, -4), (2.7, 2), (s, 0)),
        "head.x": k((0, 0), (1.4, 3), (2.2, 3), (2.7, -1), (s, 0)),
        "head.giro": k((0, 0), (0.9, -2), (1.4, 6), (1.52, 3), (1.64, 7), (1.76, 3.5), (1.88, 7), (2.1, 5), (2.7, -3), (s, 0)),
        "drill.x": k((0, 0), (1.45, 0), (1.52, 2.5), (1.6, 0), (1.68, 2.5), (1.76, 0), (1.84, 2.5), (1.95, 0), (s, 0)),
        "ruff.giro": c(wave(3.5, 0.1, 2)), "crest.giro": c(wave(-3.0, 0.2, 2)),
        "fn.giro": k((0, 0), (2.7, 0), (2.79, -13), (2.86, 0), (2.95, -13), (3.02, 0), (s, 0)),
    }}


def walk():
    s = 0.92
    c = lambda f: cycle(s, f)
    tracks = {
        # Pesa: a ogni zampa davanti che si posa il busto cade e la testa va giu' con lui.
        "body.y": c(wave(2.4, 0.02, 2, 1.0)), "body.giro": c(wave(1.6, 0.10, 2)), "chest.y": c(wave(2.0, 0.08, 2)), "hips.y": c(wave(2.2, 0.32, 2)),
        "chest.giro": c(wave(2.0, 0.2, 1)), "hips.giro": c(wave(2.5, 0.45, 1)),
        "head.giro": c(wave(3.5, 0.18, 2, 2.0)), "head.y": c(wave(2.0, 0.12, 2, -1.0)), "head.x": c(wave(1.5, 0.3, 2)),
        "ruff.giro": c(wave(5.0, 0.3, 2)), "crest.giro": c(wave(-4.0, 0.35, 2)),
    }
    for name, start in (("hn", 0.0), ("fn", 0.25), ("hf", 0.5), ("ff", 0.75)):
        for what, values in paw(s, start, 0.64, 34.0, 11.0, 20.0).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 34.0 / 0.64, "tracks": tracks}


def drill():
    """Si siede indietro, la trivella parte, scatta e trapana spingendo, poi si stacca."""
    s = 1.4
    k = lambda *p: keys(s, p)
    on, off = 0.16, 1.02
    push = [(0.56, 12), (0.61, 17), (0.66, 13), (0.71, 18), (0.76, 14), (0.81, 19), (0.86, 15), (0.9, 18)]
    t = {
        "body.x": k((0, 0), (0.34, -14), (0.44, -15), (0.56, 16), (0.9, 18), (1.2, -2), (s, 0)),
        "body.y": k((0, 0), (0.34, -7), (0.44, -8), (0.5, 9), (0.57, -3), (0.9, -4), (1.2, 1), (s, 0)),
        "body.giro": k((0, 0), (0.36, -7), (0.44, -8), (0.56, 7), (0.9, 8), (1.2, -1), (s, 0)),
        "hips.y": k((0, 0), (0.4, -3), (0.56, 4), (0.9, 3), (s, 0)), "chest.x": k((0, 0), (0.4, -4), (0.56, 6), (0.9, 7), (s, 0)),
        "head.giro": k((0, 0), (0.36, -15), (0.44, -17), (0.55, 3), (0.62, 0), (0.7, 4), (0.78, 0), (0.86, 4), (1.15, -4), (s, 0)),
        "head.x": k((0, 0), (0.4, -7), *push, (1.12, 0), (s, 0)), "head.y": k((0, 0), (0.4, 4), (0.56, -2), (0.9, -3), (1.12, 1), (s, 0)),
        "drill.via": sum(square(s, on, off, 9.0, turn) for turn in range(3)),
        "ruff.giro": k((0, 0), (0.4, 14), (0.56, -16), (0.7, -8), (0.9, -12), (1.15, 5), (s, 0)),
        "crest.giro": k((0, 0), (0.4, 8), (0.56, -20), (0.9, -16), (1.15, 4), (s, 0)),
        "fn.x": k((0, 0), (0.42, 0), (0.52, 24), (0.57, 28), (1.0, 28), (1.12, 8), (1.22, 0), (s, 0)),
        "fn.y": k((0, 0), (0.42, 0), (0.5, 22), (0.57, 0), (1.0, 0), (1.1, 9), (1.2, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.42, 0), (0.5, -24), (0.57, 0), (s, 0)),
        "ff.x": k((0, 0), (0.4, 0), (0.5, 22), (0.55, 24), (1.06, 24), (1.18, 6), (1.28, 0), (s, 0)),
        "ff.y": k((0, 0), (0.4, 0), (0.48, 20), (0.55, 0), (1.06, 0), (1.16, 8), (1.26, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.4, 0), (0.48, -22), (0.55, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.44, 0), (0.56, 14), (0.9, 12), (1.05, 0), (s, 0)), "hn.y": k((0, 0), (0.44, 0), (0.56, 2), (0.9, 2), (1.05, 0), (s, 0)),
    }
    for turn, name in enumerate("abc"):
        t[f"show_{name}.lungo"] = square(s, on, off, 9.0, turn)
    for at, name in enumerate(("c1", "c2", "c3", "c4", "c5", "c6")):
        shake = [(0.56 + 0.05 * n, (2.6 if (n + at) % 2 else -2.6)) for n in range(8)]
        t[f"{name}.giro"] = k((0, 0), (0.44, 0), *shake, (1.02, 0), (s, 0))
    return {"seconds": s, "loop": False, "beats": (0.44, 0.56, 0.94, 1.26, 0.03, 0.05), "tracks": t}


def hurt():
    s = 0.66
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.07, -11), (0.22, -8), (0.48, 1), (s, 0)), "body.y": k((0, 0), (0.07, 3), (0.18, -7), (0.42, 1), (s, 0)),
        "body.giro": k((0, 0), (0.07, -8), (0.22, -2), (0.44, 1), (s, 0)),
        "head.giro": k((0, 0), (0.07, -20), (0.17, 12), (0.3, 7), (0.48, -3), (s, 0)), "head.x": k((0, 0), (0.07, -8), (0.25, -3), (s, 0)),
        "head.y": k((0, 0), (0.07, 5), (0.19, -6), (0.42, 1), (s, 0)),
        "ruff.giro": k((0, 0), (0.09, -22), (0.24, 14), (0.42, -5), (s, 0)), "crest.giro": k((0, 0), (0.09, -20), (0.24, 12), (0.42, -5), (s, 0)),
        "fn.y": k((0, 0), (0.07, 13), (0.18, 0), (s, 0)), "fn.x": k((0, 0), (0.07, 5), (0.18, -7), (0.36, -7), (0.5, 0), (s, 0)),
        "ff.y": k((0, 0), (0.09, 9), (0.2, 0), (0.38, 0), (0.44, 5), (0.52, 0), (s, 0)), "ff.x": k((0, 0), (0.09, 3), (0.2, -7), (0.38, -7), (0.52, 0), (s, 0)),
    }
    for at, name in enumerate(("c1", "c2", "c3", "c4", "c5", "c6")):
        way = 1 if at % 2 else -1
        t[f"{name}.giro"] = k((0, 0), (0.05 + at * 0.01, 5 * way), (0.12 + at * 0.01, -4 * way), (0.2, 3 * way), (0.28, -2 * way), (0.38, 0), (s, 0))
    return {"seconds": s, "loop": False, "tracks": t}


def clips():
    return {"fermo": idle(), "cammina": walk(), "trapana": drill(), "colpito": hurt()}
