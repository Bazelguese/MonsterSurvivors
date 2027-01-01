"""Ricetta di Rotaiodonte (barracuda, stadio 3): il pesce-drago arrotolato a esse, con la corrente che gli corre sulla
schiena e la bocca accesa. Il corpo ondeggia dalla testa alla coda. Si sforna con python3 tools/rig_bake.py rotaiodonte."""

import numpy as np

import rig_barracuda_rail
import rig_moves
from rig_core import Part, near_to, poly_mask, smooth_shape, step
from rig_float import Float, off_ground

NAME = "barracuda_3"
PICTURE = "barracuda_3"
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
BLOCK = 1.0
INK = (32, 14, 18)
INK_MAX = 0.16
SPUR = 7.0
TIDY = True
FLOATS = True
BLUE, BLUE_DARK = (52, 128, 200), (36, 78, 140)
THROAT = (74, 30, 16)
# Da elite: il passo pesante (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}
LEGS = []

BONES = [
    ("body", None, (160, 112), (160, 86)),
    ("neck", "body", (148, 114), (118, 130)),
    ("head", "neck", (112, 138), (30, 186)),
    ("jaw", "head", (92, 184), (46, 222)),
    ("lid", "head", (78, 160), (80, 174)),
    ("horn", "head", (76, 138), (80, 100)),
    ("fin", "neck", (106, 172), (138, 168)),
    ("sail", "body", (134, 98), (160, 60)), ("sail2", "body", (164, 92), (180, 76)),
    ("c1", "body", (182, 114), (210, 136)), ("c2", "c1", (212, 138), (200, 170)), ("c3", "c2", (196, 174), (172, 200)), ("c4", "c3", (170, 204), (200, 226)), ("tail", "c4", (208, 222), (240, 206)),
]
# Le luci spente: ogni osso che ne porta ha un gemello, e su quelli sta la stessa trama senza luce. Si vede solo quando e' a terra.
LIT = ("body", "neck", "c1", "c2", "c3", "c4", "tail", "head")
# Da nascosta quella trama si raccoglie sui perni: chi sta vicino ha lo stesso, se no fra tre perni restava teso un triangolo, che si vedeva.
HINGES = {"body": (148, 114), "c1": (212, 138), "c3": (170, 204)}
BONES += [(f"show_{name}", name, HINGES.get(name, start), end) for name in LIT for start, end in [next(b for b in BONES if b[0] == name)[2:]]]
LOOSE = [("horn", 0.2, 170.0, 11.0), ("sail", 0.2, 150.0, 10.0), ("sail2", 0.25, 150.0, 10.0), ("tail", 0.3, 110.0, 9.0), ("fin", 0.3, 130.0, 9.0)]

HEAD = [(0, 190), (24, 184), (42, 168), (50, 150), (66, 140), (84, 126), (96, 112), (112, 102), (120, 108), (130, 108), (128, 116), (116, 124), (108, 140), (104, 150), (110, 160), (106, 172), (104, 190), (96, 196), (84, 194), (78, 180), (66, 180), (56, 184), (50, 196), (42, 200), (36, 210), (12, 208), (0, 202)]
JAW = [(32, 224), (34, 214), (44, 208), (46, 202), (52, 206), (56, 204), (62, 206), (66, 198), (74, 196), (78, 190), (84, 184), (92, 184), (98, 194), (88, 200), (80, 204), (68, 220), (54, 230), (42, 230), (42, 224)]
GLOW = [(46, 192), (56, 182), (68, 178), (82, 178), (84, 186), (78, 194), (68, 202), (60, 208), (50, 208), (44, 200)]
HORN = [(66, 142), (68, 118), (74, 100), (80, 96), (86, 100), (84, 114), (90, 126), (86, 136), (76, 144)]
FIN = [(100, 188), (102, 168), (112, 162), (138, 162), (144, 168), (136, 178), (124, 188), (108, 192)]
SAIL = [(116, 106), (124, 92), (140, 68), (152, 58), (162, 54), (168, 62), (160, 74), (158, 84), (154, 92), (140, 98), (132, 104)]
SPINE = [(126, 108), (134, 96), (170, 88), (200, 92), (232, 116), (232, 160), (212, 186), (198, 212), (218, 214), (216, 228), (176, 226), (172, 196), (184, 172), (196, 152), (198, 122), (176, 112), (156, 124), (142, 138), (126, 136)]
BROW = [(76, 132), (92, 114), (110, 104), (126, 104), (124, 114), (110, 130), (90, 148), (78, 146)]
SAIL2 = [(152, 97), (158, 86), (168, 76), (180, 70), (186, 76), (182, 86), (174, 92), (162, 96)]


def spent(image, where):
    """Le luci di un pezzo, spente: resta la trama, grigia come vetro bruciato."""
    c = image[..., :3]
    lit = (c.max(-1) > 0.55) & (c[..., 0] > c[..., 2] - 0.03) & (poly_mask(where) > 0.5) & (image[..., 3] > 0.5)
    lit = near_to(lit, 1.6) & (image[..., 3] > 0.5) & (c.max(-1) > 0.3)
    out = image.copy()
    light = np.clip((c.mean(-1, keepdims=True) - 0.35) / 0.6, 0, 1)
    out[..., :3] = np.array([44, 84, 138]) / 255.0 * (1 - light) + np.array([104, 118, 140]) / 255.0 * light
    out[..., 3] *= lit
    return out


