"""Nefalena: l'uomo-falena, quello che si vede prima che succeda qualcosa. Sta dritta, le braccia lungo i fianchi, e guarda.
Non corre: si alza da terra e arriva, coi piedi che pendono. Le mani non le usa quasi mai. A parlare sono le ali: due occhi
grandi che si aprono e si chiudono alle sue spalle, e sono loro che ti guardano, ti colpiscono, ti annunciano la fine."""

import numpy as np

from rig_float import off_ground
from rig_four import RATE, TAU, book, gait, later, rise, scaled
from rig_moth_candle import fit_lids
from rig_moves import wave

LEGS = [("hn1", "hn2", "hn3"), ("hf1", "hf2", "hf3")]


def wings(how, late=0.03):
    """+ = si alzano. La punta di fuoco arriva dopo."""
    if isinstance(how, str):
        return {"wr1": scaled(how, 0.6), "wr2": scaled(later(how, late), 0.5), "wl1": scaled(later(how, 0.012), -0.6), "wl2": scaled(later(how, late + 0.012), -0.5)}
    if callable(how):
        return {"wr1": lambda p: 0.6 * how(p), "wr2": lambda p: 0.5 * how(p - 0.08), "wl1": lambda p: -0.6 * how(p - 0.02), "wl2": lambda p: -0.5 * how(p - 0.1)}
    return {"wr1": 0.6 * how, "wr2": 0.5 * how, "wl1": -0.6 * how, "wl2": -0.5 * how}


def eyes(how):
    """Gli occhi delle ali: + = si spalancano, - = le ali si richiudono dietro di lei."""
    k = lambda much: scaled(how, much) if isinstance(how, str) else (lambda p: much * how(p)) if callable(how) else much * how
    return {"wr1_lungo": k(0.42), "wl1_lungo": k(0.36), "wr2_lungo": k(0.3), "wl2_lungo": k(0.26)}


def feelers(how, late=0.05):
    """Le antenne: + = si alzano e si stringono, - = si coricano."""
    if isinstance(how, str):
        return {"ear_near": how, "ear_far": scaled(later(how, late), -0.9)}
    return {"ear_near": how, "ear_far": (lambda p: -0.9 * how(p - 0.06)) if callable(how) else -0.9 * how}


def dangling(text, g=30.0):
    """I piedi che pendono: text = quanto (0-1), quando si e' staccata da terra."""
    return {"back": text, "hn_g": scaled(text, g), "hf_g": scaled(text, g + 6), "hf_y": scaled(text, 7), "hf_x": scaled(text, -7), "hn_x": scaled(text, -5)}


