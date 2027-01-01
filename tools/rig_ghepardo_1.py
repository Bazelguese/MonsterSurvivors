"""Ricetta del ghepardo, stadio 1: il cucciolo imbronciato con la testa enorme e una criniera di fuoco dalla fronte alla coda.
Il fuoco della fronte sta davanti alla testa (ci si nasconde dentro), quello della schiena e della coda e' un pezzo solo dietro
al corpo. Si sforna con python3 tools/rig_bake.py ghepardo_1."""

import numpy as np

import rig_cheetah
import rig_cheetah_cub
import rig_cut
import rig_dots
import rig_moves
from rig_core import Part, smooth_shape, step, wipe
from rig_four import Four

NAME = "ghepardo_1"
PICTURE = "ghepardo_1"
BLOCK = 3.25
INK = (14, 6, 6)
INK_MAX = 0.2
INK_REACH = 5.5
SPUR = 8.0
TIDY = True
CRUMBS = 6
ROLES = rig_moves.ROLES

FUR, FUR_DARK, NECK_DARK = (232, 70, 58), (136, 36, 34), (142, 36, 34)
FIRE, FIRE_LIGHT, MAUVE, CREAM = (228, 56, 38), (255, 146, 62), (124, 98, 104), (208, 188, 178)

BONES = [
    ("body", None, (134, 204), (128, 170)),
    ("hips", "body", (150, 200), (174, 188)),
    ("chest", "body", (118, 196), (96, 176)),
    ("head", "chest", (98, 152), (58, 112)),
    ("crest", "head", (76, 86), (78, 66)),
    ("f0", "crest", (50, 74), (47, 44)),
    ("f1", "crest", (76, 68), (80, 38)), ("f2", "f1", (80, 38), (102, 5)),
    ("f3", "crest", (104, 66), (126, 31)), ("f4", "crest", (112, 70), (138, 63)),
    ("ear_near", "head", (112, 100), (130, 80)), ("ear_far", "head", (42, 80), (32, 68)),
    ("lid_far", "head", (25, 106), (25, 140)), ("lid_near", "head", (72, 104), (72, 144)),
    ("show_hood", "head", (76, 90), (76, 130)),
    ("b1", "chest", (130, 146), (144, 98)), ("b2", "body", (146, 148), (166, 113)), ("b3", "hips", (164, 154), (190, 129)),
    ("tail1", "hips", (178, 180), (204, 186)), ("tail2", "tail1", (204, 186), (227, 176)), ("tail3", "tail2", (227, 176), (234, 152)), ("tail4", "tail3", (234, 152), (213, 131)),
    ("b4", "tail1", (194, 170), (204, 151)),
    ("fn1", "chest", (112, 192), (110, 216)), ("fn2", "fn1", (110, 216), (102, 236)), ("fn3", "fn2", (102, 236), (86, 248)),
    ("ff1", "chest", (84, 192), (82, 214)), ("ff2", "ff1", (82, 214), (77, 230)), ("ff3", "ff2", (77, 230), (64, 240)),
    ("hn1", "hips", (166, 192), (178, 214)), ("hn2", "hn1", (178, 214), (184, 230)), ("hn3", "hn2", (184, 230), (170, 246)),
    ("hf1", "body", (142, 194), (146, 212)), ("hf2", "hf1", (146, 212), (142, 225)), ("hf3", "hf2", (142, 225), (126, 235)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("f0", 0.4, 150.0, 9.0), ("f1", 0.22, 120.0, 9.0), ("f2", 0.4, 90.0, 8.0), ("f3", 0.4, 120.0, 9.0), ("f4", 0.4, 130.0, 9.0),
         ("b1", 0.35, 130.0, 9.0), ("b2", 0.35, 130.0, 9.0), ("b3", 0.35, 130.0, 9.0), ("b4", 0.35, 130.0, 9.0),
         ("ear_near", 0.2, 200.0, 12.0), ("tail3", 0.2, 120.0, 9.0), ("tail4", 0.35, 100.0, 8.0)]

CREST = [(43, 98), (47, 97), (50, 93), (54, 90), (57, 85), (62, 80), (67, 76.5), (73, 74), (86, 74), (86, 71), (96, 71), (96, 74.5), (102, 74.5), (102, 77.6), (108, 77.6), (108, 75), (127, 75), (127, 77.6), (132, 77.6), (134.5, 72), (145, 62), (134, 24), (112, 0), (60, 0), (36, 40), (36, 62), (43, 62), (43, 78)]
EAR = [(98, 77.7), (108.2, 77.7), (108.2, 74), (131.5, 74), (138.5, 79), (138.5, 94), (134.6, 97), (134.6, 101), (131, 106), (124, 113), (114, 112), (111, 100), (108, 92), (103, 88)]
HEAD = [(10, 66), (42, 60), (60, 66), (112, 70), (124, 80), (124, 112), (124.4, 136), (121, 136), (121, 142.4), (117.6, 142.4), (117.6, 146), (114.4, 146), (114.4, 152), (117.6, 152), (117.6, 156), (99, 159.5), (97, 156), (90, 152), (86, 150.5), (77, 151), (70, 156), (66, 160), (66, 166), (30, 166), (10, 150)]
TAIL = [(124, 114), (131, 107), (134.5, 97), (150, 90), (200, 100), (256, 110), (256, 206), (187, 206), (187, 184), (182, 178), (176, 170), (168, 162), (160, 157), (116, 156), (120, 142), (125, 132)]
FRONT = [(94, 195), (99, 193), (104, 188), (114, 184), (124, 190), (128, 198), (127.5, 207), (124.5, 216), (121, 222), (121, 236), (119, 250), (112, 256), (78, 256), (78, 240), (88, 236), (93, 222), (95, 214)]
HIND = [(152.5, 208), (152, 198), (158, 188), (170, 183), (180, 186), (190, 196), (190, 215), (201, 220), (201, 246), (195, 252), (162, 252), (162, 232), (168, 226), (160, 219), (156, 214)]
FRONT_FAR = [(58, 228), (68, 222), (71, 206), (71, 199), (76, 197), (82, 199), (90, 206), (94, 210), (94, 220), (90, 234), (84, 246), (58, 246)]
HIND_FAR = [(126, 212), (142, 211.5), (150, 208), (157, 216), (158, 228), (150, 240), (118, 240), (121, 222)]


CELLS = rig_cheetah.Cells(9.8, (2.1, 7.1))
# Le palpebre, a quadretti: r = pelo, d = ombra, s = macchia, t = riga delle lacrime, k = ciglia, c = muso.
LID_TONES = {"r": FUR, "d": (156, 42, 40), "s": (44, 26, 28), "t": (92, 28, 28), "k": INK, "c": CREAM}
LID_NEAR = ["............r.",
            "...........rr.",
            ".........rddrr",
            ".......dddrrrr",
            ".....ddrrrrrss",
            "...ddrrrrrrrsr",
            "t.rrrrrrrrrrrr",
            "ttrrrrrrrrrrrr",
            "ttrrrrrrrrrrrr",
            "dtrrrrrrrrrrr.",
            "..rrrrrdddkr..",
            "....ddddkkr...",
            "....kkkkr....."]
LID_FAR = ["rr....",
           "rdd...",
           "rrrd..",
           "rrrrt.",
           "rrrrtt",
           "rrrrtt",
           "rrrrt.",
           "dddr..",
           "kkkr..",
           ".cc..."]


def build_parts(src):
    wipe(src, [(165, 224), (172, 224), (172, 233), (165, 233)])
    rig_cut.erase(src, [(177, 149), (183, 149), (183, 152.6), (180.3, 152.6)])
    drawing = src.copy()
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.6)
    # Il fuoco di schiena e coda continua sotto la testa e sotto il dorso.
    tail = new("tail", ["b1", "b2", "b3", "b4", "tail1", "tail2", "tail3", "tail4"])
    tail.fill(smooth_shape([(98, 164), (98, 142), (108, 124), (124, 112), (132, 130), (150, 146), (166, 152), (182, 172), (190, 182), (186, 204), (166, 200), (160, 180), (140, 176), (114, 176)]), FIRE)
    tail.fill(smooth_shape([(104, 166), (106, 146), (118, 142), (128, 150), (162, 156), (178, 170), (178, 180), (160, 172), (124, 170)]), FIRE_LIGHT)
    tail.fill(smooth_shape([(158, 178), (174, 176), (188, 182), (189, 201), (172, 203), (160, 196)]), FUR_DARK)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(126, 214), (128, 198), (138, 186), (152, 188), (160, 202), (158, 220), (148, 230), (130, 228)]), FUR_DARK)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(72, 208), (71, 192), (78, 182), (92, 182), (97, 196), (94, 216), (84, 222)]), FUR_DARK)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    fn = Part("front_near", ["chest", "fn1", "fn2", "fn3"], BLOCK, INK).reach(outlined=True, line=3.6)
    body = new("body", ["chest", "body", "hips"]).fill(smooth_shape([(72, 170), (70, 140), (84, 124), (108, 126), (124, 146), (120, 160), (100, 168)]), NECK_DARK)
    body.fill(smooth_shape([(70, 170), (68, 142), (76, 130), (86, 132), (88, 150), (86, 166)]), MAUVE)
    body.fill(smooth_shape([(98, 186), (120, 186), (128, 188), (146, 196), (156, 178), (168, 170), (183, 182), (184, 206), (158, 212), (124, 211), (102, 208)]), FUR)
    head = new("head", ["head", "ear_far", "ear_near"]).fill(smooth_shape([(40, 92), (46, 76), (60, 64), (84, 59), (108, 66), (124, 82), (126, 106), (112, 116), (90, 96), (60, 98)]), FUR)
    crest = Part("crest", ["head", "crest", "f0", "f1", "f2", "f3", "f4"], BLOCK, INK).reach(outlined=False)
    ear = Part("ear", ["head", "ear_near"], BLOCK, INK).reach(outlined=False)
    rig_cut.share(src, [(ear, EAR), (crest, CREST), (head, HEAD), (fn, FRONT), (hn, HIND), (body, None), (tail, TAIL), (ff, FRONT_FAR), (hf, HIND_FAR)], 0.2, 5.2, lines={"crest": 5.2})
    whole = [ear, crest, head, fn, hn, body, tail, ff, hf]
    # La riga della schiena e quella del groppone sono del corpo, macchie comprese; quella dietro la testa e' della testa.
    gifts = [(body, [(98, 152), (116, 152), (118, 155.8), (160, 155.8), (168, 160), (176, 166), (181, 172), (187, 178), (187, 186), (180, 186), (170, 172), (158, 163), (98, 163)], rig_cheetah.dark),
             (tail, [(114, 132), (130, 132), (130, 155.8), (114, 155.8)], lambda c: c[..., 0] > 0.7), (tail, [(181, 172), (196, 172), (196, 204), (181, 204)], lambda c: c.max(-1) > 0.26)]
    rig_cheetah.finish(src, drawing, whole, CELLS, gifts, plain=(ear, crest))
    # A occhi chiusi resta un muso: la piega della palpebra, le macchie, la riga nera delle lacrime, e le ciglia corte in basso, in salita verso fuori.
    lids = [rig_cheetah.patch("lid_far", CELLS, (5, 33), LID_FAR, LID_TONES, INK), rig_cheetah.patch("lid_near", CELLS, (15, 31), LID_NEAR, LID_TONES, INK)]
    # Il cappuccio: il fuoco che si tira sugli occhi quando ha paura. In alto entra sotto la criniera.
    hood = Part("show_hood", ["show_hood"], BLOCK, INK)
    brim = [(28, 92), (22, 104), (17, 116), (22, 117), (27, 127), (33, 116), (40, 115), (46, 131), (54, 119), (63, 116), (73, 128), (80, 114), (90, 110), (101, 124), (106, 108), (117, 112), (113, 98), (116, 84)]
    crown = [(104, 72), (84, 66), (64, 68), (46, 78)]
    hood.fill(brim + crown, FIRE)
    hood.fill([(40, 90), (38, 104), (47, 116), (54, 107), (64, 104), (73, 115), (80, 102), (92, 97), (101, 108), (106, 92), (104, 74), (84, 68), (64, 70), (48, 80)], FIRE_LIGHT)
    hood.fill([(52, 88), (52, 98), (64, 92), (74, 101), (84, 90), (98, 88), (100, 76), (84, 70), (66, 72)], FUR)
    hood.stroke(brim, 3.4)
    parts = [hf, ff, tail, body, hn, fn, head] + lids + [hood, crest, ear]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back, front = step(136, 162, x), step(128, 104, x)
        w.put("hips", back).put("chest", front).put("body", np.maximum(1 - back - front, 0.0))
    elif part.name == "head":
        far = step(44, 34, x) * step(84, 74, y)
        w.put("ear_far", far).put("head", 1 - far)
    elif part.name == "ear":
        free = step(-4, 14, (x - 112) * 0.6 + (100 - y) * 0.8)
        w.put("ear_near", free).put("head", 1 - free)
    elif part.name == "crest":
        # In basso il fuoco e' attaccato alla fronte; piu' su ogni lingua va per conto suo.
        rim = np.interp(x, [30, 43, 50, 60, 72, 100, 112, 140], [100, 96, 90, 80, 75, 76, 74, 74])
        up = rim - y
        root = step(16, 3, up)
        free = step(8, 30, up)
        w.chain(["f0", "f1", "f2", "f3", "f4"], 4.0)
        w.w *= (free * (1 - root))[:, None]
        w.add("crest", (1 - free) * (1 - root)).add("head", root)
    elif part.name == "tail":
        rim = np.interp(x, [100, 116, 160, 168, 180, 190, 210], [158, 157, 157, 162, 172, 174, 176])
        flame = step(4, 26, rim - y) * step(219, 210, x) * np.where(x > 196, step(143, 149, y), 1.0)
        w.chain(["tail1", "tail2", "tail3", "tail4"], 5.0)
        tailed = step(176, 194, x + 0.3 * (y - 176))
        w.w *= tailed[:, None]
        base = np.zeros((len(x), 3))
        base[:, 0], base[:, 2] = step(142, 122, x), step(150, 170, x)
        base[:, 1] = 1 - base[:, 0] - base[:, 2]
        for k, bone in enumerate(("chest", "body", "hips")):
            w.add(bone, (1 - tailed) * base[:, k])
        # Le lingue: ognuna segue la sua, tanto piu' quanto e' in alto.
        names = ["b1", "b2", "b3", "b4"]
        near = rig_cheetah.closest(x, y, [b for b in BONES if b[0] in names])
        w.w *= (1 - flame)[:, None]
        for k, bone in enumerate(names):
            w.add(bone, flame * near[:, k])
    elif part.name in ("hind_near", "front_near"):
        root, up, low, foot = part.bones
        top, knee, heel = ((206, 186), (208, 220), (226, 236)) if part.name == "hind_near" else ((208, 188), (208, 222), (232, 242))
        top, knee, heel = step(*top, y), step(*knee, y), step(*heel, y)
        w.put(root, top).put(up, (1 - top) * (1 - knee)).put(low, (1 - top) * knee * (1 - heel)).put(foot, (1 - top) * knee * heel)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    return rig_moves.softly(rig_cheetah_cub.clips(Four(BONES, middle=(112, 176), whip=[0.35, 0.3, 0.2, 0.15]), BONES, PICTURE), BONES, teme=0.55)
