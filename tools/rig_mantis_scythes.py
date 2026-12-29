"""Bruco di ferro, stadio 3: l'arma che si e' appena svegliata. Sta fermo, davvero fermo: si muove solo la testa, a scatti, come le
mantidi. Le due falci gli pesano: le porta basse e le strascica. Poi in un lampo fanno un arco enorme e lui ci va dietro. La lontana
cala dall'alto, la vicina miete da sotto in su. Prima di ogni balzo le elitre si aprono con uno scatto e sotto l'ala trema.

Falci e corazza sono ferro: non si piegano, girano solo alle giunture. Si scrive cosi':
  near, far = i momenti di un braccio: (secondi, (spalla, avambraccio, lama)), cioe' da che parte punta ogni pezzo NEL MONDO, in gradi:
  0 = indietro (a destra), 90 = in su, 180 = verso il muso, -90 o 270 = in giu'. Il corpo si inclina e la lama resta dove deve.
  lean = tutto il corpo (+ = in avanti), bust = il petto sulla vita, gaze = la testa nel mondo; jaws = mandibole (+ = aperte);
  open, shut = elitre spalancate o chiuse sulla schiena (0-1); buzz = quanto trema l'ala (gradi); lid = le palpebre;
  front, back = quanto le zampe seguono il corpo; tumble = girano con lui; fn_x, hn_y... = i piedi; stick, above = come in touch."""

import numpy as np

from rig_ant import reach, soft, touch, turned
from rig_four import TAU, WHEN, curve
from rig_moves import paw, wave

ROLES = {"hit": "miete", "leap": "ghigliottina", "cast": "raffica", "call": "affila", "gallop": "galoppa"}
TIMES = {**WHEN, "miete": WHEN["morde"], "ghigliottina": WHEN["piomba"], "raffica": WHEN["soffia"], "affila": WHEN["chiama"]}
NEAR, FAR = ("up", "fo", "bl"), ("upf", "fof", "blf")
N, F = (-17.8, -52.1, -86.4), (186.2, 243.4, 237.9)       # da che parte puntano da fermo
OPEN = {"el_far": (30.0, 72.0), "el_near": (-17.0, 50.0), "wing": (-6.0, 47.0)}      # spalancate, chiuse
FEET = ("fn", "hn")


def arm(keys, rest):
    """I tre fili di un braccio, dai momenti."""
    if keys is None:
        keys = [(0.0, rest)]
    return [" ".join(f"{t:g}:{pose[k] - rest[k]:.2f}" for t, pose in keys) if len(keys) > 1 else keys[0][1][k] - rest[k] for k in range(3)]


def act(body, s, beats=None, loop=False, near=None, far=None, stick=None, above=None, last=None, **how):
    shell, hull, blades, legs = body
    c = lambda name, rest=0.0: curve(s, how.pop(name, rest), loop)
    n = len(curve(s, 0.0, loop))
    at = np.linspace(0.0, s, n, endpoint=not loop)
    t = {"body.x": c("x"), "body.y": c("y"), "body.giro": c("lean")}
    lean = t["body.giro"]
    t["chest.giro"] = c("bust")
    chest = lean + t["chest.giro"]
    t["head.giro"] = 48.0 * np.tanh((c("gaze") - chest) / 48.0)
    wide = c("jaws")
    t["jaw_near.giro"], t["jaw_far.giro"] = wide, -0.8 * wide
    out, shut = np.clip(c("open"), 0, 1.3), np.clip(c("shut"), 0, 1.2)
    for bone, (a, b) in OPEN.items():
        t[f"{bone}.giro"] = a * out - b * shut
    beatings = max(round(s * float(how.pop("beatings", 11.0))), 1) / s
    t["wing.giro"] = t["wing.giro"] + c("buzz") * np.sin(TAU * beatings * at)
    for bones, keys, rest in ((NEAR, near, N), (FAR, far, F)):
        before = chest
        for bone, text in zip(bones, arm(keys, rest)):
            now = curve(s, text, loop)
            t[f"{bone}.giro"] = now - before
            before = now
    lid = c("lid")
    for bone in ("lid_near", "lid_far"):
        t[f"{bone}.lungo"] = np.clip(lid + c(bone), 0, 1)
    front, back, tumble = c("front"), c("back"), c("tumble")
    px, py = shell.at["body"]
    for foot, share in zip(FEET, (front, back)):
        spots = []
        for bone in (f"{foot}1", f"{foot}3"):
            dx, dy = shell.at[bone] - (px, py)
            gx, gy = turned(dx, dy, lean)
            spots.append((-(gx - dx), gy - dy))
        dx, dy = (a + tumble * (b - a) for a, b in zip(*spots))
        t[f"{foot}.x"] = share * (dx + t["body.x"]) + c(f"{foot}_x")
        t[f"{foot}.y"] = np.maximum(share * (dy + t["body.y"]) + c(f"{foot}_y"), 0.0)
        t[f"{foot}.giro"] = share * tumble * lean + c(f"{foot}_g")
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        t[f"{bone}.{channel}"] = t.get(f"{bone}.{channel}", 0.0) + curve(s, how.pop(name), loop)
    clip = {"seconds": s, "loop": loop, "tracks": t, "carried": {"fn": front, "hn": back}}
    if beats is not None:
        clip["beats"] = beats
    touch(shell, clip, hull, stick, floor=3.0, above=None if above is None else curve(s, above, loop))
    reach(shell, clip, legs)
    skim(shell, clip, blades)
    return clip


