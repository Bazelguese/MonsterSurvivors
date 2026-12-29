"""Ricetta di Drusore (talpa, stadio 3), sul disegno del 2026-12-28: basso e largo, corazza di roccia a piastre rigide, la
faccia e' una trivella ad anelli, tre artigli per zampa davanti e dieci cristalli in fila sul dorso, ognuno col suo osso e
due ricambi piu' chiari per quando si accende. Si sforna con python3 tools/rig_bake.py drusore."""

import numpy as np

import rig_cut
import rig_dots
import rig_heavy
import rig_mole
import rig_mole_geode
from rig_core import RES, Part, curve, cut, ellipse, grid, near_to, moved, nearest, poly_mask, segment_distance, smooth_shape, spread, step
from rig_four import Four

NAME = "talpa_geode_3"
PICTURE = "talpa_geode_3"
BLOCK = 2.0
INK = (6, 2, 4)
INK_MAX = 0.17
SLATE = (51, 58, 74)
BONE = (163, 117, 105)
BONE_LIGHT = (214, 186, 166)
EDGE = (62, 8, 12)

# I cristalli, da sinistra: c1-c6 la fila dietro (azzurri), c7-c10 quelli davanti (viola). Osso, perno, punta, colore preso da qui.
CRYSTALS = {
    "c1": ("body", (108, 74), (100, 46), [(92, 47), (104, 46), (119, 54), (119, 67), (107, 70.5), (98, 72), (92, 66)]),
    "c2": ("body", (136, 78), (146, 28), [(117, 44), (128, 36), (140, 28), (150, 27), (151, 64), (146, 63), (138, 62), (131, 69), (124, 69), (117, 68)]),
    "c3": ("body", (163, 88), (177, 19), [(151, 38), (160, 28), (176, 20), (183, 26), (187, 45), (186, 56), (180, 66), (170, 79), (157, 79), (150, 73), (146.5, 67), (149, 58), (150.5, 50)]),
    "c4": ("body", (190, 100), (224, 38), [(180, 66), (187, 57), (192, 54), (205, 43), (222, 38), (227, 44), (222, 58), (214, 73), (206, 83), (198, 92), (194, 96), (188, 95), (196, 84), (195, 70), (187, 64)]),
    "c5": ("hips", (206, 112), (225, 79), [(200, 91), (208, 84), (218, 79), (226, 80), (222, 92), (217, 98), (213, 106), (208, 108), (208, 95), (204, 92.5)]),
    "c6": ("hips", (219, 121), (238, 98), [(210, 107), (222, 100), (235, 97), (238, 100), (235, 114), (226, 123), (221, 121), (214, 114), (210, 110)]),
    "c7": ("body", (96, 80), (86, 66), [(84, 68), (97, 68.5), (100, 73), (92, 80), (84, 80)]),
    "c8": ("body", (147, 88), (140, 62), [(139, 62), (144, 62.5), (149, 73), (155, 78), (152, 83), (147, 88), (142.5, 88), (136, 79), (127, 77), (128, 71), (133, 67)]),
    "c9": ("body", (183, 94), (189, 66), [(168, 79), (171, 72), (178, 70), (184, 68), (187, 66.5), (192, 66), (194.5, 72), (194.5, 84), (190, 92), (184, 95.5), (176, 95), (173, 90), (168.5, 84)]),
    "c10": ("hips", (203, 111), (203, 93), [(196.5, 95), (208, 94), (208, 110), (202, 113), (199, 113), (198, 106), (197.5, 99)]),
}
# Fin dove ognuno continua, nascosto, sotto la roccia e sotto i vicini.
ROOTS = {
    "c1": [(96, 64), (118, 60), (124, 66), (122, 82), (104, 84)], "c2": [(122, 60), (150, 56), (156, 70), (150, 88), (130, 88)],
    "c3": [(150, 66), (186, 58), (188, 72), (180, 94), (156, 94)], "c4": [(176, 66), (190, 60), (206, 76), (206, 104), (184, 106)],
    "c5": [(196, 86), (214, 86), (220, 100), (218, 116), (200, 116)], "c6": [(212, 108), (232, 110), (228, 124), (218, 126)],
    "c7": [(86, 72), (100, 68), (106, 76), (100, 88), (88, 84)], "c8": [], "c9": [], "c10": [(197, 104), (209, 104), (207, 116), (199, 116)],
}

