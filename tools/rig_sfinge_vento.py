"""Ricetta della sfinge, stadio 3: la statua cava con le ali di sabbia, che soffia dai buchi delle zampe.
Gli sbuffi sono pezzi loro: escono e rientrano. Si sforna con python3 tools/rig_bake.py sfinge_vento."""

import numpy as np

import rig_heavy
import rig_moves
import rig_sphinx_wind
from rig_core import RES, Part, near_to, nearest, poly_mask, smooth_shape, step
from rig_four import Four
from rig_moves import RATE

NAME = "sfinge_3"
PICTURE = "sfinge_3"
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
BLOCK = 1.0
INK = (6, 5, 4)
INK_MAX = 0.12
SPUR = 6.0
TIDY = True
SAND, EDGE = (222, 199, 148), (40, 20, 14)

# Gli sbuffi: osso a cui stanno attaccati, bocca, punta, contorno.
PUFFS = {
    "puff1": ("fn1", (92, 154), (128, 132), [(88, 160), (90, 149), (98, 142), (112, 135), (128, 127), (134, 130), (128, 139), (112, 148), (98, 157)]),
    "puff2": ("hn1", (158, 148), (194, 128), [(155, 152), (160, 142), (170, 135), (182, 129), (200, 124), (200, 133), (182, 143), (166, 150)]),
    "puff3": ("ff3", (48, 212), (76, 184), [(46, 216), (50, 206), (62, 192), (69, 184.5), (78, 185), (79, 192), (72, 201), (56, 214)]),
    "puff4": ("fn3", (92, 220), (138, 186), [(88, 224), (91, 213), (102, 206), (122, 196), (136, 185), (142, 184), (144, 190), (132, 202), (106, 217)]),
    "puff5": ("hn3", (176, 212), (206, 186), [(173, 215), (180, 207), (188, 195), (198, 185), (212, 182), (210, 193), (196, 205), (184, 214)]),
}
BONES = [
    ("body", None, (120, 146), (90, 140)),
    ("hips", "body", (142, 146), (168, 146)),
    ("chest", "body", (102, 146), (66, 140)),
    ("head", "chest", (62, 106), (16, 94)),
    ("cloth", "head", (72, 70), (62, 108)),
    ("scarf", "chest", (66, 106), (48, 140)),
    ("lid_far", "head", (17, 72), (17, 87)),
    ("lid_near", "head", (44, 76), (44, 91)),
    ("wn1", "body", (112, 116), (142, 84)),
    ("wn2", "wn1", (142, 84), (184, 62)),
    ("wn3", "wn2", (184, 62), (236, 40)),
    ("wf1", "body", (92, 108), (104, 60)),
    ("wf2", "wf1", (104, 60), (144, 24)),
    ("wf3", "wf2", (144, 24), (196, 10)),
    ("tail1", "hips", (168, 150), (188, 158)),
    ("tail2", "tail1", (188, 158), (212, 134)),
    ("fn1", "chest", (82, 142), (88, 184)),
    ("fn2", "fn1", (88, 184), (88, 222)),
    ("fn3", "fn2", (88, 222), (66, 244)),
    ("ff1", "chest", (34, 124), (50, 182)),
    ("ff2", "ff1", (50, 182), (46, 214)),
    ("ff3", "ff2", (46, 214), (22, 232)),
    ("hn1", "hips", (152, 146), (162, 180)),
    ("hn2", "hn1", (162, 180), (176, 212)),
    ("hn3", "hn2", (176, 212), (154, 228)),
    ("hf1", "hips", (124, 144), (124, 176)),
    ("hf2", "hf1", (124, 176), (128, 204)),
    ("hf3", "hf2", (128, 204), (108, 216)),
] + [(name, spec[0], spec[1], spec[2]) for name, spec in PUFFS.items()]
# Da elite: il passo pesante (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
LOOSE = [("cloth", 0.25, 180.0, 13.0), ("scarf", 0.2, 160.0, 12.0), ("wn2", 0.2, 130.0, 10.0), ("wn3", 0.4, 100.0, 8.0), ("wf2", 0.2, 130.0, 10.0), ("wf3", 0.4, 100.0, 8.0), ("tail1", 0.4, 110.0, 10.0), ("tail2", 0.7, 80.0, 8.0)]

