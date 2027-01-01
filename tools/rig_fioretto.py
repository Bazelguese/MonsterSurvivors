"""Ricetta di Fioretto (furetto, stadio 3): criniera, pizzetto e mantello sono fiamme, e
seguono il corpo in ritardo. Si sforna con python3 tools/rig_bake.py fioretto."""

import numpy as np

import rig_moves
from rig_ferret import back_up
from rig_moves import cycle, keys, paw, wave
from rig_core import Part, curve, step, wipe

NAME = "furetto_3"
PICTURE = "furetto_mascherato_3"

INK = (13, 12, 8)
RED = (184, 42, 36)
DARK = (84, 42, 46)
TAN = (226, 177, 118)
MASK = (238, 48, 2)
MASK_DARK = (150, 10, 12)
MOUTH = (92, 16, 24)
TONGUE = (222, 96, 92)
TOOTH = (255, 244, 226)
BLOCK = 0.67

BONES = [
    ("body", None, (128, 206), (104, 204)),
    ("hips", "body", (148, 206), (172, 204)),
    ("chest", "body", (108, 208), (80, 206)),
    ("neck", "chest", (76, 204), (66, 172)),
    ("head", "neck", (68, 160), (24, 146)),
    ("jaw", "head", (42, 166), (18, 169)),
    ("goatee", "jaw", (25, 171), (25, 198)),
    ("ear_near", "head", (76, 142), (74, 127)),
    ("flame", "head", (52, 122), (62, 98)),
    ("flame2", "flame", (66, 100), (92, 84)),
    ("flame3", "flame2", (92, 84), (120, 88)),
    ("lid_near", "head", (43, 148.5), (43, 158)),
    ("lid_far", "head", (12, 147), (12, 155)),
    ("mantle1", "chest", (84, 194), (104, 184)),
    ("mantle2", "mantle1", (104, 184), (128, 166)),
    ("mantle3", "mantle2", (128, 166), (156, 158)),
    ("mantle4", "mantle3", (156, 158), (184, 152)),
    ("tail1", "hips", (170, 200), (194, 206)),
    ("tail2", "tail1", (194, 206), (222, 206)),
    ("tail3", "tail2", (222, 206), (240, 184)),
    ("tail4", "tail3", (240, 184), (244, 160)),
    ("fn1", "chest", (99, 204), (105, 225)),
    ("fn2", "fn1", (105, 225), (103, 242)),
    ("fn3", "fn2", (103, 242), (92, 249)),
    ("ff1", "chest", (64, 212), (63, 228)),
    ("ff2", "ff1", (63, 228), (52, 240)),
    ("ff3", "ff2", (52, 240), (40, 244)),
    ("hn1", "hips", (168, 204), (173, 224)),
    ("hn2", "hn1", (173, 224), (184, 239)),
    ("hn3", "hn2", (184, 239), (174, 245)),
    ("hf1", "hips", (154, 204), (151, 221)),
    ("hf2", "hf1", (151, 221), (140, 234)),
    ("hf3", "hf2", (140, 234), (128, 240)),
]
# Da elite: il passo pesante (prowl) e la spazzata di coda (tail).
ROLES = {**rig_moves.ROLES, "prowl": "incede", "tail": "spazza"}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tail1", 0.2, 90.0, 9.0), ("tail2", 0.45, 70.0, 7.0), ("tail3", 0.7, 55.0, 6.0), ("tail4", 0.9, 45.0, 5.0),
         ("ear_near", 0.5, 170.0, 13.0), ("goatee", 0.9, 70.0, 7.0), ("flame", 0.25, 120.0, 11.0), ("flame2", 0.5, 80.0, 8.0), ("flame3", 0.8, 60.0, 6.5),
         ("mantle1", 0.12, 120.0, 11.0), ("mantle2", 0.4, 80.0, 8.0), ("mantle3", 0.65, 60.0, 7.0), ("mantle4", 0.9, 50.0, 6.0)]

TAIL = [(163, 178), (186, 176), (204, 168), (217, 168), (222, 150), (256, 150), (256, 210), (230, 238), (204, 238), (193.5, 229), (190.8, 224), (189.5, 217.5), (187, 213), (182.5, 210.3), (177.8, 207.8), (175.3, 200.5), (173, 193.5), (170.5, 187.5), (167, 184.5)]
HIND_FAR = [(120, 246), (120, 232), (134, 231), (137.5, 226), (135, 217.5), (140, 215.8), (150, 214), (156, 219), (161, 225), (156, 232), (147, 246)]
FRONT_FAR = [(30, 250), (32, 236), (47, 234), (50, 226), (54, 219.5), (59, 223), (62.5, 225), (70, 228), (70, 234), (63, 249)]
MANTLE = [(71.5, 210.8), (75.6, 210.8), (77, 203), (86, 196), (94, 192.5), (106, 191.5), (116, 193), (127, 189), (134, 181), (141, 178), (152, 178.5), (165, 178), (180, 164), (192, 160), (192, 134), (94, 134),
          (94, 148.5), (82, 148.5), (79.5, 152), (81.5, 159), (84, 166), (88.5, 171), (87, 175), (86, 182), (88, 184.5), (82, 188), (76, 193), (73, 199)]
