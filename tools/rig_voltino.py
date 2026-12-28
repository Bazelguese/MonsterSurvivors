"""Ricetta di Voltino (lemure, stadio 1): sta seduto nella palla della sua coda e ci rimbalza sopra.
La palla sta davanti: dove lui si alza, si vede il resto delle zampe. Si sforna con python3 tools/rig_bake.py voltino."""

import numpy as np

import rig_lemur
import rig_lemur_ball
from rig_core import Part, cut, ellipse, moved, poly_mask, smooth_shape, step
from rig_lemur import late
from rig_moves import cycle, keys, wave

NAME = "lemure_1"
PICTURE = "lemure_1"
BLOCK = 1.0
INK = (1, 14, 28)
INK_MAX = 0.178
INK_REACH = 7.0
SPUR = 8.0
TIDY = True
ROLES = rig_lemur.ROLES
LEGS = []
EYES = {"lid_near": (102, 86, 15.5, 17.5), "lid_far": (59, 84, 8.5, 14.5)}
BONES = [
    ("body", None, (140, 248), (140, 190)),
    ("ball", "body", (140, 250), (140, 172)),
    ("tip", "body", (40, 184), (8, 180)),
    ("hips", "body", (168, 164), (160, 126)),
    ("chest", "hips", (156, 128), (132, 104)),
    ("bib", "chest", (108, 110), (98, 142)),
    ("arm", "chest", (128, 110), (114, 162)),
    ("head", "chest", (126, 100), (72, 90)),
    ("ear_near", "head", (134, 68), (146, 34)),
    ("ear_far", "head", (66, 52), (66, 30)),
] + rig_lemur.lid_bones(EYES)
LOOSE = [("tip", 0.5, 110.0, 8.0), ("ear_near", 0.4, 150.0, 9.0), ("ear_far", 0.4, 150.0, 9.0), ("bib", 0.5, 110.0, 8.0), ("head", 0.12, 160.0, 13.0)]

TIP = [(0, 144), (34, 144), (38, 154), (35, 166), (33, 185), (34, 207), (22, 216), (0, 216)]
BALL = [(36, 160), (38, 140), (56, 126), (79, 124), (81, 133), (90, 140), (93, 146), (100, 149), (102, 160), (112, 163), (126, 166), (150, 167), (170, 165), (186, 160), (199, 151), (205, 142), (207, 133), (211, 126), (222, 119), (240, 118), (260, 146), (260, 256), (20, 256), (34, 212), (33, 190)]
HEAD = [(40, 20), (170, 20), (170, 71), (160, 73), (152, 85), (140, 89), (133, 99), (122, 106), (106, 112), (90, 118.5), (82, 127), (60, 127), (40, 100)]
ARM = [(131, 102), (137, 108), (141, 120), (138, 136), (129, 143), (126, 156), (125, 170), (102, 170), (103, 150), (107, 135), (113, 119), (122, 108)]
BIB = [(84, 122), (90, 118), (106, 112), (122, 106), (131, 100), (122, 109), (113, 119), (107, 135), (103, 150), (92, 146), (80, 130)]

