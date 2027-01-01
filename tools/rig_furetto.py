"""Ricetta di Scintillo (furetto, stadio 1). Coda, quattro zampe, busto col collo, mandibola,
bocca, testa, palpebre. Dove un pezzo ne copriva un altro il disegno non c'era: qui viene
completato (pancia dietro le zampe, collo sotto la testa, quarta zampa, interno della bocca).
Si sforna con python3 tools/rig_bake.py furetto."""

import numpy as np

import rig_moves
from rig_moves import keys
from rig_ferret import back_up
from rig_core import RES, Part, curve, poly_mask, step

NAME = "furetto_1"
PICTURE = "furetto_mascherato_1"

INK = (3, 13, 11)
RED = (172, 40, 36)
RED_DARK = (126, 32, 32)
LEG = (69, 28, 29)
BEIGE = (174, 149, 126)
MASK = (255, 42, 34)
MASK_DARK = (92, 20, 22)
MOUTH = (74, 12, 20)
TONGUE = (206, 84, 92)
TOOTH = (250, 238, 214)
MUZZLE = (120, 72, 66)

# Le ossa: nome, da chi dipende, dove gira, dove finisce.
BONES = [
    ("body", None, (128, 190), (100, 180)),
    ("hips", "body", (152, 188), (172, 188)),
    ("chest", "body", (104, 180), (78, 172)),
    ("neck", "chest", (84, 166), (82, 138)),
    ("head", "neck", (84, 134), (50, 100)),
    ("jaw", "head", (54, 133), (20, 134)),
    ("ear_near", "head", (100, 92), (112, 66)),
    ("ear_far", "head", (38, 70), (34, 56)),
    ("flame", "head", (88, 106), (106, 98)),
    ("lid_near", "head", (60, 97), (60, 122)),
    ("lid_far", "head", (13, 95), (13, 113)),
    ("tail1", "hips", (168, 206), (190, 209)),
    ("tail2", "tail1", (190, 209), (210, 213)),
    ("tail3", "tail2", (210, 213), (230, 208)),
    ("tail4", "tail3", (230, 208), (250, 188)),
    ("fn1", "chest", (112, 188), (115, 214)),
    ("fn2", "fn1", (115, 214), (113, 236)),
    ("fn3", "fn2", (113, 236), (100, 244)),
    ("ff1", "chest", (74, 184), (74, 206)),
    ("ff2", "ff1", (74, 206), (70, 224)),
    ("ff3", "ff2", (70, 224), (56, 230)),
    ("hn1", "hips", (156, 192), (151, 212)),
    ("hn2", "hn1", (151, 212), (164, 225)),
    ("hn3", "hn2", (164, 225), (150, 232)),
    ("hf1", "hips", (116, 184), (111, 204)),
    ("hf2", "hf1", (111, 204), (124, 217)),
    ("hf3", "hf2", (124, 217), (110, 224)),
]
# Le zampe: coscia, gamba, piede, e da che parte piega il ginocchio (+1 = in avanti).
# Da selvatico (la prima creatura che si incontra): il trotto (prowl).
ROLES = {**rig_moves.ROLES, "prowl": "incede"}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", 1), ("hf1", "hf2", "hf3", 1)]
# Le ossa morbide: vanno dietro al movimento da sole (quanto, molla, freno).
LOOSE = [("tail1", 0.25, 90.0, 9.0), ("tail2", 0.5, 70.0, 7.0), ("tail3", 0.75, 55.0, 6.0), ("tail4", 1.0, 45.0, 5.0),
         ("ear_near", 0.7, 160.0, 12.0), ("ear_far", 0.7, 160.0, 12.0), ("flame", 0.6, 120.0, 10.0)]


# Il filo sotto il mento, dove finisce la testa e comincia il collo.
CHIN = [(62, 141.8), (70, 140.2), (77, 138.2), (86, 134.2), (91, 131.7), (97, 127.5), (101, 123), (104.3, 117), (106.3, 111)]
SPUR = 5.6   # niente punte di contorno nella parte nascosta


