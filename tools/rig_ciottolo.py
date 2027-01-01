"""Ricetta di Ciottolo (talpa, stadio 1): sta seduto e si regge sulle zampone davanti. Cammina come
su due stampelle: le punta, poi ci dondola in mezzo. Attacca tirandosi su e calandole insieme.
Si sforna con python3 tools/rig_bake.py ciottolo."""

import numpy as np

import rig_mole_stone
import rig_moves
from rig_core import Part, curve, smooth_shape, step, wipe
from rig_four import Four
from rig_moves import cycle, keys, paw, wave

NAME = "talpa_geode_1"
PICTURE = "talpa_geode_1"
BLOCK = 2.0
INK = (12, 3, 6)
INK_MAX = 0.09
SPUR = 5.2

BONES = [
    ("body", None, (150, 214), (150, 150)),
    ("chest", "body", (140, 180), (130, 140)),
    ("head", "chest", (142, 126), (70, 96)),
    ("snout", "head", (70, 98), (18, 102)),
    ("quill_top", "head", (118, 44), (146, 8)),
    ("quill_back", "head", (176, 64), (226, 90)),
    ("fringe", "head", (118, 126), (118, 148)),
    ("fn1", "chest", (138, 146), (142, 172)),
    ("fn2", "fn1", (142, 172), (132, 192)),
    ("fn3", "fn2", (132, 192), (114, 246)),
    ("ff1", "chest", (62, 146), (58, 164)),
    ("ff2", "ff1", (58, 164), (52, 182)),
    ("ff3", "ff2", (52, 182), (46, 236)),
    ("hn3", None, (206, 226), (208, 184)),
    ("lid_faint", "head", (102, 71), (102, 93)),      # l'occhio da svenuto: si vede solo quando e' a terra
    ("lid_sole", "body", (142, 216), (142, 246)),      # la pancia del sasso: da seduto non si vede
]
ROLES = {**rig_moves.ROLES, "hit": "schianta", "prowl": "incede"}      # incede: da selvatico, la prima creatura che si incontra
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1)]
LOOSE = [("quill_top", 0.22, 230.0, 15.0), ("quill_back", 0.3, 180.0, 13.0), ("fringe", 0.35, 200.0, 13.0)]

HEAD = [(0, 0), (256, 0), (256, 84), (230, 101), (212, 100.5), (205, 99.5), (200, 97.4), (194.5, 97.4), (186.5, 99.8), (188.2, 100), (190.2, 104), (190.3, 110), (194.4, 111), (194.4, 125), (189.8, 125), (189.8, 122.8), (185.6, 122.8), (185.6, 120.7), (181, 118.6), (181, 116.4), (172.4, 116.4), (172.4, 127), (168, 127.2), (166, 147), (158, 149), (148, 142), (138, 130), (131, 130),
        (130, 148), (122, 149), (114, 141), (106, 138.6), (97, 140), (92, 142.6), (80, 142.6), (75, 140.6), (75, 138.6), (66.6, 138.6), (66.4, 141), (62.2, 143.6), (62, 147), (58, 149.6), (52, 151), (48, 140), (40, 136), (32, 134), (32, 116), (0, 116)]
FRONT_FAR = [(6, 230), (6, 214), (20, 206), (18, 180), (12, 178), (12, 166), (26, 156), (34, 144), (46, 136), (54, 150), (70, 146), (74.8, 151), (79.8, 153), (79.8, 170), (78, 180), (79.6, 184), (79.6, 198), (77.6, 204), (77.6, 210), (83, 211.5), (92, 220), (87, 230), (73, 233), (73, 239), (56, 239), (52, 246), (36, 244), (34, 231)]
FRONT = [(86, 240), (86, 224), (98, 218), (99, 196), (102, 176), (106, 168), (106, 150), (116, 142), (130, 148), (138, 134), (150, 142), (161, 150), (162.8, 172), (162.8, 184), (165.8, 187), (165.8, 195.6), (161, 196.6), (161, 209), (156.6, 211.5), (154.5, 217), (149.6, 220), (145.8, 226), (149, 230), (149, 242), (140, 251), (122, 251), (118, 256), (104, 256), (100, 242)]
FOOT = [(179, 228), (181.2, 218), (181.2, 195.2), (185.4, 195.2), (185.4, 182.8), (197.4, 182.8), (197.6, 187), (202.8, 191), (204, 187.6), (208, 183), (211.6, 177), (218.8, 177), (219, 181), (223, 181.4), (223, 191), (226, 191), (227.4, 186), (236, 185), (248, 186), (248, 207), (239, 221), (225, 233), (213, 242), (191, 242)]


