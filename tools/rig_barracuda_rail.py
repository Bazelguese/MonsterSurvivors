"""Rotaiodonte: un drago d'acqua che e' tutto un cannone. Le mascelle sono le rotaie, il corpo a esse e' la molla che regge il
rinculo. La testa e' un'arma stabilizzata: il corpo respira e ondeggia, lei resta ferma nel punto che guarda. Lento e
pesante; quando spara il contraccolpo gli corre giu' per la schiena fino alla coda, un anello dopo l'altro."""

import numpy as np

from rig_float import afloat, stride
from rig_four import TAU, book, follow, layers, rise
from rig_moves import RATE, wave

COILS = {"c1": 0.7, "c2": 0.9, "c3": 1.0, "c4": 1.1, "tail": 1.8}       # dalla schiena alla coda


def dark(clip, spans):
    """Le luci del corpo spente: da un certo secondo e per quanto."""
    t = np.arange(len(clip["tracks"]["body.y"])) / RATE
    off = np.any([(t >= start - 1e-6) & (t < start + long) for start, long in spans], 0).astype(float)
    for name in ("body", "neck", "c1", "c2", "c3", "c4", "tail", "head"):
        clip["tracks"][f"show_{name}.lungo"] = off


def clips(r):
    made, do = book(r)
    down = lambda how, lag=0.03: follow(COILS, how, lag)
    sails = lambda text, late=0.04: follow({"sail": 1.0, "sail2": 1.3}, text, late)
    # Fermo: tutto il corpo sale e scende come una boa grande, la testa no. Ogni tanto le rotaie si chiudono piano e si riaprono.
    do("fermo", 5.2, loop=True, y=wave(5.0, 0.0, 1), nod=wave(4.6, 0.0, 1), neck=wave(3.0, 0.02, 1), head=wave(-3.0, 0.02, 1), **down(wave(4.0, 0.1, 1), 0.12), jaw="0:0 2.2:0 2.9:-12 3.5:-12 3.62:3 4.0:0", lid="1.4:0 1.52:1 1.7:0 3.6:0 3.68:.6 3.9:0", fin=wave(8.0, 0.2, 2), **sails(wave(2.5, 0.0, 1), 0.1), horn="0:0 3.55:0 3.65:-5 3.95:0")
    # Va come un serpente di mare: l'onda parte dal collo e la testa ci scivola sopra.
    do("cammina", 1.6, loop=True, y=wave(4.0, 0.1, 1), nod=wave(3.0, 0.1, 1), neck=wave(5.0, 0.0, 1), head=wave(-5.0, 0.03, 1), **down(wave(7.0, 0.12, 1), 0.12), jaw=wave(2.0, 0.3, 1, -8.0), fin=wave(14.0, 0.1, 1), **sails(wave(4.0, 0.2, 1, -3.0), 0.1))
    # Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): il corpo lavora e l'arma no. Le spire si stringono e si
    # distendono a onde larghe, il collo le assorbe tutte, e il muso resta puntato, basso, con le rotaie che si aprono piano.
    do("incede", 1.15, loop=True, y=wave(7.0, 0.1, 1, -4.0), x=wave(5.0, 0.35, 1), nod=wave(6.0, 0.1, 1, 3.0), neck=wave(10.0, 0.0, 1, 3.0), head=wave(-10.0, 0.02, 1, -2.0), reach=wave(3.0, 0.6, 1, 5.0), **down(wave(15.0, 0.12, 1), 0.13), jaw=wave(6.0, 0.6, 1, 1.0), lid=0.25, fin=wave(20.0, 0.1, 1, -6.0), horn=wave(4.0, 0.3, 1, 4.0), **sails(wave(7.0, 0.2, 1, 5.0), 0.1))
    do("corre", 0.9, loop=True, y=wave(6.0, 0.1, 1), roll=wave(5.0, 0.3, 1, 5.0), nod=wave(3.0, 0.1, 1), neck=wave(7.0, 0.0, 1, -4.0), head=wave(-8.0, 0.05, 1, 2.0), reach=4.0, **down(wave(11.0, 0.12, 1), 0.13), jaw=-14.0, fin=wave(12.0, 0.1, 1, -18.0), horn=8.0, **sails(wave(4.0, 0.2, 1, -10.0), 0.1))
    do("galoppa", 0.6, loop=True, y=wave(7.0, 0.1, 1), roll=wave(6.0, 0.3, 1, 9.0), nod=wave(3.0, 0.1, 1), neck=wave(7.0, 0.0, 1, -9.0), head=wave(-8.0, 0.05, 1, 3.0), reach=7.0, **down(wave(13.0, 0.12, 1, 4.0), 0.13), jaw=-18.0, lid=0.3, fin=wave(8.0, 0.1, 1, -32.0), horn=14.0, **sails(wave(4.0, 0.2, 1, -18.0), 0.1))
    # Colpisce da serpente: si tira indietro e si carica ad arco, tutto raccolto sulle spire, a rotaie aperte... e in un attimo e' una lancia:
    # collo, schiena e muso su una riga sola. Chiude le rotaie, strappa di lato due volte e si riavvolge.
    do("morde", x=".1:-10 .32:-40 .39:-42 .455:56 .56:51 .74:28 1.06:0", y=".34:12 .39:13 .46:-6 .62:-4 .8:0", roll=".12:-6 .33:-24 .39:-26 .455:13 .58:9 .74:4 .95:0", neck=".33:-24 .39:-27 .455:-8 .56:-6 .74:4 .95:0", head=[".33:34 .39:37 .455:-11 .56:-8 .74:-5 .95:0", ".54:0 .59:13 .64:-9 .69:11 .74:-4 .8:0"], reach=".34:-10 .455:7 .74:3 1.0:0", jaw=".1:-6 .34:9 .44:11 ^.49:-19 .76:-19 .86:4 1.0:0", lid=".2:.3 .42:0 .49:.8 .74:.6 .84:0",
       c1=".34:14 .39:16 .465:-6 .6:6 .8:-3 1.0:0", c2=".35:-26 .4:-29 .475:36 .62:20 .8:-4 1.0:0", c3=".36:-14 .41:-16 .485:20 .64:12 .82:-4 1.02:0", c4=".37:16 .42:18 .495:-36 .66:-18 .84:6 1.04:0", tail=[".34:26 .41:30 .5:-44 .62:14 .74:-12 .9:0", ".54:0 .6:-7 .65:7 .7:-7 .76:0"],
       fin=".34:26 .46:-34 .7:-8 .95:0", horn=".34:-10 .46:16 .8:0", **sails(".34:13 .46:-22 .7:-6 .95:0", 0.03))
    # Piomba: si innalza, si inarca, e ricade di testa come un'onda che si rompe; la coda arriva dopo e frusta il terreno.
    do("piomba", y=".12:-6 .3:-5 .42:17 .55:22 .68:-4 .9:-4 1.1:4 1.28:0", roll=".3:-9 .46:-26 .58:6 .68:26 .74:21 .9:20 1.12:-4 1.3:0", x=".3:-8 .55:2 .69:9 .9:7 1.2:0", neck=".3:-8 .5:-14 .67:14 .76:8 .92:6 1.12:0", head=".3:8 .5:20 .67:-12 .76:4 .92:0 1.12:0", jaw=".3:-14 .55:6 .66:9 ^.71:-18 .95:-10 1.15:0", lid=".62:0 .68:.9 .84:.3 1.0:0", **down(".3:12 .5:-12 .66:-20 .78:16 .92:-6 1.08:4 1.28:0", 0.035), fin=".3:18 .5:-34 .7:18 .95:0", **sails(".4:10 .6:-14 .72:12 .9:0", 0.04))
    # Soffia: il cannone. Si ritrae e si comprime come una molla, il muso rientra fra le spire e le rotaie tremano sempre piu' forte; poi
    # tutto il corpo spara in avanti, colpo, e il rinculo lo ributta indietro e gli corre lungo la schiena.
    do("soffia", x=".12:-8 .28:-28 .315:-29 .35:20 .4:-32 .52:-22 .95:0", y=".14:-3 .3:-12 .35:6 .42:8 .6:0", roll=".14:5 .3:15 .315:15 .35:-3 .4:-16 .56:-3 .7:0", head=[".14:-10 .3:-28 .315:-28 .35:-12 .4:-26 .5:-10 .72:0", ".12~.31:0:2.2:.022"], neck=".14:9 .3:20 .315:20 .35:-4 .4:-18 .54:-5 .76:0", reach=".14:-5 .3:-12 .35:14 .42:0", jaw=[".12:-8 .3:-14 .345:14 .5:9 .68:-6 .85:0", ".12~.31:0:2.4:.022"], lid=".14:.5 .31:.7 .35:0 .4:1 .54:0",
       c1=".16:-9 .3:-20 .36:12 .43:16 .56:-6 .72:3 .88:0", c2=".17:-12 .3:-24 .37:18 .45:20 .58:-10 .74:4 .9:0", c3=".18:-6 .3:-14 .38:6 .47:18 .6:-10 .76:4 .92:0", c4=".19:8 .3:16 .39:-14 .49:14 .62:-9 .78:4 .94:0", tail=".18:14 .3:26 .4:-34 .52:26 .66:-14 .82:6 .98:0",
       fin=".31:26 .37:-40 .6:0", horn=".31:-12 .37:16 .55:0", **sails(".31:12 .37:-18 .5:9 .66:0", 0.05))
    # Posa: striscia avanti a pelo di terra, si ferma, e ci lascia cadere qualcosa dalle rotaie, come una gru; poi si ritira senza voltarsi.
    do("posa", y=".16:7 .34:-9 .5:-4 .66:-9 .86:4 1.0:0", x=".16:-12 .36:12 .52:16 .66:14 .84:-7 1.05:0", roll=".16:-6 .34:7 .52:4 .68:6 .86:-3 1.0:0", neck=".18:-10 .36:14 .66:13 .92:-2 1.05:0", head=".18:8 .34:-20 .44:-13 .52:-20 .66:-19 .9:4 1.02:0", jaw=".2:-19 .34:-19 .42:6 .56:7 .7:-10 .95:0", lid=".3:.5 .6:.5 .74:0", **down(".18:10 .38:-10 .66:-8 .95:0", 0.04), fin=".3:20 .6:16 .9:0", **sails(".22:-4 .4:8 .66:6 .95:0"))
    # Chiama: sale a strappi, un anello alla volta come una scala, fino a stare ritto; le rotaie al cielo battono un colpo secco, e scende di peso.
    do("chiama", y=".1:-8 .2:3 .28:2 .4:11 .48:10 .6:18 .86:17 1.02:-7 1.14:2 1.24:0", x=".12:5 .3:-3 .6:-12 .86:-12 1.04:4 1.2:0", roll=".12:8 .22:-6 .3:-5 .42:-15 .5:-14 .62:-25 .86:-25 1.04:7 1.2:0", neck=".12:8 .28:-6 .44:-15 .62:-24 .86:-25 1.06:5 1.2:0", head=".12:-10 .26:12 .36:4 .46:15 .56:6 .66:-4 .86:-4 1.06:-5 1.2:0", jaw=[".12:-18 .6:-16 .68:10 .76:10 ^.8:-19 .9:-16 1.04:0", ".66~.76:0:1.5:.024"], lid=".6:0 .66:.5 .86:.5 .96:0", **down(".12:-10 .26:8 .4:12 .62:20 .86:14 1.08:-7 1.24:0", 0.04), fin=".12:16 .3:-14 .46:-26 .62:-42 .86:-38 1.08:0", horn=".3:-6 .62:-12 .86:-10 1.05:0", **sails(".12:-10 .3:6 .6:20 .86:18 1.06:-5 1.2:0", 0.03))
    # Incita: batte le rotaie: clac... clac clac, e a ogni colpo la schiena risponde.
    do("incita", jaw=".2:4 .5:9 ^.56:-19 .68:5 .78:7 ^.83:-19 .92:4 ^.98:-19 1.15:-8 1.3:0", head=".2:-6 .5:-12 .57:9 .68:-5 .78:-9 .84:8 .92:-6 .99:9 1.2:0", neck=".2:-6 .5:-10 .57:6 .78:-6 .84:5 .92:-4 .99:6 1.2:0", y=".5:4 .57:-3 .78:3 .84:-3 .92:1 .99:-4 1.2:0", lid=".5:0 .57:.9 .66:0 .8:0 .84:.9 1.05:.9 1.15:0", **down(".5:6 .6:-12 .72:6 .86:-11 .94:4 1.03:-13 1.2:3 1.35:0", 0.025), fin=".5:-14 .58:18 .78:-10 .85:16 1.0:18 1.2:0", **sails(".5:8 .58:-8 .78:6 .85:-8 1.0:-10 1.2:0", 0.03))
    # Colpito: il corpo assorbe a onda, lentamente; la testa scatta via e poi torna a fissare chi e' stato.
    do("colpito", 0.95, x=".07:-9 .25:-8 .7:0", neck=".06:-15 .2:-9 .45:3 .65:0", head=".05:-14 .16:10 .3:6 .55:0", jaw=".05:8 .16:-16 .45:-16 .7:0", lid=".04:1 .16:1 .24:0", y=".08:4 .24:-5 .5:0", **down(".09:16 .22:-13 .38:8 .54:-4 .72:0", 0.05), fin=".06:-34 .24:18 .45:0", horn=".06:14 .2:-6 .35:0", **sails(".07:16 .2:-8 .36:4 .5:0", 0.04))
    # Schiva: il collo si piega a esse e lascia passare il colpo sopra; il corpo quasi non si muove.
    do("schiva", neck=".05:-6 .15:26 .27:23 .36:-6 .5:0", head=".05:4 .15:-26 .27:-20 .37:6 .5:0", y=".05:3 .15:-15 .27:-12 .38:4 .52:0", x=".05:3 .15:-16 .28:-14 .5:0", roll=".15:-5 .28:-4 .42:0", jaw=".08:-18 .3:-18 .4:4 .5:0", lid=".08:.4 .3:.3 .42:0", **down(".06:-7 .16:13 .28:8 .4:-8 .52:0", 0.02), fin=".14:28 .28:20 .38:-12 .5:0", **sails(".14:-22 .28:-18 .4:10 .52:0", 0.015), horn=".14:18 .3:14 .42:-4 .5:0")
    do("balza", y="0:-12 .13:18 .28:13 .42:-10 .52:4 .64:0", roll="0:9 .1:-18 .26:4 .42:10 .52:-3 .64:0", x="0:-8 .13:-14 .3:3 .42:7 .54:-2 .66:0", neck="0:12 .12:-14 .3:6 .43:10 .58:0", head="0:-14 .1:12 .26:6 .42:-16 .5:5 .62:0", jaw="0:-12 .3:-16 .43:4 .5:-14 .62:0", **down("0:-14 .12:18 .28:-20 .44:16 .56:-4 .66:0", 0.03), fin=".1:-34 .4:20 .6:0", **sails(".12:-10 .32:10 .46:-6 .6:0"), lid=".4:0 .45:.8 .54:0")
    # Cade come una corda tagliata: gli si spengono le luci, si impenna a vuoto, e poi si svolge a terra dalla testa alla coda. Resta lungo
    # disteso, le vele afflosciate, le rotaie chiuse, spento.
    do("cade", y=".09:9 .24:4 .4:-60 .52:-52 .6:-90 1.0:-90", x=".09:-12 .24:-14 .42:14 .6:34 .74:40 1.0:40", roll=".09:-14 .22:-18 .4:14 .5:10 .62:0 .72:6 1.0:4", neck=".09:-16 .24:-20 .4:8 .5:-10 .62:-34 .7:-27 1.0:-30", head=".09:-14 .26:14 .4:12 .47:-14 .56:10 .66:2 .76:6 1.0:6", jaw=".07:9 .36:8 .42:-19 .5:3 .58:-19 1.0:-19", lid=".05:1 .14:.2 .32:.5 .42:1 1.0:1",
       c1=".09:9 .22:-10 .42:34 .56:14 .66:22 1.0:18", c2=".1:9 .24:-14 .46:40 .58:86 .68:76 1.0:80", c3=".11:8 .26:-14 .48:10 .62:26 .72:17 1.0:20", c4=".12:8 .28:-6 .48:-10 .66:-88 .76:-76 1.0:-80", tail=".12:18 .3:-20 .5:40 .62:30 .72:-44 .8:-22 .88:-34 1.0:-30", fin=".1:-30 .34:26 .5:-6 .62:46 1.0:40", horn=".4:-10 .46:26 .56:12 .64:40 1.0:36", **sails(".1:14 .4:-8 .52:4 .62:-32 .72:-22 1.0:-26", 0.02))
    # Si rialza: la testa resta giu', pesante; sono le spire a richiamarsi e a tirarsi su dal basso, e per ultimo il collo la solleva.
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.24, 0.8), neck=".3:0 .56:12 .8:16 1.0:-9 1.16:4 1.3:0", head=".3:0 .56:-14 .8:-12 1.0:12 1.12:-5 1.28:0", jaw=".3:0 .84:-3 .96:9 ^1.03:-18 1.2:-6 1.35:0", lid=".2:0 .4:-1 .52:0 1.0:0 1.05:1 1.13:0", tail=".1:0 .18:22 .26:-14 .4:16 .6:-12 .8:12 1.0:0", **{bone: how for bone, how in down(".2:0 .34:-8 .5:14 .68:-10 .9:5 1.1:0", 0.045).items() if bone != "tail"}, y=".3:0 .8:4 1.0:0", fin=".5:-20 .8:16 1.05:-10 1.2:0", **sails(".8:0 1.02:18 1.16:-8 1.3:0"))
    # Stanco: la testa pende, il collo non la regge. Impaurito: tutto raccolto dietro le proprie spire. Pronto: puntato, le rotaie che tremano.
    do("stanco", 3.6, loop=True, y="0:-16 1.6:-20 2.1:-25 2.4:-25 2.65:-13 3.6:-16", neck="0:12 1.6:15 2.1:20 2.4:20 2.65:6 3.0:13 3.6:12", head="0:4 1.6:7 2.1:11 2.4:11 2.6:-7 3.0:5 3.6:4", jaw="0:3 1.6:6 2.3:9 2.55:-14 2.9:2 3.6:3", lid="0:.55 1.5:.7 1.95:1 2.4:1 2.56:.05 3.0:.45 3.6:.55", **down("0:-5 1.8:-9 2.35:-9 2.65:7 3.05:-6 3.6:-5", 0.1), fin="0:18 2.1:28 2.4:28 2.6:-10 3.0:16 3.6:18", **sails("0:-18 2.1:-26 2.4:-26 2.65:2 3.05:-16 3.6:-18", 0.08))
    do("teme", 1.2, loop=True, x=lambda p: -14.0 + 1.2 * np.sin(TAU * 12 * p), y=wave(2.0, 0.0, 1, -12.0), roll=wave(2.0, 0.1, 1, -7.0), neck=wave(2.5, 0.0, 1, -15.0), head=lambda p: 22.0 + 2.0 * np.sin(TAU * 12 * p), reach=-4.0, jaw=lambda p: -14.0 + 4.0 * np.sin(TAU * 10 * p), lid="0:.1 .6:.1 .7:1 .82:.1 1.2:.1", **down(lambda p: 9.0 + 2.5 * np.sin(TAU * 6 * p), 0.03), fin=wave(6.0, 0.0, 5, 26.0), **sails(wave(3.0, 0.0, 5, -24.0)))
    do("pronto", 1.0, loop=True, x=lambda p: -10.0 + 0.6 * np.sin(TAU * 15 * p), y="0:-5 .3:-10 .5:-11 .62:-3 .8:-7 1.0:-5", nod=wave(1.8, 0.0, 1), roll="0:4 .3:7 .5:7 .62:2 .8:5 1.0:4", neck="0:3 .5:7 .62:-1 1.0:3", head=lambda p: -6.0 + 1.6 * np.sin(TAU * 2 * p) + 0.5 * np.sin(TAU * 15 * p), jaw=lambda p: 4.0 + 1.0 * np.sin(TAU * 15 * p), lid=0.3, **down(wave(4.0, 0.1, 2, -8.0), 0.1), fin=wave(4.0, 0.0, 2, 14.0), **sails(wave(2.0, 0.0, 2, 10.0)))
    # Contento: uno schiocco di rotaie verso l'alto. Vinto: si alza tutto e fa correre un'onda intera, dal muso alla coda.
    do("esulta", y=".09:-5 .22:11 .38:6 .52:-2 .62:0", neck=".09:7 .22:-16 .4:-10 .54:0", head=".09:-4 .22:-3 .4:-2 .54:0", jaw=".18:9 .3:9 ^.36:-19 .5:0", lid=".2:0 .26:.8 .44:.8 .54:0", **down(".09:-8 .24:14 .38:-10 .54:0", 0.025), fin=".2:-34 .45:0", **sails(".1:-8 .22:15 .4:8 .56:0"))
    do("trionfa", y=".1:-6 .26:14 .6:12 .86:8 1.04:0", roll=".1:4 .26:-14 .8:-12 1.02:0", neck=".1:8 .26:-18 .4:-8 .52:-19 .66:-10 .8:-16 1.0:0", head=".1:-6 .26:0 .4:-10 .52:4 .66:-8 .8:0 1.0:0", jaw=".2:9 .32:9 ^.38:-19 .5:9 .6:9 ^.66:-19 .8:8 1.0:0", lid=".28:0 .36:.8 .82:.8 .94:0", **down(".1:-9 .26:16 .42:-16 .58:16 .74:-14 .9:6 1.06:0", 0.035), fin=".22:-36 .5:10 .7:-26 1.0:0", **sails(".1:-8 .26:17 .8:15 1.02:0"))
    do("sussulta", x=".06:-6 .14:-20 .3:-6 .42:3 .56:0", y=".06:-6 .16:7 .3:-3 .44:0", roll=".08:-12 .2:7 .32:-4 .46:0", neck=".08:-18 .2:6 .34:-4 .5:0", head=".06:18 .16:-12 .28:8 .4:-3 .52:0", jaw=".07:9 .18:-17 .4:-17 .56:0", lid=".07:1 .16:1 .24:0", **down(".08:17 .21:-13 .35:6 .5:0", 0.03), fin=".08:-34 .22:16 .4:0", **sails(".08:18 .22:-8 .4:4 .52:0"))
    dark(made["cade"], [(0.12, 0.05), (0.24, 0.04), (0.34, 0.07), (0.42, 9.0)])
    dark(made["si_rialza"], [(0.0, 0.42), (0.47, 0.06), (0.62, 0.04)])
    afloat(made, 10.0)
    return stride(made, cammina=90.0, incede=168.2, corre=230.0, galoppa=360.0)
