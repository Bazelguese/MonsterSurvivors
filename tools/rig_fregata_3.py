"""Ricetta della fregata, stadio 3: una regina che danza. La sacca e' una bolla di vetro rosso col suo collo lungo e il fuoco dentro: la bolla si
gonfia, la fiamma ha due strati, e quella del collo e' a parte perche' il fuoco deve poter salire (tre lingue in piu', una sopra l'altra) e
spegnersi dall'alto. Le spine della raggiera sono dieci ossa che si allungano in fuori. Le ali hanno un osso per gruppo di penne, le due code
quattro a testa. Si sforna con python3 tools/rig_bake.py fregata_3."""

import numpy as np

import rig_cut
import rig_dots
import rig_frigate_queen
import rig_moves
from rig_core import Part, ellipse, poly_mask, smooth_shape, spread, step
from rig_float import Float
from rig_frigate import AMBER, CREAM, FIRE, ORANGE, RED, Tiny, clean, fire, heal, jet, tiny
from rig_vulture import feathers

NAME = "fregata_3"
PICTURE = "fregata_3"
BLOCK = 1.7
INK = (2, 1, 3)
INK_MAX = 0.045
INK_REACH = 4.0
SPUR = 6.0
CRUMBS = 5
FLOATS = True
COAL, SOOT, PLUME, BROWN = (28, 24, 29), (17, 15, 19), (52, 52, 66), (62, 44, 48)
GLASS, GUM, HORN = (206, 28, 46), (92, 16, 26), (176, 122, 98)
ROLES = {**rig_moves.ROLES, "prowl": "incede"}      # da élite

# La raggiera: (osso, radice, punta).
SPINES = [("sp1", (106, 90), (92, 70)), ("sp2", (100, 99), (85, 88)), ("sp3", (95, 108), (78, 127)), ("sp4", (93, 134), (81, 144)), ("sp5", (102, 143), (94, 156)),
          ("sp6", (131, 92), (150, 65)), ("sp7", (134, 99), (163, 82)), ("sp8", (134, 106), (150, 122)), ("sp9", (143, 126), (175, 132)), ("sp10", (140, 134), (166, 151))]
