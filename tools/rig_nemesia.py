"""Ricetta della sfinge, stadio 2: il leoncino col copricapo a strisce e le alette. Il copricapo e' tutto
della testa, il fazzoletto sotto pende dal petto. Si sforna con python3 tools/rig_bake.py nemesia."""

import numpy as np

import rig_heavy
import rig_moves
import rig_sphinx_guard
from rig_core import RES, Part, near_to, nearest, poly_mask, smooth_shape, step
from rig_four import Four

NAME = "sfinge_2"
PICTURE = "sfinge_2"
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
BLOCK = 1.0
INK = (8, 6, 5)
INK_MAX = 0.12
SPUR = 5.0
TIDY = True
SAND, EDGE = (229, 207, 164), (62, 20, 12)

BONES = [
    ("body", None, (150, 176), (110, 160)),
    ("hips", "body", (176, 176), (205, 170)),
    ("chest", "body", (128, 176), (90, 170)),
    ("head", "chest", (88, 136), (24, 118)),
    ("cloth", "head", (104, 100), (90, 144)),
    ("scarf", "chest", (100, 122), (80, 164)),
    ("lid_far", "head", (24, 89), (24, 110)),
    ("lid_near", "head", (67, 95), (67, 117)),
    ("wn1", "body", (142, 146), (165, 128)),
    ("wn2", "wn1", (165, 128), (194, 112)),
    ("wf1", "body", (118, 118), (142, 100)),
    ("tail1", "hips", (204, 184), (224, 188)),
    ("tail2", "tail1", (224, 188), (252, 174)),
    ("fn1", "chest", (121, 160), (120, 198)),
    ("fn2", "fn1", (120, 198), (116, 220)),
    ("fn3", "fn2", (116, 220), (92, 246)),
    ("ff1", "chest", (62, 154), (70, 196)),
    ("ff2", "ff1", (70, 196), (66, 214)),
    ("ff3", "ff2", (66, 214), (44, 232)),
    ("hn1", "hips", (184, 170), (190, 200)),
    ("hn2", "hn1", (190, 200), (188, 214)),
    ("hn3", "hn2", (188, 214), (164, 234)),
    ("hf1", "hips", (136, 170), (137, 192)),
    ("hf2", "hf1", (137, 192), (135, 204)),
    ("hf3", "hf2", (135, 204), (111, 221)),
]
ROLES = rig_moves.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("cloth", 0.25, 190.0, 13.0), ("scarf", 0.2, 170.0, 13.0), ("wn1", 0.15, 170.0, 12.0), ("wn2", 0.35, 130.0, 10.0), ("wf1", 0.2, 170.0, 12.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]

HEAD = [(0, 98), (5, 80), (8, 66), (18, 42), (38, 20), (58, 12), (86, 16), (112, 36), (124, 58), (130, 86), (131, 95), (128, 97), (126.6, 102.5), (120, 110.6), (113.6, 117), (107.4, 121), (102.4, 127.6), (99.8, 134), (98.2, 143), (94, 147), (83, 148), (81.6, 149.4), (79, 149.4),
        (79, 136.4), (72, 136.8), (66, 138.8), (60, 142.4), (56.6, 146.4), (55.6, 151), (52.5, 152.5), (30, 151.5), (22, 146), (16, 141), (10, 138), (0, 118)]
SCARF = [(56.6, 146.4), (60, 142), (66, 138), (79, 135), (80, 148), (94, 146), (98, 132), (107, 120), (113.6, 116), (115.4, 117), (118, 121), (117, 125), (113.6, 132.6), (108.6, 141.6), (101.4, 151.6), (93.4, 160.6), (86.4, 166), (78, 167.4), (70, 165.6), (62.4, 161), (60, 155.6), (58.6, 150)]
WING_FAR = [(114, 116.8), (120, 110.6), (126.6, 102.5), (128, 97), (131, 95), (141, 94), (145, 98), (145, 105), (142, 108.4), (146.4, 110), (146.4, 116), (141.6, 118.6), (137.6, 119.6), (136.6, 128), (134, 130.6), (131.6, 128.6), (125.6, 123.6), (120, 120)]
WING = [(143.2, 118.4), (146.4, 115.6), (152, 111), (164, 107), (180, 104), (197, 104), (199.6, 112), (196, 121), (199.6, 126), (199, 131), (190, 135.4), (189.4, 139.6), (184, 141.8), (178.4, 143.8), (177.8, 150), (170, 152.4), (163, 154.8), (156, 154.6), (150, 151.6), (142, 149.6), (138.4, 147), (137.8, 143), (140, 138), (142.6, 134.6), (141.8, 131)]
FRONT = [(108.4, 148), (113, 143.4), (120.6, 140.4), (128, 142), (134.6, 146.4), (139, 153), (141.8, 160), (142.2, 166), (140.6, 172), (139, 178), (138.8, 186), (140.2, 196), (141, 205), (140.8, 211), (138.4, 216), (135.6, 219.4), (135, 224), (136, 238), (129, 247), (106, 258), (84, 257), (67.4, 250), (67, 241), (68, 235), (73, 231.4), (80, 226),
         (84, 220.6), (87.6, 222), (94, 217), (99, 209), (105.4, 205), (104.6, 201), (102.4, 195), (100.6, 188), (99.6, 182), (99.6, 168), (100.2, 162.6), (102, 157), (105, 152)]