BONES = [
    ("body", None, (168, 188), (134, 160)),
    ("hips", "body", (206, 166), (232, 150)),
    ("chest", "body", (142, 162), (108, 150)),
    ("head", "chest", (124, 140), (66, 142)),
    ("drill", "head", (87, 134), (4, 137)),
    ("show_a", "head", (87, 134), (4, 137)),
    ("show_b", "head", (87, 134), (4, 137)),
    ("show_c", "head", (87, 134), (4, 137)),
    ("show_rage", "head", (110, 146), (110, 156)),
    ("brow", "head", (112, 128), (98, 132)),
    ("lid_near", "head", (111, 127), (111, 141)),
    *[(name, parent, pivot, tip) for name, (parent, pivot, tip, _) in CRYSTALS.items()],
    *[(f"show_{name}{how}", name, pivot, tip) for name, (_, pivot, tip, _) in CRYSTALS.items() for how in "dlh"],
    ("fn1", "chest", (166, 130), (181, 165)),
    ("fn2", "fn1", (181, 165), (160, 204)),
    ("fn3", "fn2", (160, 204), (138, 246)),
    ("ff1", "chest", (86, 150), (82, 172)),
    ("ff2", "ff1", (82, 172), (46, 202)),
    ("ff3", "ff2", (46, 202), (24, 236)),
    ("hn1", "hips", (221, 162), (214, 186)),
    ("hn2", "hn1", (214, 186), (230, 205)),
    ("hn3", "hn2", (230, 205), (212, 214)),
    ("hf1", "body", (152, 164), (120, 184)),
    ("hf2", "hf1", (120, 184), (126, 204)),
    ("hf3", "hf2", (126, 204), (106, 212)),
]
ROLES = rig_mole.ROLES
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
# I grandi oscillano piano, i piccoli svelti: la corona non si muove mai tutta insieme.
LOOSE = [(n, 0.10, k, d) for n, k, d in (("c1", 620.0, 18.0), ("c2", 420.0, 15.0), ("c3", 330.0, 13.0), ("c4", 380.0, 14.0), ("c5", 560.0, 17.0), ("c6", 660.0, 19.0), ("c7", 800.0, 22.0), ("c8", 640.0, 19.0), ("c9", 560.0, 18.0), ("c10", 760.0, 21.0))]

DRILL = [(2, 130), (14, 124), (33, 123), (52, 112), (66, 106), (69, 111), (77, 115), (83, 120.5), (87, 128), (87.3, 141), (85, 147), (79, 151), (75, 154), (64, 153.2), (46, 154), (18, 150), (2, 142)]
HEAD = [(70, 112), (72, 103), (80, 101), (84, 97), (100, 97), (110, 106), (113, 116), (121, 117), (125, 120), (129, 131), (139, 141), (150, 157), (151, 170), (143, 178), (138, 185), (136, 181), (131, 176), (128, 172), (119, 170), (100, 169), (90, 158), (86, 154), (76, 153), (84, 147), (87, 138), (86, 127), (82, 120), (75, 115)]
BROW = [(98, 135), (99, 125), (104, 121), (109, 118), (120, 117), (124, 120), (123, 127), (117, 128), (112, 130), (109, 133), (103, 136)]
SHELL = [(72, 102), (72, 88), (86, 74), (92, 80), (100, 72), (110, 67), (125, 65), (127, 76), (136, 79), (142, 90), (149, 90), (154, 83), (160, 79.5), (168, 84), (172, 92), (176, 96), (192, 96), (197, 96), (197, 110), (198, 127), (196, 134), (200, 141), (195, 147), (191, 145), (189, 130), (182, 118), (174, 108),
         (158, 106), (146, 112), (140, 122), (141, 133), (146, 140), (142, 143), (139, 140), (130, 131), (125, 118), (113, 116), (109, 106), (100, 98), (84, 97), (82, 102)]
