"""Ricetta di Gocciolo, il polipo a un occhio solo (stadio 1 della medusa). Sta su un gambo con la
ventosa: si schiaccia e si allunga come una molla, e per spostarsi salta. I ciuffi in testa ondeggiano.
Il disegno guarda a destra (FLIPPED); le misure qui sotto sono quelle del disegno.
Si sforna con python3 tools/rig_bake.py gocciolo."""

import numpy as np

import rig_moods

from rig_core import Part, creep, ellipse, poly_mask, smooth_shape, step, wipe
from rig_moves import MOODS, RATE, cycle, keys, paw, wave

NAME = "medusa_ciclope_1"
PICTURE = "medusa_ciclope_1"
FLIPPED = True
BLOCK = 2.0
INK = (0, 16, 20)
INK_REACH = 9.5
SPUR = 11.0
TIDY = True
NAVY = (50, 72, 122)
SKIN = (176, 208, 252)
SHADE = (124, 150, 210)
SCLERA = (176, 208, 252)

# I ciuffi: attacco, mezzo, punta e contorno. Quelli davanti stanno sopra la fronte.
BACK = {
    "h1": ([(76, 46), (62, 37), (46, 33)], [(43, 30), (52, 27), (64, 27), (72, 32), (77, 38), (79, 44), (76, 49), (70, 51), (64, 49), (62, 45), (54, 45), (46, 41), (43, 36)]),
    "h6": ([(72, 54), (54, 61), (37, 72)], [(31, 66), (40, 58), (50, 53), (58, 49.5), (68, 50), (71, 54), (70, 58), (67, 63), (60, 67), (52, 72), (46, 77), (36, 77), (31, 72)]),
    "h2": ([(98, 40), (92, 28), (88, 18)], [(81, 22), (84, 15), (92, 15), (97, 20), (101, 27), (102, 34), (100, 38), (90, 38), (86, 32), (81, 26)]),
    "h3": ([(127, 40), (125, 24), (117, 11)], [(109, 14), (113, 8), (124, 7), (131, 13), (134, 20), (134, 34), (131, 37), (121, 36), (119, 27), (112, 21)]),
    "h4": ([(146, 40), (156, 31), (171, 29)], [(142, 31), (149, 25), (158, 22), (169, 23), (175, 29), (175, 35), (170, 37), (160, 36), (150, 41), (145, 40)]),
    "h5": ([(152, 44), (168, 46), (186, 52)], [(151, 41), (158, 36.5), (170, 37), (178, 42), (186, 46), (190, 51), (189, 56), (182, 58), (172, 57), (163, 51), (157, 49), (152, 47)]),
}
FRONT = {
    "h7": ([(84, 50), (80, 66), (77, 82)], [(68, 73), (71, 62), (74, 55), (80, 50), (88, 49), (92, 52), (92, 62), (90, 72), (86, 80), (82, 84), (71, 84), (68, 80)]),
    "h8": ([(112, 48), (112, 63), (112, 80)], [(101, 62), (102, 54), (105, 48), (110, 46), (117, 47), (120, 53), (122, 62), (121, 74), (117, 81), (107, 81), (102, 76)]),
    "h9": ([(136, 45), (142, 56), (149, 68)], [(129, 46), (132, 42.5), (140, 42), (147, 48), (153, 56), (156, 61), (155, 66), (152, 70), (140, 70), (136, 65), (131, 58), (129, 52)]),
}
TUFTS = {**BACK, **FRONT}
BONES = [
    ("ground", None, (138, 252), (138, 244)),
    ("foot", None, (138, 243), (138, 232)),
    ("stalk", "foot", (138, 234), (138, 208)),
    ("body", "stalk", (138, 208), (138, 60)),
    ("eye", "body", (152, 114), (152, 90)),
    ("lid", "body", (149, 83), (149, 158)),
    ("drip1", "body", (47, 158), (45, 196)),
    ("drip2", "body", (62, 190), (61, 214)),
    ("drip3", "body", (92, 188), (91, 230)),
    ("drip4", "body", (192, 176), (194, 220)),
    ("drip5", "body", (206, 138), (217, 176)),
]
for _name, (_line, _) in TUFTS.items():
    BONES += [(f"{_name}a", "body", _line[0], _line[1]), (f"{_name}b", f"{_name}a", _line[1], _line[2])]