FRONT_NEAR = [(86.5, 206), (88.5, 219), (93, 226), (97, 228), (97, 236), (86, 243), (86, 256), (113, 256), (118, 238), (119.5, 224), (116.5, 220), (113, 210), (110.5, 202), (109.5, 192), (100, 191), (91, 192)]
HAUNCH = [(149, 210), (152, 199), (158, 191), (166, 189), (171.5, 192), (175.5, 201), (177.5, 207), (181.5, 210.5), (187, 214.5), (190, 226), (192, 230), (195, 250), (167, 251), (168, 236), (174, 228), (163, 228), (157, 222)]
LIP = [(8, 166), (14, 168), (19.5, 169), (20.5, 166.4), (25, 166.2), (29.5, 168.2), (35, 169), (42, 168.5)]
UNDER = LIP + [(43, 172), (41.5, 175.5), (38.5, 178), (38, 190), (30, 206), (8, 206), (6, 170)]
HEAD = [(0, 36), (136, 36), (136, 138), (84.5, 138), (82, 148.5), (79.5, 151), (76.5, 158), (71.5, 164.5), (66, 169), (59, 172), (52, 175), (41, 175), (0, 175)]


def is_leg(c):
    return c[..., 1] < 0.35


def is_fur(c):
    return (c[..., 1] > 0.6) & (c[..., 2] > 0.35)


SPUR = 4.8      # niente punte di contorno nella parte nascosta
INK_MAX = 0.155 # le zampe sono scure: con piu' di cosi' passerebbero per contorno, e il corpo se le porterebbe via


