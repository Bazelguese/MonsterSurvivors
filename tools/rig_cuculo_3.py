"""Ricetta del cuculo, stadio 3: in volo, col collare di piume a fiore. Ogni petalo e' un pezzo con la sua forma intera (navy sotto, bianco
in punta) e un osso suo attorno al collo, compresi i quattro che da fermo stanno nascosti dietro la testa: aprendosi il fiore e' completo.
Le ali ci sono due volte, sopra e rovescio. Si sforna con python3 tools/rig_bake.py cuculo_3."""

import numpy as np

import rig_cuckoo_hawk
import rig_cuckoo_plumes
import rig_dots
import rig_moves
from rig_core import RES, Part, dust, ellipse, near_to, nearest, poly_mask, smooth_shape, step
from rig_float import Float

NAME = "cuculo_3"
PICTURE = "cuculo_3"
BLOCK = 1.0
INK = (2, 3, 6)
SEAM = (110, 46, 70)
PINK = (238, 206, 210)
DUSK = (186, 130, 148)
NAVY = (32, 42, 82)
LILAC = (112, 92, 166)
SKY = (74, 146, 236)
CLAW = (58, 62, 78)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite
FLOATS = True
LEGS = []

# La prima penna corta della coda, intera: sotto le altre arriva fino alla radice.
SHORT = [(158, 176), (150, 178), (143, 186), (136, 192.6), (132, 193.4), (129.6, 197), (127, 203), (123, 209), (121.6, 214), (122, 218.4), (126, 218.6), (131, 215), (138, 211), (144, 206), (150, 200), (157, 192), (162, 184)]
SHORT_AREA = [(131, 192), (137, 192), (143, 195.6), (143.6, 200), (141, 204.6), (138.6, 209), (137.6, 213.4), (120, 221), (120, 206), (127, 199)]

CENTER = (93.0, 130.0)
# I petali che si vedono: dove finisce la punta e il taglio. In ordine, da quello dietro a quello davanti.
PETALS = {
    "pt": ((105, 90), [(98, 87), (104, 85), (110, 87), (110, 98), (110, 104), (107, 112), (98, 112), (94, 104), (98, 98)]),
    "pa": ((135, 92), [(107, 101), (109, 97), (114, 93), (124, 88), (137, 90), (137, 95), (127, 101.6), (122, 104), (120, 108), (116, 113), (112, 116), (106, 114), (106, 106)]),
    "pi": ((63, 122), [(60, 120), (66, 119.6), (74, 120), (80, 128), (82, 137), (76, 134), (70, 132.6), (65, 131), (61, 126)]),
    "ph": ((58, 146), [(64, 135), (70, 132.6), (76, 134), (80, 138), (81, 146), (76, 149), (69, 150.4), (60, 151), (55, 148), (55, 142), (60, 138)]),
    "pg": ((66, 171), [(69, 150), (76, 149), (82, 147), (88, 146), (84, 150), (82, 158), (82, 166), (76, 169), (71, 173), (63, 174), (63, 162), (67, 152)]),
    "pf": ((88, 178), [(84, 147), (92, 143), (100, 143), (104, 148), (102, 154), (101, 159), (98, 163), (97, 168), (94, 175), (93, 181), (84, 181), (82, 172), (81, 166), (82, 158)]),
    "pe": ((124, 171), [(104, 138), (110, 139), (116, 141), (118, 147), (121, 153.6), (123.4, 160), (125.4, 173), (116, 171.6), (109, 168.6), (104, 163), (101.6, 158), (102, 154), (104, 148)]),
    "pd": ((141, 154), [(109, 128), (118, 129), (125, 133), (130, 136.6), (131.4, 139), (135.4, 144), (140.6, 150.6), (142, 155), (122, 155), (119, 150), (116, 145), (114, 141), (109, 137)]),
    "pc": ((149, 127), [(108, 121), (118, 119.6), (131, 118.8), (137, 118.4), (146.4, 121.6), (150.4, 126.6), (146.4, 131.2), (138, 135), (130, 136.6), (125, 133), (118, 129), (109, 128)]),
    "pb": ((156, 104), [(126, 102), (150, 101), (158, 103), (156, 107.6), (148, 111.8), (138, 116.8), (131, 119.8), (122, 121), (112, 123), (108, 121), (112, 116), (116, 113), (120, 108), (122, 104)]),
}
# Quelli dietro la testa, disegnati uguali: da fermo non si vedono, escono quando il fiore si apre o la testa si gira.
BEHIND = {"p3": (35, 109), "p1": (49, 87), "p2": (73, 70), "p4": (98, 66)}

