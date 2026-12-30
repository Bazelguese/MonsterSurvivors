"""Ricetta del cactus, stadio 2: il genitore. Quattro zampe di radice, il corpo lungo e basso, tre segmenti di coda che si arcuano sopra la
schiena e in punta il figlio, con la sua faccia. Ogni segmento e' una palla intera sotto a quella dopo.
Si sforna con python3 tools/rig_bake.py cactus_2."""

import numpy as np

import rig_cactus
import rig_cactus_parent
import rig_core
import rig_cut
import rig_devil
import rig_dots
import rig_moves
import rig_quills
from rig_core import Part, ellipse, smooth_shape, step
from rig_four import Four

NAME = "cactus_2"
PICTURE = "cactus_2"
BLOCK = 2.0
INK = (40, 14, 0)
INK_MAX = 0.26
INK_REACH = 3.0
ROLES = rig_moves.ROLES
GREEN, SHADE, DEEP, MAW, FAR_LIGHT = (106, 152, 74), (62, 94, 58), (36, 84, 36), (84, 22, 16), (82, 122, 62)

SPIKES = {
    "nose1": ("head", (13, 186), (6, 186)), "nose2": ("head", (16, 201), (10, 204)), "chin1": ("head", (32, 220), (29, 224)), "chin2": ("head", (49, 226), (48, 231)),
    "crest1": ("chest", (60, 138), (58, 131)), "crest2": ("chest", (84, 137), (84, 129)), "crest3": ("body", (106, 136), (107, 132)), "crest4": ("body", (128, 148), (133, 140)), "crest5": ("hips", (154, 155), (157, 149)),
    "tail_a": ("tail1", (191, 144), (189, 140)), "tail_b": ("tail1", (224, 170), (228, 170)), "tail_c": ("tail2", (207, 113.5), (202, 114)), "tail_d": ("tail2", (243, 101), (247, 98.6)),
    "tail_e": ("tail2", (248, 120), (251, 118.6)), "tail_f": ("tail3", (191, 52), (193, 49)), "tail_g": ("tail3", (189, 91), (190, 93.5)),
}
THORNS = rig_cactus.spikes(rig_core.load_source(PICTURE), SPIKES)
FLOWER = (28, 163)
PETALS = {
    "petal_m": ((19, 133), [(12, 130), (22, 131), (32, 138), (40, 140), (45, 148), (46, 156), (40, 162), (32, 165), (24, 158), (18, 150)]),
    "petal_l": ((8, 146), [(2, 142), (12, 142), (18, 150), (24, 158), (32, 164), (32, 168), (18, 170), (2, 160)]),
    "petal_r": ((33, 126), [(28, 122), (42, 122), (52, 136), (51, 150), (46, 156), (45, 148), (40, 140), (32, 136)]),
}
KID = (138, 93)          # il mezzo del figlio: ci gira attorno
KID_PROFILE = [(107, 58), (150, 54), (161, 60), (161, 70), (167, 76), (168.5, 88), (173, 90), (175, 102), (171, 116), (158, 130), (104, 132), (102, 70)]
BONES = [
    ("body", None, (118, 232), (118, 170)), ("chest", "body", (96, 200), (60, 185)), ("hips", "body", (158, 198), (186, 180)), ("head", "chest", (66, 196), (20, 196)),
    ("show_mouth", "head", (50, 214), (50, 224)), ("lid_near", "head", (56, 192), (56, 216)), ("lid_far", "head", (31, 203), (31, 219)), ("flower", "head", FLOWER, (22, 130)),
    ("tail1", "hips", (184, 174), (214, 144)), ("tail2", "tail1", (217, 142), (214, 92)), ("tail3", "tail2", (214, 86), (168, 82)),
    ("kid", "tail3", KID, (138, 66)), ("show_shout", "kid", (135, 107), (135, 120)), ("lid_kid_near", "kid", (140, 87), (140, 111)), ("lid_kid_far", "kid", (121, 97), (121, 115)),
    ("show_dart", "body", (60, 140), (20, 140)),
    ("fn3", None, (86, 238), (66, 246)), ("ff3", None, (28, 230), (8, 236)), ("hn3", None, (208, 222), (190, 230)), ("hf3", None, (144, 218), (124, 226)),
] + [(n, "flower", FLOWER, tip) for n, (tip, _) in PETALS.items()] + [t.bone() for t in THORNS]
LEGS = []
LOOSE = [("flower", 0.14, 150.0, 8.0)] + [(t.name, 0.1, 260.0, 10.0) for t in THORNS if t.name.startswith(("crest", "tail_"))]

