"""Chitone, stadio 3: la mola. Viene avanti come una ruspa e non ha fretta: spinge, si ferma, spinge; le mascelle macinano sempre, anche
da ferma; la coda dentata batte il tempo. Le placche sono aculei e si drizzano tutte insieme.
morde = la lingua a uncino aggancia, tira a se' e la bocca si chiude; piomba = si appallottola e rotola addosso; soffia = una
betoniera: giu' il muso, macina, spara e rincula; posa = tre colpi di coda; chiama = aculei dritti, tutti; incita = abbassa la pala e
raschia il terreno; schiva = si spiaccica; balza = la coda fa da molla; cade = crolla sul muso e le placche si abbassano una a una.

  bow = si piega davanti (+ = muso giu', gradi in tutto), nod = la testa da sola; sink = si abbassa sui piedini (pixel); quill = gli aculei
  si drizzano (gradi), flare = le file si aprono; tail = la coda si alza; bite = la bocca si chiude (0-1), gape = si spalanca; out = la
  lingua piu' lunga (+) o dentro (-), aim = dove va (0 = penzola, -90 = avanti), hook = l'uncino si stringe (+) o si stende (-);
  step = quanto camminano i piedini, pace = quanti passi; ball = la palla, che gira di spin."""

import numpy as np

import rig_chiton
from rig_chiton import TIMES, each, last
from rig_float import stride
from rig_four import TAU, curve, layers
from rig_moves import wave

NECK = ["sD", "sC", "sB", "sA"]
SIDES = ["pA", "pB", "pC", "pD", "pE"]
QUILLS = ["qA", "qB", "qC", "qD", "qE"]
TAIL = ["sF", "sG", "sH"]
FEET = ["f1", "f2", "f3", "f4"]
LICK = ["t1", "t2", "t3", "t4", "t5"]


def act(b, s, beats=None, loop=False, pace=1, parts=(), **how):
    how = layers(how, *parts)
    c = lambda name, base=0.0: curve(s, how.pop(name, base), loop)
    n = len(curve(s, 0.0, loop))
    p = np.linspace(0, 1, n)
    bow, nod, sink, quill, flare, tail = (c(name) for name in ("bow", "nod", "sink", "quill", "flare", "tail"))
    bite, gape, out, aim, hook, step, ball, spin = (c(name) for name in ("bite", "gape", "out", "aim", "hook", "step", "ball", "spin"))
    rolled = ball > 0.5
    lag = lambda v, d: np.interp((p - d / s) % 1.0 if loop else np.maximum(p - d / s, 0), p, v)
    add = lambda name, v: how.__setitem__(name, [how[name], v] if name in how else v)
    lean = curve(s, how.get("turn", 0.0), loop) + curve(s, how.get("roll", 0.0), loop)
    for i, bone in enumerate(NECK):
        turn = (0.16, 0.22, 0.28, 0.34)[i] * lag(bow, 0.012 * i)
        add(bone, turn)
        lean = lean + turn
    add("head", nod)
    lean = lean + nod
    # Si abbassa schiacciandosi: la pancia sta gia' per terra, quindi sono le file ad avvicinarsi.
    for bone in ["m"] + NECK:
        add(f"{bone}_lungo", -0.0105 * sink)
        add(f"{bone}_largo", 0.002 * sink)
    for i, bone in enumerate(FEET):
        phase = (pace * p - 0.27 * i) % 1.0
        down = phase < 0.6
        ahead = np.where(down, 1 - 2 * phase / 0.6, -1 + 2 * (phase - 0.6) / 0.4)
        add(f"{bone}_x", step * ahead)
        add(f"{bone}_y", 0.7 * step * np.where(down, 0.0, np.sin(np.pi * (phase - 0.6) / 0.4)))
        add(f"{bone}_lungo", -0.012 * np.maximum(sink, 0))
        add(f"{bone}_largo", 0.008 * np.maximum(sink, 0))
    for i, (side, spike) in enumerate(zip(SIDES, QUILLS)):
        add(side, lag(flare, 0.02 * i))
        add(spike, lag(quill, 0.02 * i))
    for bone, share, wait in zip(TAIL, (0.46, 0.30, 0.24), (0.0, 0.03, 0.06)):
        add(bone, share * lag(tail, wait) + 0.06 * quill)
    # La mascella gira sul cardine sotto la guancia: chiudendosi sale verso le zanne e si accorcia.
    add("jaw", -17.0 * bite + 7.0 * gape)
    add("jaw_lungo", -0.40 * bite + 0.06 * gape)
    add("jaw_largo", -0.16 * bite)
    for fang, way in (("ff", -1.0), ("fn", 1.0)):
        add(fang, 11.0 * way * gape)
        add(f"{fang}_y", 2.0 * gape)
    low = np.maximum(lean, 0.0) * np.clip((0.62 - out) / 0.14, 0, 1)      # a muso basso la lingua si ritira e va avanti: non finisce sotto terra
    for i, bone in enumerate(LICK):
        long = np.maximum(np.maximum(lag(out, 0.01 * i) - 0.011 * low, -0.7) - 0.42 * bite, -0.9)
        full = np.where((long < 0) | (i < 4), 1.0, 0.45)
        add(f"{bone}_lungo", long * full)
        add(f"{bone}_largo", (0.4 * long - 0.16 * np.clip(out, 0, 2)) * np.maximum(full, 0.6) - 1.05 * np.clip(-long / 0.9, 0, 1) ** 1.5)
        add(bone, aim - 0.6 * lean - 0.9 * low if i == 0 else lag(hook, 0.015 * i) * (0.0, 0.10, 0.20, 0.32, 0.38)[i])
    for bone in b.names:
        if bone not in ("body", "show_ball"):
            old = how.pop(f"{bone}_via", 0.0)
            how[f"{bone}_via"] = np.maximum(curve(s, old, loop), rolled.astype(float))
    how["show_ball_lungo"], how["show_ball"] = rolled.astype(float), spin
    return rig_chiton.act(b, s, beats, loop, **how)


