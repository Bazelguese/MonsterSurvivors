"""Algiardino: non e' piu' un animale che fa finta di essere un'alga: e' il posto in cui si nascondeva. Si muove come si muove
un giardino sott'acqua: la corrente entra da una parte e lo attraversa, fronda dopo fronda. Lento, grande, piantato. Il
ricciolo in mezzo gira come un orologio senza fretta. Quando attacca e' la marea: si ritira tutta... e torna."""

import numpy as np

from rig_float import alive, stride
from rig_four import TAU, book, follow, layers, rise
from rig_moves import wave

# La corrente (1 = verso la coda), nell'ordine in cui la sente ognuna; e quanto ognuna si apre (1 = sboccia, -1 = appassisce).
FLOW = {"f1": -0.7, "f2": -0.7, "f3": -0.8, "f4": -0.6, "crest_far": -1.0, "b1": 0.9, "crest_near": -0.6, "b2": 0.8, "collar1": -0.4, "mane1": -0.4, "b3": 0.8, "collar2": 0.8, "mane2": 0.8, "arm": -0.35, "b4": 0.5, "r1": -0.7, "r4": 0.7, "r3": 0.7}
OPEN = {"b2": -0.5, "b1": -0.9, "b3": 0.6, "b4": 0.7, "f4": -0.8, "r4": 0.9, "f3": -0.9, "r3": 0.9, "f2": -0.9, "arm": -0.4, "f1": -0.9, "r1": 0.6, "collar1": 0.7, "collar2": 0.6, "mane1": 0.6, "mane2": 0.7, "crest_near": 0.8, "crest_far": 0.6}
LEGS = {"b1": 1.0, "b2": 1.0, "b3": 1.0, "b4": 0.7}


