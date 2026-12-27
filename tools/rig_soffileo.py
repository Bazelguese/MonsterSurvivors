"""Ricetta di Soffileo (leone, stadio 2): il leone col soffione al posto della criniera. La criniera ondeggia attorno al
muso e si gonfia quando soffia. Si sforna con python3 tools/rig_bake.py soffileo."""

import numpy as np

import rig_heavy
import rig_moves
from rig_core import Part, cut, ellipse, moved, smooth_shape, step
from rig_heavy import heavy_walk
from rig_moves import RATE

NAME = "leone_2"
PICTURE = "leone_2"
BLOCK = 2.5
INK = (22, 8, 4)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
FUR, FUR_DARK, EDGE = (166, 194, 58), (62, 88, 34), (40, 20, 20)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (146, 172), (120, 160)),
    ("hips", "body", (160, 172), (190, 168)),
    ("chest", "body", (128, 172), (90, 166)),
    ("head", "chest", (100, 140), (50, 116)),
    ("puff", "head", (68, 116), (68, 50)),
    ("lid_far", "head", (34, 101), (34, 117)), ("lid_near", "head", (71, 103), (71, 124)),
    ("tail1", "hips", (180, 140), (208, 154)), ("tail2", "tail1", (208, 154), (244, 128)),
    ("fn1", "chest", (112, 170), (114, 204)), ("fn2", "fn1", (114, 204), (114, 232)), ("fn3", "fn2", (114, 232), (92, 246)),
    ("ff1", "chest", (70, 172), (66, 206)), ("ff2", "ff1", (66, 206), (62, 226)), ("ff3", "ff2", (62, 226), (44, 238)),
    ("hn1", "hips", (176, 154), (196, 206)), ("hn2", "hn1", (196, 206), (200, 226)), ("hn3", "hn2", (200, 226), (182, 238)),
    ("hf1", "hips", (150, 164), (154, 202)), ("hf2", "hf1", (154, 202), (152, 218)), ("hf3", "hf2", (152, 218), (136, 228)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("puff", 0.12, 110.0, 8.0), ("tail1", 0.3, 120.0, 10.0), ("tail2", 0.6, 90.0, 8.0)]

TAIL = [(178, 132), (186, 136), (206, 144), (213, 146), (213, 136), (222, 136), (222, 124), (232, 124), (236, 112), (246, 112), (248, 142), (254, 146), (252, 156), (242, 158), (242, 167), (226, 167), (210, 162), (192, 161), (186, 156), (183, 146)]
HIND_FAR = [(137, 184), (150, 178), (160, 182), (166, 190), (168, 200), (163, 204), (164, 216), (160, 228), (150, 233), (126, 233), (126, 226), (137, 220), (148, 212), (150, 206), (142, 205), (138, 196)]
FRONT_FAR = [(46, 176), (50, 168), (66, 170), (74, 182), (84, 192), (97, 193), (90, 201), (86, 212), (80, 232), (72, 245), (42, 244), (39, 238), (40, 226), (47, 222), (47, 212), (38, 202), (38, 193), (46, 193)]
FRONT = [(97, 164), (106, 158), (120, 158), (128, 164), (134, 172), (134, 196), (143, 198), (141, 206), (152, 206), (150, 212), (136, 220), (136, 232), (130, 248), (122, 254), (94, 254), (88, 246), (88, 234), (97, 231), (102, 226), (98, 204), (98, 186)]
HIND = [(150, 160), (158, 144), (170, 132), (180, 138), (186, 158), (192, 174), (193, 160), (202, 162), (202, 168), (206, 163), (214, 165), (214, 178), (226, 177), (224, 192), (216, 202), (226, 202), (224, 213), (214, 218), (219, 236), (210, 245), (182, 245), (177, 236), (180, 224), (186, 222), (184, 214), (176, 213), (172, 202), (166, 190), (158, 176)]
MANE = [(0, 58), (20, 38), (60, 16), (92, 16), (122, 32), (142, 56), (152, 80), (154, 98), (149, 118), (143, 126), (138, 132), (140, 140), (133, 149), (122, 152), (116, 159), (109.5, 159), (110, 170), (103, 170), (97, 166), (94, 175), (78, 176), (72, 179), (66, 173), (60, 172), (56, 178), (40, 177), (38, 166), (28, 168), (22, 158), (14, 151), (14, 136), (4, 136), (4, 120), (0, 112)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1", "tail2"]).reach(smooth_shape([(160, 142), (172, 130), (186, 138), (188, 154), (176, 162), (162, 156)]))
    tail.take(src, TAIL)
    parts.append(tail)
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.under = moved(cut(src, HIND), -46, -12, (0.5, 0.55, 0.5))
    hf.take(src, HIND_FAR)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(50, 190), (52, 164), (66, 152), (82, 164), (84, 190), (68, 202)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(150, 170), (154, 144), (170, 128), (184, 140), (188, 168), (172, 188)]))
    hn.take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(96, 178), (98, 150), (114, 138), (130, 150), (132, 180), (114, 192)]))
    fn.take(src, FRONT)
    head = new("mane", ["puff", "head"])
    head.take(src, MANE)
    body = new("body", ["chest", "body", "hips"])
    green = lambda c: (c[..., 1] > c[..., 2] * 1.4) & (c[..., 1] > 0.4)
    body.reach(smooth_shape([(64, 172), (66, 140), (92, 122), (124, 126), (140, 152), (130, 186), (100, 192), (78, 188)]), smooth_shape([(120, 142), (150, 128), (178, 134), (190, 160), (178, 186), (148, 180), (120, 180)]), like=green)
    body.take_rest(src, [(66, 160), (112, 150), (138, 122), (178, 124), (186, 140), (186, 190), (160, 186), (128, 184), (98, 194), (80, 190)], parts + [hn, fn, head])
    parts += [body, hn, fn, head]
    for name, (cx, cy, rx, ry) in (("lid_far", (34, 109, 6.0, 8.5)), ("lid_near", (71, 113.5, 10.8, 11.0))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), FUR_DARK)
        lid.fill(ellipse(cx, cy - 1.6, rx * 0.96, ry * 0.84), FUR)
        lid.stroke(ellipse(cx, cy, rx, ry, 20, 0.1 * np.pi, 0.9 * np.pi), 2.2, EDGE)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (146, 178), (134, 100))
    elif part.name == "mane":
        # Il muso e' rigido; piu' ci si allontana, piu' e' soffione.
        far = np.hypot((x - 66) / 58.0, (y - 108) / 42.0)
        soft = step(0.9, 1.5, far)
        w.put("puff", soft).put("head", 1 - soft)
    elif part.name == "tail":
        w.chain(part.bones, 4.0)
    else:
        w.leg(part.bones, -6.0, 3.0)


