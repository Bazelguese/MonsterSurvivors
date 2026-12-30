"""Ricetta di Corteccino (coniglio, stadio 1): il coniglietto tondo con la mascherina di corteccia. Va a balzelli: le due
zampe dietro insieme, poi le due davanti. Si sforna con python3 tools/rig_bake.py corteccino."""


import numpy as np

import rig_bug
import rig_bunny_mask
import rig_heavy
import rig_cut
import rig_dots
import rig_moves
from rig_core import RES, Part, curve, ellipse, smooth_shape, step, wipe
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
    ("ear_near", "head", (108, 56), (158, 56)), ("ear_mid", "ear_near", (158, 56), (194, 84)), ("ear_tip", "ear_mid", (194, 84), (222, 128)),
    ("ear_far", "head", (93, 32), (94, 10)), ("bud", "head", (143, 33), (149, 12)),
    ("lid_far", "head", (53, 82.5), (53, 105)),
    ("lid_near", "head", (96, 82.5), (96, 105)),
    ("tail1", "hips", (194, 210), (226, 222)),
    ("fn1", "chest", (106, 178), (106, 206)), ("fn2", "fn1", (106, 206), (106, 232)), ("fn3", "fn2", (106, 232), (100, 246)),
    ("ff1", "chest", (70, 178), (69, 206)), ("ff2", "ff1", (69, 206), (69, 232)), ("ff3", "ff2", (69, 232), (62, 246)),
    ("hn1", "hips", (168, 168), (184, 200)), ("hn2", "hn1", (184, 200), (176, 228)), ("hn3", "hn2", (176, 228), (128, 244)),
    ("hf1", "body", (62, 186), (50, 204)), ("hf2", "hf1", (50, 204), (46, 222)), ("hf3", "hf2", (46, 222), (24, 236)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("ear_near", 0.15, 150.0, 11.0), ("ear_mid", 0.25, 120.0, 9.0), ("ear_tip", 0.4, 100.0, 8.0), ("ear_far", 0.3, 130.0, 9.0), ("bud", 0.35, 110.0, 8.0), ("tail1", 0.35, 140.0, 10.0)]

# I due germogli stanno sulla testa, non sull'orecchio: quando lui passa davanti loro restano li'.
BUD_FAR = [(76, 0), (114, 0), (114, 22), (101, 24), (100, 27), (96.5, 29), (95.5, 33.5), (89.5, 33.5), (88.5, 27), (87, 23), (76, 18)]
BUD_NEAR = [(128, 0), (170, 0), (170, 26), (156, 26), (156, 27.4), (140, 27.4), (140, 24), (128, 20)]
# Lo spiraglio fra maschera, orecchio e petto: di li' si vede il collo.
GAP = [(125.5, 80.5), (133, 86.5), (133, 88.4), (125.5, 88.4)]
NAPE = [(56, 54), (56, 0), (131, 0), (131, 29), (120, 32), (108, 37), (98, 45), (92, 47), (86, 45), (82, 39), (76, 40), (68, 47)]
MASK = [(36, 117), (39, 100), (40, 78), (46, 62), (56, 50), (68, 46), (76, 40), (83, 39), (86, 48), (92, 46), (98, 42.5), (105, 43.5), (106, 49.5), (117, 54), (119, 66), (124, 74), (127, 92), (126, 109), (119, 109), (118, 122), (111, 122), (106, 116), (104, 127), (99, 129), (96, 137), (90, 138), (86, 127), (82, 118), (78, 122), (76, 131), (68, 131), (62, 118), (60, 130), (50, 131), (44, 120), (42, 118)]
FN = [(90, 248), (90, 214), (94, 210), (99, 205), (103, 202.5), (107, 208), (112, 201), (117, 192), (122, 194), (122, 246)]
FF = [(56, 206), (62, 204), (66, 208), (74, 206), (84, 216), (85, 230), (82, 246), (54, 248), (54, 240), (57, 232)]
HN = [(144, 170), (152, 162), (156, 148), (160, 134), (160, 124), (176, 128), (192, 140), (204, 158), (208, 176), (206, 194), (198, 208), (198, 230), (190, 238), (176, 245), (134, 254), (130, 250), (117, 250), (116, 242), (122, 230), (128, 222), (124, 214), (123, 196), (126, 182), (134, 173)]
TAIL = [(203, 196), (206, 189), (222, 188), (222, 196), (218, 200), (230, 206), (230, 212), (224, 214), (234, 228), (235, 238), (222, 242), (202, 245), (188, 238), (198, 230), (198, 210)]
HF = [(38, 192), (46, 184), (52, 190), (58, 202), (57, 230), (54, 240), (36, 242), (34, 238), (20, 238), (22, 228), (32, 222), (27, 214), (36, 209), (44, 208), (39, 202)]


