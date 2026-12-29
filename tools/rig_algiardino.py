"""Ricetta di Algiardino (cavalluccio, stadio 3): un cavalluccio di viticci intrecciati attorno a un'anima azzurra, con due ninfee
sulla nuca, quattro foglie a lama sulla schiena e la coda a spirale. Collo, busto e coda sono una fila sola di ossa: ogni punto segue
quelle che ha accanto lungo la strada, cosi' la spirale si srotola senza strapparsi. Si sforna con python3 tools/rig_bake.py algiardino."""

import numpy as np

import rig_cut
import rig_moves
import rig_seahorse_garden
from rig_core import RES, Part, curve, ellipse, grid, near_to, poly_mask, smooth_shape, step
from rig_dots import sweep
from rig_float import Float, off_ground

NAME = "cavalluccio_3"
PICTURE = "cavalluccio_3"
BLOCK = 1.0
INK, NAVY = (14, 9, 12), (40, 52, 102)
INK_MAX = 0.17
TIDY = True
CRUMBS = 4
GREEN_DARK, GREEN, GREEN_LIGHT, LIME = (36, 94, 78), (72, 146, 64), (122, 196, 62), (188, 230, 100)
BLUE, BLUE_DARK, BLUE_LIGHT, SKY, SCALE = (62, 104, 164), (46, 78, 130), (110, 158, 218), (142, 214, 234), (12, 32, 44)
ROLES = rig_moves.ROLES
LEGS = []

# La strada: dal muso, giu' per collo e busto, fino alla punta della coda.
NECK = [("n2", "n1"), ("n1", "s3"), ("s3", "s2"), ("s2", "s1"), ("s1", "body")]
UP = [(98, 233), (79, 206), (78, 176), (107, 145), (127, 108), (114, 80), (90, 67), (66, 74)]
DOWN = [(98, 233), (117, 241), (136, 242), (151, 233), (162, 219), (168, 204), (161, 190), (148, 181), (134, 183), (124, 191), (121, 202), (127, 211), (137, 214), (145, 209), (144.5, 201), (138, 201)]
RISE = ["s1", "s2", "s3", "s4", "n1", "n2"]
TAIL = [f"c{i}" for i in range(1, 16)]
PETALS = {"p_a": ((88, 44), (82, 4)), "p_b": ((98, 34), (98, 9)), "p_h": ((112, 38), (130, 5)), "p_i": ((122, 46), (145, 21)), "p_j": ((128, 48), (163, 36)),
          "p_k": ((126, 53), (150, 50)), "p_l": ((121, 67), (158, 63)), "p_m": ((119, 70), (133, 82)), "p_d": ((90, 56), (72, 40)), "p_g": ((109, 60), (100, 72))}
BONES = [("body", None, (98, 233), (98, 210))]
BONES += [(name, ("body", *RISE)[i], UP[i], UP[i + 1]) for i, name in enumerate(RISE)]
BONES += [("head", "n2", (66, 76), (30, 122)), ("lid", "head", (50, 82), (50, 99))]
BONES += [(name, ("body", *TAIL)[i], DOWN[i], DOWN[i + 1]) for i, name in enumerate(TAIL)]
BONES += [("vine_a", "s4", (108, 143), (134, 122)), ("vine_b", "s4", (120, 112), (104, 122))]
BONES += [("bloom", "n1", (108, 70), (110, 40))] + [(name, "bloom", *at) for name, at in PETALS.items()]
BONES += [("l1a", "s4", (134, 76), (172, 58)), ("l1b", "l1a", (172, 58), (208, 50)), ("l1c", "l1b", (208, 50), (231, 70)),
          ("l2a", "s4", (134, 84), (176, 80)), ("l2b", "l2a", (176, 80), (208, 90)), ("l2c", "l2b", (208, 90), (216, 120)),
          ("l3a", "s4", (136, 94), (166, 106)), ("l3b", "l3a", (166, 106), (190, 128)), ("l3c", "l3b", (190, 128), (187, 167)),
          ("l4a", "s4", (144, 114), (158, 132)), ("l4b", "l4a", (158, 132), (164, 156))]
STEMS = {"m1": [(40, 79), (33, 66), (36, 57)], "m2": [(46, 70), (52, 54), (51, 38)], "m3": [(61, 54), (61, 28), (72, 11)],
         "m4": [(62, 72), (72, 65), (84, 61)], "m5": [(62, 81), (76, 74), (95, 76)], "m6": [(61, 95), (72, 87), (86, 91)], "m7": [(88, 142), (85, 122), (91, 94)]}
