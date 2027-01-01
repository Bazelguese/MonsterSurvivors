"""Chitone, stadio 2: la colonna. Un periscopio di placche: si allunga e si accorcia scorrendo dentro se stesso, guarda dall'alto con
calma, e le placche si aprono a una a una quando respira o s'arrabbia. La base striscia, la colonna decide.
morde = la lingua frusta in avanti e RASCHIA all'indietro; piomba = parte come un razzo e ricade come un martello; soffia = si inarca,
gonfia la pancia, sputa; posa = si china e lecca la terra; chiama = tutto lungo e aperto a pigna; incita = fa da ombrello; schiva =
periscopio giu'; balza = una molla; cade = la torre che cede e resta di fianco, la lingua fuori; teme = mezzo ritirato, sbircia.

  up = si allunga (+) o si ritira (-), in pixel, lungo la colonna; bow = si piega in avanti (gradi in tutto); nod = la testa da sola;
  sway = si piega a esse; fan = le placche si aprono (gradi); lag = quanto tarda ognuna; tail = la coda si alza; shut = la bocca si
  chiude (0-1), wide = si spalanca; out = la lingua piu' lunga (+) o tirata dentro (-); aim = dove va la lingua (0 = penzola, -90 = dritta
  avanti); bend = quanto si arriccia; puff = la pancia gonfia; creep = quanto ondeggia la base, waves = quante onde."""

import numpy as np

import rig_chiton
from rig_chiton import TIMES, each, last
from rig_float import stride
from rig_four import TAU, curve, layers
from rig_moves import wave

COLUMN = ["c5", "c4", "c3", "c2", "c1"]
PLATES = ["p5", "p4", "p3", "p2", "p1"]
TAIL = ["p6", "p7", "p8", "tip"]
BASE = ["k1", "k2", "k3", "k4"]
LICK = ["g1", "g2", "g3", "g4"]
TOP = PLATES[::-1] + TAIL


def act(b, s, beats=None, loop=False, waves=1, late=0.0, parts=(), **how):
    how = layers(how, *parts)
    c = lambda name, base=0.0: curve(s, how.pop(name, base), loop)
    n = len(curve(s, 0.0, loop))
    p = np.linspace(0, 1, n)
    up, bow, nod, sway, fan, tail = (c(name) for name in ("up", "bow", "nod", "sway", "fan", "tail"))
    shut, wide, out, aim, bend, puff, creep = (c(name) for name in ("shut", "wide", "out", "aim", "bend", "puff", "creep"))
    lag = lambda v, d: np.interp((p - d / s) % 1.0 if loop else np.maximum(p - d / s, 0), p, v)
    add = lambda name, v: how.__setitem__(name, [how[name], v] if name in how else v)
    extra = curve(s, how.get("c5", 0.0), loop)
    lean = curve(s, how.get("turn", 0.0), loop) + curve(s, how.get("roll", 0.0), loop)
    for i, bone in enumerate(COLUMN):
        # Ogni pezzo scorre lungo la colonna com'e' piegata adesso.
        slide = 0.2 * lag(up, late * i)
        add(f"{bone}_x", slide * np.sin(np.radians(lean)))
        add(f"{bone}_y", slide * np.cos(np.radians(lean)))
        turn = 0.2 * lag(bow, late * i) + sway * np.sin(TAU * (i + 0.5) / 5.0)
        add(bone, turn)
        lean = lean + turn + (extra if bone == "c5" else 0.0)
        add(f"{bone}_largo", lag(puff, 0.02 * i))
    add("head", nod)
    lean = lean + nod
    for i, bone in enumerate(TOP):
        add(bone, lag(fan, 0.018 * (i % 5)) * (1.0 if i < 5 else 0.16))      # la coda e' una catena: li' gli angoli si sommano
    for bone, share, wait in zip(TAIL, (0.16, 0.26, 0.30, 0.55), (0.0, 0.03, 0.06, 0.10)):
        add(bone, share * lag(tail, wait))
    add("jaw_lungo", 0.10 * wide - 0.52 * shut)
    add("jaw_largo", 0.04 * wide - 0.21 * shut)
    for fang, way in (("ff", -1.0), ("fn", 1.0)):
        add(fang, 13.0 * way * wide)
        add(f"{fang}_y", 2.0 * wide)
    # La lingua parte dalla gola e passa davanti alla mandibola: puo' andare avanti quanto vuole, mai indietro oltre il labbro.
    way = np.full(n, 0.0)
    for i, bone in enumerate(LICK):
        long = np.maximum(np.maximum(lag(out, 0.01 * i), -0.7) - 0.55 * shut, -0.9)
        add(f"{bone}_lungo", long)
        # Ritirata si stringe anche, se no resterebbe una striscia larga fuori dalla bocca.
        add(f"{bone}_largo", 0.4 * long - 0.16 * np.clip(out, 0, 2) - 0.72 * np.clip(-long / 0.9, 0, 1) ** 2)
        wish = way + (aim - 0.55 * lean if i == 0 else lag(bend, 0.018 * i) / 3.0)
        kept = 3.0 - 3.0 * np.logaddexp(0.0, (3.0 - wish) / 3.0)
        add(bone, kept - way)
        way = kept
    for i, bone in enumerate(BASE):
        add(f"{bone}_y", 0.5 * creep * (1 + np.sin(TAU * (waves * p - 0.24 * i))))
        add(f"{bone}_x", 0.45 * creep * np.sin(TAU * (waves * p - 0.24 * i - 0.25)))
    return rig_chiton.act(b, s, beats, loop, **how)


