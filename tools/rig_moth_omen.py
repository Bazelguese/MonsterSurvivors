"""Nefalena: l'uomo-falena, quello che si vede prima che succeda qualcosa. Sta dritta, le braccia lungo i fianchi, e guarda.
Non corre: si alza da terra e arriva, coi piedi che pendono. Le mani non le usa quasi mai. A parlare sono le ali: due occhi
grandi che si aprono e si chiudono alle sue spalle, e sono loro che ti guardano, ti colpiscono, ti annunciano la fine."""

import numpy as np

from rig_four import RATE, TAU, book, gait, later, rise, scaled
from rig_moves import wave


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


def clips(r):
    made, do = book(r)
    # Fermo: una sagoma. Gli occhi delle ali si chiudono, piano; il buio; e si riaprono, tutti e due, mentre lei gira appena la testa.
    do("fermo", 6.0, loop=True, y=wave(0.8, 0.0, 2), **eyes("0:.1 1.4:.05 2.4:-1.15 3.0:-1.2 3.35:.5 3.8:.3 5.0:.1"), **wings("0:0 1.4:3 2.4:-7 3.0:-8 3.35:9 4.0:4 5.2:0"), head="0:0 2.6:0 3.6:-9 4.9:-10 ^4.96:3 5.2:0", lid="1.0:0 1.05:1 1.13:0 4.92:0 4.97:1 5.06:0", **feelers(wave(4.0, 0.1, 2)), an3=wave(2.0, 0.0, 2), af3=wave(2.0, 0.2, 2), chest=wave(0.5, 0.2, 2))
    # Va: cammina, e fa piu' paura: dritta, lenta, le braccia ferme. Poi vola: il corpo disteso, i piedi dietro, le ali larghe.
    made["cammina"] = gait(r, 1.3, (0.0, 0.5), 0.62, 44.0, 8.0, curl=16.0, late=0.75, y=wave(0.8, 0.1, 2), rear=1.5, head=wave(1.0, 0.1, 1, -2.0), an1=wave(1.5, 0.1, 1), af1=wave(-1.5, 0.1, 1), **wings(wave(4.0, 0.0, 1, 3.0)), **eyes(wave(0.2, 0.25, 1)), **feelers(wave(3.0, 0.1, 2, -4.0)))
    fly = lambda degrees, foot: {"back": 1.0, "roll": degrees, "hn_g": foot, "hf_g": foot + 6, "hf_y": 5.0, "chest": 4.0}
    do("corre", 0.9, loop=True, y=wave(5.0, 0.0, 1, 17.0), **fly(30.0, 30.0), head=wave(2.0, 0.2, 1, -26.0), an1=22.0, af1=20.0, an3=wave(3.0, 0.1, 1, 10.0), af3=wave(3.0, 0.2, 1, 10.0), **wings(wave(24.0, 0.05, 1, 2.0)), **eyes(wave(0.25, 0.3, 1)), **feelers(wave(3.0, 0.1, 1, -14.0)))
    do("galoppa", 0.6, loop=True, y=wave(3.0, 0.0, 1, 18.0), **fly(47.0, 34.0), head=wave(1.5, 0.2, 1, -38.0), x=3.0, an1=26.0, af1=24.0, an3=wave(3.0, 0.1, 2, 14.0), af3=wave(3.0, 0.2, 2, 14.0), **wings(wave(15.0, 0.05, 1, 12.0)), **eyes(wave(0.15, 0.3, 1, -0.35)), **feelers(wave(3.0, 0.1, 2, -24.0)), lid=0.2)
    # Colpisce: si alza di un palmo, chiude gli occhi delle ali... e le ali passano avanti, tutte e due, come uno schiaffo. Le braccia non si muovono.
    do("morde", y=".12:-4 .34:15 .42:17 .47:9 .72:8 1.02:0", x=".34:-10 .42:-11 .47:16 .62:13 .76:9 1.05:0", rear=".34:9 .42:10 .48:-17 .64:-13 .82:-3 1.05:0", **dangling(".14:0 .24:1 .84:1 .98:0"), head=".34:-7 .42:-8 .48:9 .64:7 .85:0", **wings(".12:-8 .34:46 .42:54 .475:-62 .6:-46 .78:16 1.05:0", 0.016), **eyes(".34:-.7 .42:-.8 .47:1.3 .6:.9 .8:-.2 1.05:0"), an1=".34:8 .48:14 .7:10 1.0:0", af1=".34:8 .48:14 .7:10 1.0:0", an3=".34:10 .48:-14 .7:0", af3=".34:10 .48:-14 .7:0", **feelers(".34:14 .42:16 .48:-26 .64:-12 .85:4 1.05:0"), lid=".3:.3 .44:.3 .47:0", chest=".34:-4 .48:6 .8:0")
    # Piomba: sale dritta come un'apparizione, si ferma in alto con le ali spalancate... e scende a perpendicolo, chiusa. Tocca terra in piedi.
    do("piomba", y=".12:-9 .3:14 .44:46 .57:50 .67:-14 .76:-7 .95:-9 1.2:0", x=".5:0 .67:8 .95:6 1.25:0", **dangling(".14:0 .22:1 .64:1 .67:0", 38.0), rear=".3:3 .5:8 .62:-4 .68:-10 .8:-5 1.0:-6 1.22:0", head=".3:8 .46:14 .58:12 .68:-8 .84:-4 1.0:0", **wings(".12:-14 .24:44 .34:-46 .46:26 .56:34 .64:64 .69:-40 .82:-20 .98:-16 1.2:0", 0.02), **eyes(".12:-.8 .34:.2 .46:1.3 .56:1.4 .63:-1.2 .68:1.2 .8:.5 1.0:.2 1.2:0"), an1=".34:6 .5:-24 .57:-26 .67:12 .85:4 1.05:0", af1=".34:6 .5:-34 .57:-36 .67:12 .85:4 1.05:0", an3=".5:16 .67:-14 .85:0", af3=".5:16 .67:-14 .85:0", **feelers(".34:-14 .5:16 .64:26 .7:-24 .86:6 1.05:0"), chest=".67:6 .8:2 1.0:0", lid=".5:0 .6:.3 .67:.8 .78:0")
    # Soffia (l'occhiata): non muove niente. Gli occhi si chiudono, tutti e quattro. Si aprono. Ed e' gia' successo.
    do("soffia", lid=".08:0 .13:1 .33:1 .35:0", **eyes(".12:-.3 .22:-1.3 .33:-1.35 .37:1.6 .56:1.2 .85:0"), **wings(".22:-12 .33:-13 .38:22 .56:16 .85:0"), head=".22:7 .33:8 .37:-6 .56:-4 .8:0", reach=".33:-2 .37:6 .56:4 .8:0", y=".22:-3 .33:-3 .38:3 .56:2 .85:0", rear=".33:2 .38:-5 .56:-4 .85:0", **feelers(".22:-14 .33:-16 .37:26 .46:16 .56:20 .8:0"), an3=".38:-10 .56:-6 .8:0", af3=".38:-10 .56:-6 .8:0")
    # Posa: allunga un braccio, uno solo, e indica un punto per terra. Li'. Le ali si abbassano a guardarlo.
    do("posa", an1=".12:8 .34:-46 .62:-48 .88:4 1.05:0", an2=".34:-8 .62:-8 .85:0", an3=".34:-6 .42:12 .5:-16 .62:-14 .85:0", rear=".34:-9 .62:-10 .9:0", y=".34:-9 .62:-10 .9:0", head=".34:13 .62:14 .88:-3 1.02:0", chest=".34:3 .62:3 .9:0", **wings(".34:-16 .5:-20 .62:-20 .8:12 1.05:0"), **eyes(".34:-.4 .5:.6 .62:.6 .85:0"), **feelers(".34:-8 .5:10 .62:8 .85:0"), lid=".46:0 .5:1 .56:0")
    # Chiama: si solleva, apre le braccia piano, e gli occhi delle ali si spalancano fino a bruciare.
    do("chiama", y=".12:-5 .34:17 .6:21 .86:24 1.05:-3 1.18:0", **dangling(".14:0 .26:1 .92:1 1.02:0"), rear=".34:4 .86:7 1.05:0", head=".12:8 .34:-4 .86:-10 1.05:2 1.2:0", an1=".12:4 .34:22 .86:34 1.05:0", an3=".34:10 .86:14 1.05:0", af1=".12:4 .34:-30 .86:-44 1.05:0", af3=".34:-12 .86:-18 1.05:0", **wings(".12:-18 .28:30 .4:8 .52:26 .64:14 .86:36 1.02:-14 1.18:0"), **eyes(".12:-1.1 .3:.5 .6:1.0 .86:1.7 1.02:.2 1.2:0"), **feelers(".12:-18 .34:16 .86:24 1.05:-6 1.2:0"), lid=".1:0 .14:1 .24:1 .3:0")
    # Incita: un battito d'ali che si sente nel petto. Due. E lei indica avanti.
    do("incita", **wings(".12:20 .22:-44 .36:10 .46:24 .56:-48 .72:10 .9:22 1.1:18 1.38:0", 0.02), **eyes(".12:-.5 .22:.8 .36:-.2 .46:-.5 .56:1.0 .72:.3 .9:1.2 1.1:1.1 1.38:0"), y=".12:-4 .22:6 .38:-2 .46:-4 .56:8 .74:0 .9:2 1.35:0", hn_y=".12:0 .22:3 .32:0 .46:0 .56:5 .7:0", hf_y=".12:0 .22:3 .32:0 .46:0 .56:5 .7:0", hn_g=".14:0 .22:12 .32:0 .48:0 .56:16 .7:0", hf_g=".14:0 .22:12 .32:0 .48:0 .56:16 .7:0", af1=".56:0 .7:6 .88:-78 1.1:-76 1.35:0", af2=".7:0 .88:-6 1.1:-6 1.3:0", af3=".7:10 .9:-8 1.1:-6 1.3:0", head=".12:5 .22:-4 .46:5 .56:-5 .88:-3 1.3:0", chest=".22:-3 .4:2 .56:-3 .75:0", **feelers(".12:8 .22:-14 .4:4 .56:-16 .74:4 .9:16 1.15:10 1.38:0"), lid=".84:0 .88:.35 1.1:.35 1.2:0")
    # Colpito: si piega all'indietro, dritta, come un albero; le ali la avvolgono; e torna su senza che si capisca come.
    do("colpito", 1.05, rear=".07:20 .3:16 .62:0", x=".07:-10 .3:-8 .66:0", y=".07:-2 .3:-3 .6:0", head=".06:-20 .2:-8 .34:-12 .6:0", **wings("^.06:30 .16:-34 .32:-28 .56:8 .75:0"), **eyes("^.06:.8 .16:-1.3 .34:-1.2 .56:.4 .75:0"), an1=".08:-30 .24:-12 .4:-16 .62:0", af1=".08:-34 .24:-14 .4:-18 .62:0", an3=".1:-22 .24:12 .4:0", af3=".1:-22 .24:12 .4:0", **feelers(".07:-34 .2:14 .34:-8 .55:0"), lid=".04:1 .26:1 .34:0", hf_x=".04:0 .1:-12 .5:-12 .62:0", hf_y=".03:0 .06:6 .1:0 .5:0 .56:4 .62:0")
    # Schiva: si chiude nelle ali e scivola indietro, sollevata: per un attimo e' solo una riga scura.
    do("schiva", x="^.1:-14 .28:-15 .5:0", y=".05:-3 .13:11 .28:12 .44:2 .52:0", **dangling(".03:0 .08:1 .38:1 .48:0"), rear=".1:-6 .28:-4 .46:0", **wings("^.09:-26 .28:-20 .4:20 .54:0"), **eyes("^.09:-1.5 .28:-1.5 .38:.7 .54:0"), head=".1:6 .28:4 .44:0", an1=".12:-14 .3:0", af1=".12:-14 .3:0", **feelers(".1:28 .3:10 .48:0"), lid="^.07:.6 .28:.4 .38:0")
    do("balza", y="0:-9 .1:7 .24:17 .36:8 .43:-9 .54:-2 .64:0", **dangling("0:0 .06:0 .1:1 .36:1 .42:0"), rear="0:-4 .12:3 .43:-5 .56:0", head="0:5 .14:-4 .43:7 .56:0", **wings("0:32 .12:-46 .26:4 .36:26 .45:-12 .62:0", 0.02), **eyes("0:-.4 .12:.8 .3:.4 .44:-.4 .6:0"), an1=".14:6 .43:-8 .56:0", af1=".14:6 .43:-8 .56:0", **feelers("0:6 .14:-18 .3:8 .44:-10 .6:0"), lid=".4:0 .44:.8 .52:0")
    # Cade: le ali perdono il fuoco e si chiudono; in ginocchio, le braccia che pendono; e la testa, per ultima, si china.
    do("cade", y=".08:5 .3:-34 .35:-43 .42:-39 .5:-43 1.0:-43", x=".08:-8 .36:-2 .5:2 1.0:2", rear=".08:13 .3:2 .42:-7 .54:-5 .76:-20 1.0:-19", chest=".08:-6 .4:4 .54:3 .78:18 1.0:17", head=".08:-18 .24:4 .4:10 .54:2 .8:30 .9:26 1.0:27", hn_x=".08:0 .32:-44 1.0:-44", hf_x=".1:0 .34:-36 1.0:-36", hn_y=".08:0 .2:12 .32:7 1.0:7", hf_y=".1:0 .22:12 .34:7 1.0:7", hn_g=".08:0 .32:44 1.0:44", hf_g=".1:0 .34:44 1.0:44",
       **wings(".08:44 .22:-10 .34:30 .48:-6 .62:8 .84:-24 1.0:-22", 0.04), **eyes(".08:1.0 .24:-.2 .36:.5 .5:-.3 .6:.1 .86:-1.35 1.0:-1.3"), an1=".08:-26 .3:10 .44:-8 .8:6 1.0:5", af1=".08:-30 .3:10 .44:-8 .8:26 1.0:24", an2=".44:0 .8:-14 1.0:-12", af2=".44:0 .8:-66 1.0:-62", an3=".1:-20 .32:14 .46:-8 .8:-8 1.0:-6", af3=".1:-20 .32:14 .46:-8 .8:-8 1.0:-6", **feelers(".08:-26 .24:14 .38:-12 .54:4 .84:-34 1.0:-30"), lid=".05:1 .16:.1 .34:.6 .46:.2 .7:.4 .86:1 1.0:1")
    # Si rialza: prima si aprono gli occhi delle ali, da soli, dietro la testa china. Poi lei sale, dritta, senza appoggiarsi: tirata dal buio.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.68, 1.08), **eyes(".16:0 .34:1.5 .5:1.4 .58:.7 .66:1.9 .9:1.0 1.15:1.2 1.45:0"), **wings(".16:0 .36:20 .5:14 .62:36 .74:-30 .9:30 1.04:-20 1.25:8 1.45:0"), lid=".6:0 .65:-1 1.08:-1 1.12:0", head=".6:0 .74:-28 .95:-18 1.15:-5 1.35:0", chest=".66:0 .84:-16 1.05:-4 1.25:0", y=".7:0 .92:8 1.06:14 1.16:12 1.32:-3 1.46:0", hn_y=".72:0 .92:14 1.06:13 1.16:11 1.28:0", hf_y=".72:0 .92:18 1.06:17 1.16:14 1.28:0", hn_g=".84:0 1.02:26 1.16:24 1.28:0", hf_g=".84:0 1.02:30 1.16:28 1.28:0", rear=".8:0 1.0:6 1.2:2 1.35:0", **feelers(".3:0 .5:10 .7:30 .9:14 1.15:18 1.4:0"), an3=".8:0 1.0:12 1.2:-8 1.4:0", af3=".8:0 1.0:12 1.22:-8 1.42:0")
    # Stanca: le ali mezze chiuse, la testa bassa, ma in piedi. Impaurita: avvolta nelle ali. Pronta: sollevata, tutti gli occhi aperti.
    do("stanco", 3.4, loop=True, y=wave(1.0, 0.0, 1, -6.0), rear=wave(1.0, 0.1, 1, -6.0), chest=wave(1.5, 0.15, 1, 8.0), head=wave(2.0, 0.2, 1, 15.0), **wings(wave(4.0, 0.1, 1, -20.0)), **eyes("0:-.7 1.2:-1.0 1.6:-1.2 1.9:-.4 2.5:-.6"), an1=-6.0, af1=-6.0, an3=wave(2.0, 0.0, 1), af3=wave(2.0, 0.1, 1), lid="0:.45 1.5:.8 1.9:.9 2.05:.3", **feelers(wave(3.0, 0.1, 1, -24.0)))
    do("teme", 1.0, loop=True, x=lambda p: -7.0 + 0.6 * np.sin(TAU * 15 * p), rear=7.0, y=-4.0, chest=6.0, head=5.0, **wings(lambda p: -20.0 + 1.0 * np.sin(TAU * 13 * p)), **eyes(-1.35), an1=-16.0, an2=-74.0, an3=-10.0, af1=-22.0, af2=-66.0, af3=-10.0, lid="0:.1 .55:.1 .6:1 .7:.1", **feelers(lambda p: 18.0 + 2.0 * np.sin(TAU * 13 * p)))
    do("pronto", 1.4, loop=True, y=wave(2.5, 0.0, 1, 13.0), back=1.0, hn_g=32.0, hf_g=38.0, hf_y=7.0, hf_x=-7.0, hn_x=-5.0, rear=-6.0, head=wave(1.0, 0.1, 1, 6.0), **wings(wave(9.0, 0.05, 1, 16.0)), **eyes(wave(0.25, 0.2, 1, 0.9)), an1=8.0, af1=-8.0, an3=wave(6.0, 0.0, 2, -10.0), af3=wave(6.0, 0.2, 2, -10.0), **feelers(wave(2.0, 0.0, 3, 12.0)), lid=0.3)
    # Contenta: gli occhi delle ali fanno l'occhiolino, uno. Vinto: si alza, e le ali restano spalancate dietro di lei.
    do("esulta", wr1_lungo=".1:0 .18:-.5 .3:-.5 .4:.2 .56:0", wr2_lungo=".1:0 .18:-.4 .3:-.4 .4:.2 .56:0", wl1_lungo=".1:0 .2:.2 .4:.2 .56:0", **wings(".12:6 .22:16 .4:12 .58:0"), y=".1:-3 .22:6 .4:4 .56:0", hn_y=".14:0 .22:3 .4:2 .5:0", hf_y=".14:0 .22:3 .4:2 .5:0", hn_g=".14:0 .22:12 .4:10 .5:0", hf_g=".14:0 .22:14 .4:12 .5:0", head=".1:3 .2:-10 .42:-10 .58:0", **feelers(".1:-8 .22:18 .4:10 .58:0"), lid=".14:0 .2:.5 .4:.5 .5:0")
    do("trionfa", y=".1:-7 .24:14 .4:16 .56:28 .84:28 1.03:0", **dangling(".12:0 .2:1 .9:1 1.0:0"), rear=".1:-4 .3:3 .56:8 .84:7 1.04:0", head=".1:9 .3:4 .56:-12 .84:-12 1.03:0", **wings(".1:36 .22:-52 .36:24 .5:-44 .64:42 .84:36 1.03:0", 0.02), **eyes(".1:-1.2 .24:.4 .38:-.3 .52:.8 .64:1.8 .84:1.6 1.04:0"), an1=".3:4 .56:30 .84:30 1.03:0", af1=".3:4 .56:-42 .84:-42 1.03:0", an3=".56:14 .84:14 1.0:0", af3=".56:-16 .84:-16 1.0:0", **feelers(".1:-14 .24:-20 .38:10 .6:26 .84:22 1.04:0"), lid=".1:.8 .2:.3 .5:.3 .58:0")
    do("sussulta", **eyes("^.05:1.2 .18:-.8 .3:.2 .44:0"), **wings("^.05:26 .18:-16 .32:5 .46:0"), y=".06:4 .2:0", hn_y=".04:0 .07:2 .14:0", hf_y=".04:0 .07:2 .14:0", rear=".06:5 .22:0", head=".06:-11 .2:4 .36:0", **feelers("^.05:26 .18:-10 .34:0"), lid=".08:0 .12:1 .2:0", an3=".07:-14 .2:6 .34:0", af3=".07:-14 .2:6 .34:0")
    # Sono di fuoco: la punta trema sempre; quando cade quasi si ferma.
    for title, clip in made.items():
        n = len(clip["tracks"]["body.y"])
        at = np.arange(n) / RATE
        times = max(round(clip["seconds"] * 2.6), 1) / clip["seconds"]
        live = 1 - 0.8 * np.clip(at / 0.7, 0, 1) if title == "cade" else 1.0
        for bone, shift in (("wr2", 0.0), ("wl2", 2.0)):
            clip["tracks"][f"{bone}.largo"] = 0.06 * live * np.sin(TAU * times * at + shift)
            clip["tracks"][f"{bone}.giro"] = clip["tracks"][f"{bone}.giro"] + 1.6 * live * np.sin(TAU * times * at + shift + 1.0)
    made["corre"]["stride"], made["galoppa"]["stride"] = 230.0, 380.0
    return made
