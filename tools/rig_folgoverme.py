"""Ricetta di Folgoverme (lombrico, stadio 3): un verme enorme ritto come una colonna, la testa tonda tutta bocca con nove raggi
attorno, le saette accese lungo la schiena e gli unghioni di pietra. Si taglia pixel per pixel (rig_cut.share): le saette, i
denti, la gola e le scariche fra i raggi sono pezzi a parte, e sotto a ognuno il corpo e' intero.
Si sforna con python3 tools/rig_bake.py folgoverme."""

import sys

import numpy as np

import rig_worm_tower
from rig_core import RES, SIDE, Part, curve, grid, mean_around, near_to, nearest, patches, poly_mask, smooth_shape, spread, step
from rig_cut import share
from rig_edges import trim

NAME = "lombrico_3"
PICTURE = "lombrico_3"
BLOCK = 1.0
INK = (3, 3, 3)
INK_MAX = 0.17
LEGS = []
ROLES = rig_worm_tower.ROLES
GOLD, GOLD_DARK, FOLD = (217, 164, 80), (152, 113, 60), (92, 64, 36)
# I toni del disegno, per ridipingere liscio quello che sta sotto: la schiena, la pancia, la faccia.
BACK, BACK_SHADE, TAIL_SHADE = (225, 164, 56), (176, 110, 34), (160, 109, 43)
BELLY, BELLY_SHADE, BELLY_LIGHT = (146, 114, 62), (88, 71, 47), (213, 164, 75)
FACE, FACE_SHADE, FACE_EDGE = (221, 171, 70), (152, 111, 50), (137, 84, 30)

