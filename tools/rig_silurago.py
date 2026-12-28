"""Ricetta di Silurago (barracuda, stadio 2): il barracuda lungo con quattro anelli di corrente infilati sul corpo.
L'onda gli corre dalla testa alla coda e gli anelli le vanno dietro. Si sforna con python3 tools/rig_bake.py silurago."""

import numpy as np

import rig_barracuda_needle
import rig_moves
from rig_core import RES, SIDE, Part, grid, near_to, over, patches, poly_mask, step, wipe
from rig_float import Float, off_ground

NAME = "barracuda_2"
PICTURE = "barracuda_2"
CRUMBS = 6      # granelli staccati da togliere (pixel dello sprite)
BLOCK = 1.0
INK = (0, 26, 26)
INK_MAX = 0.115
SPUR = 6.0
TIDY = True
FLOATS = True
STEEL, STEEL_DARK = (108, 120, 160), (72, 84, 120)
THROAT = (0, 14, 8)
SKIN = [(108, 120, 160), (138, 150, 186), (204, 206, 232), (128, 132, 160)]    # le fasce del corpo, dal dorso alla pancia
ROLES = rig_moves.ROLES
LEGS = []

BONES = [
    ("body", None, (100, 194), (100, 168)),
    ("head", "body", (82, 194), (6, 186)),
    ("jaw", "head", (54, 205), (14, 212)),
    ("lid", "head", (50, 178), (50, 190)),
    ("s1", "body", (112, 194), (144, 194)), ("s2", "s1", (146, 194), (178, 193)), ("s3", "s2", (180, 193), (212, 190)), ("tail", "s3", (214, 189), (248, 188)),
    ("r1", "body", (74, 192), (74, 140)), ("r2", "s1", (120, 193), (120, 158)), ("r3", "s2", (156, 192), (156, 162)), ("r4", "s3", (196, 190), (196, 162)),
    # Gli anelli spenti: gli stessi, senza luce. Si vedono solo quando e' a terra.
    ("show_r1", "r1", (74, 192), (74, 140)), ("show_r2", "r2", (120, 193), (120, 158)), ("show_r3", "r3", (156, 192), (156, 162)), ("show_r4", "r4", (196, 190), (196, 162)),
]
LOOSE = [("tail", 0.3, 120.0, 9.0)]

