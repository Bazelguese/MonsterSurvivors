"""Ricetta di Magnetorpio (scorpione, stadio 2): coperto di cubi d'acciaio. Il grappolo in fondo alla coda picchia da sopra
la testa, le chele di cubi si alzano e calano con lei. Si sforna con python3 tools/rig_bake.py magnetorpio."""

import rig_bug
import rig_heavy
import rig_scorpion
from rig_core import Part, dust, ellipse, smooth_shape, wipe

NAME = "scorpione_2"
PICTURE = "scorpione_2"
BLOCK = 2.0
INK = (2, 2, 4)
INK_MAX = 0.075
SPUR = 7.0
TIDY = True
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
STEEL, STEEL_DARK = (74, 86, 112), (44, 54, 76)
ROLES = rig_bug.ROLES

BONES = [
    ("body", None, (124, 200), (124, 160)),
    ("hips", "body", (140, 176), (164, 150)),
    ("chest", "body", (110, 190), (90, 166)),
    ("head", "chest", (110, 152), (84, 100)),
    ("lid_far", "head", (51, 127), (51, 149)), ("lid_near", "head", (109, 127), (109, 152)),
    ("t1", "hips", (166, 146), (206, 134)), ("t2", "t1", (206, 134), (218, 100)), ("t3", "t2", (217, 98), (220, 46)),
    ("kn1", "chest", (128, 166), (124, 190)), ("kn2", "kn1", (122, 192), (96, 210)),
    ("kf1", "chest", (70, 172), (50, 170)), ("kf2", "kf1", (44, 172), (28, 200)),
    ("fn1", "chest", (134, 168), (138, 200)), ("fn2", "fn1", (138, 200), (129, 230)), ("fn3", "fn2", (129, 230), (144, 247)),
    ("ff1", "chest", (82, 176), (62, 192)), ("ff2", "ff1", (62, 192), (64, 214)), ("ff3", "ff2", (64, 214), (52, 227)),
    ("mn1", "body", (156, 170), (180, 196)), ("mn2", "mn1", (180, 196), (173, 222)), ("mn3", "mn2", (173, 222), (192, 234)),
    ("hn1", "hips", (178, 160), (206, 180)), ("hn2", "hn1", (206, 180), (203, 206)), ("hn3", "hn2", (203, 206), (222, 218)),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("ff1", "ff2", "ff3", -1), ("mn1", "mn2", "mn3", 1), ("hn1", "hn2", "hn3", 1)]
LOOSE = [("t2", 0.08, 140.0, 11.0), ("t3", 0.12, 120.0, 10.0), ("kn2", 0.1, 150.0, 11.0), ("kf2", 0.1, 150.0, 11.0)]

TAIL = [(166, 134), (166, 122), (174, 116), (184, 120), (186, 112), (198, 111), (200, 100), (206, 94), (220, 96), (240, 97), (241, 110), (230, 122), (228, 132), (218, 136), (219, 146), (210, 156), (200, 166), (190, 164), (184, 152), (182, 144), (174, 138)]
BALL = [(207, 94), (207, 90), (196, 86), (190, 76), (186, 64), (188, 54), (200, 44), (212, 42), (224, 36), (238, 46), (246, 58), (254, 76), (252, 88), (240, 98), (224, 97)]
HEAD = [(41, 112), (46, 92), (62, 88), (80, 79), (94, 70), (108, 69), (120, 76), (134, 90), (144, 106), (148, 120), (144, 134), (142, 144), (130, 154), (112, 158), (94, 152), (80, 147), (70, 151), (58, 154), (48, 146), (44, 132)]
CLAW = [(82, 206), (84, 192), (90, 184), (104, 183), (110, 174), (120, 169), (132, 172), (140, 184), (144, 198), (140, 208), (132, 214), (124, 224), (112, 230), (98, 229), (91, 219), (100, 214), (102, 206), (92, 212)]
CLAW_FAR = [(0, 172), (5, 163), (16, 159), (24, 160), (26, 152), (36, 149), (44, 156), (56, 160), (62, 174), (60, 184), (53, 192), (53, 212), (40, 213), (38, 204), (34, 204), (34, 211), (26, 211), (16, 201), (6, 198), (0, 186)]
FRONT = [(118, 224), (126, 216), (134, 212), (141, 206), (143, 190), (150, 190), (150, 200), (146, 207), (138, 214), (138, 228), (149, 240), (149, 252), (138, 255), (122, 248)]
FRONT_FAR = [(48, 231), (48, 219), (58, 210), (56, 200), (53, 190), (60, 184), (72, 182), (88, 180), (84, 190), (73, 200), (73, 210), (79, 220), (75, 231)]
MID = [(146, 187), (150, 178), (158, 172), (170, 174), (182, 184), (191, 196), (190, 206), (184, 212), (188, 220), (198, 230), (192, 239), (168, 239), (165, 222), (168, 200), (156, 194)]
HIND = [(170, 160), (178, 156), (194, 162), (206, 168), (217, 176), (217, 188), (213, 204), (227, 214), (223, 223), (204, 223), (195, 212), (195, 190), (186, 182), (176, 178)]


