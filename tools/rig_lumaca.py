"""PROVA: ricetta di Germolo, la lumaca-felce (stadio 1). Il corpo striscia a onda sui suoi
piedini a foglia, il guscio di felce dondola sulla base e gira su se' stesso, la foglia e gli
occhi sui gambi arrivano dopo. Si sforna con python3 tools/rig_bake.py lumaca."""

import numpy as np

from rig_core import RES, SIDE, Part, creep, cut, ellipse, grid, poly_mask, smooth_shape, spread, step, wipe
from rig_moves import cycle, keys, paw, wave

NAME = "lumaca_felce_1"
PICTURE = "lumaca_felce_1"
BLOCK = 2.0

INK = (30, 34, 4)
TEAL_DARK = (36, 62, 52)
CREAM = (250, 228, 184)
SKIN = (78, 122, 68)
SKIN_LIGHT = (112, 158, 82)

BONES = [
    ("body", None, (130, 214), (100, 200)),
    ("s1", "body", (50, 220), (30, 222)),
    ("s2", "body", (95, 226), (60, 224)),
    ("s3", "body", (145, 226), (105, 226)),
    ("s4", "body", (188, 218), (150, 222)),
    ("s5", "s4", (208, 210), (232, 206)),
    ("f1", None, (44, 222), (34, 230)),
    ("f2", None, (112, 238), (100, 250)),
    ("f3", None, (194, 222), (206, 234)),
    ("shell", "body", (172, 200), (187, 135)),
    ("coil", "shell", (187, 135), (187, 72)),
    ("leaf", "body", (110, 204), (60, 200)),
    ("tip", "leaf", (56, 200), (22, 190)),
    ("back", "leaf", (138, 190), (180, 184)),
    ("kf", "leaf", (43, 190), (41, 160)),
    ("ef", "kf", (40, 158), (28, 118)),
    ("kn", "leaf", (79, 198), (80, 178)),
    ("en", "kn", (80, 176), (84, 128)),
    ("pf", "ef", (22, 141), (22, 135)),
    ("pn", "en", (83, 152), (83, 146)),
    ("lid_far", "ef", (24, 118), (24, 158)),
    ("lid_near", "en", (80, 129), (80, 175)),
]
ROLES = {"stand": "fermo", "go": "striscia", "hit": "guscio", "hurt": "colpito"}
LEGS = []
LOOSE = [("kf", 0.5, 110.0, 8.0), ("ef", 0.6, 130.0, 9.0), ("kn", 0.4, 130.0, 9.0), ("en", 0.6, 120.0, 8.0),
         ("tip", 0.6, 90.0, 7.0), ("back", 0.5, 110.0, 8.0), ("s5", 0.6, 80.0, 7.0)]

EYE_FAR = [(1, 146), (1, 128), (8, 117), (20, 109), (40, 109), (50, 118), (57, 128), (57, 146), (50, 152), (47, 159), (28, 163), (18, 165), (6, 154)]
STALK_FAR = [(28, 162), (46, 158), (50, 170), (50, 186), (44, 188.5), (37, 188.5), (31, 182)]
EYE_NEAR = [(56, 146), (57, 134), (70, 123), (98, 121), (108, 130), (112, 142), (109.5, 150), (108, 164), (100, 174), (92, 180), (74, 180), (66, 174), (57, 164)]
STALK_NEAR = [(70, 179), (90, 179), (88, 190), (84, 198.5), (71, 198.5), (68.5, 186)]
SHELL = [(116, 116), (130, 100), (145, 74), (180, 62), (224, 66), (252, 92), (256, 130), (256, 186), (238, 186), (226, 203.5), (168, 203.5),
         (184, 188), (184, 176), (167, 174), (157, 160), (143, 150), (130, 145), (118, 144)]