def build_parts(src):
    wipe(src, [(38, 130), (46, 130), (46, 137), (38, 137)], [(124, 242), (132, 242), (132, 249), (124, 249)])
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    parts = []
    body = new("body", ["body", "chest"])
    # La schiena e il petto continuano sotto la testa, e il fianco dietro il piede.
    body.reach(smooth_shape([(44, 160), (52, 120), (80, 92), (130, 78), (180, 82), (216, 108), (228, 150), (230, 200), (200, 228), (120, 230), (60, 222), (44, 196)]),
               like=lambda c: (c[..., 2] > c[..., 1]) & (c[..., 0] - c[..., 2] < 0.10))
    body.take_rest(src, [(50, 96), (240, 96), (240, 236), (50, 236)], [])
    parts.append(body)
    # Nel disegno il sasso e' tagliato piatto dove poggia: quando si inclina o rotola, sotto dev'essere tondo.
    sole = new("lid_sole", ["lid_sole"])
    round_ = curve([(62, 214), (70, 230), (92, 242), (122, 247), (152, 247), (184, 241), (208, 230), (218, 214)])
    sole.fill([(66, 205), *round_, (214, 205)], (44, 28, 39))
    for facet, tone in (([(84, 212), (110, 210), (116, 224), (94, 228)], (54, 36, 48)), ([(122, 220), (150, 218), (158, 234), (130, 238)], (36, 22, 31)), ([(162, 212), (190, 212), (186, 228), (164, 228)], (62, 44, 58)), ([(96, 230), (118, 228), (120, 242), (102, 238)], (34, 20, 29))):
        sole.fill(facet, tone)
    sole.stroke(round_, 4.0, INK)
    parts.append(sole)

    foot = new("foot", ["hn3"])
    foot.take(src, FOOT)
    parts.append(foot)
    ff = new("front_far", ["ff1", "ff2", "ff3"]).reach(smooth_shape([(36, 160), (40, 138), (58, 126), (76, 138), (78, 160), (56, 170)]))
    ff.take(src, FRONT_FAR)
    parts.append(ff)
    fn = new("front_near", ["fn1", "fn2", "fn3"]).reach(smooth_shape([(110, 164), (114, 138), (134, 124), (154, 136), (160, 160), (136, 174)]))
    fn.take(src, FRONT)
    parts.append(fn)

    head = new("head", ["head", "snout", "quill_top", "quill_back", "fringe"])
    head.take(src, HEAD)
    parts.append(head)
    # Svenuto: al posto dell'occhio che ride, una croce.
    faint = new("lid_faint", ["lid_faint"])
    faint.fill([(88, 78), (92, 73), (102, 71), (112, 73), (117, 78), (117, 86), (112, 91), (102, 93), (92, 92), (88, 88)], (134, 75, 74))
    faint.stroke([(94, 75), (110, 89)], 4.0, (34, 3, 7))
    faint.stroke([(110, 75), (94, 89)], 4.0, (34, 3, 7))
    faint.outlined = False
    parts.append(faint)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        up = step(206, 150, y)
        w.put("chest", up).put("body", 1 - up)
    elif part.name == "head":
        nose = step(78, 46, x) * step(80, 90, y) * step(120, 112, y)
        top = step(44, 16, y) * step(212, 180, x) * 0.85
        back = step(172, 214, x) * (1 - top) * 0.9
        low = step(128, 144, y) * 0.75
        w.put("snout", nose).put("quill_top", top).put("quill_back", back).put("fringe", low).put("head", np.maximum(1 - nose - top - back - low, 0.0))
    elif part.name == "lid_faint":
        w.put("lid_faint", np.ones_like(x))
    elif part.name == "lid_sole":
        w.put("lid_sole", np.ones_like(x))
    else:
        w.leg(part.bones, -6.0, 4.0)


