"""Elefante, stadio 2: una montagna che cammina. Appoggia le nocche come un gorilla, sposta un peso alla volta e ci mette tempo; la
pancia arriva sempre dopo. La proboscide invece non sta mai ferma: annusa, fruga, si gratta, come se fosse di un altro.
Le mani a terra le tiene ferme rig_elephant.plant: near e far qui sotto sono le due mani."""

import numpy as np

from rig_elephant import plant
from rig_float import off_ground
from rig_four import TAU, book, follow, gait, layers, rise
from rig_moves import keys, wave

NEAR, FAR = ("an1", "an2", "an3"), ("af1", "af2", "af3")


def nose(way, open_=0.0, lag=0.03):
    """La proboscide. way = gradi alla radice (+ = verso se'... in giu', - = avanti e in su); open_ = quanto e' dritta (0 = a gancio, 1 = tesa)."""
    return layers(follow({"trunk1": 1.0}, way), follow({"trunk2": 34.0, "trunk3": 64.0, "trunk4": 44.0}, open_, lag))


def flap(how, far=None, lag=0.03):
    """Le orecchie, + = in su."""
    return {**follow({"ear_near": 0.7, "ear_near2": 0.35}, how, lag), **follow({"ear_far": -0.6}, how if far is None else far, lag)}


