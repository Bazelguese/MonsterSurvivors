"""Megattera, stadio 2: la danzatrice delle correnti. Sottile e verticale, si muove come un'alga nella corrente: ogni gesto nasce nel petto e
corre fino alla coda, un attimo dopo. Attacca girando su se stessa e chiude con lo schiaffo della pinna; disegna un cerchio col corpo e ne fa
un anello d'acqua; canta a muso alto, con la gola che vibra a onde. Quando sviene plana come una foglia e si spiaggia tutta distesa."""

import numpy as np

import rig_whale
import rig_whale_water
from rig_four import book, follow, rise
from rig_moves import wave
from rig_whale import add, times

NEAR = {"fin2": -8, "fin3": -34, "fin4": -48, "fin5": -52, "fin6": -36}
FAR = {"far2": 8, "far3": 34, "far4": 48, "far5": 52, "far6": 36}
TAIL = {"tail1": 0.34, "tail2": 0.36, "tail3": 0.3}
SIZES = {"slash": rig_whale_water.SIZE, "ring": rig_whale_water.SIZE}


def curls(near=0.0, far=None, lag=0.03):
    """I riccioli d'acqua: 0 = come nel disegno, 1 = la pinna distesa, sotto zero piu' stretti."""
    return add(follow(NEAR, near, lag), follow(FAR, near if far is None else far, lag))


def tail(how, lag=0.06):
    """La coda, un pezzo dopo l'altro (gradi in tutto): + = si distende, sotto zero = si arrotola davanti."""
    return follow(TAIL, how, lag)


def arms(near, far=None, lag=0.03):
    """Le due pinne grandi: + = in su, tutt'e due."""
    return add(follow({"fin1": 0.62, "fin2": 0.38}, near, lag), follow({"far1": -0.62, "far2": -0.38}, near if far is None else far, lag))


def tips(near, far=None):
    """Le pinne piccole e la coda aperta: + = si allargano."""
    far = near if far is None else far
    return add({"pec1": times(near, 1.0), "pec2": times(far, -1.0)}, {"fluke1": times(near, 0.5), "fluke2": times(near, -0.7)})


def gulp(one, two=None):
    """La gola: prima si gonfia in alto (one), poi in basso (two)."""
    two = one if two is None else two
    return {"gula1_largo": times(one, 1.0), "gula1_lungo": times(one, 0.5), "gula2_largo": times(two, 1.0), "gula2_lungo": times(two, 0.35)}


def water_of(to):
    return rig_whale_water.Water(to, 5 / 3, ((99, 230, 250), (72, 154, 228), (46, 104, 192)), (16, 36, 86), (196, 224, 246))


def paint_slash(part, to):
    """Lo schiaffo d'acqua: una falce sola, a punta dove comincia, che s'ingrossa e si chiude in un ricciolo. Il perno e' la spalla."""
    road = rig_whale_water.arc(124, 86, 200, 7)
    curl = rig_whale_water.hook(*road[-1], -84, 30, 1.2, 1, 0.12)
    return water_of(to).ribbon(road + curl, [0, 14, 28, 41, 50, 54, 50, 44, 37, 31, 26, 21, 17, 13, 10, 7], foam=(0.2, 0.38), side=-1).done(part)


def paint_ring(part, to):
    """L'anello di corrente visto di tre quarti: due onde che si rincorrono, ognuna a punta sulla coda dell'altra. Davanti e' piu' grosso."""
    w = water_of(to)
    oval = lambda a, b, n=9: [(40 * np.cos(np.radians(v)), -66 * np.sin(np.radians(v))) for v in np.linspace(a, b, n)]
    w.ribbon(oval(196, 390), [2, 9, 14, 17, 18, 18, 17, 14, 11], foam=(0.1, 0.24), side=-1)
    return w.ribbon(oval(18, 226), [0, 12, 21, 28, 32, 33, 30, 23, 12], foam=(0.22, 0.4), side=-1).done(part)


