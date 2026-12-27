"""Ricetta di Ampero (lemure, stadio 2): quattro zampe corte e una coda altissima, che attaccando cala
sulla testa del nemico come una frusta. Si sforna con python3 tools/rig_bake.py ampero."""

import numpy as np

import rig_heavy
import rig_lemur
import rig_moods
import rig_moves
from rig_core import Part, ellipse, smooth_shape, step
from rig_moves import keys

NAME = "lemure_2"
PICTURE = "lemure_2"
BLOCK = 1.0
INK = (16, 10, 10)
INK_MAX = 0.095
INK_REACH = 5.0
SPUR = 6.5
TIDY = True
ROLES = {**rig_moves.ROLES, "hit": "sferza"}
LEGS = [("fn1", "fn2", "fn3", -1), ("ff1", "ff2", "ff3", -1), ("hn1", "hn2", "hn3", -1), ("hf1", "hf2", "hf3", -1)]
EYES = {"lid_near": (61, 174.5, 10.5, 10.5), "lid_far": (37, 174, 6.5, 11.0)}
TAIL = ("tail1", "tail2", "tail3", "tail4", "tail5", "tail6")
BONES = [
    ("body", None, (118, 204), (96, 196)),
    ("hips", "body", (126, 200), (148, 194)),
    ("chest", "body", (110, 200), (84, 192)),
    ("neck", "chest", (90, 186), (72, 180)),
    ("head", "neck", (74, 182), (32, 180)),
    ("ear_near", "head", (84, 164), (90, 146)),
    ("crest", "head", (60, 152), (92, 114)),
    ("spikes", "chest", (112, 186), (128, 152)),
    ("tail1", "hips", (146, 196), (182, 192)), ("tail2", "tail1", (182, 192), (205, 164)), ("tail3", "tail2", (205, 164), (206, 122)),
    ("tail4", "tail3", (206, 122), (196, 86)), ("tail5", "tail4", (196, 86), (180, 48)), ("tail6", "tail5", (180, 48), (188, 16)),
    ("fn1", "chest", (102, 200), (106, 220)), ("fn2", "fn1", (106, 220), (98, 238)), ("fn3", "fn2", (98, 238), (76, 246)),
    ("ff1", "chest", (72, 206), (70, 222)), ("ff2", "ff1", (70, 222), (62, 236)), ("ff3", "ff2", (62, 236), (40, 240)),
    ("hn1", "hips", (134, 202), (144, 220)), ("hn2", "hn1", (144, 220), (150, 236)), ("hn3", "hn2", (150, 236), (134, 240)),
    ("hf1", "hips", (118, 206), (122, 220)), ("hf2", "hf1", (122, 220), (122, 233)), ("hf3", "hf2", (122, 233), (108, 236)),
] + rig_lemur.lid_bones(EYES)
LOOSE = [("tail3", 0.14, 90.0, 11.0), ("tail4", 0.18, 90.0, 10.0), ("tail5", 0.22, 90.0, 10.0), ("tail6", 0.28, 90.0, 9.0), ("crest", 0.45, 130.0, 9.0), ("ear_near", 0.4, 150.0, 9.0), ("spikes", 0.3, 160.0, 11.0)]