def skim(shell, clip, blades, floor=2.0):
    """Le lame strisciano per terra e non ci entrano: girano al polso quanto basta, dalla parte dove sta gia' la punta."""
    t = clip["tracks"]
    n = len(t["body.y"])
    for bone, points in blades.items():
        base, fix = np.asarray(t[f"{bone}.giro"], float), np.zeros(n)
        done = shell.pose(clip)
        tip, _ = shell.where(done, bone, points[0])
        side = np.where(tip >= done[bone][0], 1.0, -1.0)
        for _ in range(120):
            t[f"{bone}.giro"] = base + side * fix
            done = shell.pose(clip)
            bad = np.min([shell.where(done, bone, p)[1] for p in points], axis=0) < floor
            if not bad.any():
                break
            fix = np.where(bad, fix + 1.0, fix)
        wide = side * fix
        around = lambda k: np.roll(wide, k) if clip["loop"] else np.pad(wide, 2, "edge")[2 + k:2 + k + n]
        near = np.stack([around(k) for k in (-1, 0, 1)])
        wide = np.where(np.abs(near).max(0) > 0, np.take_along_axis(near, np.abs(near).argmax(0)[None], 0)[0], 0.0)
        t[f"{bone}.giro"] = base + soft(wide, 0.8, clip["loop"])


HIGH_N, HIGH_F = (96, 108, 72), (104, 98, 78)
FOLD_N, FOLD_F = (18, 98, -62), (172, 112, 246)          # da mantide: gli avambracci in su e le lame ripiegate
CROSS_N, CROSS_F = (192, 138, 134), (180, 122, 74)       # incrociate davanti al muso


