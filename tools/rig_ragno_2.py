"""Ricetta del ragno palombaro, stadio 2: due bracci lunghissimi per mani, l'acqua chiusa nella cupola azzurra. Ogni zampa e' coscia, stinco e
artiglio rigidi; ogni braccio una catena di sei ossa. Si sforna con python3 tools/rig_bake.py ragno_2."""

import numpy as np

import rig_bug
import rig_cut
import rig_dots
import rig_spider
import rig_spider_angler
from rig_core import Part, ellipse, near_to, nearest, poly_mask, smooth_shape

NAME = "ragno_2"
PICTURE = "ragno_2"
BLOCK = 2.0
INK = (12, 4, 16)
INK_MAX = 0.13
CRUMBS = 5
ROLES = rig_bug.ROLES
BONE, BONE_LOW, INDIGO, SHELL, AIR, WATER, UNDER = (150, 196, 242), (112, 168, 232), (52, 60, 184), (30, 146, 206), (132, 210, 250), (56, 146, 214), (26, 88, 146)
MID = (154.0, 133.0)
EYES = {"near": (110.8, 165.0, 8.4, 6.0), "low": (104.8, 172.4, 6.2, 4.6), "far": (95.2, 160.6, 5.0, 5.4), "side": (93.2, 168.6, 4.6, 5.2)}
ROD = [(98, 152), (96, 122), (100, 90), (77, 47), (39, 37), (18, 57), (17, 75)]
HOOK = [(138, 168), (170, 135), (202, 95), (217, 46), (203, 17), (178, 13), (163, 40)]

BONES = [
    ("body", None, (152, 176), (152, 130)),
    ("head", "body", (132, 172), (94, 168)),
    ("dome", "body", (150, 164), (156, 96)),
    ("water", "dome", MID, (154, 100)),
    ("w1", "water", (122, 116), (122, 106)), ("w2", "water", (142, 114), (142, 104)), ("w3", "water", (164, 112), (164, 102)), ("w4", "water", (184, 118), (184, 108)),
    ("palp_near", "head", (110, 180), (98, 198)), ("palp_far", "head", (88, 177), (82, 192)),
] + [(f"lid_{n}", "head", (x, y - ry), (x, y + ry)) for n, (x, y, rx, ry) in EYES.items()] + [
    (f"rod{k + 1}", f"rod{k}" if k else "head", ROD[k], ROD[k + 1]) for k in range(6)] + [
    (f"hook{k + 1}", f"hook{k}" if k else "body", HOOK[k], HOOK[k + 1]) for k in range(6)] + [
    ("fn1", "body", (128, 180), (167, 152)), ("fn2", "fn1", (167, 152), (169, 195)), ("fn3", "fn2", (169, 195), (141, 250)),
    ("ff1", "body", (87, 170), (58, 144)), ("ff2", "ff1", (58, 144), (29, 174)), ("ff3", "ff2", (29, 174), (38, 228)),
    ("mn1", "body", (154, 175), (192, 152)), ("mn2", "mn1", (192, 152), (215, 182)), ("mn3", "mn2", (215, 182), (203, 234)),
    ("mf1", "body", (92, 162), (78, 133)), ("mf2", "mf1", (78, 133), (68, 168)), ("mf3", "mf2", (68, 168), (71, 203)),
    ("hn1", "body", (182, 158), (213, 146)), ("hn2", "hn1", (213, 146), (238, 168)), ("hn3", "hn2", (238, 168), (229, 204)),
    ("wave", "body", (66, 114), (66, 14)), ("ring", "body", (60, 60), (60, 30)), ("drop", "body", (115, 77), (114, 68)),
    ("b1", "dome", (146, 62), (146, 57)), ("b2", "dome", (150, 78), (150, 73)), ("b3", "dome", (112, 62), (112, 57)),
]
FEET = ["fn", "ff", "mn", "mf", "hn"]
TIPS = {"fn": (141, 250), "ff": (38, 229), "mn": (203, 235), "mf": (71, 203), "hn": (228, 205)}
LEGS = rig_spider.knees(BONES, FEET)
LOOSE = [("water", 0.2, 60.0, 3.4), ("palp_near", 0.25, 160.0, 11.0), ("palp_far", 0.25, 160.0, 11.0), ("rod6", 0.15, 90.0, 9.0), ("hook6", 0.15, 90.0, 9.0)]