NEAR = {
    "w1": ((191, 46), (186, 22), "wb"), "w2": ((199, 52), (203, 7), "wb"), "w3": ((204, 62), (229, 4), "wb"), "w4": ((204, 74), (249, 30), "wb"), "w5": ((200, 94), (239, 74), "wb"),
    "w6": ((190, 116), (227, 110), "wa"), "w7": ((170, 130), (205, 134), "wa"), "w8": ((156, 136), (181, 143), "wa"), "w9": ((143, 139), (157, 144), "wa"),
}
FAR = {"wf1": ((133, 88), (122, 67)), "wf2": ((134, 74), (131, 35)), "wf3": ((139, 56), (161, 16)), "wf4": ((146, 49), (162, 28)), "wf5": ((146, 76), (157, 58)), "wf6": ((144, 96), (155, 78))}
BONES = [
    ("body", None, (128, 158), (146, 168)),
    ("neck", "body", (116, 142), (96, 128)),
    ("head", "neck", (92, 120), (30, 98)),
    ("jaw", "head", (69, 107), (45, 121)),
    ("lid_near", "head", (77, 91), (77, 104)),
    ("fan", "neck", CENTER, (93, 103)),
] + [(n, "neck", tuple(np.array(CENTER) + 0.22 * (np.array(tip) - CENTER)), tip) for n, (tip, _) in PETALS.items()] + [(n, "neck", tuple(np.array(CENTER) + 0.22 * (np.array(tip) - CENTER)), tip) for n, tip in BEHIND.items()] + [
    ("wa", "body", (128, 127), (176, 98)), ("wb", "wa", (176, 98), (192, 48)),
] + [(n, up, a, b) for n, (a, b, up) in NEAR.items()] + [("wfa", "body", (137, 122), (141, 60))] + [(n, "wfa", a, b) for n, (a, b) in FAR.items()] + [
    ("tail1", "body", (148, 164), (160, 192)),
    ("tl", "tail1", (151, 188), (124, 217)), ("t1", "tail1", (149, 184), (138, 241)), ("t2", "tail1", (158, 190), (151, 252)), ("t3", "tail1", (165, 184), (179, 246)), ("t4", "tail1", (168, 178), (203, 213)), ("t5", "tail1", (166, 172), (194, 183)),
    ("near1", "body", (137, 156), (134, 174)), ("near2", "near1", (134, 174), (133, 190)),
    ("far1", "body", (116, 156), (112, 174)), ("far2", "far1", (112, 174), (111, 187)),
    ("wn1", "head", (69.5, 107), (75, 122)), ("wn2", "wn1", (75, 122), (79, 136)), ("wn3", "wn2", (79, 136), (80.5, 149)), ("wn4", "wn3", (80.5, 149), (77, 160)),
    ("wm1", "jaw", (54, 122), (51, 133)), ("wm2", "wm1", (51, 133), (49, 143)), ("wm3", "wm2", (49, 143), (50, 152)), ("wm4", "wm3", (50, 152), (57, 160)),
]
# Il rovescio delle ali: le stesse ossa un'altra volta. Di ogni ala se ne vede una sola.
BONES += [(rig_cuckoo_hawk.UNDER + b[0], b[1] if b[1] == "body" else rig_cuckoo_hawk.UNDER + b[1], *b[2:]) for b in BONES if b[0] in ("wa", "wb", *NEAR, "wfa", *FAR)]
LOOSE = [(n, 0.14, 130.0, 9.0) for n in ("tl", "t1", "t2", "t3", "t4", "t5")] + [("near2", 0.2, 140.0, 10.0), ("far2", 0.2, 130.0, 10.0)] + [(n, 0.06, 170.0, 11.0) for n in PETALS]