ROLES = {"stand": "fermo", "go": "saltella", "run": "saltella", "hit": "testata", "leap": "piomba", "cast": "sguardo", "place": "posa",
         "call": "chiama", "help": "sboccia", "hurt": "colpito", "dodge": "schiva", "hop": "balza", "fall": "cade", "rise": "si_rialza", **MOODS, "gallop": "galoppa"}
LEGS = []
LOOSE = [(f"{t}{k}", much, spring, brake) for t in TUFTS for k, much, spring, brake in (("a", 0.25, 120.0, 9.0), ("b", 0.5, 85.0, 7.0))]
LOOSE += [(f"drip{k}", 0.3, 130.0, 10.0) for k in range(1, 6)]

GLOBE = ellipse(149, 120.5, 35.5, 37)
EYES = [ellipse(155.5, 116.5, 21.5, 21), ellipse(139, 104, 15, 13)]   # la pupilla e il suo riflesso
LEG = [(122, 210.6), (156, 210.6), (163, 214.5), (165, 222), (180, 228), (180, 256), (98, 256), (98, 233), (113, 226), (116, 214.5)]
# Il corpo: in alto la sua riga e' solo quella della testa, il nero fra un ciuffo e l'altro resta ai ciuffi.
DOME = [(71, 50), (76, 41), (82, 37.5), (90, 33), (101, 27), (117, 27), (124, 31), (134, 31), (142, 34), (153, 42), (158, 46), (172, 53), (188, 60), (204, 78), (256, 90), (256, 256), (0, 256), (0, 90), (36, 84), (46, 70), (62, 58)]
SLATE, RIM, BAND, SIDE_SKIN, SHADOW = (92, 118, 178), (36, 50, 92), (76, 164, 255), (130, 152, 210), (152, 176, 236)
# La testa sotto i ciuffi davanti: il bordo di fuori, la calotta, la striscia azzurra e la fronte.
SKULL = [(40, 92), (44, 80), (51, 69), (61, 59), (70, 51), (77, 44), (84, 38), (150, 38), (162, 46), (174, 54), (185, 64), (196, 78), (204, 92)]
FORE = [(68, 92), (72, 76), (82, 66), (146, 64), (158, 66), (168, 78), (176, 92)]


