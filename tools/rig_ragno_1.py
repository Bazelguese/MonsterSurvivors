"""Ricetta del ragno palombaro, stadio 1: un ragnetto con una bolla d'acqua enorme per addome. La bolla e' a strati (vetro dietro, acqua che
resta in piano, bollicine, riflessi e orlo davanti), ogni zampa e' un gomito di perla e una foglia rigida. Si sforna con
python3 tools/rig_bake.py ragno_1."""

import numpy as np

import rig_bug
import rig_cut
import rig_dots
import rig_spider
import rig_spider_diver
from rig_chiton import fill_holes, tidy
from rig_core import Part, ellipse, near_to, nearest, poly_mask, smooth_shape, step

NAME = "ragno_1"
PICTURE = "ragno_1"
BLOCK = 5.0 / 3.0
INK = (2, 2, 6)
INK_MAX = 0.16
CRUMBS = 5
ROLES = rig_bug.ROLES
PEARL, PEARL_LOW, LEAF, SKIN, DUSK = (214, 228, 248), (160, 176, 220), (178, 228, 216), (84, 98, 184), (58, 64, 138)
GLASS, WATER, UNDER, EDGE = (172, 224, 220), (98, 142, 194), (56, 90, 118), (52, 88, 98)
MID, ROUND = (174.0, 104.5), 70.0           # la bolla: il centro, e fin dove arriva l'acqua
EYES = {"near": (109.0, 165.0, 17.4, 16.4), "far": (75.6, 153.0, 12.4, 15.4), "top": (76.4, 129.4, 7.6, 7.0), "side": (129.2, 148.6, 8.6, 8.8)}

BONES = [
    ("body", None, (140, 226), (140, 170)),
    ("head", "body", (134, 164), (76, 160)),
    ("bubble", "body", (152, 152), (174, 104)),
    ("stub", "bubble", (236, 68), (248, 64)),
    ("shine", "bubble", MID, (150, 60)),
    ("water", "bubble", MID, (174, 44)),
    ("w1", "water", (128, 74), (128, 64)), ("w2", "water", (160, 58), (160, 48)), ("w3", "water", (192, 56), (192, 46)), ("w4", "water", (222, 63), (222, 53)),
    ("palp_near", "head", (113, 187), (95, 220)), ("palp_far", "head", (67, 176), (50, 203)),
] + [(f"lid_{n}", "head", (x, y - ry), (x, y + ry)) for n, (x, y, rx, ry) in EYES.items()] + [
    ("fn1", "body", (138, 160), (152, 185)), ("fn2", "fn1", (152, 185), (147, 251)), ("fn3", "fn2", (147, 251), (143, 254)),
    ("ff1", "body", (68, 128), (42, 128)), ("ff2", "ff1", (42, 128), (11, 187)), ("ff3", "ff2", (11, 187), (7, 190)),
    ("mn1", "body", (163, 161), (188, 160)), ("mn2", "mn1", (188, 160), (206, 228)), ("mn3", "mn2", (206, 228), (202, 230)),
    ("mf1", "body", (77, 122), (68, 97)), ("mf2", "mf1", (68, 97), (97, 170)), ("mf3", "mf2", (97, 170), (93, 173)),
    ("hn1", "body", (176, 140), (202, 135)), ("hn2", "hn1", (202, 135), (242, 189)), ("hn3", "hn2", (242, 189), (238, 191)),
    ("hf1", "body", (94, 114), (95, 78)), ("hf2", "hf1", (95, 78), (128, 172)), ("hf3", "hf2", (128, 172), (124, 175)),
    # Gli effetti: dipinti negli angoli vuoti in alto, le ossa li portano al loro posto.
    ("orb", "body", (30, 30), (30, 4)), ("splat", "body", (110, 113), (110, 40)), ("flood", "body", (128, 113), (128, 40)),
    ("b1", "bubble", (243, 10), (243, 5)), ("b2", "bubble", (243, 24), (243, 19)), ("b3", "bubble", (229, 10), (229, 5)), ("b4", "bubble", (229, 24), (229, 19)),
]
FEET = ["fn", "ff", "mn", "mf", "hn", "hf"]
LEGS = rig_spider.knees(BONES, FEET)
LOOSE = [("water", 0.4, 60.0, 3.4), ("palp_near", 0.25, 160.0, 11.0), ("palp_far", 0.25, 160.0, 11.0)]

