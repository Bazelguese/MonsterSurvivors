"""Il calamaro volante di mezzo: un giovane aliante sbruffone. Sospeso sulle ali larghe, ogni pretesto e' buono per un giro della morte:
schiaffeggia con l'ala a meta' di una capriola, frena spalancandole come un paracadute, saluta coi tentacolini appoggiato sulla schiena,
fa l'occhiolino. Quando il motore si spegne sbatte le ali a vuoto, guarda giu', e si stampa di piatto."""

import numpy as np

import rig_squid
from rig_four import TAU, book, curve, follow, layers, rise
from rig_float import afloat, stride
from rig_moves import wave
from rig_squid import times

HOVER = 24.0


def near(how, lag=0.03):
    """L'ala vicina (+ = in su), dalla spalla alla punta."""
    return follow({"wing1": 0.40, "wing2": 0.34, "wing3": 0.36}, how, lag)


def far(how, lag=0.03):
    return follow({"far1": -0.24, "far2": -0.30, "far3": -0.36}, how, lag)


def wings(how, lag=0.03):
    return layers(near(how, lag), far(how, lag))


def arms(how, lag=0.03):
    """I tentacolini appesi (+ = verso la coda), la punta dopo la radice, uno dopo l'altro."""
    return layers(*(follow({a: 0.46, a + "b": 0.42}, how, lag + 0.006 * i) for i, a in enumerate(("arm1", "arm0", "arm2", "arm3"))))


def splay(how):
    """I tentacolini si aprono a ventaglio (o, col meno, si stringono)."""
    return layers(*(follow({a: k, a + "b": 0.7 * k}, how, 0.02) for a, k in (("arm0", -1.0), ("arm1", -0.7), ("arm2", 0.8), ("arm3", 0.6))))


def look(x=0.0, y=0.0):
    return {"pupil_near_x": x, "pupil_near_y": y, "pupil_far_x": times(x, 0.5), "pupil_far_y": y}


def ears(how):
    return follow({"ear_near": 1.0}, how) | follow({"ear_far": -0.8}, how)


def grin(how):
    return {"mouth_largo": how, "mouth_lungo": times(how, 1.4)}