LEAVES = [(18, 180), (30, 179), (36, 189), (46, 189), (52, 172), (62, 168), (72, 178), (92, 178), (106, 164), (107, 143), (130, 145), (143, 150), (157, 160), (167, 174),
          (184, 176), (184, 188), (170, 203), (150, 215), (138, 226), (100, 226), (80, 217), (60, 212), (42, 210), (20, 196)]
FEET = {"f1": [(26, 236), (26, 214), (36, 209), (46, 210), (60, 220), (62, 236)],
        "f2": [(88, 256), (90, 238), (100, 230), (112, 225), (134, 225), (140, 232), (140, 248), (130, 256)],
        "f3": [(172, 238), (174, 208), (198, 206), (206, 214), (214, 216), (214, 240)]}


def build_parts(src):
    new = lambda name, bones: Part(name, bones, BLOCK, INK)
    wipe(src, [(55, 130), (59, 130), (59, 138), (55, 138)], [(222, 198), (227, 198), (227, 203), (222, 203)])
    parts = []
    # --- Corpo: una striscia sola, sotto la foglia e il guscio.
    slab = new("slab", ["s1", "s2", "s3", "s4", "s5"])
    slab.reach(smooth_shape([(32, 214), (48, 202), (80, 200), (120, 204), (160, 200), (196, 198), (214, 206), (206, 224), (150, 232), (100, 238), (48, 230)]), shade=0.94)
    slab.take(src, [(26, 256), (30, 214), (42, 205), (60, 208), (100, 222), (138, 222), (168, 200), (236, 198), (236, 214), (214, 224), (214, 256)], list(FEET.values()) + [LEAVES, SHELL])
    parts.append(slab)
    for name, shape in FEET.items():
        foot = new(name, [name, "s1", "s2", "s3", "s4"])
        foot.take(src, shape, [LEAVES])
        parts.append(foot)
    # --- Guscio: la parte sotto la foglia si rifa' con quella opposta, girata.
    shell = new("shell", ["shell", "coil"])
    shell.under = whole_shell(src)
    shell.take(src, SHELL)
    parts.append(shell)
    # --- Foglia: continua dietro ai gambi e agli occhi.
    leaf = new("leaf", ["leaf", "tip", "back"])
    leaf.reach(smooth_shape([(24, 188), (44, 180), (60, 170), (84, 162), (112, 146), (124, 170), (96, 204), (44, 206)]), shade=0.94)
    leaf.take(src, LEAVES, [EYE_NEAR, STALK_NEAR, STALK_FAR, EYE_FAR])
    parts.append(leaf)
    # --- Occhi sui gambi; pupille e palpebre a parte.
    for stalk, ball, shape, top, pupil, hole, lid, (cx, cy, rx, ry) in (
            ("kf", "ef", STALK_FAR, EYE_FAR, "pf", [(16.5, 146.5), (16.5, 139), (22, 139), (22, 135), (26.5, 135), (26.5, 146.5)], "lid_far", (24, 138, 16.0, 20.5)),
            ("kn", "en", STALK_NEAR, EYE_NEAR, "pn", [(77.5, 157), (77.5, 150), (80, 146.5), (87.5, 146.5), (87.5, 154), (84, 157)], "lid_near", (80, 152, 22.5, 23.0))):
        neck = new(stalk, [stalk, ball])
        b = {n[0]: n for n in BONES}
        root, end = b[stalk][2], b[stalk][3]
        neck.stroke([(root[0], root[1] - 4), (end[0], end[1] - 8)], 17.0)
        neck.stroke([(root[0], root[1] - 4), (end[0], end[1] - 8)], 9.0, SKIN)
        neck.take(src, shape, [top])
        parts.append(neck)
        # L'occhio ha un buco: dietro ci stanno il bianco, la pupilla e la palpebra.
        hole_mask = pale(src, top, (cx, cy, rx, ry))
        back = new("white_" + ball, [ball]).reach(outlined=False, grow=2.5, keeps=True)
        back.fill(ellipse(cx, cy, rx + 6, ry + 5), CREAM)
        back.take_mask(src, hole_mask & (poly_mask(hole) <= 0.5))
        parts.append(back)
        dot = new(pupil, [pupil]).reach(outlined=False, grow=2.5, keeps=True)
        dot.take(src, hole)
        parts.append(dot)
        shut = new(lid, [lid])
        shut.fill(ellipse(cx, cy, rx + 7, ry + 2), TEAL_DARK)
        shut.fill(ellipse(cx, cy - 4, rx + 6, ry), SKIN)
        shut.fill(ellipse(cx, cy - ry * 0.55, rx * 0.5, ry * 0.2), SKIN_LIGHT)
        parts.append(shut)
        eye = new(ball, [ball])
        eye.take(src, top)
        eye.real[..., 3] *= ~hole_mask
        parts.append(eye)
    return parts