FN = [(78, 208), (84, 201), (96, 198.5), (101, 193), (112, 200), (119, 208), (119, 222), (110, 236), (108, 254), (58, 252), (58, 234), (76, 226), (87, 221), (88, 218)]
FF = [(0, 226), (14, 222), (24, 219), (30, 224.5), (36, 224), (43, 223), (46.5, 227), (46.5, 246), (0, 246)]
HN = [(150, 193), (158, 184), (172, 176), (184, 178), (192, 190), (206, 190), (236, 204), (236, 238), (184, 238), (184, 219), (170, 215), (160, 206)]
HF = [(119.5, 208), (123, 204.4), (134, 203), (148, 202.4), (156, 205), (164, 210), (167, 234), (119.5, 234)]
TAIL1 = [(176, 160), (182, 146), (188, 134), (200, 138.5), (210, 137.5), (219, 141), (226, 148), (234, 150), (236, 190), (180, 194)]
TAIL2 = [(196, 90), (206, 91), (214, 89), (221.5, 84), (256, 84), (256, 150), (226, 150), (200, 142)]
TAIL3 = [(160, 40), (226, 40), (224, 80), (221.5, 86), (214, 91), (200, 99), (164, 99)]
ALL = [(0, 0), (256, 0), (256, 256), (0, 256)]
FORMS = {
    "fn": (smooth_shape([(80, 212), (94, 194), (104, 194), (117, 210), (114, 228), (90, 236)]), 1.0, "skin", FN, 0),
    "hn": (smooth_shape([(152, 200), (164, 184), (186, 182), (196, 196), (200, 214), (176, 216)]), 1.0, "skin", HN, 0),
    "ff": (smooth_shape([(18, 226), (22, 208), (34, 204), (42, 212), (42, 230)]), 1.0, "skin", FF, 0),
    "hf": (smooth_shape([(120, 212), (126, 190), (148, 186), (160, 200), (160, 216), (140, 222)]), 1.0, "skin", HF, 0),
    "petal_l": (ALL, 1.0, "skin", ALL, 0), "petal_m": (ALL, 1.0, "skin", ALL, 0), "petal_r": (ALL, 1.0, "skin", ALL, 0), "kid": (ALL, 0.8, "skin", ALL, 0),
    "skin": [smooth_shape([(17, 170), (16, 186), (20, 202), (27, 214), (40, 224), (62, 226), (92, 222), (118, 212), (140, 206), (160, 208), (178, 211), (188, 200), (190, 188), (188, 174), (180, 161), (164, 157), (142, 150), (122, 143), (100, 137), (72, 137), (50, 141), (36, 152), (24, 162)])],
    "tail1": [smooth_shape([(180, 160), (184, 148), (196, 139), (210, 137), (222, 143), (229, 156), (228, 170), (220, 182), (208, 189), (192, 189), (178, 182), (174, 170)])],
    "tail2": [smooth_shape([(207, 92), (216, 84), (232, 85), (244, 96), (249, 114), (246, 132), (238, 144), (226, 151), (212, 148), (208, 130), (206, 110)])],
    "tail3": [smooth_shape([(160, 76), (164, 62), (176, 52), (192, 50), (208, 56), (219, 68), (222, 80), (214, 89), (200, 92), (180, 94), (166, 92)])],
}
SHAPES = {n: [] for n in ("petal_l", "petal_m", "petal_r", "kid")}
EYES = [ellipse(56, 205, 9, 9), ellipse(31, 211, 7, 8), [(38, 208), (60, 208), (60, 224), (38, 224)], ellipse(140, 99, 8, 8), ellipse(121, 106, 7, 8), [(126, 104), (143, 104), (143, 116), (126, 116)]]
EDGES = {}