def build_parts(src):
    # Fra il gomito della esse e la punta della pinna c'e' un filo di vuoto: due pixel di contorno in meno, e la maglia li divide.
    for spot in ([(218, 178), (234, 178), (234, 185.2), (218, 185.2)], [(212, 178.8), (218, 178.8), (218, 186), (212, 186)]):
        src[..., 3] *= poly_mask(spot) <= 0.5
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    skin = lambda c: (c.max(-1) > 0.25) & (c[..., 0] < c[..., 2] + 0.05)
    parts = []
    for name, shape, root in (("sail", SAIL, [(120, 112), (124, 98), (142, 92), (156, 92), (150, 108), (134, 116)]), ("sail2", SAIL2, [(154, 102), (158, 92), (172, 88), (178, 96), (168, 106)]), ("horn", HORN, [(68, 146), (72, 132), (84, 128), (90, 136), (82, 148)])):
        part = new(name, [name]).reach(smooth_shape(root), like=skin)
        part.take(src, shape)
        parts.append(part)
    head = new("head", ["head"]).reach(smooth_shape([(80, 150), (100, 128), (120, 116), (126, 130), (118, 156), (100, 172)]), like=skin)
    head.take(src, HEAD)
    fin = new("fin", ["fin"]).reach(smooth_shape([(94, 184), (98, 166), (112, 160), (120, 170), (112, 184)]), like=skin)
    fin.take(src, FIN)
    jaw = new("jaw", ["jaw"]).reach([(76, 196), (84, 180), (98, 174), (102, 188), (90, 198)], like=skin)
    jaw.take(src, JAW, [HEAD])
    glow = new("glow", ["head", "jaw"]).reach(keeps=True)
    glow.fill([(50, 192), (60, 178), (84, 170), (92, 184), (80, 196), (66, 208), (54, 206)], THROAT)
    glow.take(src, GLOW, [HEAD, JAW])
    body = new("body", ["neck", "body", "c1", "c2", "c3", "c4", "tail"])
    body.reach(smooth_shape([(92, 170), (92, 146), (108, 118), (136, 98), (160, 94), (160, 118), (140, 140), (124, 166), (106, 178)]), like=skin)
    # Il collo sotto la testa: azzurro, la gola grigia e la branchia intera col suo contorno (specchiato dal vero veniva una macchia).
    body.fill(smooth_shape([(90, 170), (90, 146), (106, 117), (136, 96), (162, 92), (162, 118), (140, 142), (124, 167), (106, 179)]), (58, 138, 206))
    body.fill([(90, 158), (106, 153), (126, 150), (124, 168), (106, 180), (92, 172)], (134, 146, 162))
    body.fill(smooth_shape([(128, 117), (117, 121), (109, 131), (105.6, 143), (107, 152), (115, 152), (124, 147), (125, 132)]), (114, 124, 134), 2.6)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], parts + [head, fin, jaw, glow])
    lid = new("lid", ["lid"])
    lid.fill([(71, 170), (79, 161), (87, 155), (88, 167), (81, 175), (73, 175)], BLUE)
    lid.stroke([(72.5, 172), (80, 170.4), (87, 166)], 2.4)
    spine, brow = new("show_spine", [f"show_{name}" for name in LIT[:-1]]), new("show_brow", ["show_head"])
    spine.under, brow.under = spent(body.real, SPINE), spent(head.real, BROW)
    return parts[:2] + [body, spine, fin, parts[2], glow, jaw, head, brow, lid]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("body", "show_spine"):
        twin = "" if part.name == "body" else "show_"
        # Lungo la esse: prima verso destra e in giu', poi indietro, poi avanti.
        neck = step(160, 132, x) * step(200, 180, y)
        c1 = step(170, 194, x) * step(178, 160, y)
        # Il mento e il sotto del collo stanno in basso anche loro, ma non sono delle spire.
        back = np.maximum(step(151, 159, x), step(134, 146, x) * step(172, 186, y))
        # La gobba della pancia, sotto il gomito della esse, va con le spire: lasciata al corpo si tirava in una punta.
        c2 = step(122, 158, y) * np.maximum(step(170, 188, x), step(148, 162, y) * back)
        c3 = step(154, 196, y) * back
        c4 = step(204, 222, y) * back
        # La pinna della coda intera, ma non il gomito della esse che le sta appena sopra.
        tail = step(-0.1, 0.25, y - 190 + 0.9 * (x - 210)) * np.maximum(step(202, 218, x), step(214, 206, y) * step(202, 206, x))
        rest = 1.0
        for bone, much in (("tail", tail), ("c4", c4), ("c3", c3), ("c2", c2), ("c1", c1), ("neck", neck)):
            w.put(twin + bone, rest * much)
            rest = rest * (1 - much)
        w.put(twin + "body", rest)
    elif part.name == "glow":
        low = step(186, 206, y)
        w.put("jaw", low).put("head", 1 - low)
    else:
        w.chain(part.bones, 5.0)


def clips():
    made = rig_barracuda_rail.clips(Float(BONES, hip=(210, 170), shoulder=(110, 140), middle=(150, 150)))
    return off_ground(made, [b for b in BONES if not b[0].startswith("show")], PICTURE)