def build_parts(src):
    wipe(src, [(78, 30), (83, 30), (83, 38), (78, 38)])
    # Sotto i vicini un ciuffo continua appena: di piu' lascerebbe un secondo bordo sfrangiato.
    tuft = lambda name, points: Part(name, [f"{name}a", f"{name}b"], BLOCK, INK).reach(ellipse(*TUFTS[name][0][0], 7, 7), line=5.0, grow=3.0).take(src, points)
    # I due di lato stanno davanti alla testa: alzandosi scoprono la fronte intera, col suo bordo.
    back = [tuft(name, BACK[name][1]) for name in ("h1", "h2", "h3", "h4")]
    sides = [tuft(name, BACK[name][1]) for name in ("h6", "h5")]
    leg = Part("leg", ["foot", "stalk"], BLOCK, INK).reach([(122, 190), (158, 190), (154, 214), (126, 214)], line=6.0, grow=10.0)
    leg.take(src, LEG)
    # L'iride prende anche i puntini scuri del suo bordo: se restassero nel bianco si vedrebbero quando guarda altrove.
    globe, iris = poly_mask(GLOBE) > 0.5, np.maximum(poly_mask(EYES[0]), poly_mask(EYES[1])) > 0.5
    iris = creep(iris, poly_mask(ellipse(152, 115, 31, 26)) * (src[..., :3].max(-1) < 0.72) > 0.5, 9)
    white = Part("white", ["body"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    white.fill(ellipse(149, 120.5, 39, 40), SCLERA)
    white.take_mask(src, globe & ~iris)
    eye = Part("eye", ["eye"], BLOCK, INK).reach(outlined=False, grow=2.5, keeps=True)
    eye.take_mask(src, iris)
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(ellipse(149, 120.5, 39, 40), SHADE)
    lid.fill(ellipse(149, 112, 38, 34), SKIN)
    # La riga dell'occhio chiuso sta un po' piu' su del bordo, se no la copre il corpo e l'occhio sembra vuoto.
    lid.stroke(ellipse(149, 119, 30, 30, 30, 0.1 * np.pi, 0.9 * np.pi), 4.0, NAVY)
    front = [tuft(name, points) for name, (_, points) in FRONT.items()]
    body = Part("body", ["body"] + [f"drip{k}" for k in range(1, 6)], BLOCK, INK).reach(line=6.0, grow=0.0, exact=True)
    body.fill(SKULL, SIDE_SKIN)
    body.fill(FORE, SHADOW)
    body.fill([(66, 53), (156, 53), (152, 63), (72, 63)], BAND)
    body.fill([(70, 52), (80, 38), (150, 38), (155, 52)], SLATE)
    body.stroke([(74, 51.5), (150, 51.5)], 2.4, RIM)
    body.take_rest(src, DOME, back + sides + [leg, white, eye] + front)
    return back + [leg, white, eye, lid, body] + sides + front


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "leg":
        foot = step(226, 235, y)
        w.put("foot", foot).put("stalk", 1 - foot)
    elif part.name == "body":
        drips = {"drip1": step(150, 186, y) * step(62, 50, x), "drip2": step(188, 206, y) * step(52, 58, x) * step(78, 70, x),
                 "drip3": step(188, 216, y) * step(76, 84, x) * step(112, 102, x), "drip4": step(178, 208, y) * step(168, 182, x),
                 "drip5": step(138, 168, y) * step(198, 212, x) * step(192, 184, y)}
        for name, value in drips.items():
            w.put(name, value * 0.95)
        w.put("body", 1 - sum(drips.values()) * 0.95)
    else:
        w.chain(part.bones, 3.0)


# --- I movimenti ---
# In avanti = verso il muso (che nel gioco e' a sinistra, come per tutti).

def late(values, seconds, loop=False):
    """La stessa curva, un po' dopo. In un movimento in tondo il ritardo prende dalla fine del giro, se no salta."""
    at = np.arange(len(values)) / RATE
    return np.interp((at - seconds) % at[-1] if loop else at - seconds, at, values)


def act(s, beats, long, lean, up, spread, lid, sweep=None, ahead=None, eye_x=None, eye_y=None, stare=None, shiver=0.0, loop=False):
    """long = quanto si allunga (1) o si schiaccia (-1), lean = quanto si piega avanti, up = quanto salta,
    spread = i ciuffi aperti in fuori (gradi), sweep = i ciuffi in avanti."""
    k = lambda points: keys(s, points) if isinstance(points, (list, tuple)) else points
    tall, bend, open_ = k(long), k(lean), k(spread)
    forward = k(sweep) if sweep is not None else np.zeros(len(tall))
    t = {"stalk.lungo": 0.5 * tall, "stalk.giro": 0.35 * bend, "body.giro": 0.65 * bend, "body.lungo": 0.11 * tall, "body.largo": -0.09 * tall,
         "foot.y": k(up), "lid.lungo": k(lid)}
    t["lid.largo"] = t["body.largo"] - 0.4 * t["body.lungo"]
    for name, points in (("body.x", ahead), ("eye.x", eye_x), ("eye.y", eye_y)):
        if points is not None:
            t[name] = k(points)
    if stare is not None:
        t["eye.lungo"] = k(stare)
        t["eye.largo"] = 1.4 * t["eye.lungo"]
    at = np.arange(len(tall)) / RATE
    for i, (name, (line, _)) in enumerate(TUFTS.items()):
        # Nel gioco il muso e' a sinistra: un ciuffo a destra nel disegno sta davanti.
        place = (line[2][0] - 112) / 75.0
        hangs = 1.0 if name in BACK else -1.0
        # I due di lato sono lunghi e stanno davanti alla fronte: oltre un tanto non si piegano, se no coprono l'occhio.
        most = 17.0 if name in ("h5", "h6") else 90.0
        for bone, share, after in (("a", 0.6, 0.02), ("b", 0.7, 0.06)):
            shake = shiver * share * np.sin(2 * np.pi * (at * 8.0 + i * 0.31))
            t[f"{name}{bone}.giro"] = most * np.tanh(share * (hangs * place * late(open_, after + 0.01 * (i % 3), loop) + hangs * late(forward, after, loop)) / most) + shake * np.minimum(np.abs(late(open_, after, loop)) / 20, 1.0)
    for i, way in enumerate((1.0, 0.7, 0.4, -0.8, -1.0)):
        # Schiacciato, i lembi si aprono; lungo, si stringono sotto.
        t[f"drip{i + 1}.giro"] = -way * 13.0 * late(tall, 0.04, loop) * -1.0
    return {"seconds": s, "loop": loop, "beats": beats, "tracks": t}


def afloat(clips):
    """I lembi non vanno sotto terra: se piegandosi ci arriverebbero, il gambo resta piu' lungo."""
    tips = np.array([(256 - x - 118, 208 - y) for x, y in ((45, 200), (61, 217), (91, 233), (194, 222), (217, 179))], float)
    for title, clip in clips.items():
        t = clip["tracks"]
        n = int(round(clip["seconds"] * RATE)) + 1
        get = lambda name: np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(t[name])), t[name]) if name in t else np.zeros(n)
        first = np.radians(get("foot.giro") + get("stalk.giro"))
        turn = first + np.radians(get("body.giro"))
        high = 18.0 + get("foot.y") + 26.0 * (1 + get("stalk.lungo")) * np.cos(first) + get("body.y")
        wide, tall = 1 - 0.4 * get("body.lungo") + get("body.largo"), 1 + get("body.lungo")
        low = np.min([-px * wide * np.sin(turn) * -1 + py * tall * np.cos(turn) for px, py in tips], 0) + high
        # Da steso i lembi si aprono e pendono un poco di piu'.
        part = np.linspace(0, 1, n)
        lying = {"cade": step(0.2, 0.36, part), "si_rialza": step(0.5, 0.3, part)}.get(title, 0.0)
        need = np.maximum(12.0 + 2.0 * lying - low, 0.0)
        need = np.max([np.pad(need, 3, mode="edge")[k:k + n] for k in range(7)], 0)
        t["stalk.lungo"] = get("stalk.lungo") + np.convolve(np.pad(need, 3, mode="edge"), np.ones(7) / 7, "valid") / 26.0
    return clips