RUMP = [(198, 113), (203, 111), (211, 112), (221, 122), (226, 132), (229, 142), (213, 142), (206, 148), (203, 158), (200, 158), (196, 150), (195, 147), (200, 140), (197, 133), (199, 127)]
UPPER_FAR = [(52, 155), (88, 155), (98, 167), (90, 174), (84, 177), (74, 177), (68, 166), (63, 162), (52, 162)]
FORE_FAR = [(46, 163), (63, 163), (68, 167), (73, 177), (84, 178), (90, 173), (94, 182), (76, 222), (62, 226), (40, 244), (2, 238), (2, 206)]
HIND_FAR = [(98, 172), (109, 174), (120, 175.5), (124, 184), (137, 187), (137, 198), (129, 208), (126, 216), (98, 216)]
UNDER = [[(120, 171), (127, 171), (131, 177), (137, 181), (138, 186), (124, 184), (120, 175)], [(200, 164), (202, 164), (202, 184), (195, 185), (196, 176)]]
THIGH = [(202, 160), (206, 150), (213, 146), (223, 146), (232, 152), (237, 164), (237, 173), (232, 179), (220, 178), (209, 178), (203, 181)]
SHIN = [(206, 180), (221, 179), (226, 181), (238, 175), (243, 170), (254, 185), (256, 220), (206, 222), (206, 200), (212, 196), (206, 188)]
SHOULDER = [(141, 118), (150, 110), (158, 107), (173, 107), (182, 118), (189, 127), (190, 143), (178, 144), (165, 147), (153, 158), (148, 152), (146.5, 143), (147, 138), (143.5, 134), (142.5, 126)]
PLATE = [(152, 160), (166, 148), (178, 145), (190, 145), (197, 152), (200, 160), (200, 167), (196, 176), (194, 175), (189, 168), (160, 168), (152, 170)]
FORE_NEAR = [(138, 187), (142, 182), (152, 172), (160, 169), (189, 169), (194, 178), (197, 190), (197, 215), (182, 235), (160, 256), (110, 250), (110, 225), (126, 212)]

# La trivella: dove passano gli anelli (x a ogni quota da 0, sopra, a 1, sotto), e i bordi interni del cono.
RINGS = [[(0, 7), (1, 7)], [(0, 21.5), (1, 21.5)], [(0, 31.5), (0.3, 34.5), (0.7, 34.5), (1, 31)], [(0, 41), (0.25, 45.5), (0.5, 47.5), (0.85, 47.5), (1, 44)],
         [(0, 55), (0.2, 60.5), (0.4, 64.5), (0.6, 66), (0.8, 65.5), (1, 62)], [(0, 66), (0.17, 77), (0.3, 83), (0.45, 86), (0.65, 86), (0.8, 84.5), (0.92, 79), (1, 74)]]
TOP_EDGE = ([5, 10, 20, 22, 31, 34, 43, 47, 55, 58, 63, 69, 88], [135, 133, 133, 130, 130, 128, 126.5, 123, 122, 120, 113.5, 112, 103])
LOW_EDGE = ([5, 12, 20, 22, 31, 33, 44, 47, 60, 67, 88], [138, 141, 143, 144.5, 144.5, 147.5, 148.5, 151.5, 152, 154, 154])