CUTS = {
    "palp_near": [(86, 200), (92, 190), (103, 185), (120, 185), (122, 204), (108, 214), (98, 226), (84, 226)],
    "fn_a": [(130, 184), (130, 160), (145, 154), (160, 156), (161, 176), (157, 187), (148, 187), (141, 182)],
    "fn_b": [(141, 182), (148, 187), (157, 187), (161, 176), (166, 182), (170, 190), (176, 206), (176, 226), (165, 242), (150, 258), (138, 258), (134, 230), (138, 200), (138, 186)],
    "mn_a": [(157, 164), (160, 154), (164, 146), (172, 141), (182, 141), (190, 149), (192, 158), (193, 168), (186, 167.6), (180, 165.4), (176, 171), (162, 171)],
    "mn_b": [(191, 149), (202, 152), (216, 175), (224, 190), (224, 214), (212, 234), (196, 234), (190, 215), (180, 202), (178, 186), (176, 171), (180, 165.4), (186, 167.6), (193, 168)],
    "hn_a": [(168, 146), (170, 132), (182, 119), (197, 119), (205, 127), (207, 136), (211, 142), (201, 141), (198.6, 147.4), (183, 147.4), (182, 142.6)],
    "hn_b": [(203, 122), (212, 122), (232, 136), (246, 150), (256, 172), (252, 192), (236, 194), (226, 184), (212, 180), (203, 166), (190, 146), (198.6, 147.4), (201, 141), (211, 142), (207, 136)],
    "ff_a": [(38, 134), (40, 120), (46, 110), (60, 106), (70, 115), (71, 140), (64, 141), (60, 137), (50, 136), (42, 134)],
    "ff_b": [(0, 100), (40, 106), (46, 112), (41, 120), (41, 134), (52, 137), (54, 152), (44, 172), (20, 194), (0, 194)],
    "palp_far": [(36, 180), (44, 166), (56, 161), (64, 168), (72, 176), (73, 189), (60, 191), (58, 207), (44, 207)],
    "mf_a": [(50, 92), (60, 88), (74, 88), (78, 98), (80, 112), (82, 124), (70, 124), (60, 112), (52, 108)],
    "mf_b": [(74, 86), (82, 92), (94, 112), (94, 124), (82, 124), (80, 112), (78, 98)],
    "hf_a": [(80, 82), (88, 68), (102, 66), (104, 75), (100, 85), (98, 119), (86, 119), (85, 105), (82, 95)],
    "stub": [(236, 57), (252, 55), (254, 77), (240, 78)],
    "thorax": [[(128, 184), (140, 183), (142, 206), (126, 206)], [(151, 150), (172, 141), (180, 170), (178, 190), (166, 190), (158, 184), (150, 158)]],
    "head": [(54, 128), (66, 121), (84, 119), (95, 115), (120, 115), (138, 122), (150, 136), (154, 146), (153, 152), (160, 158), (154, 162), (142, 170), (132, 184), (129, 202), (118, 204), (100, 192), (84, 191), (70, 187), (58, 170), (54, 150)],
}


def leaf(part, at, tip, wide, bulge=0.45, back=8.0):
    """La foglia intera di una zampa che nel disegno e' coperta: dal ginocchio (at) alla punta."""
    a, b = np.array(at, float), np.array(tip, float)
    way = (b - a) / np.hypot(*(b - a))
    side = np.array([way[1], -way[0]])
    long = np.hypot(*(b - a))
    ring = lambda k: smooth_shape([tuple(a - way * back * k)] + [tuple(a + way * long * u + side * wide * k * w) for u, w in ((0.06, 0.8), (bulge, 1.0), (0.78, 0.6))] + [tuple(b - way * (1 - k) * 14)] + [tuple(a + way * long * u - side * wide * k * w) for u, w in ((0.78, 0.6), (bulge, 1.0), (0.06, 0.8))])
    part.fill(ring(1.0), LEAF, 3.4)
    part.stroke([tuple(a + way * 6), tuple(b - way * 14)], 2.2, (150, 176, 226))
    return part