HEAD = [(0, 80), (4, 50), (16, 28), (36, 19), (58, 23), (74, 37), (79.4, 46), (83.4, 56), (86.4, 66), (87.6, 76), (86.4, 84), (81, 91), (74, 94.6), (67, 102), (65.4, 110.6), (54, 112), (52.4, 104.6), (45, 106), (40.4, 108.6), (36, 112.6), (30, 115), (20, 114), (13, 108), (6, 108), (5, 90)]
SCARF = [(32.6, 113.6), (38, 111), (41, 107), (48, 103.6), (53, 102.6), (54, 111), (65, 110), (66.6, 102), (74, 94), (79, 90.6), (83, 94), (87, 102), (88.5, 104.6), (83, 106), (78.4, 110.6), (72.4, 117.6), (66.6, 124), (62.4, 131.4), (57.4, 138.6), (51, 143), (41, 143), (36.6, 139), (34, 133), (32.6, 131)]
WING_FAR = [(70, 40), (70, 32), (80, 22), (86, 8), (96, 2), (108, 2), (111, 10), (104, 19), (112, 17), (130, 11), (142, 2), (155, 0), (206, 0), (206, 22), (180, 29), (164, 31), (150, 31.6), (149, 36.6), (146, 39.2), (135, 44.4), (127, 50), (123, 58), (122, 66), (121, 85), (116, 93), (110, 101), (103, 105), (98.6, 109.6), (95, 106), (88.5, 104.6), (87, 102), (83, 94), (81, 91),
            (86.4, 84), (87.6, 76), (86.4, 66), (83.4, 56), (79.4, 46), (75, 40)]
WING = [(98.6, 109.6), (103, 105), (110, 101), (116, 93), (121, 85), (122, 66), (123, 58), (127, 50), (135, 44.4), (146, 39.2), (149, 36.6), (151, 33.4), (165, 32), (200, 26), (222, 12), (240, 14), (256, 24), (256, 90), (224, 97), (224, 108), (206, 110), (195, 117), (180, 122.4), (165, 119), (157, 122.6), (149, 122.4), (146, 125.6), (118, 125.6), (108, 125.4), (100, 121.4), (97, 114)]
FRONT = [(65.4, 129.4), (70, 124), (78, 121), (86, 121.4), (92, 124), (97, 130), (99.4, 137), (99.6, 145), (101.8, 155), (102.2, 165), (102.8, 174), (105.6, 180), (109.6, 186), (110, 198), (108, 204), (105.6, 211), (103.6, 217), (104.2, 223), (104.4, 238), (101.5, 247), (90, 253), (82, 258), (70, 256), (55, 252), (51, 245), (52.6, 236), (57, 232.4), (64, 231), (70, 228.2), (73.2, 225),
         (73.6, 212), (74, 198), (76.4, 193), (75, 186), (71.4, 181), (67, 177.4), (65, 172), (63, 165.6), (62.6, 150), (63, 138)]
FRONT_FAR = [(27, 113), (32.6, 113.6), (32.6, 131), (32.6, 152), (35.6, 160.4), (42, 168), (50, 174), (56, 178), (60, 181), (66.4, 181), (66.4, 192), (64.4, 201), (62, 212), (59.4, 222), (58.6, 231.6), (52.6, 236), (47, 241), (42, 244), (28, 244), (12, 239), (9, 232), (9, 222), (15, 217), (26, 213), (30.6, 205), (31, 186), (27.6, 174), (24, 160), (21.6, 150), (22, 138), (25, 128)]
HIND = [(133, 150), (131.4, 144), (133, 138), (138, 132.4), (146, 130.2), (154, 130.6), (159, 131), (163, 132), (168.4, 140), (172.4, 148), (172.6, 163), (176, 172), (180.4, 177), (187.4, 181), (189, 190), (188, 198), (186.6, 203), (189.4, 208), (192, 214), (192, 226), (186, 232), (178, 236), (160, 236), (149, 233), (144, 226), (144.6, 216), (149, 210), (158, 207.6), (158.4, 200),
        (155, 193.4), (148, 185), (143.4, 180.6), (141, 178), (140.6, 171), (139.6, 167), (136, 164.8), (133.4, 164.4), (132.6, 156)]
