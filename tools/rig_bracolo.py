"""Ricetta di Bracolo (scarabeo, stadio 1): una palla di metallo con le guance di brace, le antenne a ventaglio e i
piedini a punta. La palla si schiaccia e dondola, i piedini zampettano sotto. Si sforna con python3 tools/rig_bake.py bracolo."""

import numpy as np

import rig_bug
import rig_scarab_ember
from rig_core import Part, ellipse, smooth_shape, step, wipe
from rig_four import Four
from rig_moth_candle import fit_lids

NAME = "scarabeo_1"
PICTURE = "scarabeo_1"
BLOCK = 2.0
INK = (2, 2, 2)
INK_MAX = 0.06
SPUR = 7.0
TIDY = True
METAL, METAL_DARK = (63, 55, 60), (52, 45, 50)
ROLES = rig_bug.ROLES
LEGS = []

BONES = [
    ("body", None, (132, 226), (132, 90)),
    ("ear_far", "body", (78, 88), (30, 66)),
    ("ear_near", "body", (180, 106), (228, 84)),
    ("lid_far", "body", (54, 117), (54, 162)),
    ("lid_near", "body", (128.5, 126.5), (128.5, 175.5)),
    ("fn3", None, (148, 226), (147, 250)), ("ff3", None, (52, 218), (46, 236)), ("mn3", None, (190, 218), (198, 240)), ("hn3", None, (216, 208), (228, 230)),
]
LOOSE = [("ear_near", 0.5, 130.0, 8.0), ("ear_far", 0.5, 130.0, 8.0)]

EAR_FAR = [(0, 93), (3, 76), (16, 63), (11, 54), (24, 47), (42, 48), (43, 42), (55, 47), (67, 62), (75, 76), (82, 85), (77, 93), (69, 92), (60, 87), (50, 92), (40, 93), (22, 95)]
EAR_NEAR = [(168, 114), (171, 104), (184, 92), (193, 75), (208, 61), (219, 61), (219, 67), (241, 67), (248, 73), (245, 80), (256, 100), (256, 114), (236, 114), (226, 107), (216, 107), (206, 99), (194, 98.5), (186, 104), (180, 117)]
# La pancia scura dietro, fra il guscio e le zampe: un pezzo suo, attaccato al corpo, se no se la porta via il piede di mezzo.
BELLY = [(170, 206), (184, 190), (196, 183), (204, 175.5), (226, 174), (236, 168), (236, 186), (224, 196), (212, 206), (212, 232), (160, 232), (158, 212)]
FEET = {
    "fn3": [(133, 234), (135, 218), (142, 210), (156, 210), (164, 220), (161, 238), (153, 256), (144, 256), (137, 246)],
    "ff3": [(39, 240), (40, 214), (46, 206), (55, 212), (66, 222), (63, 233), (48, 241)],
    "mn3": [(178, 228), (175, 214), (184, 204), (199, 205), (207, 220), (208, 242), (196, 246), (187, 239)],
    "hn3": [(204, 216), (204, 202), (214, 193), (225, 198), (233, 212), (237, 229), (227, 236), (212, 227)],
}


def build_parts(src):
    wipe(src, [(216, 104), (222, 104), (222, 111), (216, 111)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    far = new("ear_far", ["ear_far"]).reach(smooth_shape([(68, 88), (75, 84), (84, 88), (84, 97), (74, 98)]))
    far.take(src, EAR_FAR)
    parts.append(far)
    for name in ("ff3", "hn3"):
        foot = new(name, [name, "body"])
        foot.take(src, FEET[name])
        parts.append(foot)
    belly = new("belly", ["body"]).reach(smooth_shape([(150, 200), (176, 176), (206, 160), (226, 176), (218, 206), (204, 222), (176, 226), (152, 224)]), grow=0.0)
    belly.take(src, BELLY)
    parts.append(belly)
    body = new("body", ["body"]).reach(smooth_shape([(166, 92), (176, 80), (190, 88), (206, 100), (212, 112), (190, 116), (172, 112)]), smooth_shape([(118, 218), (130, 200), (160, 200), (170, 214), (150, 226)]), grow=0.0)
    body.take_rest(src, [(0, 40), (256, 40), (256, 256), (0, 256)], parts)
    parts.append(body)
    for name in ("mn3", "fn3"):
        foot = new(name, [name])
        foot.take(src, FEET[name])
        parts.append(foot)
    near = new("ear_near", ["ear_near"])
    near.take(src, EAR_NEAR)
    parts.append(near)
    # Le palpebre coprono anche il cerchio nero: chiuso resta solo una riga corta, quasi dritta.
    for name, (cx, cy, rx, ry), line in (("lid_far", (54, 139.5, 14, 22.5), [(47, 150), (54, 151.5), (61, 150)]), ("lid_near", (128.5, 151, 24.5, 24.5), [(114, 160.5), (128, 162.5), (143, 160.5)])):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), METAL)
        lid.fill([(x, max(y, cy + 0.55 * ry)) for x, y in ellipse(cx, cy, rx, ry)], METAL_DARK)
        lid.stroke(line, 4.0)
        parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "belly":
        return
    if part.name in ("fn3", "mn3"):      # davanti alla pancia: rigidi, se no il corpo che cala li schiaccia
        return
    down = step(*{"ff3": (208, 220), "hn3": (196, 210)}[part.name], w.y)
    w.put(part.name, down).put("body", 1 - down)


def clips():
    made = rig_scarab_ember.clips(Four(BONES, down=20.0, hip=(212, 198)))
    fit_lids(rig_bug.leash(made, {"fn": (148, 216), "ff": (54, 210), "mn": (190, 208), "hn": (212, 198)}, 15.0, pivot=(132, 226)))
    # Quando si spiaccica gli occhi si allargano col corpo: le palpebre anche, se no ai lati resta un pezzo d'anello.
    for clip in made.values():
        t = clip["tracks"]
        wide = np.maximum(np.asarray(t["body.largo"], float), 0.0) + 0.6 * np.maximum(-np.asarray(t["body.lungo"], float), 0.0)
        for lid in ("lid_near", "lid_far"):
            t[f"{lid}.largo"] = (1.0 + t[f"{lid}.largo"]) * (1.0 + 1.15 * wide) - 1.0
    return made