# Di quanto si gonfia la criniera: prende fiato, soffia.
PUFFS = {"soffia": [(0, 0), (0.2, 0.14), (0.3, 0.16), (0.37, -0.12), (0.62, -0.08), (0.85, 0.03), (1, 0)], "chiama": [(0, 0), (0.15, -0.06), (0.3, 0.13), (0.7, 0.10), (1, 0)], "incita": [(0, 0), (0.3, -0.05), (0.46, 0.12), (0.7, 0.06), (1, 0)],
         "posa": [(0, 0), (0.2, 0.06), (0.34, -0.08), (0.6, 0.04), (1, 0)], "colpito": [(0, 0), (0.12, -0.12), (0.4, 0.05), (1, 0)], "cade": [(0, 0), (0.1, 0.06), (0.6, -0.10), (0.72, 0.02), (0.85, -0.06), (1, -0.06)], "si_rialza": [(0, -0.06), (0.5, -0.04), (0.7, 0.06), (1, 0)],
         "esulta": [(0, 0), (0.4, 0.09), (1, 0)], "trionfa": [(0, 0), (0.3, 0.09), (0.5, 0), (0.7, 0.10), (1, 0)], "balza": [(0, 0), (0.3, 0.05), (0.62, -0.08), (1, 0)], "piomba": [(0, 0), (0.35, 0.07), (0.5, -0.08), (0.7, 0.03), (1, 0)]}


def puffed(made, bone="puff", much=1.0):
    """La criniera di semi: respira, trema appena e va dietro alla testa."""
    for title, clip in made.items():
        t, s = clip["tracks"], clip["seconds"]
        n = int(round(s * RATE)) + 1
        u = np.linspace(0, 1, n)
        times = max(int(round(s * 1.1)), 1)
        size = 0.018 * np.sin(2 * np.pi * times * u)
        if title in PUFFS:
            size = 0.5 * size * np.sin(np.pi * u) + np.interp(u, *zip(*PUFFS[title]))
        head = np.asarray(t.get("head.giro", np.zeros(n)), float)
        head = np.interp(u, np.linspace(0, 1, len(head)), head)
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = much * size, much * 0.8 * size
        live = np.ones(n) if clip["loop"] else np.sin(np.pi * u)
        t[f"{bone}.giro"] = -0.25 * head + 1.6 * live * np.sin(2 * np.pi * times * u + 1.2)
    return made


def clips():
    made = rig_heavy.clips(down=26.0, nod=6.0, chin=8.0, rump=0.0, walk=heavy_walk(0.72, 34.0, 11.0), turn=0.6, out=36.0, gallop=1.0, gains={"head.giro": 0.75, "tail1.giro": 1.2, "tail2.giro": 1.5})
    return puffed(made)