def idle():
    s = 3.2
    c = lambda f: cycle(s, f)
    clip = act(s, (), c(wave(0.16, 0.0, 2)), c(wave(2.4, 0.1, 1)), np.zeros(int(s * RATE) + 1), c(wave(3.0, 0.2, 2)), [(0, 0), (0.7, 0), (0.77, 1), (0.83, 1), (0.95, 0), (2.3, 0), (2.36, 1), (2.4, 1), (2.5, 0), (3.2, 0)],
               eye_x=[(0, 0), (0.9, 0), (1.0, -9), (1.6, -9), (1.72, -4), (2.2, -4), (2.36, 2), (2.9, 2), (3.2, 0)],
               eye_y=[(0, 0), (0.9, 0), (1.0, -3), (1.6, -3), (1.72, 7), (2.2, 7), (2.36, 0), (3.2, 0)], loop=True)
    for i, name in enumerate(TUFTS):
        clip["tracks"][f"{name}a.giro"] = clip["tracks"][f"{name}a.giro"] + c(wave(5.0, i * 0.13, 1))
        clip["tracks"][f"{name}b.giro"] = clip["tracks"][f"{name}b.giro"] + c(wave(8.0, i * 0.13 + 0.14, 1))
    del clip["beats"]
    return clip


def bounce(s=0.62, ground=0.46, stride=34.0, high=26.0):
    """Si sposta a salti sulla ventosa: si schiaccia, scatta, atterra."""
    c = lambda points: keys(s, [(p * s, v) for p, v in points])
    foot = paw(s, 0.0, ground, stride, high, 0.0, 0.9)
    clip = act(s, (), c([(0, 0.1), (0.1, -0.95), (0.26, -0.55), (0.42, 1.0), (0.58, 0.55), (0.75, 0.2), (0.92, 0.5), (1, 0.1)]), c([(0, -5), (0.12, 2), (0.4, 12), (0.6, 5), (0.85, -7), (1, -5)]), np.zeros(len(foot["y"])),
               c([(0, 12), (0.12, 26), (0.42, -12), (0.62, -18), (0.85, 4), (1, 12)]), [(0, 0), (s, 0)], sweep=c([(0, 6), (0.15, 16), (0.45, -16), (0.7, -10), (0.9, 2), (1, 6)]), loop=True)
    t = clip["tracks"]
    t["foot.y"], t["foot.x"] = foot["y"], foot["x"]
    # Il corpo avanza sempre uguale: solo la ventosa resta indietro e torna avanti.
    t["body.x"] = -0.7 * foot["x"]
    t["foot.giro"] = c([(0, 0), (0.3, 0), (0.54, 10), (0.76, 2), (0.9, -5), (1, 0)])
    clip["stride"] = stride / ground
    del clip["beats"]
    return clip


