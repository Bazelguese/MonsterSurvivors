"""Ricetta del pesce palla, stadio 3: il pesce lungo di fiamma. Il corpo e' una maglia sola che serpeggia (testa, mezzo, coda); dentro la stessa
maglia le sette creste hanno un osso l'una, e le membrane di fuoco si tirano fra una e l'altra. Il fianco di lava ha i suoi pezzi accesi
di ricambio (show_h...: ci corre la vampata) e tutto il corpo ha la sua copia a fuoco spento (show_body...).
Si sforna con python3 tools/rig_bake.py pescepalla_3."""

import numpy as np

import rig_moves
import rig_puffer_hunter
from rig_core import Part, ellipse, poly_mask, smooth_shape, step, wipe
from rig_dots import sweep
from rig_float import Float
from rig_spines import Spine, above_ground, blend, cold, tucked, wedge

NAME = "pescepalla_3"
PICTURE = "pescepalla_3"
CRUMBS = 6
BLOCK = 1.0
INK = (10, 12, 20)
FLOATS = True
BLUE, MID, DARK, BELLY = (50, 135, 214), (27, 105, 195), (33, 72, 112), (82, 103, 153)
ROLES = rig_moves.ROLES
LEGS = []
CENTER = (96, 172)

# Le creste: da che osso dipendono, dove nascono, dove finiscono.
CREST = {"c1": ("head", (22, 148), (24.5, 128)), "c2": ("head", (43, 130), (58, 88)), "c3": ("body", (72, 126), (116, 78)), "c4": ("body", (102, 130), (150, 92)),
         "c5": ("mid", (124, 137), (164, 118)), "c6": ("tail1", (148, 143), (172, 134)), "c7": ("tail1", (163, 150), (180, 143))}
