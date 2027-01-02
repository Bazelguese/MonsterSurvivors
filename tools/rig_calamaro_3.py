"""Ricetta del calamaro volante, stadio 3: l'aliante d'alta quota. Muso, creste e ala vicina sono un pezzo solo, l'ala lontana parte da
dietro; i tentacoli davanti nascono dal mento senza una riga, quelli dietro spuntano da sotto. Si sforna con python3 tools/rig_bake.py calamaro_3."""

import numpy as np

import rig_moves
import rig_squid
import rig_squid_blade
from rig_bat import clean_rim
from rig_core import Part, smooth_shape, step
from rig_dots import sweep
from rig_float import Float

NAME = "calamaro_3"
PICTURE = "calamaro_3"
BLOCK = 1.0
INK = (1, 7, 12)
INK_MAX = 0.085
INK_REACH = 6.5
SPUR = 7.0
CRUMBS = 6
FLOATS = True
LIGHT, SHADE, CREAM = (177, 205, 246), (98, 117, 160), (255, 241, 214)
WING, WING_LIGHT = (22, 25, 39), (41, 52, 84)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}

BONES = [
    ("body", None, (70, 205), (70, 225)),
    ("head", "body", (66, 218), (62, 180)),
    ("crest1", "head", (74, 168), (90, 140)), ("crest2", "head", (108, 174), (124, 148)),
    ("wing1", "head", (112, 200), (152, 186)), ("wing2", "wing1", (152, 186), (202, 162)), ("wing3", "wing2", (202, 162), (250, 125)),
    ("far1", "head", (34, 172), (32, 140)), ("far2", "far1", (32, 140), (33, 110)), ("far3", "far2", (33, 110), (35, 82)),
    ("lid_near", "head", (57.6, 205), (57.6, 217)), ("lid_low_near", "head", (57.6, 223.2), (57.6, 215)),
    ("lid_far", "head", (20.8, 199), (20.8, 209)), ("lid_low_far", "head", (20.8, 213), (20.8, 207)),
    ("mouth", "head", (34, 219), (34, 212)), ("show_gape", "head", (34, 218), (33, 230)),
    ("puff", "body", (100, 128), (50, 128)), ("slash", "body", (100, 128), (50, 128)),
    ("arm0", "body", (22, 222), (20, 242)), ("arm1", "body", (38, 230), (42, 247)),
    ("arm2", "body", (59, 224), (59, 240)), ("arm2b", "arm2", (59, 240), (69, 247)),
    ("arm3", "body", (70, 221), (80, 239)), ("arm3b", "arm3", (80, 239), (96, 238)), ("arm4", "body", (86, 221), (102, 230)),
]
TRUNK_BONES = ["head", "crest1", "crest2", "wing1", "wing2", "wing3"]
LEGS = []
LOOSE = [("wing2", 0.04, 170.0, 11.0), ("wing3", 0.10, 130.0, 9.0), ("far2", 0.04, 170.0, 11.0), ("far3", 0.10, 130.0, 9.0), ("crest1", 0.14, 180.0, 10.0), ("crest2", 0.14, 180.0, 10.0),
         ("arm0", 0.2, 150.0, 8.0), ("arm1", 0.2, 150.0, 8.0), ("arm2", 0.14, 150.0, 8.0), ("arm2b", 0.24, 130.0, 8.0), ("arm3", 0.14, 150.0, 8.0), ("arm3b", 0.24, 130.0, 8.0), ("arm4", 0.2, 150.0, 8.0)]