def build_parts(src):
    # Lo sfondo rimasto negli angoli chiusi: fra i petali, sotto il mento, fra le zampe e i segmenti.
    pale = (src[..., 3] > 0.5) & (src[..., :3].min(-1) > 0.6) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.08)
    src[rig_core.spread(pale, 1.0) & rig_core.spread(src[..., 3] <= 0.5, 12.0), 3] = 0.0
    masks, taken = rig_cactus.taken(src, THORNS, INK_MAX, 5.4, shadow=0.0)
    thorns = rig_devil.pieces(src, THORNS, masks, BLOCK, INK)
    new = lambda name, *bones: Part(name, bones, BLOCK, INK)
    skin = new("skin", "body", "chest", "hips", "head")
    fn, ff, hn, hf = new("fn", "chest", "fn3"), new("ff", "chest", "ff3"), new("hn", "hips", "hn3"), new("hf", "body", "hf3")
    tails = {n: new(n, n) for n in ("tail1", "tail2", "tail3")}
    kid = new("kid", "kid")
    petals = {n: new(n, n) for n in PETALS}
    cuts = [(petals[n], PETALS[n][1]) for n in ("petal_m", "petal_l", "petal_r")] + [(kid, KID_PROFILE), (tails["tail3"], TAIL3), (tails["tail1"], TAIL1), (tails["tail2"], TAIL2), (fn, FN), (hn, HN), (ff, FF), (hf, HF), (skin, None)]
    rig_cut.share(src, cuts, INK_MAX, 5.0, without=taken)
    rig_devil.hand_over(src, skin, [fn, hn], INK_MAX, 4.0, 5.4)
    cup = new("cup", "flower").fill(smooth_shape([(12, 158), (20, 152), (34, 152), (46, 152), (46, 160), (36, 167), (20, 168)]), SHADE, 3.0)
    maw = new("show_mouth", "show_mouth").fill([(38, 212), (44, 211), (49, 215), (54, 210), (61, 208), (62, 217), (56, 222), (51, 219), (46, 224), (41, 220)], MAW, 3.0)
    shout = new("show_shout", "show_shout").fill([(127, 107), (132, 109), (136, 106), (143, 103), (144, 111), (139, 116), (135, 114), (130, 118)], MAW, 2.6)
    lids = [new("lid_near", "lid_near").fill(ellipse(57.3, 204, 8, 7.8), GREEN, 0.0).stroke([(51, 205), (64, 205)], 3.2), new("lid_far", "lid_far").fill(ellipse(31.5, 211, 5.4, 7), GREEN, 0.0).stroke([(27, 212), (37, 212)], 3.2)]
    kids = [new("lid_kid_near", "lid_kid_near").fill(ellipse(140, 99, 9.4, 9.4), GREEN, 0.0).stroke([(132, 101), (148, 101)], 3.0), new("lid_kid_far", "lid_kid_far").fill(ellipse(121.5, 106, 6, 8), GREEN, 0.0).stroke([(116.5, 107), (127, 107)], 2.8)]
    # La spina che il figlio spara.
    dart = new("show_dart", "show_dart")
    dart.fill([(2, 141), (45, 130), (84, 126), (92, 141), (84, 156), (45, 152)], (250, 236, 208), 4.4)
    dart.fill([(12, 143), (48, 143), (86, 143), (82, 152.6), (46, 149)], (222, 170, 138), 0.0)
    named = lambda *starts: [thorns[t.name] for t in THORNS if t.name.startswith(starts)]
    for foot in (fn, ff, hn, hf):
        foot.line = 0
    parts = [hf, ff, tails["tail2"]] + named("tail_c", "tail_d", "tail_e") + [tails["tail1"]] + named("tail_a", "tail_b") + [skin, hn, fn] + named("nose", "chin", "crest") + [maw] + lids + [cup, petals["petal_r"], petals["petal_l"], petals["petal_m"]]
    parts += [tails["tail3"]] + named("tail_f", "tail_g") + [dart, kid, shout] + kids
    rig_dots.sweep(src, parts)
    rig_cactus.balls(src, parts, SHAPES, FORMS, INK_MAX, line=5.0, pure=9.0, ink=INK, ring_size=4.4, keep=EYES[:3])
    rig_dots.sweep(src, parts)
    # Le due zampe lontane, dove spariscono sotto al corpo: la coscia larga che si stringe alla caviglia, contorno solo ai lati, due costole. Quella di
    # dietro ha il ginocchio in avanti, come si intravede nel disegno.
    SHAPES.update({n: [] for n in ("ff", "hf", "kid", "petal_l", "petal_m", "petal_r")})
    far_leg(ff, [(23, 178), (24, 192), (28, 206), (28, 216), (23, 230)], [(58, 178), (56, 194), (49, 208), (42, 219), (42, 231)])
    far_leg(hf, [(130, 160), (124, 176), (120, 192), (119.6, 204), (124, 211), (134, 214)], [(168, 160), (169, 174), (164, 188), (157, 198), (155, 206), (158, 216)])
    parts = rig_devil.finish(src, parts, SHAPES, BLOCK, INK, INK_MAX, line=4.4, avoid=EYES + [ellipse(99, 209, 9, 8), ellipse(96, 191, 9, 7), ellipse(167, 187, 9, 7), ellipse(184, 202, 9, 7)], clean=3.0, limit=70)
    EDGES.update(rig_quills.rim(parts, skip=("cup", "show_dart")))
    return parts


def far_leg(part, front, back):
    """Una zampa in ombra: dal davanti al dietro, dall'alto in basso."""
    front, back = rig_core.curve(front), rig_core.curve(back)
    part.fill(front + back[::-1], SHADE, 0.0)
    at = lambda share: [tuple(np.array(a) * (1 - share) + np.array(b) * share) for a, b in zip(front, back)]
    part.fill(at(0.68) + back[::-1], DEEP, 0.0)
    part.stroke(at(0.36), 2.4, DEEP)
    part.stroke(at(0.18), 2.0, FAR_LIGHT)
    part.stroke(front, 4.4).stroke(back, 4.4)


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "skin":
        head, back = step(84, 44, x), step(138, 176, x)
        fore = step(122, 84, x) - head
        w.put("head", head).put("chest", fore).put("hips", back).put("body", 1 - head - fore - back)
    else:
        foot = {"fn": step(198, 220, y), "ff": step(182, 220, y), "hn": step(168, 196, x + 0.4 * (y - 200)), "hf": step(166, 212, y) * (0.42 + 0.58 * step(122, 143, x + 1.2 * np.maximum(y - 214, 0.0)))}[part.name]
        w.put(part.bones[1], foot).put(part.bones[0], 1 - foot)


def clips():
    import sys
    return rig_cactus_parent.clips(Four(BONES, middle=(108, 190), shoulder=(90, 214), hip=(172, 210), whip=[0.0, 0.0, 0.0] + [0.0] * 7), sys.modules[__name__])