for stem, (a, b, c) in STEMS.items():
    BONES += [(stem + "a", "s3" if stem == "m7" else "head", a, b), (stem + "b", stem + "a", b, c)]
# I due viticci dell'abbraccio sono due copie della coda del disegno (stessi colori, stessa punta a ricciolo): nascono dentro
# il petto, dietro ai viticci. Da fermo sono piccoli come un punto, poi crescono e si srotolano. HOLD = di quanto si sposta la radice.
WRAPS = {"w1": "s3", "w2": "s2"}
JOINTS = "abcdefghij"
for wrap, up in WRAPS.items():
    BONES += [(wrap + c, wrap + JOINTS[i - 1] if i else up, DOWN[5 + i], DOWN[6 + i]) for i, c in enumerate(JOINTS)]
# Il viticcio della schiena: continua quello del busto fin sotto le ninfee, e copre l'attacco delle foglie quando si chiudono.
NAPE = [(143, 113), (143.6, 104), (142, 94), (138.6, 85), (132.6, 77), (124, 70), (113, 64), (104, 60)]
BONES += [("wnape_a", "s4", (143, 113), (133, 78)), ("wnape_b", "n1", (133, 78), (108, 62))]
LOOSE = [(stem + "a", 0.22, 90.0, 5.5) for stem in STEMS] + [(stem + "b", 0.3, 70.0, 5.0) for stem in STEMS]
LOOSE += [(leaf, *how) for leaf, how in (("l1b", (0.12, 70.0, 7.0)), ("l1c", (0.2, 60.0, 6.0)), ("l2b", (0.12, 70.0, 7.0)), ("l2c", (0.2, 60.0, 6.0)), ("l3b", (0.12, 70.0, 7.0)), ("l3c", (0.2, 60.0, 6.0)), ("l4b", (0.2, 65.0, 6.0)))]

STEM_CUT = {
    "m1": [(30, 52), (41, 52), (41.5, 61), (36.5, 64), (36.5, 69), (41, 72.5), (41, 80), (37.7, 80), (36, 76), (31, 71), (30, 62)],
    "m2": [(46, 31), (57, 31), (57, 44), (53.5, 47), (55.5, 51), (55.5, 57), (50, 61.5), (48.6, 67), (48.6, 70), (44, 72), (43, 62), (48, 57), (50, 52), (47, 45)],
    "m3": [(58, 6), (77, 6), (77, 14), (68, 15), (66, 21), (64, 21), (64, 24), (71, 23), (71, 38), (64, 38), (64, 47), (65, 49), (62, 53), (59, 52), (57, 20)],
    "m4": [(61.6, 73), (61.6, 69), (67, 66), (73, 63.4), (76, 60.8), (79, 57.5), (87.5, 57.5), (88, 62), (85, 64.2), (80, 65.2), (77, 64), (72, 67.3), (66, 70.2)],
    "m5": [(61.6, 82), (62, 77.5), (65, 74.5), (69, 72), (79, 71), (84, 74), (87, 75.6), (89, 73), (93, 71.6), (98, 74), (98, 79), (92, 80), (86, 80), (80, 79), (75, 76.4), (68, 77.2), (64.4, 81.5)],
    "m6": [(61, 96), (61, 92.6), (69, 86.4), (76, 84.6), (81, 86.4), (86, 88.2), (88.6, 90), (89, 97), (84.5, 95.4), (81, 92), (74, 91), (69, 91), (64.5, 93), (62, 97)],
    "m7": [(86.5, 89.5), (90, 89.5), (92, 92), (93.5, 95), (95.4, 99), (95.4, 111), (93, 115), (90, 118), (87, 121), (86, 128), (88, 134), (91.6, 139), (91.6, 145), (86, 145), (85, 137), (84, 129), (81.6, 126), (83, 119), (88, 114), (86, 111), (86, 105), (90, 103), (90, 97), (88.6, 97)]}