CUTS = {
    "palp_near": [(101, 177.4), (113, 177.4), (115, 188), (106, 201), (94, 201), (95, 193), (101, 188)],
    "palp_far": [(75, 174), (82, 172.4), (89.4, 172.4), (90, 184), (89, 196), (78, 196), (75, 186)],
    "fn_a": [(121, 172), (132, 171), (137, 168), (142, 163), (148, 158), (154, 152), (158, 147), (162, 150), (159.4, 152), (158.6, 160), (161, 166), (159, 168), (152, 168), (150, 171), (146, 174), (145, 180), (142, 186), (137, 192), (120, 192)],
    "fn_b": [(159.4, 151), (163, 142), (175, 141), (178.4, 150), (178.4, 165), (178.4, 182), (184, 189), (187, 200), (181, 203), (178, 199), (174, 194), (168, 191.4), (163, 193), (160, 198), (153, 200), (153, 188), (158, 184), (161, 180), (161, 168), (158.6, 160)],
    "fn_c": [(160, 198), (163, 193), (168, 191.4), (174, 194), (178, 199), (181, 203), (183, 212), (180, 230), (160, 248), (150, 256), (130, 256), (140, 230), (144, 212), (152, 200)],
    "mn_a": [[(145, 170), (161, 167), (161, 183), (145, 183)], [(177, 150), (182, 149.4), (187, 147), (187, 155), (185, 161), (187, 163), (183, 167), (177, 169)]],
    "mn_b": [(187, 146), (190, 142), (199, 142), (202, 147), (203, 160), (208, 164), (216, 169), (224, 173), (224, 181), (217, 179), (212, 180), (210.6, 191), (205, 191), (199, 184), (197, 172), (194, 169), (189, 166), (186, 163), (185, 160), (187, 154)],
    "mn_c": [(210.6, 191), (212, 180), (217, 179), (224, 181), (229, 188), (229, 200), (225, 212), (220, 224), (212, 234), (206, 238), (198, 238), (200, 215), (200, 197), (206, 191)],
    "hn_a": [(201.6, 144), (209, 143), (212, 151), (211, 156), (204, 158), (202.4, 150)],
    "hn_b": [(209, 143), (207, 136), (212, 131), (219, 131), (225, 141), (231, 150), (244, 156), (244, 164), (240, 164), (235, 166), (233, 175), (226, 175), (224, 165), (220, 156), (211, 156), (212, 151)],
    "hn_c": [(233, 175), (235, 166), (240, 164), (244, 164), (248, 170), (248, 185), (242, 196), (235, 207), (225, 207), (229, 200), (229, 188), (228, 178)],
    "ff_a": [(60, 147.6), (64, 146), (67, 143), (69.6, 146), (72, 150), (80, 158), (84, 162.6), (87, 167), (86, 172.6), (78, 173), (70, 165), (62, 160)],
    "ff_b": [(67, 143), (64, 134), (50, 131), (40, 148), (21, 162), (19, 171), (28, 172), (30, 180), (39, 183.4), (45, 176), (46, 166), (54, 159), (62, 160), (60, 147.6)],
    "ff_c": [(19, 171), (13, 180), (9, 200), (18, 215), (32, 232), (42, 232), (38, 205), (43, 192), (39, 183.4), (30, 180), (28, 172)],
    "mf_a": [(76, 132.4), (82, 130), (88.6, 131), (89, 142), (93, 151), (92, 156), (89, 164), (84, 162.6), (80, 158), (80, 150), (74, 142), (74, 136)],
    "mf_b": [(71, 126), (81, 124), (84, 130), (82, 130), (76, 132.4), (74, 136), (74, 142), (80, 150), (80, 158), (72, 150), (69.6, 146), (67, 143), (68, 132)],
    "mf_c": [(62, 161), (66, 161), (72, 166.4), (78, 172.6), (75, 176), (75, 206), (66, 207), (57, 190), (57, 168)],
    "head": [(95, 157), (96, 152), (100, 148.4), (106, 146), (122, 146), (130, 149), (137, 156), (139, 161), (138, 167), (132, 171), (121, 172), (120, 188), (113, 188), (113, 177.4), (101, 177.4), (101, 188), (90, 187), (89.4, 172.4), (86, 172.6), (87, 167), (84, 162.6), (89, 164)],
    "rod": [(5, 28), (60, 28), (90, 36), (110, 80), (110, 100), (106, 121), (103, 131), (102.4, 149), (96, 152), (92, 153), (91, 148), (90.4, 134), (88.6, 128), (94, 118), (90, 86), (60, 50), (26, 60), (26, 84), (5, 84)],
    "hook": [(137, 168), (139.6, 160), (148, 152), (156, 142), (161, 135), (163, 129), (170, 126.4), (181, 125), (192, 108), (197, 96), (197, 82), (206, 70), (207, 30), (196, 20), (175, 22), (172, 48), (150, 48), (150, 20), (180, 0), (212, 0), (234, 20), (234, 34), (229, 60), (215, 105), (206, 108), (200, 111), (192, 126), (186, 134), (180, 141), (172, 144), (158, 147), (146, 158), (142, 163)],
}


