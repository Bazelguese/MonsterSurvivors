"""Bruco di ferro, stadio 2: la crisalide non si muove. Pesa, sta ritta su una punta sola, e proprio per questo tutto quello che fa si
sente: le piastre si aprono di un dito e tornano a posto con uno scatto, l'occhio gira da solo, le vene portano un battito dall'alto in
basso, e dentro qualcuno spinge. Colpisce lasciandosi cadere come un batacchio, vola come un dardo, gira sulla punta come una trottola.

Le ossa: body (la punta, dove poggia), k4-k1 le giunture dal basso in alto, p4 p3 p2 hood le piastre, face, front, horn, gl il riflesso
dell'occhio. Le vene: show_on_* accese, show_off_* spente (h il collare del corno, a b c il cappuccio, d e f le piastre in giu').
Si scrive cosi':
  lean = si inclina tutta sulla punta (+ = verso il muso); bend = si piega alle giunture; open = le piastre si allontanano e si alzano (0-1);
  o1-o4 = una giuntura sola (cappuccio, seconda, terza, quarta); f1-f4 = una piastra che si alza come una squama (gradi);
  turn = quanto ha girato su se stessa (giri); look, look_v = lo sguardo; lid = la saracinesca (0-1); far = quella dell'occhio piccolo;
  beat = i momenti in cui parte un battito di luce; dead = le vene si spengono dall'alto (0-1); stick = 1: sta appoggiata."""

import numpy as np

from rig_ant import touch, turned
from rig_four import TAU, WHEN, curve
from rig_moves import paw, wave

JOINTS = {"k4": 0.8, "k3": 1.0, "k2": 1.1, "k1": 1.3}
PLATES = {"p4": "f4", "p3": "f3", "p2": "f2", "hood": "f1"}
LATE = {"h": 0.0, "a": 0.05, "b": 0.09, "c": 0.15, "d": 0.24, "e": 0.33, "f": 0.42, "g": 0.5}      # il battito scende
FADE = {key: k / 6.0 for k, key in enumerate("habcdefg")}
TIMES = {**WHEN, "rintocco": WHEN["morde"], "dardo": WHEN["piomba"], "trottola": WHEN["soffia"]}


def act(shell, hull, s, beats=None, loop=False, beat=(), long=0.13, dead=None, stick=None, above=None, **how):
    c = lambda name, rest=0.0: curve(s, how.pop(name, rest), loop)
    n = len(curve(s, 0.0, loop))
    at = np.linspace(0.0, s, n, endpoint=not loop)
    t = {}
    lean, bend, wide = c("lean"), c("bend"), c("open")
    t["body.giro"], t["body.x"], t["body.y"] = lean, c("x"), c("y")
    total = lean.copy()
    apart = {bone: c(f"o{bone[1]}") for bone in JOINTS}
    for bone, share in JOINTS.items():
        gone, t[f"{bone}.y"] = turned(c(f"{bone}_x"), 5.0 * share * wide + apart[bone], total)      # si allontanano lungo il loro asse
        t[f"{bone}.x"] = -gone
        t[f"{bone}.giro"] = 0.25 * bend
        total = total + 0.25 * bend
    for plate, name in PLATES.items():
        t[f"{plate}.giro"] = 7.0 * wide * {"p4": 0.8, "p3": 1.0, "p2": 1.0, "hood": -0.3}[plate] + c(name)
    t["horn.giro"], t["face.giro"] = c("horn"), c("face")
    for bone, x, y in (("face", c("face_x") + 2.0 * wide, c("face_v")), ("front", c("front") + 3.0 * wide, c("front_v"))):
        gone, t[f"{bone}.y"] = turned(-x, y, total)
        t[f"{bone}.x"] = -gone
    # Lo sguardo: il riflesso scorre dentro il vetro e non ne esce mai.
    gx, gy = c("look") - 3.6, c("look_v") + 4.4
    keep = np.minimum(1.0, 7.4 / np.maximum(np.hypot(gx, gy), 1e-6))
    gone, t["gl.y"] = turned(-(gx * keep + 3.6), gy * keep - 4.4, total + t["face.giro"])
    t["gl.x"] = -gone
    shut = np.clip(c("lid"), 0, 1)
    t["lid_eye.lungo"], t["lid_low_eye.lungo"] = shut, np.clip((shut - 0.62) / 0.38, 0, 1)
    t["lid_eye.largo"] = np.sqrt(np.clip(1 - (1 - 1.24 * np.minimum(shut, 0.8)) ** 2, 0.02, 1)) - 1
    t["lid_far.lungo"] = np.clip(c("far"), 0, 1)
    gone_dark = curve(s, dead, loop) if dead is not None else np.zeros(n)
    for key, late in LATE.items():
        lit = np.zeros(n)
        for start in beat:
            since = at - start - late
            if loop:
                since = (since + s / 2) % s - s / 2
            lit = np.maximum(lit, np.clip(since / 0.035, 0, 1) * np.clip((long + 0.035 - since) / 0.035, 0, 1))
        dark = np.clip((gone_dark - FADE[key] * 0.86) / 0.1, 0, 1)
        t[f"show_off_{key}.lungo"] = dark
        if key != "g":
            t[f"show_on_{key}.lungo"] = lit * (dark < 0.5)
    for k in range(5):
        t[f"lid_b{k}.via"] = np.ones(n)      # il dorso non c'e', finche' non si gira
    turn = how.pop("turn", None)
    for name in list(how):
        bone, _, channel = name.rpartition("_")
        t[f"{bone}.{channel}"] = t.get(f"{bone}.{channel}", 0.0) + curve(s, how.pop(name), loop)
    clip = {"seconds": s, "loop": loop, "tracks": t}
    if beats is not None:
        clip["beats"] = beats
    touch(shell, clip, hull, stick, floor=3.0, above=None if above is None else curve(s, above, loop))
    if turn is not None:
        spun(clip, shell, curve(s, turn, loop))
    return clip


