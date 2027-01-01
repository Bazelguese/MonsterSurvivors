"""Ricetta del ghepardo, stadio 3: l'adulto, calmo e fiero. La criniera di fuoco gli scende sul collo e sulla schiena; le zanne e la
punta della coda sono fulmini. Zanne e punta sono pezzi a parte: crescono, si accorciano, si spengono quando sviene.
Si sforna con python3 tools/rig_bake.py ghepardo_3."""

import numpy as np

import rig_cheetah
import rig_cheetah_calm
import rig_cut
import rig_dots
import rig_moves
from rig_core import Part, curve, smooth_shape, step
from rig_four import Four

NAME = "ghepardo_3"
PICTURE = "ghepardo_3"
BLOCK = 1.33
INK = (0, 0, 0)
INK_MAX = 0.2
INK_REACH = 6.0
SPUR = 8.0
TIDY = True
CRUMBS = 5
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

FUR, FUR_DARK, SPOT = (188, 54, 32), (90, 25, 24), (12, 20, 24)
FIRE, FIRE_LIGHT, FIRE_DARK = (200, 62, 18), (230, 130, 22), (114, 40, 18)
CREAM, SHADE = (226, 218, 208), (110, 74, 66)

TONGUES = ["f1", "f2", "f3", "f4", "f5", "f6", "f7"]
BONES = [
    ("body", None, (130, 165), (130, 135)),
    ("hips", "body", (150, 150), (182, 145)),
    ("chest", "body", (114, 152), (84, 145)),
    ("neck", "chest", (88, 140), (68, 116)),
    ("head", "neck", (66, 116), (24, 112)),
    ("crest", "head", (44, 82), (50, 66)), ("f1", "crest", (38, 74), (49, 55)),
    ("mane", "neck", (82, 96), (92, 70)), ("f2", "mane", (64, 74), (88, 48)), ("f3", "mane", (92, 86), (117, 67)), ("f4", "mane", (100, 94), (125, 82)),
    ("ruff", "chest", (122, 120), (132, 100)), ("f5", "ruff", (118, 108), (145, 85)), ("f6", "ruff", (138, 114), (164, 96)), ("f7", "ruff", (150, 119), (177, 109)),
    ("ear_near", "head", (68, 98), (68, 82)), ("ear_far", "head", (18, 88), (17, 78)),
    ("lid_far", "head", (9, 104), (9, 118)), ("lid_near", "head", (39, 100), (39, 122)),
    ("fang_near", "head", (32, 134), (38, 176)), ("fang_far", "head", (15, 133), (22, 176)),
    ("tail1", "hips", (188, 133), (210, 124)), ("tail2", "tail1", (210, 124), (232, 107)), ("tail3", "tail2", (232, 107), (245, 84)), ("tail4", "tail3", (245, 84), (245, 62)), ("tail5", "tail4", (245, 62), (232, 43)), ("tail6", "tail5", (232, 43), (208, 35)),
    ("bolt", "tail6", (209, 33), (168, 47)),
    ("fn1", "chest", (98, 160), (103, 197)), ("fn2", "fn1", (103, 197), (100, 236)), ("fn3", "fn2", (100, 236), (84, 247)),
    ("ff1", "chest", (64, 174), (71, 202)), ("ff2", "ff1", (71, 202), (69, 233)), ("ff3", "ff2", (69, 233), (53, 243)),
    ("hn1", "hips", (182, 164), (204, 196)), ("hn2", "hn1", (204, 196), (206, 227)), ("hn3", "hn2", (206, 227), (191, 237)),
    ("hf1", "hips", (154, 170), (170, 196)), ("hf2", "hf1", (170, 196), (166, 222)), ("hf3", "hf2", (166, 222), (149, 232)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(f, 0.35, 110.0, 9.0) for f in TONGUES] + [("ear_near", 0.2, 200.0, 12.0), ("tail4", 0.12, 130.0, 10.0), ("tail5", 0.18, 120.0, 9.0), ("tail6", 0.22, 110.0, 9.0)]

HEAD = [(0, 77.4), (23.6, 77.4), (23.6, 88), (30, 82.2), (38, 80.4), (54, 80.4), (57, 83), (61, 80.6), (73, 80.6), (78, 85), (78, 97.6), (73, 100.4), (69.5, 106), (67.5, 110), (71, 113), (67, 118), (62, 124.5), (58.6, 128), (55, 132), (52, 136.7), (36.5, 136.7), (36, 133.2), (27, 133.2), (26, 137.6), (18, 137.6), (17, 132.6), (12, 132.6), (8, 130), (0, 130)]
FANG_NEAR = [(24, 132), (38, 132), (38, 137), (42, 145), (42, 180), (34, 176), (24, 160)]
FANG_FAR = [(7, 130), (17, 132), (20.5, 137), (23.8, 145), (23.8, 180), (7, 165)]
MANE = [(24.4, 94), (20, 80), (24, 60), (60, 44), (100, 40), (182, 70), (182, 121), (176, 125.4), (137, 125.4), (131, 129), (116, 129), (108, 125), (101, 120), (94, 114), (86, 108), (79, 103), (74, 100), (60, 90), (40, 90), (30, 90)]
TAIL = [(194, 121), (206, 119), (225, 100), (238, 80), (238, 70), (228, 52), (218, 47), (204, 44), (200, 36), (208, 26), (256, 24), (256, 142), (196, 141.5), (193, 136), (190, 131), (190, 125)]
BOLT = [(158, 10), (210, 10), (215, 14), (214.6, 26.6), (210, 30), (206.6, 35), (204, 39), (200, 50), (158, 54)]
FRONT = [(82, 140), (86, 134), (92, 130.6), (104, 133), (112, 140), (117, 148), (116, 158), (113, 165), (112.6, 184), (112, 206), (110.6, 222), (109, 246), (106, 256), (76, 256), (76, 237), (91, 237), (91, 200), (89, 188), (84, 182), (79, 172), (78, 150)]
HIND = [(168, 170), (172, 160), (182, 153), (194, 152), (201, 158), (201, 180), (215, 190), (216, 242), (184, 246), (184, 228), (197, 226), (197, 203), (190, 199), (178, 189), (170, 177)]
FRONT_FAR = [(48, 157), (54, 162), (59, 170), (66, 178), (73, 184.8), (82, 184.8), (81, 200), (78, 240), (74, 253), (42, 253), (42, 233), (60, 233), (60, 196), (56, 182), (50, 172)]
HIND_FAR = [(140, 175), (146, 168), (160, 166), (166, 172), (170, 183), (181, 194), (181, 205), (175, 222), (172, 240), (141, 240), (141, 226), (150, 222), (159, 222), (162, 202), (150, 193), (142, 183)]

CELLS = rig_cheetah.Cells(3.989, (2.98, 3.9))


def build_parts(src):
    box = lambda a, b, c, d: [(a, b), (c, b), (c, d), (a, d)]
    rig_cut.erase(src, box(138.6, 173.6, 141, 176.6), box(164.4, 111.6, 166.6, 115), box(121.4, 92.6, 123.6, 96), box(173, 118.6, 175.4, 121.6), box(201.2, 38, 203.6, 40.8), box(86.6, 64.4, 88.4, 66.8))
    gold = rig_cut.area_of(box(209, 39.6, 217, 45.6)) & (src[..., 0] > 0.45) & (src[..., 2] < 0.45)
    src[gold, :3] = 0.0
    drawing = src.copy()
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.6)
    dots = lambda part, *spots: [part.fill([(x - 4, y - 1), (x - 1, y - 4), (x + 2, y - 2), (x + 5, y - 1), (x + 3, y + 3), (x - 2, y + 4)], SPOT) for x, y in spots]
    hf = new("hind_far", ["hips", "hf1", "hf2", "hf3"]).fill(smooth_shape([(138, 178), (138, 162), (150, 152), (166, 154), (172, 170), (174, 188), (164, 194), (150, 190)]), FUR_DARK)
    ff = new("front_far", ["chest", "ff1", "ff2", "ff3"]).fill(smooth_shape([(52, 168), (56, 158), (68, 157), (79, 163), (82, 176), (80, 190), (70, 192), (60, 182)]), FUR_DARK)
    tail = new("tail", ["hips", "tail1", "tail2", "tail3", "tail4", "tail5", "tail6"]).fill(smooth_shape([(176, 128), (184, 124), (196, 122), (198, 138), (186, 142), (177, 138)]), FUR_DARK)
    tail.fill(smooth_shape([(214, 27.5), (204, 28.5), (199, 34), (202, 40.5), (212, 43)]), CREAM)
    bolt = Part("bolt", ["bolt"], BLOCK, INK).reach(outlined=False)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    fn = new("front_near", ["chest", "fn1", "fn2", "fn3"])
    body = new("body", ["hips", "body", "chest", "neck"])
    # Il dorso e il collo sotto la criniera e la testa, il fianco sotto spalla e coscia.
    body.fill(smooth_shape([(52, 122), (54, 106), (68, 98), (86, 100), (104, 108), (122, 116), (150, 119), (182, 120), (182, 134), (130, 140), (80, 138), (62, 134)]), FUR)
    body.fill(smooth_shape([(48, 126), (52, 112), (62, 110), (70, 122), (64, 134), (54, 138)]), CREAM)
    body.fill(smooth_shape([(74, 136), (92, 126), (112, 134), (120, 150), (120, 168), (112, 184), (92, 186), (78, 182)]), FUR)
    body.fill(smooth_shape([(74, 158), (90, 164), (106, 165), (120, 160), (120, 174), (100, 177), (78, 174)]), CREAM)
    body.fill(smooth_shape([(74, 171), (90, 174), (106, 174), (120, 171), (120, 184), (100, 186), (78, 184)]), SHADE)
    body.fill(smooth_shape([(160, 154), (176, 146), (196, 146), (199, 160), (196, 171), (184, 175), (172, 172), (164, 164)]), FUR)
    dots(body, (92, 142), (106, 150), (178, 162), (190, 166), (120, 126), (146, 127), (98, 118), (166, 128))
    mane = Part("mane", ["head", "crest", "neck", "mane", "chest", "ruff"] + TONGUES, BLOCK, INK).reach(outlined=True, line=3.6)
    mane.fill(smooth_shape([(26, 98), (28, 84), (44, 78), (66, 78), (82, 84), (84, 104), (70, 110), (50, 108), (34, 106)]), FIRE)
    mane.fill(smooth_shape([(34, 96), (40, 82), (60, 80), (76, 86), (78, 98), (60, 100)]), FIRE_LIGHT)
    fangs = [Part(name, [name], BLOCK, INK).reach(outlined=True, line=3.0) for name in ("fang_far", "fang_near")]
    fangs[0].fill([(12, 124), (17, 124), (18, 134), (12, 134)], (255, 214, 10)).fill([(13.6, 124), (15.6, 124), (16, 134), (14, 134)], (255, 255, 255))
    fangs[1].fill([(27, 124), (35.4, 124), (35.4, 135), (27, 135)], (255, 214, 10)).fill([(28.6, 124), (33.6, 124), (33.6, 135), (28.6, 135)], (255, 255, 255))
    head = new("head", ["head", "ear_far", "ear_near"])
    rig_cut.share(src, [(head, HEAD), (fangs[1], FANG_NEAR), (fangs[0], FANG_FAR), (mane, MANE), (fn, FRONT), (hn, HIND), (body, None), (bolt, BOLT), (tail, TAIL), (ff, FRONT_FAR), (hf, HIND_FAR)], 0.2, 4.2)
    whole = [head, fangs[1], fangs[0], mane, fn, hn, body, bolt, tail, ff, hf]
    yellow = lambda c: (c[..., 0] > 0.7) & (c[..., 1] > 0.6)
    gifts = [(head, box(51, 108, 69.6, 126), yellow), (body, box(69.6, 103, 110, 135), yellow)]
    rig_cheetah.finish(src, drawing, whole, CELLS, gifts, plain=(fn, hn, head, fangs[0]), line=2.6)
    lids = [rig_cheetah.lid("lid_far", [(4.4, 106), (8, 103.6), (13, 106), (17, 109), (17.6, 115), (12, 116.4), (9, 115), (5, 117)], curve([(5, 113), (10, 113.6), (16.4, 113)]), FUR, INK, 3.0),
            rig_cheetah.lid("lid_near", [(23.6, 110), (29, 107.4), (38, 101), (45, 98), (54, 98), (54, 110), (51, 118), (45, 122.6), (41, 118.4), (33.4, 118.6), (34, 124.6), (28, 121), (24, 116)], curve([(26, 117.4), (38, 116.6), (52, 114.6)]), FUR, INK, 3.2)]
    hf.ink_reach = 0.0     # il contorno della pancia non e' suo: niente rametto sulla coscia
    hf.under[rig_cut.area_of(box(134, 172, 141.4, 184)), 3] = 0.0
    parts = [hf, ff, tail, bolt, body, hn, fn, mane] + fangs + [head] + lids
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rear, front = step(134, 166, x), step(128, 98, x)
        high = step(92, 66, x) * step(160, 134, y)
        w.put("hips", rear).put("neck", high).put("chest", np.maximum(front - high, 0.0)).put("body", np.maximum(1 - rear - front, 0.0))
    elif part.name == "head":
        far, near = step(25, 20, x) * step(90, 83, y), step(55, 61, x) * step(101, 92, y)
        w.put("ear_far", far).put("ear_near", near).put("head", 1 - far - near)
    elif part.name == "mane":
        # Davanti cresce dalla fronte, in mezzo dal collo, dietro dalla schiena; ogni lingua va per conto suo.
        ahead, behind = step(72, 48, x), step(98, 130, x)
        middle = np.maximum(1 - ahead - behind, 0.0)
        up = np.interp(x, [24, 40, 60, 80, 100, 120, 178], [92, 80, 79, 92, 114, 126, 125]) - y
        root, free = step(8, -2, up), step(8, 24, up)
        w.w[:, [w.index[b] for b in TONGUES]] = rig_cheetah.closest(x, y, [b for b in BONES if b[0] in TONGUES], 11.0) * free[:, None]
        # Il ricciolo piu' lungo e' tutto della sua lingua: la punta sta vicino a quella davanti, e abbassandosi si stirerebbe in un filo.
        curl = step(130, 134, x) * step(153, 150, x) * step(99, 94, y)
        w.w *= (1 - curl)[:, None]
        w.add("f5", curl)
        for bones, share in ((("head", "crest"), ahead), (("neck", "mane"), middle), (("chest", "ruff"), behind)):
            w.add(bones[0], root * share * (1 - free)).add(bones[1], (1 - root) * share * (1 - free))
    elif part.name == "tail":
        w.chain(part.bones[1:], 5.0)
        root = step(202, 188, x) * step(116, 124, y)
        w.w *= (1 - root)[:, None]
        w.add("hips", root)
    elif part.name == "front_near":
        top, knee, heel = step(176, 146, y), step(188, 206, y), step(228, 240, y + 0.3 * (100 - x))
        w.put("chest", top).put("fn1", (1 - top) * (1 - knee)).put("fn2", (1 - top) * knee * (1 - heel)).put("fn3", (1 - top) * knee * heel)
    elif part.name == "hind_near":
        top, knee, heel = step(174, 154, y), step(186, 206, y), step(219, 231, y + 0.3 * (206 - x))
        w.put("hips", top).put("hn1", (1 - top) * (1 - knee)).put("hn2", (1 - top) * knee * (1 - heel)).put("hn3", (1 - top) * knee * heel)
    elif part.name == "front_far":
        # La spalla resta attaccata al petto: gira solo dal gomito in giu', e un poco sopra.
        top, knee, heel = step(190, 172, y), step(195, 210, y), step(226, 238, y + 0.3 * (69 - x))
        w.put("chest", top).put("ff1", (1 - top) * (1 - knee)).put("ff2", (1 - top) * knee * (1 - heel)).put("ff3", (1 - top) * knee * heel)
    elif part.name == "hind_far":
        w.leg(part.bones[1:], -6.0, 4.0)


def clips():
    return rig_moves.softly(rig_cheetah_calm.clips(Four(BONES, middle=(128, 160), whip=[0.2, 0.15, 0.14, 0.15, 0.18, 0.2], late=0.04), BONES, PICTURE), BONES, pronto=0.45)