LEFT = [("wla", (66, 74), (22, 91)), ("wlb", (62, 82), (20, 160)), ("wlc", (72, 92), (58, 132))]
RIGHT = [("wra", (172, 66), (210, 63)), ("wrb", (178, 74), (234, 104)), ("wrc", (182, 88), (237, 154)), ("wrd", (170, 96), (200, 126))]
CREST = [("c1", (107, 38), (104, 25)), ("c2", (113, 32), (140, 4)), ("c3", (120, 34), (170, 8)), ("c4", (124, 40), (184, 30)), ("c5", (122, 50), (162, 56))]
TAILS = {"ta": [(128, 164), (126, 184), (110, 202), (86, 212), (72, 246)], "tb": [(138, 164), (143, 192), (140, 214), (124, 232), (86, 246)]}
# Gli effetti grandi, disegnati in piccolo nell'angolo vuoto in alto: (quanto, un loro punto, dove va).
SMALL = {"arc": (0.38, (128, 134), (48, 48)), "burst": (0.36, (128, 110), (42, 40)), "fan": (0.2, (128, 250), (29, 59.6)), "blow": (0.42, (230, 100), (90, 38)), "blow2": (0.42, (230, 100), (90, 38))}
FAR = {"arc": ((128, 134), (128, 12)), "burst": ((128, 116), (128, 8)), "fan": ((128, 250), (128, -40)), "blow": ((230, 100), (30, 100)), "blow2": ((230, 100), (30, 100))}
BONES = [
    ("body", None, (125, 150), (122, 110)),
    ("n1", "body", (118, 100), (117, 80)), ("n2", "n1", (117, 80), (116, 58)),
    ("head", "n2", (115, 57), (80, 52)),
    ("jaw", "head", (111, 57), (70, 66)),
    ("lid", "head", (113, 40), (113, 51)),
    *[(name, "head", a, b) for name, a, b in CREST],
    *[(name, "body", a, b) for name, a, b in SPINES],
    ("sac", "body", (117, 101), (115, 147)),
    ("fire", "sac", (115, 143), (115, 108)), ("core", "sac", (115, 139), (115, 112)),
    ("tf1", "n1", (114, 108), (114, 86)), ("tf2", "n2", (115, 88), (114, 66)),
    ("g1", "n1", (115, 110), (115, 84)), ("g2", "n1", (115, 94), (115, 70)), ("g3", "n2", (115, 78), (115, 58)),
    ("wl1", "body", (90, 106), (76, 70)), ("wl2", "wl1", (76, 71), (50, 92)), *[(name, "wl2", a, b) for name, a, b in LEFT],
    ("wr1", "body", (146, 108), (164, 68)), ("wr2", "wr1", (165, 68), (192, 90)), *[(name, "wr2", a, b) for name, a, b in RIGHT],
    ("cl1", "body", (112, 150), (108, 168)), ("cl2", "body", (131, 146), (133, 166)),
    *[(f"{t}{k + 1}", "body" if k == 0 else f"{t}{k}", at[k], at[k + 1]) for t, at in TAILS.items() for k in range(4)],
    *[(name, "body", *(tiny(p, *SMALL[name]) for p in FAR[name])) for name in SMALL],
]
LEGS = []
LOOSE = [(name, 0.14, 200.0 - 8 * k, 9.0) for k, (name, *_) in enumerate(CREST)] + [(name, 0.10, 160.0, 11.0) for name, *_ in LEFT + RIGHT] + [(f"{t}{k}", 0.10, 130.0 - 12 * k, 9.0) for t in TAILS for k in (2, 3, 4)] \
    + [("cl1", 0.2, 220.0, 8.0), ("cl2", 0.2, 220.0, 8.0), ("sac", 0.1, 190.0, 9.0)]

HEAD = [(53, 88), (53, 68), (70, 52), (97, 42), (97, 18), (125, 0), (192, 0), (192, 40), (171, 44), (169, 54.2), (158, 54.8), (152, 63.4), (145.6, 64), (138, 70), (132, 73), (128.6, 69), (125, 61), (118, 55.4), (113, 58), (106, 62), (80, 65), (65, 75), (61, 88)]
JAW = [(113, 55), (104, 56.6), (92, 57.8), (82, 60), (72, 64.6), (64, 72), (66, 76), (74, 70), (84, 65), (96, 62.4), (108, 62), (113, 59)]
SACK = [(109.6, 59), (113, 56.6), (117, 57), (121, 65), (121.4, 80), (120, 99), (124, 105.6), (135, 112), (141.4, 118), (144, 126), (142.8, 136.8), (135.4, 145.8), (122, 149.6), (109, 149.6), (98, 145.6), (90, 136), (88, 124), (91, 113), (97.6, 105), (105.4, 98), (108, 90), (109, 75), (110, 65)]
WING_L = [(0, 60), (82, 60), (82, 98), (89, 99), (85, 106), (79, 115), (77.4, 120), (73, 130), (60, 146), (0, 176)]
WING_R = [(157, 48), (256, 48), (256, 176), (200, 176), (180, 127), (170, 122.4), (160, 122), (157, 126), (150.6, 123), (146.4, 112), (146.4, 101), (153, 97.4), (164, 97), (168, 90), (166, 76), (157, 76)]
CLAW_L = [(97, 150), (111, 150), (120, 161), (120, 175), (111, 173), (106, 165), (97, 167)]
CLAW_R = [(123, 145.6), (138, 145.6), (141, 156), (141, 169), (134.6, 170), (130.6, 158), (123, 158)]
TAIL_A = [(116, 168), (131.6, 168), (132.4, 183), (126, 201), (100, 216), (98, 228), (80, 252), (58, 252), (58, 205), (90, 204), (116, 188)]
TAIL_B = [(131.6, 168), (147, 168), (151, 200), (146, 226), (130, 246), (110, 256), (78, 256), (78, 237), (100, 233), (101, 221), (124, 221), (133, 205), (132.4, 183)]