def build_parts(src):
    wipe(src, [(21, 104.5), (32, 104.5), (32, 109), (21, 109)], [(108, 114), (115, 114), (115, 118), (108, 118)], [(139, 173.5), (155, 173.5), (155, 177.8), (139, 177.8)],
         [(162, 158.5), (170, 158.5), (170, 162.5), (162, 162.5)], [(209, 175.5), (214, 175.5), (214, 180), (209, 180)], [(36.5, 176), (41, 178), (41, 183), (36.5, 183)],
         [(161, 178), (164, 178), (164, 180.5), (161, 180.5)], [(121, 100), (124, 100), (124, 103), (121, 103)])
    parts = []
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"], BLOCK, INK)
    tail.reach(curve([(174, 184), (165, 187), (160, 195), (161, 206), (170, 212), (192, 220), (192, 200), (174, 184)]), grow=3.0, like=is_fur, exact=True)
    tail.take(src, TAIL)
    parts.append(tail)

    hf = Part("hind_far", ["hf1", "hf2", "hf3"], BLOCK, INK)
    hf.reach(curve([(139.5, 222), (142, 209), (149, 199), (159, 199), (163, 208), (158, 222), (150, 230), (139.5, 222)]), line=3.4, grow=2.0)
    hf.take_like(src, HIND_FAR, is_leg)
    parts.append(hf)

    ff = Part("front_far", ["ff1", "ff2", "ff3"], BLOCK, INK)
    ff.reach(curve([(54.5, 226), (56, 213), (63, 206), (71, 209), (73, 220), (69, 231), (54.5, 226)]), line=3.4)
    ff.take_like(src, FRONT_FAR, is_leg)
    parts.append(ff)

    body = Part("body", ["hips", "chest", "neck", "head"], BLOCK, INK).reach(grow=5.5, line=3.8)
    # Il collo sotto la testa e la schiena sotto il mantello.
    body.reach([(42, 176), (44, 156), (54, 144), (72, 142), (82, 150), (86, 172), (60, 186)], [(84, 166), (98, 176), (118, 183), (138, 182), (138, 198), (90, 206), (74, 206), (76, 180)],
               [(86, 200), (122, 200), (122, 224), (106, 227), (92, 229)], curve([(148, 188), (164, 185), (172, 191), (175.5, 201), (171, 210), (160, 213), (148, 212), (148, 188)]))
    body.like = lambda c: c.max(-1) - c.min(-1) > 0.14   # non le ombre grigie del collo: specchiate farebbero un disegno
    body.take_rest(src, [(34, 150), (200, 150), (200, 240), (34, 240)], [tail, hf, ff])
    parts.append(body)

    hn = Part("hind_near", ["hn1", "hn2", "hn3"], BLOCK, INK)
    hn.take(src, HAUNCH)
    parts.append(hn)

    fn = Part("front_near", ["fn1", "fn2", "fn3"], BLOCK, INK)
    fn.reach(curve([(88, 200), (91, 191), (99, 187.5), (106, 190), (110, 197), (110, 203), (88, 200)]), outlined=False, grow=1.5).take(src, FRONT_NEAR)
    parts.append(fn)

    mantle = Part("mantle", ["mantle1", "mantle2", "mantle3", "mantle4"], BLOCK, INK)
    mantle.reach(grow=0.0).take(src, MANTLE)
    parts.append(mantle)

    mouth = Part("mouth", ["head", "jaw"], BLOCK, INK).reach(keeps=True, line=1.6)
    mouth.fill([(14, 165), (24, 164), (36, 166), (44, 166), (44, 171), (34, 173), (20, 172), (15, 170)], MOUTH, 2.0)
    mouth.fill([(22, 170), (30, 169), (38, 170), (33, 172.5), (24, 172)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"], BLOCK, INK).reach(keeps=True, line=0.8)
    fangs.fill([(15.5, 164), (20, 164.5), (17.6, 171.5)], TOOTH)
    fangs.fill([(30, 165), (35, 166), (32, 172)], TOOTH)
    parts.append(fangs)

    jaw = Part("jaw", ["jaw", "goatee"], BLOCK, INK).reach(grow=3.0, line=2.4)
    jaw.take(src, UNDER)
    parts.append(jaw)

    head = Part("head", ["head", "ear_near", "flame", "flame2", "flame3"], BLOCK, INK)
    head.take(src, HEAD, [UNDER])
    parts.append(head)

    for name, ring, low in (
            ("lid_near", [(33, 155), (39, 151), (47, 146.5), (50, 147), (49.5, 153), (45, 157.5), (37, 157.5)], [(34.5, 156.5), (42, 155.8), (49, 153)]),
            ("lid_far", [(9, 145), (12, 146), (16, 151), (14.5, 155), (11, 154), (9, 150)], [(10, 152), (12.5, 154.5), (15, 153)])):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(curve(ring + [ring[0]], 5), MASK)
        lid.stroke(low, 2.6, (58, 8, 14))
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(108, 160, x)
        up = step(206, 178, y) * step(96, 80, x)
        nape = step(174, 158, y)
        w.put("neck", up * (1 - nape)).put("head", up * nape)
        w.put("hips", back * (1 - up)).put("chest", (1 - back) * (1 - up))
    elif part.name == "head":
        ear = step(17, 8, np.hypot((x - 74) * 1.5, y - 134)) * 0.6
        # La criniera: sopra la fronte, sempre di piu' verso le punte.
        fire = step(124, 98, y + np.clip(40 - x, 0, 40) * 0.2 - step(80, 100, x) * 22) * 0.85 * (1 - ear)
        far = step(58, 86, x) * fire
        tip = step(90, 118, x) * far
        w.put("flame", fire - far).put("flame2", far - tip).put("flame3", tip).put("ear_near", ear).put("head", 1 - ear - fire)
    elif part.name == "mouth":
        low = step(166, 170, y) * step(44, 36, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "jaw":
        low = step(171, 180, y)
        w.put("goatee", low).put("jaw", 1 - low)
    elif part.name in ("tail", "mantle"):
        w.chain(part.bones, 3.0)
    else:
        w.leg(part.bones, -5.0, 0.0)


STANCE = {}
GAINS = {"neck.giro": 0.75, "body.y": 0.8, "body.giro": 0.8, "piomba:fn.y": 0.6, "piomba:ff.y": 0.6, "piomba:fn.giro": 0.55, "piomba:ff.giro": 0.55}


# Il mantello di fuoco nei movimenti che girano in tondo: quanto sventola in punta, e quanto sta piu' alto o piu' basso del solito.
FLAPS = {"fermo": (9.0, 1.0), "cammina": (9.0, 2.0), "incede": (12.0, 3.0), "corre": (13.0, -3.0), "galoppa": (11.0, -4.0), "stanco": (5.0, -5.0), "teme": (4.0, -4.0), "pronto": (8.0, 5.0)}


def cape(clips):
    """Il mantello segue il corpo in ritardo, un osso dopo l'altro: il corpo sale e lui resta giu', il corpo cade e lui si alza."""
    for title, clip in clips.items():
        s, tracks = clip["seconds"], clip["tracks"]
        if title in FLAPS:
            wide, middle = FLAPS[title]
            for i, share in enumerate((0.25, 0.45, 0.7, 1.0)):
                tracks[f"mantle{i + 1}.giro"] = cycle(s, wave(wide * share, -0.13 * i, 1, middle * 0.4))
            continue
        t = np.linspace(0, s, int(round(s * rig_moves.RATE)) + 1)
        whole = lambda name: np.interp(np.linspace(0, 1, len(t)), np.linspace(0, 1, len(tracks.get(name, (0, 0)))), tracks.get(name, (0, 0)))
        push = -0.075 * np.gradient(whole("body.y"), t) - 0.045 * np.gradient(whole("body.x"), t) + 0.05 * np.gradient(whole("body.giro"), t)
        push = np.convolve(np.pad(push, 6, mode="edge"), np.hanning(15)[1:-1] / np.hanning(15).sum(), "valid")
        ends = np.clip(t / 0.05, 0, 1) * np.clip((s - t) / 0.12, 0, 1)
        for i, share in enumerate((0.4, 0.6, 0.85, 1.1)):
            late = np.interp(t - 0.035 * i, t, push, left=0.0)
            tracks[f"mantle{i + 1}.giro"] = tracks.get(f"mantle{i + 1}.giro", 0.0) + 14.0 * np.tanh(late / 14.0) * share * ends
    return clips


def unfurl(s, *points):
    """Una frustata del mantello: gli stessi momenti per i quattro ossi, ognuno piu' tardi e piu' ampio."""
    return {f"mantle{i + 1}.giro": keys(s, [(0, 0)] + [(at + 0.03 * i, much * share) for at, much in points] + [(s, 0)]) for i, share in enumerate((0.6, 0.7, 0.85, 1.0))}


def cape_snap():
    """Il tiro: si stringe nel mantello col muso basso, poi si apre di colpo e lo fa schioccare. Momenti come nel tiro comune."""
    clip = rig_moves.breathe()
    s = clip["seconds"]
    k = lambda *p: keys(s, p)
    shake = [(0.36 + 0.05 * i, -22.0 + (1.6 if i % 2 else -1.6)) for i in range(6)]
    clip["tracks"].update({
        "body.x": k((0, 0), (0.24, -13), (0.34, 9), (0.62, 6), (0.95, 0), (s, 0)), "body.y": k((0, 0), (0.24, -9), (0.34, 4), (0.45, 1), (0.62, 0), (0.95, 0), (s, 0)),
        "body.giro": k((0, 0), (0.24, 7), (0.34, -9), (0.62, -5), (0.95, 0), (s, 0)), "chest.y": k((0, 0), (0.24, -3), (0.34, 4), (0.62, 2), (s, 0)),
        "neck.giro": k((0, 0), (0.24, 16), (0.35, -6), (0.62, -2), (0.95, 0), (s, 0)), "neck.lungo": k((0, 0), (0.24, -0.14), (0.35, 0.2), (0.62, 0.1), (0.95, 0), (s, 0)),
        "head.giro": k((0, 0), (0.24, 20), (0.34, -20), *shake, (0.95, 2), (s, 0)),
        "jaw.giro": k((0, 0), (0.26, 0), (0.33, 48), (0.56, 44), (0.72, 6), (0.8, 0), (s, 0)),
        **unfurl(s, (0.22, -15), (0.27, -16), (0.38, 26), (0.5, 8), (0.62, 16), (0.76, 4))})
    return clip


def stamp_joy():
    """La gioia di chi e' fiero: alza il mento, batte una zampa e annuisce una volta."""
    s = 0.66
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "tracks": {
        "body.y": k((0, 0), (0.1, -4), (0.22, 6), (0.33, -6), (0.46, 1), (s, 0)), "body.giro": k((0, 0), (0.1, 2), (0.22, -10), (0.34, 5), (0.48, 0), (s, 0)),
        "chest.y": k((0, 0), (0.22, 4), (0.34, -4), (0.5, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.1, 5), (0.22, -14), (0.35, 14), (0.5, 0), (s, 0)), "head.giro": k((0, 0), (0.22, -14), (0.36, 12), (0.5, -2), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.12, 0.6), (0.4, 0.75), (0.56, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.12, 0.6), (0.4, 0.75), (0.56, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.22, 8), (0.36, -10), (s, 0)), "flame.lungo": k((0, 0), (0.2, 0.05), (0.36, 0.3), (s, 0)), "flame.giro": k((0, 0), (0.22, 8), (0.36, -12), (0.5, 4), (s, 0)),
        "tail1.giro": k((0, 0), (0.22, 16), (0.36, 4), (0.5, 10), (s, 0)), "tail2.giro": k((0, 0), (0.25, 12), (0.4, -4), (0.54, 5), (s, 0)),
        "tail3.giro": k((0, 0), (0.28, 10), (0.43, -6), (s, 0)), "tail4.giro": k((0, 0), (0.31, 12), (0.46, -8), (s, 0)),
        "fn.y": k((0, 0), (0.08, 0), (0.22, 26), (0.32, 0), (s, 0)), "fn.x": k((0, 0), (0.08, 0), (0.22, 10), (0.32, 8), (0.46, 8), (0.58, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.08, 0), (0.2, 42), (0.29, -10), (0.33, 0), (s, 0)), **unfurl(s, (0.12, -7), (0.35, 20), (0.46, 5))}}


def stand_tall():
    """Il trionfo: si raccoglie, poi si drizza col petto in fuori e gli occhi chiusi, e il mantello si apre in due ondate."""
    s = 1.12
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "tracks": {
        "body.y": k((0, 0), (0.2, -11), (0.4, 6), (0.84, 5), (s, 0)), "body.giro": k((0, 0), (0.2, 5), (0.4, -13), (0.84, -11), (s, 0)), "body.x": k((0, 0), (0.2, -5), (0.4, -2), (0.84, -2), (s, 0)),
        "chest.y": k((0, 0), (0.2, -4), (0.42, 5), (0.84, 4), (s, 0)), "chest.lungo": k((0, 0), (0.2, -0.02), (0.42, 0.05), (0.84, 0.04), (s, 0)),
        "neck.giro": k((0, 0), (0.2, 16), (0.42, -14), (0.84, -12), (s, 0)), "neck.lungo": k((0, 0), (0.2, -0.1), (0.42, 0.16), (0.84, 0.12), (s, 0)),
        "head.giro": k((0, 0), (0.2, 14), (0.42, -12), (0.62, -18), (0.84, -14), (s, 0)), "jaw.giro": k((0, 0), (0.44, 0), (0.54, 30), (0.68, 24), (0.8, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.18, 0.5), (0.42, 0.95), (0.84, 0.95), (1.02, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.18, 0.5), (0.42, 0.95), (0.84, 0.95), (1.02, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.2, -10), (0.42, 8), (0.84, 5), (s, 0)),
        "flame.lungo": k((0, 0), (0.2, -0.06), (0.44, 0.32), (0.62, 0.18), (0.78, 0.3), (s, 0)), "flame.giro": k((0, 0), (0.2, -8), (0.44, 9), (0.62, 1), (0.8, 7), (s, 0)),
        "tail1.giro": k((0, 0), (0.2, -8), (0.44, 24), (0.84, 20), (s, 0)), "tail2.giro": k((0, 0), (0.23, -6), (0.48, 16), (0.86, 12), (s, 0)),
        "tail3.giro": k((0, 0), (0.26, -6), (0.52, 14), (0.7, 4), (0.88, 8), (s, 0)), "tail4.giro": k((0, 0), (0.29, -8), (0.56, 16), (0.74, 0), (0.9, 8), (s, 0)),
        **unfurl(s, (0.2, -15), (0.42, 27), (0.56, 8), (0.7, 24), (0.84, 10))}}


