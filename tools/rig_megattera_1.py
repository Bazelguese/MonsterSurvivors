"""Ricetta della megattera, stadio 1: la balenottera tonda. Muso, schiena e coda sono un pezzo solo che si piega; la gola a pieghe si gonfia
e si apre; le due pinne sono nastri che si srotolano dal ricciolo. Si sforna con python3 tools/rig_bake.py megattera_1."""

import sys

import numpy as np

import rig_moves
import rig_whale
import rig_whale_calf
from rig_core import Part, aside_bones, ellipse, smooth_shape, step
from rig_dots import sweep
from rig_float import Float

NAME = "megattera_1"
PICTURE = "megattera_1"
BLOCK = 2.0
INK = (0, 0, 0)
FLOATS = True
CRUMBS = 6
ROLES = rig_moves.ROLES
BLUE, LIGHT, NIGHT = (74, 120, 196), (96, 144, 216), (44, 90, 136)
CREAM, SHADE, FOLD = (244, 236, 216), (160, 148, 128), (92, 80, 82)

NEAR = rig_whale.Ribbon([(126, 182), (131, 200), (140, 219), (157, 235), (178, 242.5), (197, 234), (200.5, 218), (195, 206), (182, 205.5), (173.5, 211), (174, 221), (181, 223.5), (188, 222)],
                        [20, 22, 25, 18, 11, 10.5, 10, 9, 7.5, 8.5, 8.5, 9, 8.5],
                        ["fin1", "fin2", "fin3", "fin4", "fin5", "fin6", "fin7"], [0, 2.4, 4, 5.4, 6.8, 8.2, 9.8])
FAR = rig_whale.Ribbon([(46, 192), (39, 219), (28, 236), (14, 234), (7.3, 222), (8.5, 208), (15.5, 205.5), (18.3, 214), (16.5, 224)],
                       [16, 14.5, 9.5, 7.5, 4.8, 5, 5.2, 4.6, 5.2],
                       ["far1", "far2", "far3", "far4", "far5"], [0, 1.6, 3, 4.4, 6])

WATER = {"spout": (150, 180), "crown": (128, 200), "splash": (128, 200)}      # dove sta il perno di ogni effetto nel foglio
ASIDE = tuple(WATER)      # i loro punti, da fermi, stanno fuori dal foglio (rig_core)
BONES = [
    ("body", None, (112, 184), (112, 150)),
    ("head", "body", (92, 172), (18, 172)),
    ("jaw", "head", (103, 188), (24, 190)), ("gula", "jaw", (62, 196), (62, 232)),
    ("lid_near", "head", (82, 161.6), (82, 184)), ("lid_far", "head", (11, 160), (11, 176)),
    ("tail1", "body", (146, 166), (180, 172)), ("tail2", "tail1", (180, 172), (207, 156)), ("tail3", "tail2", (207, 156), (213, 128)),
    ("fl1", "tail3", (207, 125), (190, 118)), ("fl2", "fl1", (187, 112), (198, 98)), ("fr1", "tail3", (219, 125), (240, 122)), ("fr2", "fr1", (246, 111), (232, 99)),
    *NEAR.bones("body"), *FAR.bones("head"),
    *aside_bones(WATER),
]
LEGS = []
LOOSE = [("tail2", 0.03, 150.0, 13.0), ("tail3", 0.05, 140.0, 12.0), ("fl2", 0.12, 150.0, 9.0), ("fr2", 0.12, 150.0, 9.0),
         ("fin3", 0.03, 130.0, 12.0), ("fin5", 0.05, 120.0, 10.0), ("fin7", 0.08, 120.0, 9.0), ("far3", 0.04, 130.0, 12.0), ("far5", 0.08, 120.0, 9.0)]

THROAT = [(14, 188), (18, 183), (22, 181), (33, 181.6), (46, 186), (55, 189), (62, 193.4), (90, 194), (97, 190), (100, 193), (105.4, 197.6), (107.6, 198), (109, 212), (112, 226), (120, 231), (120, 240), (62, 236), (52, 226.4), (45, 224), (20, 203), (20, 197)]
FIN_ROOT = [(107, 187), (109, 177), (115, 170), (124, 166.6), (133, 168), (139, 174), (146, 182), (152, 190), (158, 199)]
EYE = [(70.6, 169), (74, 167), (79.4, 164.6), (87, 162), (94, 161.8), (94.4, 176), (89, 180.6), (85, 183.6), (77, 183.6), (72, 180), (70.4, 176)]