SPINES = [
    Spine("d1", "body", (77, 153), (105, 139.5), [(105.5, 137.5), (106, 142), (98, 146.3), (90, 150.5), (82, 155), (75, 159.3), (73, 158), (78, 153.5), (73, 152), (71, 150), (80, 145), (90, 141.6), (98, 139)], (0.0, 0.35)),
    Spine("d2", "body", (115, 153), (142, 150.5), [(143, 148.5), (143, 151.4), (136, 153.7), (130, 155.6), (122, 156.7), (115, 158.4), (113, 157.8), (113, 156), (116, 154), (114, 150), (121, 148.4), (122, 148.4)], (0.0, 0.35)),
    Spine("d3", "mid", (141, 158), (165, 159), [(166, 157), (166, 160.6), (153, 161), (141, 161), (139.8, 159), (141, 155.3), (157, 155.3), (161, 156.7)], (0.0, 0.35)),
]
SMOKES = {
    "c1": [(38.6, 95), (39, 98), (36.8, 103), (33, 107), (31, 111), (31.4, 121), (32, 124), (29, 126.8), (26, 129), (24, 128.8), (24, 119), (25.6, 115), (26.3, 109), (31, 104.3), (35, 101.6), (36, 97)],
    "c2": [(78.4, 58.6), (78.4, 61), (74, 64), (71.5, 66), (74.3, 68), (73, 72.5), (69, 77), (63.8, 81), (64.4, 86), (60, 90.5), (57.5, 92), (56.6, 86), (57.6, 80), (59, 75.4), (64, 74.6), (69, 72.6), (71, 70), (68.6, 67), (68.6, 64), (73, 59.6)],
    "c3": [(151, 58), (151, 61), (143, 62.4), (139, 64.4), (133, 71.4), (127, 74.4), (124, 79.4), (119, 82.4), (113, 82.8), (113.6, 79), (118, 74.6), (121, 70.6), (127, 68.6), (131, 65.4), (135, 60.6), (140, 58.6)],
    "c4": [(186, 71), (184.4, 75), (179, 79.4), (175, 81), (165, 81), (159, 84.6), (157.2, 88), (156.6, 92), (152, 96.3), (146.6, 96.3), (148.6, 93), (150, 90), (149.6, 84), (154, 80), (160, 76.6), (168, 76.6), (175, 77.6), (180, 74.6)],
    "c5": [(196.4, 103.5), (196.4, 107), (190, 108.5), (185, 112.5), (183.4, 116), (179, 118.5), (174, 117.5), (169, 115.6), (168, 117), (169.4, 119), (167, 121.4), (161, 122), (160, 119), (164.5, 117), (164.3, 113), (168, 110.8), (171, 113.4), (176, 112.8), (181, 110), (184, 105.6), (190, 103.6)],
    "c6": [(202, 118.6), (202, 121.4), (192, 122.4), (188, 128.4), (183, 129.4), (177.4, 129.4), (176.6, 133), (173, 136.4), (168, 137), (166.6, 134), (170, 131), (169.4, 129), (175, 125.6), (183, 124.6), (188, 122.6), (191, 119.6)],
    "c7": [(195.4, 132.6), (195.4, 135.4), (187, 136.4), (184.4, 140), (183.4, 145), (178, 146.4), (176.6, 144), (179.6, 142), (180.2, 138), (182, 134.6), (186, 132.6)],
    "d1": [(145.6, 117.6), (145.6, 120.6), (139, 123.4), (132, 124.6), (128.6, 128), (126, 130.3), (118, 130.6), (116.4, 133), (113.4, 137), (111, 140), (108, 142), (104.4, 142), (104, 138), (105, 133.6), (109, 133), (112, 129.6), (118, 126.6), (127, 125.6), (131, 122.6), (137, 121), (142, 118)],
}
FLAMES = {"c1": ((25, 128), (38, 96)), "c2": ((57.6, 91), (77, 60)), "c3": ((116, 79), (149, 60)), "c4": ((150, 93), (184, 73)), "c5": ((163, 119), (195, 105)), "c6": ((170, 134.5), (200, 120)), "c7": ((179, 143.5), (194, 134)), "d1": ((106, 139), (144, 119))}
# La lava: quattro tratti dal petto alla coda, e le ossa che muovono la pelle di ognuno.
LAVA = {"h1": ((84, 109), ("body",)), "h2": ((109, 128), ("body", "mid")), "h3": ((128, 150), ("mid", "tail1")), "h4": ((150, 187), ("mid", "tail1"))}
LAVA_SHAPE = [(84, 178), (90, 170), (98, 164), (108, 161.5), (120, 164), (128, 168.5), (134, 167), (142, 163.5), (152, 165), (166, 169), (187, 174.6), (170, 176), (156, 178), (140, 184), (126, 196), (112, 210.5), (108, 212), (100, 203), (100, 199), (105, 196), (106, 192), (100, 189), (90, 188), (84, 184)]

SKIN = ["body", "head", "mid", "tail1", "tail2", "up", "low"] + list(CREST)
BASE = [
    ("body", None, CENTER, (96, 120)), ("head", "body", (66, 176), (8, 170)), ("mid", "body", (120, 168), (154, 164)), ("tail1", "mid", (154, 164), (188, 164)), ("tail2", "tail1", (188, 164), (226, 164)),
    ("up", "tail2", (204, 152), (250, 113)), ("low", "tail2", (204, 174), (250, 201)),
] + [(k, *v) for k, v in CREST.items()]
BONES = BASE + [
    ("jaw", "head", (30, 178), (5, 181)), ("lid_near", "head", (34, 157), (34, 172)), ("lid_far", "head", (9.4, 162.5), (9.4, 171.5)),
    ("fin", "body", (84, 190), (120, 246)), ("finfar", "body", (46, 220), (47, 252)),
] + [s.bone() for s in SPINES] + [s.cold_bone() for s in SPINES] + [(f"smoke_{k}", k, *v) for k, v in FLAMES.items()]
# Il corpo spento: chi puo' ha il perno in mezzo al corpo, cosi' da spento si chiude tutto li'.
BONES += [(f"show_{b[0]}", b[0], b[2] if b[0] in ("tail2", "up", "low", "fin", "finfar") else CENTER, b[3]) for b in BONES if b[0] in SKIN + ["fin", "finfar"]]
BONES += [(f"show_{seg}_{bone}", bone, *next(b for b in BASE if b[0] == bone)[2:]) for seg, (_, bones) in LAVA.items() for bone in bones]
BONES += [(f"show_{fin}_body", "body", CENTER, (96, 120)) for fin in ("fin", "finfar")]
LOOSE = [("up", 0.2, 130.0, 10.0), ("low", 0.2, 120.0, 10.0), ("fin", 0.15, 150.0, 10.0), ("finfar", 0.25, 130.0, 9.0)] + [(f"smoke_{k}", 0.5, 60.0, 7.0) for k in FLAMES]

