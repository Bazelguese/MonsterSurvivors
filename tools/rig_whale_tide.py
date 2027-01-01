"""Megattera, stadio 3: la marea. Grande come un monumento, quasi non si muove: sono le quattro pinne, pesanti come mantelli, a muoversi per
lei, sempre una dopo l'altra. Attacca con le due pinne dello stesso fianco, che passano sopra la testa e si rovesciano davanti come un'onda che
si rompe; gonfia la gola a dismisura e manda avanti un muro d'acqua solo; quando apre le braccia la marea sale. Sviene lentamente: si
spengono le onde, si posa sulla pancia, e la gola si sgonfia per ultima."""

import numpy as np

import rig_whale
import rig_whale_water
from rig_four import book, follow, rise
from rig_moves import wave
from rig_whale import add, times

SIZES = {"wave": rig_whale_water.SIZE, "tide": rig_whale_water.SIZE, "surge": rig_whale_water.SIZE}
UNROLL = {2: -6, 3: -20, 4: -42, 5: -46}


def curls(a=0.0, b=None, c=None, d=None, lag=0.03):
    """Le quattro onde in punta: 0 = come nel disegno, 1 = distese (0,6 e' gia' tanto), sotto zero piu' strette."""
    b = a if b is None else b
    c = a if c is None else c
    d = c if d is None else d
    return add(*[follow({f"{key}{k}": g for k, g in UNROLL.items()}, how, lag) for key, how in zip("abcd", (a, b, c, d))])


def cloaks(a=0.0, b=None, c=None, d=None, lag=0.04):
    """Le quattro pinne: + = indietro (e poi su, da dietro), sotto zero = avanti. La punta arriva dopo la spalla."""
    b = a if b is None else b
    c = a if c is None else c
    d = c if d is None else d
    return add(*[follow({f"{key}1": 0.72, f"{key}2": 0.16, f"{key}3": 0.12}, how, lag) for key, how in zip("abcd", (a, b, c, d))])


def tail(how, lag=0.08):
    """La coda: + = in su."""
    return follow({"tail1": 0.4, "tail2": 0.34, "tail3": 0.26}, how, lag)


def fan(how):
    """I due lobi della coda: + = si aprono."""
    return {"fl1": times(how, 0.6), "fl2": times(how, 0.7), "fr1": times(how, -0.6), "fr2": times(how, -0.7)}


def gulp(one, two=None):
    """La gola: in alto (one) e in basso (two)."""
    two = one if two is None else two
    return {"gula1_largo": times(one, 1.0), "gula1_lungo": times(one, 0.35), "gula2_largo": times(two, 1.0), "gula2_lungo": times(two, 0.5)}


def crest(how, lag=0.1):
    """La lunga cresta sulla testa: sotto zero = si alza."""
    return follow({"horn1": 0.4, "horn2": 0.6}, how, lag)


def water_of(to):
    return rig_whale_water.Water(to, 1.0, ((13, 190, 203), (9, 146, 172), (24, 98, 142)), (14, 38, 78), (178, 222, 240))


def paint_wave(part, to):
    """Il muro d'acqua: un'onda sola, alta, che si arriccia in avanti; ai piedi ribolle. Il perno e' a terra, sotto di lei."""
    road = [(34, 4), (30, -46), (17, -98), (-12, -132)]
    curl = rig_whale_water.hook(-12, -132, 158, 33, 1.25, 1, 0.1)
    w = water_of(to).ribbon(road + curl, [112, 84, 62, 48, 41, 36, 31, 27, 22, 18, 14, 11, 8], foam=(0.02, 0.44), side=-1, below=0)
    return w.boil(-46, 100, 3, 14).done(part)


def paint_surge(part, to):
    """L'onda che si rompe: nasce a punta, s'ingrossa e si chiude in un ricciolo di schiuma. Il perno e' la spalla."""
    road = rig_whale_water.arc(132, 72, 186, 7)
    curl = rig_whale_water.hook(*road[-1], -98, 34, 1.3, 1, 0.1)
    return water_of(to).ribbon(road + curl, [0, 13, 25, 37, 47, 54, 54, 50, 44, 37, 31, 25, 20, 16, 12, 8], foam=(0.2, 0.38), side=-1).done(part)


def paint_tide(part, to):
    """La marea che sale: due onde, una per fianco, che si alzano da terra e si arricciano verso di lei; sotto, schiuma. Il perno e' a terra."""
    w = water_of(to)
    for way in (1, -1):
        road = [(way * -4, -3), (way * 50, -9), (way * 100, -26), (way * 130, -68), (way * 119, -112)]
        curl = rig_whale_water.hook(way * 119, -112, 118 if way == 1 else 62, 27, 1.25, way, 0.1)
        w.ribbon(road + curl, [6, 26, 48, 48, 37, 32, 28, 24, 20, 17, 14, 11, 9, 7], foam=(0.08, 0.42), side=-way, below=0)
    return w.boil(-146, 146, 8, 13).done(part)