def surface(x):
    """Il pelo dell'acqua com'e' nel disegno, continuato dove i riflessi lo coprono."""
    return np.interp(x, [100, 110, 119, 130, 140, 150, 165, 182, 200, 216, 228, 238, 250], [92, 86, 80, 70, 62, 58, 55, 52.5, 55, 58, 62, 72, 88])


def build_parts(src):
    fill_holes(src)
    tidy(src)
    # Il bordo della bolla visto attraverso la foglia: col movimento sembrerebbe una riga che se ne va a spasso. E due puntini grigi.
    rig_cut.repaint(src, [(206, 160), (222, 144), (234, 143), (238, 148), (226, 154), (216, 164), (208, 169)], (106, 160, 162), lambda rgb: (rgb.max(-1) > 0.3) & (rgb[..., 2] < rgb[..., 1] + 0.06))
    rig_cut.repaint(src, [(52, 137), (60, 137), (60, 146), (52, 146)], INK, lambda rgb: (rgb.max(-1) - rgb.min(-1) < 0.12))
    new = lambda name, bones=None: Part(name, bones or [name], BLOCK, INK)
    p = {n: new(n) for n in ("stub", "shine", "head", "palp_near", "palp_far")}
    p["thorax"], p["glass"], p["rim"] = new("thorax", ["body"]), new("glass", ["bubble"]), new("rim", ["bubble"])
    p["water"] = new("water", ["water", "w1", "w2", "w3", "w4"])
    for f in FEET:
        p[f + "_a"], p[f + "_b"] = new(f + "_a", [f + "1"]), new(f + "_b", [f + "2"])
    at = {b[0]: b[2] for b in BONES}
    # Le parti nascoste. Ogni ginocchio e' un tondo: comunque si pieghi, li' il bordo resta intero.
    leaf(p["hf_b"], at["hf2"], at["hf3"], 13)
    leaf(p["mf_b"], (72, 97), at["mf3"], 13)
    for f, r in (("fn", 12.4), ("mn", 12.4), ("hn", 11.6), ("ff", 11.6), ("mf", 11.4), ("hf", 9.0)):
        x, y = at[f + "2"]
        p[f + "_b"].fill(ellipse(x, y, r, r), PEARL_LOW, 3.0)
        hx, hy = at[f + "1"]
        p[f + "_a"].fill(ellipse(hx, hy, r - 1.5, r - 1.5), PEARL_LOW, 3.0)
        p[f + "_a"].fill(ellipse(x, y, r - 2.4, r - 2.4), PEARL)
        p[f + "_a"].fill([(hx - 3, hy - r + 4), (x - 3, y - r + 5), (x + 3, y + r - 5), (hx + 3, hy + r - 4)], PEARL)
    p["head"].fill(smooth_shape([(64, 132), (84, 118), (112, 114), (138, 122), (152, 140), (154, 160), (150, 180), (134, 196), (112, 201), (88, 194), (68, 180), (58, 160)]), SKIN, 3.4)
    p["thorax"].fill(smooth_shape([(84, 150), (108, 130), (146, 134), (176, 140), (186, 158), (181, 180), (160, 191), (136, 203), (106, 196), (84, 180)]), DUSK, 3.4)
    p["palp_near"].fill(ellipse(112, 190, 9, 8), PEARL_LOW, 3.0)
    p["palp_far"].fill(ellipse(70, 177, 9, 8), DUSK, 3.0)
    p["stub"].fill(smooth_shape([(226, 62), (240, 58), (248, 66), (242, 76), (228, 76)]), DUSK, 3.0)
    # Il taglio.
    order = ["palp_near", "fn_a", "fn_b", "mn_a", "mn_b", "hn_a", "hn_b", "ff_a", "ff_b", "head", "palp_far", "thorax", "mf_a", "mf_b", "hf_a", "stub"]
    whole = p["whole"] = new("whole")
    rig_cut.share(src, [(p[n], CUTS[n]) for n in order] + [(whole, None)], ink_max=INK_MAX, wide=3.8, crumb=8.0, even=0.8)
    # La bolla, a strati.
    mine = whole.real[..., 3] > 0.5
    rgb = src[..., :3]
    y, x = (np.mgrid[0:len(src), 0:len(src)] + 0.5) / 3.0
    far = np.hypot(x - MID[0], y - MID[1])
    # L'orlo del vetro dove tocca un ginocchio lontano: e' del vetro, tutto.
    edge = (rgb.max(-1) < 0.16) & (src[..., 3] > 0.5) & (far > 71.5) & (far < 79.0) & (((x < 105) & (y > 64) & (y < 115)) | ((x > 230) & (y > 52) & (y < 82)))
    for n in order:
        p[n].real[edge, 3] = 0.0
    mine |= edge
    dark = mine & (rgb.max(-1) < 0.16)
    white = (rgb.min(-1) > 0.86) & ((poly_mask([(116, 90), (116, 74), (140, 50), (152, 52), (152, 62), (136, 78), (126, 90)]) > 0.5))
    white |= mine & (poly_mask([(119, 88), (118, 74), (142, 52), (151, 56), (150, 60), (138, 72), (131, 81), (126, 87)]) > 0.5) & (rgb.min(-1) > 0.75)
    white |= mine & (poly_mask([(152, 59.4), (152, 38), (182, 38), (182, 50), (166, 56.4), (162, 59.4)]) > 0.5) & (rgb[..., 0] > 0.82)
    sides = mine & ~dark & ((poly_mask([(99, 74), (110, 74), (109.4, 80), (108.4, 118), (99, 118)]) > 0.5) | (poly_mask([(234.6, 84.6), (244, 82), (250, 100), (248, 124), (238, 142), (230, 142), (236, 128), (237.4, 114), (237.4, 93)]) > 0.5))
    below = y > surface(x) - 1.4
    edge = (poly_mask([(148, 57), (170, 51), (182, 49), (192, 50), (214, 52), (222, 53), (232, 60), (240, 74), (240, 90), (216, 74), (200, 64), (150, 64)]) > 0.5) & (rgb.max(-1) < 0.52)
    lit = (rgb[..., 1] > 0.78) & (rgb[..., 0] > 0.6)         # il vetro chiaro sopra l'acqua
    wet = mine & ~dark & ~white & ~sides & (below | edge) & ~(lit & (y < 84)) & ~(poly_mask([(108, 72), (120, 72), (119.6, 84), (108, 84)]) > 0.5)
    take = {"rim": dark & (far > 70), "shine": (white & mine) | sides, "water": wet}
    left = mine.copy()
    for name, spot in take.items():
        p[name].take_mask(src, spot & left)
        left &= ~spot
    p["glass"].take_mask(src, left)
    # Il filo sfumato lungo la testa e le zampe: a galla sembrerebbe un capello.
    for name in ("water", "glass", "shine"):
        skin = p[name].real[..., 3] > 0.5
        bad = skin & ((rgb.max(-1) < 0.3) | (near_to((src[..., 3] > 0.5) & ~mine, 7.0) & (rgb.max(-1) < 0.42)) | near_to((src[..., 3] > 0.5) & ~mine, 2.4))
        dy, dx, off = nearest(skin & ~near_to(bad, 1.5))
        ys, xs = np.nonzero(bad & (off < 40))
        src[ys, xs, :3] = p[name].real[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    # Le briciole di vetro rimaste sul petto.
    crumb = (p["thorax"].real[..., 3] > 0.5) & (rgb[..., 1] > rgb[..., 0] + 0.07) & (rgb[..., 2] < rgb[..., 1] + 0.12) & (rgb.max(-1) > 0.2)
    src[crumb, :3] = p["thorax"].real[crumb, :3] = np.array(DUSK) / 255.0
    for name in ("rim", "shine", "water", "glass"):
        p[name].keeps, p[name].grow, p[name].outlined, p[name].exact = True, 0.0, False, name != "rim"

    def glass(x, y):
        away = np.hypot((x - MID[0]) / 1.012, y - MID[1])
        # Anche l'orlo, dove il disegno lo nasconde: una riga cosi' sottile da sola si bucherebbe.
        return np.where((away > 71.2)[..., None], INK, np.where((y < MID[1])[..., None], GLASS, (120, 176, 180))) / 255.0, away < 75.8

    def water(x, y):
        tone = np.where((y > 128 + 0.0016 * (x - 160) ** 2) | (np.hypot(x - 168, y - 88) > 74), 1.0, 0.0)[..., None]
        color = tone * np.array(UNDER) + (1 - tone) * np.array(WATER)
        color = np.where((y < surface(x) + 1.6)[..., None], EDGE, color)
        return color / 255.0, (np.hypot(x - MID[0], y - MID[1]) < ROUND) & (y > surface(x) - 1.4)
    p["glass"].under, p["water"].under = rig_spider.blocky(glass, 5), rig_spider.blocky(water, 5)
    p["shine"].fill([(102, 112), (108.6, 112), (110, 126), (113, 138), (107, 132), (103, 122)], (110, 184, 192))
    p["shine"].fill([(236, 138), (243, 124), (238, 141), (228, 152), (222, 154)], (122, 178, 172))
    lids = {}
    for n, (cx, cy, rx, ry) in EYES.items():
        lids[n] = new(f"lid_{n}")
        lids[n].under = rig_spider.eyelid(src, cx, cy, rx, ry, thick=2.4 if rx > 10 else 2.0, skin=(88, 102, 188) if n != "near" else (86, 98, 184))
    orb, splat, flood = new("show_orb", ["orb"]), new("show_splat", ["splat"]), new("show_flood", ["flood"])
    rig_spider.drop(orb, 30, 30, 26)
    rig_spider.splash(splat, 110, 110, 62, 100)                      # lo spruzzo della bolla: dipinto grande com'e' quando si vede
    rig_spider.crown(flood, 128, 112, 105, 100)                      # quello del tuffo, largo
    drops = []
    for n in ("b1", "b2", "b3", "b4"):
        x0, y0 = at[n]
        b = new("show_" + n, [n])
        b.fill(ellipse(x0, y0, 5, 5), (196, 238, 240)).fill(ellipse(x0 + 0.6, y0 + 0.8, 3.2, 3.2), (118, 170, 210)).fill(ellipse(x0 - 1.4, y0 - 1.6, 1.4, 1.4), (255, 255, 255))
        drops.append(b)
    parts = [splat, flood, p["stub"], p["hf_b"], p["hf_a"], p["mf_b"], p["mf_a"], p["glass"], p["water"]] + drops + [p["shine"], p["rim"], p["ff_b"], p["ff_a"], p["palp_far"], p["thorax"], p["hn_b"], p["hn_a"], p["mn_b"], p["mn_a"],
             p["head"]] + list(lids.values()) + [p["palp_near"], p["fn_b"], p["fn_a"], orb]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    inside = 1 - step(50, 70, np.hypot(x - MID[0], y - MID[1]) - 0.0)
    down = 1 - step(4, 46, y - surface(x))
    total = np.zeros(len(x))
    for name, at in (("w1", 128), ("w2", 160), ("w3", 192), ("w4", 222)):
        much = np.exp(-0.5 * ((x - at) / 17.0) ** 2) * down * (0.35 + 0.65 * inside) * 0.8
        w.put(name, much)
        total += much
    w.put("water", np.maximum(1 - total, 0.02))


HULL = {"bubble": [(MID[0] + 76 * np.cos(a), MID[1] + 73 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 36, endpoint=False)], "head": [(64, 132), (112, 116), (150, 150), (120, 201), (66, 184), (58, 158)], "body": [(134, 204), (172, 188)],
        "palp_near": [(93, 222)], "palp_far": [(50, 205)]}


def clips():
    spider = rig_spider.Spider(BONES, hip=(214, 226), shoulder=(92, 222), middle=(158, 132))
    return rig_spider_diver.clips(spider, rig_spider.Shell(BONES), HULL)
