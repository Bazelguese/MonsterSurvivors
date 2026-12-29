"""Ricetta del calamaro volante, stadio 2: il giovane aliante. Muso e ala vicina sono un pezzo solo che si piega come una manta; l'ala lontana
parte da dietro il muso. Quattro tentacolini appesi sotto. Si sforna con python3 tools/rig_bake.py calamaro_2."""

import numpy as np

import rig_moves
import rig_squid
import rig_squid_glider
from rig_bat import clean_rim
from rig_core import Part, ellipse, smooth_shape, step
from rig_dots import sweep
from rig_float import Float, off_ground

NAME = "calamaro_2"
PICTURE = "calamaro_2"
BLOCK = 1.0
INK = (3, 2, 4)
INK_REACH = 5.4
CRUMBS = 6
SPUR = 6.0
FLOATS = True
SKIN, CREAM, BELLY = (146, 174, 231), (254, 237, 212), (235, 223, 202)
DARK, MID, FIN = (39, 55, 105), (68, 92, 161), (84, 108, 188)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (80, 190), (80, 210)),
    ("head", "body", (80, 206), (80, 150)), ("crest", "head", (90, 128), (100, 96)),
    ("wing1", "head", (126, 162), (166, 134)), ("wing2", "wing1", (166, 134), (206, 106)), ("wing3", "wing2", (206, 106), (249, 74)),
    ("far1", "head", (38, 160), (26, 128)), ("far2", "far1", (26, 128), (18, 104)), ("far3", "far2", (18, 104), (14, 80)),
    ("ear_near", "head", (108, 128), (140, 121)), ("ear_far", "head", (60, 120), (44, 122)),
    ("eye_near", "head", (76.5, 171.4), (76.5, 156)), ("pupil_near", "eye_near", (75.5, 170), (75.5, 162)), ("lid_wide_near", "pupil_near", (76, 171.6), (76, 160)), ("lid_near", "eye_near", (76.5, 154.6), (76.5, 176)), ("lid_low_near", "eye_near", (76.5, 188), (76.5, 174)),
    ("eye_far", "head", (32.4, 172.6), (32.4, 158)), ("pupil_far", "eye_far", (33.4, 171.4), (33.4, 164)), ("lid_wide_far", "pupil_far", (33, 172), (33, 162)), ("lid_far", "eye_far", (33, 155.6), (33, 176)), ("lid_low_far", "eye_far", (32.6, 189.4), (32.6, 174)),
    ("mouth", "head", (50, 188.4), (50, 180)), ("puff", "body", (104, 150), (60, 150)),
    ("arm1", "body", (78, 210), (82, 231)), ("arm1b", "arm1", (82, 231), (72, 244)),
    ("arm2", "body", (94, 208), (104, 225)), ("arm2b", "arm2", (104, 225), (122, 224)),
    ("arm3", "body", (102, 206), (122, 210)), ("arm3b", "arm3", (122, 210), (137, 200)),
    ("arm0", "body", (63, 212), (58, 223)), ("arm0b", "arm0", (58, 223), (48, 218)),
]
LEGS = []
LOOSE = [("wing2", 0.05, 170.0, 10.0), ("wing3", 0.12, 130.0, 8.0), ("far2", 0.05, 170.0, 10.0), ("far3", 0.12, 130.0, 8.0), ("ear_near", 0.18, 180.0, 9.0), ("ear_far", 0.18, 180.0, 9.0), ("crest", 0.08, 160.0, 9.0),
         ("arm1", 0.16, 150.0, 8.0), ("arm1b", 0.26, 130.0, 8.0), ("arm2", 0.16, 150.0, 8.0), ("arm2b", 0.26, 130.0, 8.0), ("arm3", 0.16, 150.0, 8.0), ("arm3b", 0.26, 130.0, 8.0), ("arm0", 0.16, 150.0, 8.0), ("arm0b", 0.26, 130.0, 8.0)]

