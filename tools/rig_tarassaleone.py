"""Ricetta di Tarassaleone (leone, stadio 3): il leone che ruggisce, col soffione nel vento. Le scie d'aria ondeggiano
dietro di lui coi semi, le foglie del collare si muovono, la mascella si chiude e si apre. Si sforna con
python3 tools/rig_bake.py tarassaleone."""

import numpy as np

import rig_cut
import rig_dots
import rig_heavy
import rig_lion_roar
import rig_moves
from rig_core import Part, grid, poly_mask, smooth_shape, spread, step, wipe
from rig_four import Four

NAME = "leone_3"
PICTURE = "leone_3"
BLOCK = 2.0
INK = (4, 8, 4)
INK_MAX = 0.12
OLIVE, LEAF, SHADE, BELLY, DOWN = (118, 138, 86), (92, 114, 66), (66, 84, 50), (150, 162, 210), (128, 142, 204)
TUFT, DOWN_DARK = (146, 160, 214), (112, 126, 190)
SPUR = 6.0
TIDY = True
# Da elite: il passo pesante (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}

BONES = [
    ("body", None, (136, 186), (112, 172)),
    ("hips", "body", (148, 186), (176, 180)),
    ("chest", "body", (118, 186), (80, 176)),
    ("ruff", "chest", (92, 168), (76, 196)),
    ("head", "chest", (100, 152), (40, 124)),
    ("puff", "head", (66, 128), (72, 72)),
    ("jaw", "head", (62, 142), (34, 166)),
    ("wa", "puff", (92, 66), (150, 57)),
    ("wb1", "puff", (118, 96), (160, 92)), ("wb2", "wb1", (160, 92), (206, 83)),
    ("wc1", "chest", (112, 142), (150, 138)), ("wc2", "wc1", (150, 138), (192, 116)), ("wc3", "wc2", (192, 116), (252, 88)),
    ("wl", "head", (26, 140), (6, 140)),
    ("tail1", "hips", (164, 166), (192, 174)), ("tail2", "tail1", (192, 174), (210, 146)),
    ("fn1", "chest", (110, 186), (112, 212)), ("fn2", "fn1", (112, 212), (112, 236)), ("fn3", "fn2", (112, 236), (92, 248)),
    ("ff1", "chest", (74, 188), (72, 212)), ("ff2", "ff1", (72, 212), (68, 232)), ("ff3", "ff2", (68, 232), (52, 242)),
    ("hn1", "hips", (156, 176), (174, 212)), ("hn2", "hn1", (174, 212), (178, 230)), ("hn3", "hn2", (178, 230), (164, 242)),
    ("hf1", "hips", (134, 182), (138, 208)), ("hf2", "hf1", (138, 208), (136, 222)), ("hf3", "hf2", (136, 222), (124, 232)),
]
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
LOOSE = [("puff", 0.12, 110.0, 8.0), ("ruff", 0.3, 130.0, 10.0), ("wa", 0.5, 60.0, 6.0), ("wb1", 0.4, 60.0, 6.0), ("wb2", 0.6, 50.0, 5.0), ("wc1", 0.3, 70.0, 7.0), ("wc2", 0.5, 60.0, 6.0), ("wc3", 0.7, 50.0, 5.0), ("wl", 0.4, 60.0, 6.0), ("tail1", 0.3, 120.0, 10.0), ("tail2", 0.6, 90.0, 8.0)]