def butt():
    """Si tira indietro sul gambo, poi da' una testata coi ciuffi che frustano."""
    return act(1.15, (0.34, 0.46, 0.74, 1.04), [(0, 0), (0.26, -0.9), (0.34, -1.0), (0.42, 1.15), (0.5, -0.5), (0.62, 0.2), (0.74, -0.2), (0.88, 0.5), (1.04, -0.4), (1.15, 0)],
               [(0, 0), (0.26, -17), (0.34, -20), (0.46, 27), (0.56, 15), (0.64, 21), (0.74, 16), (0.92, -6), (1.15, 0)], [(0, 0), (0.34, 0), (0.41, 13), (0.48, 0), (0.78, 0), (0.89, 10), (1.0, 0), (1.15, 0)],
               [(0, 0), (0.3, -14), (0.48, 24), (0.74, 8), (1.15, 0)], [(0, 0), (0.18, 0.4), (0.42, 0.35), (0.48, 0.8), (0.6, 0.45), (0.85, 0), (1.15, 0)],
               sweep=[(0, 0), (0.3, -26), (0.36, -30), (0.5, 40), (0.62, 14), (0.74, 20), (1.0, -8), (1.15, 0)], ahead=[(0, 0), (0.32, -9), (0.46, 12), (0.72, 8), (0.95, 0), (1.15, 0)], eye_x=[(0, 0), (0.2, 5), (0.9, 4), (1.15, 0)])


def flop():
    """Salta, si allunga in volo e gli cade addosso di pancia."""
    return act(1.4, (0.3, 0.68, 0.88, 1.18), [(0, 0), (0.24, -1.1), (0.3, -1.1), (0.38, 1.3), (0.52, 0.9), (0.64, 0.6), (0.71, -1.1), (0.78, -0.4), (0.86, -0.9), (1.0, 0.8), (1.18, -0.7), (1.3, 0.2), (1.4, 0)],
               [(0, 0), (0.28, 6), (0.4, -14), (0.54, 6), (0.68, 40), (0.88, 34), (1.04, -10), (1.18, 4), (1.4, 0)], [(0, 0), (0.3, 0), (0.42, 12), (0.6, 14), (0.7, 6), (0.88, 6), (1.02, 14), (1.18, 0), (1.4, 0)],
               [(0, 0), (0.28, 24), (0.42, -28), (0.58, -20), (0.72, 36), (0.88, 22), (1.04, -14), (1.2, 16), (1.4, 0)], [(0, 0), (0.22, 0.45), (0.6, 0.2), (0.7, 0.95), (0.86, 0.8), (1.02, 0), (1.4, 0)],
               sweep=[(0, 0), (0.44, -14), (0.74, 24), (1.0, -8), (1.4, 0)], ahead=[(0, 0), (0.28, -5), (0.68, 8), (0.88, 6), (1.18, 0), (1.4, 0)])


def gaze():
    """L'occhio si stringe e poi si spalanca: il tiro parte da li'."""
    shake = [(0.36 + 0.05 * i, 1.6 if i % 2 else -1.6) for i in range(6)]
    return act(1.15, (0.24, 0.34, 0.5, 0.95), [(0, 0), (0.22, -0.9), (0.27, -0.9), (0.36, 0.7), (0.62, 0.45), (0.8, -0.25), (0.95, 0.05), (1.15, 0)], [(0, 0), (0.22, -12), (0.34, 9), *[(at, 7 + v) for at, v in shake], (0.95, -1), (1.15, 0)], [(0, 0), (1.15, 0)],
               [(0, 0), (0.22, -16), (0.37, 26), (0.62, 20), (0.9, -4), (1.15, 0)], [(0, 0), (0.12, 0.62), (0.26, 0.7), (0.33, 0), (0.7, 0), (0.78, 0.95), (0.84, 0.95), (0.95, 0), (1.15, 0)], sweep=[(0, 0), (0.24, 12), (0.38, -20), (0.62, -14), (0.95, 3), (1.15, 0)],
               eye_x=[(0, 0), (0.2, 4), (0.7, 4), (0.95, 0), (1.15, 0)], stare=[(0, 0), (0.24, -0.12), (0.34, 0.15), (0.62, 0.12), (0.85, 0), (1.15, 0)], shiver=6.0)