spots = rig_whale.Spots(sys.modules[__name__])


def build_parts(src):
    rig_whale.seal(src, zones=[[(0, 180), (60, 180), (60, 256), (0, 256)], [(10, 130), (32, 130), (32, 160), (10, 160)]])
    rig_whale.islands(src)
    rig_whale.trim(src)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    fins = [new(n, NEAR.names + ["body"]) for n in ("fin_a", "fin_b", "fin_c")]
    for part, (a, b), (c, d), cap in zip(fins, ((0.6, 5), (5, 8.6), (8.6, 12)), ((0, 5), (4.4, 8.6), (8.0, 12)), (False, False, True)):
        part.reach(NEAR.shape(c, d, 1.5, cap), shade=1.0, line=3.0, grow=0.0)
    cold = lambda rgb: rgb[..., 2] > rgb[..., 0] - 0.012
    warm = lambda rgb: ~cold(rgb)
    fins[0].take_like(src, FIN_ROOT + [(168, 215), (174, 232), (188, 232), (194, 236), (204, 246), (190, 256), (140, 256), (112, 234), (108, 210)], cold)
    fins[1].take_like(src, [(188, 232), (191, 226), (191, 213), (181, 213), (180, 211), (173, 198), (181, 197.2), (191, 197.2), (198, 199), (206, 203), (214, 208), (214, 240), (204, 246), (194, 236)], cold)
    fins[2].take_like(src, [(174, 232), (164, 212), (166, 200), (173, 197), (181, 212), (191, 213), (191, 230), (188, 232)], cold)
    fars = [new(n, FAR.names + ["head"]) for n in ("far_a", "far_b", "far_c")]
    for part, (c, d), cap in zip(fars, ((0, 3.4), (2.9, 6), (5.5, 8)), (False, False, True)):
        part.reach(FAR.shape(c, d, 1.2, cap), shade=1.0, line=2.6, grow=0.0)
    fars[0].reach(ellipse(50, 194, 17, 16))
    fars[0].take(src, [(22.4, 194), (23, 222), (18, 229), (12, 229), (6, 244), (20, 250), (60, 244), (60, 200), (24, 192)])
    fars[1].take(src, [(12, 229), (11, 226), (11, 213), (15, 212), (14, 199), (0, 199), (0, 246), (6, 244)])
    fars[2].take(src, [(14, 199), (15, 212), (11, 213), (11, 226), (12, 229), (18, 229), (23, 222), (22.4, 194), (18, 194)])
    throat = new("throat", ["gula", "jaw", "head", "body", "tail1", "tail2"])
    throat.reach(smooth_shape([(22, 184), (40, 176), (70, 182), (98, 182), (126, 184), (156, 190), (182, 191), (193, 193), (182, 203), (167, 213), (143, 226), (121, 233), (104, 233), (60, 220), (24, 196)]), shade=1.0, line=3.2, exact=True)
    throat.fill([(98, 170), (210, 170), (210, 250), (106, 250), (108, 212)], SHADE).fill([(10, 170), (98, 170), (100, 194), (62, 193), (46, 186), (18, 184)], CREAM)
    throat.fill([(104, 221), (132, 224), (160, 210), (184, 194), (200, 194), (170, 240), (104, 240)], (122, 108, 100))
    rig_whale.only_inside(throat).take(src, THROAT).take_like(src, [(150, 197), (176, 194), (186, 189), (194, 187), (204, 187), (204, 200), (170, 216), (148, 216)], warm).take_like(src, [(106, 205), (122, 205), (124, 236), (106, 236)], warm)
    trunk = new("trunk", ["head", "body", "tail1", "tail2", "tail3", "fl1", "fl2", "fr1", "fr2"])
    trunk.reach([(100, 170), (150, 172), (178, 188), (178, 198), (158, 199), (140, 201), (118, 207), (106, 210)], shade=1.0, outlined=False)
    trunk.fill([(90, 160), (200, 160), (200, 214), (90, 214)], BLUE).fill([(100, 201), (130, 196), (150, 190), (200, 186), (200, 200), (158, 199), (140, 202), (118, 208), (100, 212)], NIGHT)
    rig_whale.only_inside(trunk)
    trunk.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], fins + fars + [throat])
    maw = new("show_maw", ["head", "jaw"]).fill(smooth_shape([(24, 180), (50, 180), (98, 184), (106, 196), (90, 210), (58, 206), (30, 194)]), (60, 30, 52))
    baleen = new("show_baleen", ["head"])
    for k in range(13):
        x = 28 + 5.4 * k
        baleen.fill([(x, 176), (x + 5.4, 176), (x + 5.0, 197 + 5 * np.sin(k / 12 * np.pi) + 0.4 * k), (x + 1.6, 198.5 + 5 * np.sin(k / 12 * np.pi) + 0.4 * k)], CREAM if k % 2 else SHADE)
    lid = rig_whale.flat_lid(new("lid_near", ["lid_near"]), EYE, 175.0, BLUE, (70, 115, 189))
    far_lid = new("lid_far", ["lid_far"]).fill([(9.4, 166), (11, 161), (15, 160), (16, 172), (13, 175), (8.4, 175)], BLUE).stroke([(9.4, 170.4), (13.4, 169.8)], 2.4)
    spout = rig_whale_calf.paint_spout(new("show_spout", ["spout"]), WATER["spout"])
    crown = rig_whale_calf.paint_crown(new("show_crown", ["crown"]), WATER["crown"])
    splash = rig_whale_calf.paint_splash(new("show_splash", ["splash"]), WATER["splash"])
    parts = [crown, splash, spout] + fars[::-1] + [maw, baleen, throat, trunk, far_lid, lid] + fins[::-1]
    sweep(src, parts)
    spots.take(parts, src)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name.startswith("fin"):
        a, b = {"fin_a": (0, 5.2), "fin_b": (4.2, 9), "fin_c": (7.8, 12)}[part.name]
        NEAR.weigh(w, a, b, "body", (1 - step(172, 194, y + 0.25 * np.abs(x - 128))) if part.name == "fin_a" else None)
    elif part.name.startswith("far"):
        a, b = {"far_a": (0, 3.6), "far_b": (2.7, 6.4), "far_c": (5.3, 8)}[part.name]
        FAR.weigh(w, a, b)
    elif part.name == "throat":
        lip = np.interp(x, [14, 34, 62, 100], [184, 184, 195, 195])
        low = step(0, 16, y - lip)
        back, far = step(92, 156, x), step(96, 116, x)       # la gola gonfia si spegne piano, lungo la pancia
        t1, t2 = step(134, 164, x), step(170, 196, x)
        gula, jaw = low * (1 - back), (1 - low) * (1 - far)
        rest = 1 - gula - jaw
        w.put("gula", gula).put("jaw", jaw).put("body", rest * (1 - t1)).put("tail1", rest * t1 * (1 - t2)).put("tail2", rest * t1 * t2)
    elif part.name == "show_maw":
        k = step(184, 200, y - 0.05 * (x - 24))
        w.put("jaw", k).put("head", 1 - k)
    elif part.name == "trunk":
        # Quanto si e' andati verso la coda, lungo la schiena.
        head = 1 - step(66, 112, x + 0.1 * (y - 170))
        t1, t2 = step(134, 164, x), step(170, 196, x)
        up = step(147, 139, y) * (x > 177)      # la coda alzata, coi suoi due riccioli
        t1, t2 = np.maximum(t1, up), np.maximum(t2, up)
        stem = np.maximum(step(162, 140, y) * step(190, 204, x), up)
        fork = 1.0
        left = step(210, 200, x) * up
        right = step(218, 228, x) * up
        hook_l, hook_r = left * step(118, 104, y), right * step(118, 104, y)
        w.put("head", head).put("body", (1 - head) * (1 - t1)).put("tail1", t1 * (1 - t2)).put("tail2", t2 * (1 - stem))
        w.put("tail3", t2 * stem * (1 - left - right)).put("fl1", t2 * stem * (left - hook_l)).put("fl2", t2 * stem * hook_l)
        w.put("fr1", t2 * stem * (right - hook_r)).put("fr2", t2 * stem * hook_r)


def clips():
    return rig_whale_calf.clips(Float(BONES, hip=(176, 190), shoulder=(60, 200), middle=(112, 176)), BONES, spots)