def build_parts(src):
    parts = []
    # --- Coda: sotto al sedere continua, cosi' puo' alzarsi senza staccarsi.
    tail = Part("tail", ["tail1", "tail2", "tail3", "tail4"], 0.0, INK)
    tail.fill(curve([(182, 186), (166, 190), (157, 204), (164, 220), (184, 229)]), BEIGE, 5.0, False)
    tail.fill(curve([(163, 204), (164, 196), (170, 190), (184, 187), (186, 204), (175, 204.5), (163, 204)]), (250, 234, 207))
    tail.exact, tail.grow = True, 1.5
    tail.take(src, [(173, 178), (256, 178), (256, 240), (182, 240), (177, 228), (175.5, 223), (172.8, 212), (173, 200)])
    parts.append(tail)

    # --- Zampa dietro lontana: quasi tutta nascosta nel disegno. E' la copia di
    # quella vicina, piu' scura, al posto che dicono i pezzetti che si vedono.
    haunch = [(149, 178), (145, 181.5), (141.5, 185.5), (138.5, 191), (136.5, 197), (136, 210), (141, 217), (145, 220), (141, 224), (140, 238), (150, 246), (177, 244),
              (177.2, 227), (174.6, 221.5), (172.8, 212), (173.5, 190), (175, 186), (171, 178), (160, 174), (151, 176)]
    near = src.copy()
    near[..., 3] *= poly_mask(haunch) > 0.5
    far = np.zeros_like(src)
    dx, dy = -42 * RES, -8 * RES
    far[:dy, :dx] = near[-dy:, -dx:]
    lum = far[..., :3].copy()
    far[..., :3] = lum * np.array([0.50, 0.52, 0.60])
    hf = Part("hind_far", ["hf1", "hf2", "hf3"], 0.0, INK)
    hf.under = far
    # I pezzetti che nel disegno si vedono, e niente altro.
    hf.exact = True
    hf.take(src, [(94, 217), (104, 218), (104, 228), (99, 232), (94, 232)])
    hf.take(src, [(126, 210), (133, 210), (137, 215), (138, 221), (132, 232), (126, 232)])
    parts.append(hf)

    # --- Zampa davanti lontana: la coscia continua sotto il petto.
    ff = Part("front_far", ["ff1", "ff2", "ff3"], 0.0, INK)
    ff.fill([(60, 200), (61, 182), (68, 174), (80, 174), (87, 184), (86, 206)], LEG, 4.0)
    ff.fill([(62, 206), (62, 184), (86, 184), (85, 206)], LEG)
    ff.exact = True
    ff.take(src, [(56, 184), (62, 186.5), (70, 194), (78, 199.5), (86, 202.5), (89.5, 206), (92, 209), (92, 216), (86, 242), (44, 242), (44, 220), (56, 214)])
    parts.append(ff)

    # --- Busto e collo: la pancia continua dietro le zampe vicine, il collo sotto la testa.
    body = Part("body", ["hips", "chest", "neck", "head"], 0.0, INK).reach(grow=3.5)
    belly = curve([(60, 183), (70, 193), (84, 201), (97, 206), (116, 210.5), (134, 212.5), (156, 209), (168, 202), (174, 190), (172, 178)])
    body.fill([(58, 176), (100, 164), (160, 166)] + belly[::-1], RED_DARK)
    body.fill([(98, 176), (110, 168), (168, 168), (172, 190), (150, 194), (128, 190), (104, 196)], RED)
    body.stroke(belly, 5.0)
    # Il collo, sotto la testa.
    body.fill([(53, 146), (54, 122), (66, 108), (84, 100), (100, 96), (110, 98), (111, 106), (110, 146)], BEIGE)
    body.fill([(86, 146), (87, 126), (91, 98), (100, 96), (110, 98), (111, 106), (111, 146)], RED_DARK)
    body.stroke([(51, 146), (52, 122)], 5.0)
    chin = [(40, 146), (50, 141.5), *CHIN, (107, 101), (130, 101)]
    body.take(src, chin + [(200, 150), (178, 184), (174.5, 184), (171, 178), (165, 173), (118, 173), (112, 175), (103, 182), (96, 190), (98, 206), (86, 204), (76, 198), (66, 190), (58, 182), (44, 180), (36, 150)])
    body.take(src, [(112, 172), (165, 172), (171, 178), (171, 211), (100, 211), (100, 184)])   # la pancia fra le due zampe
    parts.append(body)

    # --- Zampa dietro vicina, con la coscia.
    hn = Part("hind_near", ["hn1", "hn2", "hn3"], 0.0, INK)
    # Dietro si lascia un filo di pelle al busto: la riga della groppa resta li' quando la zampa parte.
    hn.take(src, haunch[:5] + [(136, 211), (136.5, 217), (141, 220.5), (147, 222), (141, 229), (140, 238), (150, 246), (177, 244), (177.2, 227), (174.6, 221.5), (172.8, 212), (172, 200), (169.5, 190), (166.5, 182), (160, 176.5), (151, 176)])
    parts.append(hn)

    # --- Zampa davanti vicina, con la spalla.
    fn = Part("front_near", ["fn1", "fn2", "fn3"], 0.0, INK)
    fn.take(src, [(97.5, 191), (103, 184), (110, 178), (120, 178), (122.5, 181), (124, 190), (125.5, 200), (126.8, 210), (128, 221), (128.8, 226), (129.5, 240), (127, 256), (88, 256), (88, 232),
                  (100, 230.5), (104, 228), (104, 219), (99, 208), (98, 200)])
    parts.append(fn)

    # --- Bocca: l'interno si allunga fra labbro e mandibola; coi denti di sopra.
    lip = [(11, 124), (20, 127.5), (28, 128), (36, 130.5), (47, 132.5), (54, 133)]
    mouth = Part("mouth", ["head", "jaw"], 0.0, INK).reach(keeps=True)
    mouth.fill([(12, 122), (22, 124), (36, 126), (54, 129), (54, 137), (44, 139), (26, 137), (14, 131)], MOUTH, 3.0)
    mouth.fill([(24, 134), (36, 132), (46, 135), (40, 138), (28, 137)], TONGUE)
    parts.append(mouth)
    fangs = Part("fangs", ["head"], 0.0, INK).reach(keeps=True, line=1.0)
    fangs.fill([(18, 124), (24, 125), (21.5, 136)], TOOTH)
    fangs.fill([(36, 127), (43, 129), (38.5, 140)], TOOTH)
    fangs.fill([(27, 126), (31, 126), (29, 131)], TOOTH)
    parts.append(fangs)

    jaw = Part("jaw", ["jaw"], 0.0, INK).reach(keeps=True)
    under = [(x, y) for x, y in lip]
    jaw.fill([(14, 125), (30, 126), (56, 130), (56, 139), (30, 139), (17, 132)], MUZZLE)
    jaw.take(src, under + [(55, 136), (53.5, 141.5), (52, 146), (30, 146), (6, 134), (6, 124)])
    # Il dente di sotto, che si vede solo a bocca aperta.
    parts.append(jaw)

    head = Part("head", ["head", "ear_near", "ear_far", "flame"], 0.0, INK)
    head.take(src, [(0, 124)] + under + [(55, 138), (50, 141.5), *CHIN, (107.6, 108), (110.5, 105.2), (113.2, 103.8), (117, 102), (126, 100), (126, 50), (0, 50)])
    # Il bordo della nuca resta al collo: se no a testa alta ne pende un ciuffo nero sotto l'orecchio.
    head.exact = True
    parts.append(head)

    # --- Palpebre: chiuse di regola non si vedono (l'osso le schiaccia in alto).
    for name, cx, cy, rx, ry in (("lid_near", 60.5, 111, 13.5, 14.0), ("lid_far", 13, 104, 6.0, 10.0)):
        lid = Part(name, [name], 0.0, INK)
        ring = [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 28, endpoint=False)]
        lid.fill(ring, MASK)
        # Chiuso e' una riga quasi dritta: tonda sembrava un sorriso.
        low = [(cx + rx * 0.86 * u, cy + ry * (0.5 + 0.12 * (1 - u * u))) for u in np.linspace(-1, 1, 12)]
        lid.stroke(low, 3.2, MASK_DARK)
        parts.append(lid)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "body":
        back = step(100, 158, x)
        up = step(174, 142, y) * step(136, 120, x)
        # La cima del collo segue la testa: cosi' sulla nuca non si apre mai.
        nape = step(126, 98, y)
        w.put("neck", up * (1 - nape)).put("head", up * nape)
        w.put("hips", back * (1 - up)).put("chest", (1 - back) * (1 - up))
    elif part.name == "head":
        near = step(100, 66, y) * step(84, 108, x) * 0.8     # sfuma piano: se no, girando, l'orlo dell'orecchio si piega in una punta
        far = step(70, 60, y) * step(48, 38, x) * 0.7
        flame = step(88, 106, x) * step(84, 92, y) * step(126, 112, y) * 0.6 * step(114, 104, x) * (1 - near)
        w.put("ear_near", near).put("ear_far", far).put("flame", flame).put("head", 1 - near - far - flame)
    elif part.name == "mouth":
        low = step(125, 135, y) * step(56, 44, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "tail":
        w.chain(part.bones, 3.0)
    else:
        w.leg(part.bones)


# Le orecchie sono tonde e attaccate alla testa: di piu' si stirerebbero come corna.
GAINS = {"ear_near.giro": 0.22}


def startle():
    """La schivata del cucciolo: si schiaccia, schizza su con la schiena ad arco e la coda dritta come una spazzola, ricade col
    sedere in aria e saltella ancora una volta prima di tornare. Momenti come nella schivata comune."""
    s = 0.55
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.045, -11), (0.13, 21), (0.21, -9), (0.255, -11), (0.31, 7), (0.36, -4), (0.44, 1), (s, 0)),
        "body.x": k((0, 0), (0.045, 4), (0.13, -9), (0.22, -8), (0.31, -4), (0.4, 0), (s, 0)),
        "body.giro": k((0, 0), (0.045, 3), (0.12, 13), (0.22, 17), (0.31, -5), (0.4, 2), (s, 0)),
        "chest.giro": k((0, 0), (0.13, 5), (0.24, 1), (0.36, 0), (s, 0)), "hips.giro": k((0, 0), (0.13, -11), (0.24, -4), (0.33, 5), (0.42, 0), (s, 0)),
        "chest.x": k((0, 0), (0.13, -7), (0.23, 3), (0.34, 0), (s, 0)), "hips.x": k((0, 0), (0.13, 8), (0.23, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.045, 8), (0.12, -11), (0.23, -15), (0.32, 4), (0.42, -2), (s, 0)), "neck.lungo": k((0, 0), (0.045, -0.12), (0.13, -0.06), (0.32, 0.08), (0.44, 0), (s, 0)),
        "head.giro": k((0, 0), (0.045, 4), (0.13, 0), (0.23, -4), (0.32, -8), (0.42, 3), (s, 0)),
        "jaw.giro": k((0, 0), (0.05, 0), (0.12, 26), (0.22, 12), (0.32, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.04, 0.85), (0.1, 0), (0.33, 0), (0.37, 0.8), (0.43, 0), (s, 0)), "lid_far.lungo": k((0, 0), (0.04, 0.8), (0.1, 0), (0.33, 0), (0.37, 0.8), (0.43, 0), (s, 0)),
        "ear_near.giro": k((0, 0), (0.05, -26), (0.14, 14), (0.24, -18), (0.34, 8), (s, 0)), "ear_far.giro": k((0, 0), (0.05, -16), (0.14, 10), (0.24, -10), (0.34, 5), (s, 0)),
        "flame.lungo": k((0, 0), (0.05, -0.1), (0.14, 0.34), (0.26, 0.08), (0.36, 0.14), (s, 0)), "flame.giro": k((0, 0), (0.06, 8), (0.15, -12), (0.26, 10), (0.38, -4), (s, 0)),
        # La coda: giu' un attimo, poi tutta dritta, e a ogni rimbalzo frusta in ritardo.
        "tail1.giro": k((0, 0), (0.035, -8), (0.1, 58), (0.24, 62), (0.33, 22), (0.42, 32), (s, 0)), "tail2.giro": k((0, 0), (0.045, -10), (0.12, 40), (0.25, 26), (0.35, 28), (0.45, 2), (s, 0)),
        "tail3.giro": k((0, 0), (0.055, -12), (0.14, 22), (0.27, -8), (0.37, 22), (0.47, -8), (s, 0)), "tail4.giro": k((0, 0), (0.08, -14), (0.18, 4), (0.29, -22), (0.39, 20), (0.49, -8), (s, 0)),
    }
    for n, late, x in (("fn", 0.0, 10.0), ("ff", 0.012, 8.0)):
        t[f"{n}.x"] = k((0, 0), (0.05, 0), (0.12 + late, 4), (0.2 + late, x + 6), (0.27, x + 6), (0.31 + late, x), (0.36, 2), (0.44, 0), (s, 0))
        t[f"{n}.y"] = k((0, 0), (0.05, 0), (0.12 + late, 26), (0.19 + late, 0), (0.27, 0), (0.31 + late, 13), (0.355 + late, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.05, 0), (0.12 + late, 26), (0.18 + late, -10), (0.2 + late, 0), (0.27, 0), (0.31 + late, 24), (0.355 + late, 0), (s, 0))
    for n, late in (("hn", 0.0), ("hf", 0.012)):
        t[f"{n}.x"] = k((0, 0), (0.05, 0), (0.13 + late, 10), (0.22 + late, 2), (0.31, 4), (0.36, 0), (s, 0))
        t[f"{n}.y"] = k((0, 0), (0.05, 0), (0.13 + late, 28), (0.225 + late, 0), (0.27, 0), (0.31 + late, 11), (0.36 + late, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.05, 0), (0.13 + late, 34), (0.22 + late, 0), (0.27, 0), (0.31 + late, 22), (0.36 + late, 0), (s, 0))
    return {"seconds": s, "loop": False, "beats": (0.13, 0.36), "tracks": t}