def pale(src, top, ball):
    """Il bianco dell'occhio, pupilla compresa: parte dal centro e si allarga sul chiaro."""
    cx, cy, rx, ry = ball
    light = (poly_mask(top) > 0.5) & (src[..., 0] > 0.66) & (src[..., 2] > 0.42)
    start = poly_mask(ellipse(cx - 1, cy, rx * 0.55, ry * 0.6)) > 0.5
    return spread(creep(start, light, 40 * RES) | start, RES)


def whole_shell(src):
    """Il guscio intero: dove la foglia lo copre, ogni punto prende il colore di quello alla
    stessa distanza dal centro, specchiato oltre il bordo coperto. Le due meta' si mescolano a ciuffi."""
    real = cut(src, SHELL)
    x, y = grid()
    dx, dy = x - 187, y - 135
    far, angle = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx)) % 360
    first, last = 68.0, 196.0     # l'arco coperto, in gradi (in giu' e' 90)
    tuft = (np.sin(far * 0.9) + np.sin(far * 0.37 + 2.0)) * 9.0
    side = angle + tuft < (first + last) / 2 - 10
    there = np.radians(np.where(side, 2 * first - angle, 2 * last - angle))
    px = np.clip(((187 + far * np.cos(there)) * RES).astype(int), 0, SIDE - 1)
    py = np.clip(((135 + far * np.sin(there)) * RES).astype(int), 0, SIDE - 1)
    out = real[py, px]
    out[..., 3] *= (angle > first - 6) & (angle < last + 6)
    return out


def slab_weights(w, share=1.0):
    marks = [("s1", 48), ("s2", 95), ("s3", 145), ("s4", 192)]
    value = np.stack([np.exp(-((w.x - at) / 26.0) ** 2) for _, at in marks], 1) + 1e-6
    value /= value.sum(1, keepdims=True)
    for k, (name, _) in enumerate(marks):
        w.add(name, value[:, k] * share)


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(206, 220, x)
        slab_weights(w, 1 - end)
        w.add("s5", end)
    elif part.name in FEET:
        top = {"f1": (208, 220), "f2": (222, 236), "f3": (206, 222)}[part.name]
        down = step(*top, y)
        w.add(part.name, down)
        slab_weights(w, 1 - down)
    elif part.name == "shell":
        w.put("coil", np.ones(len(x)))
    elif part.name == "leaf":
        tip, back = step(66, 34, x) * 0.9, step(128, 168, x) * 0.9
        w.put("tip", tip).put("back", back).put("leaf", 1 - tip - back)
    else:
        w.chain(part.bones, 2.0)


