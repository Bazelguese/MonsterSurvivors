"""Megattera, stadio 1: la balenottera brontolona. E' tonda, e si comporta da tonda: dondola come una boa, attacca di pancia, se la colpiscono
oscilla finche' non torna dritta. Tutto le parte dalla gola, che si riempie; i riccioli delle pinne si sciolgono quando spinge o picchia e
si richiudono piano, dopo. Schiva gonfiandosi e salendo come un palloncino. Quando sviene resta a pancia in su."""

import numpy as np

import rig_whale
import rig_whale_water
from rig_four import act, book, follow, rise
from rig_moves import wave
from rig_whale import add, times

NEAR = {"fin2": -8, "fin3": -24, "fin4": -34, "fin5": -40, "fin6": -40, "fin7": -30}
FAR = {"far2": 24, "far3": 34, "far4": 40, "far5": 38}
TAIL = {"tail1": 0.28, "tail2": 0.36, "tail3": 0.36}
FLUKES = {"fl1": 8.0, "fr1": -8.0, "fl2": 34.0, "fr2": -34.0}
SIZES = {"spout": rig_whale_water.SIZE, "crown": rig_whale_water.SIZE, "splash": rig_whale_water.SIZE}


def curls(near=0.0, far=None, lag=0.03):
    """I riccioli: 0 = arrotolati come nel disegno, 1 = la pinna distesa, sotto zero piu' stretti."""
    return add(follow(NEAR, near, lag), follow(FAR, near if far is None else far, lag))


def tail(how, lag=0.05, open_=0.0):
    """La coda, un pezzo dopo l'altro (gradi in tutto, + = in su); open_ = quanto si aprono i due riccioli."""
    return add(follow(TAIL, how, lag), follow(FLUKES, open_, 0.0))


def gulp(how):
    """La gola a pieghe: si allarga in giu' e in largo."""
    return {"gula_lungo": times(how, 0.9), "gula_largo": times(how, 0.72)}


def fat(how):
    """Tutto il corpo si gonfia o si schiaccia (+ = piu' alto e piu' largo)."""
    return {f"{b}_{w}": times(how, k * m) for b, k in (("body", 1.0), ("head", 0.8), ("tail1", 0.6)) for w, m in (("lungo", 1.0), ("largo", 1.4))}


def flat(how):
    """Schiacciata: piu' bassa e piu' larga."""
    return {f"{b}_{w}": times(how, k * m) for b, k in (("body", 1.0), ("head", 0.9), ("tail1", 0.6)) for w, m in (("lungo", -1.0), ("largo", 0.1))}


def water_of(to):
    return rig_whale_water.Water(to, 2.0, ((134, 198, 214), (76, 136, 190), (46, 92, 146)), (14, 32, 66), (192, 220, 232))


def paint_spout(part, to):
    """Lo zampillo: esce stretto dallo sfiatatoio, in alto si apre a fontana, e ricade davanti a punta. Il perno e' lo sfiatatoio."""
    w = water_of(to)
    w.ribbon([(2, 6), (4, -52), (14, -98), (38, -114), (57, -96), (60, -66)], [16, 20, 26, 24, 15, 0], foam=(0.1, 0.34), side=1)
    return w.ribbon([(0, 8), (-1, -48), (-10, -100), (-40, -132), (-80, -128), (-106, -94), (-114, -44)], [18, 24, 36, 44, 42, 28, 0], foam=(0.1, 0.36), side=-1).done(part)


def paint_crown(part, to):
    """Il tonfo: due ondate che si aprono dai lati e si arricciano in fuori; sotto, schiuma. Il perno e' a terra."""
    w = water_of(to)
    for way in (1, -1):
        road = [(way * -6, -4), (way * 46, -10), (way * 88, -34), (way * 106, -78)]
        curl = rig_whale_water.hook(way * 106, -78, 74 if way == 1 else 106, 21, 1.0, -way, 0.25)
        w.ribbon(road + curl, [6, 30, 44, 36, 30, 26, 22, 19, 16, 13, 11, 9, 7], foam=(0.08, 0.36), side=way, below=0)
    return w.boil(-122, 122, 5, 14).done(part)


