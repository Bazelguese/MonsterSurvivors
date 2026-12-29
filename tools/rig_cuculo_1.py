"""Ricetta del cuculo, stadio 1: un pulcino enorme che e' quasi solo becco, spalancato con la gola in vista. Il becco si chiude davvero:
la testa scende, la mascella sale, e la gola fra loro si schiaccia come un mantice.
Si sforna con python3 tools/rig_bake.py cuculo_1."""

import numpy as np

import rig_cuckoo_brat
import rig_dots
import rig_moves
from rig_core import Part, cut, ellipse, moved, near_to, poly_mask, smooth_shape, step
from rig_float import lay_down, off_ground
from rig_four import Four

NAME = "cuculo_1"
PICTURE = "cuculo_1"
BLOCK = 1.0
INK = (4, 7, 6)
MAROON = (76, 34, 52)
PINK = (213, 159, 186)
DUSK = (172, 99, 133)
ROLES = rig_moves.ROLES

BONES = [
    ("body", None, (122, 246), (122, 170)),
    ("hips", "body", (150, 214), (190, 200)),
    ("chest", "body", (122, 190), (112, 150)),
    ("head", "chest", (124, 140), (112, 30)),
    ("beak", "head", (88, 40), (6, 24)),
    ("jaw", "chest", (97, 146), (26, 174)),
    ("tongue", "jaw", (60, 160), (62, 90)),
    ("crest", "head", (128, 38), (166, 50)),
    ("pupil", "head", (108.5, 39.5), (108.5, 45)),
    ("lid_near", "head", (109, 27), (109, 52)),
    ("stub", "chest", (150, 134), (216, 130)),
    ("stubfar", "chest", (130, 136), (196, 134)),
    ("tail1", "hips", (208, 196), (228, 184)),
    ("tail2", "tail1", (228, 184), (250, 168)),
    ("hn1", "hips", (172, 192), (162, 218)),
    ("hn2", "hn1", (162, 218), (164, 237)),
    ("hn3", "hn2", (164, 237), (136, 246)),
    ("hf1", "hips", (100, 188), (74, 204)),
    ("hf2", "hf1", (74, 204), (88, 227)),
    ("hf3", "hf2", (88, 227), (56, 238)),
]
LEGS = [("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("crest", 0.2, 170.0, 11.0), ("stub", 0.25, 190.0, 12.0), ("stubfar", 0.25, 190.0, 12.0), ("tail1", 0.05, 170.0, 14.0), ("tail2", 0.08, 150.0, 13.0), ("tongue", 0.25, 220.0, 11.0)]

BEAK = [(2, 28.5), (2, 20), (5, 16), (12, 11), (20, 8), (27, 6), (44, 6), (54, 7.5), (61, 9), (66, 10.5), (72, 12.3), (77.3, 12.5), (77.3, 17), (81.5, 19.3), (84.3, 23), (87.5, 27.5), (88.7, 30.3), (91.2, 30.3), (91.6, 39), (93.2, 39), (93.3, 46), (94.3, 46), (94.4, 52), (96.1, 52), (96.1, 61.2),
        (92, 60.8), (90, 57), (87, 54.5), (82.5, 54.5), (80.5, 58), (77, 61.5), (75, 63.7), (70, 64.7), (70, 60.7), (68.2, 60.7), (68.2, 55.7), (70, 55), (71.7, 50), (73.5, 47.3), (76, 46), (76, 44.6), (73, 43), (70, 45), (66, 43), (62, 40.6), (56, 37), (50, 33.7), (45, 30.6), (40, 27.8), (35, 25.4), (27, 24.2), (20, 24.6), (15.6, 23.4), (13, 26.4), (10.5, 28.5)]
MOUTH = [(10.5, 26), (15, 22), (40, 22), (70, 36), (78, 44), (82, 52), (92, 56), (96.2, 61.4), (96.4, 70), (98.8, 70), (99.2, 80), (100.6, 85), (101.6, 91), (102, 95), (102, 132), (90, 150), (72, 164), (50, 172), (33.4, 166.4), (30.4, 162), (30.4, 154), (24, 150), (22, 134), (34, 130), (36, 120), (38.5, 118), (38.5, 60), (28, 61), (24, 56), (24, 45), (27, 40), (18, 30), (13, 28.4)]
TONGUE = [(83.7, 75.6), (70, 75.8), (65, 77.4), (60, 79.6), (55, 84.4), (50.4, 90), (47.6, 95), (46.8, 101), (44.4, 104), (43, 109.6), (43, 117), (40.4, 121.6), (40, 127), (39.3, 130), (39.3, 136), (43, 137), (41, 141), (37.6, 144), (35.4, 148), (34, 150.4), (34, 163.4), (37, 166.4), (41, 169), (50, 169), (57, 166.4), (63, 164.2), (66, 161), (69.4, 158), (69.4, 152), (66.4, 149), (66, 138.6), (77, 139.6), (81.5, 141), (83, 136), (85.5, 125), (85.3, 97), (83.8, 88)]
FLAP = [(83, 57), (88.4, 57), (92, 61), (96, 61.4), (96.4, 70), (98.8, 70), (99.2, 80), (100.6, 85), (101.6, 91), (102.3, 95), (102.3, 143), (91.5, 143), (89, 145.6), (82, 145.6), (80, 142.5), (81, 137), (83, 136), (83.4, 126), (85.5, 125), (85.3, 97), (83.7, 88), (83.4, 77), (85, 76), (84, 68), (82.4, 60)]
JAW = [(66, 149), (66, 138.4), (73.2, 138), (73.4, 139.5), (78, 139.5), (80, 142.5), (82, 145.6), (89, 145.6), (91.5, 143), (102.2, 143), (102.2, 151.4), (99.6, 151.8), (99.6, 155), (96, 158.8), (92, 162.4), (87, 166), (80, 170.4), (74, 174), (68, 176), (62, 178.6), (55, 180.4), (51, 182.6), (36, 182.6), (30.8, 181.6), (30.8, 180), (26, 179), (21.4, 175.4), (21.4, 169.6), (26, 165), (30.4, 161.4), (33.4, 164.4), (36, 165.8), (41, 169), (50, 169), (57, 166.6), (63, 164.2), (66.4, 161), (69.4, 158), (69.4, 152)]
HEAD = [(73, 12.4), (76, 8), (102, 8), (109, 11), (116, 15), (121, 18.6), (124.2, 22), (124, 24.8), (127.2, 25), (127.2, 28), (129.6, 28), (129.6, 31), (131.2, 31), (131.2, 33.6), (133.6, 33.6), (133.6, 37), (136.6, 37), (136.6, 41), (138, 42.6), (138, 47), (139.4, 51), (142, 51.4), (142, 58), (143.4, 58), (143.4, 62.4), (145.6, 63), (145.8, 86), (147.4, 86), (147.4, 91), (149, 91), (149, 100.4), (145.6, 100.8), (145.6, 108.4), (146, 130), (138, 150), (131, 160), (128, 168), (131, 172.6), (120, 172.8), (117.4, 172), (118.4, 180), (120, 184), (119.4, 191), (116, 194.4), (110, 194), (104, 191.6), (100, 189.6), (99, 196), (97, 204), (94, 207), (89, 207), (85, 202.6), (82.4, 200), (80, 205), (77, 207), (74, 206), (72.6, 208), (70, 211), (66, 213), (62, 212), (60, 208), (58.6, 200), (54, 200), (52, 202.4), (47, 202), (46.6, 180), (60, 160), (90, 140), (90, 60), (78, 30)]
STUB = [(133.4, 136.6), (132.6, 128), (134.2, 121), (135.6, 117.6), (140, 113.6), (142, 111.4), (147, 110.6), (151, 108.6), (155.4, 109), (158, 111), (160.6, 108), (161, 107), (191, 107), (198, 108.4), (202, 111.4), (202, 116), (199.6, 119), (206, 118.6), (214, 122), (220, 126), (223, 129), (223, 133), (219, 136.6), (214.4, 139), (214.4, 149), (212.4, 154), (209, 153), (206, 156.6), (202.6, 162), (198, 166.6), (192, 171.4), (186, 174.8), (180, 177.2), (167, 177.2), (160, 176.2), (152, 174.2), (145, 172.4), (140, 167.6), (136, 161.4), (132.4, 155.4), (131, 147), (129.8, 142), (130.4, 136.6)]
THIGH = [(138, 180), (141, 177), (146, 174.6), (152, 175.6), (154, 177.6), (162, 177.6), (163, 182.6), (184.4, 182.6), (185, 180), (195, 180), (195.4, 176.6), (198.6, 177), (199, 181), (201.2, 182), (201.2, 189), (203, 193.4), (205.2, 194), (205.6, 200), (207.4, 204), (208.4, 211), (209.4, 216.4), (211.4, 218), (210.6, 226), (207, 231), (204, 234), (207, 235), (209, 240), (209, 246), (197, 247), (183, 248), (176, 250), (170, 251), (161, 256), (146, 256), (146, 252), (135, 253), (133, 249), (126, 249), (126, 239), (129.6, 234), (133, 233.4), (131, 229), (128.6, 221), (125.6, 214), (125.2, 201), (127, 195), (127.6, 191), (131, 191), (132, 189), (135, 184)]
LEG_FAR = [(48, 199), (52, 202), (59, 200), (60, 208), (63, 212), (68, 213), (71.6, 208), (76.4, 215), (81, 219.6), (90, 222.6), (95, 225.6), (101, 228.6), (113, 231.6), (113, 236), (100, 238), (90, 241), (80, 243.4), (70, 247), (62, 247), (43, 244), (42, 229), (54, 218), (50, 212)]
CREST = [(121, 23), (124, 20), (142, 21), (160, 33), (173, 48), (172, 56), (156, 55), (157, 74), (148, 73), (145.4, 69), (141, 62), (136, 46), (128, 32)]
HEEL = [(190, 233), (207, 231.4), (212, 238), (211, 248), (190, 249)]
TAIL = [(213.4, 159), (217, 152), (228, 145), (234, 148), (235, 154), (252, 149), (254, 170), (255, 180), (248, 200), (230, 216), (214, 222), (212.6, 218), (215, 213), (217.4, 208.6), (219.4, 204), (221, 196), (221, 184), (219, 175), (218.6, 169), (216, 163.4)]

# La gola: dove finisce il becco di sopra e dove comincia quello di sotto.
TOP = np.array([(0, 24), (18, 23), (27, 24), (40, 27), (50, 33), (62, 40), (70, 45), (84, 56), (96, 61), (104, 64)], float)
BOTTOM = np.array([(20, 166), (33, 165), (41, 168), (50, 169), (57, 167), (66, 160), (72, 148), (80, 143), (90, 144), (97, 147), (104, 148)], float)


def clean_rim(src):
    """Il filo chiaro di sfondo rimasto sul bordo diventa contorno, se no in movimento si vede un puntinio bianco."""
    whole = src[..., 3] > 0.05
    rgb = src[..., :3]
    pale = whole & near_to(~whole, 1.7) & (rgb.max(-1) - rgb.min(-1) < 0.12) & (rgb.max(-1) > 0.12)
    src[pale, :3] = np.array(INK) / 255.0


def build_parts(src):
    clean_rim(src)
    own = {"keeps": True, "grow": 5.0, "line": 3.4}
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    tail = new("tail", ["tail1", "tail2"]).reach(outlined=False, **own).take(src, TAIL).fill(ellipse(213, 189, 13, 21), DUSK)
    leg_far = new("leg_far", ["hf1", "hf2", "hf3"]).reach(outlined=True, **own).fill(smooth_shape([(56, 206), (64, 184), (88, 172), (112, 184), (116, 214), (108, 230), (84, 226)]), (138, 72, 98)).take(src, LEG_FAR)
    crest = new("crest", ["crest"]).reach(**own).take(src, CREST).fill(smooth_shape([(126, 27), (138, 32), (146, 46), (144, 60), (132, 56), (120, 40)]), DUSK)
    # Il dito dietro sta dietro al corpo: quando si siede ci finisce sotto.
    heel = new("heel", ["hn3"]).reach(keeps=True, grow=0.0).take(src, HEEL).fill(ellipse(198, 226, 9, 9), (134, 66, 94))
    wing_far = new("wing_far", ["stubfar"])
    wing_far.under = moved(cut(src, STUB), -19, 3, (0.80, 0.76, 0.78))
    # Lungo il becco e la guancia resta un filo scuro del bordo vicino: sulla testa diventa pelle.
    skin = src.copy()
    seam = poly_mask([(75, 14), (81, 14), (96, 32), (102, 60), (106, 100), (106, 140), (92, 140), (92, 62), (84, 34)]).astype(bool) & (src[..., :3].max(-1) < 0.72) & (src[..., 3] > 0.05)
    skin[seam, :3] = np.array(PINK) / 255.0
    head = new("head", ["head", "chest"]).reach(outlined=False, **own).take(skin, HEAD)
    head.fill(smooth_shape([(130, 100), (147, 104), (153, 130), (147, 156), (128, 166), (116, 150)]), PINK)
    head.fill(smooth_shape([(94, 60), (90, 100), (88, 130), (72, 164), (52, 176), (62, 184), (100, 176), (112, 120)]), DUSK)
    head.fill(smooth_shape([(90, 60), (92, 100), (94, 130), (96, 158), (106, 160), (112, 120), (104, 50)]), PINK)
    head.fill(smooth_shape([(84, 9), (66, 14), (57, 28), (62, 44), (84, 62), (100, 60), (100, 20)]), PINK)
    # Il bianco sotto la pupilla.
    head.fill(ellipse(108.5, 39.6, 5, 5), (247, 240, 250))
    mouth = new("mouth", ["beak", "jaw"]).reach(outlined=False, keeps=True, grow=2.0).take(src, MOUTH)
    mouth.fill(smooth_shape([(46, 80), (70, 66), (98, 62), (101, 100), (99, 134), (80, 150), (60, 170), (36, 166), (42, 120)]), (46, 12, 28))
    mouth.fill(smooth_shape([(50, 34), (62, 38), (78, 46), (92, 58), (98, 66), (96, 80), (70, 80), (60, 60)]), (46, 12, 28))
    tongue = new("tongue", ["tongue", "beak", "jaw"]).reach(outlined=False, keeps=True, grow=3.0, shade=1.0).take(src, TONGUE)
    flap = new("flap", ["beak", "jaw"]).reach(keeps=True, grow=3.0).take(src, FLAP)
    jaw = new("jaw", ["jaw"]).reach(keeps=True, grow=3.0).take(src, JAW)
    beak = new("beak", ["beak"]).reach(keeps=True, grow=0.0).take(src, BEAK)
    pupil = new("pupil", ["pupil"]).reach(keeps=True, grow=0.0).take(src, [(105.8, 36), (111.6, 36), (111.6, 43.2), (107, 43.2), (107, 41.8), (105.8, 41.8)])
    thigh = new("thigh", ["hn1", "hn2", "hn3"]).reach(outlined=False, keeps=True, grow=0.0).take_rest(src, THIGH, [heel])
    wing = new("wing", ["stub"]).reach(**own).take(src, STUB)
    body = new("body", ["body", "chest", "hips"])
    body.reach(**own)
    body.fill(smooth_shape([(56, 190), (64, 150), (92, 112), (128, 101), (160, 105), (192, 116), (211, 142), (221, 180), (218, 214), (200, 230), (150, 232), (98, 231), (66, 215)]), DUSK)
    body.fill(smooth_shape([(66, 212), (90, 222), (130, 225), (176, 226), (206, 214), (217, 190), (221, 200), (204, 236), (100, 236), (66, 220)]), (134, 66, 94))
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], [tail, leg_far, crest, head, mouth, tongue, flap, jaw, beak, thigh, heel, wing])
    lid = new("lid", ["lid_near"])
    # In basso e' dritta: anche a meta' l'occhio e' tagliato da una riga, non da una falce che sembra un sorriso.
    lid.fill([(97.8, 40), (99, 33), (103, 28), (109, 26.4), (115, 28), (119, 33), (120.4, 40), (119.6, 47), (117, 51.4), (101, 51.4), (98.6, 47)], PINK)
    lid.fill([(98, 43), (120.2, 43), (119.4, 47), (117, 51.4), (101, 51.4), (98.6, 47)], (201, 143, 172))
    lid.stroke([(99.6, 48.6), (104, 49.8), (114, 49.8), (118.8, 48.8)], 3.0, MAROON)
    parts = [tail, wing_far, heel, leg_far, crest, body, thigh, head, mouth, tongue, flap, jaw, beak, pupil, wing, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "head":
        up = np.clip((146 - y) / (146 - 62), 0, 1)
        w.put("head", up).put("chest", 1 - up)
    elif part.name in ("mouth", "flap", "tongue"):
        top, low = np.interp(x, TOP[:, 0], TOP[:, 1]), np.interp(x, BOTTOM[:, 0], BOTTOM[:, 1])
        down = np.clip((y - top) / (low - top), 0, 1)
        lick = 0.75 * step(1.0, 0.82, down) if part.name == "tongue" else 0.0 * down
        w.put("beak", (1 - down) * (1 - lick)).put("jaw", down * (1 - lick)).add("tongue", lick) if part.name == "tongue" else w.put("beak", 1 - down).put("jaw", down)
    elif part.name == "body":
        up = step(200, 150, y)
        back = step(130, 190, x) * (1 - up)
        w.put("chest", up).put("hips", back).put("body", 1 - up - back)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name == "thigh":
        w.leg(part.bones, -10.0, 1.0)
        # La coscia gonfia e' quasi tutta della prima meta', e in alto sta attaccata al fianco.
        w.w[:, w.index["hn1"]] += 1.2 * step(222, 196, y)
        w.add("hn1", 0.01)
    elif part.name == "leg_far":
        w.leg(part.bones, -8.0, 1.0)


def clips():
    r = Four(BONES, hip=(150, 206), shoulder=(100, 206), middle=(128, 176), down=16.0)
    made = rig_cuckoo_brat.clips(r)
    edge = [((100, 236), "body"), ((150, 237), "hips"), ((204, 236), "hips"), ((226, 217), "tail1"), ((248, 202), "tail2"), ((232, 145), "tail2"), ((254, 152), "tail2"), ((226, 152), "tail1")]
    # Chi ci si siede sopra ha sotto anche la coscia e la coda schiacciate: un po' piu' su.
    for name, clip in made.items():
        off_ground({name: clip}, BONES, PICTURE, room={"piomba": -12.0, "colpito": -5.0}.get(name, 0.0), legs=LEGS, extra=edge)
    made = rig_cuckoo_brat.turned(made)
    # Svenuto sulla schiena si posa per terra, e le zampe all'aria scendono con lui.
    before = {name: np.array(made[name]["tracks"]["body.y"], float) for name in ("cade", "si_rialza")}
    lay_down(made, 8.0, rises=(0.3, 0.42))
    for name, was in before.items():
        t = made[name]["tracks"]
        for foot in ("hn", "hf"):
            t[f"{foot}.y"] = t[f"{foot}.y"] + t["body.y"] - was
    return made