STEM_ROOT = {"m1": [[(37, 78), (41, 77), (45, 84), (41, 88)]], "m2": [[(44, 69), (49, 68), (52, 74), (46, 78)]], "m3": [[(58, 51), (63, 51), (66, 58), (60, 62)]], "m7": [[(88, 93), (89.6, 89), (92.6, 92), (92.4, 97), (89.6, 97)]]}
FLOWER = [(71, 40), (72, 37), (74, 38), (76, 41), (80, 41), (79, 36), (78, 31), (76, 29), (74.5, 28), (74.5, 24), (75.5, 22), (75.5, 17), (77, 15), (78, 12), (79, 10), (79.3, 3), (80.3, 3), (80.3, 1.5), (82, 1.5), (82, 3), (84.6, 3), (85.4, 6), (89, 6.6), (91, 9), (92, 12), (93, 15.4), (94, 15.4), (96, 11), (96, 8), (100, 7.6), (102, 11), (103.4, 16), (104, 19.4), (106, 19.4), (106, 17.6), (109, 15.6), (110, 12.6), (115, 10), (120, 7.6), (125, 5), (127, 3), (132, 3), (132, 17), (130, 19), (130, 22.6), (133, 21), (137, 19), (146.4, 19), (146.4, 24), (144, 28), (142.4, 30), (156, 30), (161, 32.6), (165.6, 34.6), (165.6, 37), (162, 40.6), (157, 43.6), (144, 44), (140, 46), (140, 48), (150, 48), (151.6, 50), (151.6, 53), (147, 57.4), (145.4, 59), (145.4, 60.4), (148, 62), (150, 63), (155, 62.6), (157, 60), (158.6, 60), (159.6, 65), (157, 68.4), (152, 71.6), (148, 74.6), (144, 75), (131.5, 75), (131, 79), (135, 80), (135, 82.6), (132, 84.2), (124, 84.2), (120, 82), (117, 78.4), (115, 75), (106, 74.6), (103, 72.6), (100, 69.4), (97, 67.6), (93, 65.4), (92, 62), (91.4, 60.6), (90, 58.6), (80, 57.6), (78, 55), (75, 52.6), (73, 50.6), (72, 46), (71, 43)]
PETAL_CUT = [
    ("p_d", [(70, 36), (80, 41.6), (84, 43.6), (86.6, 47), (87.6, 53), (90, 57), (92, 60), (80, 59), (70, 50)]),
    ("p_g", [(92, 62), (98, 58.6), (104, 57), (110.4, 57), (110.4, 66), (113.4, 72), (113.4, 76), (104, 76), (92, 67)]),
    ("p_m", [(117.4, 66.8), (119, 69), (125, 70.4), (130, 75), (136, 79), (136, 85), (120, 85), (113.4, 76), (113.4, 72), (117.4, 71)]),
    ("p_l", [(118, 69), (118.6, 66), (127, 65), (133, 61.4), (138, 59.6), (144, 59.6), (150, 63), (160, 59), (160, 68), (145, 77), (131, 76), (125, 70)]),
    ("p_k", [(126, 54.6), (126, 48.6), (140, 47.6), (153, 47.6), (153, 54), (146, 59), (136.4, 58.6), (135, 55)]),
    ("heart", [(82, 21), (85, 21), (88, 25), (91, 29.6), (95, 28), (99, 30), (103.4, 27), (105, 23.4), (111, 23.4), (112.4, 28), (118.4, 27), (118.6, 38), (124, 37), (127.4, 38), (127.4, 48), (126, 48.6), (126, 54.6), (135, 55), (136.4, 58.6), (133, 61.4), (127, 65), (118.6, 66), (117.4, 66.8), (117.4, 71), (113.4, 72), (110.4, 66), (110.4, 57), (104, 57), (98, 58.6), (92, 62), (90, 57), (87.6, 53), (86.6, 47), (84, 43.6), (82, 41)]),
    ("p_b", [(94, 16), (95.6, 6), (101, 6), (104, 19), (104.6, 24), (103, 28), (99, 30), (95, 28)]),
    ("p_a", [(74, 0), (90, 0), (94, 17), (94, 30), (91, 29.6), (88, 25), (85, 21), (82, 21), (82, 42), (74, 32)]),
    ("p_i", [(118, 38), (118, 34), (122, 29), (126, 26), (138, 18), (148, 18), (142.6, 31), (138, 33), (135.6, 38), (132.6, 42.6), (128, 47), (127, 37)]),
    ("p_j", [(127, 48), (132.6, 42.6), (135.6, 38), (138, 33), (142.6, 31), (158, 29), (167, 36), (158, 45), (143, 46), (138, 48)]),
    ("p_h", None)]
