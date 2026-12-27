"""Ricetta di Tarassaleone (leone, stadio 3): il leone che ruggisce, col soffione nel vento. Le scie d'aria ondeggiano
dietro di lui coi semi, le foglie del collare si muovono, la mascella si chiude e si apre. Si sforna con
python3 tools/rig_bake.py tarassaleone."""

import numpy as np

import rig_heavy
import rig_moves
from rig_core import Part, cut, moved, poly_mask, smooth_shape, step, wipe
from rig_heavy import heavy_walk
from rig_moves import RATE, keys
from rig_soffileo import puffed

NAME = "leone_3"
PICTURE = "leone_3"
BLOCK = 2.0
INK = (4, 8, 4)
INK_MAX = 0.12
SPUR = 6.0
TIDY = True
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (136, 186), (112, 172)),
    ("hips", "body", (148, 186), (176, 180)),
    ("chest", "body", (118, 186), (80, 176)),
    ("ruff", "chest", (92, 168), (76, 196)),
    ("head", "chest", (100, 152), (40, 124)),
    ("puff", "head", (66, 128), (72, 72)),
    ("jaw", "head", (62, 142), (34, 166)),
    ("wa", "puff", (92, 66), (150, 57)),
    ("wb1", "puff", (118, 96), (160, 92)), ("wb2", "wb1", (160, 92), (206, 83)),
    ("wc1", "chest", (112, 142), (150, 138)), ("wc2", "wc1", (150, 138), (192, 116)), ("wc3", "wc2", (192, 116), (252, 88)),
    ("wl", "head", (26, 140), (6, 140)),
    ("tail1", "hips", (164, 166), (192, 174)), ("tail2", "tail1", (192, 174), (210, 146)),
    ("fn1", "chest", (110, 186), (112, 212)), ("fn2", "fn1", (112, 212), (112, 236)), ("fn3", "fn2", (112, 236), (92, 248)),
    ("ff1", "chest", (74, 188), (72, 212)), ("ff2", "ff1", (72, 212), (68, 232)), ("ff3", "ff2", (68, 232), (52, 242)),
    ("hn1", "hips", (156, 176), (174, 212)), ("hn2", "hn1", (174, 212), (178, 230)), ("hn3", "hn2", (178, 230), (164, 242)),
    ("hf1", "hips", (134, 182), (138, 208)), ("hf2", "hf1", (138, 208), (136, 222)), ("hf3", "hf2", (136, 222), (124, 232)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("puff", 0.12, 110.0, 8.0), ("ruff", 0.3, 130.0, 10.0), ("wa", 0.5, 60.0, 6.0), ("wb1", 0.4, 60.0, 6.0), ("wb2", 0.6, 50.0, 5.0), ("wc1", 0.3, 70.0, 7.0), ("wc2", 0.5, 60.0, 6.0), ("wc3", 0.7, 50.0, 5.0), ("wl", 0.4, 60.0, 6.0), ("tail1", 0.3, 120.0, 10.0), ("tail2", 0.6, 90.0, 8.0)]