def veronica():
    """La schivata a effetto: si drizza di lato col mento alto e gli occhi socchiusi, il mantello si spalanca e lascia passare il
    colpo; poi si posa con un mezzo inchino e il mantello gli ricade addosso. Momenti come nella schivata comune."""
    s = 0.55
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.04, -7), (0.13, 9), (0.22, 7), (0.33, -9), (0.4, -7), (0.5, 0), (s, 0)), "body.x": k((0, 0), (0.04, 3), (0.13, -13), (0.22, -14), (0.34, -2), (0.45, 0), (s, 0)),
        "body.giro": k((0, 0), (0.04, 4), (0.13, -23), (0.22, -20), (0.33, 6), (0.41, 5), (0.5, 0), (s, 0)), "chest.lungo": k((0, 0), (0.13, 0.05), (0.22, 0.04), (0.34, 0), (s, 0)),
        "hips.x": k((0, 0), (0.13, 6), (0.22, 5), (0.34, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.04, 8), (0.13, -12), (0.22, -14), (0.34, 18), (0.42, 14), (0.51, 0), (s, 0)), "neck.lungo": k((0, 0), (0.13, 0.12), (0.22, 0.1), (0.34, -0.1), (0.5, 0), (s, 0)),
        "head.giro": k((0, 0), (0.04, 8), (0.13, -8), (0.22, -12), (0.34, 14), (0.42, 12), (0.51, -2), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.08, 0.6), (0.24, 0.6), (0.34, 0.95), (0.42, 0.9), (0.5, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.08, 0.6), (0.24, 0.6), (0.34, 0.95), (0.42, 0.9), (0.5, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.06, -12), (0.15, 8), (0.34, -12), (0.46, 4), (s, 0)),
        "flame.giro": k((0, 0), (0.05, -6), (0.15, 14), (0.24, 6), (0.35, -14), (0.46, 5), (s, 0)), "flame.lungo": k((0, 0), (0.05, -0.08), (0.15, 0.26), (0.34, 0.02), (0.44, 0.12), (s, 0)),
        "tail1.giro": k((0, 0), (0.05, 8), (0.14, -6), (0.24, 4), (0.35, 24), (0.45, 8), (s, 0)), "tail2.giro": k((0, 0), (0.07, 8), (0.16, -8), (0.26, 8), (0.37, 16), (0.47, 2), (s, 0)),
        "tail3.giro": k((0, 0), (0.09, 6), (0.18, -10), (0.28, 12), (0.39, 10), (s, 0)), "tail4.giro": k((0, 0), (0.11, 6), (0.2, -14), (0.3, 16), (0.41, 8), (s, 0)),
        # Le zampe davanti: una raccolta al petto, l'altra appena alzata. Dietro resta piantato.
        "fn.x": k((0, 0), (0.05, 0), (0.13, 20), (0.23, 22), (0.33, 12), (0.42, 12), (0.5, 0), (s, 0)), "fn.y": k((0, 0), (0.05, 0), (0.13, 40), (0.23, 38), (0.32, 0), (0.42, 0), (0.46, 6), (0.5, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.05, 0), (0.12, 38), (0.23, 34), (0.3, -8), (0.33, 0), (s, 0)),
        "ff.x": k((0, 0), (0.06, 0), (0.14, 10), (0.22, 10), (0.31, 2), (0.42, 0), (s, 0)), "ff.y": k((0, 0), (0.06, 0), (0.14, 26), (0.22, 24), (0.3, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.06, 0), (0.13, 26), (0.22, 22), (0.3, 0), (s, 0)),
        **unfurl(s, (0.04, -12), (0.13, 32), (0.22, 24), (0.34, -10), (0.43, 5)),
    }
    return {"seconds": s, "loop": False, "beats": (0.13, 0.36), "tracks": t}