def lay():
    """Si piega in avanti fino a terra e scrolla i ciuffi."""
    return act(1.15, (0.24, 0.34, 0.5, 0.95), [(0, 0), (0.22, 0.7), (0.35, -0.9), (0.46, -0.5), (0.55, -0.9), (0.64, -0.6), (0.9, 0.3), (1.15, 0)], [(0, 0), (0.22, -12), (0.35, 30), (0.64, 27), (0.95, -3), (1.15, 0)], [(0, 0), (1.15, 0)],
               [(0, 0), (0.22, -8), (0.38, 26), (0.64, 18), (1.0, 0), (1.15, 0)], [(0, 0), (0.24, 0), (0.36, 0.5), (0.64, 0.4), (0.9, 0), (1.15, 0)], sweep=[(0, 0), (0.22, -10), (0.38, 34), (0.46, 12), (0.55, 34), (0.64, 14), (0.95, -4), (1.15, 0)],
               ahead=[(0, 0), (0.22, -3), (0.35, 6), (0.64, 5), (0.95, 0), (1.15, 0)], eye_x=[(0, 0), (0.3, 5), (0.7, 5), (1.0, 0), (1.15, 0)], eye_y=[(0, 0), (0.3, -8), (0.7, -8), (1.0, 0), (1.15, 0)])


def call():
    """Si allunga verso il cielo, l'occhio in su, i ciuffi che tremano."""
    return act(1.3, (0.28, 0.86, 1.1), [(0, 0), (0.12, -0.9), (0.28, 1.2), (0.45, 0.85), (0.65, 1.1), (0.86, 0.95), (1.04, -0.5), (1.18, 0.1), (1.3, 0)], [(0, 0), (0.12, 5), (0.28, -20), (0.86, -17), (1.08, 2), (1.3, 0)], [(0, 0), (1.3, 0)],
               [(0, 0), (0.12, -16), (0.3, 34), (0.86, 30), (1.08, -6), (1.3, 0)], [(0, 0), (0.12, 0.4), (0.26, 0), (0.9, 0), (1.0, 0.85), (1.12, 0), (1.3, 0)],
               eye_x=[(0, 0), (0.28, 2), (0.86, 2), (1.1, 0), (1.3, 0)], eye_y=[(0, 0), (0.12, -4), (0.28, 9), (0.86, 9), (1.1, 0), (1.3, 0)], stare=[(0, 0), (0.14, 0), (0.3, 0.08), (0.86, 0.06), (1.05, 0), (1.3, 0)], shiver=9.0)


def bloom():
    """Si chiude, poi sboccia con un saltello."""
    return act(1.5, (0.2, 0.55), [(0, 0), (0.18, -0.9), (0.32, -0.7), (0.44, -1.0), (0.55, -0.95), (0.66, 1.2), (0.8, 0.5), (0.92, -0.6), (1.06, 0.4), (1.25, -0.1), (1.5, 0)], [(0, 0), (0.2, 5), (0.55, 6), (0.68, -9), (0.95, -3), (1.5, 0)],
               [(0, 0), (0.57, 0), (0.7, 15), (0.85, 0), (1.5, 0)], [(0, 0), (0.2, -26), (0.55, -30), (0.7, 48), (0.86, 24), (0.98, 38), (1.25, -4), (1.5, 0)], [(0, 0), (0.16, 0.95), (0.56, 0.95), (0.66, 0), (1.5, 0)],
               stare=[(0, 0), (0.55, 0), (0.7, 0.07), (1.0, 0.04), (1.3, 0), (1.5, 0)])


def hurt():
    clip = act(0.7, (), [(0, 0), (0.06, -1.3), (0.17, 1.1), (0.29, -0.7), (0.41, 0.4), (0.54, -0.15), (0.7, 0)], [(0, 0), (0.07, -26), (0.2, 9), (0.33, -7), (0.47, 3), (0.7, 0)], [(0, 0), (0.7, 0)],
               [(0, 0), (0.08, 44), (0.22, -20), (0.36, 12), (0.5, -4), (0.7, 0)], [(0, 0), (0.05, 0.95), (0.32, 0.95), (0.45, 0), (0.7, 0)], sweep=[(0, 0), (0.08, 36), (0.22, -16), (0.4, 6), (0.7, 0)], ahead=[(0, 0), (0.07, -7), (0.25, -3), (0.7, 0)])
    del clip["beats"]
    return clip