FAR_WING = [(0, 60), (45, 60), (66.4, 147), (62.6, 152), (60.6, 157.6), (54, 160.6), (44, 164.6), (38, 169), (33, 174.4), (30, 178), (24, 171), (18, 163), (13, 157.6), (9, 158), (0, 160)]
ARM0 = [(6, 224), (16.5, 221), (19, 221.6), (24, 224), (27.6, 227.4), (29.6, 230), (29.4, 234), (30.4, 242), (30.4, 250), (6, 250)]
ARM1 = [(30.4, 230.4), (36, 232.6), (44, 234.4), (49.6, 234.4), (51, 239), (50, 243.6), (47.6, 247.6), (43, 253), (30.4, 253), (30.4, 242), (30.4, 234)]
ARM2 = [(50, 234), (52.6, 230), (55.6, 226.4), (57.6, 225.6), (62.4, 226), (63, 228.6), (67, 227.6), (70, 230), (72, 236), (74, 243), (74, 256), (50.6, 256), (53, 247), (50.4, 243), (50.6, 238)]
ARM3 = [(57.6, 225.6), (62, 223.4), (70, 221), (76, 220.6), (80, 226), (82, 231), (87, 235.6), (92, 235.4), (96, 232.6), (101, 236), (101, 243), (92, 252), (80, 252), (74, 243), (72, 236), (70, 230), (67, 227.6), (63, 228.6), (62.4, 226)]
ARM4 = [(76, 220.6), (80, 223), (98, 223), (103.6, 223.4), (107.6, 226), (110, 229), (106, 235), (101, 236), (96, 232.6), (92, 235.4), (87, 235.6), (82, 231), (80, 226)]
TRUNK = [(0, 160), (9, 158), (13, 157.6), (18, 163), (24, 171), (30, 178), (33, 174.4), (38, 169), (44, 164.6), (54, 160.6), (60.6, 157.6), (62.6, 152), (66.4, 147), (66, 130), (100, 130), (140, 136), (256, 100), (256, 140), (160, 222), (106, 224), (98, 223), (80, 223), (76, 220.6),
         (70, 221), (62, 223.4), (57.6, 225.6), (55.6, 226.4), (52.6, 230), (49.4, 233.4), (44, 234.2), (36, 232.6), (29.6, 230), (24, 224), (19, 221.6), (14, 221), (0, 200)]
# Le due creste viola sopra gli occhi: una copia davanti alle palpebre, che cosi' ne escono da sotto.
BROW_NEAR = [(41, 214.6), (44, 206), (50, 198), (58, 190), (68, 183), (80, 177), (90, 172), (98, 171), (99.4, 174), (97, 180), (90, 189), (82, 199), (76, 203.4), (69, 205.8), (65, 206.6), (60, 208.4), (54, 210.6), (48, 212.6)]
BROW_FAR = [(9, 160), (12, 158.6), (15, 160), (24, 171), (29.6, 178), (30, 207), (26.6, 207), (23.4, 203.4), (20.4, 199.6), (17.4, 197.6), (13, 190), (9.4, 180)]
# I punti che possono toccare terra, ognuno col suo osso.
EDGE = [((9, 200), "head"), ((18, 218), "head"), ((34, 232), "head"), ((52, 230), "head"), ((90, 222), "head"), ((126, 221), "wing1"), ((160, 210), "wing1"), ((196, 194), "wing2"), ((226, 168), "wing2"), ((246, 142), "wing3"), ((252, 122), "wing3"), ((190, 146), "wing2"),
        ((90, 137), "crest1"), ((124, 144), "crest2"), ((6, 140), "far1"), ((12, 116), "far2"), ((22, 92), "far3"), ((35, 77), "far3"), ((46, 108), "far2"),
        ((20, 246), "arm0"), ((10, 234), "arm0"), ((40, 250), "arm1"), ((62, 254), "arm2b"), ((74, 244), "arm2b"), ((84, 249), "arm3b"), ((100, 240), "arm3b"), ((106, 232), "arm4")]


