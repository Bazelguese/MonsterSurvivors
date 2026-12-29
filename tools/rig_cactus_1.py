"""Ricetta del cactus, stadio 1: il germoglio. Una palla a coste coi piedini di radice, il bocciolo in testa e, dietro, un cactussino
attaccato che lo imita. Ogni spina e ogni petalo gira per conto suo.
Si sforna con python3 tools/rig_bake.py cactus_1."""

import numpy as np

import rig_cactus
import rig_cactus_ball
import rig_core
import rig_cut
import rig_devil
import rig_dots
import rig_moves
import rig_quills
from rig_core import Part, smooth_shape, step
from rig_four import Four

NAME = "cactus_1"
PICTURE = "cactus_1"
BLOCK = 2.0
INK = (66, 20, 0)
INK_MAX = 0.3
INK_REACH = 3.0
ROLES = rig_moves.ROLES
GREEN, SHADE, DEEP, MAW = (52, 164, 70), (44, 120, 46), (40, 104, 40), (92, 26, 14)

# Le spine: l'osso che le porta, dove stanno, dove puntano (niente = si vede da se').
SPIKES = {
    "rim1": ("ball", (23, 145), (4, 141)), "rim2": ("ball", (25, 114), (9, 107)), "rim3": ("ball", (31.6, 81.7), (29, 79)), "chin": ("ball", (34, 189), (24, 195)),
    "top1": ("crown", (129, 56), (130, 41)), "top2": ("crown", (170, 73), (175, 58)), "top3": ("crown", (189.7, 91), (193, 88)), "back1": ("hips", (201, 116), (210, 110)),
    "face1": ("ball", (53, 133), (41, 130)), "face2": ("ball", (57, 96), (43, 91)), "face3": ("ball", (62, 206), (56, 210)), "face4": ("ball", (87, 111), (87, 102)), "face5": ("ball", (97, 144), (97, 136)),
    "mid1": ("ball", (126, 126), (131, 116)), "mid2": ("ball", (131, 85), (135, 76)), "mid3": ("ball", (142, 203), (142, 196)), "mid4": ("ball", (142, 171), (151, 164)),
    "side1": ("ball", (170, 105), (175, 96)), "side2": ("ball", (180, 141), (187, 135)), "side3": ("ball", (191, 206), (190, 199)), "side4": ("ball", (192, 168), (184, 163)),
    "pup1": ("pup", (226, 139), (226, 132)), "pup2": ("pup", (244, 152), (252, 148)), "pup3": ("pup", (227, 161), (222, 159)), "pup4": ("pup", (237, 178), (243, 183)),
}
THORNS = rig_cactus.spikes(rig_core.load_source(PICTURE), SPIKES)
FLOWER = (72, 76)
PETALS = {
    "petal_m": ((63, 27), [(53, 24), (68, 22), (80, 32), (88, 40), (93, 54), (92, 68), (88, 76), (72, 79), (63, 76), (57, 68), (53, 56), (54, 40)]),
    "petal_l": ((40, 40), [(32, 36), (44, 36), (50, 48), (55, 58), (60, 68), (67, 76), (66, 80), (50, 78), (40, 68), (34, 54)]),
    "petal_r": ((86, 22), [(80, 18), (92, 18), (104, 34), (104, 56), (98, 66), (92, 70), (93, 54), (88, 40), (81, 32)]),
}
CENTER = (118, 140)      # il mezzo della palla: ci rotola attorno
BONES = [
    ("body", None, (118, 240), (118, 180)), ("ball", "body", (118, 150), (118, 90)), ("chest", "body", (70, 205), (50, 170)), ("hips", "body", (170, 205), (200, 160)),
    ("crown", "ball", (118, 110), (124, 60)),
    ("eye_near", "ball", (88.5, 171), (88.5, 162)), ("eye_far", "ball", (42, 173), (42, 166)), ("mouth", "ball", (71, 190), (90, 190)), ("show_dart", "body", (60, 140), (20, 140)), ("show_mouth", "mouth", (71, 184), (71, 200)),
    ("lid_near", "eye_near", (88.5, 159), (88.5, 183)), ("lid_far", "eye_far", (41.5, 164), (41.5, 181)),
    ("flower", "crown", FLOWER, (68, 40)),
    ("tail1", "hips", (196, 168), (212, 168)), ("tail2", "tail1", (210, 168), (228, 167)), ("pup", "tail2", (230, 166), (248, 160)),
    ("fn3", None, (124, 236), (106, 242)), ("ff3", None, (66, 228), (46, 233)), ("hn3", None, (196, 230), (178, 238)),
] + [(n, "flower", FLOWER, tip) for n, (tip, _) in PETALS.items()] + [t.bone() for t in THORNS]
LEGS = []
LOOSE = [("tail1", 0.1, 150.0, 8.0), ("tail2", 0.2, 120.0, 7.0), ("pup", 0.12, 160.0, 8.0), ("flower", 0.16, 150.0, 8.0)] + [(t.name, 0.1, 260.0, 10.0) for t in THORNS if t.name.startswith(("top", "back", "rim", "pup"))]

