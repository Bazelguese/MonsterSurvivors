"""Vespa perforatrice, stadio 2: la schermitrice. Composta, ferma nell'aria, poi l'affondo; e subito di nuovo in guardia. L'addome con
l'ago e' il suo braccio e la sua lama: lo tira indietro sopra la schiena e lo fa scattare sotto la pancia come una falce, ci saluta, ci si
appoggia quando e' stanca, trapana quando deve passare una corazza. Se la colpiscono si piega come una lama, e torna dritta."""

import numpy as np

from rig_core import smooth_shape
from rig_float import afloat, stride
from rig_four import TAU, book, follow, rise
from rig_moves import wave
from rig_wasp import LILAC, MINT, PETROL, STEEL, add, buzz, chain, even, grown, hide, level, pin, shoot

HOVER = 9.0
BLADE = {"ab1": 0.15, "ab2": 0.15, "ab3": 0.15, "ab4": 0.15, "ab5": 0.14, "ab6": 0.13, "ab7": 0.06, "needle": 0.07}
FLAT = {"ab1": -0.16, "ab2": 0.08, "ab3": 0.26, "ab4": 0.22, "ab5": 0.19, "ab6": 0.18, "ab7": 0.12, "needle": 0.08}      # disteso per terra


def cone(part, base, tip, wide, phase, tail=0.0):
    """La punta da trapano: un cono d'acciaio col filetto. Due disegni che si alternano (phase 0 e 0.5) la fanno girare. tail = quanto e'
    lunga la scia che si lascia dietro (0 = attaccata all'ago)."""
    base, tip = np.array(base, float), np.array(tip, float)
    long = np.hypot(*(tip - base))
    way = (tip - base) / long
    side = np.array([-way[1], way[0]])
    spot = lambda u, v: tuple(base + way * long * u + side * wide * v)
    if tail:
        part.fill(smooth_shape([spot(0.1, -0.8), spot(-0.3 * tail, -0.72), spot(-tail, 0.0), spot(-0.3 * tail, 0.72), spot(0.1, 0.8)]), PETROL)
        part.fill(smooth_shape([spot(0.1, -0.6), spot(-0.3 * tail, -0.5), spot(-0.86 * tail, 0.0), spot(-0.3 * tail, 0.5), spot(0.1, 0.6)]), LILAC)
        part.stroke([spot(0.0, 0.0), spot(-0.7 * tail, 0.0)], 3.0, STEEL)
    cone = [spot(0.0, -1.0), spot(0.3, -0.78), spot(0.7, -0.36), spot(1.0, 0.0), spot(0.7, 0.36), spot(0.3, 0.78), spot(0.0, 1.0), spot(-0.07, 0.6), spot(-0.1, 0.0), spot(-0.07, -0.6)]
    part.fill(cone, (222, 226, 246), 4.6)
    part.fill([spot(0.0, 0.2), spot(0.94, 0.02), spot(0.7, 0.26), spot(0.3, 0.64), spot(0.02, 0.84), spot(-0.04, 0.5)], (150, 152, 200))
    for k in range(-1, 5):
        at = 0.25 * (k + phase)
        rim = lambda u: 0.98 - 0.98 * np.clip(u, 0, 1) ** 1.06
        ends = [(at + 0.13 * v + 0.05 * (1 - v * v), v) for v in np.linspace(-1, 1, 11)]
        ends = [(u, v * rim(u)) for u, v in ends if -0.04 < u < 0.92]
        if len(ends) > 5:
            part.stroke([spot(u, v) for u, v in ends], 4.0 - 1.6 * max(at, 0.0), PETROL)
    part.stroke([spot(0.06, -0.5), spot(0.5, -0.24)], 2.6, (255, 255, 255))
    return part


def glint(part):
    """Il lampo dove l'ago si pianta: una scheggia di luce sola, larga lungo il terreno e alta in mezzo. Perno in mezzo."""
    for k, color in enumerate((PETROL, LILAC, STEEL, (255, 255, 255))):
        d = 1.0 - 0.2 * k
        wide, tall, waist = 92 * d, 62 * d, 13 * d
        part.fill([(128 - wide, 128), (128 - waist * 1.6, 128 - waist), (128, 128 - tall), (128 + waist * 1.6, 128 - waist), (128 + wide, 128), (128, 128 + waist * 0.6)], color)
    return part