def clips(shell, hull, blades, bones):
    legs = [(f"{f}1", f"{f}2", f"{f}3") for f in FEET]
    body = (shell, hull, blades, legs)
    made = {}

    def do(title, s=None, **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(body, s or seconds, beats, **how)

    def steps(title, s, starts, ground, stride, high, curl, late=0.8, ahead=0.0, **how):
        for foot, start in zip(FEET, starts):
            for what, values in paw(s, start, ground, stride, high, curl, late).items():
                name = {"x": "x", "y": "y", "giro": "g"}[what]
                how[f"{foot}_{name}"] = np.asarray(values, float)
        do(title, s, loop=True, **how)
        if ahead:
            for foot in FEET:
                made[title]["tracks"][f"{foot}.x"] = made[title]["tracks"][f"{foot}.x"] + ahead
        made[title]["stride"] = stride / ground

    n, f = lambda *k: list(k), lambda *k: list(k)
    # Fermo: una statua. Solo la testa, a scatti: di la', di qua. Una volta la punta della falce batte per terra, tic tic.
    do("fermo", 5.6, loop=True, y=wave(0.7, 0.0, 2), bust=wave(0.6, 0.2, 2), gaze="0:0 .9:0 .96:15 1.8:15 1.85:5 2.5:5 2.56:-13 3.5:-13 3.57:0 5.6:0", lid="1.76:0 1.81:1 1.9:0 3.48:0 3.53:1 3.62:0",
       jaws="2.62:0 2.7:12 2.76:-5 2.84:10 2.92:0", near=n((0, N), (4.0, N), (4.08, (-16, -48, -70)), (4.14, N), (4.26, N), (4.34, (-16, -48, -70)), (4.4, N), (5.6, N)), far=f((0, F), (0.9, F), (1.0, (187, 246, 243)), (2.5, (187, 246, 243)), (2.62, F), (5.6, F)),
       open="4.6:0 4.68:.3 5.0:.3 5.1:0", buzz="4.66:0 4.72:8 4.98:8 5.06:0")
    # Cammina: pesante. Un passo, e le falci lo seguono strisciando; la testa resta ferma dov'e' mentre tutto il resto dondola.
    steps("cammina", 0.96, (0.0, 0.5), 0.62, 30.0, 11.0, 12.0, y=wave(2.4, 0.4, 2, -4.0), lean=wave(3.0, 0.1, 1, 8.0), bust=wave(3.0, 0.3, 1, 3.0), gaze=3.0, jaws=wave(3.0, 0.2, 2), up_giro=wave(9.0, 0.05, 1, 4.0), fo_giro=wave(5.0, 0.15, 1, 8.0), bl_giro=wave(6.0, 0.3, 1, 12.0),
          upf_giro=wave(8.0, 0.55, 1, 4.0), fof_giro=wave(4.0, 0.65, 1), blf_giro=wave(6.0, 0.8, 1, -4.0), open=wave(0.12, 0.5, 2, 0.12))
    # Corre: basso, chiuso, elitre serrate; le lame tutte e due indietro, una bassa e una sopra la schiena.
    steps("corre", 0.5, (0.0, 0.5), 0.42, 40.0, 10.0, 16.0, y=wave(3.4, 0.42, 2, -5.0), lean=wave(3.0, 0.2, 2, 24.0), bust=wave(3.0, 0.4, 1, 8.0), gaze=wave(2.0, 0.3, 2, 14.0), shut=wave(0.05, 0.3, 2, 0.9),
          near=[(0, (4, -12, -36)), (0.25, (-12, -26, -52)), (0.5, (4, -12, -36))], far=[(0, (128, 104, 68)), (0.25, (120, 94, 56)), (0.5, (128, 104, 68))])
    # Galoppa: a baionetta. L'ala lo tiene sollevato, tocca terra solo per spingersi, e la falce lontana e' una lancia puntata davanti.
    steps("galoppa", 0.32, (0.0, 0.14), 0.26, 44.0, 24.0, 40.0, y=wave(7.0, 0.42, 1, 6.0), lean=wave(5.0, 0.3, 1, 30.0), bust=6.0, gaze=wave(3.0, 0.4, 1, 20.0), jaws=14.0, open=wave(0.15, 0.4, 1, 0.8), buzz=16.0, beatings=12.5,
          near=[(0, (22, 12, 4)), (0.16, (8, -4, -14)), (0.32, (22, 12, 4))], far=[(0, (188, 194, 186)), (0.16, (182, 186, 180)), (0.32, (188, 194, 186))])
    # Miete: la falce vicina va indietro bassa, lui ci si avvita sopra; poi passa radente e sale davanti, un arco intero, e se lo trascina.
    do("miete", x=".12:4 .34:-17 .46:20 .56:27 .74:23 1.04:0", y=".12:-4 .34:-16 .42:-2 .47:-8 .58:-17 .74:-14 .92:-5 1.05:0", lean=".12:4 .34:-12 .46:17 .56:22 .74:18 1.05:0", bust=".34:-15 .46:12 .56:19 .74:15 1.0:0", gaze=".34:8 .46:0 .58:2 .74:2 1.0:0", jaws=".3:-6 .44:24 .6:20 .8:0",
       open=".3:0 .4:.7 .52:.5 .8:0", lid=".3:0 .36:.5 .44:0", front=".3:0 .38:.6 .44:0", fn_x=".3:0 .45:22 .8:22 .95:0", fn_y=".8:0 .87:8 .95:0",
       near=n((0, N), (0.14, (-20, -60, -92)), (0.34, (20, 12, -20)), (0.4, (-70, -120, -16)), (0.43, (-104, -172, -70)), (0.47, (-140, -168, -184)), (0.56, (-178, -212, -240)), (0.74, (-174, -206, -232)), (0.9, (-80, -110, -130)), (1.05, N)),
       far=f((0, F), (0.34, (196, 170, 214)), (0.46, (146, 122, 112)), (0.6, (140, 114, 100)), (0.76, (146, 120, 108)), (0.9, (176, 190, 180)), (1.05, F)))
    # Ghigliottina: elitre, tac; salta con le due falci dietro la testa e le cala insieme. Restano piantate: tira, non vengono, tira, e se le riporta su.
    do("ghigliottina", x=".3:-6 .5:8 .68:20 1.18:16 1.38:0", y=".12:-8 .3:-26 .38:14 .52:66 .6:56 .68:-20 .78:-15 .86:-21 .93:-13 .99:-20 1.08:2 1.2:-6 1.36:0", lean=".3:14 .42:-10 .54:-14 .68:24 .86:28 .93:16 .99:26 1.08:-10 1.24:4 1.38:0", bust=".3:8 .52:-14 .68:18 .86:20 .93:10 .99:18 1.08:-10 1.3:0",
       gaze=".3:4 .5:20 .68:10 .86:16 .93:-8 .99:14 1.08:-14 1.3:0", jaws=".4:0 .5:22 .66:-8 .8:0 .9:18 1.0:18 1.1:0", open=".16:0 .21:1 .62:1.1 .7:.2 1.02:0 1.08:.8 1.3:0", buzz=".2:0 .24:12 .62:16 .68:0", front=".32:0 .37:1 .62:1 .67:0", back=".32:0 .37:1 .62:1 .67:0", lid=".64:0 .68:1 .76:0",
       fn_x=".34:0 .5:-10 .64:16 1.1:16 1.24:0", hn_x=".34:0 .5:-14 .64:12 1.14:12 1.28:0", fn_y=".1:0 1.1:0 1.17:8 1.24:0", hn_y=".1:0 1.14:0 1.21:7 1.28:0", fn_g=".34:0 .5:26 .64:0", hn_g=".34:0 .5:22 .64:0",
       near=n((0, N), (0.3, (-12, -30, -74)), (0.42, (60, 78, 40)), (0.56, HIGH_N), (0.62, (140, 150, 150)), (0.68, (198, 214, 252)), (0.86, (200, 216, 254)), (0.93, (188, 206, 250)), (0.99, (198, 214, 252)), (1.08, (120, 128, 118)), (1.22, (30, 12, -30)), (1.38, N)),
       far=f((0, F), (0.3, (192, 250, 262)), (0.42, (150, 136, 120)), (0.56, HIGH_F), (0.62, (142, 146, 150)), (0.68, (188, 216, 250)), (0.86, (190, 218, 252)), (0.93, (178, 206, 246)), (0.99, (188, 216, 250)), (1.08, (150, 130, 120)), (1.22, (170, 200, 190)), (1.38, F)))
    # Raffica: si serra tutto, un pugno di ferro; poi si apre in un colpo solo, elitre, lame, mandibole, e l'ala batte forte il vento in avanti.
    do("raffica", x=".24:-9 .34:8 .56:11 .8:0", y=".1:-4 .24:-20 .34:4 .5:2 .62:-6 .8:0", lean=".24:-6 .34:14 .56:17 .8:0", bust=".24:12 .34:-10 .56:-8 .8:0", gaze=".24:22 .34:-8 .56:-6 .8:0", jaws=".2:-8 .3:-8 .34:34 .56:30 .7:0", lid=".12:0 .2:1 .3:1 .33:0 .6:0 .66:1 .74:0",
       shut=".1:0 .2:1 .29:1 .33:0", open=".3:0 .345:1.3 .58:1.2 .75:0", buzz=".32:0 .35:40 .56:34 .66:0", beatings=8.7, fn_x=".26:0 .34:16 .74:16 .88:0", fn_y=".26:0 .3:6 .34:0 .74:0 .81:7 .88:0", hn_x=".26:0 .34:-8 .78:-8 .92:0", hn_y=".78:0 .85:6 .92:0",
       near=n((0, N), (0.24, (210, 168, 262)), (0.3, (160, 130, 130)), (0.35, (22, 40, 24)), (0.56, (16, 32, 14)), (0.7, (0, 0, -30)), (0.92, N)), far=f((0, F), (0.24, (196, 118, 250)), (0.35, (164, 150, 158)), (0.56, (168, 156, 166)), (0.7, (180, 200, 200)), (0.92, F)))
    # Posa: il cancello. Le falci salgono e si piantano a croce davanti a lui, e lui ci sparisce dietro.
    do("posa", x=".22:4 .34:-8 .7:-8 .92:0", y=".22:7 .34:-17 .42:-13 .7:-15 .92:0", lean=".22:-8 .34:6 .42:4 .7:5 .92:0", bust=".22:-10 .34:8 .7:7 .92:0", gaze=".22:-12 .34:26 .7:24 .84:0", shut=".24:0 .33:1 .7:1 .84:0", lid=".28:0 .34:.7 .66:.7 .74:0", jaws=".2:14 .34:-6 .7:-6 .84:0",
       fn_x=".22:0 .34:10 .74:10 .86:0", fn_y=".22:0 .28:7 .34:0 .74:0 .8:6 .86:0", near=n((0, N), (0.14, (40, 60, 30)), (0.23, (120, 130, 130)), (0.34, (206, 178, 246)), (0.42, (206, 180, 250)), (0.7, (206, 180, 250)), (0.82, (150, 150, 150)), (0.94, (20, 10, -30)), (1.06, N)), far=f((0, F), (0.22, (150, 120, 128)), (0.34, (172, 146, 288)), (0.42, (174, 150, 284)), (0.7, (174, 150, 284)), (0.8, (172, 140, 250)), (0.88, (180, 190, 220)), (1.0, F)))
    # Affila: una lama ferma, l'altra ci scorre sopra: tre passate, e a ogni passata la testa si inclina a sentire il filo. Poi le stacca, tin.
    stroke = [(0.28, (222, 188, 150)), (0.4, (190, 172, 168)), (0.52, (224, 190, 148)), (0.64, (190, 172, 168)), (0.76, (226, 190, 146)), (0.84, (196, 172, 166))]
    do("affila", x=".2:-4 .86:-4 .94:6 1.1:4 1.26:0", y=".16:-7 .28:-3 .4:-8 .52:-3 .64:-8 .76:-3 .86:-10 .94:3 1.1:2 1.26:0", lean=".2:-6 .8:-5 .94:4 1.24:0", bust=".28:6 .4:-4 .52:7 .64:-4 .76:7 .86:-2 .94:-10 1.24:0", gaze=".22:16 .4:16 .42:-4 .62:-4 .65:18 .84:18 .92:-14 1.12:-14 1.24:0",
       jaws=".28:10 .4:-5 .52:10 .64:-5 .76:10 .86:-5 .94:22 1.1:0", open=".26:0 .3:.4 .38:0 .5:0 .54:.4 .62:0 .74:0 .78:.4 .86:0 .93:1 1.1:.9 1.24:0", buzz=".9:0 .94:14 1.1:12 1.2:0", lid=".36:0 .4:.6 .6:.6 .64:0",
       near=n((0, N), (0.16, (110, 140, 120)), *stroke, (0.94, (70, 60, 40)), (1.1, (60, 46, 24)), (1.28, N)), far=f((0, F), (0.18, (172, 140, 206)), (0.28, (170, 134, 214)), (0.52, (174, 138, 216)), (0.76, (172, 136, 216)), (0.94, (166, 140, 132)), (1.1, (170, 150, 142)), (1.28, F)))
    # Incita: la falce dritta al cielo come uno stendardo, ferma; poi cala e indica: la'. E le elitre si aprono come una bandiera.
    do("incita", x=".18:-6 .5:-6 .6:12 1.1:11 1.4:0", y=".1:-6 .2:5 .5:5 .6:-7 1.1:-5 1.4:0", lean=".2:-9 .5:-9 .6:14 1.1:12 1.4:0", bust=".2:-7 .5:-7 .6:9 1.1:8 1.4:0", gaze=".2:-16 .48:-16 .56:0 1.1:0 1.4:0", jaws=".52:0 .58:28 .76:26 .84:4 .9:24 1.08:20 1.2:0", open=".5:0 .57:1.1 1.1:1 1.3:0", buzz=".54:0 .6:12 1.08:12 1.2:0",
       fn_x=".5:0 .6:16 1.2:16 1.36:0", fn_y=".5:0 .55:9 .6:0 1.2:0 1.28:7 1.36:0", lid=".26:0 .3:1 .36:0", near=n((0, N), (0.2, (66, 84, 98)), (0.5, (66, 84, 98)), (0.6, (152, 166, 178)), (0.68, (150, 164, 174)), (1.1, (152, 166, 178)), (1.24, (90, 90, 70)), (1.44, N)),
       far=f((0, F), (0.2, (196, 250, 262)), (0.5, (196, 250, 262)), (0.62, (184, 214, 214)), (1.1, (184, 214, 214)), (1.4, F)))
    # Colpito: il colpo lo apre come una serratura forzata: braccia e testa volano indietro, scivola, pianta una falce e frena.
    do("colpito", 0.95, x=".05:-10 .15:-25 .34:-31 .5:-27 .9:0", y=".05:3 .15:4 .34:-22 .5:-18 .7:-7 .88:0", lean=".05:-14 .15:-26 .34:10 .5:14 .7:5 .88:0", bust=".05:-12 .15:-22 .32:8 .5:12 .75:0", gaze=".05:-34 .15:-52 .3:-10 .42:22 .56:24 .64:-6 .8:0", jaws=".05:26 .16:20 .34:-6 .5:0", lid=".03:1 .26:1 .36:.5 .5:.5 .56:0",
       open=".05:.9 .16:1.2 .3:.2 .5:0", el_near_giro=".05:14 .16:-10 .3:0", front=".04:0 .1:1 .2:1 .27:0", back=".06:0 .14:.7 .24:.7 .32:0", fn_x=".2:0 .3:-20 .62:-20 .76:0", fn_y=".62:0 .69:7 .76:0", hn_x=".2:0 .32:-28 .7:-28 .84:0", hn_y=".7:0 .77:7 .84:0", fn_g=".04:0 .12:-24 .26:0",
       near=n((0, N), (0.06, (20, 50, -10)), (0.16, (52, 92, 40)), (0.34, (-20, -46, -66)), (0.52, (-14, -40, -62)), (0.9, N)), far=f((0, F), (0.06, (168, 200, 180)), (0.16, (140, 128, 96)), (0.34, (196, 236, 230)), (0.52, (200, 252, 262)), (0.9, F)))
    # Schiva: si piega all'indietro finche' la schiena sfiora terra, appoggiato alla falce piantata dietro; il colpo gli passa sopra il naso.
    do("schiva", x=".05:3 .13:-10 .28:-12 .4:4 .54:0", y=".05:-4 .13:-21 .28:-24 .4:-4 .54:0", lean=".05:4 .13:-34 .28:-39 .42:8 .55:0", bust=".13:-14 .28:-17 .42:8 .55:0", gaze=".13:-66 .28:-74 .4:6 .55:0", shut=".04:0 .1:.35 .3:.35 .38:0", open=".38:0 .43:.6 .54:0", lid=".06:0 .1:.7 .26:.7 .34:0", fn_x=".06:0 .14:9 .34:9 .42:0",
       near=n((0, N), (0.12, (-46, -62, -72)), (0.28, (-52, -66, -70)), (0.42, (-8, -40, -80)), (0.55, N)), far=f((0, F), (0.13, (196, 216, 204)), (0.28, (198, 214, 196)), (0.42, (182, 240, 248)), (0.55, F)))
    # Torna indietro: plana sull'ala con le lame larghe, tocca, e le falci arrivano a terra dopo di lui.
    do("balza", y="0:24 .12:36 .26:26 .38:-6 .47:-23 .58:-5 .68:0", x="0:14 .2:10 .4:-6 .6:0", lean="0:10 .16:20 .3:2 .44:12 .6:0", bust="0:0 .2:6 .46:12 .62:0", gaze="0:4 .3:10 .46:18 .52:-6 .64:0", open="0:1.1 .32:1.2 .4:0", shut=".4:0 .44:.4 .52:0", buzz="0:18 .3:18 .38:0", front="0:1 .3:1 .38:0", back="0:1 .28:1 .37:0",
       fn_x="0:-8 .2:10 .4:6 .6:0", hn_x="0:-14 .2:-6 .4:-4 .6:0", fn_g="0:20 .24:10 .38:0", hn_g="0:26 .24:10 .37:0", lid=".4:0 .46:1 .54:0", jaws=".4:0 .46:14 .56:0", near=n((0, (24, 20, -8)), (0.16, (34, 36, 10)), (0.36, (6, -8, -40)), (0.47, (-28, -56, -72)), (0.54, (-12, -40, -66)), (0.68, N)),
       far=f((0, (170, 168, 176)), (0.16, (160, 150, 156)), (0.36, (174, 206, 206)), (0.47, (200, 248, 236)), (0.54, (186, 236, 230)), (0.68, F)))
    # Cade: le gambe cedono, si aggrappa alle falci piantate; trema; una lama scivola e lui va giu' in avanti, di pancia, con la faccia a terra: una falce davanti e una dietro.
    down_n, down_f = (-58, -34, -10), (190, 184, 180)
    do("cade", x=".12:-4 .34:4 .54:3 .7:-8 .84:-26 1.0:-24", y=".12:-6 .34:-26 .46:-22 .56:-27 .72:-29 .82:-34 .88:-29 .94:-34 1.0:-34", lean=[".12:-5 .34:13 .46:9 .56:13 .68:22 .78:39 .86:33 .93:37 1.0:36", ".38~.54:0:1.2:.03"], bust=".34:23 .46:16 .56:24 .68:30 .79:41 .87:34 .94:37 1.0:36", gaze=".12:-18 .34:20 .46:-2 .56:32 .7:34 .8:80 .88:60 .95:69 1.0:67",
       lid=".05:1 .14:.2 .34:.5 .46:.3 .56:.8 .66:1 1.0:1", jaws=".12:18 .34:0 .46:14 .6:4 .8:24 .9:10 1.0:12", open=".06:.8 .2:0 1.0:0", shut=".56:0 .68:.2 .82:1.05 .88:.8 .95:1 1.0:1", el_near_giro=".6:0 .84:-46 .9:-30 1.0:-42", el_far_giro=".6:0 .84:-20 .9:-8 1.0:-16", jaw_far_giro=".68:0 .8:52 1.0:52", wing_giro=".6:0 .84:-66 .9:-48 1.0:-62", tail_giro=".6:0 .82:-62 .9:-44 1.0:-54",
       front=".54:0 .72:1 1.0:1", back=".58:0 .76:1 1.0:1", fn_x=".56:0 .8:6 1.0:4", hn_x=".58:0 .8:-24 1.0:-26", hn_y=".58:0 .7:5 .8:0", hn_g=".58:0 .82:34 1.0:28", stick=".62:0 .78:1 1.0:1", above=".62:0 .8:2 .84:6 .89:2 1.0:2",
       near=n((0, N), (0.12, (0, -20, -60)), (0.34, (-40, -68, -88)), (0.46, (-34, -62, -88)), (0.56, (-40, -66, -84)), (0.68, (-44, -40, -40)), (0.8, (-50, -30, 6)), (0.87, (-62, -38, -4)), (1.0, down_n)), far=f((0, F), (0.12, (180, 210, 200)), (0.34, (196, 236, 258)), (0.46, (190, 230, 256)), (0.56, (198, 240, 254)), (0.7, (192, 214, 214)), (0.81, (188, 180, 168)), (0.9, (196, 188, 178)), (1.0, down_f)))
    # Si rialza: prima si apre un occhio; punta le falci, stacca la faccia da terra, resta appeso a tutte e due, e si drizza scrollando le elitre.
    do("si_rialza", 1.5, x="0:-24 .2:-24 .44:-14 .66:4 .9:2 1.1:0", y="0:-34 .2:-34 .34:-32 .44:-34 .66:-26 .78:-20 .86:-25 1.02:5 1.14:-3 1.26:0", lean="0:36 .2:36 .32:28 .42:34 .58:15 .66:13 .78:8 .86:13 1.02:-8 1.14:3 1.26:0", bust="0:36 .2:36 .32:30 .42:36 .58:20 .66:23 .78:16 .86:24 1.02:-10 1.16:0", gaze="0:67 .16:67 .24:58 .32:40 .42:66 .56:24 .66:26 .78:4 .86:24 1.02:-18 1.12:8 1.18:0",
       lid="0:1 .12:1 .2:.4 .32:.5 .4:1 .5:.4 .66:.8 .8:.4 .94:0", jaws="0:12 .2:12 .3:22 .5:4 .66:12 .9:0 1.02:24 1.2:0", open="0:0 .96:0 1.02:1.2 1.1:.2 1.16:.9 1.24:0", shut="0:1 .3:1 .6:.2 .7:0", buzz=".98:0 1.02:16 1.2:12 1.28:0", el_near_giro="0:-42 .28:-42 .56:0", el_far_giro="0:-16 .28:-16 .56:0", jaw_far_giro="0:52 .24:52 .4:20 .56:0", wing_giro="0:-62 .28:-62 .56:0", tail_giro="0:-54 .28:-54 .52:0",
       front="0:1 .3:1 .52:0", back="0:1 .3:1 .54:0", fn_x="0:4 .3:4 .5:0", hn_x="0:-26 .3:-26 .52:0", hn_y="0:0 .3:0 .42:8 .52:0", hn_g="0:28 .28:28 .5:0", stick="0:1 .44:1 .6:0", above="0:2 .24:2 .32:6 .42:2 .6:0",
       near=n((0, down_n), (0.2, down_n), (0.32, (-54, -62, -46)), (0.42, (-56, -52, -28)), (0.58, (-44, -70, -80)), (0.66, (-40, -68, -88)), (0.86, (-40, -68, -88)), (1.02, (0, -20, -60)), (1.14, (-22, -58, -90)), (1.26, N)), far=f((0, down_f), (0.2, down_f), (0.32, (196, 206, 212)), (0.42, (194, 196, 194)), (0.58, (190, 226, 244)), (0.66, (196, 236, 258)), (0.86, (196, 236, 258)), (1.02, (176, 210, 200)), (1.16, (190, 248, 242)), (1.28, F)))
    # Stanco: le falci sono diventate stampelle. Ci pende in mezzo, una scivola via piano, lui se ne accorge tardi e la riporta sotto.
    tired_n, tired_f = (-22, -66, -62), (190, 236, 236)
    do("stanco", 4.0, loop=True, y="0:-14 .9:-17 1.7:-20 2.4:-27 2.6:-25 2.85:-8 3.2:-15 4.0:-14", x="0:2 1.7:3 2.4:-6 2.85:3 4.0:2", lean="0:9 1.7:12 2.4:7 2.6:8 2.85:4 3.2:10 4.0:9", bust=["0:19 1.7:26 2.4:28 2.85:8 3.2:20 4.0:19", wave(1.6, 0.0, 3)], gaze="0:28 1.0:36 1.7:44 2.4:48 2.55:48 2.8:-6 3.1:4 3.5:24 4.0:28", lid="0:.6 1.0:.7 1.7:1 2.45:1 2.6:0 3.0:.1 3.4:.5 4.0:.6",
       jaws=["0:6 1.7:14 2.6:14 2.8:0 4.0:6", wave(3.0, 0.1, 3)], shut="0:.62 1.7:.78 2.5:.84 2.75:.2 3.1:.5 4.0:.62", near=n((0, tired_n), (1.4, tired_n), (2.4, (-2, -14, -28)), (2.6, (-4, -16, -30)), (2.85, (-14, -56, -76)), (3.1, tired_n), (4.0, tired_n)), far=f((0, tired_f), (1.7, (194, 240, 232)), (2.4, (198, 246, 222)), (2.85, (184, 230, 240)), (3.2, tired_f), (4.0, tired_f)))
    # Impaurito: si chiude dietro le lame incrociate davanti al muso, che tremano e tintinnano; ogni tanto le scosta di un dito e guarda.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 18 * np.asarray(p) + late)
    peek = [(0, CROSS_N), (0.8, CROSS_N), (0.92, (184, 128, 122)), (1.2, (184, 128, 122)), (1.3, CROSS_N), (1.6, CROSS_N)]
    do("teme", 1.6, loop=True, x=["0:-10 .8:-10 .94:-7 1.2:-7 1.32:-12 1.6:-10", shake(0.8)], y=["0:-29 .8:-29 .94:-23 1.2:-23 1.32:-31 1.6:-29", shake(0.5, 1.0)], lean=-8.0, bust=[15.0, shake(0.8, 2.0)], gaze="0:24 .8:24 .92:2 1.2:2 1.3:28 1.6:24", lid="0:.3 .46:.3 .52:1 .6:.3 .82:.3 .88:0 1.2:0 1.27:1 1.35:.3 1.6:.3", shut=1.05, jaws=shake(4.0), fn_x=-8.0, hn_x=6.0,
       near=peek, far=[(0, CROSS_F), (0.8, CROSS_F), (0.92, (176, 116, 66)), (1.2, (176, 116, 66)), (1.3, CROSS_F), (1.6, CROSS_F)], bl_giro=shake(1.8), blf_giro=shake(1.8, 2.0))
    # Pronto: da mantide. Avambracci in su, lame ripiegate, e dondola piano come una foglia; la testa invece e' inchiodata sul bersaglio.
    do("pronto", 1.6, loop=True, x=wave(6.0, 0.0, 1, 1.0), y=wave(1.5, 0.25, 2, -11.0), lean=wave(4.0, 0.0, 1, 4.0), bust=wave(3.0, 0.1, 1, -5.0), gaze=2.0, jaws=lambda p: 10.0 + 5.0 * np.sin(TAU * 8 * np.asarray(p)) * (np.sin(TAU * np.asarray(p)) > 0), open=0.35, buzz=5.0, fn_x=10.0, hn_x=-6.0,
       near=[(0, FOLD_N), (0.8, (24, 104, -56)), (1.6, FOLD_N)], far=[(0, FOLD_F), (0.8, (168, 108, 240)), (1.6, FOLD_F)], bl_giro=wave(2.0, 0.0, 8), blf_giro=wave(2.0, 0.3, 8))
    # Contento: un saltello e la falce vicina fa un giro intero attorno al polso, come un coltello fra le dita. Ripresa.
    do("esulta", y=".08:-12 .12:0 .25:20 .38:4 .46:-9 .58:0", x=".25:4 .5:0", lean=".08:8 .25:-8 .46:6 .6:0", bust=".08:4 .25:-8 .46:6 .6:0", gaze=".08:6 .2:-14 .46:-6 .6:0", jaws=".1:0 .18:24 .4:20 .5:0", open=".06:0 .11:1.1 .38:1 .5:0", buzz=".1:0 .14:14 .38:14 .44:0", front=".1:0 .13:1 .36:1 .41:0", back=".1:0 .13:1 .36:1 .41:0", fn_g=".1:0 .24:18 .4:0", hn_g=".1:0 .24:18 .4:0", lid=".12:0 .17:1 .38:1 .46:0",
       near=n((0, N), (0.08, (-20, -40, -100)), (0.2, (24, 40, 20)), (0.36, (28, 44, 170)), (0.48, (0, -20, 262)), (0.6, (-17.8, -52.1, 273.6))), far=f((0, F), (0.08, (192, 252, 250)), (0.24, (160, 170, 160)), (0.46, (190, 250, 246)), (0.62, F)))
    # Vinto: le falci si incrociano sopra la testa, CLANG, elitre spalancate; resta li' a farsi guardare; poi le cala una per parte e si inchina.
    do("trionfa", x=".12:2 .4:0 .9:3 1.08:0", y=".12:-15 .3:6 .4:8 .46:4 .74:6 .9:-14 1.08:0", lean=".12:8 .34:-9 .74:-9 .9:12 1.08:0", bust=".12:10 .34:-12 .74:-11 .9:12 1.08:0", gaze=".12:16 .34:-30 .6:-28 .74:-32 .88:12 1.06:0", jaws=".3:0 .4:30 .46:12 .54:32 .72:28 .84:0", lid=".08:0 .12:1 .22:0 .5:0 .54:1 .7:1 .76:0", open=".28:0 .38:1.3 .76:1.2 .92:0", buzz=".34:0 .4:18 .74:16 .84:0",
       near=n((0, N), (0.12, (-20, -56, -84)), (0.3, (62, 76, 80)), (0.38, (80, 92, 138)), (0.43, (78, 88, 128)), (0.5, (80, 92, 136)), (0.74, (80, 92, 136)), (0.84, (50, 40, 20)), (0.93, (-14, -34, -62)), (1.08, N)), far=f((0, F), (0.12, (192, 250, 252)), (0.3, (126, 120, 96)), (0.38, (110, 106, 48)), (0.43, (112, 110, 58)), (0.5, (110, 106, 50)), (0.74, (110, 106, 50)), (0.84, (150, 150, 150)), (0.93, (192, 238, 226)), (1.08, F)))
    # Sussulta: le elitre scattano da sole, tac, le lame si alzano a meta'; gira la testa di colpo; niente. Richiude, tac.
    do("sussulta", x=".05:2 .1:-8 .3:-8 .5:0", y=".05:-3 .1:7 .16:-4 .3:-3 .5:0", lean=".1:-7 .3:-6 .5:0", bust=".1:-6 .3:-4 .48:0", gaze=".06:0 .1:-20 .24:-20 .27:18 .4:18 .44:0", open=".04:0 .08:1.2 .38:1 .42:0", buzz=".06:0 .1:20 .2:4 .36:4 .42:0", lid=".05:0 .08:1 .13:0 .25:0 .28:1 .32:0", jaws=".06:0 .1:20 .2:0", fn_y=".04:0 .08:9 .14:0", fn_x=".04:0 .12:-6 .36:-6 .46:0",
       near=n((0, N), (0.1, (8, -4, -36)), (0.2, (4, -14, -50)), (0.38, (4, -14, -50)), (0.56, N)), far=f((0, F), (0.1, (170, 190, 196)), (0.2, (174, 206, 206)), (0.38, (174, 206, 206)), (0.56, F)))
    return made