# La spina: dalla punta della coda alla testa, un punto per ogni giuntura.
SPINE = [(250, 216), (233, 216), (216, 215), (197, 214), (175, 212), (152, 209), (130, 200), (124, 180), (125, 153), (126, 127), (122, 103), (111, 85), (93, 79)]
TORSO = ["t5", "t4", "t3", "t2", "t1", "body", "c1", "c2", "c3", "c4", "c5", "c6"]     # il pezzo fra un punto e quello dopo
MOUTH = (65.5, 86.0)
DISC = (66.4, 81.4, 27.1, 29.6)
LIT = (56.0, 54.0, 30.0)      # il tondo di luce sulla faccia
# I raggi, in senso orario da quello in alto a sinistra: le giunture dalla radice alla punta.
RAYS = {
    "r1": [(52, 57), (48, 42), (36, 45), (28, 33)],
    "r2": [(76, 54), (74, 38), (83, 27), (78, 17), (94, 4)],
    "r3": [(88, 58), (102, 45), (117, 43), (128, 33), (153, 27)],
    "r4": [(136, 74), (150, 65), (166, 66)],
    "r5": [(92, 83), (107, 82), (117, 86.5), (127, 87)],
    "r6": [(86, 103), (95, 114), (100, 127), (105, 141)],
    "r7": [(67, 109), (62, 119), (55, 131), (53, 151)],
    "r8": [(47, 102), (32, 106), (28, 117), (18, 130)],
    "r9": [(42, 77), (28, 73), (17, 79), (4, 76)],
}
CLAWS = {"f0": ((97, 234), (78, 240)), "f1": ((150, 234), (160, 250)), "g1": ((170, 236), (184, 246)), "g2": ((191, 234), (203, 243)), "g3": ((210, 232), (222, 240)), "g4": ((229, 229), (238, 236))}
TEETH = {
    "d1": [(48.5, 66), (51, 64), (55, 64.2), (57.5, 67), (57, 72), (55.8, 79.5), (54.2, 79.3), (50.5, 74)],
    "d2": [(59.8, 65.5), (62, 63.8), (66, 64), (68, 67), (66.5, 71), (64.2, 74), (61, 71.5)],
    "d3": [(71.5, 65.5), (74, 63), (78.5, 63), (81, 66), (80.5, 71), (76, 76.5), (73, 79.5), (70.8, 78.5), (71, 70)],
    "d4": [(80, 79), (82.5, 73), (86, 70), (89, 71), (89.8, 75.5), (87, 79), (83, 80)],
    "d5": [(79.8, 86), (82, 83), (87, 82.6), (90, 85), (89.5, 89.5), (86, 91.3), (82.5, 90)],
    "d6": [(78, 92), (82, 91), (86, 93), (87.3, 97), (85, 100.6), (81, 100), (78.8, 96)],
    "d7": [(69.3, 94.5), (71.5, 93.6), (79, 98.5), (81.3, 102), (79, 107), (74, 107.6), (71, 104), (70, 99)],
    "d8": [(58, 98.5), (60.2, 97), (63, 99.5), (67.5, 104), (66.5, 109), (62, 110.3), (57.6, 108), (57.6, 103)],
    "d9": [(46, 98.5), (49.5, 94.5), (51.8, 95.5), (55.3, 102), (54.5, 106), (51, 106.5), (47.2, 103)],
    "d10": [(40.2, 90), (42, 86.3), (45.5, 86.3), (48.3, 91), (47, 94), (43.5, 95), (40.8, 93.5)],
    "d11": [(39.4, 74), (41.3, 71.4), (44.5, 72), (46.3, 78), (46.4, 84), (44.5, 85.6), (41.2, 82), (39.5, 78)],
}
CUTS = {
    "r1": [(24, 28), (34, 28), (40, 37), (50, 35), (57, 44), (58, 55), (47, 62), (41, 58), (42, 51), (28, 51)],
    "r2": [(60, 55), (65, 47), (64, 34), (69, 28), (69, 12), (80, 6), (92, 0), (99, 4), (93, 19), (86, 21), (92, 28), (90, 39), (87, 47), (82.5, 53), (80, 58)],
    "r3": [(82.5, 53), (87, 47), (96, 37), (112, 36), (118, 25), (140, 28), (152, 21), (158, 28), (140, 41), (127, 40), (121, 49), (103, 51.5), (95, 58), (91.5, 64.5), (84, 62)],
    "r5": [(89, 77), (95, 75.5), (105, 75), (112, 82.5), (121, 79.5), (131, 86), (128, 90.5), (120, 88), (112, 91), (103, 88), (96, 91), (90, 93)],
    "r6": [(88, 96), (93, 97), (100, 105), (101, 112), (97.5, 118), (100, 123), (107, 128), (109, 143), (102, 145), (98, 134), (88, 128), (86, 118), (90, 112), (80, 113), (76, 107)],
    "r7": [(57, 109), (76, 109), (76, 122), (66, 129), (64, 140), (56, 155), (47, 155), (52, 142), (48, 128), (57, 117)],
    "r8": [(36, 92), (50, 107), (48, 115), (36, 114), (36, 122), (24, 127), (20, 136), (12, 136), (13, 122), (23, 116), (25, 103), (35, 99)],
    "r9": [(0, 69), (16, 69), (20, 65), (30, 64), (40, 69), (43, 85), (28, 83), (20, 87), (8, 81), (0, 81)],
    "r4": [(133, 68), (142, 58), (156, 57), (160, 63), (170, 61), (170, 70), (160, 75), (149, 73), (146, 79), (138.5, 71)],
    "f0": [(70, 226), (90, 214), (93, 219), (97, 228), (107, 242.5), (109, 250), (70, 250)],
    "f1": [(131, 256), (131.6, 243), (134, 236), (141, 227), (149, 222.5), (156, 226), (163, 238), (173, 247), (176, 256)],
    "g1": [(160.5, 238), (161.5, 231.5), (167, 227), (176, 227), (183, 233), (190, 242), (190, 250), (173, 250), (163, 240)],
    "g2": [(182.5, 234), (187.5, 228), (194, 227.5), (202, 232), (207, 240), (206, 247), (191, 247), (187, 238)],
    "g3": [(202, 234), (205, 227), (211, 224.5), (219, 227.5), (227, 236), (227, 244), (208, 244)],
    "g4": [(220, 230), (224, 223), (230, 222), (238, 228), (244, 234), (242, 241), (229, 240)],
}
# Dove ogni pezzo continua sotto quelli davanti.
UNDER = {
    "r1": [(44, 52), (57, 50), (64, 64), (54, 70)], "r2": [(66, 50), (86, 50), (80, 68), (70, 68)], "r3": [(80, 54), (94, 62), (84, 76), (72, 68)],
    "r5": [(95, 76), (95, 91), (80, 90), (78, 80)], "r6": [(92, 95), (80, 112), (70, 98), (78, 88)], "r7": [(58, 113), (77, 113), (74, 96), (60, 96)],
    "r8": [(38, 97), (50, 110), (62, 98), (52, 88)], "r9": [(41, 69), (41, 85), (56, 84), (56, 74)],
    "r4": [(141, 66), (134, 65), (127, 71), (127, 79), (133, 83), (141, 79)],
    "f0": [(89, 219), (94, 212), (107, 212), (123, 222), (125, 233), (115, 240), (103, 246), (90, 247)],
    "g1": [(162, 230), (158, 240), (166, 248), (180, 249)], "g2": [(185, 231), (181, 240), (188, 247), (200, 247)], "g3": [(204, 230), (199, 238), (207, 243), (218, 243)], "g4": [(222, 227), (217, 235), (225, 240), (236, 240)],
}
SPARKS = {"s1": [(35, 38), (34, 30), (48, 10), (72, 12), (72, 22), (56, 24), (44, 38)], "s2": [(6, 72), (6, 60), (18, 56), (32, 58), (32, 67), (18, 66), (12, 72)], "s3": [(10, 92), (30, 90), (34, 101), (24, 100), (22, 120), (14, 120), (10, 108)]}
# Tre scariche in piu', disegnate intere: compaiono solo a sprazzi.
MORE = {"show_s4": [(96, 9), (100, 14), (105, 13), (107, 19), (112, 19), (114, 25), (119, 24), (122, 28)],
        "show_s5": [(146, 34), (150, 38), (148, 43), (154, 46), (152, 51), (158, 54), (157, 59), (161, 62)],
        "show_s6": [(23, 135), (28, 132), (31, 137), (36, 135), (38, 141), (43, 140), (45, 145), (50, 146)]}
MORE_AT = {name: tuple(np.mean(line, 0).round(1)) for name, line in MORE.items()}
# Fra quali raggi salta ogni scarica: quando i raggi si muovono va con loro.
BETWEEN = {"s1": ("r1", "r2"), "s2": ("r9", "r1"), "s3": ("r9", "r8"), "show_s4": ("r2", "r3"), "show_s5": ("r3", "r4"), "show_s6": ("r8", "r7")}