HIND_FAR = [(112, 175.4), (120, 171.4), (128, 170), (136, 170), (140.8, 170), (141, 180), (144.6, 183), (144.6, 209), (139, 215), (128, 223), (112, 224), (101, 223), (103.6, 217), (105.6, 211), (108, 204), (110, 198), (112, 186)]
TAIL = [(172.4, 148), (180, 147.4), (188, 147), (188, 136), (196, 126), (206, 126), (222, 122), (222, 150), (206, 158), (196, 163), (184, 165), (172.6, 163)]
LIGHT, SKIN, SKIN_DARK, SHADE = (230, 211, 173), (166, 116, 95), (147, 93, 76), (127, 77, 61)
# Le sagome intere, lungo il mezzo della riga di contorno: servono a rifare quello che sta sotto uno sbuffo o un altro pezzo.
LEG_FRONT = [(65.4, 134), (68, 126), (78, 121), (89, 122.6), (96, 131), (98.4, 143), (100.6, 156), (101, 172), (104, 180), (107.6, 187), (108, 197), (106, 204), (103.6, 211), (101.8, 218), (102, 226), (101, 242), (90, 249.4), (82, 253.6), (58, 249), (54.6, 243), (56, 236), (66, 232), (73, 227), (75.8, 220), (76, 206), (76.6, 197), (78.4, 191), (76, 185), (70.4, 178), (66, 170), (64.6, 160)]
LEG_FAR = [(24, 148), (28, 128), (40, 118), (56, 124), (65, 140), (66, 164), (64.6, 180), (64.2, 191), (62, 201), (59.8, 212), (57.4, 222), (56.4, 230), (49, 236), (41, 240.6), (28, 240.6), (14, 235), (12, 228), (14, 221), (24, 217), (32, 210), (33.4, 198), (33.6, 186), (30, 172)]
LEG_HIND = [(133.4, 156), (132.4, 144), (138, 133), (150, 130), (160, 132.6), (166, 141), (170.4, 150), (171.2, 160), (173.4, 170), (177, 176), (184, 180.4), (187, 187), (186.2, 197), (184.8, 202), (187, 209), (189.6, 216), (189.4, 225), (182, 230.6), (170, 232.6), (157, 232), (148.6, 228.6), (146.4, 221), (149, 213), (158, 210), (161, 206), (161, 199), (156.6, 191), (149, 181.6), (142.4, 173)]
LEG_HIND_FAR = [(106, 164), (108, 148), (122, 140), (134, 146), (138, 158), (138.4, 178), (142.4, 186), (142.4, 206), (137, 212.4), (127, 219.6), (112, 220.4), (103.4, 219.4), (102.4, 212.6), (108, 205), (114, 197.6), (117.6, 190), (114.6, 182), (110.6, 175)]
TRUNK = [(35, 134), (38, 116), (52, 104), (68, 104), (77, 110), (84, 105.2), (92, 105.4), (98, 111), (102, 119), (112, 123), (130, 123.8), (148, 123.6), (156, 128.6), (162, 134.6), (168, 145), (170.4, 156), (166, 165), (152, 167.4), (137, 166.8), (128, 166.2), (118, 168.4), (109, 174.4), (102, 177), (86, 179), (72, 179.4), (60, 178.6), (52, 173.4), (44, 167.2), (38, 159.6), (35, 151)]
WIND = [(125, 47), (114, 40), (96, 42), (82, 40), (72, 50), (70, 74), (72, 92), (82, 106), (96, 112), (112, 116), (126, 108), (132, 88), (132, 62)]