def clips(r):
    made, do = book(r)
    flow = lambda how, lag=0.02: follow(FLOW, how, lag)
    bloom = lambda how, lag=0.015: follow(OPEN, how, lag)
    turn = lambda how: {"shell": how}
    # Fermo: la corrente lo attraversa due volte; la testa esce dalle fronde, guarda piano da una parte e rientra.
    do("fermo", 7.0, loop=True, **layers(flow(wave(9.0, 0.0, 2), 0.028), bloom(wave(3.0, 0.2, 1, 1.0), 0.03), {"trunk": wave(1.6, 0.05, 2), "ring": wave(1.2, 0.4, 2)}), head="0:0 1.8:0 2.8:-9 4.0:-9 5.0:6 6.0:4 7.0:0", reach="0:0 1.8:0 2.8:4 4.6:4 5.6:-1 7.0:0", lid="0:0 2.2:0 2.4:1 2.65:0 5.4:0 5.6:1 5.9:0", **turn(lambda p: 24.0 * np.sin(TAU * p)))
    # Va: cammina sulle fronde di sotto, una alla volta, come un polpo: allunga, si ancora, tira. Tutto il giardino dondola dietro.
    pull = lambda much: {bone: (lambda p, d=0.25 * i, s=s: much * s * np.sin(TAU * (p - d))) for i, (bone, s) in enumerate(LEGS.items())}
    reach = lambda much: {bone + "_lungo": (lambda p, d=0.25 * i: much * np.maximum(np.cos(TAU * (p - d)), 0.0)) for i, bone in enumerate(LEGS)}
    calm = {name: v for name, v in FLOW.items() if name not in LEGS}
    do("cammina", 2.0, loop=True, y=wave(2.5, 0.1, 2, 2.0), rear=wave(2.0, 0.2, 2, -2.0), **layers(pull(22.0), follow(calm, wave(9.0, 0.3, 1, 5.0), 0.03), {"trunk": wave(2.5, 0.0, 2, 1.0), "ring": wave(2.0, 0.3, 2)}), **reach(-0.16), head=wave(-3.0, 0.1, 2), **turn(lambda p: -360.0 * p / 2 + 180.0 * p))
    do("corre", 1.1, loop=True, y=wave(4.0, 0.1, 1, 12.0), rear=wave(3.0, 0.2, 1, -9.0), **layers(pull(26.0), {b: 12.0 for b in LEGS}, follow(calm, wave(10.0, 0.3, 1, 16.0), 0.04), {"trunk": wave(4.0, 0.0, 1, 1.0), "ring": wave(3.0, 0.3, 1)}), head=wave(-5.0, 0.1, 1, 5.0), reach=3.0, **turn(wave(25.0, 0.0, 1)))
    # Galoppa: come una medusa: si chiude tutto di colpo e la spinta lo porta; poi si riapre piano.
    beat = lambda p: np.where(p < 0.3, np.sin(np.pi * p / 0.6), np.cos(np.pi * (p - 0.3) / 1.4)) ** 2
    do("galoppa", 0.72, loop=True, y=lambda p: 16.0 + 9.0 * np.sin(TAU * (p - 0.12)), rear=wave(4.0, 0.2, 1, -18.0), **layers({"b1": lambda p: -34.0 + 70.0 * beat(p), "b2": lambda p: -12.0 + 48.0 * beat(p), "b3": lambda p: 16.0 + 20.0 * beat(p), "b4": lambda p: 20.0 - 14.0 * beat(p)}, follow(calm, lambda p: 12.0 + 21.0 * beat(p), 0.025), {"trunk": wave(5.0, 0.1, 1), "ring": wave(4.0, 0.3, 1)}), trunk_lungo=lambda p: -0.05 + 0.1 * beat(p), head=wave(-6.0, 0.1, 1, 11.0), reach=5.0, **turn(lambda p: 50.0 * beat(p)))
    # Colpisce: la marea si ritira: ogni fronda va indietro... silenzio... e torna tutta insieme: la chioma lunga frusta avanti sopra la testa.
    do("morde", **layers(flow(".16:16 .34:44 .4:47 .48:-40 .6:-26 .78:10 1.0:0", 0.004), {"trunk": ".34:-9 .4:-10 .47:15 .6:9 .8:-2 1.0:0", "ring": ".34:-6 .4:-7 .49:10 .66:-3 .85:0", "mane1": ".34:-20 .39:-25 .47:60 .53:104 .63:88 .8:16 1.0:0", "mane2": ".34:-34 .41:-46 .51:44 .58:26 .66:12 .84:-10 1.02:0", "collar1": ".4:-14 .5:44 .64:30 .85:0", "collar2": ".42:-20 .53:30 .68:6 .86:0"}), x=".34:-9 .4:-10 .47:18 .62:12 .9:0", rear=".34:5 .4:6 .47:-9 .62:-6 .85:0", head=".34:-10 .4:-12 .46:12 .56:8 .74:-3 .95:0", reach=".4:-5 .47:9 .66:6 .9:0", lid=".3:.4 .42:0 .46:.7 .6:.5 .74:0", **turn(".34:-60 .4:-66 .5:90 .7:70 1.0:0"))
    # Piomba: si sradica: si alza con le radici che pendono e gocciolano... plana... e si ripianta: giu', e il giardino rispunta tutto attorno.
    do("piomba", y=".12:-3 .3:4 .44:40 .56:46 .68:0 .8:0 .95:2 1.1:0", trunk_y=".64:0 .71:-15 .82:4 .95:0", x=".3:-4 .56:3 .7:7 1.0:4 1.25:0", rear=".12:3 .3:-4 .46:5 .6:-4 .7:-3 .9:0", **layers({"b1": ".3:-20 .44:16 .56:-8 .64:10 .7:-40 .84:-10 1.0:0", "b2": ".3:-8 .44:14 .56:-12 .64:8 .7:-24 .84:0", "b3": ".3:10 .44:-14 .56:12 .64:-4 .7:26 .84:0", "b4": ".3:16 .44:-34 .56:-18 .64:-26 .7:24 .84:0"}, follow({n: v for n, v in OPEN.items() if n not in LEGS}, ".14:-14 .32:-26 .46:16 .58:26 .66:34 .74:-38 .86:22 1.0:-8 1.16:0", 0.008), {"trunk": ".3:-3 .56:4 .71:8 .9:0"}), head=".3:12 .46:-10 .6:4 .7:18 .84:-8 1.05:0", lid=".64:0 .7:1 .84:0", b1_lungo=".3:0 .44:.12 .6:.12 .67:0", b3_lungo=".3:0 .44:.1 .6:.1 .67:0", **turn(".4:-40 .6:100 .72:160 1.1:0"))
    # Soffia: aspira (tutte le fronde verso il muso), si gonfia, e soffia una foschia lunga: le fronde sventolano indietro finche' dura.
    do("soffia", **layers(flow(".12:-12 .3:-26 .37:26 .5:20 .62:22 .8:-6 1.0:0", 0.006), flow(".36~.62:0:4:.03", 0.004), {"trunk": ".24:-6 .32:-8 .38:7 .6:5 .82:0"}), trunk_largo=".2:.05 .32:.1 .4:-.04 .62:-.03 .8:0", head=".2:-9 .32:-15 .37:8 .6:5 .8:-2 1.0:0", reach=".32:-6 .37:7 .6:6 .8:0", x=".32:-3 .38:-6 .6:-5 .85:0", lid=".2:.5 .33:.7 .37:.2 .6:.3 .72:0", ring=".32:4 .4:-5 .6:-3 .8:0", **turn(".3:40 .4:-50 .65:-80 1.0:0"))
    # Posa: china la testa fino a terra, con calma, come chi annaffia; le fronde di davanti si aprono e lasciano un fiore.
    do("posa", rear=".14:2 .36:-17 .64:-17 .92:0", **layers({"trunk": ".14:-3 .36:15 .64:15 .9:-2 1.05:0", "f4": ".3:-34 .5:-40 .64:-36 .85:0", "f3": ".32:-26 .5:-32 .64:-28 .86:0", "b1": [".3:-24 .5:-30 .64:-26 .85:0", ".42~.62:0:5:.035"], "f2": ".36:14 .64:14 .88:0", "f1": ".36:18 .64:18 .88:0"}, follow({n: FLOW[n] for n in ("crest_far", "crest_near", "collar1", "mane1", "collar2", "mane2", "arm", "r1", "r4", "r3")}, ".2:10 .4:-14 .64:-10 .84:10 1.05:0", 0.012)), head=".2:-6 .36:20 .5:24 .64:20 .84:-5 1.0:0", reach=".36:6 .5:9 .64:6 .85:0", lid=".3:.4 .6:.6 .74:0", ring=".36:-6 .64:-6 .9:0", **turn(".36:60 .64:70 1.0:0"))
    # Chiama: si chiude come un bocciolo... e sboccia, una fronda dopo l'altra dal basso in alto; poi resta aperto e trema di luce.
    do("chiama", **layers(bloom(".14:-38 .2:-40 .34:32 .5:24 .86:30 1.06:-10 1.22:0", 0.012), bloom(".45~.86:0:3.5:.045", 0.004), {"trunk": ".14:7 .3:-7 .86:-8 1.06:3 1.2:0"}), trunk_lungo=".14:-.1 .32:.07 .86:.08 1.05:-.03 1.18:0", rear=".14:-3 .3:4 .86:4 1.06:0", head=".14:22 .32:-22 .86:-26 1.04:6 1.2:0", reach=".14:-6 .32:4 .86:4 1.05:0", lid=".08:1 .26:1 .34:0 .5:.6 .84:.6 .94:0", **turn(".14:-90 .4:120 .86:240 1.29:360 1.3:360"))
    # Incita: la hola: la corrente parte da dietro e arriva davanti, due volte, e alla terza sono tutte su.
    back_first = {name: OPEN[name] for name in ("r3", "r4", "r1", "arm", "b4", "mane2", "collar2", "mane1", "collar1", "b3", "crest_near", "b2", "crest_far", "f1", "f2", "f3", "b1", "f4")}
    do("incita", **layers(follow(back_first, ".14:30 .3:-16 .44:32 .6:-18 .76:38 1.0:26 1.18:-6 1.32:0", 0.009), {"trunk": ".2:-5 .36:5 .52:-6 .68:6 .9:-6 1.15:0", "ring": ".14:-5 .3:4 .46:-6 .62:4 .84:-4 1.1:0"}), y=".7:0 .84:5 1.0:0", trunk_lungo=".3:-.04 .46:.03 .62:-.05 .84:.06 1.1:0", head=".2:-10 .36:8 .52:-12 .68:8 .88:-18 1.12:-8 1.32:0", lid=".84:0 .9:.8 1.08:.8 1.18:0", **turn(".3:70 .6:-40 .9:120 1.2:120 1.49:0"))
    # Colpito: il corpo quasi non si sposta: e' il colpo che lo attraversa, si vede passare da davanti a dietro.
    do("colpito", 1.1, x=".06:-6 .24:-3 .5:0", rear=".07:4 .24:-2 .4:0", **layers(flow(".06:42 .2:-24 .34:14 .48:-7 .62:0", 0.012), {"trunk": ".07:-9 .22:7 .38:-3 .55:0", "ring": ".12:-8 .28:6 .44:-2 .6:0"}), head=".05:-20 .18:10 .34:-4 .5:0", reach=".05:-7 .3:0", lid=".04:1 .16:.8 .3:0", **turn(".08:-50 .3:30 .6:0"))
    # Schiva: si apre in due e lascia passare: la testa dietro le fronde, le fronde di davanti a terra.
    do("schiva", **layers({"trunk": ".13:-20 .32:-18 .5:0", "ring": ".13:8 .32:7 .5:0"}, flow(".12:46 .32:40 .44:-10 .54:0", 0.003)), x=".13:-14 .32:-12 .5:0", rear=".13:6 .32:5 .5:0", trunk_y=".13:-6 .32:-6 .48:0", head=".13:14 .32:13 .46:0", lid=".1:.8 .28:.8 .4:0", **turn(".13:-70 .32:-60 .54:0"))
    do("balza", y=".1:0 .22:14 .32:11 .42:0", trunk_y="0:-10 .12:3 .4:0 .46:-12 .56:3 .66:0", **layers(bloom("0:-24 .12:-8 .26:26 .38:30 .47:-30 .57:12 .67:0", 0.003), {"trunk": "0:4 .14:-5 .44:6 .58:0"}), head="0:12 .14:-8 .45:14 .57:-4 .67:0", lid=".42:0 .46:.8 .56:0", **turn("0:0 .3:60 .46:90 .67:0"))
    # Cade: appassisce. Dal basso una fronda dopo l'altra si affloscia, il ricciolo si ferma, la testa si posa per ultima sulle sue foglie.
    do("cade", trunk_y=".08:3 .3:-6 .5:-22 .6:-28 .7:-26 1.0:-28", x=".07:-5 .3:-2 1.0:4", rear=".07:5 .3:-3 .56:-22 .66:-18 1.0:-20", **layers(bloom(".06:16 .2:6 .42:-34 .58:-62 .68:-50 .8:-55 1.0:-55", 0.011), {"trunk": ".08:-6 .3:8 .56:22 .66:17 1.0:19", "ring": ".3:-4 .56:-16 .66:-12 1.0:-14", "mane1": ".5:0 .66:-14 1.0:-14", "mane2": ".5:0 .68:-16 1.0:-14"}), ring_lungo=".4:0 .6:-.16 1.0:-.16", head=".06:-14 .24:8 .5:-6 .64:14 .72:2 .8:6 1.0:6", lid=".05:.8 .14:.3 .4:.5 .62:.8 .76:1 1.0:1", **turn(".06:60 .3:-60 .55:-150 .8:-170 1.0:-170"))
    # Si rialza: ricresce: prima spuntano le fronde di sotto, poi il corpo, i fiori, e la testa si apre la strada fra le foglie.
    made["si_rialza"] = rise(r, made["cade"], 1.9, (0.5, 1.1), **layers(bloom(".2:0 .44:14 .7:-6 .95:26 1.2:20 1.45:-6 1.7:0", 0.02), {"trunk": ".5:0 .8:-6 1.15:-6 1.4:2 1.6:0"}), trunk_lungo=".5:0 .75:-.05 1.05:.06 1.35:-.02 1.6:0", head=".6:0 .9:16 1.15:-20 1.4:-6 1.65:0", lid=".8:0 1.1:0 1.2:.6 1.24:1 1.36:0", **turn(".5:0 1.1:120 1.89:170 1.9:170"))
    # Il sussulto di chi ha paura: a meta' giro si stringe ancora di piu', di scatto, e piano riprende fiato.
    gasp = lambda p: np.where(p < 0.4, 0.0, np.where(p < 0.5, np.sin(np.pi * np.clip((p - 0.4) / 0.2, 0, 0.5)) ** 2, np.cos(np.pi * np.clip((p - 0.5) / 1.0, 0, 0.5)) ** 2))
    # Stanco: bassa marea: pende tutto. Impaurito: un cespuglio chiuso che trema, la testa dentro. Pronto: le fronde alzate, tese, che aspettano la corrente.
    do("stanco", 4.4, loop=True, trunk_y=wave(1.0, 0.0, 1, -8.0), rear=-3.0, **layers(bloom(wave(3.0, 0.1, 1, -26.0), 0.03), {"trunk": wave(1.2, 0.1, 1, 9.0)}), head=wave(2.0, 0.15, 1, 12.0), lid="0:.5 1.8:.8 2.1:1 2.8:1 3.1:.5", **turn(wave(6.0, 0.0, 1)))
    do("teme", 1.3, loop=True, trunk_y=lambda p: -8.0 + 1.0 * np.sin(TAU * 13 * p) - 2.5 * gasp(p), **layers(bloom(lambda p: -36.0 + 3.4 * np.sin(TAU * 13 * p) - 7.0 * gasp(p), 0.02), {"trunk": lambda p: -7.0 - 2.5 * gasp(p), "f1": lambda p: -76.0 + 3.0 * np.sin(TAU * 13 * p), "crest_far": 66.0}), x=lambda p: -4.0 + 0.9 * np.sin(TAU * 13 * p + 1.0) - 2.0 * gasp(p), head=lambda p: 18.0 + 1.2 * np.sin(TAU * 13 * p) + 5.0 * gasp(p), reach=-9.0, lid="0:.2 .5:.2 .55:1 .64:.2", **turn(-60.0))
    do("pronto", 1.5, loop=True, **layers(bloom(wave(3.0, 0.0, 1, 20.0), 0.02), flow(wave(3.0, 0.0, 2, 8.0), 0.03), {"trunk": wave(1.0, 0.1, 1, 3.0)}), trunk_lungo=wave(0.01, 0.0, 1, 0.03), head=wave(1.5, 0.1, 1, 3.0), reach=4.0, lid=0.25, **turn(wave(14.0, 0.0, 1)))
    # Contento: sboccia di colpo. Vinto: tre onde di fioritura, ognuna piu' alta, e la testa in cima col muso al sole.
    do("esulta", **layers(bloom(".09:-20 .2:38 .34:16 .44:28 .56:0", 0.003), {"trunk": ".09:4 .22:-5 .42:-3 .56:0"}), trunk_lungo=".09:-.05 .21:.07 .42:.04 .58:0", head=".09:9 .22:-17 .42:-13 .57:0", lid=".18:0 .23:.8 .44:.8 .54:0", **turn(".22:80 .45:100 .66:0"))
    do("trionfa", **layers(bloom(".09:-14 .22:26 .34:-12 .48:34 .6:-10 .74:44 .9:36 1.05:0", 0.004), bloom(".76~.94:0:4:.04", 0.003), {"trunk": ".1:4 .24:-4 .36:4 .5:-6 .62:3 .76:-9 .92:-8 1.05:0"}), trunk_lungo=".1:-.04 .23:.04 .35:-.05 .49:.06 .61:-.05 .75:.1 .92:.08 1.05:0", y=".68:0 .78:6 .9:0", head=".1:8 .24:-10 .36:8 .5:-15 .62:8 .76:-28 .92:-26 1.05:0", lid=".7:0 .77:.9 .94:.9 1.02:0", **turn(".24:90 .5:210 .76:330 1.11:360 1.12:360"))
    do("sussulta", **layers(flow(".06:34 .18:-14 .3:6 .42:0", 0.007), {"trunk": ".06:-6 .2:3 .36:0"}), trunk_y=".05:4 .18:-5 .34:0", head=".05:-14 .2:8 .4:0", reach=".05:-6 .3:-4 .5:0", lid=".05:0 .1:1 .2:0", **turn(".08:-40 .4:0"))
    return stride(made, cammina=90.0, corre=190.0, galoppa=300.0)