def buck():
    """Il balzo del cucciolo: parte a molla tutto allungato, in aria scalcia indietro a gambe all'aria e la coda gira come una
    frusta; atterra sulle zampe davanti, poi cade il sedere e rimbalza. Momento: tocca terra."""
    s = 0.7
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, -10), (0.03, -12), (0.12, 9), (0.25, 13), (0.42, -6), (0.49, -11), (0.57, 5), (0.63, -2), (s, 0)),
        "body.x": k((0, -5), (0.12, 7), (0.26, 0), (0.42, 5), (0.5, 3), (0.6, 0), (s, 0)),
        "body.giro": k((0, 3), (0.1, -23), (0.18, -6), (0.29, 25), (0.36, 25), (0.44, 13), (0.5, 0), (0.58, -6), (0.65, 1), (s, 0)),
        "chest.x": k((0, -5), (0.11, 9), (0.26, -4), (0.42, 4), (0.52, 0), (s, 0)), "hips.x": k((0, 6), (0.11, -9), (0.24, 4), (0.32, -5), (0.44, 3), (0.54, 0), (s, 0)),
        "chest.giro": k((0, 0), (0.11, -6), (0.28, 6), (0.42, 0), (s, 0)), "hips.giro": k((0, 6), (0.11, -10), (0.22, 10), (0.31, 18), (0.42, 0), (0.5, -6), (0.6, 0), (s, 0)),
        "neck.giro": k((0, 4), (0.11, 14), (0.3, -24), (0.42, -20), (0.5, 10), (0.6, -4), (s, 0)), "neck.lungo": k((0, -0.1), (0.12, 0.14), (0.28, 0), (0.42, 0.05), (0.5, -0.1), (0.6, 0.05), (s, 0)),
        "head.giro": k((0, 0), (0.11, -4), (0.3, 4), (0.42, 0), (0.49, 10), (0.57, -9), (0.65, 3), (s, 0)),
        "jaw.giro": k((0, 0), (0.12, 0), (0.22, 26), (0.4, 20), (0.47, 0), (s, 0)),
        "lid_near.lungo": k((0, 0.4), (0.08, 0), (0.42, 0.2), (0.48, 0.85), (0.55, 0), (s, 0)), "lid_far.lungo": k((0, 0.4), (0.08, 0), (0.42, 0.2), (0.48, 0.85), (0.55, 0), (s, 0)),
        "ear_near.giro": k((0, -10), (0.12, -26), (0.34, 16), (0.48, -14), (0.58, 10), (s, 0)), "ear_far.giro": k((0, -6), (0.12, -16), (0.34, 10), (0.48, -8), (0.58, 6), (s, 0)),
        "flame.giro": k((0, 0), (0.12, -14), (0.34, 14), (0.5, -8), (0.6, 4), (s, 0)), "flame.lungo": k((0, 0), (0.12, 0.05), (0.26, 0.32), (0.45, 0), (s, 0)),
        "tail1.giro": k((0, 14), (0.1, -20), (0.22, 10), (0.34, 34), (0.46, 34), (0.54, 6), (0.62, 14), (s, 0)), "tail2.giro": k((0, 14), (0.12, -18), (0.25, 24), (0.36, 20), (0.48, 14), (0.57, -8), (0.65, 6), (s, 0)),
        "tail3.giro": k((0, 10), (0.14, -16), (0.27, 28), (0.38, -4), (0.5, 22), (0.6, -10), (s, 0)), "tail4.giro": k((0, 10), (0.16, -16), (0.29, 30), (0.4, -18), (0.52, 24), (0.62, -12), (s, 0)),
    }
    for n, late in (("fn", 0.0), ("ff", 0.02)):
        t[f"{n}.x"] = k((0, 0), (0.03, 0), (0.11 + late, 28), (0.25 + late, 12), (0.4, 14), (0.52, 12), (0.58 + late, 5), (0.64, 0), (s, 0))
        t[f"{n}.y"] = k((0, 0), (0.03, 0), (0.11 + late, 34), (0.25 + late, 18), (0.4 + 0.5 * late, 0), (0.53, 0), (0.58 + late, 9), (0.63 + late, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.03, 0), (0.11 + late, 26), (0.25 + late, 30), (0.36, -12), (0.41, 0), (0.53, 0), (0.58 + late, 18), (0.63 + late, 0), (s, 0))
    for n, late in (("hn", 0.0), ("hf", 0.025)):
        t[f"{n}.x"] = k((0, 0), (0.05, 0), (0.13 + late, -17), (0.21 + late, 4), (0.31 + late, -27), (0.38, -20), (0.455 + late, 2), (0.56, 0), (s, 0))
        t[f"{n}.y"] = k((0, 0), (0.05, 0), (0.13 + late, 8), (0.21 + late, 32), (0.31 + late, 46), (0.38, 34), (0.455 + late, 0), (s, 0))
        t[f"{n}.giro"] = k((0, 0), (0.05, 0), (0.12 + late, 44), (0.21 + late, 30), (0.31 + late, 68), (0.38, 50), (0.455 + late, 0), (s, 0))
    return {"seconds": s, "loop": False, "beats": (0.42,), "tracks": t}