TAIL = [(160, 157), (166, 160), (186, 167), (189, 158), (194, 156), (194, 150), (206, 148), (206, 141), (214, 141), (214, 160), (219, 168), (212, 184), (203, 185), (190, 182), (172, 178), (165, 170)]
FRONT = [(96, 188), (100, 182), (110, 188), (116, 180), (123, 184), (125, 200), (130, 214), (138, 217), (132, 224), (122, 228), (124, 234), (120, 246), (112, 254), (92, 254), (87, 246), (88, 235), (96, 232), (99, 226), (95, 214), (95, 196)]
FRONT_FAR = [(47, 206), (58, 194), (64, 200), (72, 204), (84, 198), (90, 206), (87, 214), (82, 228), (80, 242), (74, 247), (50, 247), (47, 236), (52, 227), (56, 223), (50, 214)]
HIND_FAR = [(127, 192), (142, 192), (150, 204), (151, 214), (146, 228), (142, 237), (122, 237), (122, 230), (124, 226), (137, 217), (134, 208), (128, 206)]
HIND = [(132, 176), (136, 162), (146, 152), (156, 156), (163, 168), (168, 180), (170, 190), (176, 188), (186, 184), (188, 192), (186, 200), (190, 193), (198, 193), (197, 210), (197, 220), (188, 224), (192, 238), (187, 247), (163, 247), (159, 240), (160, 230), (166, 226), (164, 220), (156, 217), (152, 207), (146, 194), (140, 184)]
BODY = [(66, 170), (112, 150), (138, 148), (152, 148), (152, 200), (128, 200), (118, 206), (104, 206), (98, 206), (84, 206), (84, 196)], [(88, 192), (98, 192), (98, 206), (88, 206)]
MANE = [(14, 134), (14, 122), (17, 106), (26, 88), (30, 80), (44, 72), (60, 64), (80, 64), (84, 68), (98, 72), (112, 84), (124, 94), (133, 107), (133, 114), (139, 120), (139, 132), (124, 132), (119, 140), (112, 152), (98, 168), (92, 177), (52, 182), (49, 174), (38, 172), (30, 165), (22, 158), (24, 150), (20, 140)]
COLLAR = [(20, 166), (26, 158), (34, 164), (42, 172), (52, 182), (74, 178), (92, 177), (98, 168), (112, 152), (118, 145), (138, 145), (138, 155), (133, 160), (138, 168), (128, 173), (126, 181), (116, 182), (111, 191), (100, 187), (95, 184), (92, 197), (88, 204), (82, 198), (72, 206), (62, 200), (58, 195), (50, 205), (45, 205), (44, 197), (38, 195), (28, 193), (28, 184), (24, 180)]
WIND_A = [(58, 68), (76, 58), (94, 58), (94, 44), (118, 44), (122, 56), (152, 54), (152, 60), (120, 72), (98, 77), (80, 66)]
WIND_B = [(110, 88), (122, 81), (143, 81), (142, 88), (143, 68), (168, 68), (168, 80), (210, 80), (210, 88), (168, 99), (172, 118), (148, 122), (148, 109), (130, 110), (120, 104)]
WIND_C = [(116, 140), (124, 132), (140, 129), (160, 127), (184, 118), (184, 104), (194, 90), (210, 90), (222, 84), (256, 84), (256, 96), (228, 104), (228, 114), (210, 114), (200, 130), (180, 149), (140, 149), (112, 149)]
# Il fianco del soffione dietro la nuca, dove nasce la scia di sotto: e' suo, se no la palla resta tagliata.
NAPE = [(122, 128), (125.5, 131), (124.5, 138), (121.5, 144), (117, 149.5), (110, 156), (90, 170), (76, 150), (100, 128)]
WIND_L = [(0, 110), (18, 110), (15, 124), (14, 132), (0, 132)], [(8, 144), (20, 144), (24, 152), (22, 160), (30, 170), (8, 168)]


