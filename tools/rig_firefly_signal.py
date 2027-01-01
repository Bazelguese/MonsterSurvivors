"""La lucciola che sa parlare: due punti e una linea, sempre lo stesso saluto. Vola a scatti, e lo scatto lo fa al buio: si spegne qui, si riaccende la'.
Le ali frullano sempre, le elitre sono le sue bandiere: spalancate quando segnala, chiuse di colpo quando deve sparire o cadere come un sasso. La
lampada le pende dietro, pesa, e arriva sempre un attimo dopo: come mazza, come ancora, come lanterna."""

import numpy as np

from rig_firefly import shine
from rig_float import afloat
from rig_four import TAU, book, curve, follow, layers, rise
from rig_moves import wave
from rig_scarab_ember import spin

SPARKS = ("spark1", "spark2", "spark3", "spark4", "spark5")
HOVER = 13.0


def horns(how, lag=0.02):
    """Le antenne (+ = in avanti)."""
    return layers(follow({"ear_near": 0.55, "ear_near2": 0.5}, how, lag), follow({"ear_far": 0.5, "ear_far2": 0.45}, how, lag))


def feet(how, lag=0.02):
    """Le zampe che penzolano (+ = all'indietro), dalle prime alle ultime."""
    return {bone: how_ for k, key in enumerate(("fn", "ff", "mn", "mf", "hn")) for bone, how_ in follow({f"{key}1": 0.6 + 0.06 * k, f"{key}2": 0.45}, how, lag * (1 + 0.3 * k)).items()}


def curl(how):
    """Le zampe raccolte contro la pancia (1 = del tutto)."""
    return follow({"fn1": -38.0, "fn2": 96.0, "ff1": -34.0, "ff2": 90.0, "mn1": -30.0, "mn2": 88.0, "mf1": -26.0, "mf2": 84.0, "hn1": -26.0, "hn2": 80.0}, how, 0.0)


def flat(how):
    """Le zampe larghe per terra: tutte all'indietro, come lasciate li'."""
    return follow({"fn1": 62.0, "fn2": 4.0, "ff1": 58.0, "ff2": 8.0, "mn1": 66.0, "mn2": -6.0, "mf1": 60.0, "mf2": 10.0, "hn1": 58.0, "hn2": 4.0}, how, 0.0)


def flags(s, shut="0:0", up="0:0", buzz="0:1", loop=False, beats=11.0, lag=0.014):
    """Elitre e ali. shut = quanto sono chiuse (1 = coperchio), up = quanto si spalancano (1 = una V larga), buzz = quanto frullano le ali."""
    n = len(curve(s, "0:0", loop))
    at = np.linspace(0, 1, n)
    line = lambda how: np.asarray(curve(s, how, loop), float)
    if isinstance(buzz, str) and float(buzz.split()[-1].split(":")[0]) < s:
        buzz += f" {s}:{buzz.split()[-1].split(':')[1]}"
    close, wide, much = line(shut), line(up), line(buzz)
    late = lambda v, by: np.interp((at - by / s) % 1.0 if loop else np.maximum(at - by / s, 0), at, v)
    hum = np.clip(much, 0, 2) * (1 - 0.85 * np.clip(close, 0, 1))
    beat = max(round(beats * s), 1)
    return {"ely": -50.0 * close - 24.0 * wide, "elyf": -76.0 * late(close, lag) + 24.0 * late(wide, lag),
            "wing": -30.0 * close + 5.0 * wide + 19.0 * hum * np.sin(TAU * beat * at), "wing_lungo": -0.3 * np.clip(close, 0, 1),
            "wingf": -62.0 * close - 6.0 * wide + 15.0 * hum * np.sin(TAU * beat * at - 0.9), "wingf_lungo": -0.3 * np.clip(close, 0, 1)}


def raised(wings, how, other):
    """Le elitre a V per chi sta dritta in piedi: la vicina (e la sua ala) alzata verso la testa, la lontana aperta davanti."""
    return {**wings, "ely": [wings["ely"], how], "wing": [wings["wing"], how], "elyf": [wings["elyf"], other], "wingf": [wings["wingf"], other]}


