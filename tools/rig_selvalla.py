"""Ricetta di Selvalla (lumaca-felce, stadio 3): sulla schiena ha un cespo di sette fronde arricciate.
Come Uncinella la pianta e' un pezzo solo, e ogni fronda si muove da se' verso la punta. Attacca
calandole tutte in avanti. Si sforna con python3 tools/rig_bake.py selvalla."""

import numpy as np

import rig_snail
import rig_snail_eyes
from rig_moves import keys
from rig_core import Part, segment_distance, smooth_shape, step, wipe
from rig_snail import late

NAME = "lumaca_felce_3"
PICTURE = "lumaca_felce_3"
BLOCK = 1.67
INK = (8, 12, 4)
ROLES = rig_snail.ROLES
LEGS = []
MARKS = (50, 90, 135, 178)

# Le fronde, da davanti a dietro: dove si staccano dal cespo e dove finiscono.
FRONDS = {"a": ((112, 92), (80, 60)), "b": ((122, 62), (95, 33)), "c": ((144, 50), (134, 17)), "d": ((163, 58), (183, 17)), "e": ((186, 82), (215, 43)), "g": ((194, 112), (228, 80)), "h": ((190, 140), (228, 128))}
BONES = [
    ("body", None, (130, 214), (95, 205)),
    ("s1", "body", (50, 220), (36, 226)), ("s2", "body", (90, 226), (56, 224)), ("s3", "body", (135, 228), (95, 228)), ("s4", "body", (178, 220), (140, 224)), ("s5", "s4", (188, 214), (212, 208)),
    ("f1", None, (50, 220), (42, 231)), ("f2", None, (112, 232), (104, 250)), ("f3", None, (182, 220), (184, 237)),
    ("leaf", "body", (96, 204), (56, 192)),
    ("horn", "leaf", (44, 186), (28, 172)),
    ("crown1", "body", (152, 176), (150, 130)), ("crown2", "crown1", (150, 130), (150, 84)),
    *[(name, "crown2", *ends) for name, ends in FRONDS.items()],
    ("kf", "leaf", (47, 184), (42, 160)), ("ef", "kf", (41, 156), (32, 122)), ("sfp", "ef", (33, 120), (32, 96)),
    ("kn", "leaf", (78, 184), (78, 164)), ("en", "kn", (78, 160), (76, 128)), ("snp", "en", (77, 126), (78, 100)),
    ("pf", "ef", (27, 141), (27, 135)), ("pn", "en", (73, 147), (73, 141)),
    ("lid_far", "ef", (27, 121), (27, 157)), ("lid_near", "en", (73, 126), (73, 164)),
]
LOOSE = [("kf", 0.45, 120.0, 9.0), ("ef", 0.5, 130.0, 9.0), ("sfp", 0.9, 110.0, 7.0), ("kn", 0.4, 130.0, 9.0), ("en", 0.5, 120.0, 8.0), ("snp", 0.9, 100.0, 7.0),
         *[(name, 0.45, 70.0 + 6.0 * i, 7.5) for i, name in enumerate(FRONDS)], ("horn", 0.5, 110.0, 8.0), ("s5", 0.6, 80.0, 7.0)]

EYE_FAR = [(10, 91), (28, 90), (33, 100), (40, 93), (49, 93), (49, 110), (41, 116), (43, 120), (49, 130), (52, 134), (52, 150), (46, 153), (37, 156), (32, 158), (20, 159), (10, 150), (8, 133), (18, 121), (25, 119), (25, 112), (10, 104)]
STALK_FAR = [(34, 157), (46, 151), (51, 158), (52, 170), (55, 178), (52, 187), (42, 187), (38, 178), (37, 168), (34, 164)]
EYE_NEAR = [(63, 95), (75, 95), (82, 108), (98, 106), (98, 120), (88, 126), (94, 134), (98, 140), (97, 148), (93, 157), (84, 162), (70, 163), (63, 161), (58, 158), (56, 150), (56, 134), (64, 127), (71, 126), (71, 119), (63, 110)]
STALK_NEAR = [(67, 162), (87, 159), (85, 170), (84, 188), (72, 190), (70, 178), (66, 170)]
PLANT = [(18, 162), (95, 162), (97, 152), (112, 152), (90, 100), (62, 78), (60, 40), (80, 0), (256, 0), (256, 170), (206, 186), (207, 206), (196, 205), (182, 204), (179, 211), (160, 214), (156, 213), (156, 223), (140, 225), (126, 223), (124, 229), (106, 229), (98, 220), (97, 213), (88, 215),
         (80, 212), (66, 214), (62, 221), (57, 219), (53, 212), (49, 209), (22, 209), (22, 192), (37, 190), (36, 186), (18, 182)]