def paint_splash(part, to):
    """La panciata: uno schizzo solo, a ventaglio, che le schizza su davanti; ogni getto si piega in avanti e ricade a punta. Sotto, schiuma.
    Il perno e' a terra, dove batte."""
    w = water_of(to)
    w.ribbon([(4, -4), (12, -50), (26, -92), (48, -104), (60, -78)], [30, 26, 26, 17, 0], foam=(0.1, 0.4), side=1, wave=12.0, below=0)
    w.ribbon([(0, -4), (2, -66), (-4, -128), (-22, -166), (-48, -162), (-58, -128)], [36, 32, 37, 32, 21, 0], foam=(0.04, 0.42), side=-1, wave=14.0, below=0)
    w.ribbon([(-4, -4), (-14, -46), (-30, -80), (-52, -92), (-70, -76), (-74, -44)], [40, 34, 34, 28, 18, 0], foam=(0.04, 0.42), side=-1, wave=13.0, below=0)
    return w.boil(-62, 48, 4, 13).done(part)


def clips(r, bones, spots):
    made, write = book(r)
    water = rig_whale.Water(bones, SIZES)

    def do(title, s=None, loop=False, more=(), **how):
        write(title, s, loop, **add(how, *more))

    # Fermo: dondola come una boa, la gola respira. A meta' brontola: si riempie, stringe l'occhio, trema un attimo e lascia andare.
    do("fermo", 4.6, loop=True, y=wave(3.0, 0.1, 2), roll=wave(4.0, 0.0), head=[wave(2.5, 0.2), "0:0 2.0:0 2.5:7 3.0:6 3.3:-6 3.8:0 4.6:0", "2.5~3.0:0:1.2:.05"], fin1=wave(7.0, 0.15), far1=wave(-6.0, 0.3),
       jaw="0:0 3.05:0 3.2:9 3.45:5 3.8:0 4.6:0", lid="0:0 .9:0 .98:1 1.1:0 2.3:0 2.6:.55 3.0:.6 3.3:.2 3.7:0 4.6:0", more=[curls(wave(0.14, 0.2, 1, 0.04), wave(0.16, 0.5, 1, 0.06), 0.06), tail(wave(26.0, 0.25), 0.1, wave(0.25, 0.6)), gulp([wave(0.07, 0.35, 2, 0.02), "0:0 2.0:0 2.6:.36 3.05:.4 3.3:-.08 3.7:0 4.6:0"])])
    # Cammina: rema con le pinne a turno. Indietro la pinna e' distesa e spinge, in avanti torna arrotolata. Il muso va su e giu'.
    do("cammina", 1.7, loop=True, y=wave(4.0, 0.15), roll=wave(6.0, 0.0), head=wave(-5.0, 0.12), fin1=wave(27.0, 0.0, 1, -4.0), far1=wave(-24.0, 0.05, 1, -6.0), more=[curls(wave(0.36, 0.78, 1, 0.3), wave(0.4, 0.3, 1, 0.34), 0.05), tail(wave(38.0, 0.3), 0.1, wave(0.3, 0.7)), gulp(wave(0.1, 0.4))])
    # Corre: due bracciate insieme e un colpo di coda; il corpo tondo va avanti a spinte.
    do("corre", 0.95, loop=True, x=wave(6.0, 0.1), y=wave(7.0, 0.2), roll=wave(8.0, 0.0, 1, 5.0), head=wave(-7.0, 0.14, 1, -2.0), fin1=wave(36.0, 0.0, 1, 6.0), far1=wave(-30.0, 0.52, 1, 0.0), lid=0.25, more=[curls(wave(0.42, 0.8, 1, 0.36), wave(0.42, 0.8, 1, 0.36), 0.03), tail(wave(54.0, 0.32), 0.06, wave(0.4, 0.7)), gulp(wave(0.12, 0.5)), flat(wave(0.05, 0.1))])
    # Galoppa: pinne schiacciate sui fianchi, un siluro panciuto che salta fuori e rientra; spinge solo la coda.
    do("galoppa", 0.62, loop=True, x=wave(4.0, 0.0, 1), y=wave(10.0, 0.22), roll=wave(12.0, 0.0, 1, 5.0), head=wave(-9.0, 0.15, 1, -3.0), fin1=wave(7.0, 0.3, 1, 34.0), far1=wave(6.0, 0.3, 1, 38.0), lid=0.35, jaw=wave(3.0, 0.2, 1, 3.0), more=[curls(wave(0.12, 0.4, 1, 0.5), wave(0.12, 0.4, 1, 0.3), 0.02), tail(wave(66.0, 0.34), 0.04, wave(0.4, 0.75, 1, 0.2)), gulp(wave(0.08, 0.5, 1, -0.05))])
    # Morde, cioe' panciata: si tira su e indietro a gola piena con le pinne spalancate, poi si butta addosso di pancia e le chiude ad abbraccio; rimbalza.
    do("morde", x=".12:5 .3:-34 .36:-36 .46:58 .54:54 .74:14 .9:-7 1.08:0", y=".12:-4 .3:18 .36:20 .46:8 .56:10 .74:0 .9:4 1.08:0", roll=".12:7 .3:-20 .36:-22 .46:-38 .56:-32 .74:12 .9:-8 1.06:0", head=".12:5 .3:14 .36:16 .46:-14 .58:-8 .76:9 .94:-3 1.08:0",
       fin1=".12:-8 .3:64 .37:68 .46:-60 .56:-52 .76:14 .94:-6 1.1:0", far1=".12:6 .3:-52 .37:-56 .47:30 .56:22 .76:-8 1.0:0", lid=".2:0 .3:.4 .44:.4 .48:.8 .6:.5 .8:0", jaw=".3:0 .46:9 .6:4 .8:0",
       more=[curls(".12:-.1 .3:.8 .37:.85 .47:.95 .58:.7 .8:-.12 1.0:0", lag=0.014), tail(".12:-14 .32:52 .38:56 .5:-62 .62:-30 .8:26 .98:-8 1.12:0", 0.02, ".4:0 .5:.8 .8:0"), gulp(".1:0 .3:.62 .36:.66 .455:.5 .49:-.06 .58:.2 .7:.02 .85:0"), flat(".44:0 .49:-.1 .6:.05 .75:0")])
    # Piomba: si acquatta, salta fuori come da un'onda, si rovescia tutta all'indietro e viene giu' piatta di pancia: due ondate le si aprono ai lati.
    do("piomba", y=".14:-9 .3:34 .46:88 .54:86 .68:-4 .8:-6 .92:9 1.06:-2 1.18:0", x=".14:-6 .3:2 .5:8 .68:20 .9:14 1.18:0", roll="0:0 .14:12 .3:-54 .44:-178 .58:-318 .66:-362 .8:-360 .92:-368 1.06:-357 1.2:-360 1.4:-360", head=".14:8 .3:-16 .46:-8 .6:6 .68:8 .78:-8 .94:5 1.1:0",
       fin1=".14:-18 .3:46 .5:58 .64:46 .69:-6 .76:30 .92:-10 1.1:0", far1=".14:14 .3:-30 .5:-46 .64:-34 .69:8 .78:-16 1.0:0", lid=".58:0 .67:.9 .8:.8 .95:0", more=[curls(".14:-.15 .3:.6 .5:.75 .7:1 .84:.7 1.05:-.08 1.25:0", lag=0.012), tail(".14:-24 .28:50 .46:-30 .6:40 .69:58 .78:-28 .95:20 1.15:0", 0.02, ".2:.6 .5:.3 .69:1 .95:0"), gulp(".14:.3 .3:.1 .6:.24 .69:-.12 .8:.2 1.0:0"), flat(".6:0 .64:-.06 .7:.2 .8:.02 .92:-.05 1.1:0")])
    # Soffia: beve aria finche' e' una palla, la trattiene con l'occhio strizzato, e la spara tutta dallo sfiatatoio: il contraccolpo la schiaccia in basso.
    do("soffia", x=".12:-4 .26:-9 .33:-9 .4:4 .6:3 1.0:0", y=".12:3 .26:13 .33:14 .38:-10 .5:-7 .66:2 .85:3 1.1:0", roll=".12:-5 .26:-11 .33:-12 .38:9 .54:6 .75:-4 1.0:0", head=[".12:-4 .26:9 .33:11 .38:6 .56:3 .78:-3 1.0:0", ".24~.33:0:1.8:.025"], fin1=".12:8 .26:38 .33:40 .39:-28 .56:-18 .8:6 1.0:0", far1=".26:-30 .33:-32 .39:20 .6:8 .9:0",
       lid=".12:0 .22:.8 .34:.9 .4:.35 .62:.3 .8:0", jaw=".04:0 .1:12 .2:3 .26:0", more=[curls(".26:-.2 .33:-.25 .4:.8 .56:.6 .85:0", lag=0.012), tail(".12:10 .3:-32 .39:44 .56:22 .8:-10 1.05:0", 0.02, ".33:-.3 .4:.7 .7:0"), gulp(".08:.1 .24:.7 .33:.76 .385:-.14 .5:-.08 .75:.05 1.0:0"), fat(".08:0 .25:.12 .33:.135 .385:-.05 .5:-.02 .7:0")])
    # Posa: allunga la pinna davanti a se', la stende per terra, ci pensa su con una smorfia e la ritira arrotolandola.
    do("posa", x=".14:-4 .34:12 .5:13 .75:2 1.0:0", y=".14:5 .34:-4 .5:-5 .75:2 1.0:0", roll=".14:-6 .34:12 .5:14 .72:3 .9:-2 1.05:0", head=".14:-3 .34:6 .5:9 .75:0 1.0:0", fin1=".14:18 .34:-62 .5:-64 .7:-30 .9:6 1.08:0", far1=".34:14 .5:16 .8:0", lid=".28:0 .38:.45 .54:.45 .68:0",
       more=[curls(".14:-.2 .3:.4 .38:1 .5:1 .72:.2 .88:-.15 1.05:0", ".14:-.1 .5:.1 .9:0", 0.02), tail(".16:-10 .38:32 .54:36 .76:6 .95:-8 1.1:0", 0.03, ".4:.5 .8:0"), gulp(".2:.1 .5:.3 .66:-.05 .85:0")])
    # Chiama: butta su il muso, spalanca la bocca coi fanoni e fa un verso piu' grosso di lei; la coda batte il tempo per terra.
    do("chiama", x=".16:-4 .34:5 .86:3 1.1:0", y=".16:-6 .32:10 .86:8 1.02:-2 1.2:0", roll=".16:9 .32:-17 .5:-14 .66:-19 .86:-16 1.02:4 1.2:0", head=[".16:12 .32:-14 .86:-15 1.02:5 1.2:0", ".34~.86:0:1.6:.03"], jaw=[".2:0 .32:30 .5:25 .62:32 .8:27 .96:0 1.04:3 1.14:0", ".34~.84:0:1.5:.03"],
       fin1=".16:-10 .32:34 .5:26 .66:36 .86:28 1.05:-6 1.2:0", far1=".16:-10 .32:24 .5:14 .66:26 .86:18 1.05:-6 1.2:0", lid=".14:.3 .28:.7 .84:.7 .98:0", more=[curls(".16:-.2 .34:.5 .5:.3 .66:.56 .86:.36 1.08:-.08 1.25:0", lag=0.02), tail(".16:20 .28:-34 .42:30 .54:-36 .68:30 .8:-34 .96:12 1.15:0", 0.02, ".3:.5 .8:.5 1.0:0"), gulp([".16:.42 .3:.12 .86:.2 1.0:-.05 1.15:0", ".32~.84:0:.06:.035"])])
    # Incita: si pianta col muso basso, alza la coda dietro come un ventaglio e la batte giu' due volte: avanti, muoversi!
    do("incita", x=".1:-3 .22:4 .4:2 .56:8 .8:4 1.1:0", y=".1:3 .22:6 .4:3 .55:9 .8:3 1.1:-1 1.4:0", roll=".1:-6 .22:20 .38:-7 .55:26 .74:-10 .95:4 1.2:-2 1.4:0", head=".1:4 .22:-14 .38:5 .55:-18 .74:6 .95:-3 1.2:0", fin1=".1:10 .22:-24 .4:12 .56:-32 .8:8 1.1:0", far1=".1:-8 .22:18 .4:-10 .56:24 .8:-6 1.1:0", lid=".5:0 .56:.4 .8:.3 1.0:0",
       more=[curls(".1:-.1 .24:.4 .4:0 .58:.6 .85:0", lag=0.02), tail(".08:-10 .2:44 .33:-52 .5:56 .67:-60 .84:16 1.05:-8 1.3:0", 0.022, ".1:0 .2:.9 .33:-.1 .5:1 .67:0 1.0:0"), gulp(".22:.16 .36:-.05 .55:.24 .72:-.06 .95:0")])
    # Colpita: rotola indietro come una boa presa a calci e oscilla, sempre meno, finche' torna dritta. I riccioli le saltano aperti.
    do("colpito", 0.95, x=".05:-10 .14:-36 .3:-30 .5:-12 .72:-2 .9:0", y=".05:5 .14:17 .3:4 .46:-3 .6:3 .8:0", roll=".05:-14 .14:-50 .3:20 .46:-16 .62:9 .78:-4 .9:0", head=".04:14 .1:22 .24:-14 .4:12 .56:-7 .74:0", fin1=".05:20 .15:-56 .3:36 .46:-14 .64:6 .82:0", far1=".05:-16 .15:44 .3:-28 .5:10 .7:0", jaw=".05:22 .16:16 .28:0 .5:0",
       lid=".03:1 .28:1 .42:.5 .56:.5 .7:0", more=[curls(".05:.5 .13:1 .26:.6 .42:-.2 .6:.1 .85:0", lag=0.008), tail(".05:-26 .16:58 .32:-46 .48:28 .64:-14 .82:0", 0.014, ".06:1 .3:.5 .55:0"), gulp(".05:-.2 .14:.3 .26:-.12 .42:.14 .6:0"), flat(".04:-.12 .1:.06 .24:.05 .4:0")])
    # Schiva: si gonfia di colpo e sale all'indietro come un palloncino, poi sfiata e torna giu'.
    do("schiva", x=".06:4 .18:-16 .32:-20 .46:-6 .55:0", y=".06:-7 .19:42 .3:44 .44:6 .5:-3 .55:0", roll=".06:7 .18:-15 .3:-19 .44:5 .55:0", head=".06:5 .18:10 .3:12 .44:-4 .55:0", fin1=".06:-10 .18:54 .3:46 .45:-8 .55:0", far1=".06:8 .18:-44 .3:-38 .45:6 .55:0", lid=".08:0 .16:.6 .3:.6 .4:0",
       more=[curls(".06:-.1 .18:.7 .3:.45 .46:0", lag=0.008), tail(".06:12 .19:-52 .32:-34 .45:18 .55:0", 0.012, ".18:.6 .4:0"), gulp(".06:.1 .17:.72 .3:.66 .4:-.1 .5:0"), fat(".06:-.03 .17:.13 .3:.12 .4:-.02 .5:0")])
    # Balza indietro: una sola gran bracciata al contrario, a pinne distese; si posa sulla pancia e si schiaccia un po'.
    do("balza", x="0:6 .1:10 .26:-12 .42:-6 .56:2 .7:0", y="0:-3 .1:-6 .24:26 .42:-4 .54:5 .7:0", roll="0:4 .1:12 .24:-24 .42:-8 .54:5 .7:0", head="0:2 .1:7 .26:9 .42:-9 .56:3 .7:0", fin1="0:20 .1:44 .24:-70 .4:-44 .54:8 .7:0", far1="0:-14 .1:-34 .24:46 .4:26 .56:-4 .7:0", more=[curls("0:0 .1:.5 .22:1 .4:.5 .56:-.1 .7:0", lag=0.01), tail("0:0 .1:-26 .26:46 .43:-34 .56:12 .7:0", 0.014, ".12:0 .43:.6 .65:0"), gulp(".1:.1 .3:.2 .43:-.1 .52:.2 .66:0"), flat(".38:0 .43:.13 .54:-.04 .66:0")])
    # Cade: un ultimo sbuffo, si rovescia a pancia in su e va giu' di schiena; rimbalza una volta sola. Le pinne le cascano ai lati e i riccioli si sciolgono.
    do("cade", x=".12:-4 .4:-10 1.0:-12", y=".1:10 .24:26 .4:10 .5:0 .6:9 .7:0 1.0:0", roll=".1:14 .24:-60 .42:-172 .5:-186 .6:-172 .7:-181 .8:-178 1.0:-179", head=".1:8 .24:-18 .42:10 .5:-8 .6:4 .72:-3 1.0:-2", jaw=".08:16 .2:10 .42:0 .5:7 .62:2 .8:3 1.0:3", fin1=".1:-20 .26:50 .42:78 .52:48 .62:80 .74:62 .86:68 1.0:66", far1=".1:14 .26:-30 .42:-50 .52:-30 .64:-66 .78:-58 1.0:-60", lid=".08:.6 .2:.4 .34:1 1.0:1",
       more=[curls(".1:-.2 .26:.6 .44:.3 .54:.8 .7:.42 .84:.5 1.0:.5", ".1:-.2 .3:.6 .54:.9 .75:.6 1.0:.62", 0.014), tail(".1:20 .26:-40 .42:-20 .52:-88 .62:-60 .74:-84 1.0:-82", 0.012, ".2:.4 .52:1.1 1.0:.9"), gulp(".1:.5 .22:.1 .42:-.08 .52:-.24 .62:-.08 .76:-.2 1.0:-.2"), flat(".44:0 .51:.12 .6:-.04 .7:.05 .8:.02 1.0:.03")])
    # Si rialza: dondola sulla schiena due volte per prendere la spinta, si gira e scrolla la testa, offesa.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.44, 0.8), roll=".12:16 .26:-14 .4:22 .5:0 .84:10 .98:-6 1.12:0", y=".5:4 .66:18 .84:-4 1.0:3 1.15:0", **add({"head": ".12:-6 .26:8 .4:-10 .6:12 .84:-10 .94:9 1.04:-7 1.14:0", "fin1": ".2:-14 .36:12 .6:-30 .8:14 1.0:0", "far1": ".2:10 .4:-10 .62:20 .86:0"},
        curls(".3:0 .7:.4 .9:-.2 1.1:0"), tail(".14:-14 .28:18 .42:-22 .62:30 .84:-16 1.05:0", 0.03), gulp(".5:0 .74:.34 .88:-.1 1.05:0")))
    made["si_rialza"]["tracks"]["lid_near.lungo"] = rig_whale.curve(1.25, "0:1 .4:1 .5:.5 .6:.9 .74:.4 .9:.5 1.05:0 1.25:0")
    made["si_rialza"]["tracks"]["lid_far.lungo"] = made["si_rialza"]["tracks"]["lid_near.lungo"]
    # Stanca: mezza affondata, muso giu', le pinne sciolte che strisciano; tira su un sospirone e lo perde tutto.
    do("stanco", 3.8, loop=True, y="0:-5 1.6:3 2.1:4 2.7:-7 3.8:-5", roll="0:11 1.6:3 2.1:2 2.7:14 3.8:11", head="0:12 1.6:0 2.1:-3 2.7:17 3.8:12", jaw="0:3 1.0:4 1.7:10 2.1:0 2.4:12 3.0:5 3.8:3", fin1="0:-12 1.7:8 2.2:10 2.8:-18 3.8:-12", far1="0:10 1.7:-6 2.2:-8 2.8:14 3.8:10", lid="0:.7 1.5:.45 2.0:.35 2.5:1 3.0:1 3.3:.7 3.8:.7",
       more=[curls("0:.62 1.8:.3 2.3:.26 3.0:.72 3.8:.62", lag=0.05), tail("0:-46 1.7:-14 2.2:-12 2.9:-58 3.8:-46", 0.08, "0:.7 2.0:.4 3.0:.9 3.8:.7"), gulp("0:-.16 1.0:-.1 2.0:.42 2.2:.42 2.7:-.24 3.8:-.16")])
    # Impaurita: si raggomitola e si tira la pinna arrotolata davanti al muso; dietro il ricciolo trema tutta, un occhio che sbircia.
    do("teme", 1.4, loop=True, x=lambda p: -14.0 + 1.0 * np.sin(2 * np.pi * 18 * p), y=wave(2.0, 0.0, 1, 2.0), roll=lambda p: 9.0 + 2.0 * np.sin(2 * np.pi * p) + 0.8 * np.sin(2 * np.pi * 18 * p + 1), head=wave(2.0, 0.2, 1, 10.0), fin1=wave(2.5, 0.0, 6, -112.0), far1=wave(3.0, 0.2, 6, 26.0), lid="0:.5 .5:.5 .58:1 .68:1 .76:.2 1.1:.2 1.2:.5 1.4:.5",
       more=[curls(wave(0.03, 0.0, 6, -0.12), wave(0.03, 0.0, 6, -0.15)), tail(wave(6.0, 0.0, 3, -58.0), 0.03, -0.3), gulp(wave(0.04, 0.0, 6, -0.1)), fat(-0.03)])
    # Pronta: gola piena, muso alto, si dondola da un fianco all'altro e tira ganci all'aria coi riccioli.
    do("pronto", 1.3, loop=True, x=wave(5.0, 0.1), y=wave(4.0, 0.0, 2, 3.0), roll=wave(6.0, 0.0, 1, -9.0), head=wave(4.0, 0.2, 1, 8.0), fin1=wave(26.0, 0.0, 1, -18.0), far1=wave(-24.0, 0.5, 1, 8.0), lid=0.4, more=[curls(wave(0.3, 0.75, 1, 0.12), wave(0.3, 0.25, 1, 0.12)), tail(wave(30.0, 0.3, 1, 14.0), 0.05, wave(0.3, 0.5)), gulp(wave(0.12, 0.0, 2, 0.32))])
    # Esulta: un rimbalzo tutto di pancia, con le due pinne in alto distese.
    do("esulta", y=".1:-9 .26:30 .34:28 .5:-5 .62:0", roll=".1:8 .26:-20 .38:-6 .5:6 .63:0", head=".1:8 .26:-10 .42:8 .6:0", fin1=".1:-16 .24:96 .36:84 .52:-8 .64:0", far1=".1:12 .24:-60 .36:-52 .52:6 .64:0", jaw=".12:0 .24:20 .38:14 .5:0", lid=".12:0 .2:.8 .42:.8 .54:0", more=[curls(".1:-.2 .22:.9 .36:.7 .54:-.1 .64:0", lag=0.01), tail(".1:-22 .25:44 .38:-20 .52:14 .64:0", 0.014, ".24:1 .5:0"), gulp(".1:.3 .22:.1 .48:.3 .62:0"), flat(".08:.1 .2:-.07 .4:-.03 .5:.12 .62:0")])
    # Trionfa: si riempie, si drizza e spara in aria il suo zampillo; ci sta sotto a dondolare, soddisfatta.
    do("trionfa", y=".14:-8 .34:20 .7:18 .9:-3 1.1:0", x=".14:-3 .34:3 .9:0", roll=".14:10 .32:-30 .46:-20 .6:-32 .74:-22 .92:5 1.1:0", head=".14:9 .32:-8 .46:2 .6:-10 .76:0 .92:6 1.1:0", fin1=".14:-20 .32:62 .46:44 .6:66 .76:40 .94:-6 1.1:0", far1=".14:14 .32:-44 .46:-30 .6:-46 .76:-28 .94:4 1.1:0", jaw=".24:0 .34:16 .5:8 .62:17 .78:0", lid=".22:0 .3:.9 .76:.9 .9:0",
       more=[curls(".14:-.25 .32:.8 .46:.5 .6:.85 .78:.3 .96:-.1 1.1:0", lag=0.015), tail(".14:-24 .32:46 .46:4 .6:46 .78:0 .95:-12 1.1:0", 0.02, ".3:1 .7:.8 .95:0"), gulp(".14:.6 .22:.62 .32:0 .6:.15 .8:.1 1.0:0"), fat(".14:.08 .22:.09 .3:-.02 .6:0")])
    # Sussulta: i riccioli le scattano aperti come fischietti da festa, e lei fa un saltino.
    do("sussulta", x=".06:-8 .2:-5 .45:0", y=".06:14 .14:10 .28:-3 .42:0", roll=".06:-13 .2:6 .34:-2 .45:0", head=".05:-8 .12:8 .28:-3 .42:0", fin1=".06:26 .2:6 .4:0", far1=".06:-22 .2:-5 .4:0", more=[curls(".03:0 .08:1 .18:.6 .4:0", lag=0.004), tail(".07:36 .2:-16 .38:0", 0.008, ".04:0 .08:1.1 .3:0"), gulp(".05:.3 .2:-.05 .36:0")], lid=".05:0 .1:.7 .16:0 .4:0")

    rig_whale.hovering(made, 9.0)
    rig_whale.ground(made, spots, lying=4.0, leave=0.08, up=0.3)
    # Lo zampillo: spunta dallo sfiatatoio, cresce ad arco, poi si stacca e ricade davanti.
    hole = ("head", (64, 113))
    water.show(made["soffia"], "spout", 0.335, 0.8, "0:0 1.1:0", "0:4 1.1:4", "0:.2 .335:.3 .42:1.0 .56:.98 .8:.9", tall=".335:0 .39:.22 .46:0 .6:-.06 .8:-.62", turn=".33:-12 .42:0 .56:4 .8:14", stuck=hole)
    water.show(made["trionfa"], "spout", 0.3, 0.72, "0:0 1.1:0", "0:4 1.1:4", "0:.2 .3:.3 .4:.76 .72:.72", tall=".3:0 .37:.2 .46:0 .58:-.04 .72:-.46", turn=".3:-30 .46:-18 .72:-10", stuck=hole)
    water.show(made["piomba"], "crown", 0.655, 1.0, "0:104 1.4:104", "0:247.5 1.4:247.5", ".655:.4 .74:.96 .84:1.0 1.0:.98", tall=".655:-.2 .74:.12 .84:-.06 1.0:-.66")
    # La panciata: lo schizzo parte da dove batte la pancia, e resta li' mentre lei rimbalza indietro.
    water.show(made["morde"], "splash", 0.45, 0.8, "0:-2 1.1:-2", "0:247 1.1:247", ".45:.5 .5:.8 .6:.96 .8:1.0", tall=".45:-.1 .54:.08 .64:0 .8:-.5")
    water.rest(made)
    made["teme"]["slow"] = (0.75, ["fl1", "fl2", "fr1", "fr2", "tail1", "tail2", "tail3", "lid_near", "lid_far"] + [f"fin{k}" for k in range(1, 8)] + [f"far{k}" for k in range(1, 6)])     # pinne e coda sono lunghe: si raccolgono, non scattano
    for title, pixels in (("cammina", 60.0), ("corre", 210.0), ("galoppa", 600.0)):
        made[title]["stride"] = pixels
    return made