def dark(rgb):
    """Il contorno di questo disegno: nero, o bordeaux scuro (che e' chiaro quanto la pelle blu: la luce sola non li divide)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (rgb.max(-1) < INK_MAX) | ((r < 0.46) & (g < 0.13) & (b < 0.17) & (r > g * 2))


def slate(c):
    """La pelle blu e le sue chiazze di pietra: niente righe."""
    return ~dark(c) & (c[..., 1] > 0.2) & (c[..., 0] < 0.72) & ((c[..., 2] > c[..., 0]) | (c[..., 0] - c[..., 2] < 0.2))


def ochre(c):
    return (c[..., 0] > c[..., 2] * 1.7) & (c[..., 1] > 0.2)


def gem(c):
    return (c[..., 2] > c[..., 0] * 1.2) & ~dark(c)


def share(src, cuts, **how):
    """rig_cut.share col contorno di questo disegno."""
    usual = rig_cut.find_line
    rig_cut.find_line = lambda drawing, whole, _: whole & dark(drawing[..., :3])
    try:
        rig_cut.share(src, cuts, INK_MAX, **how)
    finally:
        rig_cut.find_line = usual


def scrub(src, parts, areas):
    """Pulisce i pezzi dopo il taglio. A chi sta dietro restano, proprio lungo il taglio, briciole di riga che con la parte nascosta di
    fianco finirebbero in mezzo alla pelle: prendono il colore pulito piu' vicino. A chi sta davanti restano, fuori dalla sua
    riga, fili del colore dell'altro: diventano riga. I pezzetti staccati vanno a chi ce li ha accanto."""
    front = np.zeros(src.shape[:2], bool)
    for part in reversed(parts):
        mine = part.real[..., 3] > 0.5
        for spot in rig_dots.loose(mine)[1:]:
            if len(spot) < 420:
                mine[spot[:, 0], spot[:, 1]] = False
        part.real[..., 3] *= mine
        rgb = part.real[..., :3]
        ink = mine & dark(rgb)
        skin = mine & ~ink
        firm = spread(~spread(~skin, 1.6), 2.3) & skin
        stray = (skin & ~firm & near_to(~mine, 1.3)) | (skin & near_to(~mine, 3.0) & ~near_to(rig_cut.area_of(areas[part.name]), 0.7))
        rgb[stray] = np.array(EDGE) / 255.0
        hides = np.any([poly_mask(s) > 0.5 for s in part.shapes] + [part.painted()[..., 3] > 0.5], 0)
        body = mine | (front & hides)
        stain = ink & near_to(front & hides, 2.6) & ~near_to(~body, 2.4)
        if part.like is not None:
            stain |= mine & near_to(front & hides, 1.8) & ~near_to(~body, 1.5) & ~part.like(rgb)
        good = firm & ~near_to(front, 1.0) & (True if part.like is None else part.like(rgb))
        if stain.any() and good.any():
            dy, dx, _ = nearest(good)
            ys, xs = np.nonzero(stain)
            rgb[ys, xs] = rgb[ys + dy[ys, xs], xs + dx[ys, xs]]
        part.real[..., :3] = rgb
        src[mine, :3] = rgb[mine]
        front |= mine


def fix_jaw(src, head, arm):
    """La riga grossa sotto la mandibola, dove passa sopra la spalla lontana: tutta della mandibola quella che ha accanto, il resto alla spalla."""
    rgb = src[..., :3]
    spot = (poly_mask([(84, 155), (92, 155), (104, 170), (100, 174), (86, 172)]) > 0.5) & (src[..., 3] > 0.5) & dark(rgb) & ((head.real[..., 3] > 0.5) | (arm.real[..., 3] > 0.5))
    near = near_to((head.real[..., 3] > 0.5) & ~dark(rgb), 3.6)
    for part, mine in ((head, spot & near), (arm, spot & ~near)):
        part.real[..., 3] = np.where(spot, mine, part.real[..., 3])
        part.real[mine, :3] = rgb[mine]