TAIL = [(160, 157), (166, 160), (186, 167), (189, 158), (194, 156), (194, 150), (206, 148), (206, 141), (214, 141), (214, 160), (219, 168), (212, 184), (203, 185), (190, 182), (172, 178), (165, 170)]
FRONT = [(96, 188), (100, 182), (110, 188), (116, 180), (123, 184), (125, 200), (130, 214), (138, 217), (132, 224), (122, 228), (124, 234), (120, 246), (112, 254), (92, 254), (87, 246), (88, 235), (96, 232), (99, 226), (95, 214), (95, 196)]
FRONT_FAR = [(47, 206), (58, 194), (64, 200), (72, 204), (84, 198), (90, 206), (87, 214), (82, 228), (80, 242), (74, 247), (50, 247), (47, 236), (52, 227), (56, 223), (50, 214)]
HIND_FAR = [(127, 192), (142, 192), (150, 204), (151, 214), (146, 228), (142, 237), (122, 237), (122, 230), (124, 226), (137, 217), (134, 208), (128, 206)]
HIND = [(132, 176), (136, 162), (146, 152), (156, 156), (163, 168), (168, 180), (170, 190), (176, 188), (186, 184), (188, 192), (186, 200), (190, 193), (198, 193), (197, 210), (197, 220), (188, 224), (192, 238), (187, 247), (163, 247), (159, 240), (160, 230), (166, 226), (164, 220), (156, 217), (152, 207), (146, 194), (140, 184)]
MANE = [(14, 134), (14, 122), (17, 106), (26, 88), (30, 80), (44, 72), (60, 64), (80, 64), (84, 68), (98, 72), (112, 84), (124, 94), (133, 107), (133, 114), (139, 120), (139, 132), (124, 132), (119, 140), (112, 152), (98, 168), (92, 177), (52, 182), (49, 174), (38, 172), (30, 165), (22, 158), (24, 150), (20, 140)]
COLLAR = [(20, 166), (26, 158), (34, 164), (42, 172), (52, 182), (74, 178), (92, 177), (98, 168), (112, 152), (118, 145), (138, 145), (138, 155), (133, 160), (138, 168), (128, 173), (126, 181), (116, 182), (111, 191), (100, 187), (95, 184), (92, 197), (88, 204), (82, 198), (72, 206), (62, 200), (58, 195), (50, 205), (45, 205), (44, 197), (38, 195), (28, 193), (28, 184), (24, 180)]
WIND_A = [(58, 68), (76, 58), (94, 58), (94, 44), (118, 44), (122, 56), (152, 54), (152, 60), (120, 72), (98, 77), (80, 66)]
WIND_B = [(110, 88), (124, 84), (140, 88), (143, 68), (168, 68), (168, 80), (210, 80), (210, 88), (168, 99), (172, 118), (148, 122), (148, 109), (130, 110), (120, 104)]
WIND_C = [(116, 140), (124, 132), (140, 129), (160, 127), (184, 118), (184, 104), (194, 90), (210, 90), (222, 84), (256, 84), (256, 96), (228, 104), (228, 114), (210, 114), (200, 130), (180, 147), (140, 147), (118, 146)]
WIND_L = [(0, 110), (18, 110), (15, 124), (14, 132), (0, 132)], [(8, 144), (20, 144), (24, 152), (22, 160), (30, 170), (8, 168)]


def build_parts(src):
    wipe(src, [(166, 174), (189, 178), (190, 187), (166, 187)], [(136, 145), (142, 145), (142, 150), (136, 150)])
    pale = (src[..., 2] > src[..., 1]) & (src[..., :3].max(-1) > 0.35) | (src[..., :3].min(-1) > 0.36)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    for name, bones, shapes, root in (("wind_c", ["wc1", "wc2", "wc3"], [WIND_C], [(92, 156), (100, 140), (122, 134), (132, 142), (120, 152), (100, 162)]), ("wind_b", ["wb1", "wb2"], [WIND_B], [(96, 100), (104, 88), (122, 86), (132, 96), (124, 108), (104, 112)]),
                                      ("wind_a", ["wa"], [WIND_A], [(66, 76), (74, 62), (96, 60), (104, 70), (96, 82), (76, 84)]), ("wind_l", ["wl"], WIND_L, [(8, 130), (14, 114), (28, 116), (34, 150), (26, 166), (14, 160)])):
        wind = new(name, bones).reach(smooth_shape(root), outlined=False, grow=3.0, keeps=True)
        mask = sum(poly_mask(shape) for shape in shapes) > 0.5
        wind.take_mask(src, mask)
        parts.append(wind)
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(146, 168), (156, 156), (168, 162), (170, 176), (158, 184), (146, 180)]))
    tail.take(src, TAIL)
    parts.append(tail)
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -40, -10, (0.55, 0.6, 0.6))
    hf.take(src, HIND_FAR)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(58, 208), (60, 184), (74, 172), (88, 184), (88, 206), (72, 216)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(132, 186), (136, 162), (150, 148), (164, 160), (168, 186), (152, 204)]))
    hn.take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(94, 204), (96, 176), (110, 162), (124, 174), (126, 200), (110, 214)]))
    fn.take(src, FRONT)
    mane = new("mane", ["puff", "head", "jaw"])
    mane.take(src, MANE)
    collar = new("collar", ["ruff", "head"]).reach(smooth_shape([(32, 164), (50, 150), (90, 148), (116, 136), (128, 146), (112, 172), (90, 188), (52, 190)]), outlined=False)
    collar.take(src, COLLAR)
    body = new("body", ["chest", "body", "hips"])
    green = lambda c: (c[..., 1] > c[..., 2] * 1.25) & (c[..., 1] > 0.38)
    body.reach(smooth_shape([(66, 186), (68, 160), (94, 146), (120, 146), (136, 168), (128, 200), (100, 206), (80, 202)]), smooth_shape([(112, 160), (140, 148), (160, 156), (170, 180), (158, 204), (132, 200), (112, 198)]), like=green)
    body.take_rest(src, [(80, 196), (96, 184), (112, 170), (118, 148), (156, 148), (166, 160), (168, 190), (156, 206), (146, 194), (126, 194), (112, 206), (88, 206)], parts + [hn, fn, mane, collar])
    return parts + [body, hn, fn, collar, mane]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (134, 162), (128, 96))
    elif part.name == "mane":
        far = np.hypot((x - 46) / 44.0, (y - 138) / 34.0)
        soft = step(0.95, 1.6, far)
        # La mascella: la bocca aperta e' disegnata, chiudendosi si accorcia da sola.
        jaw = step(146, 164, y) * step(68, 58, x) * (1 - soft)
        w.put("puff", soft).put("jaw", jaw).put("head", 1 - soft - jaw)
    elif part.name == "collar":
        low = step(168, 186, y)
        w.put("ruff", low).put("head", 1 - low)
    elif part.name.startswith("wind") or part.name == "tail":
        w.chain(part.bones, 3.0)
    else:
        w.leg(part.bones, -6.0, 3.0)