def blade(how, lag=0.006):
    """L'addome, in gradi dalla vita alla punta: + = si srotola all'indietro e in su, - = si chiude sotto la pancia."""
    return chain(BLADE, how, lag)


def horns(how, lag=0.02):
    """Le antenne (+ = in avanti)."""
    return add(follow({"ear_near": 0.6, "ear_near2": 0.45}, how, lag), follow({"ear_far": 0.55, "ear_far2": 0.4}, how, lag))


def legs(swing=0.0, tuck=0.0, lag=0.015):
    """Le zampe: swing = gradi (+ = all'indietro), tuck = quanto sono raccolte (1 = contro la pancia)."""
    keys = ("fn", "ff", "hn", "hf")
    swung = [follow({f"{k}1": 0.7, f"{k}2": 0.4}, swing, lag * (1 + 0.4 * i)) for i, k in enumerate(keys)]
    folds = {"fn1": -22.0, "fn2": -58.0, "ff1": -20.0, "ff2": -50.0, "hn1": 16.0, "hn2": -74.0, "hf1": 22.0, "hf2": -84.0}
    return add(*swung, follow(folds, tuck, 0.0))


def wings(s, much="0:1", lift=0.0, loop=False, beats=15.0, **how):
    """Il ronzio piu' quanto stanno alzate (gradi, + = verso la testa)."""
    return add(buzz(s, much, beats, loop, **how), {"wing_near": lift, "wing_far": lift})