FAR_WING = [(0, 60), (30, 60), (41.4, 105), (38.6, 112), (36, 121), (36.6, 127), (39.4, 133.4), (36, 140), (31.6, 147), (28.6, 154), (25.6, 161), (22.6, 167), (21.2, 176), (21.4, 182), (23, 187), (28, 198), (0, 200)]
FAR_FIN = [(66.6, 109), (62.4, 112.4), (56, 119), (50, 125), (45, 130), (41, 135), (39.4, 133), (36.6, 127), (36, 121), (38.6, 112), (41.4, 105), (50, 100), (64, 100)]
FIN_NEAR = [(113.5, 108.4), (109, 113.6), (105.4, 117.6), (102.6, 122), (102.2, 128), (103.6, 133.4), (107, 137.4), (112, 140.6), (119, 141.4), (124, 141.4), (131, 139.6), (138, 136), (144, 131.6), (147.6, 126), (148, 120), (150.4, 112), (140, 106), (130, 101), (118, 101)]
EYE_FAR = [(33.6, 157), (37, 158), (39.6, 164), (40.8, 172), (39.6, 181), (37, 188), (31, 188.6), (27.4, 184), (25.2, 178), (25, 171), (26.4, 164), (29.6, 159)]
ARM0 = [(41, 215), (46, 213.4), (52, 214), (57, 213), (66, 213.6), (65.4, 222), (67, 228.6), (64.4, 231.6), (63, 236), (38, 236), (38, 214)]
ARM1 = [(66, 213.6), (65.4, 222), (67, 228.6), (64.4, 231.6), (60, 238), (60, 256), (90, 256), (93, 242), (92.4, 236), (90.6, 232), (88, 224), (84.4, 216), (80, 216), (78, 213.6)]
ARM2 = [(84.4, 216), (85, 212), (90, 209.6), (98, 209.4), (101, 213), (103.6, 219), (107, 223.6), (110, 224), (113.6, 221.4), (118, 219.4), (122.6, 218.8), (126.4, 222), (128, 232), (112, 242), (98, 241), (93.6, 235), (90.6, 232), (88, 224)]
ARM3 = [(98, 209.4), (103, 204), (110, 201), (118, 202), (125, 203.4), (130, 200), (132.4, 196), (136, 193), (146, 190), (148, 222), (126.4, 222), (122.6, 218.8), (118, 219.4), (113.6, 221.4), (110, 224), (107, 223.6), (103.6, 219), (101, 213)]
BODY = [(28, 198), (23, 187), (21.4, 182), (22.6, 167), (31.6, 147), (41, 135), (56, 119), (66.6, 109), (80, 90), (106, 90), (116, 110), (147, 122), (151, 106), (200, 90), (256, 60), (256, 100), (150, 189), (136, 193.4), (132.4, 196), (130, 200), (125, 203.4), (118, 202), (110, 201), (103, 204), (96, 207.4), (88, 210.4), (84.6, 213), (83.4, 216), (80, 216),
        (78, 213.6), (57, 213), (52, 214), (46, 213.4), (36, 212)]


# I punti che possono toccare terra, ognuno col suo osso.
EDGE = [((24, 184), "head"), ((46, 208), "head"), ((70, 214), "head"), ((104, 203), "head"), ((136, 193), "wing1"), ((160, 181), "wing1"), ((190, 158), "wing2"), ((222, 128), "wing2"), ((242, 100), "wing3"), ((251, 70), "wing3"), ((206, 92), "wing2"),
        ((100, 93), "crest"), ((130, 104), "ear_near"), ((52, 104), "ear_far"), ((4, 130), "far1"), ((10, 160), "far1"), ((6, 100), "far2"), ((14, 76), "far3"), ((36, 98), "far2"),
        ((78, 252), "arm1b"), ((64, 240), "arm1b"), ((108, 239), "arm2b"), ((124, 226), "arm2b"), ((142, 204), "arm3b"), ((126, 218), "arm3b"), ((46, 226), "arm0b"), ((56, 231), "arm0b")]