FRONT_FAR = [(52, 152), (56, 150.6), (59, 150.6), (60, 156), (61, 161), (62.6, 170), (67, 181), (75, 188.6), (83, 196.6), (87.4, 201.4), (90.4, 205), (88, 213), (84, 220.6), (80, 226), (73, 231.4), (68, 235), (64, 238), (61, 244), (57, 243), (40, 241), (25, 234), (22, 222), (23, 211), (34, 203), (50, 200), (56, 190), (53, 176), (49, 156)]
HIND = [(158.8, 166), (155.4, 172), (153.8, 179), (153.8, 190), (156, 196), (160, 200.4), (157, 203), (154.8, 207.6), (150, 211), (147.4, 216), (146, 222), (146, 232), (164, 240), (178, 241), (192, 238), (206, 230), (214, 220), (212, 207), (207, 199), (205.4, 196), (207.4, 190), (208.2, 180), (207.6, 171), (205, 166.4), (196, 163.8), (188, 160.6), (180, 158.6), (170, 159), (163, 162)]
HIND_FAR = [(141, 207), (154.8, 206.4), (154.8, 207.6), (150, 211), (147.4, 216), (146.6, 220), (136, 223), (135.6, 219.4), (138.4, 216), (140.8, 211)]     # sotto la pancia: e' il calcagno della zampa lontana
TAIL = [(208.2, 179), (212, 178.5), (222, 168), (256, 158), (256, 200), (246, 206), (232, 208), (214, 203), (205.4, 196), (207.4, 190)]
SKIN, SKIN_DARK, CREAM = (168, 119, 98), (152, 96, 80), (244, 236, 218)
CLOTH, CLOTH_DARK, ORANGE, BLUE = (75, 77, 80), (56, 58, 61), (212, 92, 36), (120, 160, 214)
# Dorso, groppa e pancia: il contorno che si scopre quando ali e zampe si spostano.
OUTLINE = [(62, 158), (58, 148), (62, 132), (78, 118), (100, 111), (116, 116.4), (132, 128.6), (142, 133.4), (160, 137), (177, 142.4), (190, 146), (200, 153), (207, 164), (208.6, 178), (207, 190), (200, 200), (188, 204.4), (172, 205.6), (157, 205), (140, 205.6), (122, 205.4), (104, 204.4), (88, 200.6), (79, 190), (69, 181), (64, 170)]


def paint_body(body):
    """Quello che sta sotto sciarpa, ali e zampe: pelle chiara sopra, piu' scura sotto, come nel pezzo che si vede."""
    body.fill(OUTLINE, SAND, 4.4)
    body.fill([(62, 158), (60, 146), (64, 134), (80, 120), (100, 113), (114, 118), (113, 136), (102, 152), (100, 176), (106, 203), (88, 199), (79, 189), (70, 180), (65, 170)], SKIN)
    body.fill(smooth_shape([(100, 186), (120, 192), (142, 188), (160, 193), (182, 195), (200, 188), (206, 176), (206, 190), (198, 199), (186, 203), (150, 204), (104, 203)]), SKIN)
    body.fill(smooth_shape([(104, 197), (140, 195), (166, 199), (190, 199), (184, 203), (140, 204.4), (106, 203)]), SKIN_DARK)


def smooth_grain(src):
    """Sulla groppa il disegno ha una grana a puntini: ogni punto prende il colore che ha piu' vicini attorno."""
    y0, y1, x0, x1 = [int(v * RES) for v in (150, 184, 141, 184)]
    area = src[y0:y1, x0:x1, :3]
    tones = np.array([SAND, SKIN, CREAM], float) / 255.0
    light = area.max(-1) > 0.52
    light[int(12 * RES):int(21 * RES), int(2.4 * RES):int(13 * RES)] = True     # la crepa li' in mezzo era gia' mezza cancellata
    kind = np.argmin(((area[:, :, None] - tones) ** 2).sum(-1), -1)
    votes = []
    for k in range(3):
        mine = np.pad((light & (kind == k)).astype(float), 9, mode="edge").cumsum(0).cumsum(1)
        votes.append(mine[18:, 18:] - mine[:-18, 18:] - mine[18:, :-18] + mine[:-18, :-18])
    best = np.argmax(votes, 0)
    area[light] = tones[best][light]