def clips(r, bones):
    made, do = book(r)
    # Fermo: un punto fisso nell'aria. L'addome respira piano; a meta' prova la guardia, un colpetto secco, e si ricompone.
    do("fermo", 5.0, loop=True, y=wave(2.4, 0.0, 2), x="0:0 2.0:0 2.25:-3 2.4:6 2.7:4 3.4:3 3.9:0 5.0:0", rear="0:0 2.0:0 2.25:6 2.4:11 3.4:9 4.0:0 5.0:0", head=[wave(1.4, 0.3, 2), "0:0 2.0:0 2.4:5 3.4:4 4.0:0 5.0:0"],
       **blade([wave(5.0, 0.15, 2), "0:0 2.0:0 2.25:14 2.4:-26 2.55:-18 3.4:-20 4.0:0 5.0:0"]), **legs(wave(4.0, 0.3, 2)), **horns("0:0 .7:-8 1.1:5 1.8:0 2.4:14 3.3:10 3.9:-6 4.4:3 5.0:0"), **wings(5.0, "0:1 5.0:1", loop=True), lid="0:0 1.05:0 1.13:1 1.2:1 1.3:0 3.5:0 3.58:1 3.66:1 3.76:0 5.0:0")
    # Cammina: la marcia della scherma. Scivola avanti di un passo, si ferma; l'addome fa da contrappeso.
    do("cammina", 1.1, loop=True, x="0:-2 .2:-6 .42:9 .7:5 1.1:-2", y=wave(2.6, 0.1, 2), dive="0:5 .2:1 .4:15 .62:8 .85:3 1.1:5", head="0:-3 .2:2 .42:-9 .7:-3 1.1:-3", **blade("0:14 .2:-6 .44:42 .7:20 .9:8 1.1:14"), **legs("0:6 .2:-4 .44:26 .7:8 1.1:6"), **horns("0:-4 .2:6 .44:-20 .7:-4 1.1:-4"), **wings(1.1, "0:1 .4:1.4 .8:1 1.1:1", loop=True))
    # Corre: un fioretto teso. L'addome si distende dietro, le zampe si raccolgono.
    do("corre", 0.6, loop=True, x=wave(4.0, 0.0, 1), y=wave(3.6, 0.2, 1, -34.0), dive=lambda p: 20.0 + 4.0 * np.sin(TAU * p), head=wave(3.0, 0.15, 1, -17.0), **add(blade(wave(12.0, 0.25, 1, 104.0)), {"ab1": -20.0}), **legs(wave(7.0, 0.3, 1, 26.0), 0.55), **horns(wave(7.0, 0.3, 1, -36.0)), **wings(0.6, "0:1.2 .6:1.2", -6.0, loop=True))
    # Galoppa: una lancia scagliata. Tutta sulla stessa linea, dalle mandibole all'ago, e un'onda che la percorre.
    do("galoppa", 0.42, loop=True, x=wave(3.0, 0.3, 1), y=wave(5.0, 0.1, 1, -44.0), dive=lambda p: 7.0 + 5.0 * np.sin(TAU * (p - 0.05)), head=wave(5.0, 0.4, 1, -10.0), **add(blade(wave(15.0, 0.25, 1)), chain(FLAT, 150.0, 0.0)), **legs(wave(6.0, 0.3, 1, 40.0), 0.8), **horns(wave(9.0, 0.3, 1, -58.0)), **wings(0.42, "0:1.5 .42:1.5", -20.0, loop=True))
    # Colpisce: l'addome si distende all'indietro, a fil di schiena... e scatta avanti sotto il corpo, che si inarca: la falce arriva da sotto.
    do("morde", x=".12:-6 .34:-28 .41:4 .46:36 .56:33 .74:12 .9:-3 1.04:0", y=".12:3 .34:6 .42:10 .46:14 .6:9 .8:3 1.0:0", dive=".12:4 .34:26 .4:16 .45:0", rear=".37:0 .46:58 .57:52 .74:18 .88:-6 1.04:0", head=".12:-6 .34:-20 .41:6 .47:34 .58:30 .76:8 .9:-4 1.04:0",
       **blade(".1:24 .3:128 .355:134 .41:80 .46:-6 .54:8 .66:-14 .78:-6 .92:34 1.05:4"), **legs(".12:-8 .34:-30 .46:44 .58:30 .8:-10 1.0:0", ".12:0 .34:.7 .44:0"), **horns(".12:8 .34:26 .44:-40 .6:-10 .8:8 1.0:0"),
       **wings(1.15, "0:1 .3:1.7 .4:1.7 .46:.5 .6:1.3 1.0:1", ".12:6 .34:-12 .46:34 .6:28 .8:6 1.0:0"), lid=".3:.0 .34:.35 .46:0", slash=".4:70 .465:2 .58:-12", **even("slash", ".39:.12 .47:.28 .58:.34"))
    # Piomba: sale inarcandosi all'indietro, l'addome alto sopra la schiena; poi si tende tutta in una freccia, ago avanti, e viene giu' in
    # diagonale. L'ago si pianta, il corpo ci si piega sopra come una lama che non cede; poi lo strappa, con uno scatto, ed e' di nuovo in guardia.
    do("piomba", y=".1:-10 .28:40 .42:84 .5:90 .56:80 .67:-6 .74:-14 .84:-6 .92:-12 1.02:34 1.12:22 1.3:0", x=".1:6 .3:-22 .46:-30 .52:-28 .67:46 .76:54 .9:50 1.04:14 1.3:0", roll=".1:10 .28:-22 .44:-48 .5:-62 .57:-112 .67:-112 .76:-74 .84:-84 .92:-78 1.02:-14 1.12:8 1.26:0", head=".1:-8 .28:-8 .44:14 .56:62 .67:60 .76:58 .84:50 .92:56 1.03:10 1.14:-8 1.28:0",
       **add(blade(".1:-24 .28:80 .42:252 .49:268 .56:-16 .67:-16 .75:-52 .84:-34 .92:-46 1.02:60 1.14:-16 1.28:0", 0.004), chain(FLAT, ".5:0 .56:150 .67:150 .76:96 .92:104 1.02:0", 0.0)), **even("needle", ".66:0 .7:-.42 .92:-.4 .98:0"), **legs(".1:-14 .3:26 .56:40 .67:34 .74:-26 .9:-10 1.04:24 1.2:0", ".28:0 .44:.8 .67:1 .74:.1"), **horns(".1:14 .3:-24 .56:-46 .67:-50 .73:44 .84:4 1.02:-26 1.2:8 1.32:0"),
       **add(wings(1.4, "0:1 .1:1.8 .4:1.6 .5:.3 .55:0 .69:0 .76:1.2 .9:1.6 1.1:1.8 1.3:1"), {"wing_near": ".1:10 .3:-10 .44:-20 .56:134 .67:134 .74:66 .86:92 .94:78 1.04:-12 1.16:8 1.28:0", "wing_far": ".1:10 .3:-10 .44:-20 .56:112 .67:112 .74:60 .86:84 .94:70 1.04:-12 1.16:8 1.28:0"}), lid=".48:0 .54:.45 .67:.45 .7:1 .76:1 .82:0", **even("glint", ".67:-.5 .71:.0 .79:.12"))
    # Soffia: il trapano. Porta l'ago dritto davanti, sotto la pancia; vibra, gira, sempre piu' svelto, e la punta parte. Il rinculo la piega.
    do("soffia", x=".1:-6 .24:-14 .32:-20 .355:18 .44:-26 .6:-20 .8:-3 .95:0", y=".1:4 .24:8 .34:8 .44:14 .62:6 .9:0", rear=".1:14 .24:36 .33:42 .36:26 .45:58 .62:36 .82:6 1.0:0", head=".1:8 .24:26 .33:30 .36:18 .45:30 .62:22 .82:3 1.0:0", **blade([".1:10 .22:4 .33:9 .355:-12 .44:34 .6:4 .8:-14 .98:0", ".12~.335:0:3.4:.03"], 0.0),
       **even("needle", ".1:0 .24:-.16 .32:-.2 .355:.12 .45:0"), **legs(".12:-10 .3:-26 .37:20 .46:-24 .65:8 .9:0", ".1:0 .24:.6 .34:.6 .4:0"), **horns(".12:10 .32:26 .37:-34 .5:-10 .7:6 .95:0"), **wings(1.15, "0:1 .2:1.6 .33:1.9 .5:1.5 .9:1", ".12:6 .3:16 .36:34 .5:20 .8:0"), lid=".16:.4 .33:.45 .36:0",
       **even("drill1", ".12:-.75 .3:.05 .36:.1"), **even("drill2", ".12:-.75 .3:.05 .36:.1"))
    # Posa: tasta il terreno con la punta, qui no, qui si'... e ce la avvita dentro. Poi la sfila con un colpo secco.
    do("posa", y=".08:10 .14:3 .2:26 .28:4 .34:0 .5:-10 .59:-12 .68:30 .84:4 1.0:0", x=".08:-12 .14:-14 .2:6 .28:14 .5:14 .59:14 .7:2 .95:0", rear=".08:10 .14:22 .2:18 .28:36 .5:40 .59:40 .68:8 .84:-5 1.0:0", head=".1:12 .2:10 .28:38 .5:44 .59:44 .7:-10 .85:4 1.0:0", **blade([".08:70 .14:60 .2:80 .28:84 .5:90 .59:90 .68:-20 .82:14 1.0:0", ".34~.57:0:4:.04"], 0.0),
       **even("needle", ".33:0 .57:-.42 .61:-.42 .67:0"), body_largo=".34:0 .4:.05 .46:-.04 .52:.05 .58:0", **even("drill1", ".28:-.8 .36:-.3 .5:-.36 .6:-.6"), **even("drill2", ".28:-.8 .36:-.3 .5:-.36 .6:-.6"), **legs(".14:-14 .2:8 .28:-30 .5:-34 .66:24 .84:-8 1.0:0", ".27:0 .4:.5 .58:.5 .68:0"), **horns(".1:18 .16:8 .24:24 .34:14 .56:20 .68:-34 .85:8 1.0:0"), **wings(1.15, "0:1 .27:1 .36:1.7 .56:1.8 .8:1", ".27:0 .5:26 .59:26 .7:-14 .9:0"), lid=".3:0 .38:.45 .58:.45 .64:0")
    # Chiama: il saluto prima del duello. L'ago sale dritto davanti al viso e resta li'; poi giu', di taglio, e la guardia e' aperta.
    do("chiama", y=".12:-4 .28:12 .5:14 .8:14 .9:4 1.05:-3 1.2:0", x=".12:4 .28:-8 .8:-8 .9:12 1.05:5 1.2:0", rear=".12:-8 .28:64 .5:68 .8:67 .9:0 1.02:-6 1.18:0", head=".12:8 .28:44 .5:50 .74:50 .82:36 .9:0 1.05:4 1.2:0", **blade(".1:40 .28:-62 .36:-46 .5:-50 .8:-50 .84:-60 .93:110 1.0:84 1.14:-12 1.25:0", 0.004),
       **legs(".12:10 .28:-20 .5:-16 .8:-16 .92:26 1.1:-6 1.25:0", ".12:0 .3:.8 .8:.8 .9:0"), **horns(".12:-10 .28:-30 .4:-36 .8:-36 .92:24 1.08:-5 1.25:0"), **wings(1.3, "0:1 .25:.8 .4:1.4 .8:1.4 .92:1.8 1.2:1", ".12:-6 .3:40 .5:44 .8:44 .92:0 1.1:0"), lid=".3:0 .4:1 .62:1 .7:0")
    # Incita: la sciabola alta sopra la testa, due giri di polso, e giu', a indicare: avanti!
    do("incita", y=".1:-4 .2:12 .36:14 .48:16 .55:4 .7:8 .86:4 1.05:7 1.3:0", x=".2:-12 .46:-12 .55:20 .7:24 .84:6 .95:34 1.12:28 1.38:0", dive=".1:2 .2:12 .46:14 .53:0", rear=".48:0 .55:24 .7:10 .84:4 .95:44 1.12:36 1.35:0", head=".2:-14 .46:-16 .55:6 .7:10 .84:4 .96:10 1.1:7 1.3:0", **blade(".1:34 .2:124 .28:102 .36:130 .43:104 .48:130 .56:-6 .64:8 .84:46 .94:-28 1.02:-16 1.14:-20 1.36:0"),
       **legs(".2:20 .46:16 .56:-24 .7:-8 .96:-20 1.3:0", ".48:0 .56:.5 1.1:.5 1.3:0"), **horns(".2:-22 .46:-26 .56:34 .7:14 .84:6 .96:30 1.1:16 1.35:0"), **wings(1.5, "0:1 .2:1.5 .5:1.7 .6:1.2 .94:1.7 1.3:1", ".2:16 .46:18 .56:-6 1.1:4 1.3:0"))
    # Colpita: si piega in due come una lama. L'addome le sbatte avanti, poi indietro; le ali perdono il ronzio; si raddrizza di scatto.
    do("colpito", 1.0, x=".07:-24 .18:-36 .34:-30 .52:-12 .68:-4 .9:0", y=".07:10 .16:4 .3:-20 .42:-24 .56:4 .68:8 .84:-2 1.0:0", roll=".07:-40 .16:-58 .28:-30 .4:12 .5:16 .62:-8 .76:3 .9:0", head=".07:38 .16:-18 .28:24 .42:16 .56:-14 .7:5 .85:0", **blade(".07:-66 .14:-50 .26:86 .36:110 .5:36 .6:-34 .74:12 .9:0", 0.012),
       lid=".04:1 .36:1 .46:.3 .54:0", **legs(".07:-60 .18:44 .32:-20 .48:24 .64:-10 .85:0", ".04:0 .08:-.3 .3:0"), **horns(".07:52 .18:-30 .32:30 .5:-26 .66:10 .85:0"), **wings(1.0, "0:1 .05:0 .3:0 .4:.8 .48:1.9 .8:1.2 1.0:1", ".07:44 .18:-34 .34:-20 .48:22 .64:-4 .8:0"))
    # Schiva: passata sotto. Si butta giu' e indietro, distesa e sottile; il colpo le passa sopra la schiena.
    do("schiva", x=".04:3 .13:-22 .24:-30 .34:-26 .52:0", y=".04:5 .13:-34 .22:-40 .32:-34 .46:4 .55:0", dive=".04:-6 .13:16 .24:12 .36:4 .5:0", head=".05:6 .13:-20 .24:-16 .36:-2 .5:0", **blade(".05:-18 .13:112 .22:128 .32:112 .45:-14 .55:0", 0.003), **legs(".05:-8 .13:40 .25:34 .38:-10 .52:0", ".06:0 .13:1 .3:1 .42:0"), **horns(".05:8 .13:-56 .25:-44 .38:10 .52:0"), **wings(0.55, "0:1 .06:.4 .25:.4 .33:1.8 .5:1", ".05:8 .13:-30 .25:-30 .36:10 .5:0"), lid=".08:0 .14:.5 .26:.5 .32:0")
    # Balza indietro: rompe la misura. Punta l'ago a terra, ci fa leva e vola via, con la punta sempre sul nemico.
    do("balza", y="0:0 .07:-6 .12:2 .24:36 .32:32 .42:-5 .52:3 .66:0", x="0:0 .07:-4 .24:14 .42:-3 .56:0", rear="0:0 .07:-4 .13:-10 .25:30 .34:26 .43:6 .55:-3 .68:0", head="0:0 .07:6 .25:18 .42:2 .6:0", **blade("0:0 .07:60 .13:66 .24:-22 .34:-10 .43:22 .55:-8 .68:0", 0.004), **even("needle", "0:0 .07:-.18 .12:0"), **legs("0:0 .08:20 .22:-26 .34:-10 .43:24 .56:-6 .68:0", "0:0 .12:0 .22:.8 .34:.6 .42:0"), **horns("0:0 .08:-16 .24:20 .42:-14 .58:0"), **wings(0.7, "0:1.5 .4:1.8 .7:1", "0:0 .08:-14 .2:26 .42:6 .6:0"))
    # Cade: un'ala si spegne, poi l'altra. Plana storta, batte di muso, e resta lunga per terra: l'addome si distende per ultimo.
    do("cade", x=".1:-5 .22:4 .35:-8 .6:10 .7:14 1.0:14", y=".07:7 .16:-6 .24:0 .36:-10 .6:-110 .66:-122 .74:-112 .82:-122 1.0:-122", dive=".08:-10 .16:10 .24:-8 .36:16 .5:38 .62:20 .72:4 .8:10 1.0:9", head=".08:10 .2:-8 .36:14 .52:-16 .64:-20 .72:12 .8:2 1.0:4",
       **add(blade(".08:-30 .2:20 .36:-10 .5:70 .62:190 .7:176 .8:120 .9:0", 0.006), chain(FLAT, ".68:0 .8:60 .9:138 .95:128 1.0:131", 0.004)),
       lid=".08:.7 .16:.2 .3:.7 .46:1 1.0:1", **legs(".1:-20 .24:14 .5:-34 .64:30 .76:62 1.0:62", ".5:0 .68:.35 1.0:.35"), **horns(".1:20 .3:-20 .5:-40 .66:50 .76:84 .84:72 1.0:76"), **{**wings(1.0, "0:1 .12:1 .2:.5 .32:.6 .4:0 1.0:0"), "wing_near": ".08:0 .12:12 .18:-34 .34:-24 .5:22 .64:14 .76:-36 .88:-27 1.0:-28", "wing_far": [".3:0 .38:-30 .52:28 .66:10 .82:-60 .92:-50 1.0:-52"] + [wings(1.0, "0:1 .2:1.2 .32:.7 .38:0 1.0:0")["wing_far"][0]]})
    # Si rialza: punta l'ago sotto di se' e ci si tira su, come su un bastone. Un'ala tossisce, poi l'altra.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.36, 0.86), y=".4:0 .6:8 .72:4 .86:0 .98:14 1.12:18 1.26:-4 1.4:0", rear=".34:0 .56:16 .7:12 .86:22 1.0:4 1.07:-4 1.17:26 1.34:18 1.5:0", head=".14:0 .22:-9 .32:0 .5:12 .7:16 .9:6 1.1:-6 1.3:0", **blade(".2:0 .36:-20 .6:-46 .8:-18 .98:16 1.08:70 1.16:-34 1.26:-20 1.34:-24 1.5:0"), lid=".2:0 .3:-.6 .38:-.1 .5:-.8 .7:0", **legs(".4:0 .6:-24 .8:10 1.0:-10 1.3:0"), **horns(".2:0 .3:-20 .4:0 .7:-14 .95:12 1.2:0"),
                             wing_near=[".3:0 .4:20 .48:0 .7:0 .84:16 1.1:0"] + [buzz(1.6, "0:0 .5:0 .55:.9 .62:.9 .66:0 .8:0 .88:1.8 1.3:1.4 1.6:1")["wing_near"]], wing_far=[".5:0 .6:24 .68:0"] + [buzz(1.6, "0:0 .66:0 .7:.9 .78:.9 .82:0 .9:1.8 1.3:1.4 1.6:1")["wing_far"]])
    # Stanca: l'ago piantato per terra come un bastone, e lei ci si appoggia sopra. Le ali vanno a singhiozzo.
    do("stanco", 3.0, loop=True, y="0:-16 .5:-13 1.5:-22 2.0:-20 2.2:-9 2.6:-13 3.0:-16", x="0:6 1.5:10 2.2:3 3.0:6", rear="0:30 .6:28 1.6:46 2.2:20 2.6:27 3.0:30", head="0:46 .5:42 1.6:74 2.2:28 2.6:40 3.0:46", nod="0:3 1.6:6 2.2:1 3.0:3", **blade("0:60 .6:58 1.6:78 2.2:48 2.6:57 3.0:60", 0.0), lid="0:.55 1.2:.75 1.6:1 1.95:1 2.15:.35 2.6:.45 3.0:.55", **legs("0:-14 1.6:-20 2.2:4 3.0:-14"), **horns("0:40 .8:46 1.7:66 2.25:12 2.6:30 3.0:40"), **wings(3.0, "0:.5 1.3:.3 1.9:.25 2.1:1.6 2.5:.9 3.0:.5", "0:-14 1.6:-24 2.2:4 2.6:-10 3.0:-14", loop=True, beats=12.0))
    # Impaurita: tutta dietro la sua lama. L'ago teso davanti, che trema; a tratti rincula ancora.
    shiver = lambda much, late=0.0: (lambda p: much * np.sin(TAU * (18 * p + late)))
    do("teme", 1.6, loop=True, x=[shiver(0.9), "0:-13 .6:-11 .74:-27 1.05:-20 1.6:-13"], y="0:-4 .6:-6 .74:8 1.05:0 1.6:-4", rear="0:30 .6:28 .74:52 1.05:38 1.6:30", head=["0:42 .6:40 .74:26 1.05:44 1.6:42", shiver(1.0, 0.2)], reach="0:-5 .74:-9 1.6:-5", **blade(["0:-14 .6:-8 .74:-58 1.05:-28 1.6:-14", shiver(3.0)], 0.0),
       **legs(shiver(2.0), 0.95), **horns(["0:-56 .6:-52 .74:-86 1.05:-66 1.6:-56", shiver(2.0)]), **wings(1.6, "0:1.2 1.6:1.2", "0:16 .6:12 .74:46 1.05:26 1.6:16", loop=True), lid="0:0 .7:0 .76:.8 .9:.8 1.0:0 1.6:0")
    made["teme"]["slow"] = (0.42, ["ab1", "ab2", "ab3", "ab4", "ab5", "ab6", "ab7", "needle"])     # l'addome e' lungo: si raccoglie, non scatta
    # Pronta: in guardia. Molleggia sulla misura, avanti e indietro, la punta non si sposta dal bersaglio.
    do("pronto", 1.2, loop=True, x="0:4 .3:9 .6:1 .9:9 1.2:4", y=wave(2.6, 0.1, 2, -2.0), rear=wave(2.6, 0.2, 2, 20.0), head=wave(2.4, 0.2, 2, 13.0), **blade(wave(6.0, 0.25, 2, -10.0)), **legs(wave(5.0, 0.3, 2, -8.0), 0.5), **horns(wave(4.0, 0.1, 2, 24.0)), **wings(1.2, "0:1.3 1.2:1.3", 8.0, loop=True), lid=0.3)
    # Contenta: tocco! Una stoccata verso l'alto, secca, e giu'.
    do("esulta", y=".08:-8 .2:20 .32:22 .44:6 .54:-4 .66:0", x=".08:-5 .2:8 .34:8 .5:0", rear=".08:-8 .2:44 .33:40 .46:6 .56:-4 .66:0", head=".08:8 .2:10 .33:8 .5:4 .64:0", **blade(".08:40 .2:-58 .27:-48 .34:-54 .46:20 .56:-6 .66:0", 0.003), **legs(".08:-12 .2:30 .34:24 .48:-16 .64:0", ".1:0 .2:.5 .36:.4 .46:0"), **horns(".08:14 .2:-30 .34:-20 .48:20 .64:0"), **wings(0.66, "0:1 .1:1.7 .5:1.6 .66:1", ".08:-8 .2:34 .34:30 .5:0"), lid=".16:0 .2:1 .36:1 .44:0")
    # Vinto: due tagli nell'aria, zac, zac, e poi la riverenza: muso basso, l'addome alto dietro come un pennacchio.
    do("trionfa", y=".08:-8 .2:20 .32:14 .42:22 .54:4 .66:-12 .84:-12 .98:-2 1.12:0", x=".08:-6 .2:12 .32:0 .42:14 .56:-6 .84:-6 1.0:0", rear=".08:-6 .2:40 .32:4 .42:40 .52:0", dive=".5:0 .64:30 .84:32 .98:5 1.08:0", head=".08:8 .2:12 .32:-2 .42:12 .54:6 .66:16 .84:18 .96:-6 1.08:0", **blade(".09:60 .2:-52 .32:88 .42:-54 .52:60 .66:122 .74:112 .84:118 .98:14 1.08:0", 0.004),
       **legs(".08:-12 .2:26 .32:-16 .42:28 .56:-20 .66:10 .84:10 1.0:0", ".5:0 .64:.8 .84:.8 .96:0"), **horns(".08:12 .2:-26 .32:18 .42:-26 .56:14 .68:44 .84:40 1.0:-8 1.1:0"), **wings(1.12, "0:1 .1:1.7 .5:1.7 .64:.8 .84:.8 .92:1.6 1.12:1", ".08:-8 .2:30 .32:6 .42:30 .56:-10 .66:26 .84:26 1.0:0"), lid=".56:0 .64:1 .84:1 .92:0")
    # Sussulta: le antenne dritte e l'ago gia' in guardia, prima ancora di aver capito.
    do("sussulta", y=".07:26 .16:18 .28:-4 .42:0", x=".07:-14 .2:-18 .4:-6 .56:0", dive=".07:14 .11:0", rear=".09:0 .17:40 .3:28 .44:6 .58:0", head=".07:-16 .16:30 .3:20 .46:0", **blade(".06:70 .16:-40 .22:-24 .34:-28 .48:0", 0.003), **legs(".07:-52 .16:26 .3:-6 .46:0", ".04:0 .12:.8 .3:.6 .46:0"), **horns(".06:-64 .15:44 .24:22 .36:28 .54:0"), **wings(0.6, "0:1 .06:1.9 .3:1.5 .6:1", ".06:46 .16:16 .34:4 .5:0"), lid=".06:0 .2:0 .26:1 .32:0")
    afloat(made, HOVER, lost=0.6, found=(0.5, 0.75))
    return stride(made, cammina=60.0, corre=150.0, galoppa=240.0)