def surface(x):
    """Il pelo dell'acqua dentro la cupola."""
    return np.interp(x, [104, 118, 124, 131, 137, 143, 150, 158, 168, 176, 184, 206], [114, 114, 119, 121, 117.6, 113, 111.4, 110, 108.4, 112, 119, 121])


def build_parts(src):
    # Le lingue grigie rimaste fra una zampa e l'altra: li' non c'e' niente.
    rgb = src[..., :3]
    grey = (src[..., 3] > 0.02) & (rgb.max(-1) - rgb.min(-1) < 0.06) & (rgb.max(-1) > 0.3) & (rgb.max(-1) < 0.86)
    src[grey, 3] = 0.0
    # La punta dell'artiglio di dietro: un quadretto staccato.
    src[poly_mask([(226, 202.6), (233, 202.6), (233, 208), (226, 208)]) > 0.5, 3] = 0.0
    new = lambda name, bones=None: Part(name, bones or [name], BLOCK, INK)
    p = {n: new(n) for n in ("head", "palp_near", "palp_far")}
    p["dome"], p["water"] = new("dome"), new("water", ["water", "w1", "w2", "w3", "w4"])
    p["rod"], p["hook"] = new("rod", [f"rod{k}" for k in range(1, 7)]), new("hook", [f"hook{k}" for k in range(1, 7)])
    at = {b[0]: b[2] for b in BONES}
    for f, knee, ankle in (("fn", 9.0, 10.5), ("mn", 9.0, 7.5), ("hn", 7.5, 6.0), ("ff", 8.0, 7.5), ("mf", 6.5, 7.0)):
        for s, bone in zip("abc", "123"):
            p[f"{f}_{s}"] = new(f"{f}_{s}", [f + bone])
        (hx, hy), (kx, ky), (ax, ay) = at[f + "1"], at[f + "2"], at[f + "3"]
        way = np.array([kx - hx, ky - hy]) / np.hypot(kx - hx, ky - hy)
        side = np.array([way[1], -way[0]])
        a, b = np.array([hx, hy]), np.array([kx, ky])
        p[f + "_a"].fill([tuple(a + side * knee * 0.8), tuple(b + side * knee * 0.8), tuple(b - side * knee * 0.8), tuple(a - side * knee * 0.8)], BONE_LOW, 2.6)
        p[f + "_a"].fill(ellipse(hx, hy, knee * 0.85, knee * 0.85), BONE_LOW, 2.6).fill(ellipse(kx, ky, knee, knee), BONE_LOW, 2.6)
        p[f + "_b"].fill(ellipse(kx, ky, knee, knee), BONE, 2.6).fill(ellipse(ax, ay, ankle * 0.9, ankle * 0.9), BONE_LOW, 2.6)
        p[f + "_c"].fill(ellipse(ax, ay, ankle, ankle), BONE, 2.6)
    p["mf_b"].fill([(71, 146), (79, 146), (74, 168), (63, 168)], (88, 124, 206), 2.6)
    p["head"].fill(smooth_shape([(92, 156), (106, 148), (122, 148), (136, 156), (138, 168), (132, 180), (118, 188), (100, 187), (90, 178), (88, 166)]), INDIGO, 3.0)
    p["palp_near"].fill(ellipse(110, 179, 6, 5), BONE_LOW, 2.6)
    p["palp_far"].fill(ellipse(91, 176, 6, 5), BONE_LOW, 2.6)
    p["rod"].stroke([(97, 146), (99, 158), (104, 164)], 9.6).stroke([(97, 146), (99, 158), (104, 164)], 5.0, (44, 34, 110))
    p["hook"].stroke([(150, 154), (140, 164), (132, 172)], 8.0).stroke([(150, 154), (140, 164), (132, 172)], 4.0, (52, 66, 178))
    belly = new("belly", ["body"])
    belly.under = rig_spider.blocky(lambda x, y: (np.where((y > 172)[..., None], (24, 74, 132), (30, 100, 170)) / 255.0, ((x - 154) / 44) ** 2 + ((y - 162) / 19) ** 2 < 1.0), 6)
    belly.outlined = True
    # Il taglio.
    order = ["palp_near", "palp_far", "head", "fn_a", "fn_b", "fn_c", "mn_a", "mn_b", "mn_c", "hn_a", "hn_b", "hn_c", "ff_a", "ff_b", "ff_c", "mf_a", "mf_b", "mf_c", "rod", "hook"]
    whole = p["whole"] = new("whole")
    rows = []
    for n in order:
        rows += [(p[n], shape) for shape in (CUTS[n] if isinstance(CUTS[n][0], list) else [CUTS[n]])]
    rig_cut.share(src, rows + [(belly, [(177, 161), (196, 161), (196, 180), (177, 180)]), (whole, None)], ink_max=INK_MAX, wide=3.8, crumb=6.0, even=0.8)
    # La cupola: vetro e acqua.
    mine = whole.real[..., 3] > 0.5
    y, x = (np.mgrid[0:len(src), 0:len(src)] + 0.5) / 3.0
    inside = lambda x, y, less: ((x - MID[0]) / (52.0 - less)) ** 2 + ((y - MID[1]) / (39.0 - less)) ** 2 < 1.0
    wet = mine & (rgb.max(-1) > 0.2) & (rgb.min(-1) < 0.8) & inside(x, y, 6.0) & (y > surface(x))
    p["water"].take_mask(src, wet)
    p["dome"].take_mask(src, mine & ~wet)
    for name in ("water", "dome"):
        skin = p[name].real[..., 3] > 0.5
        others = (src[..., 3] > 0.5) & ~mine
        bad = skin & near_to(others, 6.0) & (rgb.max(-1) < 0.34) & (((x - MID[0]) / 54.0) ** 2 + ((y - MID[1]) / 42.0) ** 2 < 0.84)
        dy, dx, off = nearest(skin & ~near_to(bad, 1.0) & (rgb.max(-1) > 0.34))
        ys, xs = np.nonzero(bad & (off < 40))
        src[ys, xs, :3] = p[name].real[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        p[name].keeps, p[name].grow, p[name].outlined = True, 0.0, False
    p["water"].exact = True

    def dome(x, y):
        away = np.sqrt(((x - MID[0]) / 54.4) ** 2 + ((y - MID[1]) / 42.4) ** 2)
        color = np.where((away > 0.94)[..., None], INK, np.where((inside(x, y, 9.0) & (y < 150))[..., None], AIR, SHELL))
        return color / 255.0, away < 1.0

    def water(x, y):
        color = np.where((y > 139)[..., None], UNDER, WATER)
        color = np.where((y < surface(x) + 2.4)[..., None], AIR, color)
        return color / 255.0, inside(x, y, 6.0) & (y > surface(x))
    p["dome"].under, p["water"].under = rig_spider.blocky(dome, 6), rig_spider.blocky(water, 6)
    lids = []
    for n, (cx, cy, rx, ry) in EYES.items():
        lid = new(f"lid_{n}")
        lid.under = rig_spider.eyelid(src, cx, cy, rx, ry, thick=1.6, skin=(70, 72, 200))
        lids.append(lid)
    wave, ring, drop = new("show_wave", ["wave"]), new("show_ring", ["ring"]), new("show_drop", ["drop"])
    rig_spider.billow(wave, 16, 114, 106, 102)
    rig_spider.hoop(ring, 60, 60, 29, 7.5)
    rig_spider.drop(drop, 115, 77, 7)
    drops = []
    for n in ("b1", "b2", "b3"):
        x0, y0 = at[n]
        b = new("show_" + n, [n])
        b.fill(ellipse(x0, y0, 3.6, 3.6), (176, 236, 252)).fill(ellipse(x0 + 0.5, y0 + 0.6, 2.2, 2.2), (60, 150, 218))
        drops.append(b)
    parts = [p["hn_c"], p["hn_a"], p["hn_b"], p["mf_c"], p["mf_b"], p["mf_a"], belly, p["dome"], p["water"]] + drops + [p["rod"], p["hook"], p["mn_a"], p["mn_c"], p["mn_b"], p["ff_c"], p["ff_a"], p["ff_b"], p["palp_far"], p["head"]] + lids + [
        p["palp_near"], p["fn_a"], p["fn_c"], p["fn_b"], ring, wave, drop]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    if part.name in ("rod", "hook"):
        w.chain(part.bones, 6.0)
        return
    x, y = w.x, w.y
    down = 1 - np.clip((y - surface(x)) / 26.0, 0, 1)
    edge = np.sqrt(((x - MID[0]) / 46.0) ** 2 + ((y - MID[1]) / 33.0) ** 2)
    inner = np.clip((1.0 - edge) / 0.25, 0.25, 1)
    total = np.zeros(len(x))
    for name, at in (("w1", 122), ("w2", 142), ("w3", 164), ("w4", 184)):
        much = np.exp(-0.5 * ((x - at) / 12.0) ** 2) * down * inner * 0.8
        w.put(name, much)
        total += much
    w.put("water", np.maximum(1 - total, 0.02))


HULL = {"dome": [(MID[0] + 54 * np.cos(a), MID[1] + 42 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 28, endpoint=False)], "head": [(92, 156), (122, 148), (138, 168), (118, 188), (94, 186)], "body": [(154, 181), (120, 172), (188, 172)], "palp_near": [(98, 199)], "palp_far": [(83, 194)]}


def clips():
    spider = rig_spider.Spider(BONES, hip=(216, 184), shoulder=(100, 190), middle=(152, 150))
    return rig_spider_angler.clips(spider, rig_spider.Shell(BONES), HULL, TIPS)