def build_parts(src):
    clean_rim(src, INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    own = lambda name, bones: new(name, bones).reach(keeps=True, grow=0.0, outlined=False)
    ink = src[..., :3].max(-1) < 0.3
    mouth = own("mouth", ["mouth"]).take_mask(src, ink & rig_squid.inside([(24.6, 215), (32, 215), (42.6, 220), (42.6, 223.4), (38, 223), (25, 218.4)]))
    wing_far = new("wing_far", ["far1", "far2", "far3", "head"]).reach(smooth_shape([(12, 150), (30, 140), (58, 140), (61, 150), (64, 164), (56, 182), (34, 188), (16, 176)]), shade=0.92, line=5.4).take(src, FAR_WING)
    arm0 = new("arm0", ["arm0", "body"]).reach(smooth_shape([(16, 212), (32, 214), (32, 226), (28, 236), (16, 230)]), shade=0.95, line=5.0).take(src, ARM0)
    arm1 = new("arm1", ["arm1", "body"]).reach(smooth_shape([(32, 220), (48, 222), (52, 234), (48, 240), (34, 238)]), shade=0.95, line=5.0).take(src, ARM1)
    arm4 = new("arm4", ["arm4", "body"]).reach(smooth_shape([(80, 212), (102, 212), (103, 226), (96, 236), (82, 234)]), shade=0.95, line=5.0).take(src, ARM4)
    arm2 = new("arm2", ["arm2", "arm2b", "body"]).reach(shade=1.0, line=5.0).take(src, ARM2)
    arm3 = new("arm3", ["arm3", "arm3b", "body"]).reach(shade=1.0, line=5.0).take(src, ARM3)
    trunk = new("trunk", TRUNK_BONES).reach(smooth_shape([(44, 214), (60, 212), (84, 212), (84, 218), (72, 222), (60, 225.4), (48, 227)]), shade=1.0, line=5.0)
    trunk.fill([(40, 208), (90, 208), (90, 240), (40, 240)], SHADE)
    rig_squid.only_inside(trunk).take_rest(src, TRUNK, [mouth, arm2, arm3])
    brows = []
    for side, spot in (("near", BROW_NEAR), ("far", BROW_FAR)):
        brows.append(Part(f"show_brow_{side}", TRUNK_BONES, 0.0, INK))
        brows[-1].under = src.copy()
        brows[-1].under[..., 3] *= rig_squid.inside(spot)
    lid = new("lid_near", ["lid_near"]).fill([(45, 212), (52, 209), (60, 206.6), (67.6, 204.6), (69.6, 209), (68.6, 216.8), (48, 216.8)], (134, 158, 206)).stroke([(47.6, 216), (54, 217.4), (61, 217.4), (68, 215.6)], 4.0)
    low = new("lid_low_near", ["lid_low_near"]).fill([(47.4, 214.6), (69, 214.6), (67.6, 219), (63.4, 222.4), (57, 223.6), (51, 221)], SHADE)
    lid_far = new("lid_far", ["lid_far"]).fill([(14.6, 198.4), (19, 199), (23, 204), (27, 207), (26, 209.6), (15.6, 209.6)], SHADE).stroke([(16, 209), (21, 210), (26, 209)], 3.6)
    low_far = new("lid_low_far", ["lid_low_far"]).fill([(15.6, 207.6), (26, 207.6), (25, 211.6), (21, 213), (17.6, 211.6)], SHADE)
    gape = new("show_gape", ["show_gape"]).fill([(25.6, 216), (32, 217.4), (42.4, 222), (41, 228.6), (34, 230), (27.4, 225)], (84, 26, 44), line=3.4)
    puff = rig_squid.crescent(new("show_puff", ["puff"]), 150, 128, 112, 32, 84)
    slash = rig_squid.crescent(new("show_slash", ["slash"]), 140, 128, 96, 24, 88)
    rims = [rig_squid.rim("show_rim_2", ["arm2", "arm2b", "body"], arm2, src, INK), rig_squid.rim("show_rim_3", ["arm3", "arm3b", "body"], arm3, src, INK)]
    parts = [slash] + rims + [wing_far, arm0, arm1, arm4, trunk, gape, mouth, low_far, lid_far, low, lid] + brows + [arm3, arm2, puff]
    sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.bones == TRUNK_BONES:
        s = (x - 112) * 0.87 + (200 - y) * 0.49
        high = step(186, 168, y)
        a = step(-16, 48, s) * step(94 + 37 * high, 132 + 18 * high, x)
        b, c = step(38, 104, s) * step(134, 164, x), step(90, 146, s)
        w.put("wing3", c).put("wing2", b - c).put("wing1", a - b)
        one = step(168, 146, y) * step(66, 74, x) * step(98, 94, x)
        two = step(172, 152, y) * step(96, 104, x) * (1 - a)
        w.put("crest1", one).put("crest2", two).put("head", 1 - a - one - two)
    elif part.name == "wing_far":
        a, b, c = step(172, 150, y), step(142, 122, y), step(112, 94, y)
        w.put("far3", c).put("far2", b - c).put("far1", a - b).put("head", 1 - a)
    else:
        first = part.bones[0]
        root = {"arm0": (22, 220, 21, 230), "arm1": (38, 230, 40, 238), "arm2": (58, 225, 59, 234), "arm3": (68, 222, 74, 230), "arm4": (84, 221, 94, 225)}[first]

        def along(k):
            ax, ay, bx, by = k
            dx, dy = bx - ax, by - ay
            return np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        a = along(root)
        if f"{first}b" in part.bones:
            b = along({"arm2": (59, 238, 64, 243), "arm3": (79, 236, 86, 239)}[first])
            a = np.maximum(a, b)
            w.put(first + "b", b).put(first, a - b).put("body", 1 - a)
        else:
            w.put(first, a).put("body", 1 - a)


def clips():
    made = rig_squid_blade.clips(Float(BONES, hip=(120, 205), shoulder=(40, 205), middle=(96, 190)))
    return rig_squid.over_ground(made, BONES, EDGE, {}, lying=8.0)