def flick(a, b, turn):
    """Due disegni che si alternano, due fotogrammi l'uno e due l'altro: quando si vede il numero turn (0 o 1)."""
    first, last = round(a * 60), round(b * 60)
    return [(k / 60 - 0.002, k / 60 + 0.002) for k in range(first, last + 1) if (k - first) % 4 // 2 == turn]


def after(made, bones, sizes):
    """Dopo che il corpo e' al suo posto: gli effetti."""
    pin(made, bones, list(sizes), ("body", (114, 112)))
    pin(made, bones, ["glint"], ("needle", (130, 251)), ["piomba"])
    level(made, ["slash", "glint"])
    for bolt in ("bolt1", "bolt2"):
        shoot(made, "soffia", bones, bolt, ("ab7", (184.5, 211.5)), 0.35, 0.8, 180.0, 230.0, slow=0.4)
    for name, size in sizes.items():
        grown(made, name, size)
    hide(made, ["slash", "drill1", "drill2", "bolt1", "bolt2", "glint"], {("piomba", "glint"): (0.675, 0.8), ("morde", "slash"): (0.4, 0.585), ("soffia", "drill1"): flick(0.1, 0.3334, 0), ("soffia", "drill2"): flick(0.1, 0.3334, 1), ("posa", "drill1"): flick(0.3, 0.6, 0), ("posa", "drill2"): flick(0.3, 0.6, 1),
                                                                ("soffia", "bolt1"): flick(0.35, 0.78, 0), ("soffia", "bolt2"): flick(0.35, 0.78, 1)})