FEET = {"f1": [(34, 240), (34, 226), (45, 217), (54, 216), (54, 231), (60, 240)], "f2": [(86, 256), (90, 238), (99, 230), (118, 228), (132, 232), (134, 246), (124, 256)], "f3": [(164, 242), (166, 222), (173, 214), (186, 212), (192, 220), (198, 224), (198, 242)]}

# Ogni occhio: gambo, occhio, le loro forme, pupilla, palpebra (centro e raggi), grossezza del gambo.
EYES = (
    ("kf", "ef", STALK_FAR, EYE_FAR, "pf", [(23.5, 145.8), (23.5, 140.5), (25.5, 140.5), (25.5, 135.8), (28.2, 135.8), (28.2, 140), (30, 140), (30, 144.5), (28, 145.8)], "lid_far", (27, 139, 12.0, 12.0), 16.0),
    ("kn", "en", STALK_NEAR, EYE_NEAR, "pn", [(68.5, 150), (68.5, 145), (72, 145), (72, 139.8), (74.5, 139.8), (74.5, 145), (76.5, 145), (76.5, 150), (74, 151.3), (71, 151.3)], "lid_near", (73, 145, 12.5, 12.5), 16.0))


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    wipe(src, [(206, 50), (214, 50), (214, 58), (206, 58)], [(204, 104), (214, 104), (214, 115), (204, 115)], [(192, 151), (201, 151), (201, 157), (192, 157)], [(102, 50), (109, 50), (109, 56), (102, 56)], [(135, 42), (141, 42), (141, 48), (135, 48)], [(94, 46), (100, 46), (100, 52), (94, 52)])
    parts = []
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5"])
    slab.reach(smooth_shape([(48, 216), (54, 200), (90, 194), (140, 192), (180, 194), (194, 206), (190, 222), (140, 234), (90, 232), (54, 226)]), shade=0.94)
    slab.take(src, [(32, 256), (32, 208), (218, 198), (218, 256)], list(FEET.values()) + [PLANT])
    parts.append(slab)
    for name, shape in FEET.items():
        foot = new(name, [name, "s1", "s2", "s3", "s4"])
        # Dove il corpo lo copriva niente riga: spostandosi resterebbe un ciuffo nero sopra il piede.
        foot.reach(outlined=False)
        foot.take(src, shape, [PLANT])
        parts.append(foot)
    plant = new("plant", ["leaf", "horn", "body", "crown1", "crown2", *FRONDS])
    plant.reach(smooth_shape([(38, 180), (46, 168), (66, 170), (88, 164), (92, 184), (76, 198), (46, 196)]), shade=0.94)
    plant.take(src, PLANT)
    parts.append(plant)
    parts += rig_snail_eyes.eyes(src, BONES, BLOCK, INK, EYES, (44, 96, 24), (40, 72, 8), (104, 152, 16), (150, 196, 30), (252, 234, 196))
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(192, 206, x)
        rig_snail.slab_weights(w, MARKS, 1 - end)
        w.add("s5", end)
    elif part.name in FEET:
        down = step(*{"f1": (212, 226), "f2": (226, 240), "f3": (214, 230)}[part.name], y)
        w.add(part.name, down)
        rig_snail.slab_weights(w, MARKS, 1 - down)
    elif part.name == "plant":
        face = step(112, 82, x) * step(150, 160, y)
        horn = step(44, 32, x) * step(190, 182, y) * 0.9
        up1, up2 = step(176, 140, y) * (1 - face), step(150, 96, y) * (1 - face)
        # Ogni fronda: di chi e' un punto lo dice la distanza dalla sua linea, quanto la segue lo dice la strada fatta lungo di lei.
        near = np.stack([1.0 / (segment_distance(w.p, *ends) + 2.0) ** 5 for ends in FRONDS.values()], 1)
        near /= near.sum(1, keepdims=True)
        total = np.zeros(len(x))
        for i, (name, (root, end)) in enumerate(FRONDS.items()):
            along = ((w.p - np.array(root)) @ (np.array(end, float) - root)) / np.sum((np.array(end, float) - root) ** 2)
            follow = near[:, i] * step(-0.25, 0.75, along) * (1 - face)
            w.add(name, follow)
            total += follow
        w.add("leaf", face * (1 - horn)).add("horn", face * horn)
        rest = np.maximum(1 - face - total, 0.0)
        w.add("crown2", rest * up2).add("crown1", rest * (up1 - up2).clip(0)).add("body", rest * (1 - np.maximum(up1, up2)))
    elif part.name in ("ef", "en"):
        rig_snail.eye_weights(part, w, (124, 112))
    else:
        w.chain(part.bones, 2.0)


