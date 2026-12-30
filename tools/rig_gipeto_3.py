"""Ricetta del gipeto, stadio 3: il cavaliere d'ossa. Un avvoltoio massiccio: il teschio col becco aperto, la cresta di spine, le costole che
gli abbracciano il petto e le nocche dell'ala sono ossa, e ogni osso e' un pezzo rigido col suo osso. Sotto c'e' la carne: collo, petto,
piume. La mandibola e' un pezzo a parte e batte. Le fessure fra le penne dell'ala e della coda restano vuote come nel disegno.
Si sforna con python3 tools/rig_bake.py gipeto_3."""

import numpy as np

import rig_cut
import rig_dots
import rig_moves
import rig_vulture_knight
from rig_core import Part, poly_mask, smooth_shape, step
from rig_four import Four
from rig_vulture import feathers

NAME = "gipeto_3"
PICTURE = "gipeto_3"
BLOCK = 2.08
INK = (2, 2, 5)
INK_MAX = 0.05
INK_REACH = 5.0
SPUR = 8.0
CRUMBS = 6
CHAR, CHAR_DARK, SOOT = (71, 76, 86), (46, 48, 52), (23, 25, 28)
PINK, WINE, THROAT, TONGUE, BONE, LID = (211, 110, 146), (92, 24, 48), (168, 66, 104), (152, 42, 62), (208, 160, 128), (176, 88, 124)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