def clips(r, bones, spots):
    made, write = book(r)
    water = rig_whale.Water(bones, SIZES)

    def do(title, s=None, loop=False, more=(), **how):
        write(title, s, loop, **add(how, *more))

    # Ferma: respira a fondo, e l'onda del respiro passa da una pinna all'altra. Il corpo quasi non si sposta.
    do("fermo", 6.4, loop=True, y=wave(2.5, 0.1), roll=wave(1.0, 0.1), neck=wave(1.5, 0.2), head=wave(2.0, 0.3), lid="0:0 3.4:0 3.6:1 3.85:1 4.2:0 6.4:0",
       more=[cloaks(wave(4.5, 0.2), wave(4.5, 0.32), wave(5.0, 0.44), wave(5.0, 0.56), 0.35), curls(wave(0.1, 0.35, 1, 0.03), wave(0.1, 0.5, 1, 0.03), wave(0.09, 0.62, 1, 0.02), wave(0.09, 0.75, 1, 0.02), 0.2),
             gulp(wave(0.05, 0.05, 1, 0.015), wave(0.06, 0.2, 1, 0.015)), tail(wave(8.0, 0.4), 0.35), fan(wave(6.0, 0.6)), crest(wave(5.0, 0.5), 0.3)])
    # Cammina: incede. Un passo solo di tutto il corpo: si spinge con le due pinne di un fianco, poi con le altre due, e intanto scivola.
    do("cammina", 2.8, loop=True, x=wave(4.0, 0.05, 2), y=wave(5.0, 0.2, 2), roll=wave(3.0, 0.1, 1, 3.0), neck=wave(3.0, 0.3, 1, -1.0), head=wave(3.0, 0.42, 1, -1.0),
       more=[cloaks(wave(16.0, 0.0, 1, 6.0), wave(14.0, 0.14, 1, 8.0), wave(16.0, 0.5, 1, 4.0), wave(14.0, 0.64, 1, 4.0), 0.16), curls(wave(0.2, 0.8, 1, 0.1), wave(0.2, 0.94, 1, 0.1), wave(0.18, 0.3, 1, 0.08), wave(0.18, 0.44, 1, 0.08), 0.08),
             gulp(wave(0.05, 0.2, 2), wave(0.05, 0.35, 2)), tail(wave(18.0, 0.3), 0.2), fan(wave(10.0, 0.55)), crest(wave(7.0, 0.5), 0.2)])
    # Corre: si piega in avanti come una prua. Le quattro pinne le restano dietro e sbattono piano, come mantelli nel vento.
    do("corre", 1.5, loop=True, x=wave(5.0, 0.1), y=wave(9.0, 0.2), roll=wave(8.0, 0.0, 1, 20.0), neck=wave(4.0, 0.5, 1, -4.0), head=wave(4.0, 0.62, 1, -9.0), lid=0.15,
       more=[cloaks(wave(22.0, 0.2, 1, 34.0), wave(22.0, 0.34, 1, 40.0), wave(20.0, 0.6, 1, 22.0), wave(20.0, 0.74, 1, 26.0), 0.1), curls(wave(0.18, 0.5, 1, 0.34), wave(0.18, 0.62, 1, 0.34), wave(0.16, 0.8, 1, 0.3), wave(0.16, 0.9, 1, 0.3), 0.06),
             gulp(wave(0.06, 0.4, 1, 0.02)), tail(wave(38.0, 0.25, 1, 0.0), 0.12), fan(wave(12.0, 0.5, 1, -14.0)), crest(wave(8.0, 0.4, 1, 4.0), 0.1)])
    # Da élite: avanza come la marea. Due bracciate larghe, prima un fianco poi l'altro, la gola che si gonfia a ogni spinta; la testa non si muove.
    do("incede", 2.1, loop=True, x=wave(6.0, 0.05, 2), y=wave(7.0, 0.2, 2), roll=wave(4.0, 0.1, 1, 9.0), neck=wave(3.0, 0.35, 1, -3.0), head=wave(3.0, 0.6, 1, -6.0),
       more=[cloaks(wave(26.0, 0.0, 1, 14.0), wave(24.0, 0.12, 1, 16.0), wave(24.0, 0.5, 1, 8.0), wave(22.0, 0.62, 1, 10.0), 0.14), curls(wave(0.26, 0.8, 1, 0.18), wave(0.26, 0.92, 1, 0.18), wave(0.22, 0.3, 1, 0.14), wave(0.22, 0.42, 1, 0.14), 0.08),
             gulp(wave(0.08, 0.2, 2, 0.02), wave(0.08, 0.34, 2, 0.02)), tail(wave(28.0, 0.3), 0.16), fan(wave(12.0, 0.55, 1, -5.0)), crest(wave(8.0, 0.5), 0.16)])
    # Galoppa: tutta distesa, una nave che plana sull'acqua: la schiena va su e giu' e la coda batte larga.
    do("galoppa", 0.84, loop=True, x=wave(5.0, 0.05), y=wave(15.0, 0.2), roll=wave(14.0, 0.0, 1, 40.0), neck=wave(5.0, 0.55, 1, -9.0), head=wave(5.0, 0.68, 1, -18.0), lid=0.3,
       more=[cloaks(wave(9.0, 0.35, 1, 42.0), wave(9.0, 0.45, 1, 40.0), wave(10.0, 0.6, 1, 24.0), wave(10.0, 0.7, 1, 30.0), 0.05), curls(wave(0.12, 0.5, 1, 0.5), wave(0.12, 0.6, 1, 0.5), wave(0.1, 0.8, 1, 0.42), wave(0.1, 0.9, 1, 0.42), 0.03),
             gulp(wave(0.05, 0.4, 1, -0.05)), tail(wave(54.0, 0.25, 1, -8.0), 0.07), fan(wave(12.0, 0.5, 1, -18.0)), crest(wave(9.0, 0.4, 1, 10.0), 0.06)])
    # Morde, cioe' l'onda che si rompe: le due pinne di questo fianco salgono da dietro, una dopo l'altra, passano sopra la testa e si
    # rovesciano davanti con tutto il peso; il corpo si alza con loro e poi ci cade dietro.
    do("morde", x=".2:-10 .34:-12 .46:20 .6:26 .84:10 1.08:0", y=".12:-4 .32:12 .46:2 .56:-6 .8:-2 1.05:0", roll=".12:4 .32:-15 .46:12 .58:17 .82:6 1.05:0", neck=".2:-4 .34:-7 .48:9 .6:8 .85:0", head=".2:-6 .34:-9 .48:8 .62:8 .88:-2 1.05:0", lid=".3:0 .4:.5 .6:.5 .76:0",
       more=[{"a1": "0:0 .14:60 .3:166 .38:206 .46:272 .56:296 .74:318 .94:352 1.08:364 1.15:360", "b1": "0:0 .1:50 .26:152 .36:196 .44:256 .54:284 .74:314 .94:350 1.08:364 1.15:360"},
             follow({"a2": 0.6, "a3": 0.4, "b2": 0.6, "b3": 0.4}, ".12:-22 .28:-16 .38:-34 .46:-26 .56:22 .72:14 .92:-10 1.08:0", 0.012),
             follow({"c1": 0.7, "c2": 0.3, "d1": 0.6, "d2": 0.3}, ".2:14 .34:20 .48:-18 .64:-12 .9:4 1.08:0", 0.014),
             curls(".14:.2 .32:-.12 .46:.5 .6:.56 .8:.2 1.0:-.05 1.1:0", ".14:.2 .32:-.12 .44:.5 .6:.56 .8:.2 1.0:-.05 1.1:0", ".3:.2 .5:.3 .8:0", lag=0.01), gulp(".3:.14 .46:-.08 .7:.03 .9:0"), tail(".32:-26 .48:34 .66:22 .92:-6 1.08:0", 0.025), fan(".34:-16 .5:22 .8:0"), crest(".34:14 .5:-22 .7:8 .92:0", 0.03)])
    # Piomba al contrario: affonda a muso in giu', sparisce quasi nel terreno, e colpisce risalendo, da sotto, con tutta la schiena.
    do("piomba", x=".16:-4 .3:14 .44:18 .56:22 .68:34 .84:22 1.08:4 1.25:0", y=".14:18 .3:-10 .5:-14 .6:10 .7:58 .84:44 1.02:12 1.18:-4 1.32:0", roll=".12:-10 .3:46 .48:58 .58:20 .68:-36 .84:-28 1.04:-6 1.2:3 1.35:0", neck=".14:-6 .32:12 .5:14 .62:-8 .7:-12 .9:-4 1.1:0", head=".14:-6 .32:14 .5:16 .62:-12 .72:-16 .92:-4 1.12:0", lid=".28:0 .4:.8 .54:.8 .64:.2 .8:0",
       more=[cloaks(".14:-24 .32:44 .52:62 .68:28 .84:14 1.08:-8 1.28:0", ".14:-20 .32:40 .52:56 .68:34 .84:18 1.08:-8 1.28:0", ".14:20 .32:-20 .52:-26 .66:-60 .72:-96 .88:-60 1.1:-6 1.28:0", ".14:16 .32:-10 .52:-14 .66:-40 .72:-74 .88:-46 1.1:-6 1.28:0", 0.014),
             curls(".14:-.1 .32:.4 .54:.2 .7:.56 .88:.3 1.1:-.05 1.28:0", lag=0.012), gulp(".14:.1 .4:-.1 .56:.1 .7:.16 .9:0"), tail(".14:20 .32:-20 .52:-34 .68:44 .86:26 1.1:-8 1.28:0", 0.03), fan(".3:-24 .52:-20 .68:30 .9:10 1.1:0"), crest(".14:-14 .32:12 .5:10 .68:26 .86:-10 1.08:0", 0.03)])
    # Soffia: la gola diventa enorme, il corpo ci si solleva dietro. Poi la lascia andare, a capo basso, e davanti a lei si alza il muro d'acqua.
    do("soffia", x=".12:-3 .33:-12 .46:16 .58:12 .85:3 1.05:0", y=".12:3 .33:18 .46:0 .6:-3 .85:1 1.05:0", roll=".12:-5 .33:-13 .46:15 .58:13 .82:3 1.0:0", neck=".12:-4 .33:-7 .46:10 .6:8 .85:0", head=".12:-6 .32:-10 .45:10 .6:8 .85:-1 1.05:0", jaw=".38:0 .46:17 .58:15 .72:2 .82:0", lid=".14:0 .3:.6 .36:0",
       more=[cloaks(".12:12 .33:30 .46:-18 .6:-16 .85:4 1.08:0", ".12:16 .33:40 .47:-12 .62:-12 .87:4 1.08:0", ".12:-10 .33:-38 .46:18 .6:16 .85:-3 1.08:0", ".12:-6 .33:-26 .47:16 .62:14 .87:-3 1.08:0", 0.015), curls(".33:-.12 .46:.4 .62:.3 .86:0", lag=0.015),
             gulp(".1:.06 .22:.4 .33:.72 .37:.7 .46:-.1 .6:-.08 .8:.02 .95:0", ".1:.12 .22:.42 .34:.66 .38:.64 .48:-.1 .62:-.06 .82:.02 .95:0"), tail(".33:26 .47:-20 .66:-10 .9:0", 0.03), fan(".33:14 .48:-14 .8:0"), crest(".33:12 .47:-18 .7:4 .9:0", 0.03)])
    # Posa: si abbassa e stende davanti a se' le pinne, una dopo l'altra, come chi posa un mantello su qualcuno che dorme.
    do("posa", x=".16:-6 .4:12 .56:12 .82:2 1.05:0", y=".16:10 .4:-10 .6:-10 .84:2 1.05:0", roll=".16:-6 .4:16 .58:18 .82:3 1.05:0", neck=".16:-4 .42:10 .6:10 .84:0", head=".16:-4 .44:12 .6:13 .86:0", lid=".22:0 .38:.7 .62:.7 .8:0",
       more=[cloaks(".18:20 .36:-40 .5:-62 .64:-58 .88:-6 1.08:0", ".24:26 .44:-26 .58:-46 .7:-42 .92:-4 1.1:0", ".14:-20 .3:-48 .5:-34 .64:-28 .86:0", ".18:-14 .36:-36 .54:-26 .68:-20 .88:0", 0.02), curls(".18:-.1 .36:.2 .52:.52 .68:.4 .9:0", ".22:-.1 .44:.2 .6:.52 .74:.4 .94:0", ".3:.4 .6:.4 .88:0", lag=0.02),
             gulp(".16:.12 .44:-.04 .7:.03 .9:0"), tail(".16:14 .44:-14 .64:-14 .9:0", 0.04), fan(".4:16 .6:16 .86:0"), crest(".18:8 .46:-14 .7:0", 0.04)])
    # Chiama: apre le quattro braccia, due avanti e due dietro, il muso al cielo; e sotto di lei sale la marea.
    do("chiama", x=".2:2 .5:-4 .9:-3 1.15:0", y=".18:-8 .4:14 .66:22 .88:22 1.1:-2 1.25:0", roll=".18:6 .42:-8 .7:-11 .9:-10 1.12:2 1.26:0", neck=".18:6 .42:-6 .7:-8 .9:-7 1.12:0", head=".18:8 .42:-9 .7:-12 .9:-11 1.12:0", jaw=".3:0 .44:11 .86:9 1.0:0", lid=".22:0 .36:1 .84:1 1.0:0",
       more=[cloaks(".16:-16 .34:44 .56:84 .86:90 1.06:20 1.24:0", ".16:-14 .3:60 .5:108 .86:116 1.04:24 1.24:0", ".16:14 .34:-54 .56:-104 .86:-110 1.06:-20 1.24:0", ".16:12 .3:-40 .5:-74 .86:-80 1.04:-14 1.24:0", 0.03), curls(".18:-.16 .4:.4 .6:.12 .76:.24 .9:.12 1.1:-.05 1.24:0", ".18:-.16 .36:.4 .56:.12 .72:.24 .88:.12 1.1:-.05 1.24:0", ".18:-.14 .42:.4 .62:.1 .78:.22 .92:.1 1.1:0", lag=0.03),
             gulp(".18:.2 .34:.04 .5:.12 .62:.02 .74:.12 .88:.02 1.1:0", ".18:.24 .38:.02 .54:.14 .66:.02 .78:.14 .92:.02 1.1:0"), tail(".18:-18 .44:24 .86:28 1.08:-4 1.24:0", 0.05), fan(".18:-12 .5:26 .86:26 1.1:0"), crest(".18:-10 .44:-26 .86:-24 1.08:4 1.24:0", 0.04)])
    # Incita: due spinte lente, da sotto in su, come le onde lunghe: prima un fianco, poi l'altro. Avanti, che la marea vi porta.
    do("incita", x=".12:-4 .28:9 .42:-2 .6:12 .82:2 1.1:0", y=".12:-8 .28:12 .42:-6 .6:18 .84:0 1.15:0", roll=".12:7 .28:-7 .42:7 .6:-9 .84:0 1.15:0", neck=".12:4 .28:-5 .42:4 .6:-6 .86:0", head=".12:8 .28:-8 .42:8 .6:-10 .86:0", jaw=".48:0 .6:10 .74:0",
       more=[cloaks(".12:18 .28:-42 .44:6 .6:14 .8:-4 1.1:0", ".12:16 .28:-30 .44:8 .6:20 .8:-4 1.1:0", ".12:0 .28:16 .42:14 .6:-58 .8:-14 1.1:0", ".12:0 .28:14 .42:12 .6:-44 .8:-10 1.1:0", 0.025), curls(".12:-.12 .3:.5 .48:0 .8:.1 1.1:0", ".12:-.12 .3:.46 .48:0 .8:.1 1.1:0", ".3:0 .44:-.12 .62:.5 .84:.06 1.1:0", lag=0.025),
             gulp(".12:.2 .28:-.04 .42:.22 .6:-.04 .84:0"), tail(".12:-16 .28:22 .42:-14 .62:28 .9:0", 0.04), fan(".28:16 .42:-10 .62:22 .9:0"), crest(".12:-12 .28:12 .42:-12 .62:14 .9:0", 0.03)])
    # Colpita: una massa cosi' non salta: il colpo le entra nella gola, che si schiaccia, e l'onda le attraversa il corpo fino alla coda.
    do("colpito", 0.95, x=".05:-10 .14:-34 .32:-28 .52:-12 .74:2 .9:0", y=".06:4 .16:-6 .32:3 .54:-2 .8:0", roll=".05:-10 .14:-22 .3:6 .46:-7 .64:3 .84:0", neck=".04:12 .13:20 .28:-14 .44:8 .62:-3 .8:0", head=".04:16 .13:26 .28:-18 .46:10 .64:-4 .82:0", jaw=".04:14 .16:10 .3:0", lid=".03:1 .28:1 .44:.4 .6:0",
       more=[cloaks(".05:-20 .15:-54 .32:26 .5:-14 .68:5 .88:0", ".05:-14 .17:-44 .34:30 .52:-14 .7:5 .88:0", ".05:-24 .15:-66 .32:20 .5:-12 .68:4 .88:0", ".05:-18 .17:-50 .34:24 .52:-12 .7:4 .88:0", 0.014), curls(".04:.2 .14:.6 .3:.2 .46:-.12 .64:.06 .84:0", lag=0.012),
             gulp(".04:-.26 .12:-.2 .24:.22 .4:-.06 .56:.03 .75:0", ".07:-.22 .16:-.1 .3:.26 .46:-.06 .62:.03 .8:0"), tail(".06:-26 .16:-40 .34:36 .52:-16 .7:6 .88:0", 0.025), fan(".12:-20 .3:22 .5:-8 .7:0"), crest(".05:-30 .16:-14 .3:28 .48:-10 .68:0", 0.02)])
    # Schiva: si ritira come la risacca: il corpo scorre indietro e in basso, e le pinne si chiudono davanti come un sipario.
    do("schiva", x=".06:4 .18:-30 .32:-34 .46:-8 .55:0", y=".06:4 .18:-8 .32:-9 .46:2 .55:0", roll=".06:5 .18:-20 .32:-23 .46:3 .55:0", neck=".06:3 .19:8 .32:9 .46:0", head=".06:3 .19:10 .33:11 .46:0", lid=".06:0 .14:.4 .34:.4 .46:0",
       more=[cloaks(".06:10 .19:-44 .32:-50 .46:-4 .55:0", ".06:10 .2:-36 .33:-42 .46:-4 .55:0", ".06:-10 .19:-20 .32:-24 .46:-2 .55:0", ".06:-8 .2:-8 .33:-10 .46:0", 0.008), curls(".19:.4 .33:.24 .47:-.05 .55:0", lag=0.008), gulp(".18:-.1 .32:-.06 .46:0"), tail(".07:10 .2:-26 .33:-30 .47:6 .55:0", 0.012), fan(".18:-18 .32:-14 .46:0"), crest(".06:8 .19:-26 .34:-8 .47:0", 0.01)])
    # Balza: con un colpo solo spinge via l'acqua sotto di se', tutt'e quattro le pinne insieme, e si solleva indietro intera.
    do("balza", x="0:3 .1:6 .24:-14 .42:-12 .57:0", y="0:-2 .1:-10 .24:32 .38:20 .55:-4 .7:0", roll="0:2 .1:9 .24:-6 .4:-3 .56:2 .7:0", neck="0:2 .1:7 .24:-7 .42:0", head="0:2 .1:9 .24:-9 .42:2 .57:0", lid=".08:.4 .2:0",
       more=[cloaks("0:14 .1:52 .23:-10 .4:-6 .56:3 .7:0", "0:18 .1:62 .23:-4 .4:-4 .56:3 .7:0", "0:-16 .1:-64 .23:8 .4:5 .56:-3 .7:0", "0:-12 .1:-46 .23:6 .4:4 .56:-3 .7:0", 0.01), curls("0:0 .1:-.1 .23:.6 .38:.3 .56:-.05 .7:0", lag=0.01), gulp("0:.05 .1:.2 .24:-.12 .42:.04 .6:0"), tail("0:4 .1:24 .24:-34 .42:-10 .57:6 .7:0", 0.015), fan(".1:16 .24:-20 .44:0"), crest(".1:-14 .24:20 .42:-6 .6:0", 0.012)])
    # Cade: prima si spengono le onde, una alla volta; poi il capo si china e il monumento scende sulla pancia. La gola si sgonfia per ultima.
    do("cade", x=".2:-4 .5:4 .66:8 1.0:8", y=".12:4 .3:2 .62:-4 1.0:0", roll=".12:-5 .28:-3 .5:22 .64:43 .7:40 .78:43 1.0:43", neck=".12:-5 .34:9 .54:6 .66:4 .76:12 .86:17 1.0:16", head=".12:-6 .34:16 .54:12 .68:0 .78:10 .88:17 1.0:16", jaw=".1:0 .3:6 .64:8 .74:2 1.0:2", lid=".08:0 .22:.4 .34:.35 .56:1 1.0:1",
       more=[cloaks(".12:8 .34:-6 .52:6 .66:14 .76:4 1.0:6", ".12:10 .34:-4 .52:10 .66:24 .76:13 1.0:15", ".12:-8 .34:6 .52:-60 .66:-160 .76:-148 1.0:-151", ".12:-6 .34:4 .52:10 .66:40 .76:32 1.0:34", 0.012), curls(".04:0 .16:.5 .5:.4 .68:.6 .8:.54 1.0:.54", ".1:0 .24:.5 .5:.4 .68:.6 .8:.54 1.0:.54", ".18:0 .32:.4 .5:.3 .68:.5 .8:.44 1.0:.44", ".24:0 .4:.4 .5:.3 .68:.5 .8:.44 1.0:.44", 0.01),
             gulp(".1:.1 .3:.02 .6:.04 .68:.18 .78:.14 .92:-.24 1.0:-.22", ".1:.12 .3:.02 .6:.06 .68:.22 .8:.16 .94:-.24 1.0:-.22"), tail(".12:8 .4:-16 .64:-104 .76:-84 1.0:-88", 0.02), fan(".12:8 .5:-10 .7:24 1.0:20"), crest(".3:-8 .6:12 .7:-24 .8:-10 1.0:-13", 0.02)])
    # Si rialza: la gola si riempie d'aria e la solleva da terra; le pinne si raccolgono e le onde si riaccendono una alla volta.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.38, 0.88), roll=".3:3 .5:4 .8:-7 1.0:3 1.16:0", y=".6:8 .84:4 1.02:-3 1.16:0", **add({"neck": ".2:5 .4:8 .6:-6 .84:-5 1.04:2 1.16:0", "head": ".2:6 .4:10 .62:-8 .84:-7 1.04:3 1.16:0"},
        cloaks(".3:-14 .5:-20 .76:-16 1.0:5 1.16:0", ".3:-14 .5:-20 .8:-16 1.02:5 1.16:0", ".3:16 .5:20 .76:16 1.0:-5 1.16:0", ".3:16 .5:20 .8:16 1.02:-5 1.16:0", 0.02), curls(".6:0 .78:-.16 1.0:0", ".68:0 .86:-.16 1.06:0", ".76:0 .94:-.14 1.12:0", ".84:0 1.0:-.14 1.16:0", 0.02),
        gulp(".1:0 .3:.36 .46:.42 .66:.16 .9:-.04 1.06:0", ".1:0 .34:.4 .5:.46 .7:.16 .94:-.04 1.08:0"), tail(".4:12 .7:18 .96:-6 1.14:0", 0.04), crest(".4:-10 .74:12 1.0:-4 1.14:0", 0.04)))
    made["si_rialza"]["tracks"]["lid_near.lungo"] = rig_whale.curve(1.25, "0:1 .3:1 .42:.5 .52:1 .7:.5 .86:.15 1.0:0 1.25:0")
    # Stanca: la bassa marea. Tutto pende in avanti, le onde sono quasi sciolte; un respiro lungo prova a rialzarla e la lascia andare.
    do("stanco", 5.0, loop=True, x=wave(2.0, 0.0, 1, 4.0), y="0:-10 2.1:-1 2.6:-1 3.6:-12 5.0:-10", roll="0:20 2.1:10 2.6:9 3.6:23 5.0:20", neck="0:11 2.1:4 2.6:3 3.6:13 5.0:11", head="0:17 2.1:8 2.6:6 3.6:20 5.0:17", jaw="0:3 2.2:7 2.7:0 3.2:7 5.0:3", lid="0:.7 2.0:.5 2.6:.4 3.2:1 3.8:1 4.3:.7 5.0:.7",
       more=[cloaks("0:-14 2.2:-2 2.8:0 3.8:-18 5.0:-14", "0:-8 2.2:4 2.8:6 3.8:-12 5.0:-8", "0:-22 2.2:-8 2.8:-6 3.8:-26 5.0:-22", "0:-18 2.2:-6 2.8:-4 3.8:-22 5.0:-18", 0.12), curls("0:.46 2.2:.34 2.8:.3 3.8:.52 5.0:.46", lag=0.08),
             gulp("0:-.1 1.6:.06 2.4:.2 3.3:-.12 5.0:-.1", "0:-.12 1.8:.08 2.6:.22 3.5:-.14 5.0:-.12"), tail("0:-52 2.3:-26 2.8:-22 3.8:-60 5.0:-52", 0.14), fan("0:-16 2.4:-4 3.7:-20 5.0:-16"), crest("0:-14 2.4:-4 3.8:-18 5.0:-14", 0.1)])
    # Impaurita: si chiude nei suoi mantelli: tutt'e quattro le pinne strette davanti alla gola, il capo dietro, gli occhi che si serrano.
    shake = lambda much, by=0.0: (lambda p: much * np.sin(2 * np.pi * 15 * p + by))
    do("teme", 1.6, loop=True, x=[-12.0, shake(1.0)], y=wave(2.0, 0.0, 1, -8.0), roll=[wave(1.5, 0.0, 1, -10.0), shake(0.6, 1.0)], neck=wave(1.0, 0.1, 1, 14.0), head=wave(2.0, 0.2, 1, 20.0), lid="0:.2 .5:.2 .58:1 .74:1 .84:.2 1.6:.2",
       more=[cloaks(wave(2.0, 0.0, 5, -48.0), wave(2.0, 0.2, 5, -38.0), wave(2.0, 0.5, 5, 30.0), wave(2.0, 0.7, 5, 26.0), 0.01), curls(wave(0.03, 0.0, 5, -0.14), lag=0.01), gulp(wave(0.03, 0.0, 5, -0.16)), tail(wave(3.0, 0.0, 3, -40.0), 0.03), fan(-26.0), crest(wave(4.0, 0.0, 5, -16.0), 0.02)])
    # Pronta: alta e aperta, le onde si arricciano una dopo l'altra, come dita che tamburellano. La gola e' gia' mezza piena.
    do("pronto", 1.7, loop=True, x=wave(4.0, 0.0), y=wave(3.0, 0.1, 1, 5.0), roll=wave(2.0, 0.05, 1, 4.0), neck=wave(2.0, 0.2, 1, 5.0), head=wave(2.0, 0.3, 1, 6.0), lid=0.25,
       more=[cloaks(wave(5.0, 0.0, 1, 22.0), wave(5.0, 0.2, 1, 36.0), wave(5.0, 0.4, 1, -34.0), wave(5.0, 0.6, 1, -22.0), 0.04), curls(wave(0.24, 0.0, 1, 0.14), wave(0.24, 0.25, 1, 0.14), wave(0.22, 0.5, 1, 0.12), wave(0.22, 0.75, 1, 0.12), 0.02),
             gulp(wave(0.06, 0.1, 1, 0.14), wave(0.06, 0.25, 1, 0.16)), tail(wave(12.0, 0.3, 1, 8.0), 0.1), fan(wave(8.0, 0.5, 1, 12.0)), crest(wave(6.0, 0.4, 1, -10.0), 0.08)])
    # Esulta: un sorso d'aria e la gola che si scuote in due risate mute; le onde schizzano in su, prima dietro e poi davanti.
    do("esulta", y=".1:-9 .22:24 .32:8 .42:20 .55:-2 .65:0", roll=".1:5 .22:-7 .32:-2 .42:-7 .56:1 .65:0", neck=".1:5 .22:-6 .32:0 .42:-6 .56:0", head=".1:7 .22:-9 .32:-1 .42:-9 .56:0", jaw=".12:0 .22:12 .32:3 .42:12 .54:0", lid=".12:0 .2:1 .44:1 .55:0",
       more=[cloaks(".1:-8 .24:46 .4:30 .54:-3 .65:0", ".1:-8 .22:58 .4:38 .54:-3 .65:0", ".12:8 .3:-52 .44:-34 .56:3 .65:0", ".12:8 .32:-40 .46:-26 .57:3 .65:0", 0.01), curls(".1:-.12 .22:.55 .38:.1 .54:0", ".1:-.12 .22:.55 .38:.1 .54:0", ".14:-.12 .3:.5 .44:.1 .57:0", lag=0.01), gulp(".1:.24 .22:0 .32:.24 .42:0 .55:0"), tail(".1:-14 .24:24 .42:14 .56:0", 0.015), fan(".1:-14 .24:24 .44:14 .58:0"), crest(".1:-10 .23:14 .33:-6 .44:12 .58:0", 0.012)])
    # Trionfa: sale piano, dritta, e i quattro mantelli si aprono uno per volta come una ruota; in cima resta ferma, a occhi chiusi.
    do("trionfa", x=".2:-3 .6:0", y=".12:-8 .4:16 .62:28 .8:28 .98:-2 1.1:0", roll=".12:6 .4:-9 .62:-14 .8:-14 .98:2 1.1:0", neck=".12:5 .4:-5 .62:-9 .8:-9 .98:0", head=".12:6 .4:-6 .62:-13 .8:-13 .98:0", lid=".4:0 .56:1 .8:1 .94:0",
       more=[cloaks(".12:-10 .3:-4 .46:58 .8:62 .97:-4 1.1:0", ".1:-10 .22:0 .36:88 .8:94 .97:-4 1.1:0", ".12:8 .34:0 .54:-94 .8:-98 .97:4 1.1:0", ".12:8 .42:0 .62:-60 .8:-64 .97:4 1.1:0", 0.02), curls(".3:-.12 .46:.5 .62:-.08 .84:-.08 1.04:0", ".2:-.12 .36:.5 .52:-.08 .84:-.08 1.04:0", ".36:-.12 .54:.46 .68:-.08 .84:-.08 1.04:0", lag=0.015),
             gulp(".12:.3 .4:.08 .62:.16 .8:.16 .97:0"), tail(".12:-16 .44:22 .64:34 .8:32 .98:-4 1.1:0", 0.03), fan(".12:-12 .5:28 .8:28 1.0:0"), crest(".12:-12 .44:-20 .64:-28 .8:-26 .98:4 1.1:0", 0.03)])
    # Sussulta: si gonfia di colpo come un pesce palla, le onde tutte dritte, la cresta in piedi.
    do("sussulta", x=".06:-6 .24:-4 .5:0", y=".06:12 .18:8 .34:-2 .5:0", roll=".06:-7 .2:-5 .36:2 .5:0", neck=".05:-6 .2:-4 .38:2 .52:0", head=".05:12 .16:9 .34:-3 .5:0", lid=".05:0 .1:.9 .17:0", jaw=".03:0 .08:4 .2:2 .34:0",
       more=[cloaks(".06:26 .18:16 .36:-3 .54:0", ".07:32 .2:20 .38:-3 .54:0", ".06:-34 .18:-20 .36:3 .54:0", ".07:-26 .2:-16 .38:3 .54:0", 0.006), curls(".04:0 .09:.6 .22:.4 .42:-.05 .56:0", lag=0.005), gulp(".05:.2 .16:.18 .3:.06 .48:0", ".06:.36 .18:.32 .34:.06 .5:0"), tail(".07:30 .22:18 .4:-5 .56:0", 0.012), fan(".07:26 .24:10 .44:0"), crest(".05:-38 .2:-18 .38:4 .54:0", 0.008)])

    rig_whale.hovering(made, 9.0)
    rig_whale.ground(made, spots, lying=1.5, leave=0.08, up=0.4)
    shoulder = ("body", (112, 102))
    water.show(made["morde"], "surge", 0.36, 0.68, "0:0 1.15:0", ".4:-6 .6:4 .68:2", ".36:.5 .46:.86 .56:.97 .68:1.0", turn=".36:-74 .46:-6 .56:16 .68:26", stuck=shoulder)
    water.show(made["piomba"], "surge", 0.58, 0.86, "0:24 .7:22 .86:4", ".58:26 .7:6 .86:0", ".58:.5 .68:.74 .86:.84", turn=".58:74 .68:26 .78:8 .86:0", stuck=("body", (90, 100)), flip=True)
    water.show(made["soffia"], "wave", 0.37, 0.95, ".37:8 .5:-24 .7:-74 .95:-140", "0:248 1.15:248", ".37:.4 .5:.8 .66:.94 .95:1.0", tall=".37:-.22 .5:.03 .66:.07 .8:.02 .95:-.25")
    water.show(made["chiama"], "tide", 0.3, 1.1, "0:128 1.3:128", "0:246 1.3:246", ".3:.66 .6:.88 .86:.97 1.1:1.0", tall=".3:-.55 .6:-.1 .86:.07 .96:0 1.1:-.8")
    water.rest(made)
    for title, pixels in (("cammina", 150.0), ("incede", 320.0), ("corre", 170.0), ("galoppa", 330.0)):
        made[title]["stride"] = pixels
    return made