def clips(r, bones):
    made, do = book(r)
    # Fermo: una sagoma. Gli occhi delle ali si chiudono, piano; il buio; e si riaprono, tutti e due, mentre lei gira appena la testa.
    do("fermo", 6.0, loop=True, y="0:0 1.4:-.3 2.4:-2.6 3.0:-3 3.35:1.6 3.8:.4 4.9:.8 ^4.96:-.6 5.3:0", **eyes("0:.1 1.4:.05 2.4:-1.15 3.0:-1.2 3.35:.5 3.8:.3 5.0:.1"), **wings("0:0 1.4:3 2.4:-7 3.0:-8 3.35:9 4.0:4 5.2:0"), head="0:0 2.6:0 3.6:-9 4.9:-10 ^4.96:3 5.2:0", lid="1.0:0 1.05:1 1.13:0 4.92:0 4.97:1 5.06:0", **feelers(wave(4.0, 0.1, 2)), an3=wave(2.0, 0.0, 2), af3=wave(2.0, 0.2, 2), chest=wave(0.5, 0.2, 2))
    # Va: cammina, e fa piu' paura: dritta, lenta, le braccia ferme. Poi vola: il corpo disteso, i piedi dietro, le ali larghe.
    made["cammina"] = gait(r, 1.3, (0.0, 0.5), 0.62, 44.0, 8.0, curl=16.0, late=0.75, y=wave(0.8, 0.1, 2), rear=1.5, head=wave(1.0, 0.1, 1, -2.0), an1=wave(1.5, 0.1, 1), af1=wave(-1.5, 0.1, 1), **wings(wave(4.0, 0.0, 1, 3.0)), **eyes(wave(0.2, 0.25, 1)), **feelers(wave(3.0, 0.1, 2, -4.0)))
    # Da elite, che va a 1,6 unita' al secondo grande 2,8 (146 pixel del disegno): non cammina piu' e non vola ancora: scivola, dritta, i piedi che
    # pendono a un palmo da terra, le braccia ferme. Si muovono solo le ali, piano, con gli occhi spalancati su di te.
    do("incede", 1.2, loop=True, y=wave(2.6, 0.1, 1, 13.0), x=wave(1.5, 0.35, 1), back=1.0, roll=wave(1.6, 0.3, 1, 7.0), hn_g=wave(4.0, 0.4, 1, 24.0), hf_g=wave(4.0, 0.5, 1, 26.0), hf_y=6.0, hf_x=wave(2.0, 0.5, 1, 7.0), hn_x=wave(2.0, 0.4, 1, -9.0), head=wave(-1.6, 0.3, 1, -9.0), an1=wave(2.0, 0.5, 1, 6.0), af1=wave(2.0, 0.55, 1, 6.0), an3=wave(3.0, 0.6, 1, 6.0), af3=wave(3.0, 0.65, 1, 6.0), **wings(wave(17.0, 0.0, 1, 8.0)), **eyes(wave(0.3, 0.3, 1, 0.45)), **feelers(wave(4.0, 0.2, 1, -8.0)))
    fly = lambda degrees, foot: {"back": 1.0, "roll": degrees, "hn_g": foot, "hf_g": foot + 6, "hf_y": 5.0, "chest": 4.0}
    do("corre", 0.9, loop=True, y=wave(5.0, 0.0, 1, 17.0), **fly(30.0, 30.0), head=wave(2.0, 0.2, 1, -26.0), an1=22.0, af1=20.0, an3=wave(3.0, 0.1, 1, 10.0), af3=wave(3.0, 0.2, 1, 10.0), **wings(wave(24.0, 0.05, 1, 2.0)), **eyes(wave(0.25, 0.3, 1)), **feelers(wave(3.0, 0.1, 1, -14.0)))
    do("galoppa", 0.6, loop=True, y=wave(3.0, 0.0, 1, 18.0), **fly(47.0, 34.0), head=wave(1.5, 0.2, 1, -38.0), x=3.0, an1=26.0, af1=24.0, an3=wave(3.0, 0.1, 2, 14.0), af3=wave(3.0, 0.2, 2, 14.0), **wings(wave(15.0, 0.05, 1, 12.0)), **eyes(wave(0.15, 0.3, 1, -0.35)), **feelers(wave(3.0, 0.1, 2, -24.0)), lid=0.2)
    # Colpisce: si alza di un palmo, chiude gli occhi delle ali... e le ali passano avanti, tutte e due, come uno schiaffo. Le braccia non si muovono.
    do("morde", y=".12:-4 .34:15 .42:17 .47:9 .72:8 1.02:0", x=".34:-10 .42:-11 .47:16 .62:13 .76:9 1.05:0", rear=".34:9 .42:10 .48:-17 .64:-13 .82:-3 1.05:0", **dangling(".14:0 .24:1 .84:1 .98:0"), head=".34:-7 .42:-8 .48:9 .64:7 .85:0", **wings(".12:-8 .34:46 .42:54 .475:-62 .6:-46 .78:16 1.05:0", 0.016), **eyes(".34:-.7 .42:-.8 .47:1.3 .6:.9 .8:-.2 1.05:0"), an1=".34:8 .48:14 .7:10 1.0:0", af1=".34:8 .48:14 .7:10 1.0:0", an3=".34:10 .48:-14 .7:0", af3=".34:10 .48:-14 .7:0", **feelers(".34:14 .42:16 .48:-26 .64:-12 .85:4 1.05:0"), lid=".3:.3 .44:.3 .47:0", chest=".34:-4 .48:6 .8:0")
    # Piomba: sale dritta come un'apparizione, si ferma in alto con le ali spalancate... e scende a perpendicolo, chiusa. Tocca terra in piedi.
    do("piomba", y=".12:-9 .3:14 .44:46 .57:50 .67:-14 .76:-7 .95:-9 1.2:0", x=".5:0 .67:8 .95:6 1.25:0", **dangling(".14:0 .22:1 .64:1 .67:0", 38.0), rear=".3:3 .5:8 .62:-4 .68:-10 .8:-5 1.0:-6 1.22:0", head=".3:8 .46:14 .58:12 .68:-8 .84:-4 1.0:0", **wings(".12:-14 .24:44 .34:-46 .46:26 .56:34 .64:64 .69:-40 .82:-20 .98:-16 1.2:0", 0.02), **eyes(".12:-.8 .34:.2 .46:1.3 .56:1.4 .63:-1.2 .68:1.2 .8:.5 1.0:.2 1.2:0"), an1=".34:6 .5:-24 .57:-26 .67:12 .85:4 1.05:0", af1=".34:6 .5:-34 .57:-36 .67:12 .85:4 1.05:0", an3=".5:16 .67:-14 .85:0", af3=".5:16 .67:-14 .85:0", **feelers(".34:-14 .5:16 .64:26 .7:-24 .86:6 1.05:0"), chest=".67:6 .8:2 1.0:0", lid=".5:0 .6:.3 .67:.8 .78:0")
    # Soffia (l'occhiata): non muove niente. Gli occhi si chiudono, tutti e quattro. Si aprono. Ed e' gia' successo.
    do("soffia", lid=".08:0 .13:1 .33:1 .35:0", **eyes(".12:-.3 .22:-1.3 .33:-1.35 .37:1.6 .56:1.2 .85:0"), **wings(".22:-12 .33:-13 .38:22 .56:16 .85:0"), head=".12:-4 .22:10 .28:4 .335:12 .37:-12 .44:-3 .56:-8 .8:0", reach=".33:-2 .37:6 .56:4 .8:0", y=".14:1 .24:-5 .33:-3 .38:4 .46:0 .56:3 .85:0", rear=".14:-2 .26:3 .33:0 .38:-7 .47:-2 .58:-6 .85:0", **feelers(".22:-14 .33:-16 .37:26 .46:16 .56:20 .8:0"), an3=".38:-10 .56:-6 .8:0", af3=".38:-10 .56:-6 .8:0")
    # Posa: allunga un braccio, uno solo, e indica un punto per terra. Li'. Le ali si abbassano a guardarlo.
    do("posa", an1=".12:8 .34:-46 .62:-48 .88:4 1.05:0", an2=".34:-8 .62:-8 .85:0", an3=".34:-6 .42:12 .5:-16 .62:-14 .85:0", rear=".12:5 .34:-13 .46:-6 .62:-9 .76:3 .95:0", y=".12:4 .22:-3 .27:-2 .36:-13 .5:-8 .62:-10 .8:2 .95:0", head=".12:-8 .24:15 .32:6 .42:4 ^.5:20 .62:17 .72:-6 1.0:0", chest=".34:3 .62:3 .9:0", **wings(".34:-16 .5:-20 .62:-20 .8:12 1.05:0"), **eyes(".34:-.4 .5:.6 .62:.6 .85:0"), **feelers(".34:-8 .5:10 .62:8 .85:0"), lid=".46:0 .5:1 .56:0")
    # Chiama: si solleva, apre le braccia piano, e gli occhi delle ali si spalancano fino a bruciare.
    do("chiama", y=".12:-6 .28:15 .37:9 .54:23 .66:15 .82:29 .92:24 1.05:-3 1.18:0", **dangling(".14:0 .26:1 .92:1 1.02:0"), rear=".14:-4 .28:8 .4:-1 .54:9 .67:0 .82:11 1.05:0", head=".12:8 .27:-8 .38:4 .53:-10 .66:2 .82:-14 .92:-9 1.05:2 1.2:0", an1=".12:4 .34:22 .86:34 1.05:0", an3=".34:10 .86:14 1.05:0", af1=".12:4 .34:-30 .86:-44 1.05:0", af3=".34:-12 .86:-18 1.05:0", **wings(".12:-18 .28:30 .4:8 .52:26 .64:14 .86:36 1.02:-14 1.18:0"), **eyes(".12:-1.1 .3:.5 .6:1.0 .86:1.7 1.02:.2 1.2:0"), **feelers(".12:-18 .34:16 .86:24 1.05:-6 1.2:0"), lid=".1:0 .14:1 .24:1 .3:0")
    # Incita: un battito d'ali che si sente nel petto. Due. E lei indica avanti.
    do("incita", **wings(".12:20 .22:-44 .36:10 .46:24 .56:-48 .72:10 .9:22 1.1:18 1.38:0", 0.02), **eyes(".12:-.5 .22:.8 .36:-.2 .46:-.5 .56:1.0 .72:.3 .9:1.2 1.1:1.1 1.38:0"), y=".12:-4 .22:6 .38:-2 .46:-4 .56:8 .74:0 .9:2 1.35:0", hn_y=".12:0 .22:3 .32:0 .46:0 .56:5 .7:0", hf_y=".12:0 .22:3 .32:0 .46:0 .56:5 .7:0", hn_g=".14:0 .22:12 .32:0 .48:0 .56:16 .7:0", hf_g=".14:0 .22:12 .32:0 .48:0 .56:16 .7:0", af1=".56:0 .7:6 .88:-78 1.1:-76 1.35:0", af2=".7:0 .88:-6 1.1:-6 1.3:0", af3=".7:10 .9:-8 1.1:-6 1.3:0", head=".12:5 .22:-4 .46:5 .56:-5 .88:-3 1.3:0", chest=".22:-3 .4:2 .56:-3 .75:0", **feelers(".12:8 .22:-14 .4:4 .56:-16 .74:4 .9:16 1.15:10 1.38:0"), lid=".84:0 .88:.35 1.1:.35 1.2:0")
    # Colpito: si piega all'indietro, dritta, come un albero; poi si spezza in avanti, le ginocchia cedono, le ali la avvolgono; e torna su tutta insieme.
    do("colpito", 1.05, rear=".07:18 .17:8 .32:-15 .46:-11 .56:-16 .8:0", x=".07:-13 .2:-7 .34:-11 .5:-5 .8:0", y=".07:2 .3:-10 .44:-7 .56:-11 .82:0", head=".06:-22 .18:8 .34:20 .46:14 .56:22 .68:-10 .9:0", **wings("^.06:30 .16:-34 .32:-28 .56:8 .75:0"), **eyes("^.06:.8 .16:-1.3 .34:-1.2 .56:.4 .75:0"), an1=".08:-30 .24:-12 .4:-16 .62:0", af1=".08:-34 .24:-14 .4:-18 .62:0", an3=".1:-22 .24:12 .4:0", af3=".1:-22 .24:12 .4:0", **feelers(".07:-34 .2:14 .34:-8 .55:0"), lid=".04:1 .42:1 .52:.4 .7:0", hf_x=".04:0 .1:-12 .5:-12 .62:0", hf_y=".03:0 .06:6 .1:0 .5:0 .56:4 .62:0")
    # Schiva: si chiude nelle ali e scivola indietro, sollevata: per un attimo e' solo una riga scura.
    do("schiva", x="^.09:-20 .2:-13 .3:-17 .5:0", y=".04:4 .1:3 .18:16 .27:7 .37:13 .47:1 .52:0", **dangling(".03:0 .08:1 .38:1 .48:0"), rear=".05:5 .11:-11 .22:3 .32:-6 .42:3 .5:0", **wings("^.09:-26 .28:-20 .4:20 .54:0"), **eyes("^.09:-1.5 .28:-1.5 .38:.7 .54:0"), head=".05:-6 .12:12 .24:-3 .34:9 .46:0", an1=".12:-14 .3:0", af1=".12:-14 .3:0", **feelers(".1:28 .3:10 .48:0"), lid="^.07:.6 .28:.4 .38:0")
    do("balza", y="0:-9 .09:14 .17:9 .29:22 .37:11 .43:-10 .5:-3 .56:-6 .66:0", x="0:-4 .1:-7 .2:2 .3:-3 .43:6 .64:0", **dangling("0:0 .06:0 .1:1 .36:1 .42:0"), rear="0:-7 .09:7 .2:-4 .32:7 .43:-7 .5:-2 .62:0", head="0:7 .1:-10 .2:8 .32:-9 .43:10 .58:0", **wings("0:32 .12:-46 .26:4 .36:26 .45:-12 .62:0", 0.02), **eyes("0:-.4 .12:.8 .3:.4 .44:-.4 .6:0"), an1=".14:6 .43:-8 .56:0", af1=".14:6 .43:-8 .56:0", **feelers("0:6 .14:-18 .3:8 .44:-10 .6:0"), lid=".4:0 .44:.8 .52:0")
    # Cade: si alza ancora, le ali spalancate... e le ali si spengono. Resta in aria un attimo, dritta, e viene giu' distesa, tutta intera, come un quadro che si stacca. Le ali le scendono addosso come una coperta; i loro occhi si chiudono per ultimi.
    do("cade", y=".07:4 .28:20 .36:21 .56:-86 .64:-74 .74:-87 .8:-84 .86:-87 1.0:-87", x=".07:-9 .3:-6 .56:4 1.0:4", rear=".07:15 .28:7 .4:0", roll=".36:0 .46:26 .56:84 .64:74 .74:83 1.0:82", back=".03:0 .1:1 1.0:1", tumble=".3:0 .54:1 1.0:1", chest=".07:-8 .28:-4 .46:8 .57:-9 .66:6 .76:0 1.0:0", head=".07:-22 .2:-6 .32:-14 .46:10 .57:-24 .66:4 .76:-12 1.0:-9",
       hn_g=".05:0 .2:28 .4:22 .56:0 1.0:0", hf_g=".05:0 .2:34 .4:28 .56:0 1.0:0", hf_y=".05:0 .2:8 .4:6 .54:0", hf_x=".05:0 .2:-7 .4:-5 .54:0",
       wr1=".07:34 .16:-20 .26:24 .36:30 .46:34 .57:10 .66:20 .84:-76 .9:-68 1.0:-72", wr2=".09:28 .19:-26 .29:24 .4:30 .57:34 .68:-20 .84:-8 .93:-26 1.0:-21", wl1=".07:-34 .16:20 .26:-24 .36:-30 .43:0 .53:112 .62:122 1.0:118", wl2=".09:-28 .19:26 .29:-24 .4:-20 .56:12 1.0:14",
       **eyes(".07:.9 .16:-.6 .28:1.2 .36:.8 .5:-.3 .66:-.2 .86:-.6 .93:-1.0 1.0:-1.05"),
       an1=".07:-28 .2:14 .34:16 .46:-26 .58:12 .7:-3 1.0:-2", af1=".07:-32 .2:-16 .34:-22 .46:-34 .58:6 .7:0 1.0:0", an2=".4:0 .5:-10 .58:4 .7:0", an3=".1:-20 .3:12 .48:-24 .6:16 .72:0", af3=".1:-20 .3:-12 .48:-24 .6:16 .72:0", **feelers(".07:-28 .2:12 .34:18 .48:26 .58:-34 .68:-10 .8:-26 1.0:-22"), lid=".05:1 .14:0 .36:0 .42:.5 .56:1 1.0:1")
    # Si rialza: si aprono gli occhi delle ali, da soli, sulla sua schiena. Poi lei torna su tutta dritta, senza piegarsi e senza appoggiarsi, come tirata da un filo; resta sospesa; tocca terra. I suoi occhi, solo allora.
    made["si_rialza"] = rise(r, made["cade"], 1.7, (0.7, 1.08), **eyes(".16:0 .28:1.0 .44:1.2 .5:.2 .56:1.6 .9:1.2 1.1:1.6 1.45:0"), wr1=".16:0 .3:14 .5:8 .6:40 .74:74 .9:30 1.1:22 1.24:-10 1.4:4 1.55:0", wr2=".16:0 .32:12 .52:6 .64:24 .8:-10 .96:26 1.16:12 1.3:-10 1.46:0", wl1=".7:0 .86:36 .96:66 1.08:74 1.22:-18 1.38:6 1.55:0", wl2=".92:0 1.14:-16 1.28:10 1.46:0",
                             y=".7:0 .92:10 1.1:21 1.2:18 1.36:-5 1.5:0", hn_g=".9:0 1.08:30 1.22:26 1.36:0", hf_g=".9:0 1.08:36 1.22:32 1.36:0", hf_y=".9:0 1.08:8 1.22:7 1.34:0", hf_x=".9:0 1.08:-7 1.22:-6 1.34:0", back=[".0:0 .7:0 1.08:1 1.24:.9 1.35:0"], head=".7:0 .9:10 1.08:-6 1.34:6 1.5:0", rear="1.0:0 1.12:5 1.36:-4 1.5:0", an1=".74:0 .9:12 1.1:8 1.38:0", af1=".74:0 .9:-12 1.1:-8 1.38:0", an3=".8:0 1.0:14 1.2:-8 1.4:0", af3=".8:0 1.0:14 1.22:-8 1.42:0", lid="1.1:0 1.16:-1 1.4:-1 1.42:0", **feelers(".3:0 .5:12 .72:-8 .95:24 1.2:12 1.45:0"))
    lie_down = {title: made[title] for title in ("cade", "si_rialza")}
    off_ground(lie_down, bones, "falena_3", room=2.0, legs=LEGS)
    # Stanca: le ginocchia cedono, la testa scende, gli occhi delle ali si chiudono... sta per cadere: si riprende di scatto, e ricomincia. Impaurita: avvolta nelle ali. Pronta: sollevata, tutti gli occhi aperti.
    do("stanco", 3.6, loop=True, y="0:-12 .8:-10 1.5:-14 2.3:-24 2.5:-26 2.64:-5 2.9:-10 3.6:-12", rear="0:-8 .8:-7 2.3:-13 2.5:-14 2.64:2 2.9:-6 3.6:-8", chest="0:9 .8:6 1.5:10 2.5:16 2.66:-3 3.0:6 3.6:9", head="0:16 .8:14 1.5:19 2.3:28 2.5:30 2.66:-8 2.9:6 3.6:16",
       **wings("0:-22 .8:-16 1.5:-26 2.5:-42 2.66:16 2.9:-8 3.6:-22"), **eyes("0:-.7 .8:-.5 1.5:-.9 2.4:-1.3 2.52:-1.3 2.66:.5 2.9:-.3 3.6:-.7"), an1="0:-4 1.5:-7 2.5:-12 2.68:10 3.0:-2 3.6:-4", af1="0:-4 1.5:-7 2.5:-12 2.68:-10 3.0:-2 3.6:-4", an2=-8.0, af2=-8.0, an3="0:0 .9:4 1.8:-3 2.5:2 2.7:-12 3.0:6 3.6:0", af3="0:2 .9:-2 1.8:4 2.5:0 2.7:-12 3.0:6 3.6:2", lid="0:.5 1.5:.7 2.2:.95 2.45:1 2.56:0 2.9:.25 3.6:.5", **feelers("0:-22 .8:-18 1.6:-24 2.5:-36 2.66:14 2.9:-10 3.6:-22"))
    do("teme", 1.0, loop=True, x=[lambda p: 0.6 * np.sin(TAU * 15 * p), "0:-7 .18:-7 .26:-11 .5:-10 .72:-6 1.0:-7"], rear="0:7 .18:7 .26:10 .54:9 .7:5 1.0:7", y="0:-4 .18:-4 .26:-8 .5:-7 .66:-3 1.0:-4", chest=6.0, head="0:5 .16:4 ^.24:-12 .5:-10 .62:9 1.0:5", **wings(lambda p: -20.0 + 1.0 * np.sin(TAU * 13 * p)), **eyes(-1.35), an1=-22.0, an2=-112.0, an3=-20.0, af1=-8.0, af2=-120.0, af3=-16.0, lid="0:.1 .55:.1 .6:1 .7:.1", **feelers(lambda p: 18.0 + 2.0 * np.sin(TAU * 13 * p)))
    do("pronto", 1.4, loop=True, y=lambda p: 13.0 + 2.2 * np.sin(TAU * p) + 1.6 * np.sin(2 * TAU * p + 0.8), back=1.0, hn_g=32.0, hf_g=38.0, hf_y=7.0, hf_x=-7.0, hn_x=-5.0, rear=lambda p: -6.0 + 1.6 * np.sin(2 * TAU * p + 2.4), head="0:6 .5:10 ^.58:-3 .95:0 1.4:6", **wings(wave(9.0, 0.05, 1, 16.0)), **eyes(wave(0.25, 0.2, 1, 0.9)), an1=8.0, af1=-8.0, an3=wave(6.0, 0.0, 2, -10.0), af3=wave(6.0, 0.2, 2, -10.0), **feelers(wave(2.0, 0.0, 3, 12.0)), lid=0.3)
    # Contenta: gli occhi delle ali si chiudono piano, tutti e due, come palpebre; lei si china nel buio. Si riaprono di colpo: e' piu' in alto,
    # le braccia larghe, la testa storta da una parte... TAC, dall'altra. Vinto: si alza, e le ali restano spalancate dietro di lei.
    do("esulta", y=".08:-5 .22:-13 .26:-13 ^.31:15 .4:12 .48:14 .62:0", **dangling(".26:0 .3:1 .54:1 .62:0"), rear=".12:-4 .24:-12 ^.31:9 .42:6 .5:7 .64:0", head=".1:8 .24:20 ^.31:-26 .4:-24 ^.45:16 .54:14 .65:0",
       **eyes(".1:-.7 .2:-1.4 .26:-1.4 ^.31:1.8 .4:1.3 .5:1.5 .65:0"), **wings(".1:-8 .24:-26 ^.31:40 .4:28 .5:32 .65:0", 0.016), an1=".12:4 .24:10 ^.32:36 .52:32 .65:0", af1=".12:4 .24:10 ^.32:-46 .52:-42 .65:0", an3=".24:8 ^.33:18 .52:14 .65:0", af3=".24:8 ^.33:-20 .52:-16 .65:0", **feelers(".1:-14 .24:-32 ^.31:26 .42:14 .52:20 .65:0"), lid=".08:0 .13:1 .29:1 .31:0")
    do("trionfa", y=".1:-7 .24:14 .4:16 .56:28 .84:28 1.03:0", **dangling(".12:0 .2:1 .9:1 1.0:0"), rear=".1:-4 .3:3 .56:8 .84:7 1.04:0", head=".1:9 .3:4 .56:-12 .84:-12 1.03:0", **wings(".1:36 .22:-52 .36:24 .5:-44 .64:42 .84:36 1.03:0", 0.02), **eyes(".1:-1.2 .24:.4 .38:-.3 .52:.8 .64:1.8 .84:1.6 1.04:0"), an1=".3:4 .56:30 .84:30 1.03:0", af1=".3:4 .56:-42 .84:-42 1.03:0", an3=".56:14 .84:14 1.0:0", af3=".56:-16 .84:-16 1.0:0", **feelers(".1:-14 .24:-20 .38:10 .6:26 .84:22 1.04:0"), lid=".03:0 .07:1 .15:1 .22:.3 .5:.3 .58:0")
    do("sussulta", **eyes("^.05:1.2 .18:-.8 .3:.2 .44:0"), **wings("^.05:26 .18:-16 .32:5 .46:0"), y=".06:3 .15:-5 .3:1 .44:0", hn_y=".04:0 .07:2 .12:0", hf_y=".04:0 .07:2 .12:0", rear=".06:-5 .17:7 .32:-3 .46:0", head=".05:6 ^.1:-18 .24:-15 .34:5 .46:0", **feelers("^.05:26 .18:-10 .34:0"), lid=".08:0 .12:1 .2:0", an3=".07:-14 .2:6 .34:0", af3=".07:-14 .2:6 .34:0")
    # Sono di fuoco: la punta trema sempre; quando cade quasi si ferma.
    for title, clip in made.items():
        n = len(clip["tracks"]["body.y"])
        at = np.arange(n) / RATE
        times = max(round(clip["seconds"] * 2.6), 1) / clip["seconds"]
        live = 1 - 0.8 * np.clip(at / 0.7, 0, 1) if title == "cade" else 1.0
        for bone, shift in (("wr2", 0.0), ("wl2", 2.0)):
            clip["tracks"][f"{bone}.largo"] = 0.06 * live * np.sin(TAU * times * at + shift)
            clip["tracks"][f"{bone}.giro"] = clip["tracks"][f"{bone}.giro"] + 1.6 * live * np.sin(TAU * times * at + shift + 1.0)
    made["incede"]["stride"] = 175.5
    made["corre"]["stride"], made["galoppa"]["stride"] = 230.0, 380.0
    return fit_lids(made)