def build_parts(src):
    clean_rim(src, INK)
    # Briciole bianche del foglio rimaste fra l'ala e il ricciolo.
    pale = (src[..., :3].min(-1) > 0.16) & (np.ptp(src[..., :3], -1) < 0.16) & rig_squid.inside([(123, 201), (128, 193), (137, 191), (134, 196.4), (130.6, 201)])
    src[pale, :3] = np.array(INK) / 255.0
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    own = lambda name, bones: new(name, bones).reach(keeps=True, grow=0.0, outlined=False)
    dark = src[..., :3].max(-1) < 0.36
    dash_near = dark & rig_squid.inside([(64.6, 172), (66, 167), (74, 161), (85.6, 161.4), (86, 167.6), (79.6, 169), (79.6, 179), (70, 179), (69, 172)])
    dash_far = dark & rig_squid.inside([(29.4, 165), (37, 164), (37.4, 180), (31.6, 180), (29.4, 172)])
    clean = rig_squid.without_pupil(src, dash_near | dash_far)
    pupil, pupil_far = own("pupil_near", ["pupil_near"]).take_mask(src, dash_near), own("pupil_far", ["pupil_far"]).take_mask(src, dash_far)
    eye = own("eye_near", ["eye_near"]).take_mask(clean, rig_squid.disc(76.5, 171.4, 16.6))
    far = own("eye_far", ["eye_far"]).take_mask(clean, rig_squid.inside(EYE_FAR))
    for part, shape in ((eye, ellipse(76.5, 171.4, 15.6, 15.6)), (far, EYE_FAR)):
        part.under = clean.copy()
        part.under[..., 3] *= rig_squid.inside(shape)
    mouth = own("mouth", ["mouth"]).take_mask(src, dark & rig_squid.inside([(39, 184), (56, 184), (58, 181), (62, 181), (62, 188), (56, 194.6), (44, 194.6)]))
    fin = new("fin", ["ear_near"]).reach(shade=1.0).take(src, FIN_NEAR)
    fin_far = new("fin_far", ["ear_far"]).reach(smooth_shape([(50, 114), (62, 108), (74, 112), (74, 124), (60, 130), (46, 130)]), shade=0.95, line=4.6).fill([(40, 105), (80, 105), (80, 135), (40, 135)], FIN)
    rig_squid.only_inside(fin_far).take(src, FAR_FIN)
    arm0 = new("arm0", ["arm0", "arm0b", "body"]).reach(smooth_shape([(56, 206), (72, 206), (74, 216), (70, 224), (60, 226), (56, 216)]), shade=0.95, line=4.6, exact=True).take(src, ARM0)
    arm1 = new("arm1", ["arm1", "arm1b", "body"]).reach(smooth_shape([(70, 204), (84, 203), (88, 212), (84, 220), (70, 220)]), shade=1.0, line=4.6, exact=True).take(src, ARM1)
    arm2 = new("arm2", ["arm2", "arm2b", "body"]).reach(smooth_shape([(88, 202), (100, 198), (106, 208), (100, 216), (88, 216)]), shade=1.0, line=4.6, exact=True).take(src, ARM2)
    arm3 = new("arm3", ["arm3", "arm3b", "body"]).reach(smooth_shape([(94, 198), (112, 194), (122, 204), (112, 216), (98, 214), (92, 206)]), shade=0.95, line=4.6).take(src, ARM3)
    rig_squid.no_blot(arm3)
    wing_far = new("wing_far", ["far1", "far2", "far3", "head"]).reach(smooth_shape([(35, 103), (45.4, 112), (49, 121), (53, 131), (60, 150), (54, 172), (36, 184), (22, 180), (22, 150)]), shade=0.9, line=4.6).take(src, FAR_WING)
    body = new("trunk", ["head", "crest", "wing1", "wing2", "wing3"]).reach(smooth_shape([(98, 100), (108.6, 106), (110.6, 113), (112.6, 122), (117, 131), (125, 131), (134, 125), (141, 118.4), (150, 118), (162, 140), (122, 164), (96, 140)]), ellipse(76.5, 171.4, 18, 18), smooth_shape([(30, 156), (27, 166), (26, 176), (27, 185), (31, 192), (46, 190), (46, 158)]), shade=1.0, line=5.0)
    body.fill([(90, 96), (119, 96), (119, 170), (90, 170)], SKIN).fill([(119, 96), (170, 96), (170, 170), (119, 170)], DARK).fill([(119, 143), (134, 137), (150, 129), (165, 128), (165, 170), (119, 170)], MID)
    body.fill([(56, 150), (98, 150), (98, 174), (56, 174)], SKIN).fill([(56, 174), (98, 174), (98, 192), (56, 192)], BELLY).fill([(20, 150), (42, 150), (42, 174), (20, 174)], SKIN).fill([(20, 174), (42, 174), (42, 192), (20, 192)], BELLY)
    rig_squid.only_inside(body)
    body.take_rest(src, BODY, [eye, far, mouth, fin, pupil, pupil_far])
    # Le palpebre: sopra azzurre con la loro riga, sotto color pancia.
    lid = new("lid_near", ["lid_near"]).fill(rig_squid.cap(76.5, 171.4, 17.0, 17.4, 175.6), SKIN).stroke([(61.6, 174.4), (69, 175.6), (77, 176.2), (84, 175.6), (91.6, 174.2)], 4.0)
    low = new("lid_low_near", ["lid_low_near"]).fill(rig_squid.cup(76.5, 171.4, 17.2, 17.6, 173.6), BELLY)
    lid_far = new("lid_far", ["lid_far"]).fill([(25, 175), (25.4, 167), (28, 160), (32, 155.8), (37, 156.4), (40.4, 164), (41.4, 175)], SKIN).stroke([(26.6, 174), (33, 175.2), (39.6, 174)], 4.0)
    low_far = new("lid_low_far", ["lid_low_far"]).fill([(25, 173), (41.4, 173), (40.4, 182), (37.6, 189.4), (31, 189.6), (27, 184)], BELLY)
    wide = new("lid_wide_near", ["lid_wide_near"]).fill(ellipse(76, 171.6, 9.6, 11.0), INK)
    wide_far = new("lid_wide_far", ["lid_wide_far"]).fill(ellipse(33, 172, 4.8, 10.4), INK)
    puff = rig_squid.gust(new("show_puff", ["puff"]), 104, 150)
    rims = [rig_squid.rim("show_rim_body", ["head", "wing1", "wing2", "wing3"], body, src * rig_squid.inside([(30, 196), (60, 206), (100, 196), (128, 190), (134, 200), (110, 226), (60, 226), (36, 214)])[..., None], INK, 6.4), rig_squid.rim("show_rim_1", ["arm1", "arm1b", "body"], arm1, src, INK), rig_squid.rim("show_rim_2", ["arm2", "arm2b", "body"], arm2, src, INK)]
    parts = rims + [wing_far, arm0, arm3, arm1, arm2, fin_far, body, far, pupil_far, wide_far, low_far, lid_far, mouth, eye, pupil, wide, low, lid, fin, puff]
    sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name in ("trunk", "show_rim_body"):
        # Dal muso alla punta dell'ala: la carne si piega sempre di piu'.
        s = (x - 122) * 0.80 + (165 - y) * 0.59
        high = step(142, 120, y)
        a, b, c = step(-8, 30, s) * step(104 + 14 * high, 122 + 8 * high, x), step(48, 88, s) * step(130, 150, x), step(96, 132, s)
        w.put("wing3", c).put("wing2", b - c).put("wing1", a - b)
        top = step(132, 100, y) * (1 - a) if part.name == "trunk" else 0 * a
        if part.name == "trunk":
            w.put("crest", top)
        w.put("head", 1 - a - top)
    elif part.name == "wing_far":
        a, b, c = step(166, 140, y), step(130, 112, y), step(106, 90, y)
        w.put("far3", c).put("far2", b - c).put("far1", a - b).put("head", 1 - a)
    else:
        first, last = part.bones[0][0] if isinstance(part.bones[0], tuple) else part.bones[0], part.bones[1]
        root = {"arm0": (62, 208, 60, 217), "arm1": (78, 206, 79, 217), "arm2": (93, 204, 97, 213), "arm3": (100, 204, 108, 207)}[first]
        joint = {"arm0": (59, 221, 53, 224), "arm1": (82, 226, 80, 238), "arm2": (102, 222, 112, 228), "arm3": (118, 210, 128, 211)}[first]

        def along(k):
            ax, ay, bx, by = k
            dx, dy = bx - ax, by - ay
            return np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        a, b = along(root), along(joint)
        if first == "arm1":
            b = np.maximum(b, step(76, 71, x) * step(230, 234, y))
        a = np.maximum(a, b)
        w.put(last, b).put(first, a - b).put("body", 1 - a)


def clips():
    made = rig_squid_glider.clips(Float(BONES, hip=(110, 190), shoulder=(50, 190), middle=(88, 165)))
    return rig_squid.over_ground(made, BONES, EDGE, {}, lying=12.0)