HEAD = [(4, 111), (4, 102), (16, 89), (28, 85), (58, 85), (76, 80), (103, 80), (106, 87), (101, 90), (98.6, 93), (105.6, 95.4), (105.6, 97.8), (100, 98.4), (103, 101), (108.4, 105.6), (97, 105.8), (100.6, 109), (103.4, 113), (105.4, 118), (107.8, 124), (106, 133), (101, 137), (97.6, 141.4), (93, 142.6), (88.4, 140), (87.8, 132), (84, 124), (79, 118), (74, 114.4), (70, 109), (66.4, 103.4), (45, 102.8), (40, 105), (33, 102.6), (20, 101.6), (13, 104.4), (12, 111)]
MOUTH = [(30, 101), (45, 102.4), (67.4, 102.4), (69, 107.4), (65, 109), (61, 112), (56, 116.8), (51.4, 118.8), (47.6, 117), (48, 112), (40, 108)]
JAW = [(42, 121), (46, 116), (51.4, 118.8), (56, 116.8), (61, 112), (65, 109), (70, 108), (73, 114), (74, 121), (66, 123), (58, 123), (57, 122.4), (49, 122.4), (46, 124)]
WHISKER = [(67.6, 105), (71, 105.6), (73, 109), (75, 114.4), (79, 122), (81.4, 131), (83.4, 141), (83.4, 152), (82, 158), (80, 161.4), (74, 161.4), (74, 157), (77.6, 154), (78, 143), (77, 134), (75, 125), (72, 117), (69, 111)]
WHISKER_FAR = [(49, 122.4), (58, 122.4), (57.4, 129), (54, 138), (53, 148), (56, 154), (60, 157), (60, 163), (50, 163), (45.6, 156), (45.6, 140), (48.6, 130)]
DISK = [(72, 108), (90, 100), (103, 100), (108.6, 106), (107, 114), (107, 117.6), (115, 117.4), (110, 123.6), (119, 126.6), (110, 129.6), (115, 140), (104.4, 139.8), (104.8, 149.6), (99, 144.4), (94, 153.6), (90.4, 146), (82, 148.4), (81.4, 141), (79, 130), (75, 120)]
WING = [(120, 119), (131, 119.8), (138, 116.8), (148, 111.8), (157, 104), (164, 104), (172, 94), (181, 81), (185.6, 66), (185.6, 45), (183, 28), (183, 19), (190, 21), (197, 32), (199, 34), (199, 5), (206, 5), (214, 20), (215, 30), (222, 22), (225, 14), (225, 1), (231, 1), (237, 16), (237, 26), (231, 40), (240, 31), (251, 27), (251, 38), (241, 54), (230, 72), (242, 70), (242, 80), (233, 95), (220, 105.6), (229, 106.6), (229, 113), (217, 122), (203, 126), (208, 132), (207, 138), (196, 142), (183, 142), (183, 147), (160, 147.4), (156, 149), (152, 146), (146, 142), (138, 141.4), (137, 137.6), (126, 137.6), (120, 130)]
WING_FAR = [(119, 65), (126, 58), (124, 48), (127, 32), (136, 31), (139, 38), (142, 27), (150, 17), (163, 13), (164, 18), (156, 27), (164, 25), (164, 30), (152, 48), (151, 58), (159, 55), (160, 62), (153, 74), (158, 77), (158, 88), (153, 96), (158, 95), (158, 103), (126, 102.4), (120, 104), (124, 96), (124, 86), (127, 84), (122, 74)]
FOOT = [(123.6, 175.6), (127, 175), (143, 173), (145, 177), (144, 184), (138, 189), (132, 192.6), (120.6, 192.6), (120.6, 188), (123.6, 187)]
FOOT_FAR = [(99, 173), (106, 175), (123.6, 176), (123.6, 187), (120, 189.6), (103, 189), (99, 182)]
RUMP = [(143, 172), (150, 145), (156, 145), (154.6, 159), (168.6, 168), (168, 172), (170, 178), (170, 182.4), (165, 180), (161.8, 177), (162, 188), (160, 194), (157.4, 198), (154, 193), (149, 185), (143.4, 179)]