NEAR = [(109, 206), (120, 208), (135, 209), (148, 210), (158, 213), (163, 216), (163, 224), (152, 240), (146, 250), (120, 256), (98, 252), (98, 231), (109, 229)]
FAR = [(53, 211), (62, 214), (72, 210), (80, 211), (89, 216), (93, 222), (91, 232), (84, 240), (60, 244), (40, 238), (40, 227), (53, 222)]
HIND = [(171, 228), (175, 221), (182, 212), (189, 199), (199, 187), (208, 180), (213.6, 178), (213.6, 192), (217, 194), (217, 248), (168, 248), (168, 230)]
PUP = [(216, 120), (256, 120), (256, 198), (213.6, 198), (213.6, 188), (215.4, 180), (215.4, 146), (213.6, 140)]
EYE_NEAR, EYE_FAR = rig_core.ellipse(88.5, 171, 11.4, 10.6), rig_core.ellipse(42.4, 173, 5.6, 7.4)
SMILE = [(49, 183), (92, 181), (93, 194), (78, 199), (50, 198)]
FORMS = {
    "near": (smooth_shape([(112, 214), (120, 208), (138, 207), (152, 210), (158, 218), (148, 234), (120, 238)]), 1.2, "skin", NEAR, 0),
    "far": (smooth_shape([(54, 214), (62, 212), (76, 210), (88, 215), (88, 226), (70, 232)]), 1.2, "skin", FAR, 0),
    "hind": (smooth_shape([(172, 226), (172, 206), (182, 194), (200, 194), (211, 204), (211, 228), (190, 236)]), 1.2, "skin", HIND, 9.0),
    "skin": [[(27, 150), (25, 132), (27, 112), (32, 95), (40, 82), (52, 73), (68, 66), (84, 60), (102, 56), (124, 54), (146, 60), (166, 72), (184, 90), (198, 112), (208, 138), (213, 160), (212, 184), (207, 202), (196, 216), (180, 225), (162, 229), (144, 228), (118, 225), (98, 224), (78, 221), (58, 211), (44, 195), (36, 180), (29, 166)]],
    "pup": [rig_core.ellipse(229, 166, 21.5, 20.5), rig_core.ellipse(216, 176, 8, 13)],
}
SHAPES = {
    "eye_near": [], "eye_far": [], "smile": [], "stem": [],
    "petal_l": [smooth_shape([(41, 38), (52, 44), (64, 56), (74, 72), (68, 80), (56, 79), (44, 68), (37, 52)])], "petal_m": [], "petal_r": [smooth_shape([(84, 28), (98, 40), (97, 58), (86, 72), (74, 78), (72, 60), (80, 44)])],
}
EYES = [rig_core.ellipse(88.5, 171, 14, 13), rig_core.ellipse(42, 173, 9, 10), SMILE]
EDGES = {}
WHITE = [[(48, 45), (52, 45), (52, 50), (48, 50)], [(77, 31), (81, 31), (81, 35.4), (77, 35.4)], [(29, 179), (32, 179), (32, 183), (29, 183)]]