def spinning(src):
    """I tre disegni della trivella che gira: gli anelli, ridipinti a quadretti coi suoi tre colori, scorrono verso la punta lungo le loro
    curve; il bordo del cono e il collare stanno fermi."""
    side = int(BLOCK * RES)
    snap = lambda v: (np.floor(v * RES / side) + 0.5) * side / RES
    x, y = (snap(v) for v in grid())
    at = np.clip((y - np.interp(x, *TOP_EDGE)) / (np.interp(x, *LOW_EDGE) - np.interp(x, *TOP_EDGE)), 0.0, 1.0)
    lines = np.stack([np.interp(at, [p[0] for p in ring], [p[1] for p in ring]) for ring in RINGS])
    q = np.full(x.shape, -1.0)
    for k in range(len(RINGS) - 1):
        q = np.where((x >= lines[k]) & (x < lines[k + 1]), k + (x - lines[k]) / (lines[k + 1] - lines[k]), q)
    fine_x, fine_y = grid()
    inner = (poly_mask(DRILL) > 0.5) & (src[..., 3] > 0.5) & (q >= 0) & (fine_y > np.interp(fine_x, *TOP_EDGE)) & (fine_y < np.interp(fine_x, *LOW_EDGE)) & (fine_x < np.interp((fine_y - 112) / 42, [p[0] for p in RINGS[5]], [p[1] for p in RINGS[5]]) - 1.0)
    made = []
    for turn in range(3):
        shift = (turn + 1) / 3.0
        part_of = (q + shift) % 1.0
        line = np.any([snap(lines[k] + (1 - shift) * (lines[k + 1] - lines[k])) == x for k in range(5)], 0) & (q < 4.86)
        light = at < 0.46 - np.clip(part_of - 0.72, 0, 1) * 0.9
        out = src * (poly_mask(DRILL) > 0.5)[..., None]
        out[inner, :3] = np.where(line[..., None], np.array(EDGE) * 0.8, np.where(light[..., None], np.array(BONE_LIGHT), np.array(BONE)))[inner] / 255.0
        part = Part("show_" + "abc"[turn], ["show_" + "abc"[turn]], BLOCK, INK)
        part.under = out
        made.append(part)
    return made


# I ricambi dei cristalli: d = spento, l = si scalda, h = acceso. Quelli lontani fra loro stanno nello stesso pezzo.
GROUPS = (("c1", "c3", "c5"), ("c2", "c4", "c6"), ("c7", "c8", "c9"), ("c10",))
LEVELS = "dlh"


def tone(rgb, level):
    """Gli stessi colori del disegno, spenti o accesi."""
    if level == "d":
        return rgb * 0.42 + rgb.mean(-1, keepdims=True) * np.array([0.16, 0.18, 0.24])
    much = 0.45 if level == "l" else 1.0
    bright = np.clip(rgb * (1.0 + 0.5 * much), 0, 1)
    return bright + (np.array([0.86, 1.0, 1.0]) - bright) * np.clip(0.18 + 0.7 * rgb.max(-1, keepdims=True), 0, 1) * 0.62 * much


def spare(src, mine, level, name, bones):
    """Un disegno di ricambio: solo la pelle (mine), le righe restano quelle di sotto."""
    out = src.copy()
    rgb = out[..., :3]
    out[..., 3] *= mine & ~dark(rgb) & (rgb.max(-1) > 0.2)
    out[..., :3] = tone(rgb, level)
    part = Part(name, bones, BLOCK, INK)
    part.under = out
    return part