# La riga del dorso e quella della pancia: fra le due sta il corpo, anche dove gli anelli lo coprono.
TOP = [(0, 186), (10, 181), (30, 173), (44, 169.5), (56, 167.5), (70, 166.8), (90, 167), (100, 168.5), (110, 170), (120, 172), (130, 174.5), (140, 176), (150, 177.5), (160, 179), (170, 180), (180, 181), (190, 182), (200, 183), (210, 184), (222, 186)]
LOW = [(0, 206), (10, 212), (30, 216.5), (50, 219), (70, 220), (92, 220.5), (110, 219.5), (120, 218), (130, 216), (140, 214), (150, 212), (160, 210), (170, 208.5), (180, 207), (190, 205), (200, 202), (210, 199), (222, 197)]
LINE = 3.6                              # quanto il contorno sta fuori da quelle due righe
FINS = {
    "dorso": ([(93, 158), (95, 151), (104, 142), (112, 144), (111, 172), (92, 172)], [(82, 169), (92, 159), (105, 150.5), (107, 169)], (48, 60, 92)),
    "pancia": ([(84, 218), (101, 218), (101, 242), (88, 236), (82, 229)], [(80, 218), (95, 218), (95.5, 233.5), (88, 228)], (92, 104, 144)),
    "dorso_dietro": ([(172, 182), (173, 168), (180, 165), (188, 167), (189, 183)], [(172, 183), (175, 175), (182, 170.5), (187, 183)], (48, 60, 92)),
    "pancia_dietro": ([(174.5, 206), (186.5, 204), (186.5, 226), (174.5, 226)], [(171, 206), (184, 205), (184, 215.5), (176, 212)], (62, 74, 110)),
}
RINGS = {
    "r1": [(70, 132), (82, 132), (90, 146), (96, 156), (100, 166), (98, 186), (110, 187), (108, 202), (98, 202), (95, 214), (86, 222), (76, 236), (80, 246), (72, 256), (68, 246), (66, 242), (54, 240), (46, 228), (46, 216), (58, 216), (66, 226), (76, 218), (84, 204), (85, 178), (78, 172), (80, 164), (70, 160), (62, 166), (52, 168), (52, 158), (58, 148), (68, 146)],
    "r2": [(112, 156), (116, 148), (128, 144), (128, 154), (128, 160), (136, 168), (140, 180), (144, 190), (142, 206), (134, 212), (130, 230), (118, 238), (108, 238), (98, 226), (98, 218), (108, 217), (114, 224), (124, 214), (128, 196), (120, 188), (118, 178), (126, 178), (124, 172), (118, 169), (106, 170), (108, 160)],
    "r3": [(136, 164), (142, 156), (152, 154), (156, 160), (166, 158), (176, 156), (176, 166), (176, 178), (184, 188), (178, 196), (174, 216), (172, 232), (160, 228), (150, 236), (140, 236), (134, 226), (144, 224), (144, 212), (158, 212), (164, 204), (167, 184), (160, 174), (146, 176), (136, 172)],
    "r4": [(184, 172), (190, 164), (200, 158), (208, 158), (208, 168), (212, 172), (208, 180), (208, 200), (212, 206), (212, 216), (200, 214), (196, 224), (188, 216), (184, 214), (184, 204), (194, 200), (198, 188), (194, 180), (184, 182)],
}
# La meta' di ogni anello che passa dietro al corpo: nel disegno non si vede, ma quando l'anello si allarga deve esserci.
BEHIND = {
    "r1": [(66, 157), (59, 162), (51, 171), (45, 185), (43, 200), (46, 213), (52, 223), (57, 229)],
    "r2": [(118, 163), (112, 166), (105, 174), (100, 187), (99, 203), (101, 215), (106, 224), (111, 229)],
    "r3": [(150, 168), (144, 171), (139, 180), (137, 192), (140, 205), (146, 213), (152, 218)],
    "r4": [(195, 172), (190, 177), (186, 184), (184, 191), (186, 200), (190, 206), (195, 209)],
}
SPLINTERS = {"r2": [(132.3, 140, 216, 227)], "r3": [(134, 145.5, 216, 220.6)]}
JAW = [(8, 216), (11, 206), (15, 199), (19, 198), (22, 206), (25, 200), (29, 205), (33, 200), (37, 204.5), (46, 206), (54, 203), (59, 205), (61, 213), (57, 224), (40, 223), (20, 220), (4, 218)]
MOUTH = [(4, 188), (10, 187), (12, 184), (20, 185), (38, 191), (52, 200), (55, 205), (46, 208), (4, 210)]


def spent(image):
    """Lo stesso anello, spento: il giallo diventa bronzo scuro."""
    out = image.copy()
    out[..., :3] = out[..., :3].mean(-1, keepdims=True) * np.array([0.74, 0.66, 0.46])
    return out