STEM = (17, 133, 62)
DARK, LIGHT, MOSS, GRASS = (107, 111, 84), (178, 181, 153), (94, 121, 46), (154, 179, 79)
# Dove l'orecchio lungo passa davanti all'altro, e tutto quello che e' suo.
LONG_EAR = [(98, 44), (108, 36), (120, 31), (131, 28), (128, 0), (170, 0), (170, 26), (242, 50), (242, 145), (215, 145), (196, 126), (172, 118), (150, 101), (134, 91), (133, 87), (126, 81), (118, 60), (104, 50)]


def build_parts(src):
    rig_cut.repaint(src, [(133, 90), (148, 97), (146, 101), (133, 96)], INK, lambda c: c.max(-1) > 0.2)
    rig_cut.repaint(src, [(177, 101), (181, 101), (181, 106), (177, 106)], INK, lambda c: c.min(-1) > 0.45)
    # Il gambo del secondo germoglio finisce dietro l'orecchio, sulla nuca: il bordo dell'orecchio gli passa davanti.
    rig_cut.repaint(src, [(137, 31.4), (150, 31.4), (150, 36), (137, 36)], LIGHT, lambda c: (c[..., 1] > c[..., 0] + 0.1) | (c.max(-1) < 0.36))
    rig_cut.repaint(src, [(141, 27.4), (153, 27.4), (153, 31.4), (141, 31.4)], INK, lambda c: c.max(-1) >= 0.0)
    hole = rig_cut.area_of([(125, 80), (134, 86), (134, 91), (125, 91)]) & (src[..., 3] < 0.9)
    src[hole] = [c / 255.0 for c in DARK] + [1.0]
    slit = rig_cut.area_of([(131, 88), (138, 90), (149, 97), (149, 101), (131, 97)]) & (src[..., 3] < 0.98)
    src[slit] = [c / 255.0 for c in INK] + [1.0]
    wipe(src, [(28, 217), (34, 217), (34, 223), (28, 223)], [(110, 242), (118, 242), (117, 248), (110, 248)], [(220, 210), (226, 210), (226, 215), (220, 215)])
    # Le striscioline di qualcos'altro fra una zampa e l'altra: quando le zampe si aprono resterebbero appese.
    rig_cut.erase(src, [(86.3, 217), (91, 217), (91, 238), (86.3, 238)], [(122.5, 212), (127, 220), (128.5, 227), (124, 232), (122.5, 233)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.8)
    tail = new("tail", ["tail1"]).fill(smooth_shape([(172, 208), (188, 192), (207, 194), (208, 226), (200, 240), (184, 238), (172, 226)]), MOSS)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(43, 206), (45, 188), (58, 178), (72, 184), (76, 206), (74, 226), (66, 236), (50, 236), (42, 226)]), MOSS)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(57.5, 220), (57.5, 190), (62, 178), (70, 174), (79, 178), (84, 190), (84.5, 224), (70, 230)]), DARK)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).fill(smooth_shape([(93, 220), (93, 190), (98, 178), (106, 174), (115, 178), (120.5, 190), (120.5, 222), (106, 230)]), DARK)
    hn = new("hind_near", ["hn1", "hn2", "hn3"]).fill(smooth_shape([(118, 196), (120, 172), (128, 150), (140, 134), (156, 124.5), (172, 126), (178, 150), (160, 176), (140, 200), (124, 206)]), DARK)
    hn.fill(smooth_shape([(120, 204), (120, 182), (126, 170), (140, 164), (156, 168), (156, 186), (140, 206)]), GRASS)
    body = new("body", ["chest", "body", "hips"]).fill(smooth_shape([(44, 128), (46, 106), (62, 92), (84, 86), (110, 86), (130, 91), (144, 98), (140, 130), (100, 146), (60, 140)]), DARK)
    # La nuca: tutta la testa che c'e' dietro la maschera, ferma con lei, e sotto e' il collo, che scende dietro al petto e lo segue. L'orecchio nasce li' dentro, a punta e senza bordo.
    back = [(114, 29.5), (126, 30), (135, 33), (141.5, 39), (145, 48), (146, 60), (145, 76), (144, 92), (146, 112)]
    nape = new("nape", ["head", "chest"]).reach(outlined=False, grow=0.0).fill(curve([(58, 66), (62, 52), (72, 38), (88, 31), (104, 29.5)]) + curve(back) + [(120, 116), (70, 112), (60, 90)], DARK)
    nape.fill([(98, 32), (118, 32), (128, 32.5), (135, 36), (140, 42), (142, 49), (139, 49), (136, 46), (133, 46), (131, 42), (120, 42), (117, 39), (106, 40), (98, 43)], LIGHT)
    nape.stroke([(80, 31), (88, 29), (100, 28.5), (110, 29)] + curve(back), 3.8)
    ear = new("ear_near", ["ear_near", "ear_mid", "ear_tip"]).reach(outlined=False).fill(smooth_shape([(97, 45), (108, 37), (124, 32), (138, 30), (156, 31), (150, 40), (132, 50), (132, 78), (124, 85), (115, 75), (107, 62), (102, 55)]), DARK)
    ear.fill(smooth_shape([(130, 33), (142, 31.5), (156, 33), (150, 40), (132, 42)]), LIGHT)
    ear.fill([(107, 60), (113, 63), (122, 66.5), (130, 67.5), (130, 86), (124, 85), (115, 75)], MOSS)
    ear.stroke(curve([(106, 58), (113, 62.5), (120, 66), (128, 67.5)]), 3.8)
    ear.stroke(curve([(106, 59), (111, 68), (117, 76), (127, 85)]), 3.8)
    ear.stroke([(136, 28.5), (143, 28), (150, 28.5), (156, 30.5)], 3.8)
    bud_far, bud = new("bud_far", ["ear_far"]).reach(grow=0.0), new("bud", ["bud"]).reach(grow=0.0, outlined=False)
    bud.stroke([(147.5, 25), (146.5, 31), (143, 36)], 8.5).stroke([(147.5, 25), (146.5, 31), (143, 36)], 3.4, STEM)
    head = new("head", ["head"])
    bud.take(src, BUD_NEAR).reach(keeps=True)
    rig_cut.share(src, [(head, MASK), (bud_far, BUD_FAR), (ear, LONG_EAR), (nape, [NAPE, GAP]), (body, None), (hn, HN), (fn, FN), (ff, FF), (hf, HF), (tail, TAIL)], INK_MAX, 4.6, without=bud.real[..., 3] > 0.5, even=0.9)
    body.real[:int(84 * RES), :, 3] = 0.0
    # I punti neri rimasti attaccati alla riga di un altro.
    dark = lambda c: c.max(-1) < 0.3
    for part, spot in ((fn, [(97, 198), (116, 198), (116, 212), (97, 212)]), (ff, [(61, 200), (78, 200), (78, 214), (61, 214)]), (hn, [(152, 138), (163, 132), (163, 160), (148, 166)]), (body, [(48, 104), (128, 100), (128, 134), (100, 142), (48, 136)]), (nape, [(68, 36), (90, 34), (90, 50), (68, 50)]), (nape, [(122, 76), (136, 76), (136, 92), (122, 92)])):
        rig_cut.touch_up(src, part, spot, DARK, dark)
    parts = [tail, hf, ff, fn, hn, nape, body, bud, ear, bud_far, head]
    for name, (cx, cy, rx, ry) in (("lid_far", (53, 92.5, 6.8, 12.4)), ("lid_near", (96, 92.5, 11.8, 12.4))):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(ellipse(cx, cy, rx, ry), HOLE_EDGE)
        lid.fill(ellipse(cx, cy - 0.8, rx * 0.84, ry * 0.86), HOLE)
        parts.append(lid)
    rig_dots.sweep(src, parts)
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
    elif part.name == "nape":
        low = step(66, 98, w.y)
        w.put("chest", low).put("head", 1 - low)
    elif part.name == "ear_near":
        w.chain(part.bones, 9.0)
    else:
        w.chain(part.bones, 4.0)