def build_parts(src):
    # Lo sfondo rimasto fra i petali e sotto l'occhio lontano.
    rig_cut.erase(src, *WHITE)
    masks, taken = rig_cactus.taken(src, THORNS, INK_MAX, 5.4, shadow=0.0)
    thorns = rig_devil.pieces(src, THORNS, masks, BLOCK, INK)
    new = lambda name, *bones: Part(name, bones, BLOCK, INK)
    smile = new("smile", "mouth")
    zigzag = rig_core.spread(rig_cactus.ink_in(src, SMILE, INK_MAX), 1.6) & ~taken
    smile.take_mask(src, zigzag)
    eyes = {n: new(n, n) for n in ("eye_near", "eye_far")}
    for n, area in (("eye_near", EYE_NEAR), ("eye_far", EYE_FAR)):
        eyes[n].take(src, area)
    own = zigzag | rig_cut.area_of(EYE_NEAR) | rig_cut.area_of(EYE_FAR)
    skin, near, far, hind, pup = new("skin", "body", "ball", "chest", "hips", "crown"), new("near", "ball", "fn3"), new("far", "chest", "ff3"), new("hind", "hips", "hn3"), new("pup", "pup")
    petals = {n: new(n, n) for n in PETALS}
    cuts = [(petals["petal_m"], PETALS["petal_m"][1]), (petals["petal_l"], PETALS["petal_l"][1]), (petals["petal_r"], PETALS["petal_r"][1]), (near, NEAR), (far, FAR), (hind, HIND), (skin, None), (pup, PUP)]
    rig_cut.share(src, cuts, INK_MAX, 4.6, without=taken | own)
    rig_devil.hand_over(src, skin, [near, far, hind], INK_MAX, 4.0, 5.4)
    # Il gambo che lo lega al figlio: da fermo e' tutto nascosto, si vede quando il figlio si allunga.
    stem = new("stem", "tail1", "tail2").fill([(184, 158), (222, 158), (222, 178), (184, 178)], DEEP, 0.0).stroke([(184, 157), (222, 157)], 4.0).stroke([(184, 179), (222, 179)], 4.0)
    # Il calice sotto i petali, e la bocca aperta: due file di denti a zigzag, come la sua riga.
    cup = new("cup", "flower").fill(smooth_shape([(50, 78), (56, 68), (72, 64), (88, 66), (94, 74), (84, 82), (62, 84)]), SHADE, 3.0)
    top = [(49, 186), (55, 186), (61, 192), (67, 187), (73, 193), (79, 187), (85, 190), (92, 184)]
    low = [(90, 197), (84, 205), (79, 200), (73, 207), (67, 201), (61, 206), (56, 200)]
    maw = new("show_mouth", "show_mouth").fill(top + low, MAW, 3.0)
    lids = [new("lid_near", "lid_near").fill(rig_core.ellipse(88.5, 171, 11.6, 11.2), GREEN, 0.0).stroke([(79, 173), (98, 173)], 3.0),
            new("lid_far", "lid_far").fill([(37, 165), (47, 165), (49, 170), (49, 178), (46, 181), (40, 181), (36, 175)], GREEN, 0.0).stroke([(38, 174), (48, 174)], 3.0)]
    # Le spine sparate: tre dardi vicini, a punta di freccia.
    dart = new("show_dart", "show_dart")
    for x, y, long, wide in ((26, 116, 44, 7.0), (24, 166, 44, 7.0), (2, 141, 78, 12.5)):
        dart.fill([(x, y), (x + long * 0.55, y - wide * 0.8), (x + long, y - wide), (x + long + 5, y), (x + long, y + wide), (x + long * 0.55, y + wide * 0.8)], (250, 236, 208), 4.0)
        dart.fill([(x + 9, y + 1), (x + long * 0.6, y + 2), (x + long, y + 2), (x + long - 1, y + wide - 2.5), (x + long * 0.55, y + wide * 0.8 - 2.4)], (222, 170, 138), 0.0)
    named = lambda *starts: [thorns[t.name] for t in THORNS if t.name.startswith(starts)]
    for foot in (near, far, hind):
        foot.line = 0
    parts = [stem, pup] + named("pup") + [skin, far, hind, near] + named("rim", "chin", "top", "back", "face", "mid", "side") + [eyes["eye_far"], eyes["eye_near"], smile, maw] + lids + [dart] + [cup, petals["petal_r"], petals["petal_l"], petals["petal_m"]]
    rig_dots.sweep(src, parts)
    rig_cactus.balls(src, parts, SHAPES, FORMS, INK_MAX)
    rig_dots.sweep(src, parts)
    parts = rig_devil.finish(src, parts, SHAPES, BLOCK, INK, INK_MAX, line=4.2, avoid=EYES, clean=3.0, limit=70)
    EDGES.update(rig_quills.rim(parts, skip=("cup", "stem", "show_dart")))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "skin":
        low = step(196, 222, y)
        up = step(118, 66, y)
        fore, back = step(92, 40, x) * 0.6 * low, step(150, 205, x) * np.maximum(low * 0.6, 0.75 * step(120, 150, y) * step(176, 210, x))
        w.put("crown", up).put("chest", fore).put("hips", back).put("body", low * 0.4)
        w.put("ball", np.maximum(1 - up - fore - back - low * 0.4, 0.0))
    elif part.name == "stem":
        w.put("tail2", step(200, 220, x)).put("tail1", 1 - step(200, 220, x))
    else:
        foot = {"near": step(214, 232, y), "far": step(210, 226, y), "hind": step(214, 230, y)}[part.name]
        w.put(part.bones[1], foot).put(part.bones[0], 1 - foot)


def clips():
    import sys
    return rig_cactus_ball.clips(Four(BONES, middle=CENTER, shoulder=(80, 222), hip=(178, 222), whip=[0.35, 0.65]), sys.modules[__name__])