def idle():
    s = 3.4
    k = lambda *p: keys(s, p)
    c = lambda f: cycle(s, f)
    return {"seconds": s, "loop": True, "tracks": {
        "body.y": c(wave(0.7, 0.3, 2)), "leaf.y": c(wave(1.1, 0.3, 2)), "leaf.giro": c(wave(0.9, 0.4, 2)), "leaf.lungo": c(wave(0.02, 0.3, 2)),
        "shell.giro": c(wave(1.8, 0.2, 1)), "coil.giro": c(wave(3.0, 0.3, 1)), "coil.lungo": c(wave(0.014, 0.35, 2)), "coil.largo": c(wave(0.012, 0.35, 2)),
        "tip.giro": c(wave(5, 0.1, 2)), "back.giro": c(wave(4, 0.3, 2)), "s5.giro": c(wave(5, 0.0, 1)),
        # Un occhio si allunga a guardare lontano, l'altro lo segue in ritardo; sbattono uno per volta.
        "kf.lungo": k((0, 0), (0.9, 0), (1.25, 0.55), (2.1, 0.5), (2.5, -0.1), (2.8, 0), (s, 0)), "kf.giro": k((0, 0), (0.6, -5), (1.3, 10), (2.1, 8), (2.6, -4), (s, 0)),
        "ef.giro": k((0, 0), (0.6, 4), (1.3, -8), (2.1, -6), (2.6, 3), (s, 0)),
        "kn.giro": k((0, 0), (0.7, 4), (1.5, -6), (2.3, 7), (2.9, 2), (s, 0)), "kn.lungo": k((0, 0), (1.4, 0.05), (1.75, 0.4), (2.3, 0.35), (2.7, 0), (s, 0)),
        "pf.x": k((0, 0), (0.95, 0), (1.05, 4), (2.2, 4), (2.35, -5), (2.8, -5), (2.95, 0), (s, 0)), "pf.y": k((0, 0), (0.95, 0), (1.05, 5), (2.2, 5), (2.35, 0), (s, 0)),
        "pn.x": k((0, 0), (0.5, 0), (0.6, -7), (1.3, -7), (1.42, 8), (2.4, 8), (2.55, 0), (s, 0)), "pn.y": k((0, 0), (1.3, 0), (1.42, 6), (2.4, 6), (2.55, 0), (s, 0)),
        "lid_far.lungo": k((0, 0), (0.42, 0), (0.5, 1), (0.55, 1), (0.68, 0), (2.5, 0), (2.58, 1), (2.63, 1), (2.75, 0), (s, 0)),
        "lid_near.lungo": k((0, 0), (0.55, 0), (0.63, 1), (0.68, 1), (0.8, 0), (2.62, 0), (2.7, 1), (2.75, 1), (2.88, 0), (s, 0)),
    }}


def crawl():
    """Un'onda parte dalla coda e arriva davanti; i piedini si alzano dove passa."""
    s = 0.95
    c = lambda f: cycle(s, f)
    t = {
        "body.y": c(wave(1.2, 0.1, 2, 1.0)), "body.giro": c(wave(1.4, 0.05, 1)),
        "s1.y": c(wave(4.6, 0.70, 1, 0.5)), "s2.y": c(wave(4.4, 0.45, 1, 0.5)), "s3.y": c(wave(4.4, 0.20, 1, 0.5)), "s4.y": c(wave(4.6, 0.95, 1, 0.5)),
        "s1.x": c(wave(6.0, 0.95)), "s2.x": c(wave(4.0, 0.70)), "s3.x": c(wave(4.0, 0.45)), "s4.x": c(wave(6.0, 0.20)), "s5.giro": c(wave(9, 0.0, 1)),
        "shell.giro": c(wave(8.0, 0.10, 1, -2.0)), "shell.y": c(wave(2.4, 0.3, 2)), "coil.giro": c(wave(4.0, 0.25, 1)),
        "leaf.giro": c(wave(2.5, 0.55, 1)), "leaf.y": c(wave(1.6, 0.6, 2)), "leaf.x": c(wave(5.0, 0.8, 1, 1.0)), "tip.giro": c(wave(8, 0.75, 1)), "back.giro": c(wave(6, 0.35, 1)),
        "kf.giro": c(wave(10, 0.05, 1, 5.0)), "ef.giro": c(wave(-5, 0.12, 1, -2.0)), "kn.giro": c(wave(9, 0.45, 1, 4.0)), "en.giro": c(wave(-4, 0.52, 1, -2.0)),
        "kf.lungo": c(wave(0.10, 0.3, 2)), "kn.lungo": c(wave(0.12, 0.55, 2)), "pf.x": c(lambda p: 4.0), "pn.x": c(lambda p: 6.0),
    }
    for name, start in (("f3", 0.0), ("f2", 0.33), ("f1", 0.66)):
        for what, values in paw(s, start, 0.62, 24.0, 6.0, 9.0).items():
            t[f"{name}.{what}"] = values
    return {"seconds": s, "loop": True, "stride": 24.0 / 0.62, "tracks": t}