def build_parts(src):
    wipe(src, [(56, 160), (62, 160), (62, 169), (56, 169)], [(92, 181), (99, 181), (99, 186), (92, 186)], [(50, 200), (57, 200), (57, 207), (50, 207)], [(174, 175), (180, 175), (180, 181), (174, 181)])
    dust(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    dark = lambda c: (c.max(-1) < 0.36) & (c.max(-1) - c.min(-1) < 0.09)
    leg = lambda name, title, shape, root: new(title, [f"{name}{k}" for k in (1, 2, 3)]).reach(smooth_shape(root), like=dark).take(src, shape)
    ball = new("ball", ["t3"]).reach(ellipse(215, 98, 15, 13)).take(src, BALL)
    tail = new("tail", ["t1", "t2", "t3"]).reach(smooth_shape([(154, 156), (156, 138), (170, 130), (184, 140), (182, 156), (168, 162)]))
    tail.take(src, TAIL)
    ff = leg("ff", "front_far", FRONT_FAR, [(62, 194), (70, 174), (86, 166), (96, 176), (86, 190)])
    hn = leg("hn", "hind", HIND, [(166, 172), (166, 154), (180, 148), (194, 160), (186, 176)])
    mn = leg("mn", "mid", MID, [(146, 184), (146, 166), (160, 160), (174, 172), (168, 188)])
    fn = leg("fn", "front", FRONT, [(124, 222), (124, 176), (134, 160), (148, 176), (148, 200), (138, 218)])
    far = new("claw_far", ["kf1", "kf2"]).take(src, CLAW_FAR)
    head = new("head", ["head"]).take(src, HEAD)
    claw = new("claw", ["kn1", "kn2"]).take(src, CLAW)
    parts = [tail, ff]
    # Il grappolo sta davanti a tutto: quando cala picchia davanti alla testa.
    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(56, 176), (62, 146), (90, 132), (130, 126), (160, 132), (178, 146), (184, 166), (166, 184), (120, 190), (76, 186)]), like=dark)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], parts + [ball, hn, mn, fn, far, head, claw])
    parts += [body, hn, mn, fn, head, far, claw]
    for name, (cx, cy, rx, ry) in (("lid_far", (51.5, 138, 5.2, 10.4)), ("lid_near", (109.4, 139.6, 10.4, 12))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), STEEL_DARK)
        lid.fill(ellipse(cx, cy - 1.5, rx * 0.97, ry * 0.86), STEEL)
        lid.stroke(ellipse(cx, cy, rx, ry, 20, 0.3, 2.84), 2.0)
        parts.append(lid)
    return parts + [ball]


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (136, 166), (124, 90))
    elif part.name in ("tail", "claw", "claw_far"):
        w.chain(part.bones, 7.0)
    else:
        w.leg(part.bones, -5.0, 2.0)


def clips():
    made = rig_bug.clips(rig_bug.walk(0.62, 26.0, 11.0), rig_bug.walk(0.4, 40.0, 14.0, 0.5, lean=3.0), rig_bug.walk(0.31, 50.0, 18.0, 0.27, 1.2, flight=7.0, lean=4.0), down=26.0, nod=8.0, chin=8.0, gains={"head.giro": 0.55, "chest.giro": 0.25, "hips.giro": 0.25})
    rig_scorpion.whip(made, [("t1", -8.0, 52.0, -32.0), ("t2", -10.0, 34.0, -46.0), ("t3", -14.0, 26.0, -22.0)])
    rig_scorpion.whip(made, [("kn1", -20.0, 8.0, 0.0), ("kn2", -16.0, 14.0, 6.0)], 0.6)
    return rig_scorpion.whip(made, [("kf1", -16.0, 8.0, 0.0), ("kf2", -20.0, 14.0, 6.0)], 0.6)