def dodge():
    return act(0.55, (0.13, 0.36), [(0, 0), (0.05, -0.9), (0.14, 0.9), (0.26, -0.9), (0.38, 0.3), (0.55, 0)], [(0, 0), (0.12, -22), (0.27, 8), (0.42, -2), (0.55, 0)], [(0, 0), (0.05, 0), (0.13, 15), (0.24, 0), (0.55, 0)],
               [(0, 0), (0.12, -18), (0.28, 24), (0.55, 0)], [(0, 0), (0.06, 0.5), (0.24, 0.4), (0.36, 0), (0.55, 0)], sweep=[(0, 0), (0.13, 32), (0.3, -10), (0.55, 0)])


def hop():
    return act(0.7, (0.42,), [(0, -0.9), (0.08, 1.2), (0.24, 0.4), (0.38, 0.6), (0.46, -1.1), (0.58, 0.4), (0.7, 0)], [(0, 0), (0.1, -8), (0.3, 5), (0.44, 3), (0.7, 0)], [(0, 0), (0.1, 5), (0.26, 8), (0.41, 0), (0.7, 0)],
               [(0, 16), (0.12, -24), (0.3, 10), (0.46, 34), (0.58, -6), (0.7, 0)], [(0, 0), (0.08, 0), (0.16, 0.9), (0.34, 0.9), (0.46, 0), (0.7, 0)])


def fall():
    """Il gambo cede e lui si scioglie a terra come una pozza, coi ciuffi giu'. L'ultima posa resta."""
    s = 1.0
    clip = act(s, (0.35,), [(0, 0), (0.08, 0.8), (0.35, -1.9), (0.45, -1.3), (0.56, -1.85), (0.68, -1.7), (1.0, -1.8)], [(0, 0), (0.08, -15), (0.3, 3), (0.42, 4), (0.56, 1), (0.7, 3), (1.0, 3)], [(0, 0), (1.0, 0)],
               [(0, 0), (0.1, -14), (0.36, 10), (0.5, 70), (0.64, 46), (0.78, 58), (1.0, 56)], [(0, 0), (0.05, 0.9), (0.2, 0.4), (0.42, 0.6), (0.66, 0.74), (1.0, 0.72)], ahead=[(0, 0), (0.08, -5), (0.35, 2), (1.0, 2)], eye_x=[(0, 0), (0.06, -6), (0.2, 3), (0.5, 0), (1.0, 0)])
    t = clip["tracks"]
    melt = keys(s, [(0, 0), (0.14, 0), (0.36, 1.0), (0.46, 0.7), (0.58, 1.08), (0.72, 0.97), (1.0, 1.0)])
    t["body.lungo"], t["body.largo"] = t["body.lungo"] - 0.24 * melt, t["body.largo"] + 0.04 * melt
    t["lid.largo"] = t["body.largo"] - 0.4 * t["body.lungo"]
    # I lembi si allargano a terra attorno a lui.
    for i, way in enumerate((-1.0, -0.8, -0.3, 0.8, 1.0)):
        t[f"drip{i + 1}.giro"] = t[f"drip{i + 1}.giro"] + 6.0 * way * melt
    return clip


def rise(lying):
    """Si gonfia di nuovo, scatta su come una molla e si scrolla."""
    s = 1.1
    end = {name: float(values[-1]) for name, values in lying["tracks"].items()}
    ease = lambda v: keys(s, [(0, v), (0.12, v), (0.24, v * 1.08), (0.42, -0.35 * v), (0.54, 0.22 * v), (0.68, -0.08 * v), (0.85, 0), (s, 0)])
    t = {name: (keys(s, [(0, v), (0.18, v), (0.36, 0), (s, 0)]) if name.startswith("lid") else ease(v)) for name, v in end.items() if abs(v) > 1e-6}
    t["body.giro"] = t["body.giro"] + keys(s, [(0, 0), (0.55, 0), (0.63, 8), (0.71, -8), (0.79, 6), (0.88, -3), (s, 0)])
    return {"seconds": s, "loop": False, "beats": (), "tracks": t}


def clips():
    lying = fall()
    return afloat({"fermo": idle(), "saltella": bounce(), "galoppa": bounce(0.4, 0.13, 58.0, 52.0), "testata": butt(), "piomba": flop(), "sguardo": gaze(), "posa": lay(), "chiama": call(), "sboccia": bloom(),
            "colpito": hurt(), "schiva": dodge(), "balza": hop(), "cade": lying, "si_rialza": rise(lying), **rig_moods.polyp(act)})