def slam():
    """Ritira gli occhi, tira indietro il guscio, poi lo butta avanti che gira come una sega."""
    s = 1.45
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "beats": (0.48, 0.60, 0.92, 1.30, 0.05, 0.08), "tracks": {
        "body.x": k((0, 0), (0.36, -13), (0.48, -14), (0.6, 14), (0.92, 12), (1.25, -1), (s, 0)), "body.y": k((0, 0), (0.36, -3), (0.48, -4), (0.55, 6), (0.62, -3), (0.92, -2), (1.25, 1), (s, 0)),
        "body.giro": k((0, 0), (0.4, -5), (0.6, 7), (0.92, 6), (1.25, -1), (s, 0)),
        "shell.giro": k((0, 0), (0.38, -20), (0.48, -22), (0.6, 60), (0.92, 56), (1.2, -5), (1.34, 2), (s, 0)),
        "shell.x": k((0, 0), (0.42, -5), (0.6, 24), (0.92, 24), (1.2, -1), (s, 0)), "shell.y": k((0, 0), (0.42, -2), (0.54, 20), (0.62, 10), (0.92, 11), (1.2, 0), (s, 0)),
        "coil.giro": k((0, 0), (0.4, -70), (0.48, -76), (0.6, 150), (0.92, 610), (1.15, 712), (1.3, 722), (s, 720)),
        "coil.lungo": k((0, 0), (0.42, -0.06), (0.55, 0.08), (0.63, -0.06), (0.75, 0), (s, 0)),
        "leaf.giro": k((0, 0), (0.4, -5), (0.6, 9), (0.92, 7), (1.25, -2), (s, 0)), "leaf.y": k((0, 0), (0.4, -3), (0.6, -5), (0.92, -4), (1.25, 1), (s, 0)),
        "tip.giro": k((0, 0), (0.4, -14), (0.6, 18), (0.8, 6), (1.2, -5), (s, 0)), "back.giro": k((0, 0), (0.4, 10), (0.6, -14), (0.92, -8), (1.2, 4), (s, 0)),
        "kf.lungo": k((0, 0), (0.24, -0.62), (1.0, -0.66), (1.22, 0.25), (1.34, -0.05), (s, 0)), "kn.lungo": k((0, 0), (0.28, -0.55), (1.04, -0.6), (1.26, 0.25), (1.36, -0.05), (s, 0)),
        "kf.giro": k((0, 0), (0.3, 14), (0.6, 22), (1.0, 18), (1.25, -6), (s, 0)), "kn.giro": k((0, 0), (0.3, 10), (0.6, 20), (1.0, 16), (1.25, -6), (s, 0)),
        "ef.y": k((0, 0), (0.28, -6), (1.0, -6), (1.2, 0), (s, 0)), "en.y": k((0, 0), (0.3, -8), (1.02, -8), (1.22, 0), (s, 0)),
        "lid_far.lungo": k((0, 0), (0.2, 0.6), (0.52, 0.65), (0.6, 1), (0.92, 1), (1.1, 0), (s, 0)), "lid_near.lungo": k((0, 0), (0.24, 0.6), (0.52, 0.65), (0.6, 1), (0.94, 1), (1.14, 0), (s, 0)),
        "s1.y": k((0, 0), (0.4, 2), (0.6, -1), (s, 0)), "s1.x": k((0, 0), (0.4, 6), (0.6, 0), (s, 0)), "s4.x": k((0, 0), (0.4, 5), (0.6, -10), (0.92, -8), (1.25, 0), (s, 0)), "s5.giro": k((0, 0), (0.4, -10), (0.6, 14), (1.1, 0), (s, 0)),
        "f1.x": k((0, 0), (0.46, 0), (0.58, 12), (1.0, 12), (1.2, 0), (s, 0)), "f1.y": k((0, 0), (0.46, 0), (0.52, 6), (0.58, 0), (1.0, 0), (1.1, 5), (1.2, 0), (s, 0)),
        "f2.x": k((0, 0), (0.44, 0), (0.57, 12), (1.04, 12), (1.24, 0), (s, 0)), "f2.y": k((0, 0), (0.44, 0), (0.5, 6), (0.57, 0), (1.04, 0), (1.14, 5), (1.24, 0), (s, 0)),
    }}


