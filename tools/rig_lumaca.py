"""Ricetta di Germolo, la lumaca-felce (stadio 1). Il corpo striscia a onda sui suoi
piedini a foglia, il guscio di felce dondola sulla base e gira su se' stesso, la foglia e gli
occhi sui gambi arrivano dopo. Si sforna con python3 tools/rig_bake.py lumaca."""

import numpy as np

import rig_snail
import rig_snail_eyes
from rig_core import RES, SIDE, Part, cut, grid, over, poly_mask, smooth_shape, step, wipe
from rig_moves import keys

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
    # Portano la striscia dell'occhio vicino al suo posto (UNLIT): gate, schiacciato, annulla lo scarto.
    ("gate", "en", (80, 129), (90, 129)),
    ("show_white", "gate", (102, 129), (102, 175)),
    ("show_ring", "gate", (102, 129), (102, 175)),
    ("lid_side", "gate", (102, 129), (102, 175)),
]
# Fra i due occhi il disegno ha un buchino, e il gioco ci accende il filo di luce viola: resterebbe attaccato
# all'occhio vicino anche quando si sposta. Questa striscia dell'occhio nel disegno sta SHIFT pixel piu' in dentro,
# dove luce non ce n'e', e i movimenti la riportano sul bordo.
UNLIT = [(50, 143), (71, 143), (71, 184), (50, 184)]
SHIFT = 22
ROLES = {**rig_snail.ROLES, "hit": "guscio"}
LEGS = []
MARKS = (48, 95, 145, 192)
LOOSE = [("kf", 0.5, 110.0, 8.0), ("ef", 0.6, 130.0, 9.0), ("kn", 0.4, 130.0, 9.0), ("en", 0.6, 120.0, 8.0),
         ("tip", 0.6, 90.0, 7.0), ("back", 0.5, 110.0, 8.0), ("s5", 0.6, 80.0, 7.0)]

EYE_FAR = [(1, 146), (1, 128), (8, 117), (20, 109), (40, 109), (50, 117), (56, 127), (55.3, 139), (55.3, 151), (50, 152), (47, 159), (28, 163), (18, 165), (6, 154)]
STALK_FAR = [(28, 162), (46, 158), (50, 170), (50, 186), (44, 188.5), (37, 188.5), (31, 182)]
EYE_NEAR = [(55.3, 151), (55.3, 139), (58, 131), (70, 122), (98, 121), (108, 130), (112, 142), (109, 150), (108.6, 160), (107, 163), (105.5, 167), (103.5, 171.5), (101.5, 174.5), (98, 177), (93, 180), (74, 180), (66.2, 176.5), (65.8, 172.5), (63, 169.8), (54.6, 169.8), (53.4, 151)]
STALK_NEAR = [(70, 179), (90, 179), (88, 190), (84, 198.5), (71, 198.5), (68.5, 186)]
# Dove la foglia finisce davanti al guscio: l'orlo di fuori della sua riga.
LEAF_EDGE = [(168.5, 201.5), (172, 199), (175, 196), (178, 193), (180.5, 188.5), (183, 186.5), (183, 180.5), (165, 180.5), (165, 177), (160, 176.5), (160, 171), (157.5, 167.5), (152, 164.5), (150.5, 160.5), (147, 157.5), (142, 155), (139.5, 152.5), (130, 150.5), (124, 146)]
SHELL = [(116, 116), (130, 100), (145, 74), (180, 62), (224, 66), (252, 92), (256, 130), (256, 186), (238, 186), (226, 203.5), (168, 203.5), *LEAF_EDGE, (118, 144)]
LEAVES = [(18, 180), (30, 179), (36, 189), (46, 189), (52, 172), (62, 168), (72, 178), (92, 178), (106, 164), (107, 143), *LEAF_EDGE[::-1],
          (163.5, 207.5), (160, 211.5), (155, 214), (152, 217), (145, 220), (137.5, 224.6), (100, 223.6), (80, 217), (60, 212), (42, 210), (20, 196)]
FEET = {"f1": [(26, 236), (26, 214), (36, 209), (46, 210), (60, 220), (62, 236)],
        "f2": [(88, 256), (90, 238), (100, 230), (112, 225), (134, 225), (140, 232), (140, 248), (130, 256)],
        "f3": [(172, 238), (174, 208), (198, 206), (206, 214), (214, 216), (214, 240)]}

