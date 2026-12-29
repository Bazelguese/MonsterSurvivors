"""Fornacio: sei zampe lunghe e un forno sulla schiena. E' un insetto vero: o e' fermo immobile o corre, a scatti, e si ferma
di botto. Le antenne sono due fruste: gli dicono dove, si coricano quando corre, schioccano avanti quando frena. Quando ha
troppo caldo apre il guscio e lo lascia uscire."""

import numpy as np

from rig_four import TAU, book, follow, gait, later, layers, rise
from rig_moves import wave

NEAR = {"ear_near": 0.45, "ear_near2": 0.8}       # le antenne: + = si piegano in avanti; la punta di piu', e dopo
FAR = {"ear_far": 0.45, "ear_far2": 0.8}


def lash(text, late=0.02):
    """Le due fruste insieme, quella lontana un filo dopo."""
    return {**follow(NEAR, text, 0.03), **follow(FAR, later(text, late), 0.03)}


def clips(r):
    d = r.down
    a, b, e, g = r.splay
    made, do = book(r)
    # Fermo: di pietra. Poi due scatti con la testa, e di nuovo di pietra; le antenne non smettono mai.
    do("fermo", 4.4, loop=True, y="0:0 1.2:0 ^1.26:-3 1.9:-3 ^1.95:0 3.0:0", head="0:0 1.2:0 ^1.26:7 1.6:7 ^1.65:-4 1.9:-4 ^1.95:2 3.2:2 ^3.25:0", lid="2.4:0 2.46:1 2.53:0", shell="0:0 .5:0 .8:2.5 1.1:0 3.3:0 3.6:2.5 3.9:0",
       **layers(follow(NEAR, "0:0 .5:14 .9:-6 1.26:-10 1.5:20 1.9:4 2.3:16 2.8:-8 3.4:10 3.9:-4", 0.06), follow(FAR, "0:0 .4:-8 .8:12 1.3:16 1.7:-6 2.1:12 2.6:-4 3.0:18 3.6:-6 4.0:8", 0.06)))
    six = (0.0, 0.5, 0.0, 0.5, 0.5, 0.0)      # tre per volta: fn, hn e mf insieme, poi le altre
    # Cammina a tre zampe per volta, col corpo che scorre liscio e basso come su un filo; la testa va di qua e di la'.
    made["cammina"] = gait(r, 0.56, six, 0.58, 30.0, (12.0, 12.0), curl=(8.0, 8.0), y=wave(0.9, 0.1, 2, -2.0), head=wave(3.5, 0.0, 1, 2.0), hips=wave(1.0, 0.3, 1), **layers(follow(NEAR, lambda p: 10.0 * np.sin(TAU * p), 0.12), follow(FAR, lambda p: 10.0 * np.sin(TAU * (p + 0.4)), 0.12)))
    # Corre: raso terra, dritto, le antenne coricate: si vedono solo le zampe.
    made["corre"] = gait(r, 0.32, six, 0.5, 46.0, (14.0, 14.0), curl=(10.0, 10.0), y=wave(1.0, 0.1, 2, -7.0), kneel=2.0, head=wave(1.5, 0.2, 2, -3.0), reach=4.0, **layers(follow(NEAR, lambda p: -42.0 + 6.0 * np.sin(2 * TAU * p), 0.1), follow(FAR, lambda p: -36.0 + 6.0 * np.sin(2 * TAU * (p + 0.2)), 0.1)))
    made["galoppa"] = gait(r, 0.24, six, 0.29, 56.0, (17.0, 17.0), curl=(14.0, 14.0), lift=lambda p: 2.0, y=wave(3.0, 0.1, 2, -5.0), kneel=3.0, head=wave(1.5, 0.2, 2, -4.0), reach=6.0, shell=wave(1.5, 0.1, 2, 2.0), **layers(follow(NEAR, lambda p: -58.0 + 6.0 * np.sin(2 * TAU * p), 0.1), follow(FAR, lambda p: -48.0 + 6.0 * np.sin(2 * TAU * (p + 0.2)), 0.1)))
    # Colpisce: si abbassa davanti, si infila sotto e solleva: una cornata dal basso. Le fruste schioccano dopo la testa.
    do("morde", x=".2:-4 .32:-8 .44:12 .56:11 .74:6 1.04:0", kneel=".12:3 .3:7 .4:9 .47:-6 .6:-7 .76:-2 .95:0", y=".3:-8 .4:-9 .47:3 .62:3 .78:-2 .95:0", head=".3:9 .41:13 .48:-17 .62:-14 .78:3 .95:0", reach=".3:-5 .44:9 .6:6 .8:0", fn_x=".28:0 .4:9 .8:9 .96:0", ff_x=".32:0 .44:9 .84:9 1.0:0", fn_y=".28:0 .34:10 .4:0 .8:0 .88:8 .96:0", ff_y=".32:0 .38:10 .44:0 .84:0 .92:8 1.0:0", lid=".3:.4 .44:.4 .47:1 .58:0", shell=".44:0 .5:8 .66:2 .8:0", **lash(".3:-34 .42:-44 .52:46 .64:-12 .78:12 .92:0"))
    # Piomba: una rincorsa di niente, le sei zampe spingono insieme, il guscio si apre in volo. Atterra largo e frena strisciando.
    do("piomba", y=f".12:-8 .3:-14 .4:20 .5:34 .61:14 .68:{-d + 3} .76:{-d + 11} .84:{-d + 6} 1.0:{-d + 9} 1.2:0", rear=".3:-2 .42:9 .56:-4 .66:0", x=".3:-7 .5:5 .7:12 .84:7 1.0:4 1.24:0", front=".3:0 .34:1 .6:1 .67:0", back=".3:0 .35:1 .6:1 .67:0", fn_x=f".3:0 .48:14 .67:{a} 1.0:{a} 1.16:0", ff_x=f".3:0 .48:12 .67:{b} 1.0:{b} 1.16:0", mn_x=f".3:0 .67:{e * 0.6} 1.0:{e * 0.6} 1.16:0", mf_x=f".3:0 .67:{e * 0.6} 1.0:{e * 0.6} 1.16:0", hn_x=f".3:0 .67:{e} 1.0:{e} 1.16:0", hf_x=f".3:0 .67:{g} 1.0:{g} 1.16:0", mn_g=".32:0 .46:16 .64:0", hn_g=".32:0 .46:24 .64:0", hf_g=".32:0 .46:20 .64:0", fn_g=".32:0 .46:-14 .64:0",
       head=".3:8 .46:-8 .62:4 .69:11 .8:0", lid=".62:0 .67:1 .78:0", shell=".3:0 .4:13 .56:15 .66:3 .72:7 .82:0", **lash(".3:-16 .44:-46 .6:-24 .72:50 .86:-12 1.0:10 1.2:0"))
    # Soffia: abbassa la testa, spalanca il guscio e lo sfiato gli passa sopra. Le zampe dietro spingono per tenerlo.
    do("soffia", dive=".12:0 .24:-3 .34:8 .52:8 .8:0", x=".24:4 .35:-5 .52:-7 .85:0", y=".24:-3 .35:-2 .85:0", head=".24:-6 .34:11 .52:11 .8:0", shell=".12:-1 .24:-2 .335:19 .4:15 .46:18 .52:15 .7:5 .85:0", shell_y=".34:0 .36:2 .5:2 .6:0", lid=".28:0 .34:1 .54:1 .64:0", hn_x=".24:0 .32:-8 .7:-8 .84:0", hn_y=".24:0 .28:7 .32:0 .7:0 .77:6 .84:0", hf_x=".26:0 .34:-6 .72:-6 .86:0", **lash(".24:20 .35:-50 .52:-44 .7:14 .9:0"))
    # Posa: raschia la terra con le due davanti, in fretta, e ci depone la brace da sotto.
    do("posa", kneel=".16:4 .34:5 .5:1 .9:0", y=".34:-6 .5:-12 .62:-13 .9:0", head=".16:10 .36:12 .5:-3 .64:-3 .9:0", fn_x=".1:0 .15:12 .2:-4 .25:12 .3:-4 .35:12 .4:0", fn_y=".08:0 .13:9 .15:0 .2:0 .23:9 .25:0 .3:0 .33:9 .35:0", ff_x=".12:0 .2:10 .25:-3 .3:10 .35:-3 .42:0", ff_y=".12:0 .18:9 .2:0 .25:0 .28:9 .3:0", shell=".46:0 .54:5 .66:5 .84:0", lid=".5:0 .54:1 .66:1 .74:0", **lash(".16:16 .34:22 .52:-20 .66:-14 .92:0"))
    # Chiama: si alza sulle zampe davanti e frulla il guscio: un ronzio che sale. Le antenne aperte a V.
    do("chiama", rear=".1:-3 .28:9 .84:10 1.04:0", y=".1:-6 .28:4 .84:4 1.04:-3 1.16:0", head=".1:8 .28:-10 .84:-10 1.04:4 1.16:0", shell=[".12:0 .28:8 .84:10 1.0:0", ".28~.84:0:5:.024"], lid=".26:.6 .84:.6 .98:0", front=".12:0 .24:.3 .84:.3 1.0:0", **layers(follow(NEAR, ".1:16 .28:-34 .84:-34 1.05:14 1.2:0", 0.02), follow(FAR, ".1:16 .28:26 .84:26 1.05:14 1.2:0", 0.02), {"ear_near2": ".3~.84:0:4:.03", "ear_far2": ".3~.84:0:4:.03"}))
    # Incita: tamburella con tutte e sei, una dopo l'altra, come dita su un tavolo. Due volte.
    def tap(k):
        at = [0.56 + 0.045 * k, 0.86 + 0.045 * k]
        return "0:0 " + " ".join(f"{t - 0.05:.3f}:0 {t:.3f}:12 {t + 0.05:.3f}:0" for t in at)
    do("incita", y=".2:-5 .5:-5 .62:-1 .8:-4 .92:-1 1.2:0", head=".2:5 .5:6 .56:-8 .8:4 .86:-8 1.2:0", ff_y=tap(0), fn_y=tap(1), mf_y=tap(2), mn_y=tap(3), hf_y=tap(4), hn_y=tap(5), shell=".5:0 .58:7 .78:1 .88:9 1.15:0", lid=".5:.5 .56:0", **lash(".2:-16 .5:-20 .62:30 .78:-14 .92:32 1.1:-6 1.25:0"))
    # Colpito: arretra di tre passetti velocissimi e il guscio sbatte.
    do("colpito", 0.85, x="^.05:-6 .1:-6 ^.15:-10 .2:-10 ^.25:-12 .34:-12 .6:0", roll=".05:-5 .14:3 .24:0", y=".05:3 .14:-6 .34:-5 .55:0", head=".05:-10 .14:8 .26:4 .45:0", lid=".04:1 .18:1 .26:0", hn_y=".04:0 .08:8 .12:0 .16:8 .2:0", hf_y=".08:0 .12:8 .16:0", mn_y=".08:0 .12:7 .16:0", fn_y=".04:0 .08:7 .12:0 .16:7 .2:0", hn_x=".04:0 .12:-8 .4:-8 .56:0", mn_x=".08:0 .16:-7 .42:-7 .58:0", hf_x=".08:0 .16:-7 .4:-7 .56:0", shell=".05:9 .12:0 .18:5 .26:0", **lash(".06:-46 .16:34 .28:-14 .42:8 .56:0"))
    # Schiva: scatto di lato, da insetto: e' gia' da un'altra parte, piatto per terra.
    do("schiva", x="^.08:-15 .3:-15 .48:0", y=f"^.08:{-d + 2} .3:{-d + 2} .46:0", head=".08:4 .3:3 .46:0", lid=".08:.5 .3:.5 .4:0", fn_x="^.08:-4 .3:-4 .48:0", ff_x="^.08:-4 .3:-4 .48:0", mn_x="^.08:-15 .3:-15 .48:0", mf_x="^.08:-13 .3:-13 .48:0", hn_x="^.08:-18 .3:-18 .48:0", hf_x="^.08:-14 .3:-14 .48:0", **lash(".08:52 .18:-30 .3:-38 .48:0", 0.01))
    do("balza", y="0:-13 .1:8 .23:17 .34:5 .42:-14 .5:-3 .58:0", rear="0:-2 .12:6 .3:-3 .42:0", head="0:7 .12:-8 .3:0 .43:9 .53:0", front="0:0 .05:1 .34:1 .41:0", back="0:0 .06:1 .34:1 .41:0", mn_g="0:0 .15:14 .38:0", hn_g="0:0 .15:20 .38:0", shell="0:0 .1:9 .28:11 .4:2 .45:5 .54:0", **lash("0:-6 .14:-40 .32:-10 .46:42 .58:-8 .68:0", 0.01))
    # Cade: le zampe lo mollano a coppie: prima davanti, picchia la testa; poi in mezzo; poi dietro. Il forno sbuffa e si spegne; le due fruste, per ultime, si stendono per terra.
    do("cade", y=f".06:4 .14:-5 .24:-11 .34:{-0.6 * d:.0f} .5:{-d} .58:{-d + 4} .66:{-d} 1.0:{-d}", x=".06:-6 .3:2 1.0:2", kneel=".08:0 .2:9 .3:8 .48:0", roll=".06:-4 .14:0", head=".06:-10 .22:14 .28:6 .4:10 .56:4 .66:8 1.0:8", nod=".4:0 .54:9 1.0:9", lid=".05:1 .12:0 .22:1 .3:.5 .52:1 1.0:1", fn_x=f".1:0 .2:{a} 1.0:{a}", ff_x=f".12:0 .22:{b} 1.0:{b}", mn_x=f".26:0 .36:{e * 0.6} 1.0:{e * 0.6}", mf_x=f".26:0 .36:{e * 0.6} 1.0:{e * 0.6}", hn_x=f".38:0 .5:{e} 1.0:{e}", hf_x=f".38:0 .5:{g} 1.0:{g}", shell=".5:0 .56:10 .66:3 .74:6 .86:1 1.0:1", **layers(lash(".07:-46 .2:40 .32:-8 .5:0"), {"ear_near": ".4:0 .54:58 .64:74 .72:66 .82:84 .9:78 1.0:80", "ear_near2": ".42:0 .58:20 .7:62 .78:46 .88:66 1.0:62", "ear_far": ".4:0 .54:34 .64:50 .72:44 .82:58 .9:53 1.0:55", "ear_far2": ".42:0 .58:20 .7:66 .78:50 .88:70 1.0:66"}))
    # Si rialza: una zampa alla volta, come un treppiede che si apre; il guscio frulla per scrollarsi la cenere.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.24, 0.72), y=".2:0 .32:4 .4:1 .52:5 .6:2 .72:3 .84:-3 .94:0", head=".12:-5 .2:0 .5:-10 .8:6 .92:0", lid=".12:-1 .3:0 .34:-1 .6:0", hn_y=".2:0 .26:9 .32:0", hf_y=".26:0 .32:9 .38:0", mn_y=".34:0 .4:9 .46:0", mf_y=".4:0 .46:9 .52:0", fn_y=".48:0 .55:9 .62:0", ff_y=".54:0 .61:9 .68:0", shell=[".7:0 .8:7 1.0:7 1.1:0", ".78~1.02:0:4:.024"], **lash(".2:-10 .5:-30 .8:-60 .95:24 1.1:0"))
    # Stanco: basso, il guscio ansima come un mantice; una zampa davanti gli scivola, e la rimette a posto di scatto. Impaurito: immobile, piatto, solo le antenne. Pronto: molleggia sulle sei.
    do("stanco", 2.8, loop=True, y=wave(1.8, 0.0, 2, -13.0), kneel="0:0 .9:0 1.4:7 1.65:8 1.8:-1 2.0:0", head="0:8 .9:10 1.4:15 1.65:16 1.8:3 2.1:7 2.8:8", nod=4.0, lid="0:.5 .9:.6 1.4:.9 1.65:1 1.76:.2 2.1:.4 2.8:.5", shell=wave(5.0, 0.05, 3, 5.0),
       fn_x=".9:0 1.4:15 1.65:16 1.78:0", fn_y="1.65:0 1.71:10 1.78:0", **layers(follow(NEAR, "0:44 .9:46 1.65:62 1.82:10 2.1:36 2.8:44", 0.06), follow(FAR, "0:32 .9:34 1.65:46 1.84:4 2.1:26 2.8:32", 0.06)))
    do("teme", 1.2, loop=True, y=-d + 4.0, x=lambda p: -5.0 + 0.7 * np.sin(TAU * 17 * p), head=3.0, reach=-5.0, lid="0:0 .7:0 .74:1 .82:0", fn_x=6.0, ff_x=5.0, hn_x=-5.0, hf_x=-4.0, **layers(follow(NEAR, "0:-40 .4:-40 .46:-10 .56:-46 .8:-40", 0.02), follow(FAR, "0:-34 .6:-34 .68:-4 .78:-40 1.0:-34", 0.02)))
    do("pronto", 0.7, loop=True, y=wave(2.6, 0.0, 2, -8.0), kneel=3.0, x=wave(1.2, 0.3, 1), head=wave(1.5, 0.1, 2, -3.0), reach=3.0, lid=0.35, shell=wave(1.5, 0.0, 2, 3.0), **layers(follow(NEAR, wave(7.0, 0.0, 2, 24.0), 0.06), follow(FAR, wave(7.0, 0.2, 2, 20.0), 0.06)))
    # Contento: corre sul posto, a razzo, e si ferma di colpo. Vinto: si impenna su quattro zampe col guscio spalancato.
    quick = lambda k: "0:0 " + " ".join(f"{0.06 + 0.055 * j:.3f}:{14 if (j + k) % 2 else 0}" for j in range(8)) + " .5:0"
    do("esulta", y=".06:-4 .2:-2 .44:-3 .5:-9 .6:0", x=".48:0 .53:4 .64:0", fn_y=quick(0), mf_y=quick(0), hn_y=quick(0), ff_y=quick(1), mn_y=quick(1), hf_y=quick(1), head=".1:-8 .44:-8 .52:9 .62:0", lid=".04:0 .08:1 .46:1 .54:0", shell=".1:5 .44:5 .52:11 .62:0", **lash(".1:-30 .44:-40 .54:44 .65:0"))
    do("trionfa", rear=".14:-4 .34:17 .5:14 .62:17 .8:15 1.0:0", y=".14:-9 .34:4 .8:3 1.02:-5 1.1:0", x=".34:-5 .8:-4 1.0:0", front=".18:0 .28:1 .84:1 .97:0", fn_x=".3:0 .42:12 .52:-4 .62:12 .72:-4 .84:0", fn_g=".3:0 .42:-22 .52:12 .62:-22 .72:12 .84:0", ff_x=".3:0 .42:-4 .52:10 .62:-4 .72:10 .84:0", ff_g=".3:0 .42:10 .52:-20 .62:10 .72:-20 .84:0", head=".14:8 .34:-10 .8:-8 1.0:7 1.1:0", lid=".24:0 .3:1 .84:1 .94:0", shell=[".2:0 .34:15 .8:15 .98:0", ".34~.8:0:3:.03"], **lash(".14:26 .34:-40 .5:-10 .62:-40 .8:-16 1.0:36 1.1:6"))
    do("sussulta", y="^.06:7 .1:7 ^.15:-10 .24:-10 .36:0", x="^.06:-6 .24:-6 .4:0", head=".06:-9 .16:5 .3:0", lid=".08:0 .14:1 .2:0", front=".03:0 .05:.7 .12:0", back=".03:0 .05:.7 .12:0", shell=".06:7 .15:0 .2:4 .28:0", **lash(".07:-50 .18:30 .3:-10 .42:0", 0.01))
    return made