def clips(b):
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(b, s or seconds, beats, loop, **how)
    grind = lambda a, z, much=0.5, times=4: " ".join(f"{a + (z - a) * k / times:.3f}:{much} {a + (z - a) * (k + 0.5) / times:.3f}:0" for k in range(times)) + f" {z:.3f}:0"
    rattle = lambda at, v=24, gap=0.035: layers(each(QUILLS, f"{at:.3f}:0 {at + 0.05:.3f}:{v} {at + 0.16:.3f}:0", gap), each(TAIL, f"{at + 0.16:.3f}:0 {at + 0.21:.3f}:{0.4 * v} {at + 0.32:.3f}:0", gap))
    # Fermo: macina a vuoto: due giri lenti di mascella, poi ascolta; un brivido passa sugli aculei; la coda si alza e ribatte.
    do("fermo", 4.4, loop=True, sink=wave(3.0, 0.0, 2, 1.0), bow=wave(3.0, 0.1, 2), nod="0:0 .7:4 1.4:-3 2.2:0 2.7:-7 3.3:-5 3.8:2 4.4:0", bite="0:0 .4:.42 .8:.05 1.2:.45 1.7:0 3.6:0 3.75:.3 3.95:0 4.4:0", quill=wave(3.0, 0.05, 2), tail="0:0 1.2:14 2.3:24 2.42:-8 2.55:6 2.7:0 4.4:0", hook="0:0 .5:30 1.2:-24 1.9:16 2.8:-50 3.3:24 4.4:0", aim=wave(4.0, 0.3, 2), parts=(rattle(2.9, 18, 0.06),), lid="0:0 1.9:0 1.97:1 2.07:0 4.4:0")
    # Cammina: la ruspa: carica il peso, spinge col muso basso, si ferma di botto, e ricomincia.
    do("cammina", 1.1, loop=True, pace=2, step=9.0, x="0:-5 .28:7 .42:5 .55:-5 .83:7 .97:5 1.1:-5", bow="0:4 .28:13 .42:6 .55:4 .83:14 .97:6 1.1:4", nod="0:-2 .3:3 .42:-6 .55:-2 .85:2 .97:-7 1.1:-2", turn="0:0 .26:1.6 .44:-1 .55:0 .81:1.6 .99:-1 1.1:0", sink=wave(2.4, 0.1, 4, 3.0), bite=wave(0.22, 0.2, 2, 0.22), quill=wave(6.0, 0.45, 2, 3.0), tail=wave(13.0, 0.5, 1, 2.0), hook=wave(26.0, 0.4, 2, 4.0))
    # Corre: muso a terra come una pala, bocca spalancata, i piedini che non si vedono piu'.
    # Incede, da élite: uno schiacciasassi. Si gonfia in avanti un tratto alla volta, la mascella macina, gli aculei battono in fila e la coda segna il tempo.
    do("incede", 0.84, loop=True, pace=2, step=12.0, x="0:-6 .16:4 .3:8 .42:-6 .58:4 .72:8 .84:-6", bow="0:2 .14:17 .3:9 .42:2 .56:18 .72:9 .84:2", nod="0:-4 .16:-12 .32:7 .42:-4 .58:-12 .74:7 .84:-4", sink="0:-2 .14:7 .3:2 .42:-2 .56:7 .72:2 .84:-2", turn=wave(1.6, 0.1, 2), bite=wave(0.3, 0.3, 2, 0.3), quill=wave(12.0, 0.2, 2, 10.0), flare=wave(3.0, 0.3, 2, 2.0), tail=wave(20.0, 0.45, 2, 12.0), out=wave(0.12, 0.6, 1, -0.2), aim=wave(8.0, 0.2, 1, 10.0), hook=wave(30.0, 0.4, 2))
    do("corre", 0.44, loop=True, pace=2, step=13.0, bow=wave(4.0, 0.1, 1, 24.0), nod=[wave(3.0, 0.4, 2, -18.0), wave(4.0, 0.1, 1)], sink=wave(3.0, 0.0, 2, 4.0), x=wave(4.0, 0.3, 1), turn=wave(1.6, 0.0, 1), gape=wave(0.3, 0.2, 2, 0.7), quill=wave(8.0, 0.2, 2, -4.0), flare=wave(3.0, 0.2, 2), tail=wave(16.0, 0.3, 1, 16.0), out=-0.32, aim=wave(8.0, 0.0, 1, 30.0), hook=wave(40.0, 0.2, 1, -20.0))
    # Carica (galoppo): si inarca, scaglia avanti il davanti, ricade sul petto e si tira dietro il resto.
    do("carica", 0.5, loop=True, pace=1, step=10.0, y="0:0 .06:0 .16:22 .25:27 .33:14 .4:0 .5:0", turn="0:8 .07:2 .16:-15 .25:-9 .34:7 .42:14 .5:8", bow="0:30 .08:20 .17:-30 .27:-16 .37:26 .5:30", nod="0:-16 .1:-6 .18:14 .28:4 .38:-18 .5:-16", sink="0:7 .06:9 .16:-6 .3:-4 .41:11 .5:7", tail="0:20 .1:34 .2:-26 .32:-6 .42:40 .5:20", quill="0:14 .1:2 .2:-6 .34:6 .42:28 .5:14", gape="0:.2 .16:1 .3:.8 .42:.1 .5:.2", out=-0.1, aim="0:0 .12:26 .24:6 .4:-30 .5:0", hook="0:0 .14:-40 .28:40 .4:-10 .5:0")
    # Morde: la lingua parte come una fiocina, l'uncino si chiude, tira tutto a se' coi piedi piantati, e la bocca SBAM; poi macina.
    do("raschia", x=".1:-4 .3:-14 .4:-15 .46:20 .54:10 .66:-16 .72:-10 .76:22 .9:14 1.08:0", bow=".08:3 .28:-20 .39:-22 .46:16 .56:8 .66:-10 .74:18 .82:12 .9:14 1.08:0", nod=".1:0 .3:-14 .46:-6 .56:-10 .66:-22 .74:16 .82:4 .9:8 1.08:0", sink=".3:6 .39:9 .46:0 .6:8 .7:10 .76:-2 .9:0", out=".1:0 .28:-.5 .4:-.5 .46:1.15 .52:1.2 .6:.8 .7:-.4 .74:-.7 1.0:-.2 1.12:0", aim=".2:0 .36:14 .455:-84 .54:-82 .68:-70 .76:-20 .95:0", hook=".1:0 .3:60 .4:60 .455:-130 .5:-60 .56:90 .68:110 .78:0", gape=".12:0 .3:.4 .44:1.5 .69:1.6 .74:0", bite=f".7:0 .75:1 {grind(0.82, 1.06, 0.6, 3)}", quill=".1:0 .34:-4 .46:16 .6:30 .72:34 .78:4 .95:0", tail=".1:0 .34:30 .46:-24 .66:-30 .76:36 .95:0", lid=".72:0 .75:1 .86:1 .92:0")
    # Piomba: si chiude a palla, rotola in alto addosso al bersaglio, lo schiaccia girando ancora, e si riapre con tutti gli aculei fuori.
    do("piomba", bow=".08:-8 .2:50 .26:50 .8:50 .88:-16 1.0:4 1.2:0", nod=".1:0 .2:40 .8:40 .9:-8 1.1:0", turn=".08:-4 .2:14 .8:12 .9:-4 1.0:0", sink=".12:6 .22:12 .8:8 .88:-4 1.0:0", bite=".1:0 .18:1 .82:1 .92:0", tail=".1:0 .2:80 .8:70 .88:-14 1.0:0", ball="^.22:1 ^.82:0", spin=".22:0 .34:130 .5:520 .68:900 .72:930 .82:1080 1.4:1080", y=".24:0 .3:4 .4:44 .5:62 .6:42 .68:0 .74:0", x=".2:-8 .3:-16 .5:10 .68:40 .82:30 1.05:14 1.3:0",
       show_ball_largo=".64:0 .685:.18 .73:-.04 .78:0", quill=".2:0 .82:30 .9:56 1.0:20 1.1:30 1.24:0", flare=".82:0 .9:14 1.1:0", gape=".84:0 .92:1.4 1.06:.6 1.2:0", out=".1:0 .2:-.6 .84:-.6 .94:.2 1.1:0", hook=".84:60 .94:-80 1.08:20 1.24:0")
    # Soffia: la betoniera: muso giu', gli aculei girano a onda sempre piu' svelti, macina... e spara, scivolando indietro.
    do("soffia", bow=".08:-4 .24:22 .33:30 .37:-20 .5:-8 .8:0", nod=".08:0 .24:-22 .33:-26 .37:0 .5:-10 .75:0", sink=".1:2 .28:12 .33:13 .37:0 .5:4 .8:0", x=".24:10 .33:18 .37:-8 .48:-28 .62:-30 .9:0", bite=f"{grind(0.05, 0.32, 0.8, 5)} .345:0", parts=(rattle(0.04, 26, 0.02), rattle(0.13, 34, 0.02), rattle(0.21, 42, 0.02)), gape=".32:0 .36:1.9 .52:1.6 .74:0", out=".1:-.2 .28:-.7 .5:-.7 .72:0", quill=".3:0 .37:36 .56:26 .8:0", flare=".33:0 .38:9 .6:4 .8:0", tail=".1:0 .3:40 .37:-26 .55:-20 .8:0", step=".36:0 .4:6 .6:6 .7:0", lid=".22:0 .27:.7 .32:.7 .36:0")
    made["soffia"]["tracks"]["body.giro"] = curve(1.15, ".3:0 .37:-7 .5:-3 .7:0", False)
    # Posa: si puntella davanti e la coda dentata martella il terreno tre volte, sempre piu' forte.
    do("posa", bow=".1:4 .24:12 .6:10 .8:0", nod=".1:0 .24:-10 .3:-4 .36:-12 .42:-4 .48:-12 .56:0 .75:0", tail=".06:10 .2:88 .26:-14 .34:92 .4:-16 .48:104 .55:-20 .64:14 .8:0", turn=".1:0 .2:13 .26:-3 .34:15 .4:-3 .48:18 .55:-5 .66:0", sink=".2:0 .26:5 .34:0 .4:6 .48:-2 .55:9 .66:0", y=".53:0 .57:0 .6:6 .65:0", quill=".2:4 .26:20 .34:4 .4:26 .48:4 .55:40 .75:0", bite=".2:.7 .26:1 .5:1 .56:.2 .64:0", out=".1:0 .2:-.4 .55:-.4 .7:0", lid=".25:0 .27:1 .32:0 .39:0 .41:1 .46:0 .54:0 .56:1 .66:0")
    # Chiama: pianta i piedi, e tutti gli aculei scattano dritti insieme; il muso ruggisce in su, la coda rulla.
    do("chiama", bow=".1:14 .24:16 .3:-12 .42:-5 .54:-13 .66:-5 .78:-13 .86:-8 1.0:6 1.14:0", nod=".1:4 .24:8 .3:-38 .42:-30 .54:-38 .66:-30 .78:-38 .86:-30 1.0:4 1.14:0", sink=".1:6 .24:11 .3:-5 .84:-3 1.0:6 1.12:0", quill=".2:-6 .24:-8 .3:74 .36:60 .84:66 .98:0", flare=".24:-3 .3:15 .36:11 .84:12 .98:0", gape=".22:0 .3:1.7 .84:1.6 .98:0", aim=".2:0 .3:-52 .42:-30 .54:-56 .66:-30 .78:-54 .96:0", hook=".2:0 .32:-90 .42:30 .54:-80 .66:30 .78:-80 .96:0", out=".24:-.2 .32:.35 .84:.3 .98:0", tail=".24:-10 .3:40 .4:6 .48:44 .56:6 .64:44 .72:6 .8:44 .98:0", x=".3:0 .34:-3 .4:2 .46:-3 .52:2 .58:-3 .64:2 .7:-3 .76:2 .84:0", lid=".28:0 .34:.7 .82:.7 .9:0")
    # Incita: abbassa la pala, raschia il terreno coi piedini come un toro, e da' due spinte: "dietro di me".
    do("incita", bow=".1:-6 .24:26 .5:24 .62:32 .72:22 .86:32 1.0:22 1.2:0", nod=".1:0 .24:-24 1.0:-22 1.2:0", sink=".2:8 1.0:8 1.2:0", x=".2:-8 .5:-10 .6:16 .7:4 .84:20 .98:8 1.24:0", f1_x=".22:0 .28:12 .34:-12 .4:12 .46:-12 .54:0", f1_y=".22:0 .26:8 .3:0 .36:0 .39:8 .42:0", quill=".2:0 .3:22 .5:14 .6:36 .72:16 .84:36 1.0:14 1.2:0", flare=".2:0 .6:7 1.0:4 1.2:0", tail=".2:30 .6:-10 .72:30 .84:-10 1.0:26 1.24:0", bite=".1:0 .22:.9 .5:.9 .58:0 .7:.8 .82:0 1.0:.3 1.1:0", gape=".54:0 .6:.9 .7:0 .8:0 .86:.9 1.0:0", out=".16:-.3 1.0:-.3 1.2:0", lid=".24:0 .3:.5 1.0:.5 1.1:0")
    # Colpito: pesa troppo per volare: scivola indietro a denti stretti, le file che sbattono una sull'altra, il muso schiacciato in basso.
    do("colpito", 0.95, x=".05:-16 .16:-30 .5:-28 .8:0", turn=".05:-8 .12:-11 .22:5 .32:-5 .42:4 .52:-3 .62:1 .7:0", bow=".05:-26 .13:-20 .24:30 .33:14 .43:30 .53:16 .7:4 .85:0", nod=".05:-26 .13:-10 .22:22 .46:16 .7:0", sink=".05:-4 .2:14 .48:12 .75:0", flare=".04:16 .12:-3 .3:0", quill=".04:44 .12:36 .22:-6 .46:-4 .7:0", bite=f".08:0 .16:1 .46:1 .5:.5 .54:1 .58:.4 .62:.9 .74:0", out=".04:.5 .14:-.6 .6:-.6 .8:0", hook=".04:-80 .14:60 .6:0", tail=".05:60 .16:-30 .5:-34 .8:0", lid=".04:0 .08:1 .5:1 .6:.4 .75:0", step=".5:0 .56:5 .78:5 .84:0")
    # Schiva: si spiaccica: i piedini si allargano, le placche si chiudono lisce, il colpo ci scivola sopra facendo scintille.
    do("schiva", sink=".04:-5 .12:26 .3:27 .4:-5 .5:0", bow=".04:-8 .12:22 .3:20 .4:-6 .5:0", nod=".04:6 .11:-8 .16:0 .21:-8 .26:0 .31:-8 .4:8 .5:0", turn=".04:-3 .12:2 .18:-1.5 .24:2 .3:-1.5 .4:-3 .5:0", bite=".04:0 .1:1 .32:1 .42:0", out=".04:0 .1:-.7 .3:-.7 .44:0", f1_x=".04:0 .12:16 .3:16 .42:0", f2_x=".04:0 .12:5 .3:5 .42:0", f3_x=".04:0 .12:-6 .3:-6 .42:0", f4_x=".04:0 .12:-14 .3:-14 .42:0", quill=".05:20 .12:-14 .3:-12 .4:26 .5:0", tail=".05:20 .13:-22 .3:-20 .4:30 .52:0", x=".05:3 .14:-7 .2:-4 .26:-8 .32:-5 .42:0", lid=".08:0 .11:1 .28:1 .34:0", parts=(each(SIDES, ".12:0 .15:7 .19:0", 0.03),))
    # Balza: sbatte la coda e si fa tirare indietro da lei: il sedere parte per primo, il muso atterra per ultimo.
    do("balza", tail="0:50 .06:-30 .14:-34 .28:40 .42:-10 .52:30 .64:0", y="0:0 .06:0 .16:26 .26:32 .36:14 .42:0", turn="0:-3 .07:4 .16:22 .26:15 .36:-3 .44:-9 .54:2 .64:0", bow="0:-6 .08:10 .2:24 .34:6 .44:-22 .56:8 .68:0", nod="0:0 .1:6 .22:-20 .36:-4 .46:16 .58:-4 .68:0", sink="0:6 .06:9 .16:-8 .32:-6 .43:12 .56:0", quill="0:0 .1:-6 .22:18 .36:4 .44:40 .6:0", gape=".1:0 .2:.8 .4:.8 .46:0", bite=".44:0 .48:.8 .56:0", aim=".06:0 .2:-60 .36:0 .46:-40 .6:0", hook=".06:0 .2:-70 .36:30 .48:-40 .62:0", step=".42:0 .46:7 .6:7 .66:0")
    # Cade: si impenna, cede davanti e si schianta sul muso; gli aculei restano dritti un attimo e poi si abbassano uno a uno, per ultima la coda.
    do("cade", bow=".08:-20 .2:-34 .3:-26 .42:34 .5:26 .58:31 1.0:31", nod=".08:-14 .22:-24 .42:-4 .5:4 .58:-2 1.0:-2", sink=".1:-3 .24:-4 .42:27 .5:22 .58:28 1.0:28", turn=".1:-6 .24:-10 .42:3 .5:-3 .62:-4 1.0:-4", f1_x=".28:0 .44:26 1.0:26", f2_x=".28:0 .44:10 1.0:10", f3_x=".3:0 .46:-8 1.0:-8", f4_x=".3:0 .46:-18 1.0:-18", f1=".28:0 .44:30 1.0:30", gape=".06:1.2 .3:1 .42:0", bite=".4:0 .46:.75 .52:.55 1.0:.62", out=".06:.3 .3:0 .44:1.0 .56:.85 1.0:.9", aim=".1:-40 .3:-10 .42:-76 1.0:-80", hook=".1:-80 .3:40 .44:-120 .56:-70 1.0:-96",
       parts=(each(QUILLS, ".08:30 .3:46 .42:58 .50:54 .56:-9 1.0:-9", 0.075), each(SIDES, ".3:0 .42:9 .50:8 .56:-3 1.0:-3", 0.075), each(TAIL, ".1:10 .3:20 .44:22 .74:18 .82:-13 .86:-8 .9:-12 1.0:-12", 0.015)), lid=".05:0 .1:.8 .2:.2 .36:.4 .46:1 1.0:1", x=".2:-6 .42:8 1.0:8")
    end = last(made["cade"])
    rise = {name: end[f"{name}.giro"] for name in QUILLS + SIDES + TAIL}
    # Si rialza: le mascelle si chiudono sul terreno, i piedini tornano sotto uno a uno, si tira su e si scrolla gli aculei da davanti a dietro.
    made["si_rialza"] = act(b, 1.5, (), bow="0:31 .2:31 .36:38 .7:14 .9:-12 1.05:4 1.5:0", nod="0:-2 .2:-2 .36:-14 .6:6 .9:-12 1.1:4 1.5:0", sink="0:28 .24:28 .4:24 .5:26 .66:12 .8:14 .98:-4 1.15:0", turn="0:-4 .16:-4 .4:2 .7:-2 .95:0", f1_x="0:26 .3:26 .4:0", f1="0:30 .3:30 .4:0", f1_y="0:0 .3:0 .35:9 .4:0", f2_x="0:10 .42:10 .5:0", f2_y="0:0 .42:0 .46:7 .5:0", f3_x="0:-8 .52:-8 .6:0", f3_y="0:0 .52:0 .56:7 .6:0", f4_x="0:-18 .62:-18 .72:0", f4_y="0:0 .62:0 .67:8 .72:0",
                            bite="0:.62 .2:.62 .32:1 .7:1 .88:0", gape=".84:0 .96:.8 1.2:0", out="0:.9 .16:.9 .34:-.6 .84:-.6 1.0:0", aim="0:-80 .16:-80 .4:-20 .9:0", hook="0:-96 .16:-96 .4:0 .95:-50 1.15:20 1.4:0", lid="0:1 .18:1 .26:.3 .36:.9 .5:.4 .85:0", x="0:8 .4:8 .8:0",
                            parts=({name: f"0:{v:.2f} .5:{v:.2f} .85:0" for name, v in rise.items()}, rattle(0.92, 34, 0.045)))
    # Stanco: la pancia per terra, la mascella appoggiata, la lingua stesa davanti, gli aculei molli.
    do("stanco", 3.0, loop=True, sink=wave(3.0, 0.0, 2, 19.0), bow=wave(3.0, 0.12, 2, 17.0), nod=wave(2.5, 0.25, 1, -4.0), turn=wave(0.8, 0.4, 2), f1_x=12.0, f4_x=-9.0, bite=wave(0.05, 0.1, 2, 0.12), out=wave(0.05, 0.2, 2, 0.40), aim=wave(3.0, 0.2, 2, -38.0), hook=wave(12.0, 0.3, 2, -70.0), x=wave(2.0, 0.35, 1), quill=wave(3.0, 0.1, 2, -11.0), flare=wave(1.0, 0.1, 2, -2.0), tail=wave(4.0, 0.3, 2, -24.0), lid="0:.55 1.3:.7 1.6:1 2.0:1 2.3:.55 3.0:.55")
    # Teme: mezza palla: la testa sotto, la coda sopra, gli aculei fuori che tremano tutti; ogni tanto guarda da sotto.
    shake = lambda v, late=0.0, times=18: lambda p: v * np.sin(TAU * times * np.asarray(p) + late)
    do("teme", 1.6, loop=True, bow=["0:40 .6:40 .76:28 1.05:26 1.16:42 1.6:40", shake(0.7)], nod=["0:22 .6:22 .76:4 1.05:6 1.16:24 1.6:22", shake(1.0, 1.0)], sink=[10.0, shake(0.9)], x=[-10.0, shake(1.2)], turn=6.0, bite=1.0, out=-0.7, quill=[44.0, shake(4.0, 0.7)], flare=[6.0, shake(1.2)], tail=[74.0, shake(3.0, 0.4)], f1_x=-6.0, f4_x=6.0, lid="0:.8 .6:.8 .7:0 1.06:0 1.14:.8 1.6:.8")
    # Pronto: macina forte, raspa coi piedini a turno, gli aculei che pulsano: un motore al minimo.
    do("pronto", 1.2, loop=True, pace=2, step=5.0, bow=wave(4.0, 0.0, 2, 12.0), nod=wave(4.0, 0.3, 4, -12.0), sink=wave(2.5, 0.1, 4, 5.0), x=wave(3.0, 0.2, 2, 2.0), turn=wave(1.0, 0.0, 4), bite=lambda p: 0.4 - 0.4 * np.cos(TAU * 4 * p), quill=wave(9.0, 0.0, 2, 20.0), flare=wave(2.0, 0.0, 2, 4.0), tail=wave(18.0, 0.25, 2, 24.0), hook=wave(50.0, 0.1, 2, -10.0), aim=wave(10.0, 0.3, 2, -16.0))
    # Esulta: pesta: due saltelli pesanti da una parte e dall'altra, gli aculei che suonano, la coda che scodinzola.
    do("esulta", y=".08:0 .16:18 .24:0 .29:0 .36:14 .42:0", turn=".08:0 .16:-9 .24:2 .36:8 .44:-2 .52:0", sink=".07:9 .15:-5 .25:12 .36:-4 .44:10 .56:0", bow=".08:8 .17:-18 .26:12 .36:-8 .46:6 .56:0", nod=".08:0 .16:-18 .26:10 .36:-16 .46:4 .56:0", gape=".08:0 .15:1.3 .38:1.2 .48:0", bite=".22:0 .25:.7 .29:0", quill=".08:-4 .17:44 .26:10 .36:46 .46:12 .58:0", tail=".06:0 .13:50 .21:-10 .3:54 .38:-10 .47:40 .58:0", aim=".08:0 .17:-60 .27:10 .37:-56 .5:0", hook=".08:0 .17:-90 .27:50 .37:-90 .52:0")
    # Trionfa: si alza sulla coda come un orso, gli aculei si aprono dalla coda al muso, la lingua fa il giro; poi ricade e tutto rimbomba.
    do("trionfa", turn=".1:4 .28:-26 .4:-30 .64:-28 .76:5 .86:-2 .96:0", bow=".1:14 .28:-20 .44:-28 .56:-18 .66:-26 .76:22 .88:-6 1.0:0", nod=".1:6 .3:-16 .44:-24 .56:-14 .66:-24 .77:14 .9:-4 1.0:0", sink=".1:10 .28:-4 .66:-4 .77:15 .88:-3 1.0:0", parts=(each(QUILLS[::-1], ".2:0 .3:84 .7:76 .78:10 .84:26 .98:0", 0.03),), flare=".2:0 .4:8 .7:7 .78:0", tail=".12:20 .3:-22 .68:-20 .78:44 .92:0", gape=".2:0 .32:1.7 .7:1.6 .77:0", bite=".75:0 .79:.9 .88:0", out=".2:0 .34:.4 .68:.4 .78:-.2 .9:0", aim=".2:0 .32:-90 .42:-20 .52:-90 .62:-30 .7:-80 .84:0", hook=".2:0 .32:-110 .42:60 .52:-110 .62:60 .7:-60 .84:0", f1_x=".2:0 .32:10 .4:-4 .48:10 .56:-4 .64:8 .74:0", y=".79:0 .84:5 .89:0", lid=".34:0 .4:.8 .64:.8 .7:0")
    # Sussulta: gli aculei scattano fuori tutti insieme, la bocca si serra di colpo; poi li abbassa piano, uno per volta, sospettosa.
    do("sussulta", y=".03:0 .08:9 .13:0", x=".05:-2 .1:-9 .36:-8 .54:0", turn=".03:0 .08:-5 .14:2 .2:0", sink=".08:-6 .15:9 .36:7 .54:0", bow=".08:-16 .15:12 .36:10 .54:0", nod=".08:-10 .15:-4 .26:6 .34:-6 .54:0", parts=(each(QUILLS, ".03:0 .07:60 .16:50 .2:46 .3:0", 0.05), each(TAIL, ".03:0 .07:24 .22:18 .38:0", 0.02)), flare=".03:0 .07:12 .2:8 .4:0", bite=".05:0 .09:1 .36:1 .5:0", out=".04:.1 .09:-.7 .36:-.6 .54:0", lid=".12:0 .15:1 .19:0 .36:0", step=0.0)
    made["teme"]["slow"] = (0.42, sorted({k.split(".")[0] for k in made["teme"]["tracks"]} - {"body"}))      # e' lungo: si chiude una piastra dopo l'altra, senza scatti
    return stride(made, cammina=66.0, incede=122.0, corre=130.0, carica=350.0)