def build_parts(src):
    # I puntini chiari dello sfondo lungo il bordo: quando un pezzo passa davanti a un altro farebbero un filo bianco.
    rgb = src[..., :3]
    empty = src[..., 3] < 0.9
    edge = near_to(empty, 1.4) & (rgb.min(-1) > 0.12) & (rgb.max(-1) - rgb.min(-1) < 0.12)
    src[edge, :3] = np.array(INK) / 255.0
    clean = src.copy()

    new = lambda name, bones, **how: Part(name, bones, BLOCK, INK).reach(**{"shade": 0.94, "line": 4.2, **how})
    parts = {}

    def add(name, bones, *shapes, **how):
        parts[name] = new(name, bones, **how)
        parts[name].reach(*shapes)
        return parts[name]

    add("hind_far", ["hf1", "hf2", "hf3"], smooth_shape([(108, 176), (124, 166), (146, 156), (164, 160), (164, 178), (150, 192), (143, 204), (140, 213), (124, 214), (112, 196)]), like=slate, shade=0.9)
    add("belly", ["chest", "body", "hips"], smooth_shape([(74, 140), (70, 158), (90, 172), (118, 183), (150, 186), (186, 185), (206, 182), (222, 176), (224, 150), (190, 128), (130, 122)]), like=slate)
    add("arm_far", ["ff1"], smooth_shape([(50, 158), (54, 146), (72, 136), (90, 133), (104, 142), (108, 158), (100, 176), (86, 190), (70, 188), (56, 172)]), like=slate)
    add("front_far", ["ff2", "ff3"], like=slate)
    for name in ("c5", "c4", "c7", "c1", "c2", "c3"):
        add(name, [name], *([ROOTS[name]] if ROOTS[name] else []), like=gem)
    head = add("head", ["head", "chest", "body", "hips"], smooth_shape([(120, 116), (140, 112), (166, 112), (192, 124), (208, 146), (210, 166), (204, 182), (186, 185), (150, 186), (138, 183.5), (128, 171), (110, 150)]), like=slate)
    add("drill", ["drill"], outlined=False)
    add("brow", ["brow"], outlined=False)
    add("rump", ["hips"], smooth_shape([(184, 112), (200, 108), (222, 116), (232, 140), (226, 156), (204, 164), (188, 154)]), like=ochre)
    for name in ("c6", "c10"):
        add(name, [name], *([ROOTS[name]] if ROOTS[name] else []), like=gem)
    add("shell", ["body"], smooth_shape([(120, 78), (160, 78), (190, 92), (204, 112), (206, 136), (200, 152), (184, 158), (164, 152), (146, 146), (134, 128), (126, 100)]), like=ochre)
    for name in ("c8", "c9"):
        add(name, [name])
    add("shin", ["hn2", "hn3"], smooth_shape([(204, 184), (208, 168), (222, 160), (238, 164), (246, 178), (236, 192)]), like=slate)
    add("thigh", ["hn1"])
    add("shoulder", ["fn1"], ellipse(167, 132, 25, 27), like=slate)
    add("plate", ["fn1", "fn2"], smooth_shape([(152, 172), (156, 158), (176, 148), (198, 158), (199, 176), (186, 186), (164, 184)]), like=slate)
    add("front_near", ["fn2", "fn3"])

    # Le rocce dietro la spalla e gli anelli sotto il cappuccio di roccia: pezzi veri del disegno, spostati.
    parts["head"].under = hood(clean)

    # Il terzo dito della zampa dietro lontana, che il braccio copre: una copia del secondo.
    parts["hind_far"].under = moved(cut(clean, [(114, 201), (127, 201), (127, 214), (114, 214)]), 13, 0.7, (0.94, 0.94, 0.94))

    areas = {"front_near": FORE_NEAR, "plate": PLATE, "shoulder": SHOULDER, "thigh": THIGH, "shin": SHIN, "shell": SHELL, "rump": RUMP, "brow": BROW, "drill": DRILL, "head": HEAD,
             "front_far": FORE_FAR, "arm_far": UPPER_FAR, "belly": UNDER, "hind_far": HIND_FAR, **{n: c[3] for n, c in CRYSTALS.items()}}
    share(src, [(parts[name], areas[name]) for name in reversed(parts)], wide=4.4, even=0.9)
    fix_jaw(src, parts["head"], parts["arm_far"])
    scrub(src, list(parts.values()), areas)

    out = []
    for name, part in parts.items():
        out.append(part)
        if name == "c9":
            out += [spare(src, np.any([parts[n].real[..., 3] > 0.5 for n in group], 0), how, f"show_{k}{how}", [f"show_{n}{how}" for n in group]) for how in LEVELS for k, group in enumerate(GROUPS)]
        elif name == "drill":
            out += spinning(clean)
        elif name == "head":
            teeth = (poly_mask([(94, 141), (100, 138), (112, 142), (127, 134), (129, 142), (117, 158), (104, 161), (91, 156)]) > 0.5) & (src[..., 0] > src[..., 2] + 0.12)
            out.append(spare(src, teeth, "l", "show_rage", ["show_rage"]))
            lid = Part("lid_near", ["lid_near"], BLOCK, INK)
            lid.fill([(101, 134), (104, 127), (112, 126), (121, 127), (120, 137), (114, 141.5), (103, 140.5)], BONE)
            lid.stroke([(102, 139), (110, 140.5), (118, 137.5)], 2.6, (30, 6, 8))
            lid.outlined = False
            out.append(lid)
    return out


