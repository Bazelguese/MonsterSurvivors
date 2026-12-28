"""Ricetta di Fioretto (furetto, stadio 3): criniera, pizzetto e mantello sono fiamme, e
seguono il corpo in ritardo. Si sforna con python3 tools/rig_bake.py fioretto."""

import numpy as np

import rig_moves
from rig_moves import cycle, keys, wave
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
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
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
            ("lid_near", [(33, 155), (39, 151), (47, 146.5), (50, 147), (49.5, 153), (45, 157.5), (37, 157.5)], [(34, 156), (42, 157), (49, 152)]),
            ("lid_far", [(9, 145), (12, 146), (16, 151), (14.5, 155), (11, 154), (9, 150)], [(10, 152), (12.5, 154.5), (15, 153)])):
        lid = Part(name, [name], BLOCK, INK)
        lid.fill(curve(ring + [ring[0]], 5), MASK)
        lid.stroke(low, 2.2, MASK_DARK)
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
FLAPS = {"fermo": (9.0, 1.0), "cammina": (9.0, 2.0), "corre": (13.0, -3.0), "galoppa": (11.0, -4.0), "stanco": (5.0, -5.0), "teme": (4.0, -4.0), "pronto": (8.0, 5.0)}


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


def clips():
    out = rig_moves.clips(down=22.0, nod=40.0, chin=12.0, rump=2.0)
    out.update({"soffia": cape_snap(), "esulta": stamp_joy(), "trionfa": stand_tall()})
    return cape(rig_moves.tuned(out, GAINS, STANCE, 0.8))