def clips(r):
    made, write = book(r)

    def do(title, s=None, loop=False, stretch=0.0, wide=0.0, wink=0.0, **how):
        write(title, s, loop, **how)
        clip = made[title]
        s, t = clip["seconds"], clip["tracks"]
        a = curve(s, stretch, loop)
        t["head.lungo"], t["head.largo"] = t.get("head.lungo", 0.0) + a, t.get("head.largo", 0.0) - 0.35 * a
        t["lid_near.lungo"] = np.clip(t["lid_near.lungo"] + curve(s, wink, loop), 0, 1)
        clip["wide"] = curve(s, wide, loop)

    # Fermo: due colpi d'ala larghi e pigri; poi si appoggia sull'aria, ti sventola la punta dell'ala e strizza l'occhio.
    do("fermo", 4.4, loop=True, y="0:0 .5:7 1.1:-3 1.6:7 2.2:-2 2.7:6 3.5:8 4.0:-3 4.4:0", x="0:0 2.2:0 2.7:-5 3.5:-4 4.0:0 4.4:0", roll="0:0 .5:-2 1.1:2 1.6:-2 2.2:3 2.7:-13 3.5:-11 4.0:3 4.4:0", head="0:0 2.2:0 2.8:5 3.5:5 4.0:0 4.4:0",
       **layers(near("0:4 .3:-26 .8:24 1.4:-26 1.9:24 2.35:-20 2.75:44 2.9:20 3.05:46 3.2:20 3.35:44 3.8:-24 4.2:14 4.4:4"), far("0:4 .3:-26 .8:24 1.4:-26 1.9:24 2.35:-20 2.8:14 3.4:8 3.8:-24 4.2:14 4.4:4"), arms([wave(8.0, 0.2, 4), "0:0 2.3:0 2.8:-22 3.5:-18 4.1:8 4.4:0"])), ears="0:0 2.4:0 2.7:26 3.5:20 3.9:0 4.4:0", wink="0:0 2.96:0 3.04:1 3.3:1 3.4:0 4.4:0", lid="0:0 1.2:0 1.27:1 1.36:0 4.4:0", **grin("0:0 2.6:0 2.8:.3 3.5:.3 3.9:0 4.4:0"), **look("0:0 2.4:0 2.6:3 3.6:3 3.8:0 4.4:0"))
    # Cammina: un colpo d'ala lungo a ogni giro; il muso sale mentre le ali scendono, si inclina un po' di qua e un po' di la'.
    do("cammina", 1.1, loop=True, y=wave(8.0, 0.62, 1), x=wave(4.0, 0.45, 1), roll=wave(5.0, 0.35, 1, 5.0), head=wave(3.0, 0.5, 1), stretch=wave(0.035, 0.6, 1), **layers(wings(wave(40.0, 0.0, 1, -2.0)), arms(wave(14.0, 0.5, 1, 18.0))), ears=wave(10.0, 0.4, 1))
    # Corre: chino in avanti, colpi fitti, i tentacolini tirati indietro.
    do("corre", 0.56, loop=True, y=wave(6.0, 0.62, 1), x=wave(5.0, 0.4, 1, 3.0), roll=wave(4.0, 0.35, 1, 19.0), head=wave(3.0, 0.5, 1, -6.0), stretch=wave(0.05, 0.55, 1, 0.02), **layers(wings(wave(48.0, 0.0, 1, -4.0), 0.022), arms(wave(12.0, 0.4, 1, 44.0))), ears=wave(8.0, 0.4, 1, -22.0), **look(3.0), **grin(0.2))
    # Galoppa: una bracciata d'ali sola, a tutta forza, e scivola a lungo tenendole tese all'indietro.
    do("galoppa", 0.84, loop=True, y="0:4 .1:-6 .28:14 .5:8 .7:2 .84:4", x="0:-6 .12:-10 .3:14 .55:6 .84:-6", roll="0:20 .12:12 .28:36 .5:32 .7:26 .84:20", head="0:-6 .12:0 .28:-14 .5:-10 .84:-6", stretch="0:0 .12:-.07 .28:.12 .5:.06 .84:0", **layers(wings("0:40 .1:58 .27:-62 .42:-34 .6:-8 .74:16 .84:40", 0.02), arms("0:40 .14:24 .3:58 .5:52 .84:40")), ears="0:-20 .14:6 .3:-44 .5:-34 .84:-20", **look(3.0), **grin(0.25))
    stride(made, cammina=230.0, corre=330.0, galoppa=850.0)
    # Colpisce: carica l'ala all'indietro, si butta in una capriola in avanti e a meta' giro l'ala gli passa sopra la testa e schiaffeggia: SCIAFF. Finisce il giro e si ricompone.
    do("morde", x=".12:-6 .3:-22 .36:-20 .46:34 .56:38 .76:12 .95:-3 1.1:0", y=".12:6 .3:20 .36:26 .46:18 .56:12 .74:22 .9:-4 1.05:0", roll=".12:8 .3:-34 .35:-36 .46:140 .56:196 .74:374 .86:353 .98:360 1.15:360", stretch=".3:-.08 .42:.12 .47:-.08 .6:0", **layers(near(".12:-12 .3:46 .36:50 .43:-34 .49:34 .6:8 .76:-40 .92:22 1.08:0", 0.012), far(".12:-12 .3:30 .36:34 .43:-30 .5:20 .62:0 .76:-40 .92:22 1.08:0", 0.012), arms(".3:-24 .36:-20 .46:52 .58:34 .74:30 .9:-14 1.05:0")), ears=".3:24 .46:-40 .7:-20 .9:8 1.0:0", lid=".42:0 .46:.6 .52:0", **grin(".3:.3 .9:.3 1.1:0"), **look(".2:3 .4:3 .5:0"))
    # Piomba: sale chiudendo le ali sulla testa, si rovescia e viene giu' di naso; all'ultimo spalanca le ali e sbatte l'aria a terra: PAM.
    do("piomba", x=".3:-10 .5:4 .64:16 .7:16 .9:12 1.2:0", y=".12:-8 .3:-18 .46:44 .54:52 .64:4 .69:-12 .8:-8 .95:14 1.15:4 1.3:0", roll=".12:4 .3:-10 .42:-24 .54:26 .63:54 .69:4 .78:-6 .95:4 1.15:0", stretch=".3:-.1 .42:.13 .62:.14 .7:-.16 .82:-.04 1.0:.03 1.15:0", **layers(wings(".12:-20 .3:-70 .4:56 .54:64 .62:60 .66:66 .72:-74 .84:-60 1.0:34 1.18:-8 1.32:0", 0.012), arms(".3:-20 .44:40 .6:46 .7:0 .8:-10 1.0:6 1.2:0"), splay(".66:0 .72:44 .86:30 1.0:0")), ears=".3:-20 .44:-34 .62:-44 .7:34 .9:0", lid=".64:0 .69:1 .8:1 .88:0", **grin(".9:0 1.0:.3 1.2:.3 1.35:0"), **look("0:0 .5:0 .56:0 1.4:0", "0:0 .5:-3 .64:-3 .72:0 1.4:0"))
    # Soffia: rovescia le ali dietro la schiena, poi le batte avanti tutte e due insieme: la folata gli parte da sotto il muso, e lui rincula ondeggiando.
    do("soffia", x=".1:-4 .24:-16 .28:-17 .36:12 .48:-10 .7:-14 .95:0", y=".1:4 .24:16 .28:17 .36:-8 .5:6 .7:10 .95:0", roll=".1:-6 .24:-28 .28:-30 .36:16 .48:-4 .62:-14 .8:4 .95:0", stretch=".24:.08 .29:.09 .36:-.12 .48:.04 .6:0", **layers(wings(".1:12 .24:60 .28:64 .37:-78 .5:-66 .66:-20 .82:16 1.0:0", 0.01), arms(".24:-26 .28:-28 .36:34 .5:52 .7:-20 .9:6 1.05:0")), ears=".24:30 .36:-40 .55:-20 .8:8 .95:0", lid=".26:0 .3:.55 .44:.55 .54:0", **grin(".24:.2 .8:.2 1.0:0"))
    # Posa: cala basso, si chiude le ali attorno come un mantello mentre i tentacolini impastano; poi, voila', le spalanca e si pavoneggia.
    do("posa", x=".24:4 .5:4 .7:-6 .95:0", y=".12:6 .24:-22 .34:-26 .42:-22 .5:-26 .64:18 .8:14 1.0:0", roll=".24:10 .5:10 .66:-14 .84:-10 1.0:0", stretch=".24:-.05 .34:-.1 .42:-.04 .5:-.1 .64:.08 .8:0", **layers(near(".1:14 .24:-86 .52:-90 .66:42 .76:34 .86:40 1.05:0", 0.012), far(".1:14 .24:-60 .52:-64 .66:36 .76:28 .86:34 1.05:0", 0.012), arms(".24:0 .3:30 .36:-28 .42:30 .48:-28 .54:20 .66:-20 .84:-10 1.0:0", 0.0)), ears=".24:-30 .5:-30 .66:30 .84:24 1.0:0", lid=".24:0 .3:.6 .5:.6 .58:0", wink=".7:0 .75:1 .88:1 .94:0", **grin(".6:0 .7:.35 .9:.35 1.05:0"), **look("0:0 1.15:0", ".24:-3 .5:-3 .6:0"))
    # Chiama: si sdraia sull'aria a pancia avanti e saluta coi tentacolini tutti insieme, come chi e' arrivato in porto.
    do("chiama", x=".28:-8 .86:-8 1.1:0", y=".12:-6 .3:18 .5:14 .7:20 .9:14 1.1:0", roll=".12:8 .3:-46 .5:-42 .7:-47 .88:-42 1.08:4 1.2:0", head=".28:10 .88:10 1.08:0", **layers(near(".12:-24 .28:44 .38:10 .5:48 .62:10 .74:48 .88:20 1.06:-14 1.2:0"), far(".12:-24 .3:-26 .5:-18 .7:-26 .88:-18 1.06:-10 1.2:0"), arms(".12:16 .28:-50 .36:-4 .44:-60 .52:-4 .60:-60 .68:-4 .76:-60 .86:-10 1.0:14 1.15:0", 0.035)), ears=".3:28 .4:0 .5:28 .6:0 .7:28 .86:0", wink=".5:0 .56:1 .72:1 .8:0", **grin(".2:0 .32:.45 .9:.45 1.08:0"))
    # Incita: due colpi d'ala da sotto in su, su, su!; poi scatta avanti e punta col muso, come la rincorsa di un aeroplano.
    do("incita", x=".2:-4 .55:-4 .82:-16 .96:22 1.1:18 1.35:0", y=".08:-10 .22:14 .36:-10 .52:18 .8:-6 .96:10 1.12:8 1.35:0", roll=".2:-8 .36:4 .52:-12 .8:-22 .96:30 1.1:26 1.32:-3 1.44:0", head=".96:-14 1.1:-12 1.32:0", stretch=".2:.06 .36:-.05 .52:.08 .8:-.08 .96:.1 1.12:.04 1.3:0", **layers(wings(".08:34 .2:-54 .34:40 .5:-60 .66:20 .82:60 .96:-40 1.1:-22 1.3:14 1.44:0", 0.018), arms(".2:20 .36:-10 .52:24 .8:-30 .96:56 1.12:40 1.36:0")), ears=".2:26 .36:-10 .52:30 .82:20 .96:-34 1.3:0", **grin(".5:.2 .9:.4 1.2:.4 1.4:0"), **look(".7:3 1.2:3 1.4:0"), lid=".7:0 .76:1 .84:0")
    # Colpito: parte all'indietro come un frisbee, un giro intero con le ali molli; poi le spalanca, si ferma dondolando e fa finta di niente.
    do("colpito", 1.05, x=".06:-14 .2:-34 .4:-42 .55:-30 .8:-6 1.0:0", y=".06:6 .2:16 .4:14 .5:-8 .62:4 .8:0", roll=".06:-34 .2:-160 .34:-300 .46:-392 .58:-346 .7:-366 .84:-360 1.05:-360", stretch=".04:-.16 .12:.08 .4:0 .47:-.08 .6:0", **layers(near(".05:40 .14:-40 .3:-24 .42:-40 .5:40 .62:-14 .76:8 .9:0"), far(".05:-10 .14:-40 .3:10 .42:-20 .5:34 .62:-14 .76:8 .9:0"), arms(".05:-40 .2:46 .36:40 .5:-34 .66:14 .82:0")), ears=".05:-30 .3:-30 .48:30 .66:0", lid=".03:1 .3:1 .42:0", wide=".4:0 .48:.8 .7:.3 .84:0", **look("0:0 .72:0 .8:-3 .95:-3 1.05:0"))
    # Schiva: un colpo d'ala secco all'ingiu' e schizza in alto stretto stretto: gli passa tutto sotto la pancia.
    do("schiva", x=".05:3 .15:-10 .36:-10 .55:0", y=".05:-12 .15:44 .27:50 .36:42 .48:-5 .55:0", roll=".05:4 .15:-10 .36:6 .48:0", stretch=".05:-.14 .14:.12 .27:-.05 .36:0 .47:-.08 .55:0", **layers(wings(".045:44 .13:-84 .24:-70 .36:40 .46:16 .55:0", 0.008), arms(".05:0 .15:60 .3:50 .42:0"), splay(".1:0 .18:-60 .34:-50 .44:0")), ears=".05:20 .15:-40 .36:20 .5:0", wide=".08:0 .15:.9 .34:.6 .46:0", **look("0:0 .15:0 .55:0", "0:0 .14:-4 .36:-4 .48:0 .55:0"))
    # Torna: frena con tutte e due le ali aperte come un paracadute e il corpo gli dondola sotto, avanti e indietro.
    do("balza", x="0:34 .14:22 .3:8 .44:-4 .58:2 .7:0", y="0:10 .14:26 .3:16 .44:2 .56:4 .7:0", roll="0:34 .1:0 .2:-34 .34:18 .48:-9 .6:3 .7:0", stretch="0:.08 .12:-.08 .24:.06 .36:0 .7:0", **layers(near("0:-40 .1:42 .24:50 .4:30 .54:-8 .7:0", 0.012), far("0:-40 .1:20 .24:26 .4:18 .54:-8 .7:0", 0.012), arms("0:50 .12:20 .22:-44 .36:30 .5:-14 .62:0")), ears="0:-30 .14:36 .4:0", lid="0:.4 .1:0 .36:0", **grin("0:0 .3:.3 .5:.3 .7:0"))
    # Cade: le ali sbattono a vuoto, una, due, tre volte; guarda giu', guarda te; e si stampa di piatto. Per ultima si affloscia l'ala rimasta su.
    do("cade", x=".3:-2 .5:4 1.0:6", y=".06:6 .14:-2 .22:3 .34:2 .44:4 .62:-56 .7:-40 .78:-54 1.0:-54", roll=".14:-6 .22:5 .32:-4 .46:-8 .62:10 .7:3 .78:9 1.0:8", stretch=".34:0 .46:.1 .56:.12 .63:-.22 .71:-.08 .8:-.18 1.0:-.17", **layers(near(".06:40 .11:-40 .17:40 .22:-40 .28:36 .36:8 .5:56 .6:62 .68:0 1.0:0", 0.01), {"wing1": ".6:0 .68:-66 .75:-50 .84:-60 1.0:-58", "wing2": ".6:0 .69:-14 .77:16 .86:4 1.0:6", "wing3": ".6:0 .69:-30 .77:26 .86:8 1.0:12"}, far(".06:40 .11:-40 .17:40 .22:-40 .28:36 .36:8 .5:50 .62:52 .7:44 .78:46 .9:0 1.0:0", 0.01), {"far1": ".78:0 .9:80 .95:70 1.0:72", "far2": ".78:0 .9:16 .95:30 1.0:26", "far3": ".78:0 .9:-10 .95:20 1.0:14"}, arms(".3:0 .5:0 .64:10 1.0:10"), follow({"arm1": -100, "arm1b": -30, "arm0": -50, "arm0b": -30, "arm2": 58, "arm2b": 16, "arm3": 34, "arm3b": 0}, ".5:0 .63:1.1 .72:.8 .82:1 1.0:1", 0.0)), ears=".5:40 .64:-46 .74:-30 .84:-42 1.0:-42", lid=".62:0 .66:1 1.0:1", wide=".3:0 .38:.9 .6:.9 .66:0", **look("0:0 1.0:0", ".28:0 .34:-4 .42:-4 .46:0"), **grin(".34:-.4 .66:-.55 1.0:-.55"))
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.42, 0.78), y=".42:0 .5:-3 .66:4 .82:26 .94:18 1.1:-5 1.26:0", roll=".42:0 .6:-10 .78:-6 .94:-10 1.1:3 1.24:0", **layers(near(".2:0 .3:12 .38:0 .5:30 .6:-12 .7:64 .82:-46 .94:40 1.06:-34 1.18:14 1.3:0"), far(".46:0 .56:20 .64:-6 .7:50 .82:-46 .94:40 1.06:-34 1.18:14 1.3:0"), arms(".6:0 .82:24 .96:-14 1.1:0")), ears=".56:0 .7:20 .9:30 1.1:0", lid=".5:0 .56:-.5 .66:-.5 .78:0 .96:0 1.0:1 1.06:0", **grin(".9:0 1.0:.35 1.2:.35 1.36:0"))
    # Stanco: perde quota piano piano con le ali che pendono; quando se ne accorge da' due colpi pesanti, torna su, e ricomincia a calare.
    do("stanco", 3.2, loop=True, y="0:6 .8:-2 1.6:-14 2.0:-19 2.2:-17 2.5:0 2.8:3 3.2:6", x="0:0 1.6:2 2.4:-2 3.2:0", roll="0:4 .8:8 1.6:13 2.0:16 2.25:4 2.6:-4 2.9:2 3.2:4", head="0:2 1.6:6 2.0:9 2.3:0 3.2:2", stretch="0:-.02 1.6:-.05 2.0:-.08 2.3:.05 2.6:0 3.2:-.02", **layers(wings("0:-26 .5:-18 1.0:-34 1.5:-34 2.0:-48 2.18:34 2.38:-60 2.58:30 2.78:-48 3.0:-14 3.2:-26", 0.045), arms("0:0 .8:4 1.6:-6 2.1:-10 2.4:18 2.8:-6 3.2:0")), ears="0:-26 1.6:-34 2.0:-42 2.3:0 2.8:-14 3.2:-26", lid="0:.4 1.0:.55 1.7:.85 2.04:1 2.12:0 2.6:.1 3.2:.4", **grin("0:-.25 2.0:-.35 2.4:0 3.2:-.25"))
    # Impaurito: chiude le ali sopra la testa come un ombrello, tira su i tentacolini e trema tutto appeso li' in alto.
    do("teme", 1.5, loop=True, x=lambda p: -10.0 + 1.2 * np.sin(TAU * 18 * p), y=wave(2.0, 0.0, 1, 10.0), roll=wave(3.0, 0.2, 1, -14.0), head=6.0, stretch=-0.09, **layers(wings(lambda p: 62.0 + 1.8 * np.sin(TAU * 18 * p), 0.0), splay(-46.0)), ears=lambda p: -34.0 + 3.0 * np.sin(TAU * 18 * p), wide=wave(0.04, 0.0, 5, 1.0), **grin(-0.45), **look("0:3 .6:3 .66:-4 1.0:-4 1.06:3 1.5:3"), lid="0:0 1.2:0 1.25:1 1.3:0 1.5:0")
    # Pronto: naso in giu', colpetti d'ala fitti e corti, come un motore al minimo; i tentacolini raccolti dietro.
    do("pronto", 0.96, loop=True, y=wave(3.0, 0.3, 2, 2.0), x=wave(3.0, 0.1, 1, -6.0), roll=wave(2.4, 0.2, 1, 15.0), head=wave(2.0, 0.3, 2, -9.0), **layers(wings(wave(17.0, 0.0, 2, 26.0), 0.02), arms(wave(6.0, 0.3, 2, 34.0))), ears=wave(7.0, 0.2, 2, 16.0), **look(4.0), **grin(0.3))
    # Contento: giro della morte all'indietro sul posto, stretto e veloce.
    do("esulta", y=".08:-10 .2:18 .36:30 .5:6 .6:0", x=".2:6 .36:-6 .52:0", roll=".08:12 .2:-90 .36:-250 .5:-374 .58:-358 .66:-360", **layers(wings(".07:44 .16:-56 .34:-44 .48:36 .58:-8 .66:0", 0.012), arms(".08:-10 .2:44 .36:44 .5:-16 .62:0")), ears=".08:20 .22:-30 .5:26 .62:0", lid=".12:0 .2:.8 .4:.8 .5:0", **grin(".1:.4 .5:.4 .66:0"))
    # Trionfa: sale con le ali a V e dondola da un'ala all'altra, come un aeroplano che saluta il campo.
    do("trionfa", y=".09:-10 .24:20 .4:24 .56:20 .72:26 .88:18 1.02:-3 1.12:0", x=".24:4 .4:-5 .56:5 .72:-5 .88:0", roll=".09:4 .24:-26 .4:22 .56:-26 .72:20 .88:-14 1.02:2 1.12:0", **layers(near(".09:-40 .22:46 .4:26 .56:48 .72:26 .88:44 1.04:-8 1.12:0"), far(".09:-40 .22:20 .4:44 .56:20 .72:44 .88:26 1.04:-8 1.12:0"), arms(".24:-24 .4:24 .56:-24 .72:24 .88:-12 1.04:0")), ears=".24:26 .4:6 .56:28 .72:6 .9:24 1.05:0", wink=".5:0 .56:1 .74:1 .82:0", **grin(".12:0 .24:.45 .9:.45 1.08:0"))
    # Trasale: le ali scattano su dritte, resta appeso un attimo senza fiato, poi si ricompone di corsa.
    do("sussulta", x=".06:-8 .3:-10 .6:0", y=".06:16 .2:12 .34:-6 .46:2 .6:0", roll=".06:-16 .26:-12 .4:4 .54:0", stretch=".06:.1 .2:.04 .34:-.06 .5:0", **layers(wings(".07:70 .24:62 .36:-30 .48:10 .6:0", 0.006), splay(".06:46 .24:-30 .4:0")), ears=".06:44 .24:30 .38:-16 .5:0", wide=".04:0 .08:1.05 .28:.8 .44:0", **grin(".05:-.5 .28:-.4 .44:0"))

    afloat(made, HOVER, bob=2.0, found=(0.42, 0.62))
    rig_squid.puffs(made, ["puff"], {"soffia": {"puff": [(0.34, 0.8)]}})
    rig_squid.fly(made["soffia"], "puff", x=".34:84 .5:132 .8:196 1.15:196", y=".34:-14 .5:-10 .8:2 1.15:2", big=".34:-.7 .42:-.35 .52:-.06 .66:.08 .74:.1 .8:-.9 1.15:-.9", turn=".34:16 .5:0 .8:-10 1.15:0")
    for clip in made.values():
        for eye in ("near", "far"):
            clip["tracks"][f"lid_wide_{eye}.lungo"] = np.zeros(len(clip["tracks"]["body.y"])) + clip.get("wide", 0.0)
    return rig_squid.lids(made, {"near": (17.0, 17.4, 21.2, 16.0), "far": (8.0, 16.8, 19.4, 7.6)})