# I sei tagli del corpo, da quello davanti a quello dietro. La coda e' in cinque pezzi solo perche', stringendosi, ognuno passi sopra al giro di prima.
CORPS = [
    ("head", [(20, 60), (40, 70), (58, 40), (66, 34), (73, 36), (76, 52), (76, 60), (74, 72), (72, 80), (72, 96), (56, 106), (44, 130), (20, 130)]),
    ("tail_e", [(141, 206), (141, 220), (150, 216), (150, 194), (132, 194), (132, 206)]),
    ("tail_d", [(128, 206), (119, 216), (128, 222), (141, 220), (141, 206)]),
    ("tail_c", [(133.4, 178), (133.4, 192), (128, 200), (128, 206), (119, 216), (112, 210), (112, 184), (122, 176)]),
    ("tail_b", [(154, 219.4), (180, 219.4), (180, 170), (133.4, 170), (133.4, 192), (150, 194), (158, 200)]),
    ("tail_a", [(111, 228), (91, 247), (100, 256), (180, 256), (180, 219.4), (154, 219.4), (140, 226)]),
    ("vine_a", [(131, 92), (135, 92), (144, 104), (146, 114), (144, 119), (138, 127), (126, 135), (114, 142), (98, 148), (88, 150), (78, 153), (70, 158), (66, 162), (62, 166), (56, 172), (56, 164), (64, 154), (76, 147.6), (92, 143.4), (106, 140.6), (118, 134), (128, 126), (133.6, 117), (135, 110), (133, 102)]),
    ("vine_b", [(112.6, 77), (118, 79.6), (124, 86), (127.4, 94), (126.4, 102), (121, 109), (117, 115), (108, 121.6), (103, 127), (101, 134), (99.6, 140), (94, 140), (94, 132), (96, 126), (102, 118.4), (112, 111.6), (117.6, 105), (119, 98), (118.4, 90), (115, 84), (110, 79)]),
    ("leaf2", [(130, 76), (142, 75), (158, 75.4), (172, 70.6), (190, 69), (230, 90), (230, 124), (212, 124), (212, 100), (200, 88), (182, 88), (166, 92.4), (152, 91.4), (142, 86.6), (134, 82)]),
    ("leaf3", [(134, 82), (142, 86.6), (152, 91.4), (166, 92.4), (178, 96), (204, 130), (204, 174), (180, 174), (180, 160), (190, 148), (184, 130), (168, 124), (156, 116), (149, 110), (144, 101), (138, 94), (132, 86)]),
    ("leaf1", [(140, 75), (158, 75.4), (172, 70.6), (179, 70), (200, 54), (226, 62), (229, 73), (236, 73), (236, 44), (180, 44), (158, 63), (150, 73)]),
    ("leaf4", [(145.4, 103), (149, 110), (153, 113.6), (170, 130), (170, 160), (160, 160), (160, 146), (152, 136), (145.4, 130)]),
    ("body", None)]
WINDOWS = [[(128, 101), (132, 104), (135, 110), (133.6, 117), (128, 126), (118, 134), (106, 140.6), (101, 140), (101, 134), (103, 127), (108, 121.6), (117, 115), (121, 109), (126.4, 102)],
           [(101, 147), (114.6, 143), (113, 147), (109, 153), (103, 157.6), (101, 157)], [(69, 170), (69, 165), (76, 158), (82, 153), (91.6, 151.6), (91.6, 163), (80, 166)]]
SOUL = [(130, 94), (140, 104), (141, 116), (132, 130), (118, 143), (112, 153), (102, 161), (92, 168), (72, 176), (62, 174), (62, 164), (72, 153), (92, 143), (94, 130), (104, 116), (116, 106), (122, 97)]
SCALES = [[(116, 112), (128, 109), (138, 109)], [(108, 121), (128, 121.6), (136, 120)], [(128, 98), (128.6, 124)], [(118, 110), (117, 122), (113.6, 134), (112, 142)], [(100, 134), (110, 136), (122, 133)], [(98, 146), (112, 148)], [(92, 142), (92, 166)], [(78, 150), (79, 162), (82, 170)], [(66, 160), (78, 158), (92, 163), (104, 158)]]


def green(c):
    return (c[..., 1] > c[..., 2] * 1.1) & (c[..., 1] > 0.2)


def paint_holes(src):
    """Quello che il ritaglio si e' mangiato perche' chiaro come lo sfondo: la perlina dello stame sotto il mento e i forellini nelle righe."""
    x, y = grid()
    bead = (poly_mask(smooth_shape([(81.6, 90), (84, 88.4), (87, 89.4), (88.6, 92), (88, 95), (85.4, 94.6), (82.6, 92.6)])) > 0.5) & (src[..., 3] < 0.5)
    light = np.clip(1.15 - 0.16 * np.abs(x - 86) - 0.12 * np.abs(y - 91.5), 0.45, 1.0)[..., None]
    tone = np.array([0.86, 0.91, 0.98]) * light + np.array([0.30, 0.45, 0.36]) * (1 - light)
    src[bead, :3], src[bead, 3] = tone[bead], 1.0
    for spot in ([(74, 88), (79, 88), (79, 92), (74, 92)], [(83, 86.6), (86, 86.6), (86, 89), (83, 89)], [(148, 108), (150, 108), (151.6, 110), (149, 110.6)]):
        hole = (poly_mask(spot) > 0.5) & (src[..., 3] < 0.5)
        if spot[0][0] != 74:
            src[hole, :3], src[hole, 3] = np.array(INK) / 255.0, 1.0