def pounce():
    """Il salto addosso, da cucciolo che gioca: sculetta con la coda alta, si lancia tutto disteso con le zampe avanti, ci atterra
    sopra a quattro zampe e rimbalza via. Momenti come nel salto comune."""
    clip = rig_moves.pounce()
    s = clip["seconds"]
    k = lambda *p: keys(s, p)
    clip["tracks"].update({
        "body.y": k((0, 0), (0.1, -10), (0.24, -15), (0.3, -16), (0.38, 8), (0.52, 8), (0.62, 3), (0.68, -9), (0.75, -13), (0.88, -8), (0.96, 6), (1.06, 6), (1.18, -9), (1.28, 2), (s, 0)),
        "body.giro": k((0, 0), (0.12, 7), (0.28, 8), (0.38, -26), (0.5, -8), (0.62, 15), (0.7, 11), (0.88, 6), (0.98, -10), (1.1, -4), (1.2, 5), (s, 0)),
        "hips.x": k((0, 0), (0.11, 4), (0.15, -5), (0.19, 5), (0.23, -5), (0.28, 6), (0.4, -9), (0.55, 5), (0.68, -4), (0.9, 0), (s, 0)),
        "hips.y": k((0, 0), (0.11, 4), (0.15, 7), (0.19, 4), (0.23, 7), (0.28, 3), (0.4, 0), (s, 0)),
        "neck.lungo": k((0, 0), (0.28, -0.14), (0.42, 0.2), (0.68, 0.24), (0.9, 0.06), (s, 0)),
        "tail1.giro": k((0, 0), (0.1, 30), (0.15, 20), (0.19, 34), (0.23, 20), (0.29, 30), (0.4, -20), (0.6, 30), (0.75, 22), (0.96, 0), (1.18, 26), (s, 0)),
        "tail2.giro": k((0, 0), (0.12, 22), (0.17, 4), (0.21, 24), (0.25, 4), (0.31, 18), (0.44, -14), (0.63, 20), (0.8, 10), (0.99, -10), (1.21, 16), (s, 0)),
        "tail3.giro": k((0, 0), (0.14, 16), (0.19, -8), (0.23, 18), (0.27, -8), (0.33, 14), (0.48, -14), (0.67, 18), (0.84, -4), (1.02, -12), (1.24, 14), (s, 0)),
        "tail4.giro": k((0, 0), (0.16, 14), (0.21, -14), (0.25, 16), (0.29, -12), (0.36, 14), (0.52, -16), (0.71, 20), (0.88, -10), (1.05, -14), (1.27, 14), (s, 0)),
    })
    for n, late in (("fn", 0.0), ("ff", 0.02)):
        clip["tracks"][f"{n}.x"] = k((0, 0), (0.29, 0), (0.39 + late, 30), (0.5 + late, 34), (0.63 + late, 32), (0.72, 26), (0.88, 22), (0.99 + late, 12), (1.15, 0), (s, 0))
        clip["tracks"][f"{n}.y"] = k((0, 0), (0.29, 0), (0.39 + late, 38), (0.5 + late, 36), (0.63 + late, 26), (0.69, 5), (0.74, 0), (0.88, 0), (0.99 + late, 20), (1.15, 0), (s, 0))
        clip["tracks"][f"{n}.giro"] = k((0, 0), (0.29, 0), (0.39 + late, 22), (0.5 + late, -6), (0.63 + late, -34), (0.7, -4), (0.88, 0), (0.99 + late, 34), (1.15, 0), (s, 0))
    for n, late in (("hn", 0.0), ("hf", 0.025)):
        clip["tracks"][f"{n}.x"] = k((0, 0), (0.3, 0), (0.4 + late, -26), (0.52 + late, -22), (0.64, 4), (0.7, 4), (0.89, 2), (1.0 + late, 6), (1.16, 0), (s, 0))
        clip["tracks"][f"{n}.y"] = k((0, 0), (0.3, 0), (0.4 + late, 8), (0.52 + late, 24), (0.64, 16), (0.72, 0), (0.89, 0), (1.0 + late, 18), (1.16, 0), (s, 0))
        clip["tracks"][f"{n}.giro"] = k((0, 0), (0.3, 0), (0.38 + late, 46), (0.52 + late, 56), (0.64, 14), (0.72, 0), (0.89, 0), (1.0 + late, 30), (1.16, 0), (s, 0))
    return clip