EYE = [(23.5, 167.5), (27, 166.3), (32, 163), (37, 157.6), (40.6, 157.2), (39.8, 162), (38.3, 167), (34, 171.8), (29, 172.3), (26.3, 170.6)]
EYE_FAR = [(6.4, 162.6), (8.6, 163.6), (12.3, 169), (11.8, 172), (9, 171.4), (6.6, 167)]
JAW = [(2, 169.3), (4.4, 169.6), (8, 174.6), (10, 177.3), (19.6, 177.3), (19.6, 170), (21.4, 169.8), (27.2, 176), (27.4, 180), (24, 185.3), (12, 187.3), (8, 186.6), (4.8, 182), (4.2, 178), (2, 176.6)]
FIN = [(60, 185), (66, 184.5), (76, 187), (88, 189), (98, 190.6), (100.6, 193), (100.3, 200), (103, 207.4), (108, 212), (114, 213.6), (121.6, 216.3), (120.4, 218.4), (114, 219.8), (110.6, 222), (109.6, 228), (109.6, 236), (111.6, 241), (116, 245), (123.4, 249), (120, 251.4), (108, 248.6), (96, 241.6),
       (87, 234.6), (80.4, 226), (77, 221), (73, 211.6), (66.6, 198)]
FIN_FAR = [(33.6, 216.6), (42, 220), (52, 222.4), (57, 224.2), (62, 225), (64.6, 229.6), (57, 230), (52.4, 232), (50.6, 238), (48, 245), (49.4, 254), (46, 252.6), (40.6, 243), (37.6, 232), (35, 222)]
VEILED = [(105, 135), (110, 131), (114, 127.5), (119, 126), (126, 126.4), (131, 126.6), (130, 130), (119, 132.5), (113, 136), (107, 138)]
# Sotto le parti che si muovono il corpo continua.
FLANK = [(9, 160), (60, 128), (150, 146), (156, 176), (140, 184), (110, 210), (93, 219), (77, 223.6), (57, 223.4), (34, 218), (12, 196), (10, 186)]

EDGE = [((3, 172), "jaw"), ((8, 184), "jaw"), ((12, 198), "body"), ((34, 217), "body"), ((57, 223), "body"), ((78, 223), "body"), ((109, 210), "body"), ((8, 160), "head"), ((12, 156), "head"), ((140, 183), "mid"), ((170, 176), "tail1"), ((190, 175), "tail2"),
        ((252, 113), "up"), ((252, 145), "tail2"), ((247, 176), "tail2"), ((253, 202), "low"), ((220, 122), "up"), ((222, 198), "low"), ((122, 249), "fin"), ((121, 217), "fin"), ((90, 236), "fin"), ((48, 252), "finfar"), ((38, 236), "finfar")] + [(v[2], k) for k, v in CREST.items()]