RIM = smooth_shape([(42, 150), (54, 134), (84, 125), (118, 119), (150, 117), (188, 119), (222, 121), (241, 134), (238, 156), (200, 172), (150, 176), (90, 172)])
TRUNK = smooth_shape([(98, 116), (118, 92), (146, 74), (168, 76), (212, 112), (229, 138), (222, 162), (194, 184), (150, 192), (114, 184), (96, 160)])


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    tip = new("tip", ["tip", "ball"])
    tip.fill(ellipse(56, 178, 21, 30), (44, 40, 46))
    tip.take(src, TIP)
    # La coda gli gira anche dietro: da fermo la copre il corpo, ma se lui si china o si alza l'anello resta chiuso
    # e l'attacco della coda (la punta in alto a destra) non rimane mai da solo.
    back = new("ball_back", ["ball"])
    back.under = cut(moved(src, 0, -54, (0.70, 0.70, 0.78)), RIM)
    back.under[poly_mask(ellipse(142, 163, 84, 20)) > 0.5, :3] *= 0.42      # dentro l'anello e' buio
    back.reach(RIM)
    trunk = new("trunk", ["hips", "chest"])
    trunk.fill(TRUNK, (98, 92, 114)).fill(ellipse(108, 142, 25, 52), (150, 150, 190)).fill(ellipse(106, 134, 15, 32), (206, 203, 226)).fill(smooth_shape([(120, 164), (150, 168), (186, 164), (180, 186), (150, 196), (120, 190)]), (128, 126, 164))
    trunk.reach(TRUNK)
    bib = new("bib", ["bib", "chest"])
    bib.reach(smooth_shape([(86, 118), (100, 98), (128, 92), (134, 108), (116, 140), (104, 156), (92, 148)]), shade=0.94)
    bib.take(src, BIB)
    arm = new("arm", ["arm", "chest"])
    arm.reach(ellipse(113, 166, 13, 14), ellipse(128, 106, 11, 11), shade=0.92)
    arm.take(src, ARM, [BALL])
    ball = new("ball", ["ball"])
    # Anche l'attacco della coda, il pezzetto chiaro dietro la schiena, e' suo: se no si alzerebbe col corpo.
    ball.reach(outlined=False, ink_reach=2.5)
    ball.exact = True
    ball.take(src, BALL)
    head = new("head", ["head", "ear_near", "ear_far"])
    head.take(src, HEAD)
    trunk.take_rest(src, [(84, 60), (240, 60), (240, 200), (84, 200)], [tip, bib, arm, ball, head])
    return [tip, back, trunk, bib, arm, ball, head] + rig_lemur.lids(EYES, BLOCK, INK, (74, 66, 82))


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        up = step(150, 104, y + 0.35 * (x - 140))
        w.put("chest", up).put("hips", 1 - up)
    elif part.name == "tip":
        hold = step(30, 44, x)
        w.put("ball", hold).put("tip", 1 - hold)
    elif part.name == "bib":
        free = step(112, 138, y) * 0.8
        w.put("bib", free).put("chest", 1 - free)
    elif part.name == "arm":
        free = step(104, 126, y)
        w.put("arm", free).put("chest", 1 - free)
    elif part.name == "head":
        near = step(66, 44, y) * step(114, 132, x)
        far = step(56, 38, y - 0.4 * (x - 66)) * step(84, 68, x)
        w.put("ear_near", near).put("ear_far", far).put("head", 1 - near - far)
    else:
        w.put(part.bones[0], np.ones(len(x)))


def tilted(degrees, wide, tall):
    """Di quanto sale la palla quando si inclina: dondola sul suo fondo tondo, senza entrare nella terra.
    Schiacciata e' piu' larga e piu' bassa, e il bordo tocca prima."""
    a = np.radians(degrees)
    across, up = 122.0 * (1.0 + wide) * np.sin(a), 46.0 * (1.0 + tall) * np.cos(a)
    return np.hypot(across, up) - up


def body(s, g):
    """La palla si schiaccia e si allunga, e chi ci sta seduto sale e scende con lei."""
    tall = -0.017 * g["crouch"]
    top = 82.0 * tall
    wide = -0.55 * np.minimum(tall, 0.0) - 0.3 * np.maximum(tall, 0.0)
    t = {"body.y": g["up"] + tilted(0.5 * g["lean"], wide, tall), "body.x": g["ahead"], "body.giro": 0.5 * g["lean"], "ball.lungo": tall, "ball.largo": wide,
         "tip.x": -52.0 * tall, "tip.y": 60.0 * tall, "tip.giro": late(-0.55 * g["tail"] + 0.9 * g["curl"], 0.03), "tip.lungo": late(0.009 * np.maximum(g["tail"], 0.0), 0.02), "tip.largo": late(0.002 * np.maximum(g["tail"], 0.0), 0.02),
         "hips.y": late(top, 0.02) - 0.25 * g["crouch"], "hips.giro": 0.9 * g["trunk"], "hips.x": late(-0.3 * g["trunk"], 0.02), "chest.giro": late(0.6 * g["trunk"], 0.02), "chest.lungo": -0.006 * g["crouch"],
         "head.giro": late(0.8 * g["head"], 0.02), "arm.giro": late(-1.5 * g["arms"], 0.02), "bib.giro": late(0.8 * g["trunk"], 0.05),
         "ear_near.giro": -g["ears"], "ear_far.giro": -0.6 * g["ears"], "lid_near.lungo": g["lids"], "lid_far.lungo": g["lids"]}
    return t