def flop():
    """La caduta del cucciolo: un sobbalzo, le zampe gli scappano da tutte le parti e casca molle di pancia, una gamba indietro;
    il muso batte per ultimo e la coda gli ricade dietro. Resta spalmato per terra. Momento come nella caduta comune."""
    s = 1.0
    k = lambda *p: keys(s, p)
    t = {
        "body.y": k((0, 0), (0.07, 9), (0.15, -4), (0.24, -11), (0.35, -30), (0.42, -24), (0.5, -29), (s, -29)), "body.x": k((0, 0), (0.07, -8), (0.2, -10), (0.35, -2), (s, -2)),
        "body.giro": k((0, 0), (0.07, -13), (0.17, 6), (0.24, -5), (0.35, 6), (0.42, 2), (0.52, 5), (s, 5)), "hips.x": k((0, 0), (0.15, 7), (0.24, -5), (0.36, -5), (s, -5)),
        "chest.giro": k((0, 0), (0.24, 0), (0.38, 12), (0.6, 14), (s, 14)), "chest.x": k((0, 0), (0.07, -5), (0.36, 6), (s, 6)),
        "neck.giro": k((0, 0), (0.07, -20), (0.17, 14), (0.25, -4), (0.36, 22), (0.44, 26), (0.56, 62), (0.63, 54), (0.72, 60), (s, 60)),
        "neck.lungo": k((0, 0), (0.36, -0.08), (0.56, 0.12), (s, 0.1)),
        "head.giro": k((0, 0), (0.07, -10), (0.17, 12), (0.26, -12), (0.36, 4), (0.44, -20), (0.57, -56), (0.64, -48), (0.73, -54), (s, -54)), "head.y": k((0, 0), (0.44, 0), (0.57, -16), (0.63, -12), (0.72, -16), (s, -16)),
        "jaw.giro": k((0, 0), (0.06, 30), (0.3, 18), (0.5, 10), (0.58, 14), (0.68, 3), (s, 3)),
        "lid_near.lungo": k((0, 0), (0.05, 0.9), (0.13, 0.25), (0.3, 0.45), (0.5, 0.7), (0.58, 1), (s, 1)), "lid_far.lungo": k((0, 0), (0.05, 0.9), (0.13, 0.25), (0.3, 0.45), (0.5, 0.7), (0.58, 1), (s, 1)),
        "ear_near.giro": k((0, 0), (0.08, -26), (0.34, 14), (0.46, -10), (0.58, 16), (0.7, -24), (s, -22)), "ear_far.giro": k((0, 0), (0.08, -14), (0.34, 8), (0.58, 8), (0.7, -14), (s, -12)),
        "flame.giro": k((0, 0), (0.1, -14), (0.38, 14), (0.6, 8), (s, 4)), "flame.lungo": k((0, 0), (0.3, 0.1), (0.7, -0.28), (s, -0.3)),
        "tail1.giro": k((0, 0), (0.09, 22), (0.25, 14), (0.38, 46), (0.52, 34), (0.66, 2), (0.72, 7), (0.8, 3), (s, 3)), "tail2.giro": k((0, 0), (0.11, 14), (0.28, 6), (0.42, 26), (0.56, 26), (0.69, 0), (0.76, 5), (s, 3)),
        "tail3.giro": k((0, 0), (0.13, 12), (0.3, -8), (0.45, 18), (0.59, 24), (0.72, -8), (s, -4)), "tail4.giro": k((0, 0), (0.15, 14), (0.33, -12), (0.48, 14), (0.62, 26), (0.76, -14), (0.84, -8), (s, -10)),
        "fn.x": k((0, 0), (0.12, 0), (0.2, 6), (0.34, 34), (s, 36)), "fn.y": k((0, 0), (0.05, 0), (0.08, 9), (0.13, 0), (0.17, 7), (0.21, 0), (s, 0)),
        "ff.x": k((0, 0), (0.15, 0), (0.24, 8), (0.36, 24), (s, 25)), "ff.y": k((0, 0), (0.06, 0), (0.09, 9), (0.14, 0), (0.2, 7), (0.25, 0), (s, 0)),
        "hn.x": k((0, 0), (0.2, 0), (0.35, -20), (s, -22)), "hn.y": k((0, 0), (0.05, 0), (0.08, 7), (0.13, 0), (0.22, 0), (0.28, 6), (0.35, 0), (s, 0)),
        "hf.x": k((0, 0), (0.18, 0), (0.33, 14), (s, 15)), "hf.y": k((0, 0), (0.06, 0), (0.09, 7), (0.14, 0), (s, 0)),
    }
    return {"seconds": s, "loop": False, "beats": (0.35,), "tracks": t}