def close_pins(src):
    """I forellini di uno o due punti dentro la figura si chiudono col colore che hanno attorno."""
    from rig_dots import loose
    hole = src[..., 3] < 0.5
    for spot in loose(hole)[1:]:
        if len(spot) <= 30:
            y, x = spot[:, 0], spot[:, 1]
            box = np.s_[max(y.min() - 2, 0):y.max() + 3, max(x.min() - 2, 0):x.max() + 3]
            full = src[box][..., 3] > 0.5
            src[y, x, :3], src[y, x, 3] = np.median(src[box][full][:, :3], 0), 1.0


def build_parts(src):
    paint_holes(src)
    close_pins(src)
    new = lambda name, bones, ink=INK: Part(name, bones, BLOCK, ink)
    whole = src[..., 3] > 0.5
    stems = {}
    taken = np.zeros_like(whole)
    for name in ("m6", "m5", "m4", "m3", "m2", "m1", "m7"):
        mask = (poly_mask(STEM_CUT[name]) > 0.5) & whole & ~taken
        taken |= mask
        stems[name] = new(name, [name + "a", name + "b"]).reach(*[smooth_shape(p) for p in STEM_ROOT.get(name, [])], keeps=True, like=green, line=1.2, grow=0.0)
        stems[name].take_mask(src, mask)
    flower = (poly_mask(FLOWER) > 0.5) & whole & ~taken
    petals = {name: new(name, ["bloom" if name == "heart" else name], NAVY) for name, _ in PETAL_CUT}
    pale = lambda c: c[..., 2] > 0.6
    root = lambda *pts: smooth_shape(pts)
    petals["p_a"].reach(root((78, 40), (80, 24), (92, 24), (95, 38), (92, 50), (84, 50)), like=pale, line=1.4, shade=0.95)
    petals["p_b"].reach(root((94, 28), (95, 22), (103, 22), (104, 30), (101, 40), (96, 40)), like=pale, line=1.4, shade=0.95)
    petals["p_h"].reach(root((106, 24), (112, 18), (124, 22), (122, 34), (116, 44), (108, 42), (106, 34)), like=pale, line=1.4, shade=0.95)
    petals["p_i"].reach(root((118, 38), (122, 30), (134, 30), (134, 42), (127, 52), (119, 50)), like=pale, line=1.4, shade=0.95)
    petals["p_j"].reach(root((126, 46), (132, 38), (142, 34), (144, 44), (134, 50), (126, 53)), like=pale, line=1.4, shade=0.95)
    # Il fondo delle ninfee, sotto i petali che si alzano: una coppa di petali bassi, disegnata a mano.
    petals["heart"].reach(line=1.4).fill(root((82, 44), (92, 48), (112, 48), (130, 48), (133, 56), (128, 67), (118, 73), (104, 71), (92, 63), (84, 54)), (146, 196, 226))
    for spot, tone in (((104, 62), (190, 222, 238)), ((123, 62), (176, 212, 234)), ((92, 54), (120, 176, 216))):
        petals["heart"].fill(ellipse(*spot, 7, 5), tone)
    for line in ([(92, 48), (94, 56), (101, 66), (106, 71)], [(110, 58), (111, 66), (114, 72)], [(116, 66), (122, 68), (126, 68)], [(124, 56), (130, 58), (131, 62)]):
        petals["heart"].stroke(curve(line), 1.1, NAVY)
    for name, less in (("p_d", 0), ("p_g", 0), ("p_m", 0), ("p_l", 0), ("p_k", 0)):
        petals[name].reach(like=pale, line=1.4)
    rig_cut.share(src, [(petals[name], shape) for name, shape in PETAL_CUT], ink_max=0.5, wide=1.7, crumb=4.0, without=~flower)
    # Il resto: viticci, foglie, testa.
    bones = {"head": ["n2", "head"], "body": RISE, "vine_a": ["vine_a", *RISE], "vine_b": ["vine_b", *RISE], "leaf1": ["l1a", "l1b", "l1c"], "leaf2": ["l2a", "l2b", "l2c"], "leaf3": ["l3a", "l3b", "l3c"], "leaf4": ["l4a", "l4b"]}
    corps = {name: new(name, bones.get(name, TAIL)) for name, _ in CORPS}
    core = new("core", RISE)
    core.fill(SOUL, BLUE)
    for spot, tone in ([ellipse(124, 115, 4.5, 5), BLUE_LIGHT], [ellipse(108, 130, 5, 5), BLUE_DARK], [ellipse(85, 158, 6, 5), BLUE_LIGHT], [ellipse(134, 113, 4, 8), BLUE_DARK], [ellipse(73, 166, 5, 4), BLUE_LIGHT], [ellipse(106, 151, 4, 4), BLUE_LIGHT]):
        core.fill(spot, tone)
    for line in SCALES:
        core.stroke(curve(line), 1.2, SCALE)
    # Il collo sotto le ninfee: gli stessi viticci, che continuano.
    corps["body"].fill(smooth_shape([(70, 58), (80, 51), (94, 50), (108, 56), (122, 66), (132, 78), (136, 91), (128, 92), (116, 78), (100, 68), (88, 62), (74, 62)]), GREEN_DARK)
    corps["body"].fill(ellipse(93, 76, 8, 6), GREEN)
    corps["body"].fill(ellipse(130, 80, 7, 6), GREEN_DARK)
    for line, wide, tone in (([(76, 58), (90, 56), (104, 60), (118, 71), (127, 84), (129, 94)], 6.0, GREEN), ([(80, 56), (94, 55), (108, 61), (120, 71), (127, 82)], 2.4, GREEN_LIGHT), ([(76, 62), (90, 61), (103, 66), (116, 77), (123, 88)], 1.3, (12, 40, 34)), ([(84, 53), (98, 54), (112, 60), (124, 71), (131, 84)], 1.3, (12, 40, 34)), ([(92, 64), (102, 69), (112, 78)], 3.0, GREEN)):
        corps["body"].stroke(curve(line), wide, tone)
    leaf = lambda name, *shapes: corps[name].reach(*[smooth_shape(s) for s in shapes], like=green, line=1.6, shade=0.92)
    leaf("leaf1", [(129, 76), (132, 71), (145, 64), (158, 62), (166, 70), (150, 79), (134, 81)])
    leaf("leaf2", [(129, 84), (132, 79.5), (146, 76), (150, 82), (146, 88), (133, 89)])
    leaf("leaf3", [(131, 94), (134, 89), (148, 91), (152, 104), (139, 101)])
    leaf("leaf4", [(139, 113), (143, 108.6), (150, 108), (156, 114), (150, 128), (142, 119)])
    corps["body"].reach(smooth_shape([(60, 60), (74, 52), (90, 60), (90, 80), (86, 90), (74, 88.6), (62, 88), (56, 76)]), [(84, 130), (93, 126), (94, 146), (82, 146)],
                        [(144, 119), (138, 127), (126, 135), (114, 142), (98, 148), (88, 150), (78, 153), (76, 150.6), (90, 146.6), (112, 138.6), (126, 131), (136, 123.6), (141, 117)], [(112, 78), (115, 84), (118.4, 90), (119, 98), (117.6, 105), (112, 111.6), (102, 118.4), (96, 126), (94, 132), (98, 132), (100, 127), (106, 120), (116, 112), (122, 104), (122, 90), (117, 80)], like=green, line=1.5, shade=0.94)
    corps["head"].reach(smooth_shape([(38, 84), (38, 74), (46, 66), (60, 50), (66, 48), (68, 60), (52, 80)]), smooth_shape([(58, 80), (62, 68), (76, 62), (78, 74), (66, 82)]), [(58, 62), (76, 58), (76, 90), (60, 96)], like=green, outlined=False)
    corps["head"].stroke([(61, 98), (65, 94), (70, 91), (77, 90.6)], 1.6)
    # Sotto ogni taglio di traverso il pezzo dietro continua un poco: i pesi sono gli stessi, quindi il taglio non si vede.
    for name, shape in (("tail_a", [(152, 224), (152, 212), (174, 212), (174, 224)]), ("tail_b", [(138, 176), (127, 176), (127, 194), (138, 194)]), ("tail_c", [(116, 206), (124, 216), (134, 216), (132, 206)]), ("tail_d", [(140, 206), (140, 218), (147, 216), (147, 206)])):
        corps[name].reach(shape, like=green, outlined=False, shade=1.0)
    corps["body"].reach([(106, 226), (118, 238), (104, 252), (88, 244)])
    windows = np.any([poly_mask(p) > 0.5 for p in WINDOWS], 0)
    blue = src[..., 2] > src[..., 1] * 1.08
    cuts = [(corps[name], shape) for name, shape in CORPS]
    rig_cut.share(src, cuts[:-1] + [(core, windows & blue), cuts[-1]], ink_max=0.17, wide=1.9, crumb=6.0, without=taken | flower)
    core.reach(outlined=False)
    corps["body"].outlined = True
    # Ogni pezzo di coda da copiare, col vicino che continua un poco sotto: il taglio non si vede.
    wraps = []
    ring = {name: corps[name].real[..., 3] > 0.5 for name in ("tail_a", "tail_b", "tail_c", "tail_d", "tail_e")}
    x, y = grid()
    for wrap in WRAPS:
        for before, name, after in (("tail_a", "tail_b", "tail_c"), ("tail_b", "tail_c", "tail_d"), ("tail_c", "tail_d", "tail_e"), ("tail_d", "tail_e", None)):
            near = near_to(ring[name], 3.5)
            mask = ring[name] | (near & ring[before]) | (near & ring[after] if after else False)
            if name == "tail_b":
                mask = mask & (y < 211)
            part = new(f"show_{wrap}_{name[5:]}", [wrap + c for c in JOINTS])
            part.under = src.copy()
            part.under[..., 3] *= mask
            wraps.append(part)
    nape = new("show_nape", ["wnape_a", "wnape_b"])
    # L'ombra sotto il viticcio: chiude la fessura col collo e copre le radici delle foglie.
    for px, py, deep in ((139, 92, 3.0), (134, 84.6, 5.0), (128, 78.6, 6.6), (121, 74.4, 7.0), (114, 71, 6.4), (107, 67, 5.0)):
        nape.fill(ellipse(px, py, deep, deep, 16), GREEN_DARK)
    for wide, tone, off in ((10.4, INK, 0.0), (8.0, GREEN_DARK, 0.0), (5.4, GREEN, -0.7), (2.6, GREEN_LIGHT, -1.0)):
        line = curve(NAPE, 10)
        if tone is GREEN_LIGHT:
            line = line[len(line) // 6: len(line) * 2 // 3]
        for i, (px, py) in enumerate(line):
            nape.fill(ellipse(px - off * 0.8, py + off, wide / 2, wide / 2, 14), tone)
    lid = new("lid", ["lid"])
    lid.fill([(43.5, 98), (45, 92), (47, 87), (51, 82.6), (55, 81.6), (55.4, 91.6), (52, 95.4), (47, 99.4)], BLUE)
    lid.stroke([(44.6, 98.6), (49, 96.6), (54, 92.4)], 1.7)
    p, c, s = petals, corps, stems
    # Pezzi cuciti fra loro stanno su fogli vicini: la camera guarda un po' dall'alto, e fra due fogli lontani il taglio fa uno scalino.
    parts = [c["leaf4"], c["leaf1"], c["leaf3"], c["leaf2"], p["p_a"], p["p_h"], p["p_b"], s["m1"], s["m2"], s["m3"], *wraps, core, c["body"], c["vine_b"], c["tail_a"], nape, c["vine_a"], c["head"], lid,
             c["tail_b"], c["tail_c"], c["tail_d"], c["tail_e"], s["m7"], s["m6"], s["m5"], s["m4"], p["p_j"], p["p_i"], p["heart"], p["p_k"], p["p_l"], p["p_m"], p["p_g"], p["p_d"]]
    sweep(src, parts)
    return parts


def along(points, names, at, part=(0, 99)):
    """Quanto ogni punto segue ogni osso di una fila, secondo dove sta lungo la strada: a cavallo di una giuntura meta' e meta'.
    part = quale tratto della strada guardare (nella spirale il giro accanto e' vicino, ma e' un altro pezzo di coda)."""
    joints = np.array(points, float)
    dense, where = [], []
    for i in range(len(joints) - 1):
        for k in range(12):
            dense.append(joints[i] + (joints[i + 1] - joints[i]) * k / 12)
            where.append(i + k / 12)
    dense, where = np.array(dense + [joints[-1]]), np.array(where + [len(joints) - 1.0])
    kept = (where >= part[0]) & (where <= part[1])
    dense, where = dense[kept], where[kept]
    # La posizione lungo la strada e' una media dei punti vicini: niente salti dentro le curve.
    far = ((at[:, None] - dense[None]) ** 2).sum(-1)
    near = np.exp(-(far - far.min(1, keepdims=True)) / 14.0) * (np.abs(where[None] - where[far.argmin(1)][:, None]) < 1.6)
    u = (near * where).sum(1) / near.sum(1)
    w = np.stack([np.clip(1.0 - np.abs(np.clip(u - 0.5, 0, len(names) - 1) - i), 0, 1) for i in range(len(names))], 1)
    return w


def weigh(part, w):
    if part.name == "show_nape":
        w.chain(part.bones, 6.0)
        return
    if part.name.startswith("show_"):
        span = {"b": (-1, 4), "c": (2, 7), "d": (5, 9), "e": (7.4, 10)}[part.name[-1]]
        for k, share in enumerate(along(DOWN[5:], part.bones, w.p, span).T):
            w.put(part.bones[k], share)
        return
    if part.name.startswith("tail"):
        spine(w, {"tail_a": (0, 5.4), "tail_b": (3.6, 9), "tail_c": (7, 12), "tail_d": (10, 14), "tail_e": (12.4, 15)}[part.name])
        return
    if part.name in ("head", "body", "core", "vine_a", "vine_b"):
        spine(w)
        if part.name.startswith("vine"):
            # In mezzo il viticcio si puo' scostare da solo, ai capi resta cucito.
            x, y = w.x, w.y
            free = 0.9 * step(74, 104, x) * (1 - step(130, 142, x + 0.4 * np.maximum(108 - y, 0))) if part.name == "vine_a" else 0.9 * step(84, 108, y) * (1 - step(120, 138, y))
            w.w *= (1 - free)[:, None]
            w.add(part.name, free)
        return
    w.chain(part.bones, 4.0)


def spine(w, tail=None):
    """Collo, busto e coda: una strada sola, dalla testa alla punta."""
    if tail:
        for name, share in zip(TAIL, along(DOWN, TAIL, w.p, tail).T):
            w.put(name, share)
        # Al taglio col busto le due meta' devono seguire le stesse ossa.
        if tail[0] > 0:
            return
        root = 1 - step(0, 18, (w.x - 101) * 0.9 + (w.y - 237) * 0.44)
        w.w *= (1 - root)[:, None]
        w.add("body", root)
        return
    head = 1 - step(62, 82, w.x - 0.15 * (w.y - 75) + 60 * step(104, 124, w.y) * step(30, 50, w.x))
    head = np.maximum(head, (w.x < 58) & (w.y < 128))
    for name, share in zip(RISE, along(UP, RISE, w.p).T):
        w.put(name, share * (1 - head))
    w.put("head", head)
    root = step(-22, 0, (w.x - 101) * 0.9 + (w.y - 237) * 0.44) * step(200, 222, w.y)
    w.w *= (1 - root)[:, None]
    w.add("body", root)
    # Oltre il taglio il busto finisce sotto la coda, e deve piegarsi come lei: se no il suo bordo spunta come uno spigolo.
    past = root * step(0, 18, (w.x - 101) * 0.9 + (w.y - 237) * 0.44)
    w.w *= (1 - past)[:, None]
    for name, share in zip(TAIL, along(DOWN, TAIL, w.p, (0, 5.4)).T):
        w.add(name, share * past)


def clips():
    made = rig_seahorse_garden.clips(Float(BONES, hip=(98, 233), shoulder=(98, 233), middle=(104, 140)))
    rim = [((60, 205), "s1"), ((78, 232), "body"), ((100, 246), "body"), ((57, 175), "s2"), ((131, 253), "c2"), ((150, 244), "c4"), ((165, 224), "c5"), ((175, 208), "c5"), ((167, 192), "c6"), ((150, 176), "c7"), ((130, 180), "c9"), ((118, 198), "c10"), ((126, 215), "c12"), ((146, 212), "c14"), ((149, 204), "c14"), ((134, 197), "c15"), ((143, 195), "c15"), ((149, 201), "c15"),
           ((24, 120), "head"), ((31, 126), "head"), ((60, 101), "head"), ((198, 158), "l3c"), ((165, 157), "l4b"), ((215, 122), "l2c"), ((137, 145), "s4"), ((104, 170), "s3")]
    made = off_ground(made, BONES, PICTURE, room=-1.0, extra=rim)
    # Con la coda dritta la punta sta un filo piu' giu' dell'ultimo osso: quando la pianta si alza di quel tanto.
    lift = made["posa"]["tracks"]["body.y"]
    lift += np.interp(np.linspace(0, 1.15, len(lift)), [0.38, 0.5, 0.62, 0.74], [0, 11, 11, 0])
    return made