def idle():
    s = 3.2
    c = lambda f: cycle(s, f)
    k = lambda *p: keys(s, p)
    g = {n: np.zeros(int(round(s * 60)) + 1) for n in rig_lemur.GESTURES}
    g["crouch"] = c(wave(1.5, 0.2, 2))
    g["trunk"] = c(wave(1.6, 0.3, 1))
    g["tail"] = k((0, 0), (0.5, 26), (0.8, -8), (1.1, 22), (1.4, -6), (1.8, 0), (2.5, 14), (s, 0))
    g["head"] = k((0, 0), (0.7, -5), (1.2, -5), (1.5, 6), (2.3, 5), (2.7, -1), (s, 0))
    g["ears"] = k((0, 0), (1.9, 0), (1.98, 20), (2.06, -6), (2.14, 14), (2.24, 0), (s, 0))
    g["lids"] = k((0, 0), (1.32, 0), (1.4, 1), (1.45, 1), (1.56, 0), (2.7, 0), (2.77, 1), (2.81, 1), (2.9, 0), (s, 0))
    g["arms"] = c(wave(2.0, 0.4, 1))
    return {"seconds": s, "loop": True, "tracks": body(s, g)}


def bounce(s, high, far, touch=0.18):
    """Avanza rimbalzando sulla palla della coda. touch = per quanto resta giu' dopo aver toccato (quota del giro)."""
    k = lambda *p: keys(s, [(at * s, v) for at, v in p])
    g = {n: np.zeros(int(round(s * 60)) + 1) for n in rig_lemur.GESTURES}
    g["up"] = k((0, 0), (touch, 0), (0.52, high), (1 - 0.8 * touch, 0), (1, 0))
    g["crouch"] = k((0, 10), (0.08, 11), (0.24, -8), (0.5, 0), (0.8, -6), (0.92, 4), (1, 10))
    g["lean"] = k((0, 4), (0.2, 6), (0.5, 2), (0.8, -4), (1, 4))
    g["trunk"] = k((0, 9), (0.22, -6), (0.52, 0), (0.84, 4), (1, 9))
    g["head"] = k((0, 6), (0.24, -6), (0.6, -3), (0.86, 4), (1, 6))
    g["arms"] = k((0, -8), (0.3, 16), (0.6, 22), (0.88, -4), (1, -8))
    g["tail"] = k((0, 12), (0.26, 24), (0.56, -14), (0.86, -20), (1, 12))
    g["ears"] = k((0, 6), (0.3, 24), (0.6, -4), (0.84, -16), (1, 6))
    return {"seconds": s, "loop": True, "stride": far, "tracks": body(s, g)}


def slam():
    """Rimbalza addosso al nemico con la palla della coda, due volte."""
    s = 1.3
    return rig_lemur.act(body, s, (0.4, 0.52, 0.86, 1.16), crouch=[(0, 0), (0.24, 14), (0.3, 16), (0.4, -10), (0.46, -8), (0.53, 15), (0.62, -5), (0.7, -4), (0.77, 13), (0.86, 5), (0.98, -5), (1.14, 8), (1.22, -1), (s, 0)],
                         up=[(0, 0), (0.31, 0), (0.42, 17), (0.52, 0), (0.56, 0), (0.67, 11), (0.76, 0), (0.88, 0), (1.02, 7), (1.13, 0), (s, 0)], ahead=[(0, 0), (0.3, -14), (0.42, 2), (0.53, 20), (0.86, 16), (1.13, 0), (s, 0)],
                         lean=[(0, 0), (0.3, 6), (0.42, -22), (0.53, 24), (0.66, -8), (0.77, 20), (0.88, 8), (1.02, -8), (1.16, 2), (s, 0)], trunk=[(0, 0), (0.3, 12), (0.42, -14), (0.53, 20), (0.66, -8), (0.77, 16), (0.9, 6), (1.1, -4), (s, 0)],
                         head=[(0, 0), (0.3, -4), (0.42, 8), (0.53, -6), (0.77, -4), (1.1, 3), (s, 0)], arms=[(0, 0), (0.3, -10), (0.43, 44), (0.53, -20), (0.66, 30), (0.77, -18), (1.0, 14), (1.16, -4), (s, 0)],
                         tail=[(0, 0), (0.3, -30), (0.42, 40), (0.54, 105), (0.66, 30), (0.78, 90), (0.95, 0), (1.15, 14), (s, 0)], ears=[(0, 0), (0.3, 16), (0.43, 30), (0.54, -18), (0.66, 22), (0.78, -14), (1.0, 14), (s, 0)],
                         lids=[(0, 0), (0.2, 0.4), (0.44, 0.35), (0.52, 1), (0.62, 0.3), (0.76, 0.9), (0.9, 0.2), (1.05, 0), (s, 0)])


def clips():
    lying = rig_lemur_ball.topple(body)
    made = rig_lemur.clips(body, idle(), bounce(0.62, 12.0, 46.0), bounce(0.44, 18.0, 64.0), bounce(0.33, 40.0, 370.0, 0.06), lying)
    made["sferza"] = slam()
    made.update(rig_lemur_ball.own(body))
    return made