def hot(src, shape, span):
    """Un tratto di lava in piena vampata: il rosso scuro diventa arancio, l'arancio giallo, il giallo bianco."""
    out = src.copy()
    rgb = src[..., :3]
    lit = (rgb[..., 0] > rgb[..., 2] + 0.12) & (poly_mask(shape) > 0.5)
    x = (np.arange(src.shape[1]) + 0.5) * 256.0 / src.shape[1]
    lit &= (x >= span[0] - 0.6) & (x <= span[1] + 0.6)
    ramp = np.array([[216, 62, 30], [246, 112, 40], [255, 172, 62], [255, 226, 120], [255, 252, 224]]) / 255.0
    light = np.clip((0.75 * rgb[..., 0] + 1.1 * rgb[..., 1] - 0.28) / 1.2, 0, 0.999)
    out[..., :3] = ramp[(light * 5).astype(int)]
    out[..., 3] *= lit
    return out


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    own = lambda name, bones, shape: new(name, bones).reach(keeps=True, grow=0.0, outlined=False).take(src, shape)
    smokes = {}
    for name, shape in SMOKES.items():
        smokes[name] = new(f"smoke_{name}", [f"smoke_{name}"]).reach(keeps=True, grow=0.0, outlined=False)
        # Solo il fumo e la fiamma: le righe nere degli aculei restano al corpo.
        smokes[name].take_mask(src, (poly_mask(shape) > 0.5) & (src[..., 0] > 0.24) & (src[..., 0] > src[..., 2] + 0.02))
    spines = {s.name: own(s.name, ["body", "mid", s.name], s.shape) for s in SPINES}
    eye, eye_far = own("eye_near", ["head"], EYE), own("eye_far", ["head"], EYE_FAR)
    lid = new("lid_near", ["lid_near"])
    lid.fill([(23, 169), (26, 164.5), (32, 160.5), (36.5, 156.6), (41, 156.6), (40.4, 163), (38.6, 168), (34.4, 172.4), (28.6, 172.8), (25.4, 171.4)], BLUE).stroke([(25, 169.6), (31, 168.8), (38.6, 164.6)], 2.2)
    lid_far = new("lid_far", ["lid_far"])
    lid_far.fill(EYE_FAR, (40, 112, 186)).stroke([(7.2, 168.6), (11.6, 169.4)], 1.7)
    jaw = own("jaw", ["jaw"], JAW)
    # Dentro la bocca c'e' la fornace: la striscia fra labbro e mascella e' quella che si tira quando si apre.
    maw = new("maw", ["head", "jaw"]).reach(keeps=True, outlined=False)
    maw.fill([(8.5, 175.5), (28, 175.5), (26, 182), (20, 185), (10, 185)], (188, 44, 26)).fill([(11, 176.6), (26.4, 176.6), (24, 183), (13, 184)], (246, 122, 44)).fill([(14.5, 177.2), (24, 177.2), (21, 183), (16, 183)], (255, 214, 110))
    fin = new("fin", ["body", "fin"]).reach(smooth_shape([(62, 186), (76, 176), (98, 180), (104, 192), (92, 204), (72, 204)]), keeps=True, outlined=False, like=lambda c: c[..., 2] > c[..., 0] + 0.2).take(src, FIN)
    far = new("finfar", ["body", "finfar"]).reach(smooth_shape([(39, 215), (46, 211), (57, 215), (59, 223), (48, 226), (39, 221)]), keeps=True, line=1.6, like=lambda c: c[..., 2] > c[..., 0] + 0.05).take(src, FIN_FAR)
    body = new("body", list(SKIN)).reach(smooth_shape(FLANK), grow=0.0, line=1.6, shade=1.0)
    body.fill([(56, 180), (70, 180), (80, 200), (80, 224), (56, 224)], BELLY).fill([(56, 178), (104, 180), (112, 196), (110, 210), (93, 219), (79, 224), (72, 208), (62, 188)], (40, 120, 198)).fill([(76, 212), (92, 206), (110, 204), (110, 210), (93, 219), (79, 223)], DARK)
    body.fill([(8, 172), (30, 172), (28, 188), (10, 188)], (60, 84, 134))
    # Sotto il filo di fumo dell'aculeo grande la membrana continua.
    body.fill(VEILED, (255, 146, 60))
    others = list(smokes.values()) + list(spines.values()) + [eye, eye_far, jaw, fin, far]
    body.take_rest(src, [(0, 0), (256, 0), (256, 256), (0, 256)], others)
    dead = new("show_body", [f"show_{b}" for b in SKIN]).reach(keeps=True)
    dead.under = cold(body.real, [(0, 0), (256, 0), (256, 256), (0, 256)])
    veiled = (poly_mask(VEILED) > 0.5) & (body.real[..., 3] < 0.5)
    dead.under[veiled] = (0.36, 0.23, 0.26, 1.0)
    dead_fin, dead_far = new("show_fin", ["show_fin_body", "show_fin"]).reach(keeps=True), new("show_finfar", ["show_finfar_body", "show_finfar"]).reach(keeps=True)
    dead_fin.under, dead_far.under = cold(fin.real, FIN), cold(far.real, FIN_FAR)
    lava = []
    for seg, (span, bones) in LAVA.items():
        part = new(f"show_{seg}", [f"show_{seg}_{b}" for b in bones]).reach(keeps=True)
        part.under = hot(body.real, LAVA_SHAPE, span)
        lava.append(part)
    small = []
    for s in SPINES:
        off = new(f"show_{s.name}", [f"show_{s.name}"]).reach(keeps=True)
        off.under = cold(src, s.shape)
        small += [spines[s.name], off]
    parts = [smokes[k] for k in SMOKES if k != "d1"] + [far, dead_far, body, dead] + lava + small + [smokes["d1"], maw, jaw, eye, eye_far, lid, lid_far, fin, dead_fin]
    sweep(src, parts)
    return parts