def scramble(lying):
    """Si rialza: apre un occhio, alza prima il muso, si tira su di scatto un pezzo per volta e si scrolla dalla testa alla coda."""
    return back_up(lying, {
        "body.y": [(0.42, 0), (0.55, 7), (0.65, -4), (0.75, 1), (0.9, 0)], "body.giro": [(0.12, 0), (0.28, -12), (0.46, 6), (0.58, -4), (0.7, 0)],
        "neck.giro": [(0.1, 0), (0.27, -16), (0.5, 0)], "head.giro": [(0.54, 0), (0.6, 14), (0.67, -14), (0.74, 12), (0.81, -9), (0.9, 0)],
        "lid_near.lungo": [(0.12, 0), (0.18, -0.6), (0.24, -0.1), (0.3, -0.4), (0.4, 0)], "ear_near.giro": [(0.56, 0), (0.63, -24), (0.7, 24), (0.77, -18), (0.86, 0)],
        "flame.lungo": [(0.5, 0.05), (0.66, 0.34), (0.9, 0)], "hips.giro": [(0.66, 0), (0.72, 5), (0.79, -5), (0.86, 4), (0.94, 0)],
        "tail1.giro": [(0.12, 0), (0.22, 7), (0.4, 12), (0.6, 20), (0.74, 28), (0.81, 12), (0.88, 24), (0.96, 6)], "tail3.giro": [(0.6, -8), (0.76, 16), (0.83, -12), (0.9, 12), (0.97, -4)],
        "fn.y": [(0.16, 0), (0.26, 8), (0.35, 0)], "ff.y": [(0.26, 0), (0.36, 8), (0.45, 0)], "hn.y": [(0.33, 0), (0.42, 6), (0.51, 0)], "hf.y": [(0.38, 0), (0.47, 6), (0.55, 0)],
    })