def clips(r, bones, spots):
    made, write = book(r)
    water = rig_whale.Water(bones, SIZES)

    def do(title, s=None, loop=False, more=(), **how):
        write(title, s, loop, **add(how, *more))

    # Ferma: un'alga nella corrente. L'onda parte dal petto e scende alla coda; le pinne la prendono una dopo l'altra.
    do("fermo", 5.2, loop=True, x=wave(3.0, 0.0), y=wave(4.0, 0.2), roll=wave(3.0, 0.05), neck=wave(3.0, 0.15), head=wave(4.0, 0.3), crest1=wave(4.0, 0.45), crest2=wave(9.0, 0.55), lid="0:0 2.1:0 2.22:1 2.36:1 2.6:0 5.2:0",
       more=[arms(wave(11.0, 0.1), wave(11.0, 0.45), 0.2), curls(wave(0.13, 0.3, 1, 0.04), wave(0.13, 0.7, 1, 0.04), 0.12), tail(wave(20.0, 0.3), 0.25), tips(wave(8.0, 0.5), wave(8.0, 0.8)), gulp(wave(0.09, 0.35, 1, 0.03), wave(0.09, 0.5, 1, 0.03))])
    # Cammina: scivola ritta; una pinna accarezza l'aria in avanti mentre l'altra la spinge indietro, il collo le segue.
    do("cammina", 2.0, loop=True, x=wave(3.0, 0.1), y=wave(5.0, 0.1, 2), roll=wave(6.0, 0.0, 1, 5.0), neck=wave(6.0, 0.2, 1, -2.0), head=wave(7.0, 0.35, 1, -3.0), crest2=wave(12.0, 0.6),
       more=[arms(wave(27.0, 0.0, 1, -4.0), wave(27.0, 0.5, 1, -8.0), 0.08), curls(wave(0.26, 0.75, 1, 0.16), wave(0.26, 0.25, 1, 0.16), 0.05), tail(wave(34.0, 0.4, 1, 8.0), 0.12), tips(wave(14.0, 0.5), wave(14.0, 0.0)), gulp(wave(0.1, 0.3), wave(0.1, 0.45))])
    # Corre: si inclina in avanti e la corrente la porta; il corpo frusta come una bandiera, le pinne restano indietro.
    do("corre", 1.05, loop=True, x=wave(5.0, 0.1), y=wave(8.0, 0.15), roll=wave(9.0, 0.0, 1, 30.0), neck=wave(9.0, 0.6, 1, -10.0), head=wave(9.0, 0.72, 1, -16.0), crest1=-10, crest2=wave(12.0, 0.4, 1, -12.0), lid=0.2,
       more=[arms(wave(16.0, 0.3, 1, -10.0), wave(18.0, 0.3, 1, -66.0), 0.05), curls(wave(0.25, 0.5, 1, 0.42), wave(0.25, 0.55, 1, 0.45), 0.03), tail(wave(52.0, 0.25, 1, 30.0), 0.09), tips(wave(16.0, 0.6, 1, -12.0), wave(16.0, 0.6, 1, -40.0)), gulp(wave(0.08, 0.4, 1, -0.05))])
    # Galoppa: distesa del tutto, un delfino: capriole basse di schiena, le pinne incollate dietro.
    do("galoppa", 0.62, loop=True, x=wave(5.0, 0.05), y=wave(13.0, 0.2), roll=wave(15.0, 0.0, 1, 56.0), neck=wave(8.0, 0.62, 1, -14.0), head=wave(8.0, 0.75, 1, -28.0), crest1=-16, crest2=wave(10.0, 0.4, 1, -22.0), lid=0.35,
       more=[arms(wave(9.0, 0.4, 1, -26.0), wave(10.0, 0.4, 1, -112.0), 0.03), curls(wave(0.12, 0.5, 1, 0.66), wave(0.12, 0.5, 1, 0.6), 0.02), tail(wave(62.0, 0.25, 1, 46.0), 0.055), tips(wave(8.0, 0.6, 1, -26.0), wave(8.0, 0.6, 1, -62.0)), gulp(-0.06)])
    # Morde, cioe' schiaffo: si torce all'indietro come una molla, e dalla torsione esce la pinna distesa che cala davanti con la sua falce d'acqua.
    do("morde", x=".1:-6 .24:-18 .35:-16 .46:44 .56:46 .76:14 1.0:0", y=".1:-4 .24:16 .35:14 .46:4 .58:-3 .8:4 1.05:0", roll=".1:-14 .24:-38 .35:-34 .46:26 .56:32 .74:10 .9:-3 1.06:0", neck=".1:-6 .3:-10 .46:16 .58:14 .8:-4 1.0:0", head=".1:-8 .3:-12 .46:6 .58:10 .8:-5 1.0:0", crest2=".2:-26 .46:24 .7:-10 .95:0", lid=".1:.3 .4:.3 .5:.6 .7:0",
       more=[arms(".1:-30 .24:-46 .34:-34 .4:40 .46:92 .56:108 .68:78 .86:14 1.02:-8 1.13:0", ".1:14 .24:-50 .36:-60 .46:-86 .6:-70 .84:8 1.05:0", 0.008), curls(".12:-.25 .3:-.1 .4:.5 .47:.9 .6:.7 .82:-.15 1.05:0", ".12:-.2 .36:.4 .6:.6 .86:-.1 1.05:0", 0.012),
             tail(".1:-30 .26:44 .4:-20 .5:52 .66:26 .86:-16 1.08:0", 0.02), tips(".2:24 .46:-24 .7:14 .95:0"), gulp(".1:.2 .32:.3 .46:-.1 .7:.06 .9:0")])
    # Piomba: si inarca e salta come un delfino, si capovolge in avanti e la coda, tutta distesa, cala per prima come una frusta.
    do("piomba", x=".14:-8 .3:0 .5:10 .68:34 .82:30 1.0:8 1.2:0", y=".14:-10 .3:36 .48:92 .58:76 .68:2 .8:4 .94:12 1.1:-2 1.25:0", roll="0:0 .14:-20 .3:-34 .42:30 .56:170 .68:288 .76:296 .92:342 1.06:366 1.2:360 1.4:360", neck=".14:10 .3:-16 .5:22 .68:-8 .9:8 1.1:0", head=".14:12 .3:-22 .5:24 .68:14 .8:-10 1.0:5 1.18:0", crest2=".3:-20 .56:-28 .7:26 .95:-8 1.1:0", lid=".6:0 .68:.8 .8:.7 .95:0",
       more=[arms(".14:-30 .3:46 .48:20 .6:-30 .7:40 .84:22 1.0:-10 1.2:0", ".14:-30 .3:34 .48:-40 .6:-60 .7:30 .84:14 1.0:-8 1.2:0", 0.012), curls(".14:-.2 .3:.6 .5:.3 .68:.8 .86:.4 1.06:-.1 1.25:0", lag=0.014), tail(".14:-44 .28:70 .44:96 .56:10 .68:112 .78:94 .96:-20 1.16:0", 0.018), tips(".3:-20 .56:-10 .7:40 .95:-6 1.1:0"), gulp(".14:.3 .3:.05 .6:.2 .7:-.1 .9:.05 1.1:0")])
    # Soffia: si inarca all'indietro riempiendosi d'aria; poi il petto va avanti, la bocca si apre e l'anello esce.
    do("soffia", x=".08:14 .16:-8 .25:-24 .34:-10 .42:22 .56:20 .8:4 1.0:0", y=".08:6 .16:26 .25:14 .34:0 .42:4 .56:2 .8:3 1.0:0", roll=".08:-8 .17:-20 .26:-32 .34:-28 .42:16 .56:12 .8:-3 1.0:0", neck=".1:-14 .28:-14 .34:-20 .42:14 .58:10 .8:-3 1.0:0", head=".1:-18 .28:-16 .35:-24 .42:4 .58:2 .8:-4 1.0:0", jaw=".32:0 .4:24 .56:22 .72:4 .85:0", crest2=".2:-26 .36:-14 .44:22 .7:-8 .95:0", lid=".3:.4 .38:0 .7:0",
       more=[arms(".1:30 .28:46 .35:52 .43:-46 .58:-38 .8:8 1.05:0", ".1:20 .28:40 .35:44 .43:-70 .58:-58 .8:8 1.05:0", 0.01), curls(".1:.3 .3:-.25 .43:.8 .6:.55 .85:-.1 1.05:0", lag=0.012), tail(".08:-30 .2:-52 .34:-30 .43:62 .6:36 .82:-12 1.05:0", 0.02), tips(".2:-16 .43:30 .7:-6 .95:0"), gulp(".1:.1 .3:.5 .35:.55 .42:-.1 .6:.02 .8:0", ".1:.1 .3:.4 .37:.55 .46:-.1 .62:.02 .8:0")])
    # Posa: si abbassa in un inchino e con la coda spazza la terra sotto di se', da davanti a dietro, come chi stende un velo.
    do("posa", x=".16:-6 .34:6 .5:10 .75:2 1.0:0", y=".14:10 .3:0 .5:-4 .75:5 1.0:0", roll=".14:10 .3:-14 .5:-20 .72:4 .9:-2 1.08:0", neck=".14:-8 .32:22 .5:26 .75:-4 1.0:0", head=".14:-8 .32:20 .5:26 .75:-5 1.0:0", crest2=".3:14 .6:-10 .9:0", lid=".26:0 .36:.6 .56:.6 .72:0",
       more=[arms(".14:20 .34:-44 .5:-50 .74:8 1.0:0", ".14:16 .34:-34 .5:-40 .74:8 1.0:0", 0.02), curls(".14:-.2 .36:.5 .52:.6 .78:-.1 1.0:0", lag=0.02), tail(".14:-46 .26:-40 .4:46 .52:62 .78:-10 1.05:0", 0.03), tips(".36:26 .6:10 .9:0"), gulp(".14:.18 .4:-.08 .7:.04 .9:0")])
    # Chiama: canta. Il muso va su, le pinne si aprono larghe e nella gola passano tre onde, dall'alto in basso; la nota sale come un anello.
    do("chiama", x=".16:4 .34:-5 .86:-3 1.1:0", y=".16:-6 .36:12 .6:15 .86:10 1.1:0", roll=".16:10 .34:-13 .6:-17 .86:-12 1.06:4 1.22:0", neck=".16:10 .34:-14 .6:-18 .86:-12 1.06:3 1.2:0", head=".16:14 .34:-20 .6:-25 .86:-18 1.06:5 1.2:0", jaw=[".24:0 .34:13 .86:12 1.0:0", ".34~.86:0:2.5:.06"], crest1=".3:-12 .86:-12 1.05:0", crest2=".3:-26 .6:-14 .86:-26 1.08:6 1.2:0", lid=".2:0 .3:1 .84:1 .98:0",
       more=[arms(".16:-24 .36:24 .62:34 .86:26 1.08:-6 1.24:0", ".16:-24 .4:4 .64:14 .86:8 1.08:-6 1.24:0", 0.03), curls(".16:-.2 .4:.24 .52:.1 .64:.3 .76:.14 .88:.24 1.1:-.06 1.24:0", lag=0.03), tail(".16:-26 .38:34 .62:20 .84:36 1.06:-8 1.22:0", 0.04), tips(".36:20 .86:16 1.08:0"),
             gulp(".16:.34 .3:.1 .38:.42 .46:.02 .54:.42 .62:.02 .7:.42 .78:.04 .9:.12 1.05:0", ".16:.3 .34:.06 .42:.02 .5:.44 .58:.02 .66:.44 .74:.02 .82:.4 .92:.04 1.05:0")])
    # Incita: batte il tempo con le due pinne, una alta e una bassa, poi al contrario: su, dentro la corrente!
    do("incita", x=".12:-3 .28:5 .5:-3 .7:4 1.0:0", y=".12:-4 .28:9 .42:1 .58:12 .8:2 1.1:0", roll=".12:6 .28:-9 .55:10 .78:-6 1.0:2 1.25:0", neck=".12:4 .28:-9 .55:8 .78:-6 1.0:0", head=".12:6 .28:-10 .42:4 .56:-10 .7:4 .86:-6 1.1:0", crest2=".3:-14 .56:14 .8:-10 1.1:0", jaw=".2:0 .28:9 .42:0 .54:9 .7:0",
       more=[arms(".12:-24 .28:62 .4:46 .56:-46 .7:-30 .84:44 1.05:-6 1.3:0", ".12:22 .28:-46 .4:-30 .56:52 .7:34 .84:-24 1.05:6 1.3:0", 0.02), curls(".12:-.1 .3:.6 .42:.2 .58:-.2 .84:.4 1.1:-.05 1.3:0", ".12:-.1 .3:-.2 .42:.1 .58:.6 .84:0 1.1:0", 0.025), tail(".12:-20 .3:30 .56:-24 .82:26 1.08:-6 1.3:0", 0.03), tips(".28:20 .56:-10 .82:16 1.1:0"), gulp(".2:.2 .32:0 .5:.2 .62:0")])
    # Colpita: si piega come una canna. Il petto va via all'indietro, testa e coda restano avanti; poi la frustata le attraversa tutto il corpo.
    do("colpito", 0.95, x=".05:-12 .13:-36 .3:-26 .5:-8 .72:0", y=".05:6 .14:10 .34:-4 .54:3 .75:0", roll=".05:-16 .13:-30 .3:14 .46:-10 .64:5 .82:0", neck=".04:16 .12:34 .28:-26 .44:16 .62:-6 .8:0", head=".04:20 .13:38 .3:-32 .46:18 .64:-6 .82:0", crest1=".1:26 .3:-20 .5:8 .7:0", crest2=".08:-40 .18:46 .34:-30 .52:12 .72:0", jaw=".04:20 .16:12 .3:0", lid=".03:1 .26:1 .42:.4 .58:0",
       more=[arms(".04:-20 .13:50 .3:-44 .48:18 .68:0", ".04:20 .13:64 .3:-36 .48:12 .68:0", 0.012), curls(".04:.3 .13:.95 .28:.4 .44:-.25 .62:.06 .82:0", lag=0.01), tail(".05:-50 .15:-74 .32:56 .5:-24 .68:8 .86:0", 0.014), tips(".08:44 .3:-20 .5:8 .7:0"), gulp(".04:-.16 .14:-.1 .28:.3 .46:0", ".06:-.16 .18:.3 .34:-.1 .5:0")])
    # Schiva: si lascia cadere all'indietro come sotto una corda tesa: il corpo si arcua, il muso passa basso, la coda fa da perno.
    do("schiva", x=".06:3 .18:-24 .32:-26 .46:-6 .55:0", y=".06:-3 .18:2 .32:0 .46:4 .55:0", roll=".06:8 .18:-46 .31:-54 .45:8 .55:0", neck=".06:4 .19:-22 .32:-24 .46:4 .55:0", head=".06:4 .19:-14 .33:-18 .46:4 .55:0", crest2=".1:30 .24:-20 .45:8 .55:0", lid=".08:0 .16:.5 .34:.5 .44:0",
       more=[arms(".06:-14 .19:-40 .32:-44 .46:6 .55:0", ".06:-10 .19:46 .32:54 .46:-6 .55:0", 0.008), curls(".06:-.1 .19:.6 .33:.5 .47:-.05 .55:0", lag=0.008), tail(".06:-16 .19:52 .32:60 .47:-10 .55:0", 0.01), tips(".18:26 .32:20 .46:0"), gulp(".18:.14 .32:.18 .45:0")])
    # Balza indietro: rovescia la corrente. Le pinne spazzano in avanti insieme e il corpo parte all'indietro, a virgola, con la coda che la segue.
    do("balza", x="0:4 .1:12 .24:-8 .4:-10 .55:2 .7:0", y="0:-3 .1:-8 .24:26 .4:4 .54:-4 .7:0", roll="0:-3 .1:-14 .24:28 .4:16 .55:-5 .7:0", neck="0:-2 .1:-10 .24:-16 .42:-12 .56:5 .7:0", head="0:-2 .1:-12 .24:-10 .42:-8 .56:6 .7:0", crest2=".1:-10 .24:32 .44:-12 .6:0", lid=".4:0 .46:.4 .6:0",
       more=[arms("0:10 .1:48 .23:-54 .4:-20 .55:10 .7:0", "0:6 .1:-60 .23:30 .4:10 .55:-4 .7:0", 0.01), curls("0:0 .1:.3 .23:.9 .4:.3 .56:-.12 .7:0", lag=0.01), tail("0:4 .1:34 .24:-58 .42:-30 .56:16 .7:0", 0.014), tips(".1:-10 .24:34 .46:-6 .6:0"), gulp(".1:.2 .26:-.06 .45:.12 .6:0")])
    # Cade: plana come una foglia, prima da una parte e poi dall'altra, e si spiaggia distesa sulla pancia. I riccioli si sciolgono.
    do("cade", x=".12:16 .26:20 .42:-20 .5:-22 .66:4 .78:2 1.0:2", y=".1:12 .26:6 .4:4 .5:2 .7:0 1.0:0", roll=".12:34 .24:40 .42:-34 .5:-36 .66:64 .74:80 .84:76 1.0:77", neck=".12:-10 .26:-14 .44:16 .54:10 .68:-34 .76:-18 .86:-26 1.0:-25", head=".12:-14 .28:-16 .46:26 .56:10 .68:-40 .76:-8 .86:-20 1.0:-18", crest1=".6:0 .7:14 .82:-52 .92:-42 1.0:-45", crest2=".12:20 .44:-30 .68:20 .82:-34 .92:-18 1.0:-21", jaw=".1:12 .3:4 .7:0 .77:8 .88:3 1.0:4", lid=".08:.6 .3:.8 .5:1 1.0:1",
       more=[arms(".12:30 .26:40 .44:10 .56:40 .7:20 .78:-70 .88:-58 1.0:-62", ".12:-10 .26:-20 .44:50 .56:20 .7:40 .78:104 .88:90 1.0:93", 0.01), curls(".1:.2 .3:.5 .5:.3 .7:.5 .8:.9 1.0:.86", lag=0.012), tail(".12:-24 .28:20 .44:64 .56:20 .7:40 .78:124 .88:104 1.0:107", 0.016), tips(".12:20 .44:-20 .66:20 .78:-24 1.0:-20", ".12:20 .44:-20 .66:10 .78:-60 1.0:-54"), gulp(".1:.2 .4:0 .74:.12 .8:-.16 1.0:-.12", ".1:.2 .4:0 .74:.12 .82:-.16 1.0:-.12")])
    # Si rialza: alza prima il collo, come una foca, e l'onda che ne nasce le tira su il resto fino alla coda.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.4, 0.86), roll=".3:2 .5:-6 .84:-10 1.0:5 1.14:0", y=".6:10 .84:3 1.0:-3 1.15:0", **add({"neck": ".16:-12 .32:-20 .5:6 .74:16 .94:-8 1.12:0", "head": ".16:14 .32:-16 .5:14 .72:18 .92:-10 1.1:0", "crest2": ".3:-20 .6:20 .9:-12 1.1:0"},
        arms(".3:-10 .5:40 .74:30 .96:-10 1.14:0", ".3:-10 .5:10 .74:30 .96:-10 1.14:0", 0.02), curls(".4:0 .7:.2 .96:-.12 1.14:0"), tail(".3:12 .5:-20 .74:50 .96:-20 1.14:0", 0.03), gulp(".4:.1 .6:.3 .86:-.06 1.05:0")))
    for lid in ("lid_near",):
        made["si_rialza"]["tracks"][f"{lid}.lungo"] = rig_whale.curve(1.25, "0:1 .26:1 .36:.5 .46:.9 .62:.4 .8:.2 .95:0 1.25:0")
    # Stanca: la corrente non la tiene piu'. Il muso pende, le pinne strascicano coi riccioli sfatti; un respiro la tira su e la lascia ricadere.
    do("stanco", 4.0, loop=True, x=wave(4.0, 0.0), y="0:-6 1.7:4 2.2:4 2.9:-8 4.0:-6", roll="0:16 1.7:6 2.2:5 2.9:19 4.0:16", neck="0:18 1.7:6 2.2:3 2.9:22 4.0:18", head="0:26 1.7:12 2.2:7 2.9:32 4.0:26", crest1="0:10 2.2:2 3.0:14 4.0:10", crest2="0:20 2.2:4 3.1:26 4.0:20", lid="0:.75 1.6:.5 2.2:.4 2.7:1 3.2:1 3.6:.75 4.0:.75", jaw="0:4 1.8:9 2.2:0 2.6:9 4.0:4",
       more=[arms("0:-44 1.7:-26 2.2:-22 3.0:-50 4.0:-44", "0:-36 1.7:-20 2.2:-16 3.0:-42 4.0:-36", 0.08), curls("0:.55 1.8:.4 2.3:.34 3.1:.64 4.0:.55", lag=0.06), tail("0:30 1.8:10 2.3:6 3.1:38 4.0:30", 0.1), tips("0:-16 2.2:-4 3.1:-20 4.0:-16"), gulp("0:-.1 1.6:.1 2.1:.3 2.7:-.14 4.0:-.1", "0:-.1 1.8:.1 2.3:.3 2.9:-.14 4.0:-.1")])
    # Impaurita: si avvolge su se stessa. La coda le gira davanti, le pinne la stringono, il muso sta nascosto sul petto.
    do("teme", 1.4, loop=True, x=lambda p: -12.0 + 1.0 * np.sin(2 * np.pi * 17 * p), y=wave(2.0, 0.0, 1, 0.0), roll=lambda p: -13.0 + 2.0 * np.sin(2 * np.pi * p) + 0.7 * np.sin(2 * np.pi * 17 * p + 1), neck=wave(1.5, 0.1, 1, 24.0), head=wave(2.5, 0.2, 1, 34.0), crest1=22, crest2=wave(4.0, 0.0, 5, 30.0), lid="0:.35 .5:.35 .57:1 .68:1 .76:.35 1.4:.35",
       more=[arms(wave(3.0, 0.0, 5, -76.0), wave(3.0, 0.3, 5, 20.0)), curls(wave(0.04, 0.0, 5, -0.2), wave(0.04, 0.2, 5, -0.2)), tail(wave(5.0, 0.0, 3, -66.0), 0.03), tips(-24, -10), gulp(wave(0.04, 0.0, 5, -0.1))])
    # Pronta: ondeggia come un cobra, le due pinne alte e i riccioli che si aprono e si chiudono a turno.
    do("pronto", 1.35, loop=True, x=wave(8.0, 0.0), y=wave(3.0, 0.0, 2, 4.0), roll=wave(-9.0, 0.02, 1, -4.0), neck=wave(9.0, 0.14, 1, 6.0), head=wave(8.0, 0.26, 1, 4.0), crest2=wave(12.0, 0.5, 1, -8.0), lid=0.3,
       more=[arms(wave(10.0, 0.2, 1, 40.0), wave(10.0, 0.7, 1, 22.0), 0.05), curls(wave(0.26, 0.4, 1, 0.12), wave(0.26, 0.9, 1, 0.12), 0.03), tail(wave(26.0, 0.3, 1, -14.0), 0.08), tips(wave(10.0, 0.4, 1, 14.0)), gulp(wave(0.1, 0.0, 1, 0.16), wave(0.1, 0.2, 1, 0.16))])
    # Esulta: un guizzo in su, tutta tesa, con pinne e coda spalancate.
    do("esulta", y=".1:-9 .24:34 .34:32 .5:-4 .62:0", roll=".1:10 .24:-16 .38:8 .54:-3 .64:0", neck=".1:12 .24:-12 .4:4 .6:0", head=".1:14 .24:-18 .4:6 .6:0", crest2=".1:-12 .26:-26 .42:18 .6:0", jaw=".14:0 .24:14 .4:8 .52:0", lid=".14:0 .2:.8 .42:.8 .54:0", more=[arms(".1:-34 .23:70 .36:50 .52:-10 .64:0", ".1:-30 .23:50 .36:34 .52:-10 .64:0", 0.01), curls(".1:-.25 .23:.75 .38:.3 .54:-.1 .64:0", lag=0.01), tail(".1:-40 .24:66 .38:20 .52:-14 .64:0", 0.012), tips(".1:-14 .24:42 .5:-4 .62:0"), gulp(".1:.24 .24:0 .5:.12 .62:0")])
    # Trionfa: risale a spirale, come dentro una colonna d'acqua, e resta in posa col muso al cielo.
    do("trionfa", x=".16:-8 .32:8 .48:-4 .7:0", y=".14:-8 .4:26 .74:24 .92:-3 1.1:0", roll=".14:12 .28:-16 .42:12 .58:-14 .78:-12 .94:4 1.1:0", neck=".14:8 .3:-14 .44:4 .6:-16 .78:-16 .94:4 1.1:0", head=".14:10 .32:-14 .46:8 .62:-24 .78:-22 .95:5 1.1:0", crest2=".2:-20 .4:16 .62:-22 .8:-16 1.0:0", lid=".3:0 .54:0 .62:1 .8:1 .92:0",
       more=[arms(".14:-40 .3:20 .46:44 .62:62 .78:56 .96:-8 1.1:0", ".14:-40 .3:-10 .46:26 .62:46 .78:40 .96:-8 1.1:0", 0.02), curls(".14:-.25 .34:.3 .5:.1 .64:.6 .78:.45 .98:-.08 1.1:0", lag=0.02), tail(".14:-46 .3:40 .46:-20 .64:44 .78:36 .96:-10 1.1:0", 0.03), tips(".3:-10 .62:34 .8:28 1.0:0"), gulp(".14:.4 .34:.06 .6:.24 .8:.2 1.0:0", ".18:.36 .4:.06 .64:.24 .8:.2 1.0:0")])
    # Sussulta: si drizza come un punto esclamativo, dalla cresta alla coda.
    do("sussulta", x=".06:-7 .2:-4 .45:0", y=".06:16 .16:12 .3:-2 .44:0", roll=".06:-9 .18:-5 .34:2 .46:0", neck=".05:-14 .18:-9 .34:4 .46:0", head=".05:22 .14:14 .3:-4 .44:0", crest1=".05:-20 .2:6 .4:0", crest2=".05:-34 .2:16 .4:0", lid=".05:0 .1:.8 .16:0 .4:0", more=[arms(".05:40 .16:22 .34:-6 .46:0", ".05:34 .16:18 .34:-4 .46:0", 0.004), curls(".04:0 .08:.85 .2:.4 .4:0", lag=0.004), tail(".07:78 .2:40 .36:-8 .48:0", 0.006), tips(".06:40 .24:6 .4:0"), gulp(".05:-.12 .2:.14 .4:0")])

    rig_whale.hovering(made, 8.0)
    rig_whale.ground(made, spots, lying=4.0, leave=0.08, up=0.4)
    shoulder, mouth = ("neck", (140, 108)), ("head", (36, 80))
    water.show(made["morde"], "slash", 0.385, 0.66, "0:0 1.15:0", "0:4 1.15:4", ".385:.45 .46:.86 .54:.96 .66:1.0", turn=".385:-86 .46:-6 .54:16 .66:44", stuck=shoulder)
    water.show(made["piomba"], "slash", 0.6, 0.84, "0:0 1.4:0", ".68:-8 .84:-24", ".6:.6 .68:.9 .86:1.0", turn=".6:-80 .68:-14 .78:6 .86:24", stuck=("body", (150, 166)))
    water.show(made["soffia"], "ring", 0.335, 0.88, ".335:0 .4:-16 .56:-66 .72:-108 .88:-142", ".335:0 .56:4 .88:8", ".335:.25 .42:.55 .6:.86 .8:.97 .88:1.0", stuck=mouth)
    water.show(made["chiama"], "ring", 0.36, 0.9, ".36:0 .6:-10 .98:-22", ".36:-6 .6:-44 .98:-94", ".36:.25 .6:.62 .98:1.0", tall=".36:-.12 .6:-.36 .98:-.66", stuck=mouth)
    water.rest(made)
    made["teme"]["slow"] = (0.55, ["tail1", "tail2", "tail3", "fluke1", "fluke2", "pec1", "pec2"] + [f"{side}{k}" for side in ("fin", "far") for k in range(1, 7)])     # le ali d'acqua sono lunghe: si raccolgono, non scattano
    for title, pixels in (("cammina", 70.0), ("corre", 180.0), ("galoppa", 330.0)):
        made[title]["stride"] = pixels
    return made