def build_parts(src):
    wipe(src, [(166, 174), (189, 178), (190, 187), (166, 187)], [(136, 145), (142, 145), (142, 150), (136, 150)])
    # La punta di foglia dietro la nuca: sta sul soffione senza toccare il collare, e a testa bassa si alzava come una linguetta.
    rig_cut.erase(src, [(126.3, 119), (139, 119), (139, 130.3), (126.3, 130.3)], [(133.5, 130.3), (137, 130.3), (137, 133), (133.5, 133)], [(13.5, 129.5), (15.8, 129.5), (15.8, 131), (13.5, 131)])
    rgb = src[..., :3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    x, y = grid()
    sky = (b > 0.5) & (b >= 0.98 * g)      # il soffione e il vento: azzurro e bianco
    rig_cut.repaint(src, [(107, 196), (114, 196), (114, 206), (107, 206)], INK, lambda c: c[..., 2] > 0.4)
    new = lambda name, bones: Part(name, bones, BLOCK, INK).reach(outlined=True, line=3.4)
    parts = []
    gone = np.zeros(src.shape[:2], bool)
    for name, bones, shapes, root in (("wind_c", ["wc1", "wc2", "wc3"], [WIND_C], [(92, 156), (100, 140), (122, 134), (132, 142), (120, 152), (100, 162)]), ("wind_b", ["wb1", "wb2"], [WIND_B], [(96, 100), (104, 88), (122, 86), (132, 96), (124, 108), (104, 112)]),
                                      ("wind_a", ["wa"], [WIND_A], [(66, 76), (74, 62), (96, 60), (104, 70), (96, 82), (76, 84)]), ("wind_l", ["wl"], WIND_L, [(8, 130), (14, 114), (28, 116), (34, 150), (26, 166), (14, 160)])):
        wind = Part(name, bones, BLOCK, INK).reach(smooth_shape(root), outlined=False, grow=3.0, keeps=True)
        mask = np.any([poly_mask(shape) > 0.5 for shape in shapes], 0)
        if name == "wind_c":
            mask = mask & ((y < 144) | sky) & ~rig_cut.area_of(NAPE)      # il bordo di sotto e' suo, la riga nera della foglia no
        mask = mask & ~(rig_cut.area_of(MANE) & (g < 0.5)) & ~((g > 1.12 * b) & (y > 150))      # l'orlo del soffione e le foglie restano ai loro
        wind.take_mask(src, mask & ~gone)
        gone |= mask
        parts.append(wind)
    face = np.hypot((x - 54) / 34.0, (y - 138) / 36.0) < 1.0
    leafy = (g > 1.12 * b) & (y > 150) & ~face
    fluff = (rig_cut.area_of(MANE) & ~leafy) | (sky & (y > 140) & (y < 188) & (x > 48) & (x < 114))
    fluff |= rig_cut.area_of(NAPE) & sky
    fluff |= rig_cut.area_of([(18, 138), (34, 150), (37, 170), (22, 168), (17, 160)]) & ~((g > 1.12 * b) & (g > 0.25))      # la barba
    collar_area = rig_cut.area_of(COLLAR) & ~fluff
    mine = lambda points: rig_cut.area_of(points) & ~collar_area & ~fluff
    tail = new("tail", ["tail1", "tail2"]).fill(smooth_shape([(146, 168), (156, 156), (168, 162), (170, 174), (158, 180), (146, 178)]), LEAF)
    hf = new("hind_far", ["hf1", "hf2", "hf3"]).fill(smooth_shape([(122, 206), (122, 180), (134, 168), (148, 174), (152, 192), (148, 208), (146, 228), (130, 228), (131, 214)]), SHADE)
    hf.fill(smooth_shape([(120, 236), (122, 228), (130, 224), (142, 226), (144, 236), (132, 239)]), BELLY)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).fill(smooth_shape([(58, 210), (58, 184), (72, 170), (88, 182), (88, 206), (72, 216)]), LEAF)
    hn = new("hind_near", ["hips", "hn1", "hn2", "hn3"])
    fn = Part("front_near", ["chest", "fn1", "fn2", "fn3"], BLOCK, INK).reach(outlined=False).fill(smooth_shape([(97, 206), (97, 178), (106, 164), (118, 164), (124, 180), (123, 204), (110, 212)]), OLIVE)
    body = new("body", ["chest", "body", "hips"]).fill(smooth_shape([(72, 192), (72, 172), (90, 160), (112, 154), (138, 151), (156, 154), (167, 170), (170, 190), (160, 205), (146, 196), (126, 194), (108, 206), (84, 206)]), OLIVE)
    body.fill(smooth_shape([(78, 200), (80, 192), (98, 190), (122, 190), (140, 188), (146, 194), (126, 194), (108, 203), (88, 204)]), BELLY)
    # Il collare continua sotto il soffione col colore del soffione in ombra: alzando la testa non si apre niente.
    collar = Part("collar", ["ruff", "head"], BLOCK, INK).reach(outlined=False).fill(smooth_shape([(30, 172), (44, 154), (84, 148), (102, 144), (114, 146), (116, 152), (110, 170), (92, 186), (52, 186)]), DOWN)
    for tx, ty in ((40, 158), (54, 156), (68, 154), (82, 152), (96, 149), (108, 146), (47, 167), (61, 166), (75, 164), (89, 161), (102, 158)):      # ciuffi: la gola non e' una lastra liscia
        lean = 0.12 * (tx - 70)
        collar.fill([(tx - 5, ty - 5), (tx + 5, ty - 5), (tx + 4 + lean, ty + 4), (tx + lean, ty + 13), (tx - 3 + lean, ty + 4)], TUFT if ty > 157.5 else DOWN_DARK)
    mane = Part("mane", ["puff", "head", "jaw"], BLOCK, INK).reach(outlined=False)
    cuts = [(mane, fluff), (collar, collar_area), (fn, mine(FRONT)), (hn, rig_cut.area_of(HIND)), (body, mine(list(BODY)) & ~((g > 1.1 * b) & (y > 191) & (x > 124))), (ff, mine(FRONT_FAR)), (hf, rig_cut.area_of(HIND_FAR) & ~(sky & (y < 205))), (tail, rig_cut.area_of(TAIL))]
    # Le punte rimaste fuori da ogni sagoma vanno a chi ce le ha accanto: nessun puntino che vola via.
    left = ~np.any([area for _, area in cuts], 0)
    for size in (4.0, 10.0):
        for k, (part, area) in enumerate(cuts):
            more = spread(area, size) & left
            cuts[k] = (part, area | more)
            left &= ~more
    rig_cut.share(src, cuts, 0.12, 4.4, lines={"mane": 1.4}, without=gone, even=0.6)
    # Le briciole nere dei denti del collare rimaste sull'orlo del soffione: alzando la testa sembrerebbero cuciture.
    rig_cut.touch_up(src, mane, [(48, 174), (62, 174), (80, 168), (98, 163), (111, 148), (120, 148), (120, 190), (46, 190)], DOWN, lambda c: c[..., 2] < 0.62)
    parts = parts + [tail, hf, ff, body, hn, fn, collar, mane]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        rig_heavy.trunk(w, (134, 162), (128, 96))
    elif part.name == "mane":
        far = np.hypot((x - 46) / 44.0, (y - 138) / 34.0)
        soft = step(0.95, 1.6, far)
        # La mascella: la bocca aperta e' disegnata, chiudendosi si accorcia da sola.
        jaw = step(144, 161, y) * step(68, 58, x) * (1 - soft)
        w.put("puff", soft).put("jaw", jaw).put("head", 1 - soft - jaw)
    elif part.name == "collar":
        # Le foglie sono cucite al petto, il fondo azzurro nascosto sotto la palla va con la testa: in mezzo si allunga solo lui.
        follow = step(1.0, 0.74, np.hypot(x - 70, y - 122) / 55.0)
        w.put("ruff", 1 - follow).put("head", follow)
    elif part.name.startswith("wind") or part.name == "tail":
        w.chain(part.bones, 3.0)
    elif part.name in ("hind_near", "front_near"):
        # In cima coscia e spalla sono tutt'uno col corpo: li' si muovono con lui, e il taglio non si apre.
        root, up, low, foot = part.bones
        top, knee, heel = ((192, 164), (204, 218), (228, 240)) if part.name == "hind_near" else ((204, 180), (206, 220), (234, 246))
        top, knee, heel = step(*top, y), step(*knee, y), step(*heel, y)
        w.put(root, top).put(up, (1 - top) * (1 - knee)).put(low, (1 - top) * knee * (1 - heel)).put(foot, (1 - top) * knee * heel)
    else:
        w.leg(part.bones, -6.0, 3.0)


def clips():
    return rig_lion_roar.clips(Four(BONES, down=26.0, splay=(24.0, 18.0, -14.0, -10.0)))