def hopping(seconds, stride, ground, flight, lean, ear):
    """Il passo del coniglio: si raccoglie, spinge con le due zampe dietro, vola disteso, atterra con le due davanti, e il
    dietro le scavalca. L'orecchio lungo resta indietro in ogni cosa: giu' quando sale, su quando cade, e ricade per ultimo."""
    k = lambda *p: keys(seconds, [(t * seconds, v) for t, v in p])
    y = k((0, -4), (0.13, 2), (0.36, flight), (0.5, 0.9 * flight), (0.66, -4), (0.76, -5), (0.86, 4), (1, -4))
    long = k((0, -0.05), (0.2, 0.05), (0.4, 0.04), (0.66, -0.07), (0.84, 0.0), (1, -0.05))
    t = {"body.y": y, "body.giro": k((0, 1), (0.16, -lean), (0.36, -0.5 * lean), (0.58, 0.9 * lean), (0.76, 0.8 * lean), (1, 1)),
         "chest.giro": k((0, 0), (0.3, 4), (0.62, -4), (1, 0)), "hips.giro": k((0, 5), (0.3, -10), (0.66, 11), (1, 5)), "hips.y": k((0, 0), (0.3, -3), (0.7, 6), (1, 0)), "hips.x": k((0, 6), (0.32, -7), (0.78, 7), (1, 6)), "chest.x": k((0, -3), (0.34, 7), (0.7, -3), (1, -3)),
         "head.giro": k((0, 4), (0.18, 9), (0.42, 2), (0.6, -0.9 * lean), (0.78, 3), (1, 4)), "head.y": k((0, -2), (0.3, 3), (0.68, -6), (0.86, 2), (1, -2)), "ear_far.giro": k((0, 0), (0.24, 14), (0.56, -20), (0.74, 14), (1, 0)), "tail1.giro": k((0, 0), (0.24, -14), (0.6, 16), (1, 0))}
    for bone in ("body", "chest", "hips"):
        t[f"{bone}.lungo"], t[f"{bone}.largo"] = long, -0.8 * long
    for bone, share, late in (("ear_near", 0.6, 0.0), ("ear_mid", 0.6, 0.05), ("ear_tip", 0.8, 0.1)):
        t[f"{bone}.giro"] = share * np.interp((np.linspace(0, 1, len(y)) - late) % 1.0, np.linspace(0, 1, len(y)), k((0, 0.2 * ear), (0.2, -0.7 * ear), (0.42, 0.1 * ear), (0.62, ear), (0.76, -0.4 * ear), (0.9, 0.1 * ear), (1, 0.2 * ear)))
    air = np.maximum(y, 0.0)
    for name, start, late, curl, up in (("hn", 0.84, 0.6, 14.0, 0.8), ("hf", 0.88, 0.6, 10.0, 0.8), ("fn", 0.58, 0.9, 30.0, 0.9), ("ff", 0.53, 0.9, 30.0, 0.9)):
        for what, values in paw(seconds, start, ground, stride, 8.0, curl, late).items():
            t[f"{name}.{what}"] = values + (up * air * (values > 0) if what == "y" else 0.0)
    return {"seconds": seconds, "loop": True, "stride": stride / ground, "tracks": t}


