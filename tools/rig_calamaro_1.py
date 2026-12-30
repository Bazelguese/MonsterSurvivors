"""Ricetta del calamaro volante, stadio 1: il calamaretto in piedi sui riccioli. Il mantello e' una goccia molle con la punta che si piega,
due pinne tonde che sembrano orecchie, quattro tentacoli che si piegano come zampe. Si sforna con python3 tools/rig_bake.py calamaro_1."""

import numpy as np

import rig_moves
import rig_squid
import rig_squid_spring
from rig_bat import clean_rim
from rig_core import Part, ellipse, smooth_shape, spread, step
from rig_dots import sweep
from rig_four import Four

NAME = "calamaro_1"
PICTURE = "calamaro_1"
BLOCK = 1.0
INK = (2, 4, 16)
INK_REACH = 5.4
CRUMBS = 6
SKIN, SHADE, DEEP = (150, 199, 246), (82, 157, 212), (28, 98, 158)
CREAM, GREEN = (243, 238, 217), (145, 199, 182)
FIN, FIN_DARK = (92, 125, 208), (62, 104, 160)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (112, 170), (112, 200)),
    ("head", "body", (112, 170), (116, 92)),
    ("tip1", "head", (120, 84), (134, 42)), ("tip2", "tip1", (134, 42), (150, 8)),
    ("ear_near", "tip1", (170, 50), (196, 46)), ("ear_near2", "ear_near", (196, 46), (220, 46)),
    ("ear_far", "tip1", (92, 40), (76, 38)), ("ear_far2", "ear_far", (76, 38), (64, 42)),
    ("eye_near", "head", (115, 110.5), (115, 90)), ("pupil_near", "eye_near", (114.5, 110.2), (114.5, 100)), ("lid_wide_near", "pupil_near", (114.5, 110.2), (114.5, 96)), ("lid_near", "eye_near", (114.8, 86.6), (114.8, 118)), ("lid_low_near", "eye_near", (114.8, 134.4), (114.8, 116)),
    ("eye_far", "head", (54, 111), (54, 90)), ("pupil_far", "eye_far", (51, 110.6), (51, 100)), ("lid_wide_far", "pupil_far", (52.6, 110.6), (52.6, 98)), ("lid_far", "eye_far", (56, 87.4), (56, 116)), ("lid_low_far", "eye_far", (54, 134.6), (54, 114)),
    ("mouth", "head", (76.5, 133), (76.5, 124)),
    ("puff", "body", (104, 128), (60, 128)),
    ("fn1", "body", (88, 172), (86, 202)), ("fn2", "fn1", (86, 202), (88, 230)), ("fn3", "fn2", (88, 230), (64, 230)),
    ("hn1", "body", (134, 172), (136, 202)), ("hn2", "hn1", (136, 202), (142, 232)), ("hn3", "hn2", (142, 232), (166, 232)),
    ("ff1", "body", (72, 172), (68, 200)), ("ff2", "ff1", (68, 200), (62, 226)), ("ff3", "ff2", (62, 226), (42, 226)), ("curlf", "ff3", (43, 226), (46, 208)),
    ("hf1", "body", (156, 174), (160, 200)), ("hf2", "hf1", (160, 200), (166, 226)), ("hf3", "hf2", (166, 226), (192, 226)), ("curlb", "hf3", (193, 226), (188, 208)),
]
LEGS = [("fn1", "fn2", "fn3", 1), ("ff1", "ff2", "ff3", 1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("tip1", 0.10, 150.0, 8.0), ("tip2", 0.22, 110.0, 7.0), ("ear_near", 0.14, 190.0, 10.0), ("ear_near2", 0.22, 150.0, 9.0), ("ear_far", 0.14, 190.0, 10.0), ("ear_far2", 0.22, 150.0, 9.0), ("curlf", 0.2, 170.0, 10.0), ("curlb", 0.2, 170.0, 10.0)]

FIN_NEAR = [(175.4, 22.6), (173.4, 28), (166, 33), (160.4, 41), (159, 48), (160, 58), (163.5, 64.5), (170, 69.8), (180, 72.2), (186, 72.8), (192.4, 72.6), (206, 74), (228, 62), (228, 14), (176, 14)]
FIN_FAR = [(103, 21.5), (100.5, 26.5), (98, 30.5), (88, 38.5), (80, 47.5), (71, 56.5), (67.5, 59.5), (58, 62), (58, 14), (100, 14)]
EYE_FAR = [(38.4, 124), (38.4, 111), (40.5, 101), (46, 94), (50.6, 90.6), (55, 87.8), (60, 87.6), (63.6, 92), (65.6, 101), (65.4, 110), (63.4, 121), (60, 130), (56, 135.4), (51.4, 134), (47.6, 129.4), (42, 128)]
MOUTH = [(71.4, 127), (75, 126), (79.4, 131), (81, 137), (79, 139.6), (75.4, 137), (72.4, 131)]
FN = [(80.5, 169.5), (84, 166.4), (92, 165.6), (98, 166.2), (102.5, 169), (105.8, 174), (107, 178), (109, 188), (110.4, 196), (111, 205), (111, 221), (109.4, 231), (104, 243), (96, 256), (62, 256), (62.4, 243), (60, 238), (59.4, 225), (61, 218), (65, 212.8), (70, 211),
      (75, 212.4), (77.8, 215.4), (77.8, 219.6), (76.4, 221.4), (76.8, 223.8), (80, 223.8), (81, 220), (80.2, 213), (78, 207), (75, 201), (72.4, 195), (71.6, 187), (73, 180), (76, 174)]
HN = [(134, 258), (121, 243), (116.4, 234), (114.4, 226), (113.6, 218), (113.2, 205), (114, 196), (115.8, 188), (117, 178), (118.4, 173.6), (121.4, 169), (126, 165.8), (133, 165), (138.5, 166.6), (143, 170), (147, 176), (149.6, 182), (151, 190), (150.4, 197), (149, 203), (147, 209), (146.2, 215),
      (147.3, 221), (150, 224), (152, 222.4), (150.6, 218.6), (150.6, 214.4), (154, 211.8), (160, 211.2), (165, 214.4), (168.2, 221), (169.6, 230), (168.4, 238), (167, 242.6), (167, 256)]
MANTLE = [(30, 140), (52, 156), (64, 164), (70, 166.6), (77, 165.2), (80.5, 169.5), (84, 166.4), (107, 178), (111.6, 196), (112.6, 196), (117, 178), (138.5, 166.6), (143, 170), (149, 169.4), (158, 169.4), (164, 168.6), (176, 162), (206, 140), (206, 74), (192.4, 72.8), (186, 73), (178, 40), (176, 22), (176, 0), (100, 0), (30, 90)]
LEFT = [(26, 160), (112, 160), (112, 250), (26, 250)]
RIGHT = [(112, 160), (212, 160), (212, 250), (112, 250)]


# I punti che possono toccare terra: il bordo del mantello e delle pinne, ognuno col suo osso, e quelli dei riccioli.
EDGE = [((40, 112), "head"), ((46, 140), "head"), ((66, 164), "head"), ((52, 88), "head"), ((198, 110), "head"), ((190, 146), "head"), ((160, 168), "head"), ((192, 84), "head"), ((76, 56), "tip1"), ((184, 50), "tip1"), ((110, 20), "tip2"), ((150, 3), "tip2"), ((168, 18), "tip2"),
        ((222, 48), "ear_near2"), ((206, 72), "ear_near2"), ((196, 18), "ear_near"), ((62, 44), "ear_far2"), ((84, 18), "ear_far"), ((66, 58), "ear_far2")]
CURLS = {"fn": [(86, 250), (66, 243), (60, 226), (110, 236)], "ff": [(60, 243), (34, 226), (42, 206)], "hn": [(150, 253), (168, 240), (116, 236)], "hf": [(172, 242), (200, 226), (190, 206)]}


def build_parts(src):
    clean_rim(src, INK)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    own = lambda name, bones: new(name, bones).reach(keeps=True, grow=0.0, outlined=False)
    dark = src[..., :3].max(-1) < 0.42
    dash_near = dark & rig_squid.inside([(100, 106), (128.4, 106), (128.4, 114.4), (100, 114.4)])
    dash_far = dark & rig_squid.inside([(44.8, 107.4), (58.6, 107.4), (58.6, 114), (44.8, 114)])
    pupil_near, pupil_far = own("pupil_near", ["pupil_near"]).take_mask(src, dash_near), own("pupil_far", ["pupil_far"]).take_mask(src, dash_far)
    clean = rig_squid.without_pupil(src, dash_near | dash_far)
    eye = own("eye_near", ["eye_near"]).take_mask(clean, rig_squid.disc(114.6, 110.6, 23.4))
    far = own("eye_far", ["eye_far"]).take_mask(clean, rig_squid.inside(EYE_FAR))
    for part, shape in ((eye, ellipse(114.6, 110.6, 22, 22)), (far, EYE_FAR)):
        part.under = clean.copy()
        part.under[..., 3] *= rig_squid.inside(shape)
    mouth = own("mouth", ["mouth"]).take(src, MOUTH)
    fin = new("fin", ["ear_near", "ear_near2"]).reach(shade=1.0).take(src, FIN_NEAR)
    fin_far = new("fin_far", ["ear_far", "ear_far2"]).reach(smooth_shape([(70, 54), (84, 56), (104, 46), (112, 32), (100, 24), (84, 34)]), shade=0.95, line=4.6).fill([(58, 30), (116, 20), (116, 60), (58, 60)], FIN)
    rig_squid.only_inside(fin_far).take(src, FIN_FAR)
    fn = new("fn", ["fn1", "fn2", "fn3"]).reach(shade=1.0, exact=True).take(src, FN)
    rig_squid.no_blot(fn)
    hn = new("hn", ["hn1", "hn2", "hn3"]).reach(shade=1.0, exact=True).take(src, HN)
    rig_squid.no_blot(hn)
    mantle = new("mantle", ["head", "tip1", "tip2", "body"]).reach(smooth_shape([(58, 150), (69, 159.6), (84, 168), (98, 176), (106, 184), (112, 194), (118, 184), (128, 176), (142, 168), (156, 163.6), (167, 156), (112, 120)]), ellipse(115, 111, 25, 25), EYE_FAR,
                                                                  smooth_shape([(150, 30), (168.6, 24), (174, 35), (180.4, 49), (185.4, 65), (189.4, 80), (176, 92), (150, 70)]), shade=1.0, line=5.0)
    # Sotto gli occhi e sotto la pinna la pelle continua: azzurra, piu' scura sul bordo, crema in basso.
    mantle.fill([(30, 80), (140, 80), (140, 114.6), (30, 112.6)], SKIN).fill([(30, 112.6), (92, 113.4), (140, 118), (140, 140), (30, 140)], CREAM)
    mantle.fill([(148, 10), (200, 10), (200, 90), (148, 90)], SKIN).fill([(168, 22), (204, 22), (204, 94), (180, 94), (177, 80), (173, 62), (167, 44), (164, 32)], SHADE)
    rig_squid.only_inside(mantle)
    mantle.take_rest(src, MANTLE, [eye, far, mouth, fin, fn, hn, pupil_near, pupil_far])
    ff = new("ff", ["ff1", "ff2", "ff3", "curlf"]).reach(smooth_shape([(60, 176), (66, 166), (78, 164), (87, 172), (88, 190), (83, 206), (80, 220), (75, 232), (64, 238), (56, 234), (58, 220), (60, 200)]), shade=0.94, line=5.0)
    ff.fill([(56, 150), (100, 150), (100, 250), (56, 250)], (98, 168, 222)).fill([(56, 228), (100, 228), (100, 250), (56, 250)], SHADE)
    rig_squid.only_inside(ff)
    ff.take_rest(src, LEFT, [mantle, fn, hn])
    hf = new("hf", ["hf1", "hf2", "hf3", "curlb"]).reach(smooth_shape([(167, 180), (161, 168), (149, 165), (139, 173), (139, 190), (144, 206), (148, 220), (153, 232), (164, 238), (174, 234), (171, 220), (168, 200)]), shade=0.94, line=5.0)
    hf.fill([(130, 150), (176, 150), (176, 250), (130, 250)], (98, 168, 222)).fill([(130, 228), (176, 228), (176, 250), (130, 250)], SHADE)
    rig_squid.only_inside(hf)
    hf.take_rest(src, RIGHT, [mantle, fn, hn])
    # Le palpebre: quella di sopra e' azzurra e scende con la sua riga, quella di sotto e' crema e sale a incontrarla.
    lid = new("lid_near", ["lid_near"]).fill(rig_squid.cap(114.8, 110.6, 23.6, 24.0, 117.2), SKIN).stroke([(94, 115.6), (104, 117.0), (115, 117.6), (126, 117.0), (135.6, 115.6)], 4.0)
    low = new("lid_low_near", ["lid_low_near"]).fill(rig_squid.cup(114.8, 110.6, 24.0, 24.4, 114.6), CREAM)
    lid_far = new("lid_far", ["lid_far"]).fill([(45.4, 116), (45.6, 108), (47.6, 100), (51.6, 93.4), (56, 87.8), (62, 88), (65.6, 95), (66.6, 104), (65.6, 116)], SKIN).stroke([(46.6, 115), (54, 116), (64, 114.8)], 4.0)
    low_far = new("lid_low_far", ["lid_low_far"]).fill([(45.4, 113.6), (66, 113.6), (64.4, 122), (60.8, 130.6), (56.6, 135), (52, 131), (47.6, 124)], CREAM)
    wide = new("lid_wide_near", ["lid_wide_near"]).fill(ellipse(114.5, 110.6, 13.4, 14.6), INK)
    wide_far = new("lid_wide_far", ["lid_wide_far"]).fill(ellipse(52.6, 110.6, 6.2, 13.0), INK)
    puff = rig_squid.smoke_ring(new("show_puff", ["puff"]), 104, 128, 40, 62)
    rims = [rig_squid.rim("show_rim_f", ["fn1", "fn2", "fn3"], fn, clean, INK), rig_squid.rim("show_rim_h", ["hn1", "hn2", "hn3"], hn, clean, INK)]
    parts = rims + [ff, hf, fin_far, mantle, far, pupil_far, wide_far, low_far, lid_far, mouth, eye, pupil_near, wide, low, lid, fin, fn, hn, puff]
    sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "mantle":
        # La punta si piega a curva; la faccia resta intera.
        high, top = step(108, 56, y), step(64, 18, y)
        low = step(168, 186, y)
        w.put("tip2", top).put("tip1", high - top).put("body", low).put("head", 1 - high - low)
    elif part.name == "fin":
        far = step(180, 212, x)
        w.put("ear_near2", far).put("ear_near", 1 - far)
    elif part.name == "fin_far":
        far = step(86, 68, x)
        w.put("ear_far2", far).put("ear_far", 1 - far)
    else:
        # I tentacoli: in cima sono attaccati al corpo, il ricciolo in fondo resta com'e'.
        key = part.bones[0][:2]
        w.leg([f"{key}{k}" for k in (1, 2, 3)], -16.0, -2.0)
        if key in ("ff", "hf"):
            curl = step(222, 212, y) * (step(56, 48, x) if key == "ff" else step(176, 184, x))
            w.w *= (1 - curl)[:, None]
            w.put(part.bones[3], curl)
        # In cima sono carne del mantello: quelli dietro lo seguono, se no quando si china si vedrebbe la parte nascosta.
        top, own_ = step(188, 170, y), 1.0 if key in ("ff", "hf") else 0.4
        w.w *= (1 - top)[:, None]
        w.add("body", top * (1 - own_)).add("head", top * own_)


def clips():
    made = rig_squid_spring.clips(Four(BONES, middle=(116, 150)))
    return rig_squid.over_ground(made, BONES, EDGE, CURLS)
