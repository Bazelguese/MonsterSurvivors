"""Ricetta di Corteccino (coniglio, stadio 1): il coniglietto tondo con la mascherina di corteccia. Va a balzelli: le due
zampe dietro insieme, poi le due davanti. Si sforna con python3 tools/rig_bake.py corteccino."""


import numpy as np

import rig_bug
import rig_bunny_mask
import rig_heavy
import rig_moves
from rig_core import Part, ellipse, poly_mask, smooth_shape, step, wipe
from rig_four import Four
from rig_ghignello import HOLE, HOLE_EDGE
from rig_moves import keys, paw

NAME = "coniglio_1"
PICTURE = "coniglio_1"
BLOCK = 1.0
INK = (12, 28, 4)
INK_MAX = 0.13
SPUR = 6.0
TIDY = True
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (128, 190), (110, 150)),
    ("hips", "body", (160, 190), (180, 180)),
    ("chest", "body", (108, 186), (92, 150)),
    ("head", "chest", (90, 122), (60, 80)),
    ("ear_near", "head", (118, 48), (172, 66)), ("ear_tip", "ear_near", (172, 66), (220, 124)),
    ("ear_far", "head", (86, 44), (94, 10)),
    ("lid_far", "head", (53, 80), (53, 105)),
    ("lid_near", "head", (96, 80), (96, 105)),
    ("tail1", "hips", (194, 210), (226, 222)),
    ("fn1", "chest", (106, 178), (106, 206)), ("fn2", "fn1", (106, 206), (106, 232)), ("fn3", "fn2", (106, 232), (100, 246)),
    ("ff1", "chest", (70, 178), (69, 206)), ("ff2", "ff1", (69, 206), (69, 232)), ("ff3", "ff2", (69, 232), (62, 246)),
    ("hn1", "hips", (168, 168), (184, 200)), ("hn2", "hn1", (184, 200), (176, 228)), ("hn3", "hn2", (176, 228), (128, 244)),
    ("hf1", "body", (62, 186), (50, 204)), ("hf2", "hf1", (50, 204), (46, 222)), ("hf3", "hf2", (46, 222), (24, 236)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("ear_near", 0.2, 150.0, 11.0), ("ear_tip", 0.5, 100.0, 8.0), ("ear_far", 0.3, 130.0, 9.0), ("tail1", 0.35, 140.0, 10.0)]

EAR_NEAR = [(98, 44), (106, 38), (118, 32), (140, 29), (141, 20), (131, 8), (133, 1), (147, 2), (151, 9), (164, 7), (165, 16), (155, 22), (154, 29), (180, 36), (208, 52), (208, 61), (220, 80), (228, 110), (228, 138), (220, 138), (208, 126), (200, 118), (196, 122), (189, 121), (180, 106), (178, 114), (172, 114), (156, 105), (150, 100.5), (142, 95.5), (133, 91), (127, 87), (125, 68), (120, 66), (117, 54), (106, 50), (104, 43)]
EAR_FAR = [(60, 48), (66, 38), (78, 29), (89, 27), (89, 20), (80, 14), (80, 5), (90, 4), (96, 10), (104, 4), (112, 5), (110, 16), (100, 22), (100, 27), (110, 27), (118, 30), (108, 35), (98, 42), (92, 47), (86, 46), (82, 39), (76, 40), (68, 47), (62, 51)]
MASK = [(36, 117), (39, 100), (40, 78), (46, 62), (56, 50), (68, 46), (76, 40), (83, 39), (86, 48), (92, 46), (98, 42.5), (105, 43.5), (106, 49.5), (117, 54), (119, 66), (124, 74), (127, 92), (126, 109), (119, 109), (118, 122), (111, 122), (106, 116), (104, 127), (99, 129), (96, 137), (90, 138), (86, 127), (82, 118), (78, 122), (76, 131), (68, 131), (62, 118), (60, 130), (50, 131), (44, 120), (42, 118)]
FN = [(94, 208), (100, 200), (108, 200), (112, 194), (121, 194), (121, 212), (120, 232), (117, 246), (96, 248), (90, 240), (91, 236), (91.5, 214)]
FF = [(56, 206), (62, 204), (66, 208), (74, 206), (84, 216), (85, 230), (82, 246), (54, 248), (54, 240), (57, 232)]
HN = [(144, 170), (152, 162), (156, 148), (160, 134), (160, 124), (176, 128), (192, 140), (204, 158), (208, 176), (206, 194), (198, 208), (198, 230), (190, 238), (176, 245), (134, 254), (130, 250), (117, 250), (116, 242), (122, 230), (128, 222), (124, 214), (123, 196), (126, 182), (134, 173)]
TAIL = [(203, 196), (206, 189), (222, 188), (222, 196), (218, 200), (230, 206), (230, 212), (224, 214), (234, 228), (235, 238), (222, 242), (202, 245), (188, 238), (198, 230), (198, 210)]
HF = [(38, 192), (46, 184), (52, 190), (58, 202), (57, 230), (54, 240), (36, 242), (34, 238), (20, 238), (22, 228), (32, 222), (27, 214), (36, 209), (44, 208), (39, 202)]