def clips(r):
    made, do = book(r)
    # Fermo: sospesa, dice il suo saluto: punto, punto, linea. Poi ascolta con la testa piegata, le antenne che cercano, e la lampada che dondola.
    do("fermo", 5.0, loop=True, y=[wave(3.0, 0.0, 2), "0:0 .4:2 .7:-1 1.0:2 1.3:-1 1.7:5 2.4:5 2.8:-2 3.4:0 5.0:0"], x=wave(2.5, 0.2, 1), rear=[wave(1.6, 0.1, 2), "0:0 1.4:-2 1.75:5 2.4:5 2.8:0 5.0:0"], abd="0:0 .3:-4 .45:5 .8:-3 1.0:5 1.4:-5 1.75:9 2.4:7 2.8:-3 3.2:0 5.0:0", lamp=[wave(4.0, 0.35, 2), "0:0 .3:-3 .45:4 .8:-3 1.0:4 1.4:-4 1.75:6 2.4:5 2.8:-3 3.2:0 5.0:0"],
       head="0:0 1.5:-3 2.4:-3 2.9:6 3.4:8 3.9:-4 4.4:-3 5.0:0", reach="0:0 2.9:3 3.5:3 3.9:-1 5.0:0", **flags(5.0, up="0:0 .4:.2 .7:0 1.0:.2 1.35:-.05 1.75:.5 2.4:.4 2.8:0 5.0:0", buzz="0:1 5.0:1", loop=True), **feet(wave(6.0, 0.3, 2)), **horns("0:0 .4:6 .7:-3 1.0:6 1.4:-6 1.8:12 2.4:8 2.9:22 3.2:14 3.5:24 3.9:-10 4.4:-4 5.0:0"), lid="2.62:0 2.7:1 2.79:0 4.1:0 4.18:1 4.27:0")
    # Cammina: a scatti. Si spegne, scivola avanti; si accende, si ferma sospesa. La lampada resta indietro e poi la raggiunge.
    do("cammina", 1.0, loop=True, x="0:3 .15:-6 .3:-9 .5:9 .62:12 .8:6 1.0:3", y=lambda p: 3.0 * np.sin(TAU * (2 * p + 0.1)), dive="0:-3 .15:-5 .3:4 .45:14 .6:3 .75:-6 1.0:-3", abd="0:0 .3:-3 .48:8 .66:-12 .84:4 1.0:0", lamp="0:2 .3:-2 .48:14 .68:-18 .86:6 1.0:2", head="0:2 .3:-3 .45:-9 .62:6 .8:3 1.0:2", **flags(1.0, shut="0:0 .3:.1 .45:.3 .62:-.1 1.0:0", up="0:0 .5:0 .66:.4 .85:.1 1.0:0", buzz="0:1 1.0:1", loop=True), **feet("0:0 .3:-6 .48:30 .66:-10 .84:4 1.0:0"), **horns("0:0 .3:6 .46:-24 .66:12 .84:0 1.0:0"))
    # Corre: tutta in avanti, uno scatto dietro l'altro, le elitre strette e la lampada che ondeggia dietro come una barca trainata.
    do("corre", 0.6, loop=True, x=wave(6.0, 0.0, 1), y=lambda p: 5.0 * np.sin(TAU * (p + 0.2)), dive=lambda p: 17.0 + 6.0 * np.sin(TAU * p), abd=wave(8.0, 0.2, 1, 4.0), lamp=wave(12.0, 0.3, 1, 4.0), head=wave(5.0, 0.15, 1, -13.0), **flags(0.6, shut="0:.42 .3:.24 .6:.42", buzz="0:1.2 .6:1.2", loop=True, beats=13.4), **feet(wave(8.0, 0.25, 1, 36.0)), **horns(wave(9.0, 0.3, 1, -30.0)))
    # Galoppa: una cometa. Stesa in avanti, le elitre quasi chiuse, la luce dietro sempre accesa, e un'onda dalla testa alla lampada.
    do("galoppa", 0.42, loop=True, y=lambda p: 7.0 * np.sin(TAU * (p + 0.1)), x=wave(4.0, 0.3, 1), dive=lambda p: 31.0 + 9.0 * np.sin(TAU * (p - 0.05)), abd=wave(11.0, 0.22, 1, 3.0), lamp=wave(15.0, 0.34, 1, 0.0), head=wave(8.0, 0.45, 1, -24.0), body_lungo=-0.03, **flags(0.42, shut="0:.66 .21:.48 .42:.66", buzz="0:1.5 .42:1.5", loop=True, beats=14.3), **feet(wave(9.0, 0.3, 1, 58.0)), **horns(wave(11.0, 0.3, 1, -46.0)))
    # Colpisce: si spegne e arretra, la lampada su dietro... scatta al buio e se la fa passare sotto la pancia, a tutto braccio: arriva da sotto,
    # accesa in quell'istante. Poi la mazza torna indietro e se la porta via.
    do("morde", x=".12:-6 .34:-22 .46:30 .54:34 .7:16 .86:2 1.04:0", y=".12:3 .34:8 .42:16 .5:24 .62:14 .78:-3 .92:3 1.04:0", rear=".12:-4 .34:-20 .42:22 .48:56 .56:48 .7:10 .82:-9 .95:3 1.05:0", abd=".12:8 .34:30 .41:-14 .47:-46 .55:-38 .7:16 .84:-8 1.0:0", lamp=".12:12 .34:40 .42:-20 .48:-80 .56:-62 .7:30 .84:-14 .98:5 1.1:0", head=".12:-4 .34:12 .44:-8 .5:-26 .62:-14 .78:8 .95:0", lid=".34:.4 .43:1 .55:1 .62:0", **flags(1.15, shut=".12:0 .3:.55 .4:.8 .46:0 .6:0", up=".4:0 .47:1.1 .58:.7 .72:-.1 .85:.2 1.0:0", buzz="0:1 .3:.6 .46:1.5 .8:1.2 1.0:1"), **feet(".12:6 .34:-24 .42:44 .52:-40 .68:24 .84:-10 1.0:0"), **horns(".12:8 .34:26 .43:-40 .52:20 .7:-14 .86:6 1.0:0"))
    # Piomba: sale accesa, e in cima chiude tutto di colpo: buio, un proiettile col muso in giu'. A un palmo da terra spalanca le elitre e abbaglia.
    do("piomba", y=".12:-6 .3:16 .42:58 .5:64 .58:44 .68:-6 .76:12 .88:4 1.0:9 1.18:0", x=".12:-3 .3:-12 .44:-6 .54:0 .68:30 .78:34 .95:18 1.2:0", dive=".12:-4 .3:-20 .44:-26 .52:14 .6:62 .66:58 .72:-22 .82:-12 .95:4 1.1:0", abd=".3:-14 .44:-12 .56:14 .66:18 .73:-30 .84:12 1.0:-4 1.12:0", lamp=".3:-22 .44:-16 .56:12 .66:14 .73:-40 .84:18 1.0:-6 1.15:0", head=".3:14 .46:18 .56:-8 .66:-12 .73:12 .86:-4 1.0:0", squash=".12:.05 .3:-.02 .66:-.06 .71:.1 .8:-.02 .9:0", lid=".5:0 .55:1 .67:1 .73:0", **flags(1.4, shut=".46:0 .52:1.05 .66:1.05 .71:0", up=".12:-.1 .3:.4 .44:.5 .5:0 .66:0 .71:1.25 .84:.8 1.0:.1 1.15:0", buzz="0:1 .2:1.4 .48:1 .52:0 .66:0 .72:1.8 1.0:1.1 1.2:1", lag=0.0), **feet(".3:10 .44:20 .6:50 .67:44 .74:-46 .88:-10 1.05:0"), **horns(".3:-10 .46:-14 .6:-60 .67:-56 .74:34 .88:6 1.05:0"))
    # Soffia (abbaglia): si chiude a guscio e si raccoglie attorno al buio, giu', giu'... poi si apre tutta insieme come una stella, la lampada alta, e la tiene.
    do("soffia", y=".1:3 .24:2 .3:3 .35:15 .5:11 .7:7 .9:0", x=".24:-6 .35:8 .42:-4 .7:-3 .95:0", dive=".1:-4 .24:-10 .3:-11 .35:24 .45:18 .62:20 .78:6 .95:0", abd=".1:4 .24:-30 .3:-34 .35:26 .45:18 .62:20 .8:4 .95:0", lamp=".1:4 .24:-40 .3:-46 .35:30 .45:18 .55:24 .65:20 .8:-4 .95:0", head=".1:-4 .24:22 .3:24 .36:-26 .5:-18 .68:-16 .85:4 1.0:0", squash=".24:.1 .3:.12 .35:-.07 .45:0", lid=".18:.6 .24:1 .3:1 .345:0 .5:0 .56:.5 .72:.5 .84:0", **flags(1.15, shut=".1:0 .22:.98 .29:1.0 .36:0", up=".3:0 .37:1.6 .44:1.2 .5:1.4 .56:1.25 .64:1.35 .78:.4 .95:0", buzz="0:1 .2:.3 .31:0 .36:1.9 .7:1.5 1.0:1", lag=0.0), **curl(".1:0 .24:.9 .31:1 .36:-.35 .55:-.2 .75:0"), **horns(".1:6 .24:-40 .3:-46 .36:40 .5:24 .7:16 .85:-4 1.0:0"))
    # Posa: due puntini. Si abbassa di coda e tocca terra con la lampada, qui... e un passo piu' avanti, qui. Ogni tocco e' un lampo che resta.
    do("posa", y=".12:8 .24:-13 .28:-12 .37:9 .5:-13 .55:-12 .66:10 .85:2 1.0:0", x=".12:-12 .24:-14 .28:-14 .4:12 .5:15 .55:15 .7:8 .95:0", rear=".12:-8 .24:30 .29:26 .38:-8 .5:32 .56:27 .68:-8 .82:3 .98:0", abd=".12:8 .24:-22 .3:-16 .38:10 .5:-24 .57:-16 .7:10 .9:0", lamp=".12:10 .24:-16 .3:-6 .38:14 .5:-18 .57:-6 .7:14 .85:-4 1.0:0", lamp_lungo=".2:0 .25:-.08 .32:0 .46:0 .51:-.1 .6:0", head=".12:-8 .24:-20 .38:6 .5:-22 .66:8 .82:14 .95:4 1.05:0", **flags(1.15, up=".12:0 .24:.7 .38:.1 .5:.8 .66:.1 .85:0", buzz="0:1 .24:1.5 .38:1 .5:1.5 .7:1"), **feet(".12:14 .24:-34 .38:20 .5:-38 .68:14 .9:0"), **horns(".12:-8 .24:18 .38:-14 .5:20 .68:-6 .82:22 1.0:0"))
    # Chiama: il segnale di quelle vere. Scende al buio e poi disegna nell'aria una J di luce, dal basso in su; in cima resta appesa, un lampo lento.
    do("chiama", y=".12:-6 .24:-12 .34:-8 .44:16 .56:46 .66:54 .8:50 .9:46 1.05:12 1.16:-3 1.25:0", x=".12:-12 .24:-12 .34:10 .44:22 .56:20 .7:12 .86:10 1.05:2 1.2:0", rear=".12:-10 .24:-16 .34:-4 .46:30 .58:50 .7:34 .84:38 1.0:4 1.12:-6 1.24:0", abd=".12:6 .24:10 .36:14 .48:-20 .62:-30 .76:-18 .9:-22 1.06:8 1.2:0", lamp=".12:6 .24:8 .38:26 .5:-10 .64:-34 .78:-16 .92:-26 1.08:14 1.22:0", head=".12:6 .24:10 .4:-6 .58:-14 .74:-4 .9:-8 1.08:6 1.22:0", **flags(1.3, shut=".12:.3 .24:.55 .36:.1 .46:0", up=".4:0 .58:.8 .72:.4 .86:.75 1.02:-.1 1.2:0", buzz="0:1 .2:.6 .4:1.7 .9:1.3 1.1:.8 1.25:1"), **feet(".12:-14 .24:-18 .4:34 .56:26 .7:-14 .86:4 1.04:-24 1.2:0"), **horns(".12:10 .24:18 .4:-26 .58:-14 .7:18 .84:6 .96:18 1.1:-10 1.25:0"))
    # Incita: tamburo. Batte le elitre, chiuse, aperte, chiuse, aperte, dondolando da una parte e dall'altra, e alla terza resta aperta e accesa per tutti.
    do("incita", roll=".1:-10 .22:12 .34:-12 .46:13 .56:-4 .72:-8 .9:-4 1.1:-6 1.3:0", y=".1:4 .16:-3 .22:7 .28:-3 .34:9 .4:-3 .46:10 .55:-7 .68:24 .8:20 .95:22 1.15:4 1.3:0", abd=".1:10 .22:-10 .34:12 .46:-12 .56:-14 .68:16 .82:6 .98:12 1.2:0", lamp=".1:-12 .22:16 .34:-18 .46:20 .56:-22 .7:22 .82:4 .98:14 1.15:-5 1.3:0", head=".1:10 .22:-12 .34:12 .46:-13 .56:14 .69:-16 .84:-8 1.0:-12 1.2:0", **flags(1.5, shut=".1:.8 .16:0 .22:.8 .28:0 .34:.85 .4:0 .46:.85 .53:.95 .58:.95 .64:0", up=".1:0 .16:.7 .22:0 .28:.8 .34:0 .4:.9 .46:0 .6:0 .67:1.4 .82:1.0 .96:1.2 1.15:.3 1.35:0", buzz="0:1 .55:.4 .66:1.7 1.1:1.4 1.4:1", lag=0.0), **feet(".1:-16 .22:18 .34:-18 .46:20 .56:-20 .7:26 .9:8 1.2:0"), **horns(".1:14 .22:-10 .34:16 .46:-12 .56:-26 .69:30 .84:14 .98:22 1.2:0"))
    # Colpita: la luce salta, le elitre sbattono chiuse, e lei cade come una castagna: batte a terra, rimbalza, e solo allora le ali ripartono.
    do("colpito", 1.0, x=".07:-16 .2:-24 .36:-20 .6:-8 .85:0", y=".07:9 .14:4 .24:-15 .32:-4 .4:-14 .52:-6 .64:6 .78:-2 .9:0", roll=".07:-30 .16:-56 .25:-34 .34:-14 .42:6 .54:-8 .68:3 .8:0", abd=".07:-20 .18:18 .27:-14 .4:6 .58:-10 .74:4 .9:0", lamp=".07:-34 .18:26 .26:-24 .36:10 .5:-14 .66:8 .85:0", head=".07:28 .2:20 .3:-8 .42:12 .56:-10 .7:5 .85:0", squash=".2:-.03 .25:.11 .32:-.02 .4:.06 .5:0", lid=".04:1 .4:1 .48:.4 .56:.7 .66:0", **flags(1.0, shut=".05:1.0 .4:1.0 .46:.5 .5:.8 .58:0", up=".52:0 .62:.7 .74:.1 .9:0", buzz="0:1 .05:0 .42:0 .48:.8 .54:.3 .62:1.6 .85:1", lag=0.0), **curl(".05:0 .1:.8 .38:.8 .54:0"), **horns(".07:44 .2:14 .28:-34 .42:-16 .56:16 .74:-6 .9:0"))
    # Schiva: si spegne, e non c'e' piu': chiusa e sottile e' gia' tre passi indietro. Si riaccende la', per dispetto.
    do("schiva", x=".04:3 .12:-34 .2:-40 .34:-38 .54:0", y=".04:-3 .12:10 .22:16 .34:10 .54:0", rear=".04:-8 .11:26 .2:12 .3:-4 .42:-10 .54:0", body_lungo=".11:-.1 .2:0", abd=".05:12 .12:24 .22:-22 .34:6 .5:0", lamp=".05:14 .12:30 .22:-34 .34:12 .45:-4 .54:0", head=".05:8 .12:-16 .22:12 .34:-6 .5:0", lid=".06:1 .2:1 .26:0 .36:0 .4:1 .46:0", **flags(0.55, shut=".07:1.0 .17:1.0 .23:0", up=".2:0 .26:1.0 .36:.3 .5:0", buzz="0:1 .07:.2 .18:.3 .26:1.7 .45:1", lag=0.0), **feet(".05:12 .12:-44 .22:26 .34:-8 .5:0"), **horns(".05:-10 .12:36 .22:-24 .34:14 .5:0"))
    # Balza indietro: a zig zag, tre strappi, uno su, uno giu', uno su: non si sa mai dove sara' il prossimo.
    do("balza", y="0:0 .04:-5 .12:22 .17:19 .26:-2 .31:0 .42:30 .5:24 .62:0", x="0:0 .12:8 .17:5 .26:-9 .31:-6 .42:6 .5:3 .64:0", roll="0:0 .05:8 .12:-26 .18:-12 .26:20 .32:10 .42:-24 .52:-6 .64:0", abd="0:0 .06:-10 .14:14 .28:-18 .43:16 .54:-6 .66:0", lamp="0:0 .06:-14 .15:20 .29:-26 .44:24 .55:-10 .66:0", head="0:0 .12:14 .26:-12 .42:14 .54:-3 .64:0", **flags(0.7, shut="0:0 .06:.7 .12:0 .2:.7 .26:0 .34:.7 .42:0", up="0:0 .06:0 .13:.8 .2:0 .27:.8 .34:0 .43:1.0 .56:.2 .68:0", buzz="0:1.5 .5:1.4 .7:1", lag=0.0), **feet("0:0 .07:-18 .15:28 .28:-24 .43:28 .56:-8 .68:0"), **horns("0:0 .06:12 .13:-26 .27:22 .43:-26 .56:8 .68:0"))
    # Cade: la luce balbetta, le ali perdono colpi. La lampada, spenta, e' solo un peso: la tira giu' per la coda, tocca terra lei per prima, e il resto le
    # si affloscia sopra. Resta di pancia, il muso posato, le elitre aperte e molli come una tenda caduta.
    do("cade", x=".1:-4 .35:-12 .6:-8 1.0:-2", y=".08:6 .16:-4 .24:4 .36:-10 .48:-22 .58:-24 .7:-42 .78:-33 .86:-39 1.0:-39", rear=".08:-6 .18:14 .3:30 .48:54 .58:46 .7:-4 .78:3 .88:0 1.0:0", abd=".1:-8 .3:-24 .5:-10 .7:16 .8:8 1.0:9", lamp=".1:-10 .3:-34 .48:8 .6:-10 .7:24 .8:4 .9:9 1.0:7", head=".1:8 .3:-10 .52:-22 .64:-10 .72:22 .8:9 .88:14 1.0:13", squash=".46:0 .52:.05 .62:0 .71:.12 .8:.03 .9:.05 1.0:.05", lid=".06:.8 .14:.2 .3:.6 .5:1 1.0:1", **{**flags(1.0, buzz="0:1 .1:.4 .18:1 .3:.5 .42:.3 .52:0 1.0:0"), "ely": ".1:-10 .2:4 .36:18 .52:20 .7:-46 .8:-66 .88:-61 1.0:-63", "elyf": ".1:-14 .2:2 .36:-20 .52:-26 .7:34 .8:-6 .92:-76 1.0:-70", "wing_giro": ".5:0 .72:-24 .86:-52 1.0:-50", "wingf_giro": ".5:0 .72:-20 .86:-78 1.0:-74"}, **layers(feet(".1:-12 .3:20 .5:-26 .66:-10 .74:0 1.0:0"), flat(".5:0 .72:.8 .82:1 1.0:1")), **horns(".1:14 .3:-24 .52:-30 .68:-20 .78:120 .88:104 1.0:108"))
    # Si rialza: un lampo, niente. Prova un'elitra, poi l'altra; le ali tossiscono, si fermano, ripartono: si stacca di coda, la lampada per ultima, e s'accende.
    made["si_rialza"] = rise(r, made["cade"], 1.6, (0.78, 1.02), y=".5:0 .6:6 .66:2 .8:8 .96:26 1.08:18 1.2:-3 1.34:2 1.46:0", rear=".56:0 .62:5 .68:0 .84:-12 .98:14 1.1:-8 1.24:4 1.38:0", ely=".2:0 .28:26 .36:0 .52:0 .6:30 .7:6 .8:0 .96:-18 1.1:4 1.25:0", elyf=".34:0 .42:34 .5:0 .54:0 .62:40 .72:6 .82:0 .98:18 1.12:-4 1.26:0", head=".14:0 .24:-9 .34:0 .5:-14 .64:-4 .84:-18 1.0:10 1.14:-6 1.3:0", lamp=".5:0 .62:-6 .7:0 .9:-20 1.04:-34 1.18:14 1.32:-6 1.46:0", abd=".9:-8 1.04:-18 1.18:8 1.34:0", lid=".18:0 .26:-.7 .34:-.2 .5:-.9 .8:0", wing=16.0 * np.asarray(curve(1.6, "0:0 .5:0 .54:.8 .62:.8 .67:0 .78:0 .84:1.4 1.2:1.3 1.6:1", False)) * np.sin(TAU * 18 * np.linspace(0, 1, 97)), wingf=13.0 * np.asarray(curve(1.6, "0:0 .5:0 .54:.8 .62:.8 .67:0 .78:0 .84:1.4 1.2:1.3 1.6:1", False)) * np.sin(TAU * 18 * np.linspace(0, 1, 97) - 0.9), **feet(".8:0 .96:26 1.1:-16 1.26:6 1.4:0"), **horns(".14:0 .24:-16 .34:-4 .5:-30 .7:-10 .96:-28 1.1:14 1.3:0"))
    # Stanca: la luce e' una brace e la lampada la trascina: vola seduta, la coda che pende, scende, scende... e con quattro colpi d'ala si ritira su.
    do("stanco", 3.4, loop=True, y="0:-5 .5:-7 1.0:-9 1.6:-12 2.0:-12 2.15:-11 2.4:4 2.7:0 3.0:-3 3.4:-5", rear="0:16 1.0:20 2.0:27 2.4:8 2.8:13 3.4:16", abd="0:-20 1.0:-23 2.0:-27 2.4:-6 2.75:-24 3.1:-18 3.4:-20", lamp="0:-26 1.0:-30 2.0:-35 2.42:-6 2.78:-36 3.1:-22 3.4:-26", head="0:16 1.0:20 2.0:28 2.4:4 2.8:11 3.4:16", nod="0:2 2.0:5 2.4:0 3.4:2", lid="0:.55 1.0:.7 1.8:.9 2.1:1 2.3:.2 2.7:.4 3.4:.55", **flags(3.4, shut="0:.2 1.0:.26 2.0:.38 2.4:-.1 2.8:.12 3.4:.2", buzz="0:.55 1.8:.35 2.1:.4 2.2:1.7 2.6:1.3 3.0:.6 3.4:.55", loop=True, beats=8.0), **feet("0:-14 1.0:-17 2.0:-22 2.4:14 2.8:-20 3.4:-14"), **horns("0:-22 1.0:-26 2.0:-38 2.4:6 2.8:-16 3.4:-22"))
    # Impaurita: spenta, le elitre strette addosso come una coperta, la lampada nascosta sotto la pancia. Trema. Un puntino di luce per chiedere aiuto, e la spegne subito.
    do("teme", 1.6, loop=True, x=[lambda p: 1.2 * np.sin(TAU * 20 * p), "0:-9 .7:-9 .85:-7 1.0:-13 1.3:-10 1.6:-9"], y=[wave(1.6, 0.0, 2), "0:2 .7:2 .85:6 1.0:0 1.3:2 1.6:2"], rear="0:12 .7:12 .85:8 1.0:18 1.3:13 1.6:12", abd="0:-36 .7:-36 .85:-26 1.0:-42 1.6:-36", lamp="0:-52 .7:-52 .85:-38 1.0:-60 1.3:-54 1.6:-52", head=["0:14 .7:14 .85:4 1.0:20 1.3:15 1.6:14", lambda p: 1.0 * np.sin(TAU * 20 * p + 1)], reach="0:-5 .7:-5 .85:-1 1.0:-7 1.6:-5", **flags(1.6, shut="0:.8 .7:.8 .85:.62 1.0:1.0 1.3:.84 1.6:.8", buzz="0:1.5 1.6:1.5", loop=True, beats=13.0), **curl("0:.7 .7:.7 .85:.5 1.0:.85 1.6:.7"), **horns([lambda p: 2.0 * np.sin(TAU * 20 * p), "0:-44 .7:-44 .85:-18 1.0:-52 1.6:-44"]), lid="0:0 .3:0 .36:1 .44:0 .95:0 1.0:1 1.16:1 1.26:0 1.6:0")
    # Pronta: muso basso, elitre alte e tese, e uno-due, uno-due con la lampada, avanti e indietro come chi aspetta il via.
    do("pronto", 1.2, loop=True, x="0:5 .16:8 .3:2 .6:5 .76:8 .9:2 1.2:5", y=wave(2.6, 0.1, 2), dive=wave(3.0, 0.05, 2, 13.0), abd=wave(6.0, 0.2, 2, 12.0), lamp=wave(9.0, 0.28, 2, 12.0), head=wave(3.0, 0.15, 2, -12.0), **flags(1.2, up="0:.6 .16:.85 .3:.5 .6:.6 .76:.85 .9:.5 1.2:.6", buzz="0:1.4 1.2:1.4", loop=True, beats=13.3), **curl(0.45), **horns(wave(5.0, 0.1, 2, 20.0)))
    # Contenta: un giro della morte all'indietro, con la lampada che fa la scia.
    do("esulta", y=".07:-6 .18:14 .3:26 .42:14 .52:-3 .6:0", x=".08:6 .18:14 .3:0 .42:-12 .54:2 .64:0", abd=".08:-12 .2:18 .4:16 .52:-14 .62:0", lamp=".08:-16 .2:26 .4:22 .53:-20 .62:0", head=".1:8 .2:-10 .4:-8 .53:8 .64:0", lid=".12:0 .17:1 .46:1 .54:0", **flags(0.66, shut=".08:-.1 .16:.35 .42:.3 .5:0", up=".42:0 .52:.9 .62:0", buzz="0:1.3 .5:1.5 .66:1", lag=0.0), **feet(".08:-14 .2:44 .42:36 .53:-24 .64:0"), **horns(".08:10 .2:-26 .42:-20 .53:24 .64:0"))
    spin(r, made["esulta"], ".09:0 .15:-34 .46:-330 .52:-360 .66:-360")
    # Vinto: sale dritta in piedi, elitre a V, la lampada sotto come una lanterna, e firma il cielo: punto... e la linea piu' lunga che sa fare.
    do("trionfa", y=".08:-9 .2:20 .28:26 .4:22 .52:30 .66:34 .8:31 .92:22 1.04:-3 1.1:0", x=".08:-4 .24:4 .52:-2 .9:0", rear=".08:-10 .22:44 .3:52 .42:44 .54:62 .7:58 .82:62 .94:22 1.04:-5 1.12:0", abd=".08:12 .22:-24 .34:-14 .44:-26 .56:-34 .7:-26 .84:-32 .98:8 1.1:0", lamp=".08:16 .22:-34 .34:-8 .44:-30 .56:-38 .7:-26 .84:-36 .98:16 1.1:0", head=".08:12 .22:-4 .34:8 .44:-2 .56:-10 .7:-4 .84:-10 .98:6 1.1:0", lid=".5:0 .56:1 .84:1 .92:0", **raised(flags(1.12, shut=".08:.5 .16:0 .36:0 .43:.6 .5:0", up=".12:0 .22:1.0 .34:.6 .43:0 .54:1.7 .66:1.35 .8:1.55 .94:.4 1.08:0", buzz="0:1 .1:.5 .2:1.6 .9:1.6 1.12:1", lag=0.0), ".12:0 .22:44 .34:36 .43:4 .54:70 .62:60 .72:66 .82:62 .94:14 1.08:0", ".43:0 .54:62 .62:54 .72:60 .82:56 .94:0"), **feet(".08:14 .22:-26 .34:0 .44:-14 .56:-30 .7:-14 .84:-24 .98:16 1.1:0"), **horns(".08:-14 .22:24 .34:8 .44:-6 .56:34 .7:22 .84:30 .98:-10 1.1:0"))
    # Sussulta: le elitre scattano aperte dallo spavento e la luce le va via; un salto in su, due colpi d'ala storti, e si riaccende piano.
    do("sussulta", y=".07:24 .15:18 .24:-5 .34:3 .44:0", x=".07:-8 .2:-13 .38:-7 .56:0", rear=".07:24 .16:14 .25:-5 .36:0", roll=".2:0 .28:7 .36:-5 .46:0", abd=".07:-26 .18:18 .28:-8 .42:0", lamp=".07:-36 .18:24 .29:-12 .44:0", head=".07:-16 .18:12 .3:3 .46:0", lid=".07:0 .18:0 .23:1 .3:0", **flags(0.6, up=".055:1.5 .14:1.1 .24:-.2 .36:.2 .5:0", buzz="0:1 .06:2 .2:.4 .28:1.4 .5:1", lag=0.0), **curl(".06:.9 .16:.6 .3:0"), **horns(".07:40 .18:-28 .3:-10 .44:4 .56:0"))
    afloat(made, HOVER, lost=0.6, found=(0.5, 0.66))
    for title, pixels in (("cammina", 60.0), ("corre", 150.0), ("galoppa", 240.0)):
        made[title]["stride"] = pixels
    lights = {
        "fermo": "0:1 .2:.7 .3:.3 .4:1.55 .55:1.55 .7:.6 .85:.3 .97:1.55 1.12:1.55 1.25:.6 1.4:.2 1.6:.2 1.75:1.7 2.4:1.7 2.6:1 2.9:.6 3.5:.6 4.0:1 5.0:1",
        "cammina": "0:1 .16:.6 .26:.1 .5:.1 .6:1.5 .76:1.4 .9:1 1.0:1", "corre": "0:1 .1:1.2 .25:1 .35:.7 .5:.7 .6:1", "galoppa": 1.0,
        "morde": "0:1 .1:.5 .18:.1 .42:.1 .465:1.75 .62:1.6 .76:1 1.15:1", "piomba": "0:1 .16:1.3 .4:1.3 .5:.4 .54:.1 .67:.1 .71:1.8 .92:1.6 1.08:1 1.4:1",
        "soffia": "0:1 .1:.5 .18:.2 .24:.0 .31:.0 .35:1.8 .68:1.8 .82:1 1.15:1", "posa": "0:1 .12:.4 .2:.4 .24:1.6 .32:1.2 .42:.4 .47:.4 .5:1.6 .62:1.0 .74:.3 .9:.5 1.02:.8 1.15:1",
        "chiama": "0:1 .08:.5 .16:.1 .3:.1 .38:1.5 .6:1.7 .7:.8 .76:.5 .82:1.6 .96:1.6 1.1:1 1.3:1", "incita": "0:1 .4:1 .5:.5 .58:.1 .63:.1 .68:1.8 1.05:1.8 1.25:1 1.5:1",
        "colpito": "0:1 .04:.1 .42:.05 .5:.5 .56:.3 .66:.3 .76:.7 .9:1 1.0:1", "schiva": "0:1 .05:.05 .2:.05 .25:1.5 .4:1.3 .5:1 .55:1", "balza": "0:1 .08:.6 .4:.6 .5:1 .7:1",
        "cade": "0:1 .06:.4 .12:.4 .2:.9 .28:.5 .36:.2 .5:.2 .56:.0 1.0:.0", "si_rialza": "0:0 .16:0 .24:.4 .34:.4 .42:.0 .52:.0 .62:.3 .84:.3 .96:.7 1.1:1.6 1.28:1.3 1.42:1 1.6:1",
        "stanco": "0:.4 1.4:.35 2.0:.2 2.2:.3 2.4:.6 2.7:.6 2.9:.4 3.4:.4", "teme": "0:.0 .72:.0 .82:.5 .92:.5 1.0:.0 1.6:.0", "pronto": "0:1 .14:1.5 .26:1.4 .4:1 .6:1 .74:1.5 .86:1.4 1.0:1 1.2:1",
        "esulta": "0:1 .1:.7 .2:1.5 .5:1.6 .6:1 .66:1", "trionfa": "0:1 .1:.5 .16:.3 .22:1.6 .32:1.5 .4:.5 .47:.3 .54:1.8 .9:1.8 1.02:1 1.12:1", "sussulta": "0:1 .03:.1 .3:.1 .42:.6 .52:1 .6:1"}
    made["teme"]["slow"] = (0.5, ["ear_near", "ear_near2", "ear_far", "ear_far2", "abd", "lamp", "glow_dark", "glow_low", "glow_dim", "glow_flash", "spark1", "spark2", "spark3", "spark4", "spark5"])     # sono lunghe: arrivano piano, senza scatto
    return shine(made, lights, rays=SPARKS, reach=0.9, swell=0.06)