def build_parts(src):
    dust(src)
    rig_cuckoo_plumes.plug(src, ())
    rig_cuckoo_plumes.lint(src)
    rgb = src[..., :3]
    whole = src[..., 3] > 0.05
    y, x = np.mgrid[0:src.shape[0], 0:src.shape[1]] / RES
    # I granelli di carta rimasti fra le penne, contro il nero, diventano contorno.
    dark = rgb.max(-1) < 0.14
    pale = whole & (rgb.min(-1) > 0.55) & (rgb.max(-1) - rgb.min(-1) < 0.09)
    out = near_to(~whole, 2.4)
    src[pale & out & near_to(dark & whole, 1.5), :3] = np.array(INK) / 255.0
    of = lambda points, where: (poly_mask(points) > 0.5) & where
    own = {"keeps": True, "grow": 2.0, "line": 3.0}
    new = lambda name, bones, ink=INK: Part(name, bones, BLOCK, ink)
    far = new("wing_far", ["wfa", *FAR], SEAM).reach(**own).take(src, WING_FAR)
    far.fill(smooth_shape([(129, 102), (131, 92), (145, 92), (147, 104), (143, 124), (137, 127), (131, 124)]), DUSK)
    foot = new("foot", ["near1", "near2"]).reach(**own).take(src, FOOT)
    foot.fill([(130, 178), (132, 152), (142, 152), (141, 178)], CLAW)
    foot_far = new("foot_far", ["far1", "far2"]).reach(**own).take(src, FOOT_FAR)
    foot_far.fill([(108, 178), (111, 152), (120, 152), (118, 178)], CLAW)
    wing = new("wing", ["wa", "wb", *NEAR], SEAM).reach(outlined=False, **own).take(src, WING)
    wing.fill(smooth_shape([(127, 134), (121, 127), (127, 119), (138, 113), (150, 118), (150, 134), (138, 139)]), DUSK)
    wing.fill(smooth_shape([(127, 125), (132, 119), (142, 114.6), (150, 116), (146, 122), (134, 126)]), PINK)
    under = new("show_wing", [rig_cuckoo_hawk.UNDER + b for b in wing.bones])
    under_far = new("show_wing_far", [rig_cuckoo_hawk.UNDER + b for b in far.bones])
    whisker = new("whisker", ["wn1", "wn2", "wn3", "wn4"]).reach(keeps=True, grow=0.0).take_mask(src, of(WHISKER, (rgb[..., 0] > rgb[..., 1] + 0.18) & (rgb[..., 0] > rgb[..., 2] + 0.04)))
    whisker_far = new("whisker_far", ["wm1", "wm2", "wm3", "wm4"]).reach(keeps=True, grow=0.0).take(src, WHISKER_FAR)
    whisker_far.stroke([(54, 128), (56, 120), (58, 116)], 6.4).stroke([(54, 128), (56, 120), (58, 116)], 2.8, (226, 24, 106))
    head = new("head", ["head"], SEAM).reach(keeps=True, grow=1.0).take(src, HEAD).fill([(67, 104), (74, 108), (76, 118), (70, 112)], PINK)
    mouth = new("mouth", ["head", "jaw"]).reach(outlined=False, keeps=True, grow=2.0).take(src, MOUTH)
    mouth.fill(smooth_shape([(38, 98), (66, 98), (76, 106), (74, 116), (60, 119), (50, 121), (46, 112)]), (128, 36, 52))
    jaw = new("jaw", ["jaw"]).reach(outlined=False, keeps=True, grow=1.0).take(src, JAW).fill(smooth_shape([(62, 112), (70, 104), (78, 108), (79, 118), (70, 122), (60, 121)]), (44, 36, 52))
    # Le lucine fra la nuca e il primo petalo: girando la testa resterebbero puntini bianchi.
    src[of([(102.6, 100), (111, 100), (111, 113.6), (102.6, 113.6)], rgb.min(-1) > 0.42) & (poly_mask(HEAD) < 0.5) & ~near_to(poly_mask(PETALS["pa"][1]) > 0.5, 0.4), :3] = np.array(NAVY) / 255.0
    disk = new("disk", ["neck"], NAVY).reach(keeps=True, grow=0.0, outlined=False).take(src, DISK)
    disk.fill(smooth_shape([(73, 112), (84, 101), (100, 101), (110, 112), (112, 128), (106, 142), (92, 148), (80, 142), (74, 128)]), NAVY)
    disk.fill(smooth_shape([(78, 116), (88, 107), (100, 108), (107, 118), (107, 132), (100, 141), (90, 143), (82, 136)]), LILAC)
    petals = []
    # Dietro i petali, un fondo scuro: aprendosi, fra l'uno e l'altro si vedrebbe attraverso.
    fan = new("fan", ["fan"]).reach(keeps=True, grow=0.0, outlined=False).fill(ellipse(*CENTER, 28, 28), NAVY)
    fan.real = np.zeros_like(src)
    # Il corpo e il sotto della gola che si affacciano fra un petalo e l'altro non sono dei petali.
    warm = (rgb[..., 0] > rgb[..., 2] + 0.02) & (rgb[..., 0] > rgb[..., 1] + 0.06) & (rgb.max(-1) > 0.3)
    # Il filo di pelle accesa lungo il bordo invece si': resterebbe un graffio sulla pancia.
    lit = (rgb[..., 0] > 0.42) & (rgb[..., 1] < 0.32) & (rgb[..., 0] > rgb[..., 1] + 0.28)
    warm &= ~lit | (y > 160)
    for name, (tip, cut) in PETALS.items():
        petal = new(name, [name], NAVY if name in ("pc", "pd", "pe") else INK).reach(keeps=True, grow=0.0, outlined=False).take_mask(src, of(cut, ~warm))
        # La base continua sotto il disco e sotto i vicini.
        a, b = np.array(CENTER), np.array(tip, float)
        way = (b - a) / np.hypot(*(b - a))
        side = np.array([-way[1], way[0]])
        at = lambda along, across: tuple(a + way * along + side * across)
        reach = 0.62 * np.hypot(*(b - a))
        petal.fill(smooth_shape([at(2, 0), at(8, 6), at(0.6 * reach, 8.6), at(reach, 6.5), at(reach + 5, 0), at(reach, -6.5), at(0.6 * reach, -8.6), at(8, -6)]), NAVY)
        petals.append(petal)
    body = new("body", ["body", "neck"], SEAM).reach(**own)
    body.fill(smooth_shape([(94, 152), (92, 138), (100, 124), (116, 114), (136, 114), (150, 126), (154, 146), (150, 166), (138, 175), (116, 175), (100, 168)]), DUSK)
    body.fill(smooth_shape([(112, 126), (124, 117), (138, 118), (148, 128), (150, 142), (140, 134), (126, 128)]), (214, 170, 182))
    body.take(src, RUMP)
    front = [far, foot, foot_far, wing, *petals, disk, whisker, whisker_far, head, mouth, jaw]
    body.take_rest(src, [(96, 134), (156, 134), (156, 162), (148, 180), (143.6, 173), (124, 175.8), (99, 173), (96, 160)], front)
    # Due righe scure dell'ala, che il corpo si porterebbe addosso.
    body.real[(poly_mask([(130, 134), (149, 134), (149, 144.6), (130, 144.6)]) > 0.5) | ((poly_mask([(148, 134), (155, 134), (155, 139), (148, 139)]) > 0.5) & (rgb[..., 0] < 0.6)), 3] = 0.0
    short = new("short", ["tl"])
    rig_cuckoo_plumes.plumes(src, [(short, SHORT, ((150, 186), (124, 217)))], poly_mask(SHORT_AREA) > 0.5, whole & ~(poly_mask(SHORT_AREA) > 0.5), INK, hidden=SKY)
    # Nel disegno tocca la coda solo di fianco, e aprendosi a ventaglio pareva sospesa: il suo attacco si vede.
    root = (poly_mask([(134, 190), (144, 180), (148, 180), (148, 198), (140, 198), (134, 194.4)]) > 0.5) & (short.under[..., 3] > 0.5) & (src[..., 3] < 0.5)
    src[root] = short.under[root]
    root |= (poly_mask([(134, 193), (143.6, 193), (143.6, 197.4), (138, 197.4)]) > 0.5) & (short.real[..., 3] > 0.5) & (rgb.max(-1) < 0.3) & (nearest(short.under[..., 3] < 0.5)[2] > 3.6 * RES)
    src[root, :3] = short.under[root, :3]
    short.take_mask(src, root)
    tail = new("tail", ["tail1", "t1", "t2", "t3", "t4", "t5"], SEAM).reach(**own)
    tail.fill(smooth_shape([(142, 180), (140, 166), (150, 158), (162, 164), (170, 176), (166, 194), (154, 200), (144, 194)]), SKY)
    tail.take_rest(src, [(118, 190), (143, 190), (144, 178), (160, 164), (256, 164), (256, 256), (118, 256)], [*front, body, short])
    # La palpebra: l'occhio e' a mandorla, inclinato; chiuso e' una riga quasi dritta.
    lid = new("lid", ["lid_near"])
    lid.fill([(66, 99), (69, 94.6), (74, 92.4), (82, 91.6), (90, 90.6), (90, 94), (87, 99), (83, 103.6), (78, 106.4), (72, 106.4), (67, 104.4), (66, 102)], (246, 214, 218))
    lid.stroke([(71.6, 99.4), (84.4, 96.4)], 2.6, (122, 10, 66))
    parts = [far, under_far, short, tail, foot_far, foot, body, wing, under, fan]
    for name, tip in BEHIND.items():
        hidden = new("show_" + name, [name])
        a, b = np.array(CENTER), np.array(tip, float)
        way = (b - a) / np.hypot(*(b - a))
        side = np.array([-way[1], way[0]])
        long = np.hypot(*(b - a))

        def leaf(start, end, wide):
            """Una foglia a punta, da start a end lungo il petalo."""
            u = np.linspace(0, 1, 24)
            half = wide * np.sin(np.pi * u ** 1.35) ** 0.8
            along = (start + (end - start) * u) * long
            return [tuple(a + way * v + side * h) for v, h in zip(along, half)] + [tuple(a + way * v - side * h) for v, h in zip(along[::-1], half[::-1])]
        hidden.fill(leaf(0.0, 1.0, 12.0), INK)
        hidden.fill(leaf(0.05, 0.94, 9.8), (176, 200, 232))
        hidden.fill(leaf(0.5, 0.9, 4.4), (224, 238, 250))
        hidden.fill(leaf(0.0, 0.6, 9.4), NAVY)
        parts.append(hidden)
    parts += petals + [disk, whisker_far, mouth, jaw, head, lid, whisker]
    rig_dots.sweep(src, parts)
    rig_cuckoo_plumes.plug(src, parts)
    under.under, under_far.under = wing.real.copy(), far.real.copy()
    return parts


CORNER = np.array([69.0, 107.0])


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        front = step(112, 96, x + 0.35 * (y - 140))
        w.put("neck", front).put("body", 1 - front)
    elif part.name == "mouth":
        a = np.degrees(np.arctan2(y - CORNER[1], np.maximum(CORNER[0] - x, 0.5)))
        down = step(-8, 26, a)
        w.put("jaw", down).put("head", 1 - down)
    elif part.name in ("wing", "show_wing", "wing_far", "show_wing_far", "tail"):
        w.chain(part.bones, 5.0)
    elif part.name in ("whisker", "whisker_far"):
        w.chain(part.bones, 4.0)
    elif part.name in ("foot", "foot_far"):
        toes = step(170, 176, y)
        w.put(part.bones[1], toes).put(part.bones[0], 1 - toes)


def clips():
    return rig_cuckoo_hawk.clips(Float(BONES, hip=(148, 166), shoulder=(112, 150), middle=(130, 150)), BONES, PICTURE)