def spun(clip, shell, turns):
    """Gira su se stessa: si stringe, e quando e' piu' stretta cambia faccia (il dorso al posto del davanti). Mai piatta: e' tonda."""
    t = clip["tracks"]
    side = np.cos(TAU * turns)
    size = 0.42 + 0.58 * np.abs(side)
    behind = side < 0
    zero = np.zeros(len(size))
    near = np.convolve(behind.astype(float), np.ones(7), "same") > 0.5      # il dorso e' pronto un attimo prima e un attimo dopo
    of = lambda name: np.asarray(t.get(name, zero), float)
    for name in [k for k in t if k.startswith("show")]:
        t[name] = of(name) * (np.abs(size - 1.0) < 0.04)      # mentre gira le luci stanno spente
    for bone, *_ in shell.bones:
        if bone.startswith("lid_b"):
            for channel in ("x", "y", "giro") if bone != "lid_b0" else ():
                t[f"{bone}.{channel}"] = of(f"k{bone[-1]}.{channel}") * (size if channel == "x" else 1.0)
            t[f"{bone}.lungo"], t[f"{bone}.largo"], t[f"{bone}.via"] = near.astype(float), size - 1.0, (~behind).astype(float)
    for bone, *_ in shell.bones:
        if bone.startswith("lid_b"):
            continue
        t[f"{bone}.largo"] = (1.0 + (of(f"{bone}.largo") if bone.startswith("lid") else zero)) * size - 1.0
        t[f"{bone}.via"] = behind.astype(float)
        if bone != "body":
            t[f"{bone}.x"] = of(f"{bone}.x") * size


def step_on(shell, hull, s, ground, stride, high, **how):
    """Il passo di chi non ha piedi: la punta resta piantata, il peso le passa sopra e cade in avanti, la punta scatta sotto. Toc."""
    foot = paw(s, 0.0, ground, stride, high, 0.0, 0.92)
    clip = act(shell, hull, s, None, True, x=foot["x"], y=foot["y"], **how)
    t = clip["tracks"]
    back = np.degrees(np.arcsin(np.clip(-foot["x"] / 128.0, -0.5, 0.5)))      # il peso avanza sempre uguale: e' la punta che resta indietro
    t["body.giro"] = t["body.giro"] + back
    clip["stride"] = stride / ground
    return clip