def under_rings(src, taken, x, y, top, low):
    """Il corpo sotto gli anelli: ogni buco si riempie specchiando la pelle che ha accanto, alla stessa altezza fra
    dorso e pancia, cosi' le fasce di colore continuano; poi il contorno, e le pinne intere."""
    out = np.zeros_like(src)
    hole = near_to(taken, 0.7)
    deep = np.clip((y - top) / (low - top), 0, 1)
    chin = x > np.where(y > 204, 50 + 12 * (np.clip(y - 204, 0, 99) / 16) ** 2, 40)      # dove comincia la mascella finisce il corpo, tondo
    here = (y > top) & (y < low) & chin & (x < 222)
    left, right = np.zeros(hole.shape, int), np.zeros(hole.shape, int)
    for i in range(1, SIDE):
        left[:, i] = np.where(hole[:, i], left[:, i - 1] + 1, 0)
        right[:, SIDE - 1 - i] = np.where(hole[:, SIDE - 1 - i], right[:, SIDE - i] + 1, 0)
    rows, cols = np.nonzero(here)
    step_ = np.where(left[rows, cols] <= right[rows, cols], -2 * left[rows, cols], 2 * right[rows, cols])
    cols_from = np.clip(np.where(hole[rows, cols], cols + step_, cols), 0, SIDE - 1)
    high = np.interp((cols_from + 0.5) / RES, *zip(*TOP)), np.interp((cols_from + 0.5) / RES, *zip(*LOW))
    rows_from = np.clip(((high[0] + deep[rows, cols] * (high[1] - high[0])) * RES).astype(int), 0, SIDE - 1)
    skin = src[rows_from, cols_from]
    # Se anche li' c'e' un anello, o una riga nera, si prende il colore di quella fascia.
    bad = hole[rows_from, cols_from] | (skin[:, :3].max(-1) < 0.36)
    d = deep[rows, cols]
    out[rows, cols, :3] = np.where(bad[:, None], np.stack([np.select([d < 0.3, d < 0.44, d < 0.8], [c[k] for c in SKIN[:3]], SKIN[3][k]) for k in range(3)], -1) / 255.0, skin[:, :3])
    out[rows, cols, 3] = 1.0
    line = chin & (x < 222) & (((y > top - LINE) & (y < top + 0.6)) | ((y > low - 0.6) & (y < low + LINE)))
    out[line] = [0, 26 / 255.0, 26 / 255.0, 1]
    fins = Part("pinne", [], BLOCK, INK)
    for _, shape, color in FINS.values():
        fins.fill(shape, color, 4.5)
    fins = fins.painted()
    return over(fins, out)