def clips(r, bones, picture):
    made, do = book(r)
    near = lambda title, fore, high=0.0, hold=1.0, **how: plant(made[title], bones, NEAR, fore, high, hold, floor=231.0, elbow=1.0, **how)
    far = lambda title, fore, high=0.0, hold=1.0, **how: plant(made[title], bones, FAR, fore, high, hold, floor=220.0, elbow=-1.0, **how)

    # Fermo: respira piano, enorme. La proboscide si annoia: annusa per terra, sale, gli da' un colpetto in fronte. Lui chiude l'occhio.
    do("fermo", 6.4, loop=True, **layers({"chest_lungo": wave(0.018, 0.0, 2), "belly_x": wave(-2.0, 0.1, 2), "belly_y": wave(1.5, 0.15, 2)}, {"head": "0:0 1.2:0 2.0:7 2.9:7 3.7:-2 4.1:-2 4.18:5 4.4:-3 4.8:0 6.4:0"}), y=wave(1.5, 0.0, 2, -1.5), rear=wave(0.8, 0.2, 1),
       **nose("0:0 1.2:0 1.9:16 2.3:6 2.6:18 2.9:8 3.6:-34 4.0:-44 4.12:-26 4.24:-48 4.6:-20 5.2:4 5.7:0", "0:0 1.2:0 1.9:.75 2.9:.7 3.5:0 4.0:-.5 4.12:-.35 4.24:-.55 4.7:.1 5.4:0"), **flap([wave(3.0, 0.1, 2), "0:0 3.0:0 3.1:16 3.24:-8 3.4:0 4.1:0 4.2:14 4.34:-6 4.5:0"]), an1=wave(2.0, 0.2, 2), an2=wave(-3.0, 0.3, 2), af1=wave(-2.0, 0.3, 2), cloth=wave(2.0, 0.2, 2), lid="0:0 2.4:0 2.5:1 2.6:0 4.08:0 4.14:1 4.5:1 4.62:0")
    # Va: sulle nocche. Una mano, il piede opposto, l'altra mano: il peso passa di qua e di la' e la pancia lo segue.
    step = lambda p, start, on, long, high: (np.where((q := (p - start) % 1.0) < on, long * (0.5 - q / on), long * (-0.5 + np.clip((q - on) / (1 - on), 0, 1) ** 1.0 * 1.0)), np.where(q < on, 0.0, high * np.sin(np.pi * np.clip((q - on) / (1 - on), 0, 1))))
    made["cammina"] = gait(r, 1.7, (0.55, 0.05), 0.66, 40.0, (9.0, 7.0), curl=10.0, late=0.8, y=lambda p: -19.0 + 3.0 * np.sin(TAU * (2 * p + 0.1)), roll=wave(3.0, 0.15, 1, 6.0), chest=wave(3.0, 0.3, 1, 2.0), head=wave(4.0, 0.35, 2, 2.0), belly_y=wave(3.5, 0.3, 2), belly=wave(4.0, 0.3, 1), cloth=wave(9.0, 0.3, 2), **nose(wave(9.0, 0.3, 1, 8.0), wave(0.18, 0.5, 1, 0.2)), **flap(wave(6.0, 0.35, 2)))
    near("cammina", lambda p: 34.0 + step(p, 0.0, 0.66, 40.0, 0)[0], lambda p: step(p, 0.0, 0.66, 40.0, 15.0)[1], tilt=lambda p: -0.9 * step(p, 0.0, 0.66, 40.0, 15.0)[1])
    far("cammina", lambda p: 6.0 + step(p, 0.5, 0.66, 40.0, 0)[0], lambda p: step(p, 0.5, 0.66, 40.0, 13.0)[1], tilt=lambda p: -0.9 * step(p, 0.5, 0.66, 40.0, 13.0)[1])
    # Corre: carica a testa bassa, le nocche che picchiano a turno come martelli.
    made["corre"] = gait(r, 0.72, (0.55, 0.05), 0.46, 54.0, (16.0, 11.0), curl=20.0, late=0.8, y=lambda p: -15.0 + 7.0 * np.sin(TAU * (2 * p + 0.02)), roll=wave(4.0, 0.15, 1, 13.0), chest=wave(4.0, 0.3, 1, 4.0), head=wave(5.0, 0.35, 2, 4.0), belly_y=wave(7.0, 0.3, 2), belly=wave(6.0, 0.3, 1), cloth=wave(14.0, 0.3, 2, -14.0), **nose(wave(10.0, 0.3, 2, -14.0), wave(0.12, 0.5, 2, 0.05)), **flap(wave(14.0, 0.35, 2, -12.0), wave(14.0, 0.35, 2, 4.0)))
    near("corre", lambda p: 44.0 + step(p, 0.0, 0.46, 60.0, 0)[0], lambda p: step(p, 0.0, 0.46, 60.0, 30.0)[1], tilt=lambda p: -1.0 * step(p, 0.0, 0.46, 60.0, 30.0)[1])
    far("corre", lambda p: 10.0 + step(p, 0.5, 0.46, 60.0, 0)[0], lambda p: step(p, 0.5, 0.46, 60.0, 26.0)[1], tilt=lambda p: -1.0 * step(p, 0.5, 0.46, 60.0, 26.0)[1])
    # Galoppa: butta avanti tutte e due le mani insieme, ci passa sopra con tutto il corpo e atterra di piedi: una frana che rimbalza.
    # Il giro: 0 = le mani toccano; 0.45 = si staccano; 0.5 = i piedi toccano; 0.95 = i piedi spingono.
    hands = lambda p, late=0.0: step(p, late, 0.3, 94.0, 38.0)
    feet = lambda p, late=0.0: step(p, 0.5 + late, 0.28, 88.0, 20.0)
    do("galoppa", 0.6, loop=True, y=lambda p: -6.0 + 13.0 * np.sin(TAU * (p - 0.05)), roll=lambda p: 13.0 + 15.0 * np.cos(TAU * (p - 0.05)), chest=lambda p: 7.0 * np.cos(TAU * (p - 0.12)), head=lambda p: -6.0 - 13.0 * np.cos(TAU * (p - 0.12)), belly_y=lambda p: -9.0 * np.sin(TAU * (p - 0.2)), belly_x=lambda p: 5.0 * np.sin(TAU * (p - 0.1)), cloth=lambda p: -16.0 + 18.0 * np.sin(TAU * (p - 0.2)),
       hn_x=lambda p: 6.0 + feet(p)[0], hn_y=lambda p: feet(p)[1], hf_x=lambda p: 10.0 + feet(p, 0.05)[0], hf_y=lambda p: 0.65 * feet(p, 0.05)[1], hn_g=lambda p: -1.1 * feet(p)[1], hf_g=lambda p: -1.1 * feet(p, 0.05)[1], **nose(lambda p: -18.0 + 18.0 * np.sin(TAU * (p - 0.15)), lambda p: 0.15 + 0.2 * np.sin(TAU * (p - 0.25))), **flap(lambda p: -8.0 + 22.0 * np.sin(TAU * (p - 0.25)), lambda p: 4.0 + 20.0 * np.sin(TAU * (p - 0.25))))
    near("galoppa", lambda p: 52.0 + hands(p)[0], lambda p: hands(p)[1], tilt=lambda p: -1.2 * hands(p)[1])
    far("galoppa", lambda p: 14.0 + hands(p, 0.06)[0], lambda p: hands(p, 0.06)[1], tilt=lambda p: -1.2 * hands(p, 0.06)[1])
    made["galoppa"]["stride"] = 313.0
    # Colpisce: il braccio sale piano, piano, sopra la testa... e cade come un tronco. Poi resta li', appoggiato, prima di tirarsi su.
    do("morde", an1=".1:-40 .24:-200 .34:-246 .4:-240 .46:-74 .5:-70 .74:-66 1.0:-10 1.15:0", an2=".1:-40 .24:40 .34:76 .4:66 .46:-4 .5:0 .74:-4 1.0:0", show_fist_lungo="0:0 .13:0 .131:1 1.0:1 1.001:0", an3=".2:10 .34:14 .46:10 .74:6 1.0:0", an1_lungo=".3:0 .46:.12 .74:.08 .95:0", an2_lungo=".3:0 .46:.14 .74:.08 .95:0", rear=".34:9 .4:6 .46:0 1.0:0", roll=".3:0 .38:-4 .46:27 .52:31 .74:27 1.0:3 1.12:0", chest=".34:-8 .46:14 .74:12 1.0:0", x=".34:-7 .46:14 .74:14 1.0:2 1.12:0", y=".2:-3 .34:4 .46:-20 .52:-25 .74:-21 1.0:-3 1.12:0", head=".34:-4 .46:-16 .74:-20 .9:-6 1.1:0",
       hf_y=".32:0 .4:9 .46:0", hf_x=".32:0 .46:16 .78:16 .9:0", belly_y=".34:4 .48:-12 .56:9 .66:-5 .76:0", belly_x=".34:-4 .47:8 .56:-6 .7:0", **nose(".2:-14 .34:-20 .46:20 .56:-14 .7:4 1.0:0", ".34:-.3 .47:.4 .6:0 1.0:0"), **flap(".34:-14 .47:26 .57:-16 .7:6 .85:0"), cloth=".34:4 .48:-24 .6:12 .75:0", af1=".34:30 .46:-14 .74:-10 1.0:0", af2=".34:14 .74:0", lid=".4:0 .45:1 .6:1 .68:0")
    near("morde", ".3:60 .46:112 .76:108 1.0:30 1.12:0", ".3:40 .455:0 .52:-3 .76:0 .9:12 1.05:0", ".39:0 .455:1 .78:1 1.0:0", tilt=".4:-40 .46:8 .8:0")
    far("morde", ".3:0 .46:34 .8:34 1.0:0", ".3:16 .46:0 .8:0 .9:8 1.05:0", ".32:0 .46:1 .8:1 1.05:0")
    # Piomba: pianta le mani davanti, si tira su sulle braccia come su due stampelle e butta i piedi avanti: ci atterra sopra con tutto il peso.
    do("piomba", x=".14:4 .3:6 .5:26 .68:42 .9:42 1.05:30 1.3:0", y=".14:-22 .3:-20 .48:34 .58:30 .68:-20 .74:-26 .9:-20 1.1:-8 1.3:0", roll=".14:14 .3:20 .5:-30 .62:-40 .68:-14 .76:8 .9:10 1.1:4 1.3:0", chest=".3:6 .5:6 .68:10 .9:6 1.2:0", head=".14:4 .3:-10 .5:20 .66:22 .72:-8 .9:-4 1.2:0", back=".32:0 .42:.8 .62:.7 .68:0", hn_x=".32:0 .5:34 .62:58 .68:52 .95:52 1.05:24 1.16:0", hf_x=".32:0 .5:40 .62:62 .68:50 1.05:50 1.15:24 1.28:0", hn_y=".32:0 .5:10 .62:16 .68:0 .95:0 1.05:10 1.16:0", hf_y=".32:0 .5:14 .62:22 .68:0 1.05:0 1.16:10 1.28:0", hn_g=".34:0 .5:-34 .62:-44 .68:0", hf_g=".34:0 .5:-34 .62:-44 .68:0",
       belly_y=".3:-3 .5:9 .62:6 .69:-16 .78:11 .88:-7 1.0:3 1.1:0", belly_x=".3:4 .5:-7 .69:9 .8:-4 .95:0", cloth=".3:-6 .5:22 .62:30 .7:-18 .85:8 1.0:0", af1=".36:0 .5:-50 .62:-64 .7:-10 .9:0", **nose(".3:10 .5:-30 .64:-40 .7:24 .82:-10 1.0:4 1.2:0", ".3:.3 .5:.5 .64:.7 .74:-.2 .95:0"), **flap(".3:-12 .5:-24 .62:-10 .7:32 .8:-18 .95:8 1.1:0"), lid=".6:0 .66:1 .8:1 .88:0")
    near("piomba", ".14:46 .3:62 .62:62 .7:62 .84:62 1.06:36 1.3:0", ".05:4 .1:12 .16:0 .84:0 .96:12 1.1:0", ".04:0 .12:1 .62:1 .84:1 1.05:.6 1.3:0")
    far("piomba", ".14:20 .3:30 .9:30 1.1:14 1.3:0", ".05:4 .1:10 .16:0 .7:0 .9:0 1.0:10 1.12:0", ".04:0 .12:1 .36:1 .48:0 .62:0 .7:1 .84:1 1.05:.6 1.3:0")
    # Soffia: le nocche a terra per non farsi spingere via; tira dentro aria finche' il petto e' il doppio, poi la proboscide tesa spara e trema tutta.
    do("soffia", x=".24:-9 .3:-10 .36:6 .5:1 .7:-3 1.0:0", y=".12:-10 .24:-8 .34:-22 .7:-20 1.05:0", roll=".24:-5 .3:-7 .37:14 .7:11 1.0:0", chest=".24:-10 .3:-12 .37:9 .7:7 1.0:0", chest_lungo=".24:.1 .3:.12 .36:-.05 .7:-.02 .9:0", chest_largo=".24:.12 .3:.14 .36:-.04 .8:0", head=".24:-12 .3:-15 .36:4 .7:4 1.0:0", belly_largo=".24:-.1 .36:.1 .7:.04 .9:0", belly_y=".3:4 .38:-7 .48:4 .6:0",
       **nose(".24:-46 .3:-50 .35:-38 .46~.66:-38:4:.05 .8:-10 1.0:0", ".24:-.35 .3:-.4 .35:1.0 .68:.95 .85:.3 1.0:0"), **flap(".24:-20 .3:-24 .37:30 .42~.66:24:7:.05 .8:-8 1.0:0"), cloth=".36:-16 .5:6 .7:0", lid=".2:0 .26:.7 .33:.7 .37:0")
    near("soffia", ".14:40 .7:40 1.0:0", ".04:3 .09:10 .15:0 .74:0 .86:10 1.0:0", ".04:0 .12:1 .74:1 1.05:0")
    far("soffia", ".14:12 .7:12 1.0:0", ".04:3 .09:8 .15:0 .74:0 .86:8 1.0:0", ".04:0 .12:1 .74:1 1.05:0")
    # Posa: affonda i pugni nella terra, ci si sdraia sopra col petto finche' cede, e li sfila uno alla volta.
    do("posa", x=".14:4 .34:16 .5:18 .74:14 .95:4 1.1:0", y=".1:2 .22:-14 .34:-32 .42:-27 .5:-34 .64:-34 .84:-18 1.0:-4 1.12:0", roll=".22:14 .34:27 .42:23 .5:30 .64:29 .84:12 1.05:0", chest=".22:4 .34:12 .5:14 .7:10 .9:0", head=".22:-8 .34:12 .5:18 .64:16 .8:-6 1.0:0", belly_y=".34:9 .44:3 .52:9 .7:4 .9:0", **nose(".22:-26 .34:-34 .5:-40 .64:-36 .84:10 1.05:0", ".22:-.2 .34:-.5 .64:-.5 .84:.2 1.05:0"), **flap(".22:-10 .34:20 .44:-14 .52:12 .66:-8 .8:0"), cloth=".34:-20 .5:-10 .7:0", hn_x=".5:0", lid=".3:0 .34:1 .62:1 .7:0")
    near("posa", ".12:40 .24:74 .66:74 .84:40 1.05:0", ".06:20 .14:44 .24:10 .34:0 .42:0 .5:-3 .62:-3 .72:14 .84:6 1.0:0", ".04:0 .14:1 .74:1 1.05:0")
    far("posa", ".12:20 .24:42 .74:42 .92:14 1.05:0", ".06:16 .14:34 .24:8 .34:0 .42:0 .5:-2 .74:-2 .84:12 .95:0", ".04:0 .14:1 .8:1 1.08:0")
    # Chiama: si tira su tutto, la proboscide in alto, e barrisce: lungo, basso: trema solo la gola. Le braccia aperte, pesanti.
    do("chiama", y=".14:-12 .3:5 .86:5 1.0:-5 1.15:0", rear=".14:-5 .3:11 .86:13 1.02:-3 1.15:0", chest=".14:6 .3:-9 .86:-11 1.02:3 1.15:0", chest_lungo=".14:-.03 .3:.07 .8:.03 .95:-.03 1.1:0", head=".14:12 .3:-20 .36~.8:-22:2.5:.07 .88:-20 1.02:6 1.2:0", belly_y=".3:6 .4~.8:3:3:.07 1.0:-6 1.12:0", **nose(".14:24 .3:-62 .84:-68 1.0:12 1.2:0", ".14:.2 .3:.3 .42:.75 .55:.55 .68:.8 .84:.7 1.0:.1 1.2:0"), **flap(".14:-16 .3:26 .4~.82:22:8:.07 1.0:-12 1.15:0"), an1=".14:-12 .3:30 .84:36 1.0:-6 1.2:0", an2=".14:-14 .3:-34 .84:-38 1.0:0", an3=".3:-20 .84:-20 1.0:0", af1=".14:8 .3:-34 .84:-40 1.0:6 1.2:0", af2=".3:-20 .84:-24 1.0:0", cloth=".14:-8 .3:10 .9:10 1.03:-10 1.2:0", lid=".26:0 .32:1 .82:1 .92:0")
    # Incita: pesta la terra coi pugni, uno due, uno due: tutto il corpo rimbalza; poi alza il pugno e lo lascia cadere.
    do("incita", y=".1:-14 .2:-24 .28:-17 .36:-25 .44:-17 .52:-25 .6:-17 .68:-27 .84:-4 1.04:0 1.16:-20 1.26:-14 1.45:0", roll=".2:12 .28:7 .36:13 .44:7 .52:12 .6:7 .68:15 .86:-3 1.04:-5 1.16:14 1.28:10 1.45:0", chest=".2:5 .28:-3 .36:-1 .44:-6 .52:5 .6:-3 .68:4 .86:-6 1.05:-8 1.16:8 1.45:0", head=".2:-8 .28:4 .36:-8 .44:4 .52:-8 .6:4 .68:-10 .86:-10 1.05:-12 1.18:-6 1.4:0", belly_y=".12:4 .21:-9 .29:6 .37:-9 .45:6 .53:-9 .61:6 .69:-11 .8:7 1.0:2 1.17:-12 1.27:7 1.4:0", **nose(".2:16 .28:-16 .36:16 .44:-16 .52:16 .6:-16 .68:16 .88:-50 1.05:-54 1.18:14 1.4:0", ".7:0 .88:.6 1.05:.7 1.18:0"), **flap(".21:18 .29:-12 .37:18 .45:-12 .53:18 .61:-12 .69:20 .84:-16 1.05:12 1.17:26 1.28:-12 1.45:0"), cloth=".21:-12 .29:8 .37:-12 .45:8 .53:-12 .61:8 .69:-14 .9:6 1.17:-18 1.3:6 1.45:0", an1=".7:-30 .84:-200 .92:-248 1.04:-250 1.1:-220 1.17:-60 1.45:0", an2=".7:-10 .84:40 .92:78 1.04:80 1.1:50 1.2:0", show_fist_lungo="0:0 .12:0 .121:1 1.38:1 1.381:0", lid=".64:0 .69:1 .76:0 1.12:0 1.17:1 1.3:1 1.38:0")
    near("incita", "0:0 .12:40 1.3:44 1.48:0", ".12:34 .2:0 .24:0 .3:16 .37:36 .44:36 .52:0 .56:0 .62:24 .68:0 1.1:0 1.3:0 1.38:9 1.46:0", ".03:0 .12:1 .69:1 .88:0 1.08:0 1.17:1 1.3:1 1.48:0")
    far("incita", "0:0 .12:14 1.3:14 1.48:0", ".14:4 .2:14 .28:32 .36:0 .4:0 .48:22 .56:32 .62:18 .68:0 1.3:0 1.38:8 1.46:0", ".03:0 .12:1 1.3:1 1.48:0")
    # Colpito: non si sposta: e' chi lo colpisce che si fa male. Il colpo gli attraversa la pancia; poi, piano, gira la testa a guardare chi e' stato.
    do("colpito", 1.05, x="^.05:-12 .2:-14 .5:-9 .85:0", y="^.05:-6 .2:-10 .6:-6 .9:0", rear="^.05:9 .16:11 .3:3 .6:1 .8:0", chest="^.06:-9 .2:-4 .5:0", belly_x="^.05:-15 .13:12 .21:-9 .3:6 .4:-3 .52:0", belly_largo="^.05:-.12 .13:.1 .22:-.05 .34:0", belly_y=".08:-5 .17:7 .27:-4 .4:0", head="^.05:-26 .2:-20 .42:-12 .6:10 .78:11 .95:0", **nose(".07:36 .18:-44 .32:14 .46:-10 .62:6 .8:0", ".07:-.4 .18:.7 .34:-.1 .5:0"), **flap(".07:34 .18:-32 .3:18 .42:-8 .56:0 .68:12 .78:0"), an1="^.06:-34 .16:-60 .5:-54 .75:-14 .95:0", an2=".07:-10 .18:-66 .5:-64 .75:-16 .95:0", an3=".18:-20 .5:-20 .8:0", af1="^.06:-40 .18:-30 .5:-14 .8:0", af2=".08:-30 .2:-40 .5:-20 .8:0", cloth=".06:26 .17:-20 .3:12 .44:0", hf_y=".06:0 .11:7 .18:0", hf_x=".06:0 .18:-12 .7:-12 .85:0", lid="^.05:1 .42:1 .55:.4 .78:.4 .9:0")
    # Schiva: non e' fatto per schivare: si chiude dietro il pugno come dietro un muro, e il muro scivola indietro.
    do("schiva", x=".05:-3 .13:-22 .36:-27 .5:-5 .55:0", y=".05:-14 .13:-28 .36:-30 .46:-10 .55:0", roll=".13:15 .36:17 .5:0", chest=".13:12 .36:13 .5:0", head=".13:24 .36:27 .48:-4 .55:0", an1=".05:-40 .13:-84 .36:-88 .48:-14 .55:0", show_fist_lungo="0:0 .05:0 .051:1 .46:1 .461:0", an2=".05:-40 .13:-74 .36:-78 .48:-6 .55:0", an3=".13:-10 .36:-10 .5:0", af1_x=".05:-10 .13:-30 .36:-30 .48:-8 .55:0", af1=".05:20 .13:52 .36:52 .48:14 .55:0", af2=".13:50 .36:50 .5:0", belly_y=".14:10 .22:5 .4:7 .5:-4 .55:0", **nose(".13:34 .36:36 .5:0", ".13:-.6 .36:-.6 .5:0"), **flap(".05:12 .13:-34 .36:-32 .48:14 .55:0"), hn_x=".04:0 .13:-20 .36:-24 .5:0", hf_x=".04:0 .13:-22 .36:-26 .5:0", cloth=".12:20 .25:-6 .4:0", lid=".06:0 .1:1 .36:1 .44:0")
    # Torna: una spinta di nocche e scivola indietro basso, quasi senza staccarsi; quando frena la pancia lo sorpassa.
    do("balza", x="0:9 .1:6 .3:-4 .42:-10 .52:-5 .7:0", y="0:-26 .1:-6 .2:9 .3:7 .42:-26 .5:-29 .6:-10 .7:0", roll="0:17 .1:6 .22:-13 .34:-11 .42:12 .5:15 .62:3 .7:0", chest="0:8 .2:-6 .42:8 .6:0", head="0:-8 .2:14 .36:10 .43:-10 .52:4 .7:0", back="0:0 .1:0 .16:.8 .36:.8 .42:0", hn_x=".1:0 .24:24 .42:12 .5:12 .6:0", hf_x=".1:0 .24:28 .42:12 .5:12 .62:0", hn_y=".1:0 .2:7 .36:4 .42:0", hf_y=".1:0 .2:11 .36:7 .42:0", hn_g=".1:0 .24:-26 .42:0", hf_g=".1:0 .24:-26 .42:0", an1="0:-34 .12:-60 .26:-70 .42:-20 .6:-4 .7:0", an2="0:0 .12:-6 .26:-16 .5:0", af1="0:-30 .12:-54 .26:-64 .42:-10 .6:0", belly_x="0:3 .2:8 .36:4 .44:-10 .54:5 .64:0", belly_y=".2:7 .36:6 .44:-13 .54:7 .64:0", cloth=".2:-24 .36:-12 .45:20 .58:0", **nose("0:-20 .2:26 .36:14 .46:-26 .58:6 .7:0", "0:.2 .2:.6 .42:.3 .6:0"), **flap("0:-14 .16:30 .34:12 .44:-26 .56:10 .7:0"), lid=".34:0 .4:1 .48:1 .54:0")
    near("balza", "0:44 .1:56 .42:26 .56:18 .7:0", "0:0 .1:0 .2:14 .36:10 .42:0 .54:0 .62:7 .7:0", "0:1 .1:1 .18:0 .34:0 .42:1 .56:1 .7:0")
    far("balza", "0:18 .1:26 .42:4 .7:0", "0:0 .1:0 .2:14 .36:10 .42:0 .54:0 .62:6 .7:0", "0:1 .1:1 .18:0 .34:0 .42:1 .56:1 .7:0")
    # Cade: come una montagna: prima cedono le ginocchia, resta li' un attimo seduto sui talloni... poi viene giu' davanti, di faccia, tutto lungo.
    do("cade", x=".12:-6 .3:-2 .5:8 .64:18 1.0:18", y=".1:3 .3:-32 .36:-27 .44:-30 .56:-6 .64:0 1.0:0", roll=".12:-7 .3:4 .44:12 .54:46 .64:92 .7:86 .78:90 1.0:90", chest=".12:-6 .3:8 .5:4 .66:0 1.0:0", back=".44:0 .6:1 1.0:1", tumble=".44:0 .62:1 1.0:1", hn_g=".5:0 .64:-10 .76:14 1.0:12", hf_g=".5:0 .64:-14 .76:20 1.0:18", hf_x=".5:0 .66:-6 1.0:-6",
       head=".1:-16 .3:18 .44:22 .56:-26 .66:-34 .74:-46 1.0:-44", an1=".12:-20 .3:14 .44:8 .56:-60 .7:-90 1.0:-90", af1=".12:-20 .3:8 .5:-60 .7:-160 1.0:-160", belly_y=".12:0 .31:-12 .4:7 .52:0 1.0:0", belly_x=".12:-4 .31:4 .5:6 .65:-12 .74:-3 1.0:-7", belly_largo=".5:0 .65:-.2 .75:-.08 1.0:-.12", cloth=".3:-12 .44:4 .64:20 .8:4 1.0:6", trunk1=".1:-30 .3:22 .44:24 .56:-40 .66:-92 .74:-76 1.0:-78", trunk2=".1:10 .3:26 .5:20 .7:22 1.0:20", trunk3=".1:10 .3:50 .5:40 .7:44 1.0:46", trunk4=".3:30 .7:50 1.0:54", **flap(".1:20 .3:-30 .44:-22 .58:34 .7:-44 .8:-34 1.0:-38", ".1:20 .3:-30 .44:-22 .58:34 .7:10 1.0:12"), lid=".04:1 .14:0 .26:.6 .44:.8 .54:1 1.0:1")
    # Si rialza: punta i pugni, solleva il petto, resta un attimo a quattro zampe a riprendere fiato, e si tira su un pezzo alla volta.
    made["si_rialza"] = rise(r, made["cade"], 2.1, (0.3, 0.95), y=".3:0 .8:-12 1.0:-24 1.3:-26 1.45:-22 1.9:0", roll=".9:0 1.05:16 1.35:14 1.8:0", chest=".9:0 1.05:4 1.35:4 1.7:-3 1.95:0", head=".3:0 .6:-14 .95:0 1.1:12 1.3:14 1.5:-12 1.62:12 1.72:-8 1.84:0", belly_y=".9:0 1.05:-9 1.2:4 1.5:0 1.86:-6 1.98:0", **nose("1.0:4 1.3:8 1.5:-20 1.64:20 1.76:-10 1.95:0", ".9:0 1.1:.3 1.35:.3 1.55:0"), **flap("1.0:-14 1.4:-16 1.5:24 1.6:-22 1.7:16 1.82:-6 1.95:0"), lid=".4:0 .5:-.5 .62:0 1.0:0 1.3:.6 1.44:.6 1.48:1 1.7:1 1.8:0")
    # Stanco: le nocche a terra e tutto il peso sopra; a ogni respiro la schiena sale e ricade, la proboscide striscia per terra.
    breath = lambda p: np.sin(TAU * p) + 0.25 * np.sin(2 * TAU * p)
    do("stanco", 2.9, loop=True, y=lambda p: -26.0 + 5.0 * breath(p), roll=lambda p: 19.0 - 3.0 * breath(p), chest=lambda p: 13.0 - 4.0 * breath(p - 0.05), chest_lungo=lambda p: 0.05 * breath(p), head=lambda p: 21.0 - 6.0 * breath(p - 0.12), belly_y=lambda p: -4.0 * breath(p - 0.15), **nose(lambda p: 10.0 + 6.0 * np.sin(TAU * (p - 0.3)), 0.2), ear_near=lambda p: -34.0 + 5.0 * breath(p - 0.2), ear_near2=-14.0, ear_far=26.0, cloth=-14.0, lid="0:.45 1.2:.6 1.7:1 2.2:1 2.4:.4 2.9:.45")
    near("stanco", 48.0)
    far("stanco", 14.0)
    # Impaurito: cosi' grosso, cerca di farsi piccolo: si abbraccia la pancia, si tappa gli occhi con le orecchie e ogni tanto ne alza una per sbirciare.
    peek = lambda low, up: f"0:{low} 1.3:{low} 1.5:{up} 2.0:{up} 2.12:{low} 2.4:{low}"
    do("teme", 2.4, loop=True, y=peek(-32, -26), x=lambda p: -8.0 + 1.0 * np.sin(TAU * 26 * p), roll=peek(9, 4), chest=peek(13, 7), head=peek(26, 8), an1=peek(-20, -14), an2=peek(-84, -78), an3=peek(-20, -10), show_fist_lungo=1.0, af1_x=-30.0, af1=peek(56, 50), af2=peek(50, 50), belly_y=lambda p: 6.0 + 2.2 * np.sin(TAU * 13 * p), **nose(peek(40, 30), peek(-0.55, -0.35)), ear_near=peek(4, -78), ear_near_largo=-1.86, ear_near2=0.0, ear_near2_largo=-1.86, ear_far=peek(28, 14), cloth=-8.0, lid=peek(1, 0))
    made["teme"]["slow"] = (0.4, ["an1", "an2", "an3", "show_fist", "af1", "af2", "af3", "trunk1", "trunk2", "trunk3", "trunk4"])     # sono lunghe: arrivano piano, senza scatto
    # Pronto: passa il peso da un pugno all'altro, e la proboscide fa da pendolo.
    do("pronto", 1.7, loop=True, x=wave(6.0, 0.0, 1), y=lambda p: -23.0 + 3.0 * np.cos(TAU * 2 * p), roll=wave(5.0, 0.0, 1, 11.0), chest=wave(5.0, 0.1, 1, 4.0), head=wave(7.0, 0.55, 1, -4.0), belly_x=wave(5.0, 0.15, 1), belly_y=wave(3.0, 0.2, 2), trunk1=wave(18.0, 0.2, 1, 6.0), trunk2=wave(16.0, 0.3, 1, 8.0), trunk3=wave(20.0, 0.4, 1, 14.0), trunk4=wave(22.0, 0.5, 1), **flap(wave(9.0, 0.3, 2, 6.0)), cloth=wave(10.0, 0.2, 1, -4.0))
    near("pronto", 44.0, lambda p: 15.0 * np.clip(np.sin(TAU * (p + 0.02)), 0, 1) ** 1.5)
    far("pronto", 14.0, lambda p: 13.0 * np.clip(-np.sin(TAU * (p + 0.02)), 0, 1) ** 1.5)
    # Contento: alza le braccia al cielo e pesta un piede: la pancia gli balla da sola.
    do("esulta", y=".08:-14 .22:5 .34:5 .4:-10 .5:1 .64:0", rear=".08:-5 .22:8 .34:8 .42:-3 .56:0", chest=".08:7 .22:-8 .36:-6 .48:3 .6:0", an1=".08:-26 .22:-244 .34:-240 .44:-70 .56:-6 .64:0", show_fist_lungo="0:0 .1:0 .101:1 .5:1 .501:0", an2=".08:-20 .22:72 .34:64 .46:-10 .6:0", af1=".08:-20 .22:-52 .34:-48 .44:-40 .56:-6 .64:0", af2=".22:-84 .34:-78 .5:0", head=".08:10 .22:-18 .34:-16 .44:8 .56:0", hf_y=".12:0 .24:16 .33:16 .39:0", hf_x=".12:0 .24:8 .39:4 .56:0", hf_g=".14:0 .24:-20 .38:0", belly_y=".08:-5 .2:11 .3:-4 .4:-14 .48:9 .56:-4 .64:0", **nose(".08:18 .22:-56 .34:-52 .46:10 .6:0", ".22:.6 .34:.5 .48:0"), **flap(".08:-20 .2:26 .3:-6 .41:28 .5:-12 .62:0"), cloth=".22:14 .41:-18 .52:8 .62:0", lid=".12:0 .18:1 .4:1 .48:0")
    # Vinto: si siede. Con calma, plof: il terreno trema; le mani sulla pancia, e la proboscide gli gratta la testa.
    do("trionfa", x=".2:-6 .34:-10 .86:-10 1.12:0", y=".14:4 .3:-30 .37:-25 .44:-31 .86:-31 1.0:-8 1.12:0", rear=".14:-3 .3:9 .44:13 .86:13 1.0:-3 1.12:0", chest=".3:4 .44:-3 .86:-3 1.05:0", hn_x=".16:0 .3:30 .86:30 1.0:0", hf_x=".16:0 .3:34 .86:34 1.0:0", hn_y=".16:0 .24:6 .32:7 .86:7 .94:8 1.0:0", hf_y=".16:0 .24:6 .32:7 .86:7 .94:8 1.0:0", hn_g=".18:0 .3:-50 .86:-50 1.0:0", hf_g=".18:0 .3:-50 .86:-50 1.0:0", an1=".14:16 .3:-20 .44:-44 .56:-36 .68:-46 .8:-38 1.0:0", an2=".3:-40 .44:-74 .56:-66 .68:-76 .8:-66 1.0:0", an3=".44:-20 .8:-20 1.0:0", af1=".14:-14 .3:-10 .44:12 .8:12 1.0:0", af2=".3:20 .44:40 .56:30 .68:42 .8:32 1.0:0", belly_y=".14:4 .31:-15 .39:10 .47:-7 .55:5 .68:-4 .8:0 1.0:-6 1.12:0", head=".14:-6 .3:10 .44:-8 .8:-6 1.0:6 1.12:0", **nose(".3:10 .46:-50 .56:-60 .64:-46 .72:-60 .8:-48 1.0:6 1.12:0", ".3:.2 .46:-.6 .56:-.75 .64:-.55 .72:-.75 .8:-.5 1.0:0"), **flap(".14:12 .31:26 .4:-16 .52:8 .66:-8 .8:4 1.0:-10 1.12:0"), cloth=".3:-10 .5:6 .9:0", lid=".28:0 .32:1 .38:.5 .5:1 .84:1 .92:0")
    # Trasale: solo le orecchie e la proboscide scattano; il resto se ne accorge dopo.
    do("sussulta", **nose("^.05:-54 .18:-48 .34:-6 .5:0", "^.05:-.7 .18:-.6 .34:.1 .5:0"), **flap("^.05:36 .2:32 .32:-10 .46:0"), head="^.07:-15 .2:-13 .36:2 .5:0", y=".05:0 .13:8 .22:-9 .34:0", chest=".06:0 .13:-7 .26:4 .42:0", belly_y=".08:0 .14:-9 .23:11 .33:-6 .44:0", an1=".07:0 .14:22 .26:-6 .42:0", an2=".08:0 .15:-34 .28:0", af1=".07:0 .14:-26 .28:4 .42:0", cloth=".14:-10 .24:12 .4:0", lid=".16:0 .2:1 .27:0")
    off_ground({t: v for t, v in made.items() if t in ("cade", "si_rialza")}, bones, picture, legs=[])
    # Le mani di chi cade e di chi si rialza si posano per ultime, quando si sa dov'e' il corpo.
    near("cade", ".5:110 .66:120 .76:122 1.0:122", ".5:30 .66:4 .72:12 .8:0 1.0:0", ".48:0 .64:1 1.0:1", tilt=".5:0 .7:50 1.0:50")
    far("cade", ".5:60 .66:112 .76:122 1.0:122", ".5:20 .64:0 1.0:0", ".46:0 .6:1 1.0:1", tilt=".5:0 .7:-60 1.0:-60")
    for bone in NEAR + FAR:
        key = f"{bone}.giro"
        made["si_rialza"]["tracks"][key] = keys(2.1, [(0, float(made["cade"]["tracks"][key][-1])), (0.4, float(made["cade"]["tracks"][key][-1])), (1.3, 0), (2.1, 0)])
        key = f"{bone}.lungo"
        if key in made["cade"]["tracks"]:
            made["si_rialza"]["tracks"][key] = keys(2.1, [(0, float(made["cade"]["tracks"][key][-1])), (0.3, float(made["cade"]["tracks"][key][-1])), (0.7, 0), (2.1, 0)])
    near("si_rialza", "0:122 .5:104 .75:80 1.0:46 1.4:44 1.6:24 1.9:0", ".5:0 1.46:0 1.6:10 1.8:0", ".35:0 .62:1 1.46:1 1.95:0")
    far("si_rialza", "0:110 .5:60 .75:34 1.0:18 1.4:16 1.9:0", ".5:0 1.5:0 1.7:8 1.85:0", ".35:0 .62:1 1.5:1 1.98:0")
    return made