# Ogni occhio: gambo, occhio, le loro forme, pupilla, palpebra (centro e raggi), grossezza del gambo.
EYES = (
    ("kf", "ef", STALK_FAR, EYE_FAR, "pf", [(16.5, 146.5), (16.5, 139), (22, 139), (22, 135), (26.5, 135), (26.5, 146.5)], "lid_far", (24, 138, 16.0, 20.5), 17.0),
    ("kn", "en", STALK_NEAR, EYE_NEAR, "pn", [(77.5, 157), (77.5, 150), (80, 146.5), (87.5, 146.5), (87.5, 154), (84, 157)], "lid_near", (80, 152, 22.5, 23.0), 17.0))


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
        # Dove il corpo lo copriva niente riga: spostandosi resterebbe un ciuffo nero sopra il piede.
        foot.reach(outlined=False)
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
    parts += rig_snail_eyes.eyes(src, BONES, BLOCK, INK, EYES, SKIN, TEAL_DARK, SKIN, SKIN_LIGHT, CREAM)
    inside = {part.name: part for part in parts}
    inside = (inside["en"].real[..., 3] > 0.5) | (inside["white_en"].real[..., 3] > 0.5)
    for name, of in (("show_white", "white_en"), ("lid_side", "lid_near"), ("show_ring", "en")):
        at = [part.name for part in parts].index(of)
        whole = parts[at].painted() if parts[at].real is None else over(parts[at].painted(), parts[at].real)
        side = new(name, [name]).reach(outlined=False, keeps=True)
        # Come fondo, non come disegno vero: li' in dentro i pixel sono gia' dell'occhio, e non deve portarglieli via.
        whole = whole.copy()
        whole[..., 3] *= (poly_mask(UNLIT) > 0.5) & inside
        side.under = np.roll(whole, SHIFT * RES, axis=1)
        parts.insert(at + 1, side)
    return parts


def whole_shell(src):
    """Il guscio intero: dove la foglia lo copre, ogni punto prende il colore di quello alla
    stessa distanza dal centro, specchiato oltre il bordo coperto. Le due meta' si mescolano a ciuffi."""
    real = cut(src, SHELL)
    x, y = grid()
    dx, dy = x - 187, y - 135
    far, angle = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx)) % 360
    first, last = 68.0, 196.0     # l'arco coperto, in gradi (in giu' e' 90)
    tuft = (np.sin(far * 0.9) + np.sin(far * 0.37 + 2.0)) * 9.0
    side = angle + tuft < 150.0     # dove il guscio vero passa dallo scuro al chiaro
    there = np.radians(np.where(side, 2 * first - angle, 2 * last - angle))
    px = np.clip(((187 + far * np.cos(there)) * RES).astype(int), 0, SIDE - 1)
    py = np.clip(((135 + far * np.sin(there)) * RES).astype(int), 0, SIDE - 1)
    out = real[py, px]
    out[..., 3] *= (angle > first - 6) & (angle < last + 6)
    return out


def weigh(part, w):
    x, y = w.x, w.y
    if part.name == "slab":
        end = step(206, 220, x)
        rig_snail.slab_weights(w, MARKS, 1 - end)
        w.add("s5", end)
    elif part.name in FEET:
        top = {"f1": (208, 220), "f2": (222, 236), "f3": (206, 222)}[part.name]
        down = step(*top, y)
        w.add(part.name, down)
        rig_snail.slab_weights(w, MARKS, 1 - down)
    elif part.name == "shell":
        w.put("coil", np.ones(len(x)))
    elif part.name == "leaf":
        tip, back = step(66, 34, x) * 0.9, step(128, 168, x) * 0.9
        w.put("tip", tip).put("back", back).put("leaf", 1 - tip - back)
    else:
        w.chain(part.bones, 2.0)


def plant(whip, curl, open_):
    """Il guscio: dondola sulla base, gira su se' stesso e si gonfia."""
    late = rig_snail.late
    return {"shell.giro": 0.62 * whip, "shell.x": 0.26 * whip, "shell.y": 0.07 * np.abs(whip), "coil.giro": 1.6 * curl, "coil.lungo": 0.10 * open_, "coil.largo": 0.08 * open_,
            "tip.giro": late(0.30 * whip, 0.05) + 5.0 * open_, "back.giro": late(-0.22 * whip, 0.05)}


SNAIL = rig_snail.Snail(plant, wilt=(-13.0, -14.0, -0.9))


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


def clips():
    made = rig_snail.clips(SNAIL, slam())
    made["guscio"] = made.pop("frusta")
    for title in ("piomba", "balza"):
        rig_snail_eyes.tread(made[title], BONES, MARKS)
    rig_snail_eyes.narrow(made, BONES, EYES)
    for clip in made.values():
        t = clip["tracks"]
        always = np.ones(len(t["lid_near.largo"]))
        t["gate.largo"], t["show_white.lungo"], t["show_ring.lungo"] = -0.999 * always, always, always
        t["lid_side.lungo"], t["lid_side.largo"] = np.asarray(t.get("lid_near.lungo", 0.0 * always)), t["lid_near.largo"]
    return made
