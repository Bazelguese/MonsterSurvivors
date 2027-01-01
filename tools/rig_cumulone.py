"""Ricetta di Cumulone (scoiattolo, stadio 3): vola con due ali di nuvola: sopra le stecche i cumuli, sotto la membrana coi lampi.
I cumuli hanno un osso per uno (si gonfiano) e i lampi sono pezzi a parte (si accendono). Si sforna con
python3 tools/rig_bake.py cumulone."""

import numpy as np

import rig_moves
import rig_squirrel_cloud
from rig_core import Part, ellipse, grid, poly_mask, segment_distance, smooth_shape, step
from rig_float import Float

NAME = "scoiattolo_3"
PICTURE = "scoiattolo_3"
BLOCK = 1.0
INK = (20, 18, 18)
INK_MAX = 0.1
INK_REACH = 5.0
SPUR = 6.0
TIDY = True
FLOATS = True
CRUMBS = 6
SKIN, SKIN_DARK = (92, 78, 80), (62, 52, 54)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

BONES = [
    ("body", None, (112, 192), (92, 164)),
    ("hips", "body", (112, 192), (130, 214)),
    ("head", "body", (90, 162), (58, 152)),
    ("hair", "head", (74, 130), (116, 104)),
    ("ear_near", "head", (88, 142), (96, 126)),
    ("lid", "head", (72, 139), (72, 157)),
    ("tail1", "hips", (138, 206), (164, 208)), ("tail2", "tail1", (164, 208), (179, 186)), ("tail3", "tail2", (179, 186), (184, 155)),
    ("arm1", "body", (102, 160), (134, 102)), ("arm2", "arm1", (134, 102), (190, 79)), ("arm3", "arm2", (190, 79), (250, 85)),
    ("puff1", "arm2", (150, 88), (150, 70)), ("puff2", "arm2", (182, 78), (180, 55)), ("puff3", "arm3", (220, 78), (220, 54)),
    ("armf1", "body", (60, 150), (28, 112)), ("armf2", "armf1", (28, 112), (6, 97)),
    ("pufa1", "armf1", (54, 112), (60, 73)), ("pufa2", "armf2", (24, 98), (25, 64)),
    ("zap1", "arm2", (182, 114), (182, 100)), ("zap2", "body", (148, 160), (148, 150)),
    ("web", "body", (128, 186), (178, 146)),
    ("ln1", "hips", (130, 206), (148, 227)), ("ln2", "ln1", (148, 227), (154, 250)),
    ("lf1", "hips", (94, 204), (95, 227)), ("lf2", "lf1", (95, 227), (96, 247)),
]
LEGS = []
LOOSE = [("ear_near", 0.2, 150.0, 10.0), ("hair", 0.25, 90.0, 7.0), ("ln2", 0.2, 90.0, 6.0), ("lf2", 0.2, 90.0, 6.0)]

HAIR = [(50, 117), (56, 117), (60, 112), (62, 104), (68, 98), (78, 89), (84, 97), (98, 92), (112, 84), (118, 85), (118, 94), (129, 94), (129, 104), (126, 106), (123, 118), (128, 118), (125.5, 125), (120.5, 132), (117.5, 138), (117, 143), (100, 149), (97, 140), (98, 128), (88, 128), (78, 131), (66, 138), (60, 145), (54, 138), (50, 126)]
HEAD = [(49, 139), (54, 138), (60, 145), (66, 138), (78, 131), (88, 128), (97, 128), (98, 142), (95, 152), (89, 160), (72, 169), (56, 172), (48, 167), (45, 158), (49, 150)]
EAR = [(83, 139), (87, 130), (97, 125), (99, 134), (95, 143), (88, 144)]
ARM = [(92, 160), (90, 153), (97, 149), (108, 147.5), (117, 144), (118.5, 136), (122, 127), (126, 118), (129.5, 111), (130.5, 104), (127, 101), (127, 95.5), (140, 94), (147, 97), (147, 103), (144.5, 110), (143, 116), (140.5, 121), (138.5, 128), (137.5, 134), (134, 141), (129, 149), (124.5, 154), (116, 159.5), (114.5, 164), (115.5, 169), (110, 171), (99, 172)]
WING = [(126, 98), (128, 84), (140, 70), (150, 66), (160, 70), (170, 54), (184, 50), (194, 58), (204, 62), (216, 51), (230, 54), (240, 66), (242, 77), (254, 84), (240, 92), (231, 98), (228, 108), (214, 112), (204, 122), (199, 130), (199, 142), (190, 150), (180, 152), (170, 161), (171, 170), (158, 180), (154, 194), (143, 202), (130, 188), (114, 173), (111, 160), (126, 150), (134, 140), (138, 125), (142, 108)]
SLIVER = [(119, 120), (124, 103), (134, 102), (133, 112), (126, 122)]
FAR_WING = [(0, 58), (62, 58), (100, 84), (100, 92), (84, 98), (78, 90), (66, 100), (60, 112), (52, 117), (50, 126), (54, 140), (49, 149), (34, 131), (20, 116), (8, 115), (0, 100)]
TAIL = [(168, 160), (172, 158), (180, 151), (188, 153), (189, 170), (191, 175), (189, 188), (182, 200), (182, 210), (170, 217), (155, 224), (145, 219), (141, 203), (150, 198), (158, 181), (168, 172)]
LEG = [(119, 206), (124, 192), (136, 197), (144, 209), (150, 220), (158, 226), (162, 240), (154, 254), (146, 246), (144, 232), (130, 231), (120, 219)]
FAR_LEG = [(82, 198), (90, 200), (99, 206), (106, 214), (104, 222), (110, 228), (104, 241), (96, 251), (90, 245), (91, 232), (83, 225), (79, 215)]