def clips(shell, hull):
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(shell, hull, s or seconds, beats, loop, **how)
    # Fermo: niente. Un battito di luce scende per le vene. L'occhio gira, da solo. Qualcosa dentro spinge la terza piastra: si alza, resta li'... e torna giu' con uno scatto; tutto il ferro trema.
    do("fermo", 5.0, loop=True, beat=(0.1, 1.35, 2.6, 3.5), look="0:0 .9:0 .98:7 1.9:7 2.0:-1 2.9:-1 3.02:2 3.7:2 3.8:0 5:0", look_v="0:0 .9:0 .98:2 1.5:2 1.58:-7 2.0:-7 2.1:0 2.9:0 3.0:-8 3.6:-8 3.72:0 5:0",
       lid="2.0:0 2.05:1 2.12:0 3.72:0 3.77:1 3.86:0", far="2.4:0 2.45:1 2.55:0", f3="2.7:0 2.95:4 3.1:12 3.2:9 3.32:19 3.5:18 3.53:-2 3.58:0 5:0", o2="2.7:0 3.1:4 3.32:8 3.5:7.5 3.53:0 5:0", k3_x="2.9:0 3.1:3 3.32:6 3.5:5 3.53:-1 3.6:0 5:0", lean="0:0 1.6:1.2 2.9:-.6 3.32:-3 3.5:-2.6 3.56:1.6 3.66:-1 3.76:.5 4.2:0 5:0",
       horn="3.52:0 3.56:5 3.62:-4 3.68:3 3.75:-1 3.82:0 5:0", f2="3.52:0 3.56:3 3.62:-1 3.68:1 3.75:0 5:0")
    # Cammina: cade in avanti e si riprende, sulla punta; a ogni toc le piastre sbattono dal basso in alto.
    made["cammina"] = step_on(shell, hull, 1.0, 0.62, 34.0, 13.0, beat=(0.0,), long=0.16, lean="0:-4 .3:0 .55:6 .66:5 .84:-8 .92:-6 1.0:-4", bend="0:10 .08:-5 .2:3 .55:-3 .7:-10 .86:8 1.0:10", o3="0:0 .03:-1 .1:4 .18:0 1:0", o2="0:0 .08:0 .16:4 .24:0 1:0", o1="0:0 .13:0 .22:4 .3:0 1:0",
                              horn="0:-4 .06:9 .14:-7 .24:4 .36:0 .62:3 .86:-6 1:-4", look="0:2 .5:5 .7:3 1:2", look_v="0:-5 .5:-4 .8:1 .95:-7 1:-5", f3="0:0 .04:5 .14:0 1:0", f2="0:0 .1:5 .2:0 1:0")
    made["corre"] = step_on(shell, hull, 0.56, 0.44, 48.0, 22.0, beat=(0.0,), long=0.1, lean="0:2 .14:8 .25:14 .36:6 .48:-2 .56:2", bend="0:12 .06:-6 .16:4 .26:-6 .4:-10 .5:8 .56:12", open="0:0 .05:-.1 .12:.35 .2:.05 .3:.2 .48:.5 .55:0", horn="0:-6 .06:11 .14:-8 .24:4 .4:-8 .56:-6", look=6.0, look_v="0:-2 .28:-5 .5:1 .56:-2", f3="0:0 .05:6 .14:0 .4:4 .56:0", f2="0:4 .08:7 .18:0 .4:4 .56:4")
    # Galoppa: un trampolo di ferro: rimbalza sulla punta, in aria si apre tutta, a terra si richiude con un colpo.
    made["galoppa"] = step_on(shell, hull, 0.3333, 0.22, 60.0, 40.0, lean="0:-2 .07:8 .14:18 .24:11 .3:2 .3333:-2", bend="0:10 .05:-7 .12:-4 .22:-8 .3:7 .3333:10", open="0:-.05 .04:-.12 .1:.4 .18:.9 .26:.7 .31:.1 .3333:-.05", horn="0:-8 .05:12 .12:-6 .22:-12 .3333:-8", look=7.0, look_v="0:-4 .16:3 .3333:-4", lid="0:.4 .05:.55 .14:.1 .28:.15 .3333:.4", beat=(0.0,), long=0.09)
    # Rintocco: va indietro piano, sull'orlo... e si lascia cadere tutta, dritta, col corno. DONG. Il ferro suona; poi torna su da sola, come un misirizzi.
    do("rintocco", lean=[".1:4 .32:-17 .4:-18 .46:71 .5:64 .54:69 .66:66 .8:16 .9:-13 .98:8 1.05:-4 1.12:0", ".47~.72:16:1.6"], y=".44:0 .465:13 .5:0", x=".1:2 .34:-4 .4:-5 .46:-34 .62:-34 .8:-10 .92:0", bend=".12:-3 .34:9 .4:12 .45:-12 .5:7 .56:-3 .66:0 .82:6 .92:-6 1.02:3 1.12:0", open=".34:0 .4:-.1 .45:0 .49:.95 .56:.3 .62:.55 .7:.1 .8:0", horn=[".34:-6 .42:-10 .46:16 .52:-10 .58:6 .66:0 1.0:0", ".47~.8:15:4"],
       look=".1:0 .2:7 .6:7 .8:2 1.0:0", look_v=".1:0 .22:-8 .44:-8 .5:4 .62:-6 .8:0", lid=".12:0 .24:.5 .43:.5 .455:1 .54:.85 .6:.2 .7:0", far=".44:0 .46:1 .56:1 .62:0", beat=(0.02, 0.47, 0.6), long=0.1, f3=".46:0 .49:12 .55:2 .6:7 .68:0", f2=".46:0 .5:9 .56:0 .62:6 .7:0", k3_x=".34:0 .4:4 .46:-4 .54:0")
    # Dardo: si stringe, parte dritta in su, fa una capriola intera a corpo rigido e si pianta sulla punta: vibra come una freccia nel legno.
    do("dardo", y=".12:0 .28:0 .4:62 .48:80 .56:66 .675:0 .7:-5 .78:0", x=".28:0 .5:2 .68:18 .9:16 1.2:0", lean=[".12:-3 .28:7 .33:0 .38:-6 .44:70 .5:200 .56:310 .62:352 .68:368 .72:354 .77:364 .82:358 .88:361 .95:360 1.4:360", ".69~1.1:15:2.6"], open=".1:.2 .2:-.12 .3:-.16 .36:.7 .46:.1 .62:0 .69:-.12 .74:.8 .8:.1 .87:.4 .95:0", bend=[".2:0 .28:-10 .34:8 .42:0 .68:0 .72:-8 .78:5 .86:0", ".7~1.0:15:2.5"], horn=[".28:-6 .36:10 .5:0", ".69~1.2:14:6"],
       lid=".14:0 .22:.7 .34:.7 .38:0 .67:0 .69:1 .8:.8 .88:0", look=".2:0 .36:6 .7:6 .9:0", look_v=".2:-6 .34:8 .5:0 .68:-8 .84:0", f3=".7:0 .74:9 .82:0", f2=".72:0 .77:9 .86:0", beat=(0.14, 0.7), long=0.1, far=".14:0 .2:1 .36:1 .4:0")
    # Trottola: si torce, e gira sulla punta, sempre piu' svelta, inclinata; le piastre si aprono e da sotto esce la seta. Poi rallenta, ciondola, si ferma.
    do("trottola", turn=".06:0 .14:-.08 .24:.35 .34:1.05 .44:1.8 .54:2.4 .66:2.8 .8:2.98 .9:3.02 1.0:3 1.15:3", lean=".06:0 .14:-5 .24:7 .3:-9 .36:10 .42:-9 .48:9 .55:-10 .64:12 .74:-9 .84:6 .94:-3 1.05:0", y=".14:0 .22:3 .28:0", x=".14:-3 .34:9 .5:4 .7:0", open=".1:-.1 .2:.1 .3:1.1 .5:1.2 .64:.7 .76:.1 .8:-.1 .88:.12 .96:0",
       f3=".24:0 .32:10 .52:12 .7:4 .8:0", f2=".22:0 .3:8 .52:10 .7:3 .8:0", f4=".24:0 .34:12 .52:12 .7:0", horn=".14:-8 .3:10 .5:12 .7:-4 .85:5 1.0:0", lid=".08:0 .16:.6 .3:.35 .62:.35 .7:.9 .8:.2 .9:.7 1.0:0", look=".7:0 .78:7 .88:-3 1.0:0", look_v=".7:0 .76:-6 .84:5 .92:-5 1.02:0", beat=(0.0, 0.92), long=0.12)
    # Posa: le piastre si aprono una a una dal basso e si richiudono, clac clac clac clac: ha lasciato qualcosa sotto di se'. Si sporge a guardarlo.
    do("posa", o4=".06:0 .12:7 .2:6 .22:0 1:0", f4=".06:0 .12:13 .2:12 .22:-2 .26:0", o3=".12:0 .18:7 .28:6 .3:0", f3=".12:0 .18:15 .28:13 .3:-2 .34:0", o2=".18:0 .25:7 .36:6 .38:0", f2=".18:0 .25:14 .36:13 .38:-2 .42:0", o1=".25:0 .32:9 .44:8 .46:0", f1=".25:0 .32:-7 .44:-6 .46:1 .5:0",
       lean=".08:-4 .2:-7 .3:-5 .4:-7 .47:-2 .56:19 .7:21 .76:20 .86:-5 .95:3 1.05:0", bend=".1:-6 .24:7 .34:-4 .46:3 .58:18 .74:17 .86:-8 .97:3 1.08:0", x=".5:0 .6:-5 .74:-5 .88:0", y=".2:0 .24:5 .28:0 .36:0 .39:5 .43:0", look=".08:0 .16:4 .5:4 .7:6 .9:0", look_v=".08:0 .16:-9 .72:-9 .86:0", lid=".45:0 .48:1 .54:0 .74:0 .78:1 .84:0", horn=".2:0 .24:-6 .3:5 .38:-6 .46:9 .54:-5 .62:0", beat=(0.05, 0.42), far=".6:0 .64:1 .7:0")
    # Chiama: una campana: si dondola larga, ogni volta batte e suona; alla terza e' tutta aperta.
    do("chiama", lean=[".1:7 .26:-21 .46:24 .66:-26 .86:22 1.02:-9 1.14:4 1.24:0", ".3~.4:16:1.5 .5~.6:16:1.8 .7~.82:16:2"], bend=".1:0 .22:-9 .3:14 .42:9 .5:-16 .62:-10 .7:17 .82:10 .9:-14 1.04:6 1.16:0", horn=[".2:0 .28:-14 .36:8 .48:16 .56:-8 .68:-16 .76:8 .88:14 1.0:-6 1.12:0", ".28~1.0:15:3"], open=".2:0 .28:.55 .36:.05 .48:.75 .56:.1 .68:1.0 .8:.25 .88:.6 .97:0",
       x=".1:-2 .26:5 .46:-6 .66:6 .86:-5 1.05:0", look=".1:0 .26:7 .46:-3 .66:7 .86:-3 1.05:0", look_v=".2:0 .28:8 .6:8 .9:4 1.1:0", beat=(0.24, 0.45, 0.66, 0.86), long=0.12, lid=".26:0 .29:.6 .36:0 .46:0 .49:.6 .56:0 .67:0 .7:.7 .78:0")
    # Incita: si apre tutta, dentro ci sono due occhi e un cuore: due battiti lunghi, e di colpo si richiude. CLANG.
    do("incita", open=".06:-.12 .16:-.14 .22:1.3 .27:1.0 .4:1.15 .5:1.6 .56:1.35 .74:1.45 .84:2.3 .9:2.05 1.02:2.1 1.06:-.16 1.12:.16 1.2:-.04 1.28:0", y=".5:0 .54:0 .76:2 .84:12 .92:4 1.02:5 1.06:0", lean=[".1:3 .2:-5 .34:-3 .5:4 .7:3 .84:-4 1.02:-3 1.07:3 1.16:-1.5 1.26:0", "1.06~1.4:15:1.6"], bend=".16:4 .24:-8 .5:-3 .84:-12 1.02:-9 1.07:7 1.18:-3 1.3:0", f3=".2:0 .26:7 .5:12 .84:20 1.02:18 1.06:0", f2=".2:0 .26:7 .5:11 .84:18 1.02:17 1.06:0", f4=".2:0 .26:6 .84:16 1.02:15 1.06:0",
       horn=[".16:4 .24:-12 .84:-18 1.02:-14 1.07:12 1.2:0", "1.06~1.45:14:5"], look=".16:0 .24:5 1.02:5 1.2:0", look_v=".16:-6 .24:7 .8:7 1.05:-5 1.2:0", front=".2:0 .26:2 .84:5 1.02:5 1.06:0", beat=(0.2, 0.52, 0.84), long=0.24, lid=".1:0 .16:.8 .21:0 1.05:0 1.07:1 1.18:.6 1.26:0")
    # Colpito: suona come un secchio: va giu' all'indietro sull'orlo, resta li' un attimo in bilico con le piastre che sbattono, poi ricade in piedi.
    do("colpito", 0.95, lean=[".05:-22 .14:-41 .26:-44 .34:-38 .46:12 .56:-9 .66:5 .76:-2 .86:0", ".05~.34:17:2.4"], x=".05:-10 .16:-6 .3:-4 .48:4 .6:-3 .8:0", bend=".04:-22 .1:15 .18:-10 .26:6 .36:-4 .46:12 .56:-9 .68:4 .8:0", o4=".03:0 .06:5 .12:0 .18:4 .24:0", o3=".04:0 .08:7 .14:0 .2:5 .26:0 .46:0 .49:4 .54:0", o2=".05:0 .1:8 .16:0 .22:6 .28:0 .47:0 .51:5 .57:0", o1=".06:0 .11:9 .18:1 .25:7 .32:0 .48:0 .53:6 .6:0",
       f3=".03:0 .06:16 .13:0 .19:10 .26:0 .47:0 .5:8 .57:0", f2=".04:0 .08:15 .15:0 .22:10 .29:0 .48:0 .52:8 .6:0", f1=".05:0 .1:-9 .18:0 .24:-6 .32:0", horn=[".05:22 .14:-14 .3:0", ".05~.7:15:7"], lid=".03:0 .05:1 .14:1 .2:.3 .26:.8 .34:.3 .45:.3 .48:1 .58:0", far=".03:0 .05:1 .4:1 .5:0", look=".1:-3 .3:-3 .5:6 .7:0", look_v=".1:7 .3:7 .46:-8 .6:6 .74:0", beat=(0.02, 0.2, 0.47), long=0.06, face_x=".04:-3 .12:2 .2:0")
    # Schiva: si lascia andare indietro fin quasi a terra, tutta d'un pezzo, e torna su da sola. L'occhio guarda passare il colpo.
    do("schiva", lean=".05:5 .13:-61 .19:-66 .27:-60 .37:9 .43:-6 .49:2.5 .55:0", x=".13:19 .27:18 .4:0", bend=".06:4 .12:12 .2:-9 .28:-5 .37:-10 .45:5 .54:0", open=".05:-.1 .13:.1 .18:.35 .24:0 .36:0 .4:.4 .47:0", horn=".08:10 .16:-14 .24:6 .36:12 .44:-7 .53:0", look=".08:0 .14:7 .22:7 .29:-2 .4:0", look_v=".08:0 .14:8 .3:8 .42:0", lid=".37:0 .4:1 .46:0", beat=(0.0,), long=0.1)
    # Balza: qualcuno dentro da' un calcio: il fondo si gonfia, lei salta su dritta e ricade: clunk, e le piastre arrivano una dopo l'altra.
    do("balza", y="0:0 .05:16 .16:42 .24:38 .4:0 .44:4 .49:0", lean="0:-11 .1:-14 .22:9 .34:13 .42:3 .5:-6 .58:3 .67:0", bend="0:-10 .1:9 .22:-6 .36:6 .44:-10 .54:5 .66:0", k3_x="0:9 .06:11 .12:0", f3="0:16 .08:13 .14:0 .43:0 .47:7 .53:0", f4="0:14 .06:9 .12:0 .41:0 .45:8 .51:0", o3="0:7 .08:5 .14:0 .4:0 .45:6 .52:0", o2=".08:0 .16:5 .28:6 .43:6 .46:0 .5:4 .56:0", o1=".1:0 .2:8 .3:9 .46:9 .49:0 .54:4 .6:0", f2=".45:0 .5:8 .57:0",
       horn="0:8 .12:-12 .3:9 .44:14 .52:-8 .6:3 .68:0", look="0:0 .06:5 .4:5 .55:0", look_v="0:-9 .12:-9 .22:4 .38:-8 .5:5 .62:0", lid="0:.5 .06:0 .42:0 .45:.9 .54:0", beat=(0.0, 0.42), long=0.08)
    # Cade: ciondola sulla punta, sempre piu' largo; un ultimo sguardo in su, e viene giu' come un tronco. Rimbalza, rotola un dito. Le vene si spengono una a una, la saracinesca scende.
    do("cade", lean=[".06:9 .14:-13 .23:16 .3:10 .36:-24 .46:-88 .53:-76 .6:-91 .67:-86 .74:-91.5 .84:-90 1.0:-90", ".47~.62:17:1.2"], x=".2:0 .36:14 .46:88 .6:98 1.0:98", y=".46:0 .53:9 .6:0", stick=".4:0 .5:1 1.0:1", above=".46:0 .53:12 .6:0 .66:4 .72:0", bend=".06:-6 .14:8 .23:-9 .36:10 .45:12 .49:-9 .56:5 .64:-2 .74:0", open=".4:0 .46:-.1 .5:1.2 .57:.2 .62:.6 .7:.12 .84:.18 1.0:.18", horn=[".2:0 .4:8 .47:-16 .56:6 .66:-4 .8:-3 1.0:-3", ".47~.7:15:4"],
       look=".06:4 .14:-3 .23:7 .36:7 .6:0 1.0:0", look_v=".06:-5 .14:5 .26:8 .5:8 .8:-6 1.0:-6", lid=".3:0 .4:.2 .5:.5 .6:.45 .76:1 1.0:1", far=".5:0 .56:1 1.0:1", dead=".44:0 .92:1 1.0:1", beat=(0.05, 0.36), long=0.08, f3=".46:0 .5:12 .58:0 .62:6 .7:2 1.0:2", f2=".46:0 .51:10 .6:0 .8:1 1.0:1")
    made["si_rialza"] = rise(shell, hull, made["cade"])
    # Stanca: tutto il ferro le pende addosso: piegata, le piastre scese a ventaglio, un filo di luce ogni tanto; l'occhio si apre a meta' e ricade.
    do("stanco", 3.4, loop=True, lean="0:13 1.2:15 1.9:16 2.1:11 2.4:13 3.4:13", bend="0:17 1.2:20 1.9:22 2.1:13 2.5:17 3.4:17", open=0.0, f3="0:9 1.3:11 1.95:12 2.05:3 2.2:10 3.4:9", f2="0:-5 1.3:-7 1.95:-7 2.05:0 2.2:-6 3.4:-5", f4="0:10 1.9:12 2.05:4 2.2:10 3.4:10", o3="0:2 1.9:3 2.05:-1 2.2:2 3.4:2", o2="0:3 1.9:4 2.05:0 2.2:3 3.4:3", face_v="0:-2 1.9:-3 2.1:0 2.5:-2 3.4:-2", face="0:5 1.9:7 2.1:0 2.5:5 3.4:5", horn="0:14 1.9:17 2.05:4 2.2:18 2.4:12 3.4:14",
       lid="0:.6 .8:.75 1.7:.86 1.95:.95 2.05:.35 2.7:.5 3.4:.6", far=1.0, look="0:3 2.0:3 2.1:-2 2.7:4 3.4:3", look_v="0:-7 2.0:-7 2.1:-1 2.7:-7 3.4:-7", dead="0:.42 1.95:.6 2.02:0 2.6:0 2.7:.3 3.4:.42", beat=(2.02,), long=0.16, x=wave(0.8, 0.0, 1, 4.0))
    # Teme: si serra: ogni piastra sotto l'altra, piu' bassa, il corno contro la fronte; il ferro batte i denti. L'occhio sbircia da una fessura.
    chatter = lambda v, late=0.0, times=20: lambda p: v * np.sin(TAU * times * np.asarray(p) + late)
    do("teme", 1.6, loop=True, open=-0.75, o1=[-5.0, chatter(0.9)], o2=[-3.0, chatter(0.8, 2.0)], o3=[-2.0, chatter(0.7, 4.0)], lean=[-9.0, chatter(0.7, 1.0, 10)], bend=[-10.0, chatter(1.2, 0.5)], horn=[21.0, chatter(2.2, 1.0)], f3=[-3.0, chatter(1.2)], f2=[-3.0, chatter(1.0, 2.5)], front=-3.0, face_x=[-5.0, chatter(0.5)], face_v=-2.0, x=[-3.0, chatter(0.5, 0.0, 10)],
       lid="0:.62 .5:.62 .56:1 .72:1 .78:.45 1.2:.45 1.26:1 1.4:1 1.46:.62 1.6:.62", far=1.0, look="0:7 .5:7 .74:-3 1.2:-3 1.4:7 1.6:7", look_v="0:-3 1.6:-3", beat=(0.0, 0.55, 1.1), long=0.05)
    # Pronta: gira appena sulla punta, come una trottola che aspetta; il battito corre, il cappuccio si alza e si abbassa come un respiro.
    do("pronto", 1.2, loop=True, lean=lambda p: 5.0 + 6.0 * np.sin(TAU * p), bend=lambda p: -4.0 - 9.0 * np.sin(TAU * p + 0.6), x=lambda p: 4.0 * np.cos(TAU * p), o1=wave(2.5, 0.0, 2, 3.0), o2=wave(1.5, 0.12, 2, 1.5), f2=wave(3.0, 0.1, 2, 3.0), f3=wave(3.0, 0.22, 2, 3.0), f4=wave(3.0, 0.34, 2, 3.0), horn=wave(6.0, 0.3, 2, -5.0), look=6.0, look_v=lambda p: -1.0 + 4.0 * np.sin(TAU * p), lid=0.3, beat=(0.0, 0.6), long=0.12)
    # Esulta: due saltelli secchi, uno per parte, e a ogni atterraggio le piastre applaudono.
    do("esulta", y=".06:0 .14:22 .24:0 .3:0 .42:34 .53:0", lean=".06:-5 .14:-19 .24:-12 .3:-4 .42:20 .53:10 .6:-3 .66:0", bend=".05:7 .14:-10 .24:12 .3:-4 .42:13 .54:-12 .61:3 .66:0", open=".05:-.1 .12:.7 .2:.6 .24:-.12 .28:.4 .33:-.05 .42:1.2 .5:1.0 .535:-.14 .58:.35 .63:0", f3=".1:0 .15:10 .22:8 .24:0 .36:0 .42:14 .5:12 .535:0", f2=".1:0 .15:10 .22:8 .24:0 .36:0 .42:14 .5:12 .535:0", horn=".08:8 .15:-14 .25:14 .33:-8 .43:-16 .54:16 .62:-4 .66:0", look=".06:0 .14:7 .28:-3 .42:7 .6:0", look_v=".06:-6 .14:8 .26:-7 .42:8 .55:-5 .66:0", beat=(0.05, 0.3), long=0.12, lid=".22:0 .25:1 .31:0 .52:0 .55:1 .62:0", x=".14:3 .28:2 .42:-3 .6:0")
    # Trionfa: gira una volta intera su se stessa, si pianta, e si apre dal basso all'alto come un fiore di lamiera; resta aperta, tutta accesa. Poi clac.
    do("trionfa", turn=".04:0 .1:-.06 .3:1.02 .36:1 1.12:1", y=".06:0 .16:26 .24:22 .33:0", lean=".08:4 .2:-6 .34:3 .42:-7 .6:-9 .86:-8 .93:4 1.02:-2 1.1:0", o4=".36:0 .42:6 .88:5 .9:0", o3=".4:0 .47:8 .89:7 .92:0", o2=".45:0 .52:9 .9:9 .94:0", o1=".5:0 .58:13 .66:10 .91:11 .95:-1 1.0:0", f4=".36:0 .42:17 .88:14 .9:0", f3=".4:0 .47:21 .89:18 .92:0", f2=".45:0 .52:20 .9:18 .94:0", f1=".5:0 .58:-13 .66:-10 .91:-10 .95:3 1.0:0", bend=".34:0 .5:-7 .62:-12 .88:-10 .95:6 1.04:0", front=".42:0 .55:4 .88:4 .92:0", horn=[".1:9 .24:-9 .36:9 .5:-10 .6:-22 .88:-17 .95:12 1.06:0", ".5~.66:14:3"],
       look=".34:0 .42:6 .9:6 1.0:0", look_v=".34:-6 .5:7 .9:7 1.0:0", beat=(0.36, 0.52, 0.7), long=0.3, lid=".32:0 .35:.9 .42:0 .92:0 .95:1 1.04:0")
    # Sussulta: una piastra scatta fuori da sola. L'occhio ci va subito sopra. Ferma. La piastra rientra piano, come se niente fosse.
    do("sussulta", f2=".03:0 .06:24 .1:17 .15:20 .34:19 .48:3 .54:0", o1=".03:0 .06:7 .1:4 .34:4 .48:0", o2=".03:0 .06:5 .12:3 .34:3 .48:0", k2_x=".03:0 .06:8 .12:5 .34:5 .48:0", y=".03:0 .08:7 .14:0", lean=[".04:0 .08:9 .16:4 .34:5 .48:-2 .58:0", ".08~.24:16:1.4"], bend=".04:0 .08:12 .16:6 .34:6 .5:0", look=".05:0 .09:-4 .4:-4 .5:0", look_v=".05:0 .09:-1 .3:-3 .42:0", lid=".04:.0 .08:0 .36:0 .4:1 .47:0", horn=[".05:0 .09:-14 .2:-4 .5:0", ".08~.3:15:4"], beat=(0.05,), long=0.09)
    return made