def hood(clean):
    """La testa sotto il cappuccio: l'ultimo anello continua, piu' largo e in ombra, cosi' puo' sporgersi e rientrare."""
    part = Part("x", [], BLOCK, INK)
    ring = [(70, 108), (78, 92), (94, 84), (114, 88), (128, 102), (134, 122), (126, 134), (112, 122)]
    part.fill([(118, 116), (138, 108), (158, 110), (156, 140), (132, 144), (118, 134)], SLATE)      # il collo, sotto l'orlo del carapace
    part.fill(smooth_shape(ring), (134, 98, 88))
    side = np.linspace(74, 92, 7)      # sotto la base della trivella, per quando sporge
    part.fill([(x, np.interp(x, *TOP_EDGE) - 2.5) for x in side] + [(x, np.interp(x, *LOW_EDGE)) for x in side[::-1]], (134, 98, 88))
    part.fill([(96, 116), (124, 112), (128, 124), (118, 131), (108, 134), (97, 138)], (140, 100, 90))      # sotto il sopracciglio
    part.stroke(curve([(74, 98), (90, 90), (106, 94), (118, 106), (122, 122)]), 2.4, EDGE)
    return part.painted()


def weigh(part, w):
    if part.name.startswith("show"):
        group = [bone[5:-1] for bone in part.bones]
        near = np.stack([np.min([segment_distance(w.p, s[k], s[(k + 1) % len(s)]) for k in range(len(s))], 0) * (rig_mole.inside(s, w.p) < 1) for s in (CRYSTALS[n][3] for n in group)]).argmin(0)
        for k, bone in enumerate(part.bones):
            w.put(bone, near == k)
    elif part.name == "head":
        # Il collo arriva fin sotto il carapace e in basso e' un tutt'uno col petto: segue il busto come la pancia.
        neck, back, front = step(8, 40, (w.x - 122) * 0.8 + (w.y - 140) * 0.6), step(176, 212, w.x), step(146, 108, w.x)
        w.put("head", 1 - neck).put("hips", neck * back).put("chest", neck * front).put("body", neck * np.maximum(1 - back - front, 0.0))
    elif part.name == "belly":
        rig_heavy.trunk(w, (176, 212), (146, 108))
    elif part.name == "plate":
        w.put("fn1", np.full(len(w.x), 0.5)).put("fn2", np.full(len(w.x), 0.5))
    elif part.name == "front_near":
        hand = step(190, 208, w.y)
        w.put("fn3", hand).put("fn2", 1 - hand)
    elif part.name == "front_far":
        hand = step(28, 46, (82 - w.x) * 0.62 + (w.y - 172) * 0.78)      # lungo l'avambraccio, che scende in diagonale
        w.put("ff3", hand).put("ff2", 1 - hand)
    elif part.name == "shin":
        foot = step(196, 206, w.y)
        w.put("hn3", foot).put("hn2", 1 - foot)
    else:
        w.leg(part.bones, -6.0, 2.0)


def clips():
    return rig_mole_geode.clips(Four(BONES, down=65.0, splay=(7.0, 38.0, -30.0, 14.0)))
