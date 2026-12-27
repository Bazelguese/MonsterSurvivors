"""Ricetta di Sassorpio (scorpione, stadio 1): un sasso con gli occhi, due chele tozze posate a terra e la coda a pezzi di
pietra, che scatta sopra la testa. Si sforna con python3 tools/rig_bake.py sassorpio."""

import numpy as np

import rig_bug
import rig_scorpion
from rig_core import Part, dust, ellipse, smooth_shape

NAME = "scorpione_1"
PICTURE = "scorpione_1"
BLOCK = 1.0
INK = (24, 10, 8)
INK_MAX = 0.14
INK_REACH = 5.0
SPUR = 7.0
TIDY = True
ROCK, ROCK_DARK = (190, 130, 100), (112, 76, 58)
ROLES = rig_bug.ROLES
LEGS = []

BONES = [
    ("body", None, (128, 226), (128, 110)),
    ("lid_far", "body", (43, 152), (43, 189)), ("lid_near", "body", (100, 156), (100, 200)),
    ("t1", "body", (200, 154), (222, 122)), ("t2", "t1", (224, 128), (236, 92)), ("t3", "t2", (234, 94), (230, 62)), ("t4", "t3", (226, 66), (202, 50)), ("t5", "t4", (198, 54), (150, 54)),
    ("fn3", None, (150, 220), (112, 236)), ("ff3", None, (40, 200), (14, 216)), ("mn3", None, (196, 212), (206, 236)), ("hn3", None, (212, 196), (228, 218)),
]
LOOSE = [("t2", 0.06, 160.0, 12.0), ("t3", 0.08, 150.0, 12.0), ("t4", 0.1, 140.0, 11.0), ("t5", 0.12, 130.0, 10.0)]

T1 = [(180, 116), (190, 110), (208, 109), (224, 118), (232, 130), (236, 146), (232, 158), (220, 168), (206, 172), (206, 150), (196, 130)]
T2 = [(199, 112), (200, 104), (212, 93), (222, 89), (238, 90), (252, 96), (254, 112), (248, 130), (240, 146), (232, 146), (230, 130), (222, 116), (208, 109)]
T3 = [(202, 80), (212, 78), (222, 72), (228, 60), (228, 50), (238, 50), (250, 64), (255, 84), (252, 98), (238, 91), (222, 89), (211, 94), (203, 86)]
T4 = [(190, 32), (204, 30), (218, 38), (232, 51), (228, 62), (220, 73), (210, 79), (194, 77), (199, 66), (200, 50), (194, 38)]
T5 = [(130, 48), (142, 36), (146, 28), (158, 20), (178, 20), (190, 30), (199, 44), (200, 60), (195, 75), (180, 87), (164, 90), (148, 84), (138, 68), (137, 54)]
CLAW = [(104, 242), (105, 220), (110, 204), (122, 192), (140, 186), (156, 184), (172, 190), (181, 202), (183, 218), (176, 236), (164, 248), (146, 254), (116, 252), (114, 244)]
CLAW_FAR = [(0, 206), (3, 190), (14, 174), (32, 162), (35, 176), (40, 188), (46, 200), (52, 208), (40, 224), (32, 231), (25, 226), (18, 230), (8, 222)]
MID = [(176, 200), (177, 188), (188, 182), (200, 186), (212, 200), (219, 216), (219, 236), (209, 241), (196, 234), (182, 222)]
HIND = [(191, 184), (194, 176), (208, 171), (223, 175), (230, 186), (236, 196), (239, 214), (228, 223), (218, 219), (212, 200), (202, 187)]


def build_parts(src):
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    t1 = new("t1", ["t1"]).reach(smooth_shape([(176, 152), (182, 124), (198, 112), (216, 118), (218, 146), (204, 168), (186, 168)])).take(src, T1)
    t2 = new("t2", ["t2"]).reach(ellipse(222, 126, 17, 17)).take(src, T2)
    t3 = new("t3", ["t3"]).reach(ellipse(232, 92, 17, 14), ellipse(222, 64, 11, 13)).take(src, T3)
    t4 = new("t4", ["t4"]).reach(ellipse(196, 56, 14, 19)).take(src, T4)
    t5 = new("t5", ["t5"]).take(src, T5)
    far = new("claw_far", ["ff3"]).reach(smooth_shape([(30, 196), (34, 168), (48, 164), (58, 184), (54, 204)])).take(src, CLAW_FAR)
    hind = new("hind", ["hn3"]).reach(ellipse(206, 192, 13, 13)).take(src, HIND)
    mid = new("mid", ["mn3"]).take(src, MID)
    claw = new("claw", ["fn3"]).take(src, CLAW)
    back, tip = [far, t3, t2, t1], [t4, t5]
    stone = lambda c: (c[..., 0] > c[..., 2] * 1.25) & (c.max(-1) > 0.25)
    body = new("body", ["body"])
    body.reach(smooth_shape([(60, 200), (110, 190), (160, 180), (204, 172), (200, 196), (176, 214), (140, 226), (100, 224), (70, 214)]), like=stone)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], back + tip + [hind, mid, claw])
    parts = back + [body, hind, mid, claw]
    lids = []
    for name, (cx, cy, rx, ry) in (("lid_far", (43.5, 170, 11.0, 20.4)), ("lid_near", (100.5, 178, 21, 23.6))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), ROCK)
        lid.stroke(ellipse(cx, cy - 1, rx * 0.88, ry * 0.88, 24, 0.12 * np.pi, 0.88 * np.pi), 2.6)
        lids.append(lid)
    # La punta della coda sta davanti a tutto: quando scatta cade sopra la testa.
    return parts + lids + tip


def weigh(part, w):
    pass


def clips():
    made = rig_bug.clips(rig_bug.walk(0.46, 18.0, 8.0, sway=1.6), rig_bug.walk(0.3, 26.0, 10.0, 0.4, 1.6, lean=3.0), rig_bug.walk(0.26, 32.0, 11.0, 0.16, 1.8, flight=10.0, lean=5.0), down=14.0, times=0.85, gains={"body.giro": 0.5, "head.giro": 0.45})
    made = rig_bug.ball(made, head=0.25)
    # Le chele sono larghe: se si girano quanto una zampa vera la punta va sotto terra.
    for clip in made.values():
        for foot in ("fn", "ff", "mn", "hn"):
            if f"{foot}.giro" in clip["tracks"]:
                clip["tracks"][f"{foot}.giro"] = 0.4 * np.asarray(clip["tracks"][f"{foot}.giro"], float)
    rig_scorpion.stamp(made, {"fn": 1.0, "ff": 0.8})
    rig_scorpion.whip(made, [("t1", -10.0, 44.0, -52.0), ("t2", -9.0, 24.0, -30.0), ("t3", -8.0, 2.0, -10.0), ("t4", -8.0, -10.0, 8.0), ("t5", -14.0, -14.0, 10.0)])
    return rig_bug.leash(made, {"fn": (150, 206), "ff": (44, 190), "mn": (192, 196), "hn": (206, 188)}, 8.0, pivot=(128, 226))