# Quanto e' aperta la bocca (1 = come nel disegno, 0 = quasi chiusa).
MOUTH = {"morde": [(0, 0.3), (0.24, 1), (0.36, 1.1), (0.41, 0), (0.55, 0), (0.7, 0.4), (1, 0.3)], "soffia": [(0, 0.3), (0.2, 0), (0.32, 1.15), (0.6, 1.1), (0.8, 0.4), (1, 0.3)], "chiama": [(0, 0.3), (0.1, 0), (0.25, 1.15), (0.68, 1.1), (0.9, 0.3), (1, 0.3)],
         "piomba": [(0, 0.3), (0.3, 0.2), (0.45, 1.1), (0.55, 0), (0.8, 0.3), (1, 0.3)], "colpito": [(0, 0.3), (0.12, 1.1), (0.5, 0.2), (1, 0.3)], "incita": [(0, 0.3), (0.3, 0), (0.46, 1.1), (0.7, 0.8), (1, 0.3)], "cade": [(0, 0.3), (0.1, 1), (0.5, 0.3), (1, 0.15)],
         "si_rialza": [(0, 0.15), (0.6, 0.1), (0.75, 0.6), (1, 0.3)], "trionfa": [(0, 0.3), (0.25, 1.1), (0.5, 0.2), (0.7, 1.1), (1, 0.3)], "esulta": [(0, 0.3), (0.4, 1.1), (1, 0.3)], "teme": [(0, 0.1), (1, 0.1)], "pronto": [(0, 0.6), (0.5, 0.75), (1, 0.6)]}
SHUT = -20.0


def clips():
    made = rig_heavy.clips(down=26.0, nod=6.0, chin=8.0, rump=0.0, walk=heavy_walk(0.8, 34.0, 11.0), turn=0.6, out=36.0, gallop=1.05, gains={"head.giro": 0.7, "tail1.giro": 1.2, "tail2.giro": 1.5})
    puffed(made)
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        u = np.linspace(0, 1, n)
        t["jaw.giro"] = SHUT * (1 - np.interp(u, *zip(*MOUTH.get(title, [(0, 0.3), (0.5, 0.42), (1, 0.3)]))))
        # Il vento non smette mai: un'onda corre lungo le scie; correndo si allungano all'indietro.
        times, fast = max(int(round(s * 1.5)), 1), {"corre": 0.10, "galoppa": 0.16, "cammina": 0.04}.get(title, 0.0)
        blow = np.interp(u, *zip(*[(0, 0), (0.28, -0.1), (0.4, 0.22), (0.65, 0.16), (1, 0)])) if title in ("soffia", "chiama") else 0.0
        for bone, much, late in (("wa", 5.0, 0.1), ("wb1", 4.0, 0.0), ("wb2", 9.0, 0.22), ("wc1", 2.5, 0.0), ("wc2", 6.0, 0.18), ("wc3", 10.0, 0.36), ("wl", 5.0, 0.4)):
            t[f"{bone}.giro"] = much * np.sin(2 * np.pi * (times * u - late))
            t[f"{bone}.lungo"] = fast + blow + 0.05 * np.sin(2 * np.pi * (times * u - late - 0.2))
    return made