def skin(x, y):
    """La pelle lungo il corpo, dal muso alla coda."""
    head, mid, tail1, tail2 = step(88, 44, x), step(106, 134, x), step(142, 166, x), step(178, 200, x)
    return {"head": head, "body": (1 - head) * (1 - mid), "mid": mid * (1 - tail1), "tail1": tail1 * (1 - tail2), "tail2": tail2}


def body_weights(x, y):
    shares = skin(x, y)
    # Il ventaglio della coda.
    far = np.hypot(x - 198, y - 163)
    out = step(8, 30, far) * shares["tail2"]
    high, down = wedge(x, y, (198, 163), 12, 40), wedge(x, y, (198, 163), -12, -36)
    shares["tail2"] = shares["tail2"] - out * (high + down)
    shares["up"], shares["low"] = out * high, out * down
    # Le creste: sopra la linea della schiena ogni punto va con le due piu' vicine.
    back = np.interp(x, [12, 22, 40, 60, 80, 100, 130, 150, 165, 180, 186], [160, 150, 134, 130, 127, 131, 139, 145, 151, 154, 158])
    free = step(0, 13, back - y) * step(190, 178, x)
    near = {}
    for name, (_, base, tip) in CREST.items():
        way = np.subtract(tip, base).astype(float)
        t = np.clip(((x - base[0]) * way[0] + (y - base[1]) * way[1]) / (way @ way), 0, 1)
        near[name] = 1.0 / (np.hypot(x - base[0] - t * way[0], y - base[1] - t * way[1]) + 1.5) ** 3
    total = sum(near.values())
    shares = {k: v * (1 - free) for k, v in shares.items()}
    shares.update({k: free * v / total for k, v in near.items()})
    return shares


def weigh(part, w):
    spine = next((s for s in SPINES if s.name == part.name), None)
    if spine:
        shares = skin(w.x, w.y)
        blend(w, spine, {"body": shares["head"] + shares["body"], "mid": shares["mid"] + shares["tail1"] + shares["tail2"]})
    elif part.name in ("body", "show_body"):
        for bone, much in body_weights(w.x, w.y).items():
            w.put(bone if part.name == "body" else f"show_{bone}", much)
    elif part.name[5:] in LAVA:
        shares = skin(w.x, w.y)
        bones = LAVA[part.name[5:]][1]
        total = sum(shares[b] for b in bones) + 1e-6
        for bone in bones:
            w.put(f"{part.name}_{bone}", shares[bone] / total)
    elif part.name.replace("show_", "") in ("fin", "finfar"):
        # L'attacco delle pinne e' pelle del fianco: resta li' e si tira, non gira.
        free = step(2, 26, (w.x - 78) * 0.5 + (w.y - 188) * 0.87) if part.name.endswith("fin") else step(219, 231, w.y)
        w.put(part.name, free).put(f"{part.name}_body" if part.name.startswith("show") else "body", 1 - free)
    elif part.name == "maw":
        low = step(176.5, 180, w.y)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "eye_far" or part.name == "eye_near":
        w.put("head", 1.0)
    else:
        w.chain(part.bones, 5.0)


def clips():
    made = rig_puffer_hunter.clips(Float(BONES, hip=(160, 170), shoulder=(40, 180), middle=CENTER, whip=[0.7, 1.0], late=0.05), LAVA, [b for b in SKIN + ["fin", "fin_body", "finfar", "finfar_body"] + [s.name for s in SPINES]])
    return above_ground(tucked(made, BONES, SKIN), BONES, EDGE, floor=8.0)