def tidy_edges(src, parts):
    """Lungo un taglio, il filo scuro sfumato di chi sta davanti resterebbe a chi sta dietro, come una seconda riga: prende il
    colore della pelle li' accanto."""
    masks = [part.real[..., 3] > 0.5 for part in parts]
    for k, part in enumerate(parts[:-1]):
        front = np.any(masks[k + 1:], 0)
        edge = masks[k] & near_to(front, 1.7)
        clean = masks[k] & ~near_to(front, 1.9)
        dy, dx, far = nearest(clean)
        ys, xs = np.nonzero(edge & (far < 3 * RES))
        src[ys, xs, :3] = src[ys + dy[ys, xs], xs + dx[ys, xs], :3]
        part.real[..., :3] = src[..., :3]


def build_parts(src):
    # Lo sfondo rimasto fra le due ali, e i puntini chiari fuori dal contorno.
    rgb, whole = src[..., :3], src[..., 3] > 0.5
    y, x = np.mgrid[0:src.shape[0], 0:src.shape[1]] / RES
    src[(x > 133) & (x < 143.4) & (y > 116.4) & (y < 131.4) & (rgb.min(-1) > 0.2) & (rgb[..., 2] - rgb[..., 0] < 0.12), 3] = 0.0
    whole = src[..., 3] > 0.5
    src[whole & near_to(~whole, 1.8) & (rgb.min(-1) > 0.25), 3] = 0.0
    smooth_grain(src)
    # Sotto l'ala vicina il suo contorno sfuma nel dorso: di la' dalla riga e' pelle pulita.
    skin = (rgb[..., 0] > rgb[..., 2] + 0.12) & (rgb.max(-1) > 0.4)
    under = (x > 140) & (x < 178) & (y > 146) & (y < 158) & (poly_mask(WING) < 0.5) & ~skin & (poly_mask(FRONT) < 0.5)
    src[under, :3] = np.array(SAND) / 255.0
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=False, grow=0.0, keeps=True)
    # Un pezzo si ferma alla sua riga scura: il filo di pelle che resta di la' e' di chi sta dietro.
    own = lambda shape, where: (poly_mask(shape) > 0.5) & ~(near_to(poly_mask(shape) < 0.5, 1.5) & where & skin & (rgb[..., 2] > 0.24))
    everything = [(0, 0), (256, 0), (256, 256), (0, 256)]
    tail = new("tail", ["tail1", "tail2"]).take(src, TAIL)
    tail.fill(smooth_shape([(190, 182), (204, 180), (214, 184), (214, 192), (204, 194), (190, 194)]), CLOTH_DARK, 4.6)
    wf = new("wing_far", ["wf1"]).take(src, WING_FAR)
    wf.fill(smooth_shape([(102, 124), (110, 113), (124, 104), (134, 112), (133, 124), (124, 131), (110, 133)]), BLUE, 4.4)

    hf = new("hind_far", ["hf1", "hf2", "hf3"]).take(src, HIND_FAR)
    hf.fill(smooth_shape([(120, 168), (134, 160), (148, 168), (149, 186), (149, 200), (155, 206), (151, 211), (142, 217), (136, 221), (122, 226), (106, 226), (101, 219), (103, 211), (112, 206), (121, 201), (119, 186)]), SKIN_DARK, 4.6)
    hf.fill(smooth_shape([(122, 170), (134, 163), (145, 170), (144, 184), (134, 190), (123, 184)]), SKIN)
    for x0 in (105, 113, 122):
        hf.fill(smooth_shape([(x0 - 3, 213), (x0 + 1, 209.5), (x0 + 4, 212), (x0 + 1, 216), (x0 - 2, 216.5)]), (190, 146, 122))
    for x0 in (109.5, 118.5):
        hf.stroke([(x0 + 1.5, 211), (x0 - 0.5, 216), (x0 - 0.5, 224)], 1.6, EDGE)

    ff = new("front_far", ["ff1", "ff2", "ff3"]).take(src, FRONT_FAR)
    ff.fill(smooth_shape([(80, 206), (90, 205), (88, 215), (86, 221), (78, 227), (69, 233), (60, 236), (58, 228)]), INK)
    ff.fill(smooth_shape([(55, 172), (56, 152), (66, 145), (78, 150), (86, 166), (89, 184), (86, 200), (83, 214), (80, 226), (72, 233), (62, 238), (50, 226), (58, 196)]), SKIN, 4.6)
    ff.fill(smooth_shape([(60, 200), (64, 190), (72, 190), (75.5, 200), (73, 214), (60, 216)]), SAND)

    hn = new("hind_near", ["hn1", "hn2", "hn3"]).take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).take_mask(src, own(FRONT, (y > 158) & (y < 200)))
    wn = new("wing_near", ["wn1", "wn2"]).take_mask(src, (poly_mask(WING) > 0.5) & ~skin)
    scarf = new("scarf", ["scarf"]).take_mask(src, own(SCARF, y > 122))
    scarf.fill([(59, 150), (60, 134), (72, 122), (92, 112), (110, 108), (117.6, 118), (113, 132), (100, 152), (86, 165), (70, 164)], CLOTH, 2.6, EDGE)
    for stripe in ([(66, 126), (72, 121), (82, 140), (86, 160), (76, 162), (74, 146)], [(88, 114), (95, 111), (100, 130), (96, 150), (90, 156), (88, 136)]):
        scarf.fill(stripe, ORANGE)
    head = new("head", ["head", "cloth"]).take(src, HEAD)
    body = new("body", ["chest", "body", "hips"])
    paint_body(body)
    body.take_rest(src, everything, [tail, wf, hf, ff, hn, fn, wn, scarf, head])
    parts = [tail, wf, hf, ff, body, hn, fn, wn, scarf, head]
    # Le briciole di contorno rimaste al corpo, ma lontane da lui, vanno al pezzo che hanno accanto.
    loose = (body.real[..., 3] > 0.5) & ~near_to(poly_mask(OUTLINE) > 0.5, 5.5)
    loose |= (body.real[..., 3] > 0.5) & (x > 134) & (x < 150) & (y < 140) & ~near_to(poly_mask(OUTLINE) > 0.5, 2.4)
    body.real[..., 3] *= ~loose
    for part in (wf, wn, fn, ff, hf, hn, tail, head):
        mine = loose & near_to(part.real[..., 3] > 0.5, 3.0)
        part.take_mask(src, mine)
        loose &= ~mine
    tidy_edges(src, parts)

    # Le palpebre coprono anche il giro scuro dell'occhio e si chiudono con una riga quasi dritta.
    far = new("lid_far", ["lid_far"])
    far.fill(smooth_shape([(19, 98), (20.4, 89.4), (24.5, 86.8), (28.8, 90.4), (30.6, 99), (29.4, 107.6), (24.6, 111.6), (20, 107.6)]), SAND)
    far.fill(smooth_shape([(20, 100), (29, 99.4), (28.4, 105), (20.6, 105.4)]), SKIN)
    far.stroke([(19.8, 105), (24.6, 106), (29.4, 104.4)], 1.5, EDGE)
    near = new("lid_near", ["lid_near"])
    near.fill(smooth_shape([(52.8, 112), (54, 101), (61, 93.4), (71, 91.6), (78.6, 96.6), (80.6, 106), (75.6, 115), (65, 118.8), (54.4, 118.2)]), SAND)
    near.fill(smooth_shape([(55, 106), (66, 105.4), (78, 102), (77.6, 108), (67, 111.6), (55, 112)]), SKIN)
    near.stroke([(54, 111.4), (66, 111.6), (78.4, 107.4)], 1.8, EDGE)
    return parts + [far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (150, 190), (140, 100))
    elif part.name in ("tail", "wing_near"):
        w.chain(part.bones, 5.0)
    elif part.name == "head":
        cloth = step(78, 92, x) * step(96, 134, y)
        w.put("cloth", cloth).put("head", 1 - cloth)
    else:
        w.leg(part.bones, *((-9.0, 4.0) if part.name == "front_near" else (-5.0, 2.0)))


def collar(made, down, ahead, turn):
    """Il collare segue la testa: se lei scende, scende anche lui e si piega sotto le falde del copricapo (numeri per ogni punto
    di discesa); se restasse ritto sulle spalle se ne vedrebbe la cima tagliata."""
    for clip in made.values():
        low = np.maximum(-np.asarray(clip["tracks"]["head.y"], float), 0.0)
        for what, much in (("y", -down), ("x", ahead), ("giro", turn)):
            clip["tracks"][f"scarf.{what}"] = clip["tracks"].get(f"scarf.{what}", 0.0) + much * low
    return made


def clips():
    return collar(rig_sphinx_guard.clips(Four(BONES, down=26.0, splay=(38.0, 30.0, -12.0, -9.0))), 0.6, 0.3, 0.9)