def grand_jump():
    """Il balzo di un cavallo da parata: sale alto e composto, le zampe davanti raccolte al petto e il mantello spalancato come una
    vela; atterra piegandosi, il mantello arriva dopo, e rialza il mento. Momento: tocca terra."""
    s = 0.7
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, -12), (0.04, -13), (0.14, 8), (0.25, 13), (0.34, 7), (0.42, -7), (0.49, -14), (0.6, -2), (s, 0)), "body.x": k((0, -5), (0.14, 4), (0.42, 4), (0.5, 2), (s, 0)),
        "body.giro": k((0, 4), (0.12, -19), (0.24, -7), (0.35, 7), (0.43, 7), (0.52, 2), (0.61, -4), (s, 0)),
        "chest.y": k((0, -3), (0.14, 4), (0.4, 2), (0.49, -4), (0.6, 2), (s, 0)), "hips.giro": k((0, 4), (0.12, -8), (0.28, 6), (0.42, 3), (s, 0)),
        "neck.giro": k((0, 16), (0.13, -6), (0.26, 8), (0.4, -4), (0.49, 18), (0.6, -10), (s, 0)), "neck.lungo": k((0, -0.12), (0.14, 0.12), (0.4, 0.06), (0.49, -0.12), (0.6, 0.1), (s, 0)),
        "head.giro": k((0, 12), (0.13, 0), (0.26, 12), (0.4, 0), (0.49, 14), (0.6, -14), (0.66, -10), (s, 0)),
        "lid_near.lungo": k((0, 0.5), (0.12, 0), (0.42, 0.2), (0.49, 0.9), (0.62, 0.5), (s, 0)), "lid_far.lungo": k((0, 0.5), (0.12, 0), (0.42, 0.2), (0.49, 0.9), (0.62, 0.5), (s, 0)),
        "ear_near.giro": k((0, 0), (0.14, -12), (0.36, 8), (0.5, -8), (0.6, 5), (s, 0)),
        "flame.giro": k((0, 0), (0.13, -12), (0.3, 4), (0.42, 14), (0.52, -6), (0.62, 4), (s, 0)), "flame.lungo": k((0, -0.08), (0.14, 0.02), (0.3, 0.24), (0.44, 0.16), (0.52, -0.04), (s, 0)),
        "tail1.giro": k((0, 10), (0.12, -12), (0.28, 6), (0.42, 26), (0.52, 12), (0.62, 14), (s, 0)), "tail2.giro": k((0, 8), (0.15, -12), (0.31, 6), (0.45, 20), (0.56, 2), (s, 0)),
        "tail3.giro": k((0, 6), (0.17, -12), (0.33, 8), (0.47, 16), (0.59, -6), (s, 0)), "tail4.giro": k((0, 6), (0.19, -14), (0.35, 10), (0.49, 18), (0.61, -8), (s, 0)),
        "fn.x": k((0, 0), (0.04, 0), (0.13, 16), (0.26, 18), (0.38, 18), (0.42, 14), (0.54, 12), (0.65, 0), (s, 0)), "fn.y": k((0, 0), (0.04, 0), (0.13, 36), (0.26, 44), (0.36, 24), (0.42, 0), (s, 0)),
        "fn.giro": k((0, 0), (0.04, 0), (0.13, 44), (0.27, 50), (0.38, -8), (0.42, 0), (s, 0)),
        "ff.x": k((0, 0), (0.06, 0), (0.15, 12), (0.28, 12), (0.4, 14), (0.55, 8), (0.65, 0), (s, 0)), "ff.y": k((0, 0), (0.06, 0), (0.15, 28), (0.28, 36), (0.37, 20), (0.43, 0), (s, 0)),
        "ff.giro": k((0, 0), (0.06, 0), (0.15, 38), (0.28, 42), (0.39, -6), (0.43, 0), (s, 0)),
        "hn.x": k((0, 0), (0.06, 0), (0.15, -16), (0.29, 4), (0.44, 2), (0.56, 0), (s, 0)), "hn.y": k((0, 0), (0.06, 0), (0.15, 6), (0.29, 26), (0.37, 18), (0.44, 0), (s, 0)),
        "hn.giro": k((0, 0), (0.06, 0), (0.14, 42), (0.29, 36), (0.44, 0), (s, 0)),
        "hf.x": k((0, 0), (0.08, 0), (0.17, -16), (0.31, 4), (0.45, 2), (0.56, 0), (s, 0)), "hf.y": k((0, 0), (0.08, 0), (0.17, 6), (0.31, 26), (0.38, 18), (0.45, 0), (s, 0)),
        "hf.giro": k((0, 0), (0.08, 0), (0.16, 42), (0.31, 36), (0.45, 0), (s, 0)),
        **unfurl(s, (0.1, -14), (0.24, 20), (0.36, 26), (0.48, 10), (0.56, -8), (0.63, 4)),
    }
    return {"seconds": s, "loop": False, "beats": (0.42,), "tracks": t}