def build_parts(src):
    wipe(src, [(134, 90), (146, 96), (145, 100), (134, 96)], [(176, 100), (182, 101), (182, 107), (176, 106)], [(28, 217), (34, 217), (34, 223), (28, 223)], [(110, 242), (118, 242), (117, 248), (110, 248)], [(220, 210), (226, 210), (226, 215), (220, 215)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    tail = new("tail", ["tail1"]).reach(smooth_shape([(186, 208), (196, 194), (208, 200), (206, 226), (194, 232), (184, 222)]))
    tail.take(src, TAIL)
    parts.append(tail)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).reach(smooth_shape([(42, 206), (44, 186), (58, 176), (74, 184), (74, 206), (60, 220)]))
    hf.take(src, HF)
    parts.append(hf)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(57, 214), (57, 186), (68, 174), (82, 184), (83, 214)]))
    ff.take(src, FF)
    parts.append(ff)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(93, 214), (93, 186), (106, 174), (120, 184), (120, 212)]))
    fn.take(src, FN)
    ear = new("ear_near", ["ear_near", "ear_tip"]).reach(smooth_shape([(98, 52), (108, 40), (124, 48), (124, 72), (112, 78), (100, 68)]))
    ear.take(src, EAR_NEAR)
    far = new("ear_far", ["ear_far"]).reach(smooth_shape([(64, 48), (76, 38), (96, 40), (104, 52), (92, 62), (72, 60)]))
    far.take(src, EAR_FAR)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).reach(smooth_shape([(136, 176), (140, 150), (156, 136), (170, 150), (166, 182), (146, 192)]))
    hn.take(src, HN)
    body = new("body", ["chest", "body", "hips"])
    body.reach(smooth_shape([(52, 132), (54, 104), (76, 88), (108, 88), (132, 100), (138, 130), (100, 146)]), smooth_shape([(120, 150), (146, 128), (172, 134), (192, 160), (194, 196), (170, 216), (132, 214), (112, 190)]))
    clean = src.copy()      # senza il bordo dell'orecchio, che da qui sfiora la schiena
    clean[..., 3] *= poly_mask([(127, 60), (127, 91), (132, 94), (143, 97.5), (153, 102), (172, 116), (172, 60)]) <= 0.5
    body.take_rest(clean, [(30, 116), (104, 96), (125, 94), (132, 98), (143, 101), (152, 105), (164, 114), (164, 150), (150, 174), (132, 196), (120, 202), (108, 206), (86, 218), (66, 212), (40, 192)], [tail, hf, ff, fn, ear, far, hn] + [new("mask", []).take(src, MASK)])
    parts += [fn, hn, body, far, ear]
    head = new("head", ["head"])
    head.take(src, MASK)
    parts.append(head)
    for name, (cx, cy, rx, ry) in (("lid_far", (53, 92.5, 6.8, 12.4)), ("lid_near", (96, 92.5, 11.8, 12.4))):
        lid = new(name, [name])
        lid.fill(ellipse(cx, cy, rx, ry), HOLE_EDGE)
        lid.fill(ellipse(cx, cy - 0.8, rx * 0.84, ry * 0.86), HOLE)
        parts.append(lid)
    return parts