NEAR_FEATHERS = [("wna", (216, 92), (251, 156)), ("wnb", (204, 88), (240, 203)), ("wnc", (190, 92), (221, 213)), ("wnd", (180, 118), (187, 153)), ("wne", (166, 122), (176, 161)), ("wnf", (150, 128), (160, 165))]
FAR_FEATHERS = [("wfa", (52, 138), (43, 186)), ("wfb", (62, 142), (63, 204)), ("wfc", (72, 142), (73, 196))]
KNUCKLES = [("wk1", (142, 50), (152, 27)), ("wk2", (151, 42), (182, 36)), ("wk3", (155, 47), (191, 54)), ("wk4", (158, 56), (184, 62))]
CREST = [("crest1", (61, 52), (68, 37)), ("crest2", (70, 50), (84, 29)), ("crest3", (77, 56), (101, 30)), ("crest4", (83, 62), (121, 36)), ("crest5", (87, 68), (119, 47)), ("crest6", (84, 72), (124, 70))]
RIBS = [("rib1", (117, 112), (91, 135)), ("rib2", (121, 125), (92, 145)), ("rib3", (129, 136), (101, 154)), ("rib4", (136, 147), (113, 162)), ("side1", (67, 124), (75, 136)), ("side2", (67, 140), (78, 146)), ("side3", (74, 150), (85, 155)), ("side4", (81, 160), (88, 165))]
BONES = [
    ("body", None, (122, 180), (118, 152)),
    ("chest", "body", (116, 156), (100, 120)),
    ("neck", "chest", (98, 116), (86, 94)),
    ("neck2", "neck", (86, 94), (75, 74)),
    ("head", "neck2", (72, 72), (10, 98)),
    ("jaw", "head", (57, 87), (26, 102)),
    ("lid", "head", (61, 65), (61, 80)),
    ("wn1", "chest", (130, 114), (158, 96)), ("wn2", "wn1", (158, 96), (146, 50)), ("wn3", "wn2", (149, 50), (196, 98)),
    *[(name, "wn3" if name in ("wna", "wnb", "wnc") else "wn1", a, b) for name, a, b in NEAR_FEATHERS],
    *[(name, "wn2" if name == "wk1" else "wn3", a, b) for name, a, b in KNUCKLES],
    ("wf1", "chest", (72, 112), (61, 138)), *[(name, "wf1", a, b) for name, a, b in FAR_FEATHERS],
    *[(name, "head", a, b) for name, a, b in CREST], *[(name, "chest", a, b) for name, a, b in RIBS], ("spike", "chest", (114, 98), (136, 95)),
    ("tail1", "body", (152, 184), (186, 206)), ("tail2", "tail1", (186, 206), (220, 226)),
    ("hn1", "body", (136, 176), (145, 211)), ("hn2", "hn1", (145, 211), (148, 229)), ("hn3", "hn2", (148, 229), (152, 251)),
    ("hf1", "body", (102, 178), (108, 209)), ("hf2", "hf1", (108, 209), (99, 226)), ("hf3", "hf2", (99, 226), (62, 238)),
]
LEGS = [("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [(name, 0.1, 130.0, 11.0) for name, *_ in NEAR_FEATHERS + FAR_FEATHERS] + [(name, 0.12, 260.0 - 10 * k, 9.0) for k, (name, *_) in enumerate(CREST)] \
    + [(name, 0.06, 300.0 - 8 * k, 12.0) for k, (name, *_) in enumerate(RIBS + KNUCKLES)] + [("jaw", 0.08, 300.0, 11.0), ("tail1", 0.1, 160.0, 12.0), ("tail2", 0.14, 150.0, 11.0)]

SHAPES = {
    "crest1": [(58, 53), (59, 42), (64, 33), (71.6, 34), (71, 40), (67, 47), (65, 53)],
    "crest2": [(65, 52), (68, 45), (72, 39), (74, 34), (80, 26), (88, 26), (88, 32), (82, 36), (78, 41), (75, 46), (73.4, 52.6)],
    "crest3": [(73.4, 53), (75, 46), (79, 41), (84, 35), (90, 31), (97, 26), (106, 26), (105, 33), (98, 37), (91, 43), (85, 48), (80, 57), (76, 58)],
    "crest4": [(80, 66), (80, 55), (85, 47), (92, 42), (100, 36), (108, 30), (126, 32), (124, 40), (114, 42), (106, 46), (98, 51), (91, 58), (86.6, 66)],
    "crest5": [(84, 70), (86, 63), (91, 58), (98, 51), (106, 46), (112, 43), (124, 43), (122, 51), (110, 53), (103, 58), (97, 63), (93, 70)],
    # Le tre ossa piu' basse, contro il collo, sono un pezzo solo col nero che hanno in mezzo: separate diventavano puntini.
    "crest6": [(79, 66), (85, 69), (92, 70), (95, 65), (97, 61.6), (104, 57.6), (110, 53), (124, 51.6), (127, 62), (120, 66), (128, 70), (129, 79), (119, 80), (119, 86.4), (101, 86.4), (97, 80), (92, 77.6), (84, 80), (80, 76)],
    "spike": [(111, 90), (140, 90), (140, 99.6), (124, 99.8), (118, 101.6), (111, 101.6)],
    "wk1": [(131, 52), (131, 42), (137, 32), (146, 22), (161, 22), (160, 29.6), (154, 30), (150, 36), (148, 42), (147, 50)],
    "wk2": [(147, 43.4), (150, 36), (154, 29), (175, 26), (188, 33), (187, 41.4), (176, 40.4), (157, 40.6), (154, 43.6)],
    "wk3": [(154, 48), (154.4, 43), (158, 40.6), (180, 40.4), (194, 50), (193.4, 56), (187, 54), (180, 50), (156, 49.4)],
    "wk4": [(146.6, 44), (153.4, 44), (155, 49), (172, 49.6), (180, 54), (186, 61), (186, 65), (178, 63.4), (172, 60), (158, 60), (151, 58), (146.8, 51)],
    "rib1": [(87, 138), (87, 132), (97, 128), (106, 119), (111, 109), (121, 109), (121, 118), (115, 128), (107, 132), (97, 138)],
    "rib2": [(88, 148), (88, 142), (100, 140), (108, 136), (113, 131), (116, 127), (118, 121), (126, 121), (125.6, 131), (122, 132), (120, 141), (112, 144), (103, 148)],
    "rib3": [(99, 158), (99, 152), (112, 149), (119, 143), (121, 134), (127, 131), (132, 139), (131, 146), (126, 152), (118, 157)],
    "rib4": [(108, 166), (108, 160), (120, 157), (127, 151), (130, 144), (139, 143.6), (139, 153), (133, 161), (124, 165)],
    "side1": [(64, 122), (71, 121), (74, 130), (79, 136), (78, 139), (64, 139)],
    "side2": [(64, 139), (70, 139), (80, 143), (80, 149), (68, 149)],
    "side3": [(72, 149), (77.6, 149), (86, 152.4), (86, 158), (74, 158)],
    "side4": [(80, 158.6), (85, 159), (91, 163), (91, 168), (80, 168)],
}
JAW = [(20, 108), (20, 96), (33, 91), (40, 87), (50, 82.6), (56, 83), (55.4, 88), (49.6, 91), (50, 97), (46, 103)]
HEAD = [(0, 112), (0, 88), (34, 58), (52, 43), (58, 50), (66, 51), (74, 52), (78, 54), (77, 64), (74, 68), (69.6, 69), (69, 81), (68.6, 86), (62, 89), (57, 93.4), (50, 93), (49.6, 91), (56, 88), (56, 83), (48, 81.6), (38, 86), (24, 92)]
NAPE = [(68, 69), (76, 64), (81, 62), (112, 78), (113, 102), (112, 112), (106, 116), (99, 122), (90, 124), (88, 112), (82, 101), (81, 90), (76, 84), (66, 84.6)]
BODY_SIDE = [(111, 100), (120, 101), (137, 99), (146, 108), (147, 128), (143, 140), (152, 146), (153, 160), (150, 176), (138, 176), (136, 166), (116, 168), (111, 140)]
LEG = [(116, 169), (120, 165), (137, 162), (139, 174), (148, 177), (148, 163), (157, 162), (157, 184), (161, 191), (152.6, 192), (152.6, 201), (161, 208), (161, 216), (176, 226), (178, 256), (119, 256), (120, 240), (129.4, 228), (138, 224), (134, 214), (124, 220), (118.6, 199), (117.8, 188)]
LEG_FAR = [(83, 168), (94, 168), (99, 176), (110, 179), (112, 187), (117.8, 188), (118.6, 199), (118, 212), (112, 220), (130, 220), (129.4, 234), (100, 244), (54, 246), (54, 220), (88, 220), (96, 212), (82, 218), (84, 194), (74, 194), (80, 182)]
WING_FAR = [(34, 96), (50.6, 95), (62, 92), (70, 98), (76, 112), (74, 122), (66, 122), (64, 150), (72, 158), (80, 166), (82, 168), (80, 182), (74, 192), (76, 210), (34, 210)]
TAIL = [(152, 169), (159, 168), (242, 222), (242, 240), (190, 236), (152, 200)]


def give(giver, taker, where):
    """Passa un pezzo di disegno da una parte all'altra."""
    taker.take_mask(giver.real.copy(), where)
    giver.real[..., 3] *= ~where


def build_parts(src):
    new = lambda name, bones, line=4.0: Part(name, bones, BLOCK, INK).reach(line=line, grow=0.0)
    # L'osso basso spezzato della cresta, nel disegno: si ricuce l'asta e si tolgono i granelli chiari sul nero, cosi' ha il suo contorno.
    mend = Part("mend", [], BLOCK, INK).stroke([(92, 68), (97.6, 63.6), (105, 61)], 2.6, (188, 134, 100)).painted()
    y, x = np.mgrid[0:src.shape[0], 0:src.shape[1]] / 3.0
    grain = ((x > 105.6) & (x < 109.6) & (y > 62.4) & (y < 67)) | ((x > 108.4) & (x < 112) & (y > 75.6) & (y < 78.4)) | ((x > 97.6) & (x < 101.6) & (y > 77.6) & (y < 80.2)) | ((x > 96.6) & (x < 104) & (y > 64.4) & (y < 66.4)) | ((x > 101.6) & (x < 103.8) & (y > 61.8) & (y < 65))
    src[grain & (src[..., 3] > 0.9), :3] = np.array(INK) / 255.0
    src[mend[..., 3] > 0.5, :3] = mend[mend[..., 3] > 0.5, :3]
    r, g, b = src[..., 0].copy(), src[..., 1].copy(), src[..., 2].copy()
    top = np.maximum(np.maximum(r, g), b)
    flesh = (b > g + 0.03) & (r > 0.36) & (r - g > 0.25)
    plume = (np.abs(r - b) < 0.1) & (top > 0.06) & (top < 0.45) & (np.abs(r - g) < 0.05)
    wine = (r - g > 0.07) & (b > g + 0.02)
    area = lambda shape: poly_mask(shape) > 0.5
    bony = {}
    for name in SHAPES:
        bony[name] = new(name, [name], 3.4)
    head = new("head", ["head"])
    jaw = new("jaw", ["jaw"])
    jaw.fill(smooth_shape([(42, 90), (48, 82), (58, 78), (64, 84), (58, 92), (50, 95)]), TONGUE)
    nape = new("nape", ["head", "neck2", "neck", "chest"])
    nape.fill(smooth_shape([(56, 52), (66, 46), (76, 47), (86, 54), (94, 62), (100, 72), (106, 82), (98, 88), (84, 84), (70, 76), (60, 70)]), INK)
    body = new("body", ["body", "chest", "neck", "neck2", "head"])
    body.fill(smooth_shape([(52, 88), (58, 78), (70, 74), (84, 82), (98, 96), (112, 104), (124, 118), (128, 140), (136, 156), (132, 178), (104, 182), (84, 168), (76, 150), (70, 134), (68, 118), (62, 102)]), PINK)
    body.fill(smooth_shape([(108, 98), (124, 96), (138, 100), (146, 116), (144, 146), (152, 156), (150, 178), (140, 190), (112, 190), (92, 182), (92, 170), (112, 166), (126, 152), (118, 122)]), CHAR)
    # La gola sotto la mandibola, che si vede solo a collo teso: pelle con le sue pieghe.
    body.fill(smooth_shape([(50, 89), (56, 76), (70, 70), (81, 79), (78, 92), (67, 98), (58, 97)]), THROAT)
    for fold in ([(55, 80), (60, 85), (62, 92)], [(62, 75), (67, 82), (69, 91)], [(70, 73), (74, 81), (75, 89)]):
        body.stroke(fold, 2.4, WINE)
        body.stroke([(a + 2.6, b - 0.6) for a, b in fold], 1.8, PINK)
    wing_near = new("wing_near", ["wn1", "wn2", "wn3"] + [f[0] for f in NEAR_FEATHERS])
    wing_near.fill(smooth_shape([(108, 110), (122, 98), (146, 98), (156, 112), (154, 140), (144, 154), (128, 148), (114, 132)]), CHAR_DARK)
    wing_near.fill(smooth_shape([(136, 46), (150, 40), (168, 40), (188, 50), (190, 62), (170, 66), (150, 64), (138, 58)]), CHAR_DARK)
    wing_far = new("wing_far", ["wf1"] + [f[0] for f in FAR_FEATHERS])
    wing_far.fill(smooth_shape([(58, 96), (74, 94), (90, 106), (96, 128), (92, 150), (84, 162), (72, 160), (62, 140)]), SOOT)
    leg = new("leg_near", ["hn1", "hn2", "hn3"])
    leg.fill(smooth_shape([(116, 178), (118, 162), (134, 154), (152, 160), (158, 176), (152, 192), (126, 194)]), CHAR)
    leg_far = new("leg_far", ["hf1", "hf2", "hf3"])
    leg_far.fill(smooth_shape([(84, 178), (90, 162), (106, 158), (122, 166), (126, 184), (118, 198), (96, 196)]), CHAR)
    tail = new("tail", ["tail1", "tail2", "body"])
    tail.fill(smooth_shape([(136, 182), (144, 168), (158, 168), (168, 180), (166, 198), (150, 202), (138, 194)]), SOOT)
    bones = [(bony[n], area(SHAPES[n]) & ~flesh & ~plume) for n in SHAPES]
    rig_cut.share(src, [*bones, (head, HEAD), (jaw, JAW), (nape, area(NAPE) & ~flesh), (leg, LEG), (body, None), (leg_far, LEG_FAR), (wing_far, area(WING_FAR) & ~wine), (tail, TAIL), (wing_near, area([(118, 20), (256, 20), (256, 220), (204, 214), (196, 170), (152, 168), (118, 110)]) & ~area(BODY_SIDE))], INK_MAX, 5.4, crumb=5.0)
    lid = new("lid", ["lid"]).reach(outlined=False)
    lid.fill([(54, 76.6), (58, 73.6), (62, 70.6), (65.6, 66), (68, 66), (68, 72), (65, 77), (60, 78.6), (54, 78.6)], LID)
    lid.stroke([(54, 77), (59, 76.6), (64, 75), (68, 72.4)], 1.8, WINE)
    parts = [wing_near, *[bony[n] for n in ("wk4", "wk3", "wk2", "wk1")], tail, wing_far, leg_far, body, leg, *[bony[n] for n in ("side4", "side3", "side2", "side1", "rib4", "rib3", "rib2", "rib1", "spike")], nape, jaw,
             *[bony[n] for n in ("crest6", "crest5", "crest4", "crest3", "crest2", "crest1")], head, lid]
    # Il nero fra le tre ossa basse era diviso fra collo, busto e cresta: e' tutto loro.
    low = area(SHAPES["crest6"]) & ~plume
    for part in parts:
        if part.real is not None and part is not bony["crest6"]:
            give(part, bony["crest6"], low)
    y, x = np.mgrid[0:src.shape[0], 0:src.shape[1]] / 3.0
    give(body, bony["crest5"], (y < 66) & (x > 84) & (x < 130))
    rig_dots.sweep(src, parts)
    # Il perno d'acciaio della mandibola e' tutto del cranio: una scheggia restava sulla gola e si tirava.
    steel = (b > r + 0.03) & (top > 0.2) & (x > 48) & (x < 74) & (y > 77) & (y < 94) & ~((x > 69) & (x < 70) & (y > 79) & (y < 80.4))
    for part in (body, nape):
        give(part, head, steel)
    # Tre granelli rimasti al vicino sbagliato.
    give(tail, wing_near, (x > 213) & (x < 218.4) & (y > 204) & (y < 209))
    give(body, head, (x > 76) & (x < 81) & (y > 55) & (y < 65))
    return parts


def neck_line(w, x, y, rest=1.0):
    """Dalla testa al petto senza salti, uguale per la nuca e per la gola: dove si toccano si muovono insieme."""
    t = (np.minimum(x, 112) - 72) * 0.49 + (y - 72) * 0.87
    top, middle, low = step(14, 3, t), step(12, 30, t), step(30, 52, t)
    w.put("head", top * rest).put("neck2", (1 - top) * (1 - middle) * rest).put("neck", (1 - top) * middle * (1 - low) * rest).put("chest", (1 - top) * middle * low * rest)


def near_arm(x, y):
    """L'ala vicina: il braccio, l'avambraccio che sale al gomito d'osso, la mano da cui scendono le penne lunghe."""
    edge = np.interp(y, [40, 58, 80, 100, 130, 150], [146, 155, 168, 181, 191, 197])
    hand = step(-3, 4, x - edge)
    fore = (1 - hand) * step(112, 74, y)
    return {"wn3": hand, "wn2": fore, "wn1": 1 - hand - fore}


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "nape":
        neck_line(w, x, y)
    elif part.name == "body":
        down = step(148, 172, y)
        neck_line(w, x, y, 1 - down)
        w.put("body", down)
    elif part.name == "tail":
        out, tip = step(150, 166, x), step(182, 208, x)
        w.put("tail2", tip).put("tail1", out * (1 - tip)).put("body", 1 - out)
    elif part.name == "wing_near":
        feathers(w, x, y, NEAR_FEATHERS, near_arm)
    elif part.name == "wing_far":
        feathers(w, x, y, FAR_FEATHERS, lambda x, y: {"wf1": np.ones_like(x)})
    elif part.name.startswith("leg"):
        # Il piede intero e' piede, anche le dita dietro; la coscia arriva fino all'orlo delle piume.
        near = part.name == "leg_near"
        foot = step(224, 230, y) if near else np.maximum(step(222, 228, y), np.maximum(step(93, 88, x), step(110, 114, x)) * step(214, 219, y))
        thigh = (1 - foot) * step(218, 205, y)
        a, b, c = part.bones
        w.put(c, foot).put(a, thigh).put(b, 1 - foot - thigh)
    else:
        w.chain(part.bones, 3.0)


def clips():
    return rig_moves.softly(rig_vulture_knight.clips(Four(BONES, middle=(120, 178), shoulder=(110, 150)), BONES, LEGS, PICTURE), BONES, pronto=0.55)