FRONT_RAYS = ("r5", "r6", "r3", "r7", "r2", "r8", "r1", "r9")
# I denti stanno in quattro pezzi soli, mai due vicini insieme: meno strati ci sono fra le radici e i raggi, meno si scostano guardati di lato.
JAWS = {"denti1": ["d1", "d5", "d8"], "denti2": ["d2", "d6", "d9"], "denti3": ["d3", "d7", "d10"], "denti4": ["d4", "d11"]}

BONES = [("body", None, (130, 214), (152, 209))]
for _k in range(4, -1, -1):
    BONES.append((TORSO[_k], TORSO[_k + 1], SPINE[_k + 1], SPINE[_k]))
for _k in range(6, 12):
    BONES.append((TORSO[_k], TORSO[_k - 1], SPINE[_k], SPINE[_k + 1]))
BONES.append(("head", "c6", (89, 80), (44, 84)))
for _name, _line in RAYS.items():
    for _k in range(len(_line) - 1):
        BONES.append((f"{_name}{'abcd'[_k]}", f"{_name}{'abcd'[_k - 1]}" if _k else "c5" if _name == "r4" else "head", _line[_k], _line[_k + 1]))
BONES += [(_name, None, *_line) for _name, _line in CLAWS.items()]
BONES += [("gola", "head", MOUTH, (MOUTH[0], MOUTH[1] - 17)), ("show_buio", "head", MOUTH, (MOUTH[0], MOUTH[1] - 17)), ("show_lampo", "head", MOUTH, (MOUTH[0], MOUTH[1] - 17))]
BONES += [(_name, "head", tuple(np.mean(_shape, 0).round(1)), MOUTH) for _name, _shape in TEETH.items()]
BONES += [("lid_near", "head", (67, 55.5), (67, 63.5)), ("lid_far", "head", (45.6, 61.5), (45.6, 66.5))]
BONES += [(_name, "head", tuple(np.mean(_shape, 0).round(1)), tuple((np.mean(_shape, 0) + (0, 9)).round(1))) for _name, _shape in SPARKS.items()]
BONES += [(_name, "head", _at, (_at[0], _at[1] + 9)) for _name, _at in MORE_AT.items()]
# Una saetta per ogni pezzo di schiena, dalla coda alla testa; dove stanno lo dice il disegno (il mezzo di ogni saetta).
BOLTS = {"b1": ("t5", (244, 211)), "b2": ("t4", (227, 204)), "b3": ("t3", (213, 209)), "b4": ("t2", (197, 211)), "b5": ("t1", (179, 209)), "b6": ("body", (163, 208)),
         "b7": ("c1", (147, 189)), "b8": ("c2", (145, 165)), "b9": ("c3", (147, 138)), "b10": ("c4", (144, 113)), "b11": ("c5", (133, 90)), "b12": ("c6", (111, 71))}
BONES += [(_name, _on, _at, (_at[0], _at[1] - 12)) for _name, (_on, _at) in BOLTS.items()]
LOOSE = [(f"{_n}{_p}", _m, _k, _d) for _n in RAYS for _p, _m, _k, _d in (("a", 0.02, 190.0, 13.0), ("b", 0.05, 150.0, 10.0), ("c", 0.07, 120.0, 9.0), ("d", 0.08, 110.0, 8.0)) if f"{_n}{_p}" in [b[0] for b in BONES]] + [("t5", 0.15, 120.0, 11.0)]


def oval(cx, cy, rx, ry, grow=0.0):
    x, y = grid()
    return ((x - cx) / (rx + grow)) ** 2 + ((y - cy) / (ry + grow)) ** 2 < 1


def near_line(x, y, a, b):
    """Quanto e' lontano ogni pixel da un pezzo di linea."""
    t = np.clip(((x - a[0]) * (b[0] - a[0]) + (y - a[1]) * (b[1] - a[1])) / ((b - a) @ (b - a)), 0, 1)
    return np.hypot(x - a[0] - t * (b[0] - a[0]), y - a[1] - t * (b[1] - a[1]))


def clusters(mask):
    """Le macchie di una maschera, pixel per pixel, dalla piu' grande."""
    left, out = set(map(tuple, np.argwhere(mask))), []
    while left:
        todo = [left.pop()]
        spot = list(todo)
        while todo:
            y, x = todo.pop()
            for near in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1), (y + 1, x + 1), (y - 1, x - 1), (y + 1, x - 1), (y - 1, x + 1)):
                if near in left:
                    left.remove(near)
                    todo.append(near)
                    spot.append(near)
        out.append(np.array(spot).T)
    return sorted(out, key=lambda spot: -spot.shape[1])


def clean(src):
    """Il filo pallido rimasto sull'orlo del ritaglio torna contorno; quello lontano dal nero se ne va."""
    rgb = src[..., :3]
    whole = src[..., 3] > 0.5
    pale = whole & (rgb.max(-1) - rgb.min(-1) < 0.13) & (rgb.max(-1) > 0.17) & near_to(~whole, 1.4) & ~oval(*DISC, 1.0)
    dark = whole & (rgb.max(-1) < 0.17)
    src[pale & ~spread(dark, 2.0), 3] = 0.0
    rgb[pale] = np.array(INK) / 255.0
    crumb = whole & (rgb.max(-1) - rgb.min(-1) < 0.13) & (rgb.max(-1) > 0.5) & (poly_mask([(104, 48), (114, 48), (112, 54), (106, 53)]) > 0.5)
    rgb[crumb] = np.array(INK) / 255.0
    src[..., 3] = src[..., 3] > 0.5