def idle():
    """Dondola piano sulle zampone e annusa."""
    s = 4.0
    k = lambda *p: keys(s, p)
    c = lambda f: cycle(s, f)
    sniff = [(1.5, 0), (1.58, 7), (1.68, -1), (1.78, 7), (1.88, -1), (1.98, 6), (2.1, 0)]
    return {"seconds": s, "loop": True, "tracks": {
        "body.giro": c(wave(1.8, 0.0)), "body.y": c(wave(0.7, 0.25, 2)), "body.lungo": c(wave(0.012, 0.25, 2)), "chest.y": c(wave(1.4, 0.3, 2)), "chest.giro": c(wave(1.4, 0.15)),
        "head.giro": k((0, 0), (1.0, 2), (1.4, -6), (2.2, -6), (2.8, 2), (s, 0)), "head.y": c(wave(1.0, 0.4, 2)), "snout.giro": k((0, 0), *sniff, (s, 0)),
        "snout.lungo": k((0, 0), (1.4, 0), (1.6, 0.08), (2.0, 0.06), (2.2, 0), (s, 0)), "quill_top.giro": c(wave(2.5, 0.2, 2)), "quill_back.giro": c(wave(-3.0, 0.3, 2)), "fringe.giro": c(wave(3.0, 0.1, 2)),
        "fn.giro": k((0, 0), (3.0, 0), (3.1, -7), (3.2, 0), (3.3, -7), (3.4, 0), (s, 0)),
        "hn.giro": k((0, 0), (2.4, 0), (2.55, 12), (2.7, 0), (2.85, 9), (3.0, 0), (s, 0)),
    }}


def crutches(seconds, stride, high, ground=0.68):
    """Punta le zampone avanti, si solleva in mezzo e si risiede piu' in la'."""
    s = seconds
    k = lambda *p: keys(s, [(t * s, v) for t, v in p])
    t = {
        # 0 = le zampone toccano; 0.45 il sedere e' in volo; 0.7 e' seduto e le zampone ripartono.
        "body.y": k((0, 0), (0.12, -2), (0.4, high), (0.62, 1), (0.7, -3), (0.85, 2), (1, 0)), "body.giro": k((0, 5), (0.2, 9), (0.45, 1), (0.66, -8), (0.85, -5), (1, 5)),
        "chest.giro": k((0, 3), (0.3, 5), (0.66, -4), (1, 3)), "chest.y": k((0, -2), (0.35, 3), (0.68, -2), (0.85, 3), (1, -2)),
        "head.giro": k((0, 2), (0.15, 9), (0.45, -6), (0.7, 7), (0.85, -4), (1, 2)), "quill_top.giro": k((0, 0), (0.4, 7), (0.7, -9), (1, 0)), "quill_back.giro": k((0, 0), (0.4, -8), (0.7, 10), (1, 0)),
        "fringe.giro": k((0, 0), (0.4, -8), (0.7, 8), (1, 0)),
    }
    for name, late in (("fn", 0.0), ("ff", 0.05)):
        for what, values in paw(s, late, ground, stride, 15.0, -14.0).items():
            t[f"{name}.{what}"] = values
    for what, values in paw(s, 0.62, ground - 0.06, stride, high + 3.0, 18.0).items():
        t[f"hn.{what}"] = values
    return {"seconds": s, "loop": True, "stride": stride / ground, "tracks": t}