def last_bow():
    """La caduta a effetto: barcolla indietro col muso al cielo, ondeggia avanti, si piega sulle zampe davanti come in un inchino e si
    accascia. Il mantello gli si posa addosso e le fiamme si abbassano per ultime. Momento come nella caduta comune."""
    s = 1.0
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.09, 7), (0.18, -4), (0.26, -7), (0.35, -9), (0.45, -5), (0.54, -12), (0.6, -9), (0.68, -13), (s, -13)), "body.x": k((0, 0), (0.09, -13), (0.2, 6), (0.35, 4), (s, 2)),
        "body.giro": k((0, 0), (0.09, -20), (0.2, 7), (0.26, 5), (0.35, 21), (0.44, 20), (0.55, 5), (0.68, 6), (s, 6)), "hips.y": k((0, 0), (0.35, 0), (0.55, -11), (s, -11)), "hips.x": k((0, 0), (0.4, 0), (0.56, -5), (s, -5)),
        "chest.giro": k((0, 0), (0.35, 0), (0.56, 15), (s, 15)),
        "neck.giro": k((0, 0), (0.09, -26), (0.2, 14), (0.27, 4), (0.36, 20), (0.45, 22), (0.6, 60), (0.67, 53), (0.75, 57), (s, 57)), "neck.lungo": k((0, 0), (0.09, 0.08), (0.36, -0.05), (0.6, 0.06), (s, 0.06)),
        "head.giro": k((0, 0), (0.09, -22), (0.2, 12), (0.28, -6), (0.37, 12), (0.46, -10), (0.61, -43), (0.68, -36), (0.76, -40), (s, -40)), "head.y": k((0, 0), (0.46, 0), (0.6, -7), (0.67, -4), (0.75, -6), (s, -6)),
        "jaw.giro": k((0, 0), (0.08, 26), (0.24, 10), (0.36, 16), (0.6, 8), (0.72, 0), (s, 0)), "goatee.giro": k((0, 0), (0.1, 16), (0.24, 10), (0.35, 40), (0.45, 46), (0.6, 84), (s, 88)), "goatee.lungo": k((0, 0), (0.5, 0), (0.72, -0.5), (s, -0.5)),
        "lid_near.lungo": k((0, 0), (0.06, 1), (0.16, 0.5), (0.36, 0.65), (0.56, 0.8), (0.66, 1), (s, 1)), "lid_far.lungo": k((0, 0), (0.06, 1), (0.16, 0.5), (0.36, 0.65), (0.56, 0.8), (0.66, 1), (s, 1)),
        "ear_near.giro": k((0, 0), (0.1, -14), (0.3, 8), (0.62, 10), (0.74, -16), (s, -14)),
        "flame.giro": k((0, 0), (0.11, 14), (0.26, -10), (0.42, 12), (0.6, 14), (0.76, -9), (0.84, -3), (0.93, -6), (s, -6)), "flame.lungo": k((0, 0), (0.12, 0.2), (0.4, 0.06), (0.72, -0.18), (0.9, -0.24), (s, -0.24)),
        "flame2.lungo": k((0, 0), (0.45, 0), (0.8, -0.24), (s, -0.26)), "flame3.lungo": k((0, 0), (0.48, 0), (0.86, -0.3), (s, -0.34)), "flame2.giro": k((0, 0), (0.5, 8), (0.64, 12), (0.8, -20), (0.88, -13), (s, -16)),
        "tail1.giro": k((0, 0), (0.11, 14), (0.24, -4), (0.38, 22), (0.5, 24), (0.7, -8), (0.78, -4), (s, -7)), "tail2.giro": k((0, 0), (0.13, 10), (0.27, -6), (0.41, 14), (0.54, 18), (0.73, -5), (s, -2)),
        "tail3.giro": k((0, 0), (0.15, 8), (0.3, -8), (0.44, 12), (0.57, 16), (0.76, -22), (s, -18)), "tail4.giro": k((0, 0), (0.17, 10), (0.33, -10), (0.47, 12), (0.6, 18), (0.79, -26), (0.88, -20), (s, -22)),
        "fn.x": k((0, 0), (0.12, 0), (0.2, 12), (0.3, 14), (0.44, 26), (0.56, 34), (s, 35)), "fn.y": k((0, 0), (0.04, 0), (0.1, 20), (0.18, 0), (s, 0)), "fn.giro": k((0, 0), (0.1, 22), (0.18, 0), (s, 0)),
        "ff.x": k((0, 0), (0.24, 0), (0.32, 12), (0.5, 18), (s, 20)), "ff.y": k((0, 0), (0.06, 0), (0.11, 9), (0.16, 0), (0.24, 0), (0.28, 8), (0.32, 0), (s, 0)),
        "hn.x": k((0, 0), (0.4, 0), (0.56, -14), (s, -15)), "hf.x": k((0, 0), (0.4, 0), (0.56, 12), (s, 13)),
        **{f"mantle{i + 1}.giro": k((0, 0), (0.1 + 0.03 * i, -9 * m), (0.24 + 0.03 * i, 13 * m), (0.38 + 0.03 * i, 26 * m), (0.52 + 0.03 * i, 20 * m), (0.72 + 0.03 * i, rest - 4), (0.81 + 0.03 * i, rest), (s, rest)) for i, (m, rest) in enumerate(((0.6, -15), (0.7, -9), (0.85, -6), (1.0, -3)))},
    }
    return {"seconds": s, "loop": False, "beats": (0.35,), "tracks": t}