def crescent(part, center, radius, thick, tones, steps):
    """L'arco di fuoco: una falce sola, grossa verso la punta che va avanti (a destra), sfilacciata in coda."""
    part.tones = list(tones)
    for tone, (fat, far) in zip(tones, steps):
        us = np.linspace(1 - far, 1, 44)
        at = lambda u, r: (center[0] + r * np.cos(np.radians(172 - 150 * u)), center[1] - r * np.sin(np.radians(172 - 150 * u)))
        body = lambda u: thick * fat * np.clip((u - (1 - far)) / far, 0, 1) ** 0.8 * np.clip((1 - u) / 0.34, 0, 1) ** 0.75
        wave = lambda u: 1 + 0.10 * np.sin(np.pi * 2 * 6.5 * u) * (1 - u) * 2
        part.fill([at(u, radius - (1 - fat) * thick * 0.42) for u in us] + [at(u, radius - (1 - fat) * thick * 0.42 - body(u) * wave(u)) for u in us[::-1]], tone)
    return part


def blaze(part, foot, tones, steps):
    """Un rogo alto, una fiammata sola: stretto al piede, largo in mezzo, e in cima sette lingue a punta di altezze diverse che ondeggiano."""
    part.tones = list(tones)
    u = np.linspace(0, 1, 26)
    belly = [(-20, 0), (-34, 22), (-66, 50), (-92, 84), (-98, 118), (-80, 148), (-40, 168), (0, 176), (40, 168), (80, 150), (99, 120), (93, 86), (66, 50), (34, 22), (20, 0)]
    licks = [(-62, -112, 168, 54, 0.09), (64, 114, 184, 54, -0.08), (-52, -80, 236, 62, 0.10), (54, 82, 222, 62, -0.09), (-26, -40, 262, 64, -0.07), (30, 44, 272, 66, 0.08), (2, 2, 292, 74, 0.06)]
    for tone, size in zip(tones, steps):
        high = 1 - 0.62 * (1 - size)
        at = lambda x, y: (foot[0] + x * size, foot[1] - 22 * (1 - size) - y * high)
        part.fill(smooth_shape([at(x, y) for x, y in belly], 6), tone)
        for root, tip, top, wide, sway in licks:
            low = 84
            long = top - low
            x = root + (tip - root) * u ** 1.4 + long * sway * np.sin(2 * np.pi * u * 0.85)
            y = low + long * u
            half = wide / 2 * (1 - u ** 1.7) * (1 - 0.22 * u) * (0.4 + 0.6 * np.minimum(u / 0.35, 1.0))
            part.fill([at(a - h, b) for a, b, h in zip(x, y, half)] + [at(a + h, b) for a, b, h in zip(x[::-1], y[::-1], half[::-1])], tone)
    return part