def limbs(front, front_far, hind, hind_far):
    """Le quattro zampe intere, coi colori del disegno: pelle chiara sulle cosce, scura in fondo, ombra per quella lontana."""
    hind_far.fill(LEG_HIND_FAR, SHADE, 3.8)
    front_far.fill(LEG_FAR, SKIN, 3.8)
    front_far.fill([(47, 172), (62, 176), (61.8, 191), (59.6, 201), (57.6, 212), (54, 222), (48, 214), (46, 200), (50, 186)], SKIN_DARK)
    hind.fill(LEG_HIND, SKIN, 3.8)
    hind.fill([(136, 146), (141, 135.6), (150, 133), (159, 135.6), (164.6, 145), (166, 164), (166, 186), (158, 188.6), (150, 178), (140, 162)], SAND)
    front.fill(LEG_FRONT, SKIN, 3.8)
    front.fill([(68, 132), (72, 125), (82, 122.6), (91, 126), (96, 138), (96.6, 162), (96, 176), (90, 187), (80, 188), (72, 176), (67.6, 160)], SAND)


def paint_trunk(body):
    """Il corpo che sta sotto fazzoletto, ali e cosce."""
    body.fill(TRUNK, SKIN, 3.8)
    body.fill([(66, 126), (80, 119.4), (98, 119), (112, 126), (134, 130), (156, 131), (164, 142), (160, 152), (136, 158), (104, 160), (98, 150), (80, 146), (64, 160), (62, 134)], SAND)
    body.stroke([(83, 108), (83, 113), (87, 118.6), (84, 127)], 1.2, (128, 82, 66))