def last_word(lying):
    """Si rialza con calma da signore: prima il mento, poi il petto, e quando e' in piedi il mantello si riapre con uno schiocco."""
    s = 1.05
    rise = back_up(lying, {
        "body.y": [(0.5, 0), (0.62, -5), (0.76, 7), (0.92, 1)], "body.giro": [(0.12, 0), (0.3, -8), (0.5, -10), (0.62, 3), (0.76, -8), (0.92, -1)],
        "neck.giro": [(0.1, 0), (0.3, -24), (0.5, -6), (0.62, 8), (0.76, -12), (0.92, -2)], "head.giro": [(0.3, 6), (0.62, 8), (0.76, -12), (0.92, -2)],
        "lid_near.lungo": [(0.6, 0.3), (0.7, 0.7), (0.84, 0.1), (0.94, 0)], "lid_far.lungo": [(0.6, 0.3), (0.7, 0.7), (0.84, 0.1), (0.94, 0)],
        "flame.lungo": [(0.5, -0.04), (0.76, 0.3), (0.94, 0.04)], "flame.giro": [(0.12, 4), (0.3, 14), (0.6, -4), (0.78, 12), (0.94, 2)], "ear_near.giro": [(0.6, -8), (0.76, 8), (0.92, 0)],
        "tail1.giro": [(0.4, 6), (0.62, -6), (0.78, 18), (0.95, 3)], "tail3.giro": [(0.46, 4), (0.68, -8), (0.84, 12), (0.98, 0)],
        "fn.y": [(0.18, 0), (0.29, 9), (0.4, 0)], "ff.y": [(0.3, 0), (0.4, 7), (0.49, 0)], "hn.y": [(0.38, 0), (0.48, 6), (0.57, 0)], "hf.y": [(0.42, 0), (0.52, 6), (0.6, 0)],
    }, 0.12, 0.5)
    for name, values in unfurl(s, (0.62, -10), (0.76, 28), (0.88, 6)).items():
        rise["tracks"][name] = rise["tracks"].get(name, 0.0) + values
    return rise


def stalk():
    """Il passo da elite, lento e pesante: basso sulle zampe, le spalle che salgono una alla volta, il muso fermo sulla preda. Copre
    1,6 unita' al secondo quando e' grande 2,8 (la velocita' degli elite)."""
    s = 0.56
    c = lambda f: cycle(s, f)
    tracks = {
        # Si abbassa a ogni zampa davanti che si posa, e ci resta un attimo.
        "body.y": c(lambda p: -5.0 - 3.2 * np.exp(-((p * 2 - 0.62) % 1.0) * 3.0)), "body.giro": c(wave(1.6, 0.1, 2, 1.5)), "body.x": c(wave(1.6, 0.3, 2)),
        "chest.y": c(wave(3.4, 0.05, 2, -2.0)), "chest.giro": c(wave(2.6, 0.15)), "hips.y": c(wave(3.0, 0.3, 2, 1.0)), "hips.giro": c(wave(4.0, 0.1)),
        "neck.giro": c(wave(2.6, 0.2, 2, 15.0)), "neck.lungo": c(wave(0.03, 0.3, 2, 0.08)),
        "head.giro": c(wave(2.4, 0.7, 2, -11.0)), "head.y": c(wave(0.8, 0.35, 2)), "jaw.giro": c(wave(3.0, 0.2, 1, 7.0)),
        "lid_near.lungo": c(lambda p: 0.28), "lid_far.lungo": c(lambda p: 0.24),
        "flame.giro": c(wave(8, 0.3, 2, -6.0)), "flame.lungo": c(wave(0.08, 0.1, 2, 0.12)), "ear_near.giro": c(wave(4, 0.4, 2, -16.0)),
        "tail1.giro": c(wave(7, 0.0, 1, 10)), "tail2.giro": c(wave(9, 0.15, 1, 5)), "tail3.giro": c(wave(12, 0.3)), "tail4.giro": c(wave(15, 0.45)),
    }
    for name, start in (("hn", 0.0), ("fn", 0.25), ("hf", 0.5), ("ff", 0.75)):
        for what, values in paw(s, start, 0.5, 62.0, 15.0, 44.0, 0.75).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 62.0 / 0.5, "tracks": tracks}