def build_parts(src):
    trim(src, PICTURE)
    clean(src)
    rgb = src[..., :3]
    x, y = grid()
    whole = src[..., 3] > 0.5
    light, low = rgb.max(-1), rgb.min(-1)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts, by = [], {}

    def add(name, bones):
        by[name] = new(name, bones)
        parts.append(by[name])
        return by[name]
    # Dal piu' dietro al piu' davanti.
    ray = lambda name: [f"{name}{k}" for k in "abcd"[:len(RAYS[name]) - 1]]
    add("f0", ["f0"])
    add("r4", ray("r4"))
    slab = add("slab", TORSO)
    for name in BOLTS:
        add(name, [name])
    for name in ("g4", "g3", "g2", "g1", "f1"):
        add(name, [name])
    for name in MORE:
        add(name, [name]).block = 2 / 3
        by[name].stroke(curve(MORE[name]), 1.8, (255, 232, 20))
    for name in SPARKS:
        add(name, [name])
    caps = {name: add(name.replace("r", "k"), ray(name)) for name in FRONT_RAYS}
    rim = add("orlo", ["head"])
    head = add("head", ["head"])
    lids = {name: new(name, [name]) for name in ("lid_near", "lid_far")}
    parts.extend(lids.values())
    gola = add("gola", ["gola"])
    buio, lampo = add("show_buio", ["show_buio"]), new("show_lampo", ["show_lampo"])
    for name, teeth in JAWS.items():
        add(name, teeth)
    for name in FRONT_RAYS:
        by[name] = new(name, ray(name))

    # Le scariche e le saette: il giallo acceso, col suo filo chiaro dentro.
    yellow = whole & (rgb[..., 0] > 0.84) & (rgb[..., 1] > 0.76) & (rgb[..., 2] < 0.5)
    taken = np.zeros_like(whole)
    owner = {}
    for name, shape in SPARKS.items():
        spot = whole & (poly_mask(shape) > 0.5) & (rgb[..., 0] > 0.6) & (rgb[..., 1] > 0.55) & (rgb[..., 2] < 0.6)
        owner[name] = spot
        src[whole & spread(spot, 3.0) & ~spot & (poly_mask(shape) > 0.5) & (light > 0.3) & (light - low < 0.3), 3] = 0.0
    whole = src[..., 3] > 0.5
    disc = oval(*DISC)
    not_slab = disc | np.any([poly_mask(CUTS[k]) > 0.5 for k in CUTS], 0) | np.any(list(owner.values()), 0)
    skin = whole & ~not_slab & (light > 0.24)
    glow = yellow & skin
    white = skin & (low > 0.6) & (rgb[..., 0] > 0.93) & (rgb[..., 1] > 0.93)
    for _ in range(12):
        glow = glow | (spread(glow, 1.0) & white)
    rings = [p for p in patches(skin & (light > 0.5)) if (p & glow).sum() > 20]
    # Ogni saetta al suo anello; se due anelli si toccano, a quella piu' vicina.
    spots = np.array([at for _, at in BOLTS.values()])
    owner.update({name: np.zeros_like(whole) for name in BOLTS})
    for ring in rings:
        lit = ring & glow
        close = ((spots[:, None] - np.stack([x[lit], y[lit]], 1)[None]) ** 2).sum(-1).argmin(0)
        here = [k for k in np.unique(close) if (close == k).mean() > 0.3]
        for k in here:
            mine = np.zeros_like(lit)
            mine[lit] = close == k if len(here) > 1 else True
            owner[list(BOLTS)[k]] |= spread(mine, 1.0) & skin
    for name in BOLTS:       # senza i granelli di riflesso li' attorno
        big = [p for p in patches(owner[name]) if p.sum() > 25]
        owner[name] &= near_to(np.any(big, 0), 0.7) & ~near_to(disc, 6.0)
    for spot in owner.values():
        taken |= spot
    # I denti e la gola.
    for name, shape in TEETH.items():
        mine = whole & (poly_mask(shape) > 0.5)
        solid = mine & (light - low < 0.25) & (light > 0.3) & (light < 0.92)
        owner[name] = mine & (solid | spread(solid, 3.6) & ((light < 0.55) | (low > 0.62 * light)) & (light < 0.92))
        taken |= owner[name]
    throat = oval(*MOUTH, 20.3, 18.6) & whole & ~taken
    amber = throat & (low < 0.62 * light) & (rgb[..., 0] - rgb[..., 1] < 0.26) & (rgb[..., 2] < 0.31 * light) & (light > 0.42) | throat & (light > 0.9) & (rgb[..., 1] > 0.85)
    amber = spread(~spread(~amber, 1.5), 2.0) & throat
    owner["gola"] = amber | (throat & spread(amber, 4.0) & (light < 0.36))
    # Il buio fra un dente e l'altro e' gola: quando la bocca si stringe se ne va con lei.
    owner["gola"] |= whole & ~taken & (oval(*MOUTH, 20.6, 18.8) | oval(*MOUTH, 22.6, 21.0) & oval(*DISC, -0.8) & (light < 0.36))
    taken |= owner["gola"]
    # L'orlo nero della testa: intero anche dietro le radici dei raggi, che muovendosi lo scoprono.
    edge = whole & oval(*DISC, 2.7) & ~disc & (light < 0.3) & ~taken & (x < 93)
    taken |= edge
    rim.under = np.zeros_like(src)
    rim.under[oval(*DISC, 2.4)] = (*(np.array(INK) / 255.0), 1.0)
    # Il resto lo divide rig_cut: a ognuno la sua pelle, e la riga nera a chi sta davanti.
    front = ["f1", "g1", "g2", "g3", "g4", "r9", "r1", "r8", "r2", "r7", "r3", "r6", "r5"]
    golden = lambda c: (c[..., 2] < 0.21 * c.max(-1)) | (c[..., 1] > 0.84)
    mine = {k: (poly_mask(CUTS[k]) > 0.5) & ~disc & (golden(rgb) if k in RAYS else True) for k in front}
    cuts = [(head, disc)] + [(by[k], mine[k]) for k in front] + [(slab, None)] + [(by[k], CUTS[k]) for k in ("r4", "f0")]
    share(src, cuts, INK_MAX, 3.6, 20.0, {"head": 1.6, "r5": 4.6, "r6": 5.2, "slab": 3.4, "f1": 2.4, "g1": 2.4, "g2": 2.4, "g3": 2.4, "g4": 2.4}, taken)
    # Le spine: gli inizi delle righe del collo restano al collo.
    thorns = np.zeros_like(whole)
    for name in ("r5", "r6", "r3"):
        full = by[name].real[..., 3] > 0.5
        thorn = full & ~spread(~spread(~full, 2.3), 2.6)
        by[name].real[thorn, 3] = 0.0
        slab.take_mask(src, thorn)
        thorns |= thorn
    # Le briciole: quello che e' rimasto staccato da un pezzo va al pezzo che ce l'ha piu' vicino.
    all_parts = [slab, head] + [by[k] for k in front + ["r4", "f0"]]
    whose = [p.real[..., 3] > 0.5 for p in all_parts]
    core = [mine & near_to(patches(mine)[0], 0.7) for mine in whose]
    ways = np.stack([nearest(mine)[2] for mine in core]).argmin(0)
    lost = np.any([mine & ~kept for mine, kept in zip(whose, core)], 0)
    dust = lost & ~near_to(np.any(core, 0), 2.5) & ~oval(*DISC, 5.0)      # i granelli in aria, resti delle scariche: via
    src[dust, 3] = 0.0
    whole &= ~dust
    lost &= ~dust
    for k, part in enumerate(all_parts):
        part.real[lost | dust, 3] = 0.0
        part.take_mask(src, lost & (ways == k))
    for name, spot in owner.items():
        part = by[name] if name in by else by[next(jaw for jaw in JAWS if name in JAWS[jaw])]
        part.take_mask(src, spot)
        part.keeps, part.grow = True, 0.0
    # I raggi stanno interi davanti a tutto, cosi' chiudendosi si arrotolano sulla bocca. La radice (k1, k2...) e' una copia del
    # loro inizio che continua dietro la testa: quando un raggio gira, li' non si apre un buco.
    tips = [by[name] for name in FRONT_RAYS]
    for part in tips:
        part.keeps, part.grow = True, 0.0
    # Dentro il tondo della testa quello che non e' bocca e' testa, anche il nero che il taglio ha dato alle radici dei raggi.
    face = whole & (edge | (disc & ~np.any(list(owner.values()), 0)))
    for part in by.values():
        if part.real is not None and part is not head:
            part.real[face & ~edge, 3] = 0.0
    # Il filo scuro attorno ai denti e' dei denti: se resta sulla faccia, quando la bocca si stringe sembra uno scarabocchio.
    teeth = [np.asarray(owner[name]) for name in TEETH]
    eyes = oval(68, 58.5, 9, 4.4) | oval(45.6, 62.8, 3.6, 2.8)
    round_teeth = face & ~edge & near_to(np.any(teeth, 0) | owner["gola"], 6.0) & ~eyes & oval(*DISC, -1.6)
    line = round_teeth & (light < 0.5) & spread(np.any(teeth, 0), 5.0)
    flat = lambda color: np.abs(rgb - np.array(color) / 255.0).max(-1) < 0.07
    lit = np.hypot(x - LIT[0], y - LIT[1])
    smudge = round_teeth & ~line & ~(flat(FACE) & (lit < LIT[2] + 3)) & ~(flat(FACE_SHADE) & (lit > LIT[2] - 3))
    lit = lit < LIT[2]
    src[smudge, :3] = np.where(lit[..., None], FACE, FACE_SHADE)[smudge] / 255.0
    ways = np.stack([nearest(mine)[2] for mine in teeth]).argmin(0)
    for k, name in enumerate(TEETH):
        by[next(jaw for jaw in JAWS if name in JAWS[jaw])].take_mask(src, line & (ways == k))
    face &= ~line
    head.take_mask(src, face)
    head.outlined = False
    for name in RAYS:       # quello che sta nascosto prende l'oro acceso, non l'ombra
        by[name].like = lambda c: golden(c) & (c.max(-1) > 0.75)

    # Sotto: il collo dietro la testa e i raggi, coi suoi anelli, e la pancia della coda dietro gli unghioni.
    slab.like = lambda c: (c.max(-1) > 0.55) & (c[..., 1] < 0.74)
    neck = smooth_shape([(107, 51.5), (95, 55), (83, 63), (75, 76), (77, 92), (86, 103), (87, 118), (90, 134), (104, 146), (128, 132), (132, 92), (128, 60)])
    belly = smooth_shape([(120, 236), (128, 246), (144, 248.5), (160, 244), (176, 244.5), (196, 243.5), (216, 241.5), (234, 236.5), (246, 229), (232, 214), (160, 214), (136, 220)])
    slab.reach(neck, belly, [(94, 54), (128, 54), (150, 90), (158, 130), (158, 175), (170, 192), (232, 196), (250, 216), (160, 226), (134, 200), (128, 110)], shade=0.94, line=3.2)
    # Il collo: la schiena va in ombra verso la testa e verso la pancia; ogni anello della pancia ha la sua ombra in alto e a sinistra.
    slab.fill([(60, 40), (131, 40), (131, 90), (116, 91), (60, 91)], BACK_SHADE)
    slab.fill([(97, 40), (131, 40), (131, 85), (120, 82.5), (110, 82.5), (99, 78.5), (97, 70)], BACK)
    slab.fill([(117, 90), (131, 84), (134, 96), (122, 98)], BACK)
    slab.fill([(60, 87), (96, 87), (108, 88.5), (117, 90), (127, 110), (134, 150), (60, 150)], BELLY)
    slab.fill([(60, 86), (96, 86.5), (98.5, 92), (97.5, 99), (99, 107), (60, 107)], BELLY_SHADE)
    for top in (107.0, 121.0, 137.5):
        slab.fill([(60, top), (110, top), (104, top + 2.5), (94, top + 4.5), (60, top + 4.5)], BELLY_SHADE)
    slab.fill([(60, 86), (90, 90), (91.5, 150), (60, 150)], BELLY_SHADE)
    # Sotto gli unghioni: la pancia col suo tondo di luce, e gli anelli della coda che finiscono in ombra.
    slab.fill([(90, 214), (160, 214), (160, 252), (90, 252)], BELLY)
    slab.fill([(131, 224), (158, 222), (156, 230), (149, 235), (139, 234), (132, 230)], BELLY_LIGHT)
    slab.fill([(90, 240), (118, 239.5), (134, 239.5), (150, 240), (160, 236), (160, 252), (90, 252)], BELLY_SHADE)
    slab.fill([(160, 220), (252, 212), (252, 252), (160, 252)], TAIL_SHADE)
    before = slab.painted()
    for line in ([(60, 84), (84, 85), (96, 87), (108, 88.5), (117, 90), (123, 88), (127.6, 83)], [(116, 96), (109, 104.5), (100, 107.5), (84, 106)], [(125, 113), (113, 120), (98, 122), (84, 119)], [(130, 132), (116, 138), (101, 138), (92, 135)]):
        slab.stroke(line, 1.7, (40, 30, 16))
    for line in ([(160, 224), (160, 236), (156, 250)], [(189, 222), (185, 234), (178, 248)], [(207, 218), (205, 232), (199, 247)], [(224, 214), (222, 228), (217, 244)], [(237, 212), (236, 226), (232, 240)]):
        slab.stroke(line, 1.7, (40, 30, 16))
    drawn = slab.painted()
    creases = np.abs(drawn - before)[..., :3].max(-1) > 0.05
    drawn[..., 3] *= (poly_mask(neck) > 0.5) | (poly_mask(belly) > 0.5)
    slab.img = None
    # Sotto le saette, l'oro che hanno attorno.
    gold = (slab.real[..., 3] > 0.5) & (light > 0.8) & (rgb[..., 1] < 0.72) & (rgb[..., 1] > 0.55) & (rgb[..., 2] < 0.36)
    bolts = np.any([owner[k] for k in BOLTS], 0)
    plain = np.stack([mean_around(rgb[..., k], gold, 7 * RES) for k in range(3)], -1)
    spare = (slab.real[..., 3] > 0.5) & ((rgb[..., 1] > 0.76) & (rgb[..., 2] < 0.45) | spread(bolts, 8.0) & ((low > 0.6) & (rgb[..., 1] > 0.9) | (rgb[..., 1] > 0.655) & (rgb[..., 2] < 0.2)))
    spare &= plain.max(-1) > 0.5
    src[spare, :3] = plain[spare]
    drawn[bolts] = np.concatenate([plain, np.ones((SIDE, SIDE, 1))], -1)[bolts]
    slab.under = drawn
    # I raggi e gli unghioni puliti: i ciuffi di collo e le schegge sottili rimasti attaccati tornano a chi sta sotto.
    skin_like = (light > 0.24) & (low > 0.24 * light) & (light < 0.72)
    for name in list(FRONT_RAYS) + ["g4", "g3", "g2", "g1", "f1"]:
        part = by[name]
        mine = part.real[..., 3] > 0.5
        if name in FRONT_RAYS:      # un raggio e' il suo oro col contorno attorno
            core = spread(mine & golden(rgb) & (light > 0.45) & ~oval(*DISC, 1.2), 7.0)
            alien = mine & (skin_like & ~spread(mine & golden(rgb) & (light > 0.45), 4.0) | golden(rgb) & (light > 0.2) & (light < 0.72) & oval(*DISC, 1.2))
        else:
            core, alien = np.zeros_like(whole), mine & (light - low > 0.22)
        solid = mine & ~alien
        solid &= spread(~spread(~solid, 1.0), 1.5)
        solid &= core | spread(~spread(~solid, 2.6), 3.2)
        for spot in clusters(solid)[1:]:
            solid[tuple(spot)] = False
        gone = mine & ~solid
        part.real[gone, 3] = 0.0
        under = gone & (drawn[..., 3] > 0.5) & ~disc
        shown = under & ~alien       # il nero sul collo prende il tono del collo
        src[shown, :3] = drawn[shown, :3]
        slab.take_mask(src, under)
        ball = gone & ~under & near_to(disc, 3.4)
        head.take_mask(src, ball)
        src[gone & ~under & ~ball, 3] = 0.0
    whole = src[..., 3] > 0.5
    # L'ombra che la testa fa sul collo va via con la testa.
    hem = (slab.real[..., 3] > 0.5) & oval(*DISC, 2.2)
    slab.real[hem, 3] = 0.0
    head.take_mask(src, hem)
    # Il nero di chi sta davanti rimasto sul corpo, lungo il bordo, torna a chi sta davanti; le spine prendono il colore che hanno accanto.
    ahead = [head] + tips + [by[k] for k in front]
    fronts = [p.real[..., 3] > 0.5 for p in ahead]
    left = (slab.real[..., 3] > 0.5) & (light < 0.36) & near_to(np.any(fronts, 0), 1.2) & near_to(slab.real[..., 3] * (light > 0.38) > 0.5, 2.4) & ~near_to(~whole, 1.6) & ~creases & ~thorns & ~skin_like
    ways = np.stack([nearest(mine)[2] if mine.any() else np.full(whole.shape, 1e9) for mine in fronts]).argmin(0)
    slab.real[left, 3] = 0.0
    for k, part in enumerate(ahead):
        part.take_mask(src, left & (ways == k))
    left = thorns & (slab.real[..., 3] > 0.5) & (light < 0.36) & ~creases
    dy, dx, _ = nearest((slab.real[..., 3] > 0.5) & (light > 0.38) & (light < 0.86))
    ys, xs = np.nonzero(left)
    src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    # E le macchioline scure rimaste sole sul collo prendono il tono di quello che hanno sotto.
    alone = np.zeros_like(whole)
    for spot in clusters((slab.real[..., 3] > 0.5) & (light < 0.5)):
        if spot.shape[1] < 90 and (drawn[..., 3][tuple(spot)] > 0.5).all():
            alone[tuple(spot)] = True
    src[alone, :3] = drawn[alone, :3]
    slab.take_mask(src, alone)
    for name, shape in UNDER.items():
        if name not in caps:
            by[name].reach(smooth_shape(shape), shade=0.86, line=2.6)
            continue
        mine = by[name].real[..., 3] > 0.5
        start = RAYS[name][0]
        near = mine & (np.hypot(x - start[0], y - start[1]) < 13.0)
        hidden = (poly_mask(smooth_shape(shape)) > 0.5) & oval(*DISC, 1.5)
        full = spread(~spread(~(near | hidden), 2.0), 2.0) | near
        dy, dx, _ = nearest(mine & golden(rgb) & (light > 0.75))
        ys, xs = np.nonzero(full & ~near)
        cap = np.zeros_like(src)
        cap[near] = src[near]
        cap[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3] * 0.93
        rim_line = full & ~near & near_to(~full, 2.4)
        cap[rim_line, :3] = np.array(INK) / 255.0
        cap[..., 3] = full
        caps[name].under = cap
        caps[name].outlined = False
    # La gola intera anche sotto i denti: i suoi cerchi di luce attorno al punto piu' chiaro.
    far = np.hypot(x - 71.0, y - 79.5)
    seen = owner["gola"] & (light > 0.4)
    order = np.argsort(far[seen])
    tone = lambda ring: rgb[seen][order][np.minimum(np.searchsorted(far[seen][order], ring), seen.sum() - 1)]
    under = np.zeros_like(src)
    inside, rim = oval(*MOUTH, 19.2, 17.4), oval(*MOUTH, 20.4, 18.6)
    under[..., :3] = np.where(inside[..., None], tone(np.round(far)), np.array(FOLD) / 255.0 * 0.45)
    under[..., 3] = rim
    gola.under = under
    # Spenta: la stessa gola, buia.
    buio.under = under.copy()
    buio.under[..., :3] = np.where(inside[..., None], np.array([0.36, 0.27, 0.13]) * (0.45 + 0.55 * under[..., 1:2]), under[..., :3])
    # La faccia intera anche sotto la bocca, liscia: la luce in alto, l'ombra sotto e dalla parte del collo, come si vede nel disegno.
    angle = np.arctan2(y - MOUTH[1], x - MOUTH[0])
    skin = np.zeros_like(src)
    for spot, color in ((oval(*DISC, 1.0), FACE_EDGE), (oval(*DISC, -0.6), FACE_SHADE), (oval(*DISC, -0.6) & (np.hypot(x - LIT[0], y - LIT[1]) < LIT[2]), FACE)):
        skin[spot] = (*(np.array(color) / 255.0), 1.0)
    head.under = skin
    # Il lampo in bocca: bianco dentro, giallo a punte fuori.
    ray_far = 25.0 + 7.0 * np.abs(((angle / (2 * np.pi) * 14) % 1.0) * 2 - 1) ** 1.5 * (1 + 0.35 * np.cos(angle * 3))
    burst = np.zeros_like(src)
    way = np.hypot(x - MOUTH[0], y - MOUTH[1])
    burst[..., :3] = np.where((way < 0.62 * ray_far)[..., None], (1.0, 1.0, 0.86), np.where((way < 0.82 * ray_far)[..., None], (1.0, 0.95, 0.35), (1.0, 0.82, 0.05)))
    burst[..., 3] = way < ray_far
    lampo.under = np.repeat(np.repeat(burst[1::3, 1::3], 3, 0), 3, 1)[:SIDE, :SIDE]
    for name, shape, tint, line in (("lid_near", [(60.5, 63), (62, 59.5), (68, 55.5), (73, 54.5), (73.2, 58.5), (70, 62), (64, 63.8)], GOLD, [(61, 61.8), (66.5, 60.3), (72.6, 57.4)]), ("lid_far", [(43.4, 62), (45, 61.4), (48.8, 64.5), (48.2, 66.4), (43.4, 66.4)], GOLD, [(43.8, 64.8), (48.4, 65.4)])):
        lid = lids[name]
        lid.fill(shape, tint)
        lid.stroke(line, 1.5, (40, 26, 14))
    # I pixel rimasti senza padrone lungo i bordi vanno a chi sta davanti, mai al corpo.
    owned = np.any([p.real[..., 3] > 0.5 for p in parts + tips if p.real is not None], 0)
    dust = whole & ~owned & ~near_to(owned, 2.5) & ~oval(*DISC, 5.0)
    src[dust, 3] = 0.0
    whole &= ~dust
    lost = whole & ~owned
    near = [head] + tips + [by[k] for k in front]
    ways = np.stack([nearest(p.real[..., 3] > 0.5)[2] if (p.real[..., 3] > 0.5).any() else np.full(whole.shape, 1e9) for p in near]).argmin(0)
    for k, part in enumerate(near):
        close = near_to(part.real[..., 3] > 0.5, 1.4)
        part.take_mask(src, lost & (ways == k) & close)
        src[lost & (ways == k) & ~close, 3] = 0.0
    # I forellini in mezzo a un pezzo tornano a lui: da fermo non cambia niente, in movimento non si vede attraverso. Quelli in cui
    # non c'e' nemmeno il disegno prendono il colore che hanno accanto; e i granelli staccati vanno alla testa, o via.
    solid = [p for p in parts + tips if p.real is not None]
    dy, dx, _ = nearest(whole & (src[..., 3] > 0.5))
    for spot in clusters(src[..., 3] < 0.5)[1:]:
        if spot.shape[1] < 60:
            ys, xs = spot
            src[ys, xs, :3], src[ys, xs, 3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3], 1.0
    for part in [head, slab] + [by[k] for k in JAWS] + tips + [by[k] for k in front]:
        mine = part.real[..., 3] > 0.5
        if part in tips or part.name in JAWS:
            loose = np.zeros_like(mine)
            for spot in clusters(mine):
                if spot.shape[1] < 100:
                    loose[tuple(spot)] = True
            mine &= ~loose
            part.real[loose, 3] = 0.0
            skin_on, back_on = loose & disc, loose & ~disc & (drawn[..., 3] > 0.5)
            src[skin_on, :3], src[back_on, :3] = np.where(lit[..., None], FACE, FACE_SHADE)[skin_on] / 255.0, drawn[back_on, :3]
            head.take_mask(src, skin_on)
            slab.take_mask(src, back_on)
            src[loose & ~skin_on & ~back_on, 3] = 0.0
        holes = ~spread(~spread(mine, 0.8), 0.8) & ~mine & (src[..., 3] > 0.5)
        for spot in clusters(~mine)[1:]:
            if spot.shape[1] < 60:
                holes[tuple(spot)] = src[..., 3][tuple(spot)] > 0.5
        if part is slab:        # dove ha gia' il fondo ridipinto non serve
            holes &= drawn[..., 3] < 0.5
        for other in solid:
            other.real[holes, 3] = 0.0
        part.take_mask(src, holes)
    left = (src[..., 3] > 0.5) & ~np.any([p.real[..., 3] > 0.5 for p in solid], 0)
    ways = np.stack([nearest(p.real[..., 3] > 0.5)[2] for p in near + [slab]]).argmin(0)
    for k, part in enumerate(near + [slab]):
        part.take_mask(src, left & (ways == k))
    # I puntini scuri rimasti sul viso, dove passava il contorno dei denti.
    face = head.real[..., 3] > 0.5
    dark = face & disc & (head.real[..., :3].max(-1) < 0.45)
    for spot in clusters(dark):
        if spot.shape[1] < 14:
            ys, xs = spot
            src[ys, xs, :3] = head.real[ys, xs, :3] = np.where(lit[ys, xs, None], FACE, FACE_SHADE) / 255.0
    # Lo stesso per l'orlo di un raggio rimasto sul dorso: prende il colore del corpo ridipinto.
    rays = np.any([p.real[..., 3] > 0.5 for p in tips], 0)
    ink = (slab.real[..., 3] > 0.5) & near_to(rays, 2.5) & ~near_to(src[..., 3] < 0.5, 3.0) & (drawn[..., 3] > 0.5) & (src[..., :3].max(-1) < 0.3) & (drawn[..., :3].max(-1) > 0.4)
    src[ink, :3] = slab.real[ink, :3] = drawn[ink, :3]
    return parts + tips + [lampo]


def weigh(part, w):
    if part.name in JAWS:       # ogni dente e' un sasso solo
        middle = np.array([np.mean(TEETH[name], 0) for name in part.bones])
        mine = ((w.x[:, None] - middle[:, 0]) ** 2 + (w.y[:, None] - middle[:, 1]) ** 2).argmin(1)
        for k, name in enumerate(part.bones):
            w.add(name, (mine == k) * 1.0)
    elif part.name == "slab":
        w.w[:] = 0
        rig_worm_tower.along(w, SPINE, TORSO)
    else:
        w.chain(part.bones, 4.0)


def clips():
    return rig_worm_tower.clips(sys.modules[__name__])