def rise(shell, hull, lying):
    """La saracinesca si alza di un filo. Un colpo da dentro, un altro. Al terzo le vene si riaccendono e il peso della punta la rimette in piedi: un misirizzi di ferro."""
    s = 1.5
    last = lambda name: float(np.asarray(lying["tracks"][name])[-1])
    hold = "0:.18 .2:.18 .24:.8 .3:.18 .42:.18 .46:1.1 .53:.18 .62:.3 .68:1.3 .76:.1 .9:0"
    return act(shell, hull, s, (), lean=["0:-90 .22:-90 .27:-84 .33:-90.5 .44:-90 .49:-78 .57:-90.5 .65:-88 .7:-70 .8:-20 .88:24 .98:-17 1.08:11 1.18:-7 1.28:4 1.37:-2 1.46:0", ".24~.36:16:1 .47~.6:16:1.4"], stick="0:1 .66:1 .78:0", above=0.0, x="0:98 .2:98 .27:95 .46:97 .5:91 .66:92 .76:44 .88:-6 1.0:3 1.15:0", bend="0:0 .24:0 .28:9 .34:-4 .4:0 .47:0 .51:14 .58:-6 .66:0 .72:15 .84:-12 .92:12 1.04:-9 1.16:6 1.28:-3 1.4:0", open=hold,
               f3="0:2 .22:2 .26:16 .32:0 .45:0 .49:20 .56:0 .66:0 .7:16 .8:0", f2="0:1 .23:1 .28:12 .34:0 .46:0 .51:16 .58:0 .67:0 .72:14 .82:0", f4=".22:0 .25:10 .31:0 .45:0 .48:14 .55:0", k3_x="0:0 .22:0 .26:6 .32:0 .45:0 .49:9 .56:0", horn=["0:-3 .24:-3 .3:9 .38:-3 .5:12 .6:-3 .72:-14 .9:16 1.02:-10 1.14:7 1.26:-4 1.38:0", ".5~.66:15:3"],
               look="0:0 .1:0 .16:6 .4:6 .6:0 .9:6 1.1:-2 1.3:0", look_v="0:-6 .16:-3 .3:5 .5:-7 .66:7 .9:-7 1.02:6 1.16:-4 1.3:0", lid="0:1 .1:1 .15:.72 .24:.72 .27:1 .36:.6 .46:.6 .5:1 .6:.3 .68:0 .88:0 .92:1 1.0:0 1.3:0 1.34:1 1.42:0", far="0:1 .6:1 .66:0", dead="0:1 .24:1 .3:.7 .44:.7 .5:.35 .64:.35 .7:0", beat=(0.66, 0.9, 1.15), long=0.1)