def tail_whip():
    """La spazzata di coda: si abbassa davanti e si torce alzando la coda di fuoco sopra la schiena, poi i fianchi scattano di lato e la
    coda frusta giu' fino a terra e torna, lunga il doppio. Momenti come nel morso: carico, colpisce, finisce, e' tornato."""
    s = 1.1
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.28, -11), (0.34, -12), (0.44, 6), (0.56, 0), (0.72, -3), (0.96, 0), (s, 0)), "body.x": k((0, 0), (0.3, 12), (0.44, -16), (0.6, -13), (0.96, 0), (s, 0)),
        "body.giro": k((0, 0), (0.3, 13), (0.35, 14), (0.44, 9), (0.6, 7), (0.78, -3), (0.96, 0), (s, 0)),
        "hips.y": k((0, 0), (0.3, 6), (0.44, 9), (0.56, 5), (0.76, -3), (0.95, 0), (s, 0)), "hips.x": k((0, 0), (0.3, 13), (0.44, -16), (0.62, -11), (0.92, 0), (s, 0)), "hips.giro": k((0, 0), (0.3, 14), (0.44, -6), (0.62, -3), (0.9, 0), (s, 0)),
        "chest.x": k((0, 0), (0.3, -6), (0.44, 9), (0.7, 6), (0.95, 0), (s, 0)), "chest.y": k((0, 0), (0.3, -6), (0.44, -5), (0.7, -3), (0.95, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.3, 18), (0.44, -4), (0.6, -4), (0.9, 0), (s, 0)), "neck.lungo": k((0, 0), (0.3, -0.12), (0.45, 0.14), (0.7, 0.06), (0.95, 0), (s, 0)),
        "head.giro": k((0, 0), (0.3, 6), (0.44, -14), (0.62, -8), (0.92, 2), (s, 0)), "jaw.giro": k((0, 0), (0.34, 6), (0.42, 40), (0.6, 34), (0.76, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.2, 0.4), (0.4, 0.3), (0.7, 0.3), (0.95, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.2, 0.36), (0.4, 0.25), (0.7, 0.25), (0.95, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.28, -18), (0.46, 10), (0.7, -12), (s, 0)),
        "flame.giro": k((0, 0), (0.3, -10), (0.46, 20), (0.64, -6), (0.84, 4), (s, 0)), "flame.lungo": k((0, 0), (0.3, 0.05), (0.46, 0.36), (0.8, 0.06), (s, 0)),
        # La coda: su, arrotolata sulla schiena; poi si srotola di frusta e passa rasoterra, dritta e lunga, una vertebra dopo l'altra.
        "tail1.giro": k((0, 0), (0.28, 52), (0.35, 56), (0.43, -8), (0.54, -4), (0.7, 22), (0.88, -4), (s, 0)), "tail2.giro": k((0, 0), (0.28, 40), (0.36, 46), (0.45, 2), (0.56, 4), (0.73, 22), (0.91, -5), (s, 0)),
        "tail3.giro": k((0, 0), (0.29, 34), (0.38, 48), (0.46, -74), (0.59, -52), (0.76, 16), (0.94, -6), (s, 0)), "tail4.giro": k((0, 0), (0.3, 30), (0.4, 54), (0.48, -64), (0.61, -36), (0.79, 22), (0.96, -6), (s, 0)),
        # (I primi ossi della coda sono disegnati stesi: per allungarli si allargano.)
        "tail1.largo": k((0, 0), (0.35, 0), (0.45, 0.35), (0.6, 0.25), (0.8, 0), (s, 0)), "tail2.largo": k((0, 0), (0.35, 0), (0.46, 0.6), (0.6, 0.4), (0.82, 0), (s, 0)),
        "tail3.largo": k((0, 0), (0.35, 0), (0.47, 0.5), (0.6, 0.35), (0.84, 0), (s, 0)), "tail3.lungo": k((0, 0), (0.35, 0), (0.47, 0.4), (0.6, 0.3), (0.84, 0), (s, 0)), "tail4.lungo": k((0, 0), (0.35, 0), (0.48, 0.9), (0.62, 0.6), (0.86, 0), (s, 0)),
        # Le zampe davanti fanno da perno; quelle dietro si staccano e atterrano di traverso.
        "fn.x": k((0, 0), (0.06, 0), (0.2, 12), (0.8, 12), (0.96, 0), (s, 0)), "fn.y": k((0, 0), (0.06, 0), (0.13, 8), (0.2, 0), (0.8, 0), (0.88, 7), (0.96, 0), (s, 0)),
        "hn.x": k((0, 0), (0.34, 0), (0.46, -14), (0.8, -14), (0.95, 0), (s, 0)), "hn.y": k((0, 0), (0.34, 0), (0.41, 20), (0.48, 0), (0.8, 0), (0.88, 8), (0.95, 0), (s, 0)), "hn.giro": k((0, 0), (0.34, 0), (0.4, 34), (0.48, 0), (s, 0)),
        "hf.x": k((0, 0), (0.36, 0), (0.48, 12), (0.84, 12), (0.99, 0), (s, 0)), "hf.y": k((0, 0), (0.36, 0), (0.43, 16), (0.5, 0), (0.84, 0), (0.92, 8), (0.99, 0), (s, 0)), "hf.giro": k((0, 0), (0.36, 0), (0.42, 30), (0.5, 0), (s, 0)),
        **unfurl(s, (0.28, -14), (0.45, 30), (0.6, 14), (0.76, 4)),
    }
    return {"seconds": s, "loop": False, "beats": (0.35, 0.46, 0.62, 0.96), "tracks": t}


def clips():
    out = rig_moves.clips(down=22.0, nod=40.0, chin=12.0, rump=2.0)
    down = last_bow()
    out.update({"cade": down, "si_rialza": last_word(down), "soffia": cape_snap(), "esulta": stamp_joy(), "trionfa": stand_tall(), "schiva": veronica(), "balza": grand_jump(),
                "incede": stalk(), "spazza": tail_whip()})
    return cape(rig_moves.tuned(out, GAINS, STANCE, 0.8))