def clips():
    r = Four(BONES, down=20.0, splay=(18.0, 14.0, 8.0, 0.0), whip=[0.0], middle=(122, 150), hip=(172, 214))
    made = rig_bunny_mask.clips(r)
    made["cammina"] = hopping(0.62, 26.0, 0.36, 13.0, 9.0, 26.0)
    made["corre"] = hopping(0.42, 34.0, 0.24, 24.0, 14.0, 40.0)
    made["galoppa"] = hopping(0.33, 42.0, 0.135, 33.0, 18.0, 52.0)
    # La coda striscia quasi per terra: quando il davanti si alza lei non va sotto.
    for title, clip in made.items():
        t, n = clip["tracks"], len(clip["tracks"]["body.y"])
        get = lambda name: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, np.size(t.get(name, 0.0))), np.atleast_1d(t.get(name, 0.0)))
        t["bud.giro"] = 0.75 * get("ear_far.giro")
        if title in ("cade", "si_rialza"):
            continue
        t["tail1.giro"] = get("tail1.giro") - 0.9 * (get("body.giro") + get("hips.giro"))
    # Della zampa dietro lontana si vede solo il piede: va dove va il corpo.
    walk = made["cammina"]
    made = rig_bug.leash({title: clip for title, clip in made.items() if clip is not walk}, {"hf": (54, 200)}, 12.0, pivot=(128, 190))
    return {**made, "cammina": walk}