def clean_limbs(src, puffs):
    """Attorno agli sbuffi il contorno delle zampe e' coperto di polvere: li' si ridisegna, e fra una zampa e l'altra si vuota."""
    shapes = [Part(name, [], 1.0, INK) for name in ("front", "front_far", "hind", "hind_far")]
    limbs(*shapes)
    front, front_far, hind, hind_far = [shape.painted() for shape in shapes]
    clean = np.zeros_like(front)
    for layer in (hind_far, front_far, hind, front):
        clean = np.where(layer[..., 3:] > 0.5, layer, clean)
    y, x = np.mgrid[0:src.shape[0], 0:src.shape[1]] / RES
    box = lambda x0, x1, y0, y1: (x > x0) & (x < x1) & (y > y0) & (y < y1)
    where = box(57, 79.6, 181.4, 215.6) | box(103, 120, 179, 209) | box(140.2, 151, 170.4, 198) | box(161, 172, 132.6, 149) | box(182.6, 190, 194, 212)
    loose = np.zeros_like(where)
    for name in ("puff2", "puff3", "puff4", "puff5"):
        mine, root = puffs[name], PUFFS[name][1]
        loose |= near_to(mine, 3.4) & (np.hypot(x - root[0], y - root[1]) > 9)
        where &= ~mine
    where |= loose & ~np.any(list(puffs.values()), 0)
    where &= ~((x > 172) & (y < 166))
    src[where] = clean[where]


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
    new = lambda name, bones: Part(name, bones, 1.0, INK).reach(outlined=False, grow=0.0, keeps=True)
    dark = src[..., :3].max(-1) < 0.35
    sandy = ~dark & (src[..., 0] - src[..., 2] > 0.14) & (src[..., 1] > 0.5) & (src[..., 3] > 0.2)
    blown = {name: (poly_mask(spec[3]) > 0.5) & sandy for name, spec in PUFFS.items()}
    puffs = {name: new(name, [name]).take_mask(src, mask) for name, mask in blown.items()}
    clean_limbs(src, blown)
    everything = [(0, 0), (256, 0), (256, 256), (0, 256)]
    still = src.copy()
    y, x = np.mgrid[0:src.shape[0], 0:src.shape[1]] / RES
    still[np.any(list(blown.values()), 0), 3] = 0.0

    wf = new("wing_far", ["wf1", "wf2", "wf3"]).take(still, WING_FAR)
    wf.fill(smooth_shape(WIND), (146, 178, 177), 3.6)
    for feather in ([(76, 56), (84, 47), (98, 46), (108, 52), (98, 60), (82, 64)], [(74, 74), (82, 69), (94, 70), (98, 76), (88, 82), (76, 82)], [(78, 90), (88, 88), (94, 92), (90, 99), (82, 98)], [(88, 60), (104, 56), (120, 62), (124, 74), (106, 78), (90, 74)], [(88, 82), (106, 80), (124, 84), (122, 94), (104, 97), (88, 94)], [(94, 100), (112, 99), (118, 105), (108, 111), (98, 108)]):
        wf.fill(smooth_shape(feather), (170, 201, 200))
    tail = new("tail", ["tail1", "tail2"]).take(still, TAIL)
    tail.fill(smooth_shape([(156, 150), (166, 149), (178, 151), (178, 160), (166, 161), (156, 160)]), (130, 80, 64), 3.8)
    # Un velo di polvere e' rimasto sulla zampa dietro lontana: torna del suo colore.
    dusty = (poly_mask(HIND_FAR) > 0.5) & (still[..., 0] > SHADE[0] / 255 + 0.02) & (still[..., 3] > 0)
    still[dusty, :3] = np.array(SHADE) / 255
    hf, ff, hn, fn = [new(name, bones) for name, bones in (("hind_far", ["hf1", "hf2", "hf3"]), ("front_far", ["ff1", "ff2", "ff3"]), ("hind_near", ["hn1", "hn2", "hn3"]), ("front_near", ["fn1", "fn2", "fn3"]))]
    limbs(fn, ff, hn, hf)
    for leg, shape in ((hf, HIND_FAR), (ff, FRONT_FAR), (hn, HIND), (fn, FRONT)):
        leg.take(still, shape)
    wn = new("wing_near", ["wn1", "wn2", "wn3"]).take(still, WING)
    scarf = new("scarf", ["scarf"]).take(still, SCARF)
    scarf.fill([(35, 130), (35, 112), (46, 98), (64, 90), (78, 90), (86, 104), (76, 111), (64, 125), (56, 137), (42, 139)], (66, 46, 34), 3.0)
    for stripe in ([(44, 101), (52, 96), (56, 122), (48, 123)], [(62, 91), (69, 90), (72, 113), (67, 117)]):
        scarf.fill(stripe, (222, 98, 12))
    head = new("head", ["head", "cloth"]).take_mask(still, (poly_mask(HEAD) > 0.5) & ~((x > 72) & (still[..., 2] > still[..., 0] + 0.02) & (still[..., 1] > 0.3)))
    body = new("body", ["chest", "body", "hips"])
    paint_trunk(body)
    solid = [wf, tail, hf, ff, hn, fn, wn, scarf, head]
    body.take_rest(still, everything, solid)
    # Le briciole di contorno lontane dal corpo vanno al pezzo che hanno accanto.
    loose = (body.real[..., 3] > 0.5) & ~near_to(poly_mask(TRUNK) > 0.5, 2.8)
    body.real[..., 3] *= ~loose
    for part in (wn, wf, hn, fn, ff, hf, tail):
        mine = loose & near_to(part.real[..., 3] > 0.5, 3.0)
        part.take_mask(still, mine)
        loose &= ~mine
    tidy_edges(still, [wf, tail, hf, ff, body, hn, fn, wn, scarf, head])

    # Sull'ala lontana, lungo la testa e l'ala vicina, resta un filo della loro riga: prende il colore del vento.
    wind = wf.real[..., 3] > 0.02
    black = src[..., :3].max(-1) < 0.42
    thread = wind & black & near_to((head.real[..., 3] > 0.5) | (wn.real[..., 3] > 0.5), 3.4) & (y > 40) & (y < 88)
    dy, dx, far = nearest((wf.real[..., 3] > 0.98) & ~black & ~near_to(head.real[..., 3] > 0.02, 1.2))
    ys, xs = np.nonzero(thread & (far < 5 * RES))
    still[ys, xs, :3] = still[ys + dy[ys, xs], xs + dx[ys, xs], :3]
    # Il forno prende i colori dal disegno di partenza: le correzioni vanno scritte li' (la sabbia degli sbuffi resta la sua).
    calm = ~np.any(list(blown.values()), 0)
    src[calm, :3] = still[calm, :3]

    # Le palpebre coprono anche il giro scuro dell'occhio e si chiudono con una riga quasi dritta.
    far = new("lid_far", ["lid_far"])
    far.fill(smooth_shape([(14, 74), (16, 71.6), (19, 74), (21, 80), (20, 86.6), (17, 88.6), (14, 86)]), SAND)
    far.fill([(14.4, 80), (20.6, 79.4), (20.4, 83.6), (14.6, 84)], SKIN)
    far.stroke([(14.4, 84), (17.6, 84.6), (20.6, 83.4)], 1.6, EDGE)
    near = new("lid_near", ["lid_near"])
    near.fill(smooth_shape([(36, 86), (37.6, 80), (42, 76), (49, 75), (53, 79), (52.4, 86), (48, 90.8), (38, 91.4), (36, 90)]), SAND)
    near.fill([(37, 83), (45, 82), (52.4, 80), (52, 84.4), (45, 86.6), (37, 87)], SKIN)
    near.stroke([(36.6, 86.8), (45, 86.8), (52.6, 84)], 1.8, EDGE)
    return [wf, tail, hf, ff, puffs["puff3"], body, hn, puffs["puff2"], puffs["puff5"], fn, puffs["puff1"], puffs["puff4"], wn, scarf, head, far, near]


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (130, 158), (112, 76))
    elif part.name == "tail":
        w.chain(part.bones, 4.0)
    elif part.name.startswith("wing"):
        w.chain(part.bones, 9.0)
    elif part.name == "head":
        cloth = step(54, 66, x) * step(66, 100, y)
        w.put("cloth", cloth).put("head", 1 - cloth)
    else:
        w.leg(part.bones, *((-9.0, 4.0) if part.name.startswith("front") else (-6.0, 2.0)))