def plant(whip, curl, open_):
    """Il cespo si piega in due punti; le fronde arrivano dopo, una dietro l'altra, e si aprono a ventaglio."""
    t = {"crown1.giro": 0.30 * whip, "crown2.giro": late(0.30 * whip, 0.025), "crown2.lungo": 0.03 * open_, "horn.giro": late(-0.3 * whip, 0.05)}
    for i, name in enumerate(FRONDS):
        side = 1.0 - i / 3.0      # 1 = la piu' avanti, -1 = la piu' indietro
        t[f"{name}.giro"] = late(0.40 * whip, 0.045 + 0.012 * i) + 26.0 * side * late(open_, 0.012 * i) + 0.45 * late(curl, 0.02 * i)
    return t


SNAIL = rig_snail.Snail(plant, roll=(4.5, 4.5), sunk=8.0, wilt=(-78.0, -10.0, 0.55), sway=2.2)


def collapse():
    """Il cespo si affloscia di lato, all'indietro: prima perde la spinta, poi cede tutto insieme e batte per terra,
    e le fronde si aprono a ventaglio una dopo l'altra: quelle dietro stese al suolo, le altre appoggiate sopra."""
    clip = rig_snail.fall(SNAIL)
    s, t = clip["seconds"], clip["tracks"]
    # Quanto e' ceduto: esita, cade, rimbalza appena.
    def down(at, wait=0.0, bounce=0.06):
        return at * keys(s, [(0, 0), (0.1 + wait, -0.10), (0.24 + wait, 0.12), (0.46 + wait, 1.0 + bounce), (0.58 + wait, 1.0 - bounce), (0.7 + wait, 1.0), (s, 1.0)])
    t["crown1.giro"], t["crown2.giro"] = down(-55.0), down(-40.0, 0.03)
    t["crown1.lungo"], t["crown2.lungo"] = down(-0.48), down(-0.34, 0.03)
    t["crown1.largo"], t["crown2.largo"] = down(0.02), down(0.04, 0.03)
    for i, (name, (turn, long)) in enumerate(LYING.items()):
        t[f"{name}.giro"] = down(turn, 0.06 + 0.02 * i, 0.10)
        t[f"{name}.lungo"] = down(long, 0.06 + 0.02 * i, 0.0)
    return clip


# Da stesa: di quanto gira e si allunga ogni fronda, dalla piu' avanti alla piu' indietro.
LYING = {"a": (-14.0, 0.0), "b": (-24.0, 0.0), "c": (-12.0, 0.0), "d": (19.0, 0.0), "e": (18.0, 0.0), "g": (40.0, 0.0), "h": (60.0, 0.0)}


def clips():
    made = rig_snail.clips(SNAIL, rig_snail.lash(SNAIL, (-44.0, 118.0), (24.0, -16.0)))
    made["cade"] = collapse()
    made["si_rialza"] = rig_snail.rise(made["cade"])
    for title in ("piomba", "balza", "cade", "si_rialza"):
        rig_snail_eyes.tread(made[title], BONES, MARKS)
    return rig_snail_eyes.narrow(made, BONES, EYES)