TAIL_SHAPE = [(151, 176), (158, 172), (170, 174), (178, 162), (180, 140), (165, 95), (148, 70), (148, 0), (250, 0), (250, 222), (160, 222), (154, 216), (146, 207), (143, 196), (145, 184)]
HEAD = [(16, 140), (34, 134), (45, 122), (60, 106), (101, 104), (102, 114), (92, 126), (88, 131), (102, 131), (102, 138), (97, 143), (94, 148), (96, 160), (94, 170), (88, 174), (90, 186), (82, 196), (72, 206), (62, 212.5), (40, 213), (16, 190)]
FRONT = [(84, 188), (92, 186), (99, 189), (103, 193), (108, 196), (113, 204), (119, 205), (121, 214), (118, 222), (120, 228), (112, 232), (106, 238), (104, 246), (100, 256), (68, 256), (68, 236), (84, 233), (91, 231), (95, 224), (95, 214), (89, 211), (82, 205), (80, 196)]
FRONT_FAR = [(32, 250), (32, 229), (52, 227), (57, 218), (55, 210), (62, 213), (68, 219), (78, 222), (80, 226), (73, 236), (68, 240), (68, 250)]
HIND = [(122, 206), (124, 196), (132, 189), (141, 190), (145, 200), (146, 208), (154, 216), (162, 220), (162, 248), (130, 248), (130, 233), (137, 231), (128, 230), (123, 219)]
HIND_FAR = [(106, 246), (107, 234), (114, 231), (121, 228), (121, 217), (125, 222), (129, 231), (128, 243)]


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    tail = new("tail", list(TAIL))
    tail.reach(ellipse(140, 197, 17, 17), shade=0.94)
    tail.take(src, TAIL_SHAPE)
    hf = new("hind_far", ["hf1", "hf2", "hf3"])
    hf.reach(smooth_shape([(108, 206), (112, 196), (126, 194), (134, 206), (130, 226), (112, 228)]), shade=0.94)
    hf.take(src, HIND_FAR)
    ff = new("front_far", ["ff1", "ff2", "ff3"])
    ff.reach(smooth_shape([(58, 206), (64, 196), (80, 196), (86, 208), (78, 224), (62, 220)]), shade=0.94)
    ff.take(src, FRONT_FAR)
    body = new("body", ["hips", "chest", "spikes"])
    body.reach(smooth_shape([(58, 196), (62, 170), (78, 156), (100, 150), (130, 176), (150, 188), (150, 206), (138, 222), (112, 226), (84, 222), (64, 212)]), shade=0.96)
    hn = new("hind_near", ["hn1", "hn2", "hn3"])
    hn.take(src, HIND)
    fn = new("front_near", ["fn1", "fn2", "fn3"])
    fn.take(src, FRONT)
    head = new("head", ["head", "ear_near", "crest"])
    head.take(src, HEAD)
    body.take_rest(src, [(56, 130), (110, 132), (164, 150), (158, 174), (150, 182), (146, 210), (124, 232), (60, 226), (54, 206)], [tail, hf, ff, hn, fn, head])
    return [tail, hf, ff, body, hn, fn, head] + rig_lemur.lids(EYES, BLOCK, INK, (74, 78, 100))


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "tail":
        w.chain(list(TAIL), 4.0)
    elif part.name == "body":
        front = step(136, 98, x)
        up = step(182, 158, y) * 0.8
        w.put("spikes", up).put("chest", front * (1 - up)).put("hips", (1 - front) * (1 - up))
    elif part.name == "head":
        crest = step(152, 128, y) * step(46, 62, x)
        ear = step(168, 152, y) * step(76, 84, x) * (1 - crest)
        w.put("crest", crest).put("ear_near", ear).put("head", 1 - crest - ear)
    elif part.name.startswith("lid"):
        w.put(part.name, np.ones(len(x)))
    else:
        w.leg(part.bones, -4.0, 4.0)


SHARES = (0.16, 0.20, 0.20, 0.18, 0.15, 0.11)


OVER = (0.34, 0.22, 0.14, 0.12, 0.10, 0.08)      # per arrivare lontano: si piega soprattutto alla base


def whip(clip, points, shares=SHARES, values=None):
    """La coda intera in avanti di tanti gradi, un osso dopo l'altro: la punta arriva per ultima."""
    k = keys(clip["seconds"], points) if values is None else values
    for i, (name, share) in enumerate(zip(TAIL, shares)):
        # Un movimento in tondo non ha un inizio: il ritardo gira anche lui.
        clip["tracks"][f"{name}.giro"] = rig_lemur.late(share * k, 0.014 * i) if values is None else share * np.append(np.roll(k[:-1], i), np.roll(k[:-1], i)[0])


def lash():
    """Si accuccia con la coda tirata indietro, poi la cala davanti a se', due volte."""
    s = 1.3
    k = lambda *p: keys(s, p)
    t = {
        "body.x": k((0, 0), (0.34, -13), (0.4, -14), (0.52, 10), (0.86, 9), (1.12, 0), (s, 0)), "body.y": k((0, 0), (0.34, -9), (0.4, -10), (0.5, 3), (0.6, -5), (0.86, -4), (1.05, 2), (s, 0)),
        "body.giro": k((0, 0), (0.34, -5), (0.4, -6), (0.52, 9), (0.64, 5), (0.76, 8), (0.88, 5), (1.12, -1), (s, 0)), "hips.y": k((0, 0), (0.36, -3), (0.52, 6), (0.86, 4), (1.1, 0), (s, 0)),
        "neck.giro": k((0, 0), (0.36, -8), (0.52, 12), (0.86, 9), (1.1, -2), (s, 0)), "head.giro": k((0, 0), (0.36, 10), (0.52, -14), (0.86, -10), (1.1, 2), (s, 0)),
        "crest.giro": k((0, 0), (0.34, 10), (0.46, -26), (0.6, -8), (0.72, -20), (0.9, -6), (1.1, 5), (s, 0)), "spikes.giro": k((0, 0), (0.34, 8), (0.48, -16), (0.62, -4), (0.74, -12), (0.95, 0), (s, 0)), "ear_near.giro": k((0, 0), (0.3, -22), (0.86, -18), (1.1, 4), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.22, 0.4), (0.48, 0.3), (0.54, 0.7), (0.64, 0.3), (0.9, 0.3), (1.05, 0), (s, 0)),
    }
    t["lid_far.lungo"] = t["lid_near.lungo"]
    for name, wait in (("fn", 0.0), ("ff", 0.03)):
        t[f"{name}.x"] = k((0, 0), (0.4 + wait, 0), (0.5 + wait, 18), (0.9 + wait, 18), (1.02 + wait, 0), (s, 0))
        t[f"{name}.y"] = k((0, 0), (0.4 + wait, 0), (0.45 + wait, 9), (0.5 + wait, 0), (0.9 + wait, 0), (0.96 + wait, 7), (1.02 + wait, 0), (s, 0))
    clip = {"seconds": s, "loop": False, "beats": (0.4, 0.52, 0.86, 1.16), "tracks": t}
    whip(clip, [(0, 0), (0.3, -34), (0.4, -40), (0.52, 140), (0.63, 84), (0.75, 142), (0.88, 96), (1.1, -10), (1.2, 4), (s, 0)], OVER)
    return clip


