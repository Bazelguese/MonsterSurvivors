"""Rotaiodonte: un drago d'acqua che e' tutto un cannone. Le mascelle sono le rotaie, il corpo a esse e' la molla che regge il
rinculo. La testa e' un'arma stabilizzata: il corpo respira e ondeggia, lei resta ferma nel punto che guarda. Lento e
pesante; quando spara il contraccolpo gli corre giu' per la schiena fino alla coda, un anello dopo l'altro."""

import numpy as np

from rig_float import afloat, stride
from rig_four import TAU, book, follow, layers, rise
from rig_moves import wave

COILS = {"c1": 0.7, "c2": 0.9, "c3": 1.0, "c4": 1.1, "tail": 1.8}       # dalla schiena alla coda


def clips(r):
    made, do = book(r)
    down = lambda how, lag=0.03: follow(COILS, how, lag)
    sails = lambda text, late=0.04: follow({"sail": 1.0, "sail2": 1.3}, text, late)
    # Fermo: tutto il corpo sale e scende come una boa grande, la testa no. Ogni tanto le rotaie si chiudono piano e si riaprono.
    do("fermo", 5.2, loop=True, y=wave(5.0, 0.0, 1), nod=wave(4.6, 0.0, 1), neck=wave(3.0, 0.02, 1), head=wave(-3.0, 0.02, 1), **down(wave(4.0, 0.1, 1), 0.12), jaw="0:0 2.2:0 2.9:-12 3.5:-12 3.62:3 4.0:0", lid="1.4:0 1.52:1 1.7:0 3.6:0 3.68:.6 3.9:0", fin=wave(8.0, 0.2, 2), **sails(wave(2.5, 0.0, 1), 0.1), horn="0:0 3.55:0 3.65:-5 3.95:0")
    # Va come un serpente di mare: l'onda parte dal collo e la testa ci scivola sopra.
    do("cammina", 1.6, loop=True, y=wave(4.0, 0.1, 1), nod=wave(3.0, 0.1, 1), neck=wave(5.0, 0.0, 1), head=wave(-5.0, 0.03, 1), **down(wave(7.0, 0.12, 1), 0.12), jaw=wave(2.0, 0.3, 1, -8.0), fin=wave(14.0, 0.1, 1), **sails(wave(4.0, 0.2, 1, -3.0), 0.1))
    do("corre", 0.9, loop=True, y=wave(6.0, 0.1, 1), roll=wave(5.0, 0.3, 1, 5.0), nod=wave(3.0, 0.1, 1), neck=wave(7.0, 0.0, 1, -4.0), head=wave(-8.0, 0.05, 1, 2.0), reach=4.0, **down(wave(11.0, 0.12, 1), 0.13), jaw=-14.0, fin=wave(12.0, 0.1, 1, -18.0), horn=8.0, **sails(wave(4.0, 0.2, 1, -10.0), 0.1))
    do("galoppa", 0.6, loop=True, y=wave(7.0, 0.1, 1), roll=wave(6.0, 0.3, 1, 9.0), nod=wave(3.0, 0.1, 1), neck=wave(7.0, 0.0, 1, -9.0), head=wave(-8.0, 0.05, 1, 3.0), reach=7.0, **down(wave(13.0, 0.12, 1, 4.0), 0.13), jaw=-18.0, lid=0.3, fin=wave(8.0, 0.1, 1, -32.0), horn=14.0, **sails(wave(4.0, 0.2, 1, -18.0), 0.1))
    # Colpisce da serpente: raccoglie il collo a molla, resta li' a bocca aperta... e' gia' arrivato. Chiude le rotaie e strappa di lato, due volte.
    do("morde", x=".1:-2 .34:-15 .39:-15 .46:18 .74:14 1.04:0", y=".34:5 .46:-3 .74:0", neck=".34:-20 .39:-20 .455:13 .56:8 .74:10 .95:0", head=[".34:18 .39:18 .455:-7 .56:-3 .74:-5 .95:0", ".54:0 .59:13 .64:-9 .69:11 .74:-4 .8:0"], reach=".34:-8 .455:12 .74:8 1.0:0", jaw=".1:-6 .34:8 .44:10 ^.49:-19 .76:-19 .86:4 1.0:0", lid=".2:.3 .42:0 .49:.8 .74:.6 .84:0",
       **layers(down(".34:15 .39:15 .47:-15 .62:4 .8:-3 1.0:0", 0.02), down(".54:0 .6:-5 .65:5 .7:-5 .76:0", 0.02)), fin=".34:22 .46:-30 .7:-8 .95:0", horn=".34:-8 .46:10 .8:0", **sails(".34:9 .46:-14 .7:-4 .95:0", 0.03))
    # Piomba: si innalza, si inarca, e ricade di testa come un'onda che si rompe; la coda arriva dopo e frusta il terreno.
    do("piomba", y=".12:-6 .3:-5 .42:17 .55:22 .68:-4 .9:-4 1.1:4 1.28:0", roll=".3:-9 .46:-26 .58:6 .68:26 .74:21 .9:20 1.12:-4 1.3:0", x=".3:-8 .55:2 .69:9 .9:7 1.2:0", neck=".3:-8 .5:-14 .67:14 .76:8 .92:6 1.12:0", head=".3:8 .5:20 .67:-12 .76:4 .92:0 1.12:0", jaw=".3:-14 .55:6 .66:9 ^.71:-18 .95:-10 1.15:0", lid=".62:0 .68:.9 .84:.3 1.0:0", **down(".3:12 .5:-12 .66:-20 .78:16 .92:-6 1.08:4 1.28:0", 0.035), fin=".3:18 .5:-34 .7:18 .95:0", **sails(".4:10 .6:-14 .72:12 .9:0", 0.04))
    # Soffia: il cannone. Le rotaie si allineano e tremano sempre piu' forte, l'orologio si ferma, colpo; e il rinculo corre lungo la schiena.
    do("soffia", x=".12:3 .31:5 ^.36:-17 .5:-14 .95:0", head=[".14:3 .31:4 .37:-20 .5:-8 .7:0", ".12~.31:0:1.6:.022"], neck=".31:3 .38:-16 .52:-5 .74:0", jaw=[".12:2 .31:3 .35:12 .5:8 .68:-6 .85:0", ".12~.31:0:2.0:.022"], lid=".14:.5 .31:.7 .35:0 .4:1 .54:0", roll=".31:3 .39:-9 .56:0", y=".31:-2 .4:5 .6:0", **layers(down(".16:-7 .31:-9 .39:20 .5:-12 .62:7 .74:-3 .88:0", 0.045)), fin=".31:16 .37:-38 .6:0", horn=".31:-6 .37:12 .55:0", **sails(".31:-6 .37:16 .5:-8 .66:0", 0.05))
    # Posa: abbassa il collo fino a sfiorare terra e ci lascia cadere qualcosa dalle rotaie, come una gru.
    do("posa", y=".22:4 .36:-2 .66:-2 .95:0", x=".22:-5 .36:3 .66:3 .95:0", neck=".22:-8 .36:15 .66:14 .92:-2 1.05:0", head=".22:4 .36:-15 .48:-11 .66:-14 .92:0", jaw=".2:-19 .34:-19 .42:6 .56:7 .7:-10 .95:0", lid=".3:.5 .6:.5 .74:0", **down(".22:8 .38:-9 .66:-8 .95:0", 0.04), fin=".3:20 .6:16 .9:0", **sails(".22:-4 .4:8 .66:6 .95:0"))
    # Chiama: si alza in piedi sull'acqua, collo dritto, vele aperte, le rotaie al cielo: e resta immobile mentre la coda si avvolge.
    do("chiama", y=".12:-9 .3:12 .84:13 1.06:-3 1.2:0", roll=".12:6 .3:-20 .84:-21 1.06:3 1.2:0", neck=".12:6 .3:-20 .84:-22 1.06:4 1.2:0", head=".12:-6 .3:8 .4:3 .84:2 1.06:-4 1.2:0", jaw=[".12:-18 .3:9 .84:9 1.04:-16 1.2:0", ".34~.84:0:1.5:.024"], lid=".3:.4 .84:.4 .96:0", **down(".12:-10 .32:14 .6:20 .84:14 1.08:-6 1.24:0", 0.04), fin=".12:16 .3:-40 .84:-36 1.08:0", horn=".3:-10 .84:-10 1.05:0", **sails(".12:-10 .3:16 .84:16 1.06:-5 1.2:0", 0.03))
    # Incita: batte le rotaie: clac... clac clac, e a ogni colpo la schiena risponde.
    do("incita", jaw=".2:4 .5:9 ^.56:-19 .68:5 .78:7 ^.83:-19 .92:4 ^.98:-19 1.15:-8 1.3:0", head=".2:-6 .5:-12 .57:9 .68:-5 .78:-9 .84:8 .92:-6 .99:9 1.2:0", neck=".2:-6 .5:-10 .57:6 .78:-6 .84:5 .92:-4 .99:6 1.2:0", y=".5:4 .57:-3 .78:3 .84:-3 .92:1 .99:-4 1.2:0", lid=".5:0 .57:.9 .66:0 .8:0 .84:.9 1.05:.9 1.15:0", **down(".5:6 .6:-12 .72:6 .86:-11 .94:4 1.03:-13 1.2:3 1.35:0", 0.025), fin=".5:-14 .58:18 .78:-10 .85:16 1.0:18 1.2:0", **sails(".5:8 .58:-8 .78:6 .85:-8 1.0:-10 1.2:0", 0.03))
    # Colpito: il corpo assorbe a onda, lentamente; la testa scatta via e poi torna a fissare chi e' stato.
    do("colpito", 0.95, x=".07:-9 .25:-8 .7:0", neck=".06:-15 .2:-9 .45:3 .65:0", head=".05:-14 .16:10 .3:6 .55:0", jaw=".05:8 .16:-16 .45:-16 .7:0", lid=".04:1 .16:1 .24:0", y=".08:4 .24:-5 .5:0", **down(".09:16 .22:-13 .38:8 .54:-4 .72:0", 0.05), fin=".06:-34 .24:18 .45:0", horn=".06:14 .2:-6 .35:0", **sails(".07:16 .2:-8 .36:4 .5:0", 0.04))
    # Schiva: il collo si piega a esse e lascia passare il colpo sopra; il corpo quasi non si muove.
    do("schiva", neck=".04:-3 .13:21 .3:20 .48:0", head=".13:-20 .3:-19 .48:0", y=".13:-7 .3:-7 .5:0", x=".13:-9 .3:-8 .5:0", jaw=".08:-18 .32:-18 .48:0", lid=".08:.4 .3:.3 .42:0", **down(".13:12 .3:9 .5:0", 0.015), fin=".12:26 .3:20 .48:0", **sails(".12:-22 .3:-20 .48:0", 0.01), horn=".12:18 .3:16 .46:0")
    do("balza", y="0:-9 .12:11 .26:14 .38:2 .44:-9 .56:2 .66:0", roll="0:5 .12:-13 .3:6 .44:6 .58:0", neck="0:6 .12:-9 .3:4 .44:8 .58:0", head="0:-6 .12:6 .3:-4 .44:-9 .58:0", jaw="0:-12 .3:-16 .43:4 .5:-14 .62:0", **down("0:-8 .12:12 .28:-14 .44:12 .56:-4 .66:0", 0.03), fin=".1:-34 .4:20 .6:0", **sails(".12:-10 .32:10 .46:-6 .6:0"), lid=".4:0 .45:.8 .54:0")
    # Cade come una corda tagliata: prima la coda, poi gli anelli uno sull'altro, il collo, e per ultima la testa: le rotaie sbattono e restano chiuse.
    do("cade", y=".08:6 .3:-6 .44:-15 .52:-12 .6:-15 1.0:-15", x=".08:-6 .4:0 1.0:0", roll=".08:-6 .3:-2 .46:4 .58:0 1.0:0", neck=".08:-14 .34:-16 .5:10 .6:15 .68:11 .76:13 1.0:13", head=".08:-12 .3:12 .46:16 .6:-20 .68:-10 .76:-13 1.0:-13", jaw=".07:9 .4:8 .56:10 ^.63:-19 1.0:-19", lid=".05:1 .14:.2 .5:.5 .66:1 1.0:1", **follow({"c1": 0.4, "c2": 0.5, "c3": 0.9, "c4": 0.7, "tail": 1.7}, ".07:12 .2:-14 .3:-4 .4:-9 1.0:-8", 0.02), fin=".1:-30 .4:24 .6:6 1.0:10", horn=".6:0 .66:12 1.0:10", **sails(".1:14 .4:-10 .55:-26 .64:-18 1.0:-21", 0.03))
    # Si rialza: la testa resta giu', pesante; sono gli anelli a tirarsi su dal basso, e per ultimo il collo la solleva.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.3, 0.86), neck=".3:0 .6:9 .8:12 1.0:-9 1.16:4 1.3:0", head=".3:0 .8:-8 1.0:12 1.12:-5 1.28:0", jaw=".3:0 .84:-3 .96:9 ^1.03:-18 1.2:-6 1.35:0", lid=".2:0 .34:-1 .46:0 1.0:0 1.05:1 1.13:0", **down(".16:9 .32:-12 .5:14 .68:-8 .9:5 1.1:0", 0.045), y=".3:0 .8:4 1.0:0", fin=".5:-20 .8:16 1.05:-10 1.2:0", **sails(".8:0 1.02:18 1.16:-8 1.3:0"))
    # Stanco: la testa pende, il collo non la regge. Impaurito: tutto raccolto dietro le proprie spire. Pronto: puntato, le rotaie che tremano.
    do("stanco", 3.6, loop=True, y=wave(3.0, 0.0, 1, -5.0), neck=wave(2.5, 0.1, 1, 9.0), head=wave(2.0, 0.2, 1, 5.0), jaw=wave(3.0, 0.1, 1, -3.0), lid="0:.5 1.5:.7 1.8:1 2.2:1 2.5:.5", **down(wave(3.0, 0.1, 1, -3.0), 0.1), fin=wave(4.0, 0.1, 1, 16.0), **sails(wave(2.0, 0.1, 1, -16.0)))
    do("teme", 1.2, loop=True, x=-9.0, y=-4.0, neck=-15.0, head=lambda p: 15.0 + 0.9 * np.sin(TAU * 13 * p), jaw=-18.0, lid=0.2, **down(lambda p: 11.0 + 1.2 * np.sin(TAU * 10 * p), 0.02), fin=24.0, **sails(-24.0))
    do("pronto", 1.0, loop=True, x=wave(1.0, 0.0, 1, -4.0), y=wave(2.0, 0.0, 1), nod=wave(1.8, 0.0, 1), neck=-5.0, head=lambda p: 6.0 + 0.5 * np.sin(TAU * 15 * p), jaw=lambda p: 4.0 + 1.0 * np.sin(TAU * 15 * p), lid=0.3, **down(wave(4.0, 0.1, 1, 7.0), 0.1), fin=wave(4.0, 0.0, 2, 14.0), **sails(wave(2.0, 0.0, 2, 10.0)))
    # Contento: uno schiocco di rotaie verso l'alto. Vinto: si alza tutto e fa correre un'onda intera, dal muso alla coda.
    do("esulta", y=".09:-5 .22:11 .38:6 .52:-2 .62:0", neck=".09:7 .22:-16 .4:-10 .54:0", head=".09:-4 .22:-3 .4:-2 .54:0", jaw=".18:9 .3:9 ^.36:-19 .5:0", lid=".2:0 .26:.8 .44:.8 .54:0", **down(".09:-8 .24:14 .38:-10 .54:0", 0.025), fin=".2:-34 .45:0", **sails(".1:-8 .22:15 .4:8 .56:0"))
    do("trionfa", y=".1:-6 .26:14 .6:12 .86:8 1.04:0", roll=".1:4 .26:-14 .8:-12 1.02:0", neck=".1:8 .26:-18 .4:-8 .52:-19 .66:-10 .8:-16 1.0:0", head=".1:-6 .26:0 .4:-10 .52:4 .66:-8 .8:0 1.0:0", jaw=".2:9 .32:9 ^.38:-19 .5:9 .6:9 ^.66:-19 .8:8 1.0:0", lid=".28:0 .36:.8 .82:.8 .94:0", **down(".1:-9 .26:16 .42:-16 .58:16 .74:-14 .9:6 1.06:0", 0.035), fin=".22:-36 .5:10 .7:-26 1.0:0", **sails(".1:-8 .26:17 .8:15 1.02:0"))
    do("sussulta", x=".07:-7 .3:-5 .6:0", neck=".07:-14 .25:-8 .5:0", head=".07:6 .25:6 .5:0", jaw=".05:4 .14:-17 .4:-17 .56:0", lid=".07:1 .16:0", **down(".08:13 .22:-6 .4:0", 0.025), fin=".07:-30 .3:0", **sails(".06:18 .3:10 .5:0"))
    afloat(made, 10.0)
    return stride(made, cammina=90.0, corre=230.0, galoppa=360.0)