def slam():
    """Si tira su sul sedere con le zampone in aria, resta un attimo, e le cala tutte e due."""
    s = 1.25
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.28, -10), (0.36, -11), (0.47, 14), (0.76, 12), (1.06, 0), (s, 0)), "body.y": k((0, 0), (0.12, -3), (0.3, 7), (0.36, 8), (0.42, 13), (0.48, -5), (0.76, -3), (1.06, 1), (s, 0)),
        "body.giro": k((0, 0), (0.12, 4), (0.3, -17), (0.36, -19), (0.47, 15), (0.76, 12), (1.06, -1), (s, 0)), "chest.giro": k((0, 0), (0.3, -9), (0.36, -10), (0.47, 8), (0.76, 6), (1.06, 0), (s, 0)),
        "chest.y": k((0, 0), (0.32, 5), (0.47, -5), (0.76, -3), (s, 0)),
        "head.giro": k((0, 0), (0.3, 10), (0.36, 8), (0.47, 8), (0.54, -5), (0.62, 3), (0.76, -2), (1.06, 0), (s, 0)), "head.y": k((0, 0), (0.36, 3), (0.48, -5), (0.76, -2), (s, 0)),
        "snout.giro": k((0, 0), (0.34, -10), (0.48, 9), (0.6, -3), (0.8, 0), (s, 0)), "hn.giro": k((0, 0), (0.3, -14), (0.44, 14), (0.7, 6), (1.0, 0), (s, 0)), "hn.y": k((0, 0), (0.36, 0), (0.43, 6), (0.5, 0), (s, 0)),
        "quill_top.giro": k((0, 0), (0.32, 12), (0.5, -18), (0.7, 5), (1.0, 0), (s, 0)), "quill_back.giro": k((0, 0), (0.32, -14), (0.5, 20), (0.7, -5), (1.0, 0), (s, 0)),
        "fringe.giro": k((0, 0), (0.32, 12), (0.5, -14), (0.7, 5), (s, 0)),
    }
    for name, late in (("fn", 0.0), ("ff", 0.025)):
        t[f"{name}.x"] = k((0, 0), (0.1, 0), (0.28, 8), (0.36, 6), (0.42 + late, 34), (0.47 + late, 30), (0.76, 30), (0.9, 12), (1.06, 0), (s, 0))
        t[f"{name}.y"] = k((0, 0), (0.1, 0), (0.28 + late, 56), (0.37, 62), (0.42 + late, 46), (0.47 + late, 0), (0.76, 0), (0.92, 14), (1.06, 0), (s, 0))
        t[f"{name}.giro"] = k((0, 0), (0.1, 0), (0.28 + late, -46), (0.37, -52), (0.43 + late, -30), (0.47 + late, 0), (0.76, 0), (0.9, 12), (1.06, 0), (s, 0))
    t["ff.x"] = t["ff.x"] - k((0, 0), (0.12, 0), (0.28, 16), (0.37, 16), (0.44, 15), (0.76, 13), (0.92, 0), (s, 0))      # il braccio lontano resta attaccato
    return {"seconds": s, "loop": False, "beats": (0.36, 0.47, 0.76, 1.06), "tracks": t}


def clips():
    # Seduto: il perno e' il sedere, e quando rotola gira attorno al mezzo della palla.
    r = Four(BONES, down=6.0, middle=(142.0, 138.0), hip=(172.0, 236.0), shoulder=(100.0, 242.0))
    made = rig_mole_stone.clips(r)
    made.update(fermo=idle(), cammina=crutches(0.95, 34.0, 9.0), corre=crutches(0.5, 40.0, 15.0), schianta=slam(), incede=crutches(0.36, 48.0, 21.0, 0.54), galoppa=crutches(0.3, 50.0, 26.0, 0.18))
    for clip in made.values():
        turn = np.asarray(clip["tracks"]["body.giro"], float)
        lifted, upside = np.clip((-turn - 3.0) / 10.0, 0, 1), np.clip((np.abs((turn + 180.0) % 360.0 - 180.0) - 16.0) / 24.0, 0, 1)
        clip["tracks"]["lid_sole.lungo"] = np.maximum(lifted, upside)
    return made