ARM_SIDE = [(110, 170), (108, 158), (120, 142), (128, 120), (134, 103), (143, 103), (141, 112), (136, 132), (130, 146), (118, 158)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    x, y = grid()
    # Tre ritagli dello sfondo rimasti nel disegno, fra il pelo e il braccio e sulla coda: li' c'e' aria.
    pale = src[..., 2] > 0.6
    for scrap in ([(118, 92), (129, 92), (129, 105), (118, 105)], SLIVER, [(174, 199), (181, 199), (181, 206), (174, 206)]):
        src[..., 3] *= ~((poly_mask(scrap) > 0.5) & pale)
    bolt = (src[..., 0] >= src[..., 2] - 0.02) & (src[..., 0] > 0.5)
    sky = lambda c: c[..., 2] > 0.75
    dark = lambda c: c[..., 2] < 0.5
    zap1 = new("zap1", ["zap1"]).reach(outlined=False, exact=True, grow=0.0, keeps=True)
    zap1.take_mask(src, (poly_mask([(166, 98), (200, 98), (200, 124), (166, 124)]) > 0.5) & bolt)
    zap2 = new("zap2", ["zap2"]).reach(outlined=False, exact=True, grow=0.0, keeps=True)
    zap2.take_mask(src, (poly_mask([(136, 148), (158, 148), (158, 170), (136, 170)]) > 0.5) & bolt)
    zaps = [zap1, zap2]
    far_wing = new("wing_far", ["armf1", "armf2", "pufa1", "pufa2", "body"]).reach(smooth_shape([(50, 132), (54, 112), (80, 90), (98, 96), (90, 130), (72, 156), (56, 154)]), like=lambda c: (c[..., 2] > 0.88) & (c[..., 2] - c[..., 0] > 0.1), shade=1.0, exact=True)
    beside = pale & ((poly_mask([(48, 106), (57, 106), (57.5, 118), (57, 128), (48, 130)]) > 0.5) | (poly_mask([(60, 101), (72, 84), (83, 84), (84, 96), (72, 100)]) > 0.5))
    far_wing.take_mask(src, ((poly_mask(FAR_WING) > 0.5) | beside) & ~((x > 50) & (y > 106) & (y < 128) & (src[..., 2] < 0.6)))      # le punte del ciuffo restano al pelo
    tail = new("tail", ["tail1", "tail2", "tail3"]).reach(smooth_shape([(128, 200), (140, 186), (160, 172), (176, 150), (186, 160), (178, 190), (158, 214), (138, 218)]), like=dark)
    tail.take(src, TAIL)
    lf = new("leg_far", ["lf1", "lf2"]).reach(smooth_shape([(86, 213), (90, 201), (99, 196), (107, 206), (104, 216), (94, 220)]), like=dark, outlined=False, grow=0.0)
    lf.take(src, FAR_LEG)
    ln = new("leg_near", ["ln1", "ln2"]).reach(smooth_shape([(118, 212), (120, 192), (134, 188), (146, 202), (148, 220), (132, 226)]), like=dark, outlined=False)
    ln.take(src, LEG)
    # Le briciole del braccio rimaste sull'orlo della nuvola diventano nuvola, se no quando si piega restano li'.
    crumbs = (src[..., 2] - src[..., 0] < 0.25) & (src[..., 2] > 0.4) & (src[..., 2] < 0.9) & (y > 104) & (poly_mask(ARM_SIDE) > 0.5)
    src[crumbs, :3] = (0.6, 0.74, 0.95)
    arm = new("arm", ["arm1", "arm2"]).reach(smooth_shape([(94, 170), (94, 154), (110, 148), (116, 162), (106, 174)]), smooth_shape([(98, 156), (106, 142), (118, 136), (124, 122), (131, 120), (128, 138), (116, 152)]), like=dark, outlined=False, exact=True, grow=0.0)
    # Il braccio col suo filo nero intero: alla nuvola dietro resta solo il celeste, se no il filo resterebbe li'.
    arm.stroke([(97, 147.4), (107, 145.8), (114.6, 142.6), (116.8, 135), (120.2, 126.6), (124.4, 117.6), (127.6, 111)], 3.6)      # sopra, dove il pelo lo copre, il filo va rifatto
    arm.take_mask(src, (poly_mask(ARM) > 0.5) & (src[..., 2] < 0.6))
    wing = new("wing_near", ["arm1", "arm2", "arm3", "puff1", "puff2", "puff3", "web", "body", "hips"]).reach(smooth_shape([(117, 172), (121, 160), (133, 147), (138, 133), (142, 119), (145, 107), (154, 98), (148, 150), (140, 194), (124, 184)]), like=sky, shade=1.0, outlined=False)
    wing.take_mask(src, (poly_mask(WING) > 0.5) & ~zap1.real[..., 3].astype(bool) & ~zap2.real[..., 3].astype(bool))
    ear = new("ear_near", ["ear_near"]).reach(like=dark)
    ear.take(src, EAR)
    head = new("head", ["head"]).reach(smooth_shape([(54, 146), (58, 126), (76, 116), (98, 124), (102, 142), (92, 156), (70, 150)]), like=dark)
    head.take(src, HEAD)
    hair = new("hair", ["hair"]).reach(smooth_shape([(80, 138), (86, 124), (100, 122), (102, 136), (94, 146)]), like=dark, ink_reach=8.0)
    hair.take_mask(src, (poly_mask(HAIR) > 0.5) & ~(pale & ((y < 106) | (x < 59.5))))
    body = new("body", ["body", "hips"]).reach(smooth_shape([(72, 172), (76, 154), (92, 146), (112, 152), (120, 176), (142, 200), (146, 218), (124, 222), (100, 214), (82, 196)]), like=dark)
    body.take_rest(src, [(62, 178), (66, 170), (88, 162), (110, 158), (114, 172), (130, 188), (143, 202), (147, 222), (120, 224), (104, 219), (84, 201), (68, 188)], zaps + [far_wing, tail, lf, ln, arm, wing, ear, head, hair])
    lid = new("lid", ["lid"])
    lid.fill(ellipse(72, 148.5, 8.6, 9.0), SKIN)
    lid.fill(ellipse(72, 151.5, 7.8, 5.8), SKIN_DARK)
    lid.stroke([(72 + 7.2 * a, 148.5 + 9.0 * (0.5 - 0.12 * a * a) + 1.2 * a) for a in (-1, -0.6, -0.2, 0.2, 0.6, 1)], 2.6)
    return [far_wing, tail, wing] + zaps + [lf, body, ln, arm, head, lid, hair, ear]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "wing_near":
        # Sopra la stecca i cumuli, sotto la membrana: vicino al fianco ferma col corpo, vicino alla stecca con lei.
        spar = np.interp(x, [126, 140, 164, 190, 215, 254], [100, 99, 86, 78, 78, 85])
        side = np.interp(y, [100, 150, 172, 188, 204], [126, 116, 114, 129, 143])
        up = step(spar - 1, spar - 9, y)
        drop, away = np.maximum(y - spar, 0), np.maximum(x - side, 0)
        free = np.clip(away / (away + 0.62 * drop + 1e-3), 0, 1)
        free = np.where(y < spar + 4, 1.0, free)
        # Accanto al braccio il telo e' cucito al braccio: quando le ali cedono non resta su da solo sopra la spalla.
        free = np.maximum(free, np.where(y >= spar + 4, step(26, 10, segment_distance(np.stack([x, y], 1), (106, 158), (134, 104))) * step(168, 156, y), 0.0))
        third, second = step(178, 202, x), step(130, 148, x)
        puffs = {"puff1": step(166, 158, x), "puff2": step(158, 166, x) * step(208, 200, x), "puff3": step(200, 208, x)}
        for name, much in puffs.items():
            w.put(name, up * much)
        rest = (1 - up) * free
        w.put("arm3", rest * third).put("arm2", rest * (1 - third) * second).put("arm1", rest * (1 - third) * (1 - second))
        # Cio' che non segue la stecca: l'orlo resta cucito al fianco, il resto e' un telo che puo' cedere da solo (web).
        low, loose = step(168, 196, y), step(4, 22, away)
        held = (1 - up) * (1 - free)
        w.put("web", held * loose).put("hips", held * (1 - loose) * low).put("body", held * (1 - loose) * (1 - low))
    elif part.name == "wing_far":
        # La stecca di la' e' il bordo di sotto; il resto e' tutto nuvola.
        spar = np.interp(x, [4, 28, 54], [97, 112, 146])
        up = step(spar - 4, spar - 26, y)
        out = step(44, 22, x)
        stay = step(70, 96, x) * step(120, 96, y) + step(48, 64, x) * step(100, 128, y)
        stay = np.clip(stay, 0, 1)
        w.put("body", stay)
        w.put("pufa2", (1 - stay) * up * out).put("pufa1", (1 - stay) * up * (1 - out))
        w.put("armf2", (1 - stay) * (1 - up) * step(34, 22, x)).put("armf1", (1 - stay) * (1 - up) * (1 - step(34, 22, x)))
    elif part.name == "body":
        low = step(182, 206, y)
        w.put("hips", low).put("body", 1 - low)
    elif part.name == "tail":
        w.chain(part.bones, 8.0)
    else:
        w.chain(part.bones, 5.0)


def clips():
    return rig_squirrel_cloud.clips(Float(BONES, (128, 206), (100, 160), (108, 170), whip=[0.25, 0.35, 0.4]), BONES, PICTURE)