def hurt():
    s = 0.72
    k = lambda *p: keys(s, p)
    return {"seconds": s, "loop": False, "tracks": {
        "body.x": k((0, 0), (0.07, -9), (0.24, -6), (0.5, 1), (s, 0)), "body.y": k((0, 0), (0.08, -3), (0.2, 2), (0.4, 0), (s, 0)), "body.giro": k((0, 0), (0.07, -6), (0.24, 2), (0.46, 0), (s, 0)),
        # Gli occhi spariscono dentro di colpo e tornano fuori piano.
        "kf.lungo": k((0, 0), (0.07, -0.72), (0.34, -0.66), (0.56, 0.16), (s, 0)), "kn.lungo": k((0, 0), (0.08, -0.62), (0.38, -0.58), (0.6, 0.14), (s, 0)),
        "ef.y": k((0, 0), (0.07, -9), (0.34, -8), (0.54, 0), (s, 0)), "en.y": k((0, 0), (0.08, -10), (0.38, -9), (0.58, 0), (s, 0)),
        "kf.giro": k((0, 0), (0.07, -16), (0.3, -8), (0.55, 5), (s, 0)), "kn.giro": k((0, 0), (0.07, -14), (0.3, -8), (0.58, 5), (s, 0)),
        "lid_far.lungo": k((0, 0), (0.05, 1), (0.42, 1), (0.54, 0), (s, 0)), "lid_near.lungo": k((0, 0), (0.05, 1), (0.46, 1), (0.6, 0), (s, 0)),
        "shell.giro": k((0, 0), (0.08, -13), (0.22, 8), (0.36, -4), (0.5, 2), (s, 0)), "coil.giro": k((0, 0), (0.09, -16), (0.24, 10), (0.4, -5), (s, 0)),
        "coil.lungo": k((0, 0), (0.06, -0.09), (0.16, 0.06), (0.28, -0.03), (0.4, 0), (s, 0)), "coil.largo": k((0, 0), (0.06, 0.07), (0.16, -0.05), (0.28, 0.02), (0.4, 0), (s, 0)),
        "leaf.giro": k((0, 0), (0.08, -7), (0.22, 5), (0.4, -2), (s, 0)), "tip.giro": k((0, 0), (0.1, 22), (0.26, -14), (0.42, 6), (s, 0)), "back.giro": k((0, 0), (0.1, -16), (0.26, 10), (0.42, -4), (s, 0)),
        "s1.x": k((0, 0), (0.08, -7), (0.3, -3), (0.5, 0), (s, 0)), "s4.x": k((0, 0), (0.08, 5), (0.3, 2), (0.5, 0), (s, 0)), "s5.giro": k((0, 0), (0.1, 18), (0.28, -8), (0.45, 0), (s, 0)),
        "f1.y": k((0, 0), (0.07, 6), (0.18, 0), (s, 0)), "f1.x": k((0, 0), (0.07, -3), (0.18, -6), (0.4, -6), (0.55, 0), (s, 0)),
    }}


def clips():
    return {"fermo": idle(), "striscia": crawl(), "guscio": slam(), "colpito": hurt()}