def clips():
    gains = {"chest.giro": 0.5, "hips.giro": 0.5, "chest.lungo": 0.5, "neck.giro": 0.7, "head.giro": 0.8, "neck.lungo": 0.4, "tail1.giro": 0.45, "tail2.giro": 0.5, "tail3.giro": 0.6, "tail4.giro": 0.6,
             "corre:body.y": 0.8, "corre:fn.giro": 0.6, "corre:ff.giro": 0.6, "corre:hn.giro": 0.6, "corre:hf.giro": 0.6,
             "galoppa:body.y": 0.8, "galoppa:hips.y": 0.5, "galoppa:hips.giro": 0.4, "galoppa:fn.giro": 0.6, "galoppa:ff.giro": 0.6, "galoppa:hn.giro": 0.6, "galoppa:hf.giro": 0.6}
    made = rig_moves.clips(down=24.0, nod=12.0, chin=6.0, rump=2.0)
    for clip in made.values():
        t = clip["tracks"]
        if "flame.giro" in t:
            t["crest.giro"] = 0.9 * np.asarray(t["flame.giro"], float)
            t["spikes.giro"] = 0.5 * np.asarray(t["flame.giro"], float)
        if "flame.lungo" in t:
            t["crest.lungo"] = 0.6 * np.asarray(t["flame.lungo"], float)
    made = rig_moves.tuned(made, gains, {}, 0.72)
    made["sferza"] = lash()
    whip(made["piomba"], [(0, 0), (0.28, -12), (0.44, -46), (0.58, -36), (0.7, 118), (0.8, 78), (0.9, 84), (1.06, -14), (1.22, 6), (1.4, 0)], OVER)
    whip(made["soffia"], [(0, 0), (0.22, -28), (0.25, -30), (0.34, 92), (0.42, 78), (0.5, 90), (0.62, 66), (0.95, -6), (1.05, 2), (1.15, 0)], OVER)
    whip(made["posa"], [(0, 0), (0.22, -22), (0.35, 142), (0.43, 118), (0.51, 144), (0.6, 120), (0.68, 126), (0.95, -6), (1.05, 3), (1.15, 0)], OVER)
    whip(made["chiama"], [(0, 0), (0.12, 16), (0.3, -16), (0.42, -10), (0.52, -18), (0.62, -10), (0.72, -18), (0.86, -14), (1.1, 4), (1.3, 0)])
    whip(made["cade"], [(0, 0), (0.08, 14), (0.36, -40), (0.55, -118), (0.66, -104), (0.8, -112), (1.0, -112)])
    made["si_rialza"] = rig_moves.rise(made["cade"])
    # Gli umori con la coda: stanco la lascia andare, impaurito ci si ripara sotto.
    for title, whole, tremble in (("stanco", -52.0, 2.5), ("teme", 58.0, 1.6), ("pronto", -14.0, 9.0)):
        s = made[title]["seconds"]
        whip(made[title], None, values=rig_moves.cycle(s, rig_moves.wave(tremble, 0.0, round(9 * s) if title == "teme" else 2, whole)))
    whip(made["esulta"], rig_moods.jump(16.0, -22.0, 20.0))
    whip(made["trionfa"], rig_moods.jumps(16.0, -24.0, 22.0))
    whip(made["sussulta"], rig_moods.start(-26.0, 34.0))
    return made