def weigh(part, w):
    if part.name == "body":
        rig_heavy.trunk(w, (128, 160), (128, 96))
    elif part.name == "hind_near":
        # La coscia e' una palla di pelo: resta attaccata al fianco, si muove davvero solo il piede.
        foot = step(208, 228, w.y)
        w.put("hn3", foot).put("hn1", 0.25 * (1 - foot)).put("hips", 0.75 * (1 - foot))
    elif part.name in ("front_near", "front_far", "hind_far"):
        w.leg(part.bones, -7.0, 4.0)
    else:
        w.chain(part.bones, 4.0)


def hopping(seconds, stride, high, ground, flight, lean=10.0):
    """Il passo del coniglio: spinge con le due zampe dietro, vola, atterra con le due davanti, e il dietro le raggiunge."""
    k = lambda *p: keys(seconds, [(t * seconds, v) for t, v in p])
    t = {"body.y": k((0, -3), (0.12, 0), (0.34, flight), (0.52, flight * 0.6), (0.66, -4), (0.8, flight * 0.25), (1, -3)), "body.giro": k((0, 2), (0.16, -lean), (0.36, -0.4 * lean), (0.6, lean), (0.78, 0.6 * lean), (1, 2)),
         "chest.giro": k((0, 0), (0.3, 3), (0.62, -3), (1, 0)), "hips.giro": k((0, 4), (0.3, -8), (0.66, 9), (1, 4)), "hips.y": k((0, 0), (0.3, -3), (0.7, 5), (1, 0)), "hips.x": k((0, 4), (0.32, -5), (0.76, 5), (1, 4)), "chest.x": k((0, -3), (0.34, 6), (0.7, -3), (1, -3)),
         "head.giro": k((0, 0), (0.18, 7), (0.42, 2), (0.62, -9), (0.8, 0), (1, 0)), "head.y": k((0, 0), (0.3, 3), (0.66, -5), (0.84, 1), (1, 0)), "ear_near.giro": k((0, 0), (0.2, 14), (0.44, 24), (0.66, -10), (0.84, 4), (1, 0)), "ear_far.giro": k((0, 0), (0.24, 8), (0.5, 12), (0.7, -10), (1, 0)),
         "tail1.giro": k((0, 0), (0.24, -12), (0.6, 12), (1, 0))}
    for name, start, up, late, curl in (("hn", 0.84, 1.0, 0.5, 0.0), ("hf", 0.88, 1.0, 0.5, 0.0), ("fn", 0.58, 1.0, 1.2, 26.0), ("ff", 0.54, 1.0, 1.2, 26.0)):
        for what, values in paw(seconds, start, ground, stride, high * up, curl, late).items():
            t[f"{name}.{what}"] = values
    return {"seconds": seconds, "loop": True, "stride": stride / ground, "tracks": t}


def clips():
    r = Four(BONES, down=17.0, splay=(18.0, 14.0, 8.0, 0.0), whip=[0.0])
    made = rig_bunny_mask.clips(r)
    made["cammina"] = hopping(0.62, 26.0, 9.0, 0.36, 11.0)
    made["corre"] = hopping(0.42, 34.0, 13.0, 0.24, 18.0, 13.0)
    made["galoppa"] = hopping(0.34, 40.0, 16.0, 0.135, 24.0, 15.0)
    # Della zampa dietro lontana si vede solo il piede: va dove va il corpo.
    # La coda striscia quasi per terra: quando il davanti si alza lei non va sotto.
    for title, clip in made.items():
        t, n = clip["tracks"], 60
        get = lambda name: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, np.size(t.get(name, 0.0))), np.atleast_1d(t.get(name, 0.0)))
        t["tail1.giro"] = get("tail1.giro") - 0.9 * (get("body.giro") + get("hips.giro"))
        if title in ("cade", "si_rialza"):
            t["tail1.y"] = get("tail1.y") + (10.0 * np.sin(np.pi * np.linspace(0, 1, n)) if title == "si_rialza" else 2.0 * np.linspace(0, 1, n))
    walk = made["cammina"]
    made = rig_bug.leash({title: clip for title, clip in made.items() if clip is not walk}, {"hf": (54, 200)}, 10.0, pivot=(128, 190))
    return {**made, "cammina": walk}