def trot():
    """Il trotto del cucciolo che ti viene incontro: due zampe per volta in diagonale, un rimbalzino a ogni appoggio, il muso
    alto e la coda dritta che fa da bandiera."""
    s = 0.34
    c = lambda f: rig_moves.cycle(s, f)
    wave = rig_moves.wave
    tracks = {
        "body.y": c(wave(3.4, 0.42, 2, 2.0)), "body.giro": c(wave(2.0, 0.1, 1, 1.0)),
        "chest.y": c(wave(1.6, 0.5, 2)), "chest.giro": c(wave(2.5, 0.05, 1, 2.0)), "hips.y": c(wave(1.8, 0.35, 2)), "hips.giro": c(wave(3.5, 0.3)),
        "neck.giro": c(wave(2.5, 0.5, 2, -5.0)), "head.giro": c(wave(3.0, 0.55, 2, 3.0)), "head.y": c(wave(1.2, 0.55, 2)),
        "ear_near.giro": c(wave(9.0, 0.6, 2, -4.0)), "ear_far.giro": c(wave(7.0, 0.66, 2, -3.0)), "flame.giro": c(wave(8.0, 0.6, 2, -4.0)),
        "tail1.giro": c(wave(4.0, 0.4, 2, 20.0)), "tail2.giro": c(wave(6.0, 0.5, 2, 12.0)), "tail3.giro": c(wave(9.0, 0.62, 2)), "tail4.giro": c(wave(13.0, 0.74, 2, 6.0)),
    }
    for name, start in (("fn", 0.0), ("hf", 0.03), ("ff", 0.5), ("hn", 0.53)):
        for what, values in rig_moves.paw(s, start, 0.46, 40.0, 17.0 if name[0] == "f" else 13.0, 50.0 if name[0] == "f" else 38.0, 0.9).items():
            tracks[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 40.0 / 0.46, "tracks": tracks}


def clips():
    """La corsa e il resto sono quelli comuni; schivata, balzo e salto addosso sono da cucciolo: molle, rimbalzi e tanta coda."""
    out = rig_moves.clips()
    down = flop()
    out.update({"cade": down, "si_rialza": scramble(down), "schiva": startle(), "balza": buck(), "piomba": pounce(), "incede": trot()})
    return rig_moves.tuned(out, GAINS, {})