def build_parts(src):
    clean(src)
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    ys = (np.arange(src.shape[0])[:, None] / 3.0) * np.ones((1, src.shape[1]))
    # Fra una penna e l'altra della cresta il disegno ha dei puntini bianchi: aprendosi diventerebbero buchi.
    xs = (np.arange(src.shape[1])[None, :] / 3.0) * np.ones((src.shape[0], 1))
    white = spread((src[..., :3].min(-1) > 0.6) & (src[..., :3].max(-1) - src[..., :3].min(-1) < 0.12) & (src[..., 3] > 0.3) & ((xs > 122) & (ys < 40) | (ys > 85) & (np.abs(xs - 116) > 32)), 1.0)
    src[white, :3] = np.array(SOOT) / 255.0
    new = lambda name, bones, line=2.8: Part(name, bones, BLOCK, INK).reach(line=line, grow=0.0)
    inside = (poly_mask(SACK) > 0.5) & (src[..., 3] > 0.5)
    hot = inside & (r > 0.6) & (g > 0.24) & (r - b > 0.25) & (ys > 62)
    heart = hot & (g > 0.74)
    hot = spread(hot, 0.9) & inside & (r > 0.6) & (g > 0.2) & (ys > 62) & (b < 0.75)
    tube = hot & (ys < 103)
    bulb = hot & ~tube
    # Il corpo e' intero anche sotto la bolla e dietro la testa, con le sue penne.
    body = new("trunk", ["body", "n1", "n2"] + [s[0] for s in SPINES])
    body.fill(smooth_shape([(107, 72), (106, 56), (112, 46), (124, 46), (134, 56), (133, 76), (134, 96), (142, 112), (146, 130), (140, 146), (142, 166), (138, 178), (126, 178), (120, 166), (114, 150), (98, 142), (90, 128), (92, 112), (104, 96)]), COAL)
    for px, py in ((106, 112), (122, 112), (98, 124), (114, 124), (131, 124), (106, 136), (123, 136), (114, 100)):
        body.fill([(px - 7, py - 6), (px, py - 8), (px + 7, py - 6), (px + 5, py + 2), (px, py + 8), (px - 5, py + 2)], PLUME if (px + py) % 3 else SOOT)
    head = new("head", ["head"] + [c[0] for c in CREST])
    head.fill(smooth_shape([(104, 48), (116, 44), (128, 50), (134, 60), (126, 66), (116, 62), (108, 60)]), COAL)
    head.reach([(66, 70), (82, 60), (112, 54), (112, 60), (84, 63), (68, 74)]).stroke([(66, 71), (76, 62.6), (90, 58), (112, 56.4)], 2.4, INK)
    jaw = new("jaw", ["jaw", "head"], 2.2)
    jaw.fill(smooth_shape([(66, 73), (74, 64), (88, 57), (106, 53), (116, 54), (116, 62), (100, 63), (82, 66)]), HORN)
    maw = Part("maw", ["head", "jaw"], BLOCK, INK).reach(line=1.8, grow=0.0)
    maw.fill(smooth_shape([(76, 63), (92, 58), (110, 54), (118, 56), (116, 62), (96, 61), (80, 65)]), GUM)
    sack = new("sack", ["sac", "n1", "n2"])
    sack.under = heal(src, inside, hot)
    flame = Part("flame", ["fire"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    flame.take_mask(src, bulb & ~heart)
    flame.under = heal(src, bulb, heart)
    core = Part("core", ["core"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    core.take_mask(src, bulb & heart)
    climb = Part("flame_neck", ["tf1", "tf2"], BLOCK, INK).reach(outlined=False, exact=True, grow=0.0)
    climb.take_mask(src, tube)
    # Il fuoco che sale: tre lingue chiare dentro il collo, una sopra l'altra.
    rising = []
    for k, (low, high) in enumerate(((110, 80), (95, 66), (79, 55))):
        one = Part(f"show_g{k + 1}", [f"g{k + 1}"], BLOCK, INK).reach(outlined=False)
        rising.append(fire(one, [((115, low), (115 + (-1) ** k * 1.5, high), 11.5, 0.05)], (ORANGE, AMBER, CREAM), ((1.0, 1.0), (0.74, 0.84), (0.44, 0.62))))
    left, right = new("wing_left", ["wl1", "wl2"] + [f[0] for f in LEFT]), new("wing_right", ["wr1", "wr2"] + [f[0] for f in RIGHT])
    left.fill(smooth_shape([(78, 98), (92, 95), (104, 102), (106, 118), (94, 126), (82, 118), (76, 108)]), COAL)
    left.fill([(52, 66), (68, 64), (70, 86), (52, 90)], (34, 32, 42))
    right.fill(smooth_shape([(160, 98), (148, 95), (134, 102), (132, 118), (144, 124), (156, 120)]), COAL)
    claw_l, claw_r = new("claw_left", ["cl1"], 2.4), new("claw_right", ["cl2"], 2.4)
    claw_l.fill(ellipse(112, 154, 8, 6), COAL)
    claw_r.fill(ellipse(131, 149, 7, 5), COAL)
    tail_a, tail_b = new("tail_left", ["ta1", "ta2", "ta3", "ta4"]), new("tail_right", ["tb1", "tb2", "tb3", "tb4"])
    tail_a.fill(smooth_shape([(120, 152), (132, 152), (136, 168), (132, 184), (122, 182), (118, 168)]), COAL)
    tail_b.fill(smooth_shape([(130, 152), (144, 152), (147, 168), (145, 184), (134, 184), (130, 168)]), COAL)
    # Del becco e degli artigli si prende solo il corno: sotto la punta c'e' l'ala, dietro gli artigli la pancia.
    bone = (r - b > 0.04) & (r > 0.24) | (xs > 100)
    claw = (r - b > 0.12) & (r > 0.3) | (r > 0.45)
    rig_cut.share(src, [(jaw, (poly_mask(JAW) > 0.5) & bone), (head, (poly_mask(HEAD) > 0.5) & (bone | (xs > 80))), (claw_l, (poly_mask(CLAW_L) > 0.5) & claw), (claw_r, (poly_mask(CLAW_R) > 0.5) & claw), (sack, SACK), (body, None), (left, WING_L), (right, WING_R), (tail_b, TAIL_B), (tail_a, TAIL_A)], INK_MAX, 3.2, even=0.4, without=hot)
    # Dove passava il becco, sull'ala resta il suo filo chiaro: torna penna.
    rig_cut.touch_up(src, left, [[(50, 62), (72, 62), (72, 92), (50, 92)]], (40, 39, 50), lambda c: (c[..., 0] - c[..., 2] > 0.0) & (c.max(-1) > 0.12) | (c.min(-1) > 0.45))
    rig_cut.touch_up(src, body, [[(80, 92), (150, 92), (150, 150), (80, 150)]], (96, 24, 26), lambda c: (c[..., 0] > 0.7) & (c[..., 1] < 0.4))
    rig_cut.touch_up(src, body, [[(84, 126), (150, 126), (150, 150), (84, 150)]], (44, 18, 22), lambda c: (c[..., 0] > 0.38) & (c[..., 1] < 0.3) & (c[..., 0] - c[..., 2] > 0.2))
    lid = Part("lid", ["lid"], BLOCK, INK)
    lid.fill(smooth_shape([(107, 44), (112, 40.6), (118, 40), (121, 43.6), (118, 48.6), (112, 50.6), (107.6, 49)]), (46, 42, 54))
    lid.stroke([(107.6, 48), (113, 47.4), (119.6, 45)], 2.0, (8, 6, 10))
    # Gli effetti: l'arco delle code, la vampata, il cono in due strati.
    arc = Tiny("show_arc", "arc", BLOCK, INK, *SMALL["arc"])
    crescent(arc, (128, 134), 122, 46, FIRE, ((1.0, 1.0), (0.74, 0.84), (0.48, 0.64), (0.24, 0.42)))
    burst = Tiny("show_burst", "burst", BLOCK, INK, *SMALL["burst"])
    crown = [(k * 27.0, (1.0 - 0.42 * (k / 3.6) ** 2) * (1.0 if k % 2 == 0 else 0.74)) for k in (-3, 3, -2, 2, -1, 1, 0)]
    fire(burst, [((128 + x * 0.92, 114), (128 + x * 1.22 + (5 if x >= 0 else -5), 114 - 106 * tall), 46, -0.10 if x > 0 else 0.10) for x, tall in crown])
    for tone, wide, tall in zip(FIRE, (104, 94, 80, 58), (17, 14, 11, 7)):
        burst.fill(ellipse(128, 110, wide, tall), tone)
    # Il rogo: una fiammata sola che le sale alle spalle, tonda sotto e a lingue in cima.
    fan = Tiny("show_fan", "fan", 5 / 3, INK, *SMALL["fan"])
    blaze(fan, (128, 250), FIRE, (1.0, 0.83, 0.63, 0.40))
    back = Tiny("show_blow", "blow", BLOCK, INK, *SMALL["blow"])
    jet(back, (230, 100), 190, 176, FIRE[:3], ((1.0, 1.0), (0.78, 0.90), (0.54, 0.74)))
    front = Tiny("show_blow2", "blow2", BLOCK, INK, *SMALL["blow2"])
    jet(front, (230, 100), 166, 88, FIRE[1:], ((1.0, 1.0), (0.74, 0.86), (0.44, 0.66)), lag=0.5)
    parts = [fan.part, burst.part, left, right, tail_a, tail_b, arc.part, body, claw_l, claw_r, sack, flame, core, climb, *rising, maw, jaw, head, back.part, front.part, lid]
    rig_dots.sweep(src, parts)
    return parts


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "trunk":
        near, along = [], []
        for _, a, b in SPINES:
            a, b = np.array(a, float), np.array(b, float)
            long = np.hypot(*(b - a))
            way = (b - a) / long
            u = (x - a[0]) * way[0] + (y - a[1]) * way[1]
            along.append(u / long)
            off = np.hypot(x - a[0] - np.clip(u, 0, long) * way[0], y - a[1] - np.clip(u, 0, long) * way[1])
            near.append((off, step(0.0, 0.9, u / long)))
        offs = np.array([n[0] for n in near])
        soft = np.exp(-((offs - offs.min(0)) / 2.5) ** 2)
        rest = np.ones_like(x)
        for k, (name, _, _) in enumerate(SPINES):
            much = soft[k] / soft.sum(0) * near[k][1] * step(9, 6, offs[k])
            w.put(name, much)
            rest = rest - much
        rest = np.clip(rest, 0, 1)
        neck = 1 - np.clip(sum(soft[k] * step(10.0, 8.0, offs[k]) * step(0.0, 0.2, along[k]) for k in range(len(SPINES))), 0, 1) * (1 - step(1, -1, x - (140 - (y - 70) * 0.85)) * step(107, 109, x) * step(74, 71, y))
        up, mid = step(84, 74, y) * neck, step(106, 92, y) * neck
        w.put("n2", rest * up).put("n1", rest * (mid - np.minimum(up, mid))).put("body", rest * (1 - mid))
    elif part.name == "sack":
        up, mid = step(84, 74, y), step(108, 96, y)
        w.put("n2", up).put("n1", np.clip(mid - up, 0, 1)).put("sac", 1 - np.maximum(mid, up))
    elif part.name == "flame_neck":
        up = step(88, 80, y)
        w.put("tf2", up).put("tf1", 1 - up)
    elif part.name == "head":
        feathers(w, x, y, CREST, lambda x, y: {"head": np.ones_like(x)}, wide=4.0, grip=(0.1, 0.6))
    elif part.name == "jaw":
        back = step(102, 112, x)
        w.put("head", back).put("jaw", 1 - back)
    elif part.name == "maw":
        low = step(-2, 2, y - np.interp(x, [76, 92, 110, 118], [64, 59.6, 57, 58])) * step(114, 104, x)
        w.put("jaw", low).put("head", 1 - low)
    elif part.name == "wing_left":
        feathers(w, x, y, LEFT, ("wl1", "wl2"), ((84, 92), (70, 76)), wide=7.0, grip=(0.0, 0.5))
    elif part.name == "wing_right":
        feathers(w, x, y, RIGHT, ("wr1", "wr2"), ((152, 92), (170, 76)), wide=7.0, grip=(0.0, 0.5))
    elif part.name.startswith("tail"):
        w.chain(part.bones, 6.0)
    else:
        w.put(part.bones[0], np.ones_like(x))


def clips():
    return rig_frigate_queen.clips(Float(BONES, (134, 160), (112, 140), (120, 128)), BONES, SPINES, {name: at[0] for name, at in SMALL.items()})