def build_parts(src):
    wipe(src, [(73, 160), (78, 160), (78, 165), (73, 165)], [(112, 152), (116, 152), (116, 158), (112, 158)], [(150, 158), (155, 158), (155, 163), (150, 163)], [(174, 216), (180, 216), (180, 221), (174, 221)])
    warm = (src[..., 0] > src[..., 2] + 0.05) & (src[..., :3].max(-1) > 0.2)
    x, y = grid()
    top, low = (np.interp(x, *zip(*line)) for line in (TOP, LOW))
    trunk = (y > top - LINE) & (y < low + LINE)
    fins = np.zeros(trunk.shape, bool)
    for shape, _, _ in FINS.values():
        fins |= poly_mask(shape) > 0.5
    fish = lambda c: (c[..., 0] < c[..., 2] + 0.02) & (c.max(-1) > 0.2)
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    inside = {name: poly_mask(shape) > 0.5 for name, shape in RINGS.items()}
    owned = trunk | fins
    # Quello che sta fuori dal corpo e' degli anelli: ogni pixel al piu' vicino. Dentro, solo il giallo.
    far = np.stack([np.abs(x - c) for c in (74, 120, 156, 196)]).argmin(0)
    rings, behind, taken, dark, dark_behind = [], [], np.zeros(trunk.shape, bool), [], []
    fire = near_to(warm & (x > 45), 0.8)
    for i, (name, shape) in enumerate(RINGS.items()):
        ring = new(name, [name]).reach(outlined=False, grow=0.0, keeps=True, exact=True)
        mask = ~taken & (x > 42) & (x < 214) & ((inside[name] & fire) | (fire & (far == i) & ((x > 66) | (y < 171) | (y > 214))) | (~owned & (inside[name] | ((far == i) & ~np.any(list(inside.values()), axis=0)))))
        # Gli schizzi di contorno staccati dall'anello si tolgono: volerebbero da soli.
        for patch in patches(mask)[1:]:
            if patch.sum() < 60 * RES * RES:
                src[..., 3] *= ~(patch & (src[..., :3].max(-1) < 0.25))
                mask &= ~patch
        # Due schegge del contorno del corpo restavano attaccate agli anelli: sul filo del corpo tornano sue, piu' sotto si tolgono.
        for x0, x1, y0, y1 in SPLINTERS.get(name, []):
            chip = mask & (x > x0) & (x < x1) & (y > y0) & (y < y1)
            mask &= ~chip
            src[..., 3] *= ~(chip & ~trunk)
        ring.take_mask(src, mask)
        taken |= mask
        rings.append(ring)
        half = new(f"{name}_behind", [name]).reach(outlined=False, grow=0.0, keeps=True)
        behind.append(half.band(BEHIND[name], (17, (0, 32, 24)), (11, (170, 151, 35)), (8, (250, 223, 50))))
        off = new(f"show_{name}_behind", [f"show_{name}"]).reach(outlined=False, grow=0.0, keeps=True)
        dark_behind.append(off.band(BEHIND[name], (17, (0, 22, 20)), (11, (62, 55, 36)), (8, (98, 88, 62))))
    jaw = new("jaw", ["jaw"]).reach(outlined=False, grow=0.0, keeps=True)
    jaw.fill([(48, 206), (57, 204.5), (63, 207), (66, 213), (63, 219), (48, 219)], SKIN[3])
    jaw.fill([(48, 206), (57, 204.5), (63, 207), (64, 209), (48, 209)], SKIN[2])
    jaw.stroke([(48, 220.6), (58, 221), (63, 219.6)], 3.2)
    jaw.take(src, JAW)
    mouth = new("mouth", ["head", "jaw"]).reach(outlined=False, grow=2.0, keeps=True)
    mouth.fill([(15, 188), (36, 192), (56, 202), (56, 208), (18, 207)], THROAT)
    mouth.take(src, MOUTH, [JAW])
    body = new("body", ["head", "body", "s1", "s2", "s3", "tail"]).reach(outlined=False, grow=0.0, keeps=True)
    body.under = under_rings(src, taken, x, y, top, low)
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], rings + [jaw, mouth])
    lid = new("lid", ["lid"])
    lid.fill([(36, 181), (48, 178), (62, 177), (62, 186), (57, 192), (46, 192.5), (38, 187.5)], STEEL)
    lid.stroke([(40, 187.6), (50, 188.4), (60, 187.8)], 2.4)
    for ring in rings:
        off = new(f"show_{ring.name}", [f"show_{ring.name}"])
        off.under = spent(ring.real)
        dark.append(off)
    return behind + dark_behind + [mouth, body, jaw, lid] + rings + dark


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        cuts = [(94, 70), (104, 122), (138, 156), (172, 190), (206, 222)]
        head, s1, s2, s3, tail = (step(a, b, x) for a, b in cuts)
        w.put("head", head).put("body", (1 - head) * (1 - s1)).put("s1", s1 * (1 - s2)).put("s2", s2 * (1 - s3)).put("s3", s3 * (1 - tail)).put("tail", tail)
    elif part.name == "mouth":
        low = step(196, 208, y)
        w.put("jaw", low).put("head", 1 - low)
    else:
        w.chain(part.bones, 4.0)


def clips():
    made = off_ground(rig_barracuda_needle.clips(Float(BONES, hip=(196, 190), shoulder=(60, 194), middle=(124, 194))), [b for b in BONES if not b[0].startswith("show")], PICTURE, extra=[((74, 254), "r1"), ((120, 240), "r2"), ((156, 234), "r3"), ((196, 226), "r4")])
    # Rovesciato tocca coi suoi anelli afflosciati, piu' in basso di quanto conta chi lo tiene sopra il terreno.
    for title, points in (("cade", [(0, 0), (0.6, 0), (0.7, -11), (1.0, -11)]), ("si_rialza", [(0, -11), (0.12, -11), (0.3, 0), (1.3, 0)])):
        made[title]["tracks"]["body.y"] = made[title]["tracks"]["body.y"] + rig_moves.keys(made[title]["seconds"], points)
    return made