def clips(b):
    made = {}

    def do(title, s=None, loop=False, **how):
        seconds, beats = TIMES.get(title, (s, None))
        made[title] = act(b, s or seconds, beats, loop, **how)
    clack = lambda at, v=16, gap=0.03: each(TOP[:8], f"{at:.3f}:0 {at + 0.05:.3f}:{v} {at + 0.12:.3f}:0", gap)
    # Fermo: respira a placche che si aprono una dopo l'altra, dal basso; poi il periscopio sale, guarda, e torna giu'.
    do("fermo", 4.6, loop=True, up="0:0 .8:-6 1.7:0 2.2:20 3.0:22 3.6:-4 4.6:0", bow="0:0 .8:4 1.7:-3 2.2:-10 2.6:9 3.0:12 3.6:2 4.6:0", nod="0:0 2.2:-4 2.6:-10 3.0:6 3.5:0 4.6:0", late=0.05, puff=wave(0.05, 0.0, 2), tail=wave(16.0, 0.2, 2, 2.0), creep=1.2,
       parts=(each(PLATES + TAIL[:3], "0:0 .5:7 1.0:0 1.9:0 4.6:0", 0.09), each(PLATES + TAIL[:3], "0:0 2.9:0 3.4:9 4.0:0 4.6:0", 0.06)), out=wave(0.07, 0.1, 2), aim=wave(5.0, 0.3, 2), bend="0:0 1.0:8 2.3:-34 2.7:20 3.1:-30 3.6:6 4.6:0", lid="0:0 1.3:0 1.37:1 1.47:0 3.2:0 3.28:1 3.38:0 4.6:0")
    # Cammina: la base si tira avanti a onde, la colonna resta indietro, poi recupera scorrendo.
    do("cammina", 1.2, loop=True, waves=2, creep=6.0, up=wave(9.0, 0.0, 1, -4.0), bow=wave(9.0, 0.25, 1, 7.0), nod=[wave(-5.0, 0.3, 1, -5.0), wave(5.0, 0.15, 2)], late=0.06, x=wave(4.0, 0.1, 1), turn=wave(1.8, 0.45, 2), tail=wave(16.0, 0.4, 1), fan=wave(3.0, 0.2, 1, 3.0), bend=wave(16.0, 0.5, 1), aim=wave(7.0, 0.3, 1))
    # Corre: china in avanti come un ariete, le placche che sbattono all'indietro, la lingua al vento.
    do("corre", 0.56, loop=True, waves=1, creep=11.0, up=wave(12.0, 0.0, 1, -16.0), bow=wave(9.0, 0.2, 1, 46.0), nod=wave(-6.0, 0.35, 1, -30.0), late=0.03, turn=wave(3.0, 0.1, 1), y=wave(3.0, 0.4, 1, 3.0), x=wave(5.0, 0.3, 1), tail=wave(24.0, 0.45, 1, 14.0), out=0.12, aim=wave(14.0, 0.2, 1, -22.0), bend=wave(40.0, 0.4, 1, -14.0),
       parts=(each(PLATES + TAIL[:3], wave(9.0, 0.0, 1, 10.0), 0.09),))
    # Galoppa: una molla: si chiude tutta, scatta lunga in avanti, resta in aria, ricade e si richiude.
    do("molleggia", 0.5, loop=True, up="0:-56 .07:-62 .16:22 .27:26 .38:-6 .46:-46 .5:-56", y="0:0 .08:0 .17:30 .26:44 .36:26 .44:0 .5:0", bow="0:26 .08:34 .17:22 .3:12 .4:34 .5:26", nod="0:-18 .1:-20 .2:-26 .32:-4 .42:-20 .5:-18", turn="0:0 .08:-3 .17:16 .28:8 .4:-9 .5:0", late=0.0, fan="0:2 .1:0 .2:16 .3:22 .42:4 .5:2", tail="0:0 .1:20 .22:-34 .34:20 .44:26 .5:0", out=0.1, aim="0:0 .15:30 .3:-20 .42:-6 .5:0", bend="0:0 .16:34 .3:-24 .5:0", shut="0:.3 .1:.4 .22:0 .36:0 .5:.3", creep=0.0)
    # Morde: si tira indietro con la lingua dentro, FRUSTA lunghissima in avanti fino a terra, e la trascina indietro raschiando; tutte le placche s'alzano.
    do("raschia", up=".1:-6 .3:-26 .38:-30 .46:14 .6:6 .74:-20 .92:-6 1.08:0", bow=".08:4 .28:-34 .38:-38 .46:46 .56:42 .74:-4 .86:-14 1.05:0", nod=".1:0 .3:-10 .46:-22 .58:-10 .74:14 .9:4 1.05:0", late=0.0, x=".2:-8 .38:-14 .46:22 .6:18 .76:-12 1.0:0", out=".12:0 .3:-.6 .4:-.6 .46:1.25 .56:1.3 .66:.95 .76:.3 .9:.1 1.05:0", aim=".2:0 .36:20 .45:-66 .54:-50 .66:-6 .76:30 .9:-8 1.05:0", bend=".2:0 .38:40 .46:-26 .54:-10 .66:46 .78:40 .92:-10 1.05:0",
       shut=".12:0 .28:.8 .39:.8 .45:0", wide=".4:0 .46:1.2 .7:.8 .86:0", fan=".1:0 .36:-3 .47:4 .56:20 .76:24 .95:0", tail=".2:10 .38:30 .47:-26 .6:16 .8:0", lid_near=".6:0 .66:.7 .76:.7 .84:0", lid_far=".6:0 .66:.7 .76:.7 .84:0")
    # Piomba: si ritira tutta nella base, parte come un razzo e in cima si piega: ricade come un martello sul bersaglio.
    do("piomba", up=".1:-30 .27:-84 .3:-84 .36:16 .5:10 .62:4 .69:-8 .84:-4 1.0:-30 1.18:6 1.34:0", y=".29:0 .38:44 .47:56 .56:44 .68:0", x=".12:10 .3:14 .4:-10 .52:-16 .68:20 .8:26 .92:16 1.15:-8 1.34:0", turn=".12:3 .3:4 .38:-12 .5:-16 .6:3 .66:4 .74:0 1.0:0", bow=".2:10 .3:14 .38:-16 .5:-26 .6:40 .68:104 .74:92 .8:100 .92:98 1.1:26 1.22:-8 1.36:0", nod=".3:0 .5:-14 .6:4 .67:-46 .74:-36 .92:-44 1.1:-10 1.3:0", late=0.0, shut=".12:.4 .3:.8 .38:.2 .6:.2 .69:0", wide=".66:0 .7:1 .8:.2 .95:0",
       fan=".3:-2 .4:2 .52:8 .66:4 .7:26 .8:10 .95:3 1.1:0", tail=".25:30 .36:-36 .55:-20 .68:50 .8:10 1.0:0", out=".3:-.4 .5:0 .62:-.55 .9:-.5 1.06:0", aim=".5:0 .66:-88 .92:-84 1.1:0", bend=".5:0 .66:-6 .76:-30 .86:6 1.1:0", lid=".64:0 .69:1 .78:1 .86:0")
    # Soffia: si inarca all'indietro, la pancia si gonfia dal basso in su, e sputa tutto d'un colpo con la colonna che scatta.
    do("soffia", up=".1:-4 .24:10 .3:12 .36:18 .5:2 .8:-4 1.0:0", bow=".06:4 .22:-46 .3:-52 .35:30 .44:22 .56:26 .8:-6 1.0:0", nod=".1:0 .24:-10 .3:-14 .35:-34 .5:-26 .75:0", late=0.0, x=".24:-10 .3:-14 .35:18 .44:-4 .6:-2 .85:0", parts=(each(COLUMN, ".06:0 .22:.34 .3:.36 .37:-.10 .5:0", 0.012, channel="_largo"),), shut=".1:0 .2:1 .31:1 .345:0", wide=".32:0 .35:1.9 .56:1.6 .75:0", out=".18:0 .3:-.6 .35:-.45 .56:-.3 .75:0", aim=".3:0 .36:-40 .56:-30 .75:0",
       fan=".2:0 .3:-3 .36:18 .5:24 .62:20 .85:0", tail=".2:-10 .3:-20 .36:44 .55:20 .8:0", lid=".2:0 .25:.8 .31:.8 .35:0")
    # Posa: si china a pescare la terra e la lecca avanti e indietro, tre passate, la coda in aria.
    do("posa", up=".1:-6 .3:-14 .6:-14 .8:4 1.0:0", bow=".08:-8 .26:74 .6:78 .82:-6 1.0:0", nod=".1:0 .28:-46 .6:-44 .82:4 1.0:0", late=0.006, x=".2:0 .34:8 .42:-3 .5:9 .58:-3 .66:6 .85:0", out=".14:0 .3:.12 .6:.14 .75:0", aim=".2:0 .33:-54 .42:-14 .5:-56 .58:-14 .66:-46 .82:0", bend=".2:0 .33:-20 .42:24 .5:-24 .58:24 .66:0", tail=".1:0 .3:54 .42:36 .5:60 .58:40 .7:0", fan=".2:0 .32:8 .6:8 .75:0", lid=".28:0 .34:.5 .6:.5 .68:0")
    # Chiama: tutta lunga, il muso al cielo, le placche spalancate come una pigna, e dondola.
    do("chiama", up=".1:-24 .28:30 .5:20 .7:30 .88:22 1.04:-12 1.2:0", bow=".08:10 .28:-32 .44:-20 .6:-38 .76:-22 .9:-30 1.06:6 1.2:0", nod=".1:6 .28:-50 .4:-28 .54:-52 .66:-28 .8:-52 .9:-34 1.04:6 1.2:0", x=".12:6 .28:-6 .42:6 .56:-7 .7:6 .84:-6 1.0:3 1.15:0", turn=".12:2 .28:-4 .42:2 .56:-4 .7:2 .84:-4 1.0:0", late=0.01, fan=".12:0 .3:34 .42:22 .54:36 .66:22 .78:36 .9:24 1.02:-2 1.12:0", wide=".2:0 .3:1.5 .88:1.4 1.02:0", out=".2:0 .32:.4 .86:.4 1.02:0", aim=".2:0 .32:-46 .46:-20 .6:-50 .74:-20 .88:-44 1.04:0", bend=".2:0 .34:-46 .48:20 .62:-46 .76:20 .9:-30 1.04:0", tail=".2:0 .3:44 .4:8 .5:46 .6:8 .7:46 .8:8 .9:36 1.05:0", lid=".22:0 .3:.6 .84:.6 .92:0")
    # Incita: si china sopra chi ha davanti e apre le placche a ombrello: "sotto di me". Le tiene, poi le richiude a scatto.
    do("incita", up=".1:-10 .24:24 .6:28 1.0:24 1.2:-6 1.36:0", bow=".08:-14 .24:64 .4:58 .8:62 1.0:58 1.2:-4 1.4:0", nod=".1:0 .26:-12 .8:-18 1.0:-14 1.2:4 1.4:0", late=0.01, fan=".12:0 .28:44 .4:36 .8:40 1.0:38 1.1:-3 1.2:0", x=".2:0 .28:8 1.0:8 1.2:0", shut=".12:0 .24:.7 1.0:.7 1.16:0", tail=".2:0 .3:40 .55:28 .8:40 1.05:0", lid=".3:0 .36:1 .46:1 .52:0 1.2:0 1.25:1 1.33:0", creep=1.5)
    # Colpito: la testa schiocca all'indietro e il colpo scende giu' per le placche; si accorcia, dondola stordita, un occhio chiuso.
    do("colpito", 0.95, bow=".05:-58 .12:-66 .26:30 .42:-20 .6:14 .8:0", nod=".04:-34 .12:-26 .24:26 .4:-14 .6:8 .8:0", late=0.022, up=".05:14 .2:-52 .45:-44 .7:-10 .9:0", x=".05:-14 .14:-24 .5:-20 .8:0", turn=".05:-9 .13:-12 .24:3 .34:0", fan=".03:26 .14:30 .26:-3 .4:0", wide=".03:1.4 .2:.2 .3:0", out=".04:.4 .18:.7 .36:.1 .6:0", aim=".05:-50 .16:-20 .3:-24 .5:0", bend=".05:-60 .18:26 .32:-30 .5:0", lid_near=".03:0 .06:1 .6:1 .7:0", lid_far=".03:0 .06:1 .3:1 .38:.5 .6:.5 .7:0", tail=".05:50 .2:-20 .4:14 .6:0")
    # Schiva: periscopio giu'! Si ritira tutta di colpo, il colpo passa sopra, e rispunta guardando.
    do("schiva", up=".04:4 .12:-104 .32:-108 .42:14 .5:0", bow=".05:0 .13:-10 .32:-8 .42:10 .52:0", nod=".04:-8 .1:18 .17:4 .24:18 .31:4 .38:-14 .46:6 .53:0", x=".04:4 .12:-9 .2:-4 .28:-9 .36:-3 .43:5 .52:0", shut=".04:0 .11:1 .32:1 .41:0", out=".04:0 .1:-.4 .3:-.4 .42:.2 .52:0", fan=".05:0 .13:9 .3:9 .4:0", tail=".05:0 .14:-20 .32:-16 .42:30 .53:0", k1_x=".04:0 .13:8 .32:8 .42:0", k4_x=".04:0 .13:-8 .32:-8 .42:0", lid=".1:0 .14:.5 .3:.5 .36:0")
    # Balza: la base scatta indietro come una molla, la colonna resta avanti e la segue in ritardo, e frusta quando atterra.
    do("balza", y="0:0 .06:0 .16:34 .26:40 .34:24 .42:0", turn="0:0 .05:-6 .16:20 .24:26 .36:2 .43:-10 .54:4 .64:0", bow="0:10 .06:18 .2:40 .32:10 .43:-46 .54:16 .66:0", nod="0:0 .06:14 .16:-4 .28:-26 .38:-6 .44:12 .52:-18 .6:4 .68:0", up="0:-30 .06:-44 .16:16 .32:10 .44:-34 .56:6 .68:0", late=0.012, fan=".1:0 .2:14 .36:10 .45:24 .6:0", tail="0:0 .1:-40 .28:-20 .42:46 .56:0", aim=".06:0 .2:-50 .34:10 .46:-44 .6:0", bend=".06:0 .2:-40 .36:30 .48:-36 .62:0")
    # Cade: la torre cede a meta', gira su se stessa, e crolla in avanti; resta di fianco lunga distesa, la lingua fuori, le placche aperte.
    do("cade", up=".08:16 .2:-30 .34:-14 .56:4 1.0:0", bow=".08:-24 .2:-34 .32:-10 .46:20 .6:44 .68:36 .76:42 1.0:42", c5=".2:0 .34:4 .6:47 .68:42 .76:48 1.0:48", p5=".34:0 .6:-30 1.0:-30", p5_x=".34:0 .6:-15 1.0:-15", p4=".34:0 .6:-14 1.0:-14", p4_x=".34:0 .6:-6 1.0:-6", nod=".1:-26 .24:20 .4:14 .6:-70 .68:-56 .76:-66 1.0:-66", sway=".1:0 .22:20 .34:-14 .48:0 1.0:0", x=".2:-4 .4:-10 .6:-24 1.0:-24", shut=".1:0 .3:.2 .62:.6 1.0:.6", wide=".06:1.2 .2:.3 .4:0", out=".08:.3 .3:.1 .6:.35 .72:.75 1.0:.75", aim=".1:-30 .3:10 .52:-90 1.0:-90", bend=".1:-40 .3:30 .52:-20 .7:14 .8:-8 1.0:-4", fan=".06:20 .2:0 .56:4 .62:24 .72:10 1.0:12", tail=".1:40 .3:-20 .62:34 .76:-34 1.0:-40",
       lid=".05:0 .1:.7 .2:.2 .4:.4 .56:1 1.0:1")
    # Si rialza: la testa si stacca da terra, scrolla le placche, e la colonna risale un pezzo alla volta come un periscopio.
    made["si_rialza"] = act(b, 1.5, (), up="0:0 .2:0 .5:-70 .7:-74 1.05:16 1.25:-4 1.5:0", bow="0:42 .16:42 .34:44 .52:20 .74:4 1.05:-12 1.25:4 1.5:0", c5="0:48 .16:48 .4:20 .56:0", p5="0:-30 .16:-30 .5:0", p5_x="0:-15 .16:-15 .5:0", p4="0:-14 .16:-14 .5:0", p4_x="0:-6 .16:-6 .5:0", nod="0:-66 .16:-66 .34:-40 .5:-10 .6:14 .68:-14 .76:12 .9:0 1.5:0", x="0:-24 .2:-24 .56:0", shut="0:.6 .3:.6 .7:.6 1.0:0", out="0:.75 .1:.75 .34:-.2 .8:-.2 1.05:.1 1.3:0", aim="0:-90 .3:-88 .46:0", bend="0:-4 .16:-4 .4:0 1.05:-30 1.3:0", fan="0:12 .3:8 .56:0 .64:20 .72:0 1.0:8 1.2:0", tail="0:-40 .2:-40 .6:20 .9:0", lid="0:1 .16:1 .26:.4 .34:.8 .5:.3 .9:0")
    # Stanco: la colonna s'e' insaccata e pende in avanti, la testa bassa, la lingua che dondola quasi fino a terra.
    do("stanco", 3.0, loop=True, up=wave(6.0, 0.0, 2, -44.0), bow=wave(5.0, 0.05, 2, 44.0), nod=[wave(3.0, 0.15, 2, -6.0), wave(5.0, 0.6, 1)], x=wave(3.0, 0.4, 1, -3.0), turn=wave(1.2, 0.1, 3), late=0.05, puff=wave(0.07, 0.0, 2, 0.04), out=wave(0.07, 0.2, 2, 0.16), aim=wave(9.0, 0.3, 2, 8.0), bend=wave(14.0, 0.45, 2, -6.0), tail=wave(6.0, 0.3, 2, -44.0), fan=wave(3.0, 0.1, 2, 9.0), lid="0:.55 1.4:.7 1.65:1 2.0:1 2.3:.55 3.0:.55", creep=0.6)
    # Teme: s'e' ritirata nella base come in una buca, trema; ogni tanto il periscopio sale di un dito, guarda, e giu'.
    shake = lambda v, late=0.0, times=20: lambda p: v * np.sin(TAU * times * np.asarray(p) + late)
    do("teme", 1.7, loop=True, up="0:-92 .5:-92 .7:-58 1.0:-56 1.1:-94 1.7:-92", bow=["0:-8 .5:-8 .7:-14 .84:4 1.0:6 1.1:-8 1.7:-8", shake(0.8)], nod=["0:18 .5:18 .7:2 .84:-12 1.0:6 1.1:20 1.7:18", shake(1.4, 1.0)], x=[-8.0, shake(1.2)], shut=1.0, out=-0.3, fan=[-2.0, shake(1.6, 0.5)], tail=[-34.0, shake(3.0)], lid="0:.7 .5:.7 .64:0 1.02:0 1.1:.8 1.7:.7")
    # Pronto: una esse da cobra che oscilla, le placche socchiuse, la lingua che saggia l'aria.
    do("pronto", 1.2, loop=True, sway=wave(7.0, 0.0, 1, -13.0), up=wave(5.0, 0.2, 2, -10.0), bow=wave(6.0, 0.1, 1, 4.0), nod=wave(5.0, 0.6, 2, -4.0), turn=wave(1.8, 0.35, 2), x=wave(5.0, 0.15, 1, 3.0), fan=wave(5.0, 0.0, 2, 13.0), wide=wave(0.3, 0.2, 2, 0.5), out=wave(0.14, 0.1, 2, 0.1), aim=wave(14.0, 0.0, 2, -20.0), bend=wave(36.0, 0.25, 2, -10.0), tail=wave(20.0, 0.3, 2, 18.0), creep=2.0, waves=2)
    # Esulta: balla: la colonna fa l'onda da sotto a sopra mentre salta, la lingua gira in tondo.
    do("esulta", y=".09:0 .2:24 .3:22 .42:0", up=".08:-34 .2:22 .32:16 .43:-26 .55:0", sway=".06:0 .16:16 .28:-18 .4:14 .52:0", bow=".08:8 .2:-14 .34:10 .5:0", nod=".08:0 .2:-22 .32:8 .5:0", late=0.0, turn=".1:0 .2:-7 .32:7 .43:0", x=".08:0 .18:9 .3:-10 .42:4 .54:0", fan=".1:0 .2:22 .3:12 .4:20 .54:0", wide=".08:0 .18:1.2 .36:1 .5:0", out=".08:0 .2:.5 .38:.4 .52:0", aim=".08:0 .17:-70 .27:20 .36:-60 .52:0", bend=".08:0 .18:-60 .28:50 .38:-60 .54:0", tail=".08:0 .2:56 .3:0 .4:50 .56:0")
    # Trionfa: si raccoglie, poi sale altissima e le placche si aprono una alla volta dal basso, come una torre che sboccia; la lingua e' la bandiera.
    do("trionfa", y=".2:0 .3:20 .4:12 .48:0", up=".08:-30 .2:-80 .3:10 .44:30 .8:32 .96:-10 1.08:0", bow=".2:16 .34:-14 .5:-6 .64:-16 .78:-6 .96:4 1.08:0", nod=".2:12 .36:-40 .5:-22 .64:-44 .78:-24 .84:-40 .98:0", x=".1:0 .2:-8 .34:4 .48:-5 .62:5 .76:-5 .95:0", turn=".2:3 .32:-6 .42:3 .56:-3 .7:3 .84:-2 .95:0", late=0.0, parts=(each(PLATES, ".3:0 .38:46 .46:32 .8:34 .9:0", 0.07), each(TAIL[:3], ".24:0 .34:8 .8:6 .92:0", 0.03)), shut=".1:0 .2:.8 .3:0", wide=".3:0 .4:1.4 .8:1.3 .95:0", out=".3:0 .42:.7 .82:.7 .98:0", aim=".3:0 .42:-60 .82:-60 1.0:0", bend=".3:0 .42:-70 .52:20 .62:-70 .72:20 .82:-60 1.0:0", tail=".2:-30 .36:44 .5:14 .64:44 .8:14 1.0:0", lid=".4:0 .46:.8 .8:.8 .88:0")
    # Sussulta: singhiozza: scende di mezzo metro in due scatti, le placche che si serrano, poi rispunta piano.
    do("sussulta", up=".04:16 .1:-34 .15:-24 .21:-66 .36:-62 .52:0", bow=".05:-18 .12:6 .22:-10 .36:-8 .54:0", nod=".05:-20 .1:14 .15:-4 .2:14 .28:2 .38:-8 .54:0", y=".08:0 .11:9 .15:0 .19:0 .22:7 .26:0", x=".05:-4 .12:-12 .38:-10 .54:0", shut=".04:0 .1:.9 .36:.9 .5:0", fan=".04:18 .1:-3 .15:10 .21:-3 .4:0", out=".04:.2 .1:-.4 .38:-.3 .52:0", tail=".05:50 .14:-26 .36:-20 .52:0", lid=".08:0 .11:1 .15:0 .2:1 .26:0")
    return stride(made, cammina=62.0, corre=150.0, molleggia=480.0)