def breath(made):
    """Dai buchi soffia sempre: gli sbuffi si allungano e si accorciano, uno dopo l'altro. A terra non soffia piu'.
    Il vento va sempre dalla stessa parte: se la zampa gira, lo sbuffo gira molto meno di lei."""
    parent = {bone[0]: bone[1] for bone in BONES} | {leg[2]: None for leg in LEGS}
    for title, clip in made.items():
        n = int(round(clip["seconds"] * RATE)) + 1
        at, times = np.linspace(0, 1, n), max(round(clip["seconds"] * 1.1), 1)
        live = {"cade": np.clip(1 - at / 0.2, 0, 1), "si_rialza": np.clip(at / 0.6 - 0.4, 0, 1)}.get(title, np.ones(n))
        for i, name in enumerate(PUFFS):
            phase = 2 * np.pi * (times * at + 0.23 * i)
            # Quando si spegne rimpicciolisce restando uguale, se no diventerebbe un ago (il corpo si assottiglia di 0,4 per ogni allungo).
            size = 0.015 + 0.985 * live
            clip["tracks"][f"{name}.lungo"] = size * (1.04 + 0.12 * np.sin(phase)) - 1
            clip["tracks"][f"{name}.largo"] = size * (0.984 + 0.05 * np.sin(phase + 1.6)) - 1 + 0.4 * clip["tracks"][f"{name}.lungo"]
            turned, bone = np.zeros(n), PUFFS[name][0]
            while bone:
                turned = turned + clip["tracks"].get(f"{bone}.giro", 0.0)
                bone = parent[bone]
            clip["tracks"][f"{name}.giro"] = 5.0 * np.sin(phase + 0.8) * live - 0.8 * turned
    return made


def collar(made, down, ahead, turn, most):
    """Il collare segue la testa: se lei scende, scende anche lui e si piega sotto le falde del copricapo (numeri per ogni punto
    di discesa, il giro solo fino a most); se restasse ritto sulle spalle se ne vedrebbe la cima tagliata."""
    for clip in made.values():
        low = np.maximum(-np.asarray(clip["tracks"]["head.y"], float), 0.0)
        for what, much in (("y", -down), ("x", ahead), ("giro", turn * np.minimum(low, most) / np.maximum(low, 0.01))):
            clip["tracks"][f"scarf.{what}"] = clip["tracks"].get(f"scarf.{what}", 0.0) + much * low
    return made


def clips():
    return breath(collar(rig_sphinx_wind.clips(Four(BONES, down=36.0, splay=(30.0, 24.0, -16.0, -12.0))), 0.63, 0.13, 1.4, 12.0))
