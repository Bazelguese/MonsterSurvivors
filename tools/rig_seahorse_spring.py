"""Galoppino: un cavallino che galoppa in acqua, e la coda e' la sua molla. Sta seduto sul ricciolo; per andare lo schiaccia
e rimbalza, dritto e fiero, con la pinna dietro la testa che frulla. E' curioso di tutto: gli occhi guardano ognuno per conto
suo, uno trova qualcosa, poi arriva l'altro, e solo dopo si gira la testa."""

import numpy as np

from rig_float import stride
from rig_four import TAU, act, book, follow, layers, rise
from rig_moves import wave

COIL = {"c1": 0.7, "c2": 0.8, "c3": 0.9, "c4": 1.0}       # + = si arrotola piu' stretta, - = si srotola


def buzz(much=7.0, times=9, middle=0.0):
    """La pinna che frulla."""
    return lambda p: middle + much * np.sin(TAU * times * p)


def clips(r):
    made, do = book(r)
    coil = lambda how, lag=0.02: follow(COIL, how, lag)
    # Fermo: si culla sul ricciolo. Un occhio trova qualcosa in alto... l'altro guarda da un'altra parte... poi la testa: e' tutto da vedere.
    do("fermo", 5.6, loop=True, trunk_y=wave(1.5, 0.0, 3, -0.5), trunk=wave(2.0, 0.1, 1), **coil(wave(2.0, 0.2, 3), 0.05), head="0:0 1.7:0 2.0:-8 3.1:-9 3.4:5 4.5:6 4.8:0", look_x="0:0 .7:0 .78:3 1.5:3 1.6:-5 2.6:-5 2.7:2 3.0:2 3.1:3 4.4:3 4.5:0", look_y="0:0 .7:0 .78:3 1.5:3 1.6:0 2.6:0 2.7:-3 4.4:-3 4.5:0", snout="0:0 2.2:0 2.35:-8 2.5:3 2.65:-6 2.8:0", lid_near="0:0 1.52:0 1.58:1 1.66:0 3.0:0 3.06:1 3.14:0", lid_far="0:0 .9:0 .96:1 1.04:0 3.9:0 3.96:1 4.04:0", fin=buzz(5.0, 22))
    # Va: a balzelli sul ricciolo, come un cavallino a dondolo.
    hop = lambda p, start=0.3: np.maximum(np.sin(TAU * np.clip((p - start) / (1 - start), 0, 1) / 2), 0)
    push = lambda p, start=0.3: np.sin(np.pi * np.clip(p / start, 0, 1)) ** 2
    trot = lambda high, low, start: dict(y=lambda p: high * hop(p, start), trunk_y=lambda p: -low * push(p, start), c1_y=lambda p: 0.0 * p)
    do("cammina", 0.62, loop=True, **trot(12.0, 9.0, 0.36), rear=lambda p: 5.0 * np.sin(TAU * (p - 0.2)) - 3.0, trunk=lambda p: 3.0 * push(p, 0.36), head=lambda p: 4.0 * np.sin(TAU * (p - 0.45)), **coil(lambda p: 8.0 * push(p, 0.36) - 7.0 * hop(p, 0.36), 0.03), look_x=-3.0, fin=buzz(8.0, 4))
    do("corre", 0.46, loop=True, **trot(24.0, 13.0, 0.3), rear=lambda p: 8.0 * np.sin(TAU * (p - 0.2)) - 8.0, trunk=lambda p: 5.0 * push(p), head=lambda p: 5.0 + 6.0 * np.sin(TAU * (p - 0.45)), **coil(lambda p: 11.0 * push(p) - 15.0 * hop(p), 0.03), look_x=-4.0, snout=4.0, fin=buzz(9.0, 3, -10.0))
    do("galoppa", 0.42, loop=True, **trot(36.0, 16.0, 0.32), rear=lambda p: 10.0 * np.sin(TAU * (p - 0.2)) - 13.0, trunk=lambda p: 6.0 * push(p, 0.32), head=lambda p: 9.0 + 7.0 * np.sin(TAU * (p - 0.45)), **coil(lambda p: 13.0 * push(p, 0.32) - 22.0 * hop(p, 0.32), 0.03), look_x=-5.0, snout=6.0, fin=buzz(9.0, 3, -18.0))
    # Colpisce: non ha denti: si schiaccia sulla molla e parte di testa, una capocciata col muso; rimbalza indietro e si scrolla.
    do("morde", x=".34:-7 .4:-8 .47:30 .56:14 .74:4 1.0:0", y=".4:0 .45:9 .52:14 .66:0", trunk_y=".1:2 .34:-17 .4:-18 .46:7 .66:0 .72:-7 .84:0", rear=".34:9 .4:10 .46:-24 .58:-6 .74:4 .95:0", trunk=".34:-6 .4:-7 .46:-6 .6:8 .8:0", head=[".34:12 .4:14 .46:-4 .5:12 .6:0", ".76:0 .81:9 .87:-8 .93:5 1.0:0"], **coil(".34:15 .4:17 .47:-26 .6:-6 .7:10 .84:-3 1.0:0"), snout=".34:6 .455:-6 ^.48:14 .6:0", snout_lungo=".4:0 .47:.1 ^.5:-.2 .64:0", look_x=".1:-5 .7:-5 .8:0", lid_near=".44:0 .48:1 .62:.8 .72:0", lid_far=".44:0 .48:1 .62:.8 .72:0", fin=[".34:-12 .46:22 .62:-8 .8:0", ".7~1.0:0:8:.03"])
    # Piomba: salta altissimo, si chiude a palla sul suo ricciolo, un giro intero, e ricade di coda: la molla incassa e lo ributta su.
    do("piomba", y=".12:0 .3:0 .36:22 .52:62 .6:52 .68:0 .8:0 .88:12 .98:0", trunk_y=".3:-19 .36:6 .5:0 .67:4 .72:-20 .82:5 .98:-8 1.12:0", roll=".34:0 .42:60 .6:330 .66:360 1.39:360 1.4:360", trunk=".3:6 .36:-6 .5:26 .6:22 .67:0", head=".3:10 .36:-8 .5:36 .6:32 .68:-6 .74:16 .86:-6 1.05:0", **coil(".3:16 .38:-18 .5:22 .6:24 .67:-20 .73:20 .86:-8 1.0:8 1.16:0"), look_x=".5:-4 .9:-4 1.0:0", snout=".5:10 .72:-10 .86:0", lid=".5:.9 .62:.6 .67:0 .72:1 .84:0", fin=[".3:-10 .42:-26 .6:-26 .74:18 .9:0", ".9~1.2:0:8:.03"])
    # Soffia: due schizzi. Gonfia il muso e la pancia; un occhio qua: pfiù; l'altro la': pfiù.
    do("soffia", trunk_y=".24:-6 .3:-7 .35:5 .44:-2 .48:-6 .54:4 .7:0", trunk_largo=".24:.12 .32:.16 .37:-.04 .47:.08 .55:-.04 .7:0", rear=".24:6 .32:8 .36:-6 .46:3 .54:-7 .75:0", head=".24:-7 .32:-10 .355:9 .46:-4 .54:15 .66:6 .85:0", snout=".24:-6 .33:-8 .36:8 .47:-3 .54:12 .75:0", snout_largo=".2:.2 .33:.34 .355:-.2 .42:0 .48:.24 .535:-.2 .66:0", snout_lungo=".33:-.12 .355:.22 .46:-.06 .535:.22 .7:0", look_x=".1:-5 .42:-5 .46:3 .7:3 .8:0", look_y=".1:2 .42:2 .46:-3 .7:-3 .8:0", lid_near=".16:.5 .33:.3 .36:0", lid_far=".42:0 .45:.6 .54:0", **coil(".3:10 .37:-9 .47:7 .55:-9 .75:0", 0.015), fin=[".3:10 .36:-14 .47:8 .55:-14 .75:0", ".6~1.0:0:6:.03"])
    # Posa: si piega giu' dal ricciolo e ci soffia sopra una bolla, piano piano; poi la guarda con un occhio solo.
    do("posa", rear=".12:4 .34:-26 .66:-25 .9:0", trunk=".34:14 .66:14 .9:0", trunk_y=".34:-8 .66:-8 .9:0", head=".34:14 .5:18 .62:18 .7:-8 .86:-9 1.0:0", snout=".34:10 .62:12 .72:0", snout_largo=".24:.25 .36:.1 .6:-.12 .7:0", snout_lungo=".34:.05 .5:.16 .62:.1 .72:0", look_x=".2:-4 .8:-4 .9:0", look_y=".2:-3 .8:-3 .9:0", lid_far=".68:0 .73:1 .88:1 .96:0", **coil(".34:16 .66:15 .9:0"), fin=".34:16 .62:14 .72:-8 .9:0")
    # Chiama: si srotola in piedi sulla punta della coda, alto alto, muso al cielo, e ondeggia.
    do("chiama", trunk_y=".14:-12 .3:12 .86:12 1.06:-8 1.2:0", **coil(".14:12 .3:-27 .86:-27 1.06:12 1.2:0", 0.02), rear=".3:6 .45:-4 .6:5 .75:-4 .9:2 1.1:0", trunk=".14:6 .3:-6 .86:-7 1.06:4 1.2:0", head=".14:12 .3:-26 .86:-28 1.06:8 1.2:0", snout=".3:-8 .86:-8 1.0:0", snout_largo=[".3:.1 .86:.1 1.0:0", ".36~.86:0:.08:.05"], look_x=".3:-3 .5:4 .7:-4 .9:0", look_y=".3:4 .86:4 1.0:0", fin=[".3:14 .86:14 1.05:0", ".3~.95:0:8:.03"])
    # Incita: tre rimbalzi sul posto, sempre piu' alti, e la testa che dice di si'.
    do("incita", y=".2:0 .28:12 .36:0 .46:0 .55:20 .65:0 .76:0 .88:30 1.0:0", trunk_y=".18:-12 .24:3 .37:0 .43:-14 .49:3 .66:0 .72:-16 .79:4 1.0:0 1.06:-12 1.2:0", **coil(".18:13 .28:-12 .42:15 .55:-18 .71:17 .87:-24 1.06:14 1.25:0", 0.01), rear=".28:5 .43:-3 .55:-7 .7:3 .88:8 1.06:-3 1.25:0", head=".18:10 .28:-10 .43:12 .55:-12 .71:14 .88:-18 1.06:14 1.2:-4 1.35:0", look_x=".2:3 1.1:3 1.3:0", snout=".28:-6 .43:4 .55:-6 .71:4 .88:-10 1.06:0", fin=[".28:10 .43:-10 .55:12 .71:-12 .88:18 1.06:-12 1.25:0", ".2~1.2:0:6:.03"], lid=".84:0 .88:.7 1.02:.7 1.1:0")
    # Colpito: oscilla sulla molla come un pupazzo a pressione: indietro, avanti, indietro.
    do("colpito", 0.95, rear=".06:26 .2:-15 .34:11 .48:-6 .62:3 .76:0", trunk=".07:8 .22:-6 .36:4 .52:0", trunk_y=".06:3 .14:-8 .26:3 .4:-3 .55:0", head=".05:-20 .2:18 .34:-9 .48:5 .62:0", snout=".05:12 .2:-8 .36:0", **coil(".07:-12 .2:12 .36:-6 .52:3 .66:0"), x=".06:-5 .3:-3 .6:0", look_x=".05:5 .16:-5 .26:5 .36:-4 .5:0", look_y=".05:3 .12:-3 .2:3 .3:-3 .42:0", lid_far=".04:1 .4:1 .5:0", fin=".06:-26 .2:18 .34:-10 .5:0")
    # Schiva: si appiattisce tutto sulla molla: il colpo passa sopra. Poi sbuca fuori.
    do("schiva", trunk_y=".04:3 .13:-30 .32:-30 .4:8 .5:0", rear=".13:15 .32:13 .42:-3 .52:0", trunk=".13:-9 .32:-8 .44:0", head=".13:26 .32:24 .41:-9 .52:0", **coil(".13:19 .32:18 .4:-12 .52:0", 0.008), squash=".13:.1 .32:.1 .4:-.05 .5:0", look_y=".13:4 .34:4 .42:0", lid_far=".1:1 .3:1 .36:0", fin=".12:-30 .32:-26 .42:14 .53:0")
    do("balza", trunk_y="0:-20 .07:7 .2:0 .4:2 .45:-18 .56:4 .66:0", y=".04:0 .2:12 .32:9 .41:0", rear="0:8 .1:-14 .3:4 .44:-4 .58:0", **coil("0:18 .08:-24 .24:-16 .36:-24 .45:18 .57:-5 .67:0", 0.008), head="0:14 .09:-14 .3:-4 .45:16 .57:-4 .67:0", look_x=".05:-4 .5:-4 .6:0", snout=".08:-8 .3:0", lid=".42:0 .46:.8 .54:0", fin="0:-10 .1:-30 .3:-20 .46:20 .6:0")
    # Cade: la molla non tiene: si srotola, gira la testa, giu' lungo disteso sulla schiena... e il ricciolo si riarrotola da solo, piano.
    do("cade", x=".08:-6 .34:6 .44:8 .57:-30 1.0:-30", rear=".08:12 .2:-8 .34:20 .44:12 .57:-78 .64:-66 .72:-74 1.0:-72", y=".34:0 .42:6 .57:0 1.0:0", trunk=".12:-8 .34:-6 .57:4 .66:-22 .76:-16 1.0:-18", trunk_y=".08:4 .2:-8 .34:6 .5:0 1.0:0", head=".07:-18 .2:16 .34:-16 .46:-20 .57:-6 .64:20 .74:9 1.0:12", snout=".5:-8 .58:12 .7:2 1.0:2", c1=".1:-11 .24:7 .4:-17 .52:-8 .66:-60 .76:-58 1.0:-62", c2=".12:-13 .26:8 .42:-19 .54:-6 .68:-61 .78:-55 1.0:-60", c3=".14:-14 .28:9 .44:-22 .56:0 .7:-44 .8:-36 1.0:-40", c4=".16:-16 .3:10 .46:-24 .58:8 .72:-20 .82:8 1.0:0", look_x=".06:4 .16:-4 .26:4 .36:-4 1.0:-1", look_y=".06:3 .16:-3 .26:3 .36:-3 1.0:-2", lid=".4:0 .56:1 .66:.7 .8:1 1.0:1", fin=".08:-24 .3:14 .5:20 .64:-22 .76:-4 1.0:-10")
    # Si rialza: un occhio si apre, poi l'altro; la coda si carica, e la molla lo ributta in piedi con un salto.
    made["si_rialza"] = rise(r, made["cade"], 1.4, (0.56, 0.74), **coil(".3:0 .54:16 .66:-22 .84:18 1.0:-8 1.15:0"), y=".56:0 .7:26 .84:0", trunk_y=".5:0 .56:-8 .66:4 .82:2 .88:-16 1.0:5 1.12:0", rear=".56:4 .74:-14 .9:8 1.05:-4 1.2:0", head=".3:0 .5:8 .68:-14 .88:14 1.02:-8 1.15:0", lid_near=".18:0 .26:-1 .74:-1 .86:0 1.3:0", lid_far=".36:0 .42:-1 .74:-1 .86:0 1.3:0", look_x=".26:3 .4:-3 .52:3 .7:0", fin=[".6:0 .72:-20 .88:16 1.05:0", ".9~1.25:0:8:.03"])
    # Stanco: la molla e' sgonfia, il muso pende e un occhio si chiude prima dell'altro. Impaurito: si abbraccia dentro il ricciolo e gli occhi scappano. Pronto: molla carica.
    do("stanco", 3.2, loop=True, trunk_y=wave(1.5, 0.0, 1, -10.0), rear=wave(1.0, 0.1, 1, 3.0), trunk=wave(1.0, 0.1, 1, 9.0), head=wave(2.0, 0.15, 1, 15.0), snout=wave(1.5, 0.2, 1, 6.0), **coil(wave(1.5, 0.1, 1, 6.0), 0.05), look_y=-3.0, lid_near="0:.4 1.2:.8 1.4:1 1.9:1 2.1:.4", lid_far="0:.7 .8:1 1.6:1 1.9:.6", fin=wave(2.0, 0.1, 2, -16.0))
    do("teme", 1.1, loop=True, trunk_y=lambda p: -17.0 + 0.8 * np.sin(TAU * 13 * p), x=-3.0, rear=8.0, trunk=-4.0, head=lambda p: 20.0 + 0.9 * np.sin(TAU * 13 * p), **coil(16.0), look_x="0:-5 .3:-5 .34:5 .62:5 .66:-3 .9:-3 .94:-5", look_y="0:1 .3:1 .34:-3 .62:-3 .66:4 .9:4 .94:1", fin=buzz(4.0, 12, -20.0))
    do("pronto", 0.8, loop=True, trunk_y=lambda p: -10.0 + 3.0 * np.sin(TAU * 2 * p), rear=-5.0, trunk=4.0, head=wave(2.0, 0.2, 2, -4.0), **coil(wave(3.0, 0.5, 2, 9.0), 0.02), look_x=-5.0, lid=0.15, fin=buzz(7.0, 8, 12.0))
    # Contento: salta e gira gli occhi in tondo. Vinto: una giravolta in aria, poi in piedi sulla coda col muso in su e uno zampillo.
    do("esulta", y=".1:0 .2:18 .31:0 .37:0 .45:8 .53:0", trunk_y=".09:-13 .16:4 .3:0 .35:-10 .41:2 .54:-5 .62:0", **coil(".09:13 .2:-18 .34:12 .45:-8 .54:5 .62:0", 0.006), head=".09:10 .2:-14 .34:10 .45:-6 .56:0", look_x=".12:4 .2:0 .28:-4 .36:0 .44:4 .54:0", look_y=".12:0 .2:4 .28:0 .36:-4 .44:0", rear=".2:5 .34:-3 .5:0", fin=[".2:12 .34:-6 .5:0", ".1~.55:0:6:.03"])
    do("trionfa", y=".14:0 .22:20 .33:42 .44:18 .5:0", trunk_y=".12:-18 .18:5 .48:2 .54:-15 .66:12 .92:12 1.05:0", roll=".16:0 .24:-60 .42:-330 .48:-360 1.11:-360 1.12:-360", **coil(".12:17 .22:-16 .33:18 .47:-18 .54:15 .66:-26 .92:-26 1.05:0", 0.01), head=".12:14 .22:-10 .34:24 .47:-6 .54:14 .66:-28 .92:-28 1.04:0", trunk=".33:16 .47:0 .66:-6 .92:-6 1.04:0", snout=".6:0 .66:-8 .92:-8 1.02:0", snout_largo=[".6:.25 .66:-.12 .92:-.12 1.0:0", ".68~.92:0:.1:.04"], look_y=".6:4 .92:4 1.02:0", look_x=".6:3 .75:-3 .9:3 1.0:0", lid=".3:.8 .42:.6 .47:0", fin=[".22:-20 .44:-20 .54:16 .66:10 1.0:0", ".56~1.0:0:8:.03"])
    do("sussulta", y=".05:0 .11:16 .2:0", trunk_y=".04:-4 .09:6 .2:0 .25:-13 .36:3 .48:0", rear=".07:12 .24:5 .45:0", **coil(".08:-20 .24:13 .38:-3 .5:0", 0.006), head=".06:-16 .22:9 .4:0", look_x=".05:5 .14:-5 .24:5 .34:-3 .46:0", look_y=".05:4 .3:3 .46:0", snout=".06:-10 .24:0", fin=".06:-30 .22:14 .42:0")
    return stride(made, cammina=66.0, corre=170.0, galoppa=400.0)
