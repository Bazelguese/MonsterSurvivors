"""Il calamaro volante grande: cacciatore d'alta quota. Quasi immobile: non batte le ali, le inclina. Ogni gesto e' uno solo, lungo e
senza fretta, e poi un taglio. Colpisce radente con l'ala come una falce che passa da dietro ad avanti; sale in verticale con le ali
giunte e le apre in cielo; cade piatto come una lastra; svenuto plana fino a terra e striscia sulla pancia."""

import numpy as np

import rig_squid
from rig_four import TAU, book, curve, follow, layers, rise
from rig_float import afloat, stride
from rig_moves import wave

HOVER = 26.0


def near(how, lag=0.04):
    """L'ala vicina (+ = in su): rigida alla spalla, si piega verso la punta."""
    return follow({"wing1": 0.42, "wing2": 0.32, "wing3": 0.30}, how, lag)


def far(how, lag=0.04):
    return follow({"far1": -0.26, "far2": -0.28, "far3": -0.30}, how, lag)


def wings(how, lag=0.04):
    return layers(near(how, lag), far(how, lag))


def crest(how):
    """Le due creste (+ = dritte, in avanti), una dopo l'altra."""
    return follow({"crest1": 1.0, "crest2": 1.0}, how, 0.03)


def arms(how, lag=0.03):
    """I tentacolini sotto il mento (+ = verso la coda)."""
    return layers(*(follow({a: 0.6, a + "b": 0.4} if a in ("arm2", "arm3") else {a: 0.36 if a in ("arm1", "arm4") else 0.7}, how, lag + 0.008 * i) for i, a in enumerate(("arm0", "arm1", "arm2", "arm3", "arm4"))))


# Da svenuto i tentacolini restano schiacciati sotto il mento, chi in avanti e chi indietro.
SQUASHED = {"arm0": ".4:0 .56:-34 1.0:-32", "arm1": ".4:0 .56:-14 1.0:-12", "arm2": ".4:0 .56:-34 1.0:-32", "arm2b": ".4:0 .6:-20 1.0:-16", "arm3": ".4:0 .56:30 1.0:28", "arm3b": ".4:0 .6:8 1.0:10", "arm4": ".4:0 .56:12 1.0:12"}


def clips(r):
    made, write = book(r)

    def do(title, s=None, loop=False, stretch=0.0, gape=0.0, **how):
        write(title, s, loop, **how)
        clip = made[title]
        s, t = clip["seconds"], clip["tracks"]
        a = curve(s, stretch, loop)
        t["head.lungo"], t["head.largo"] = t.get("head.lungo", 0.0) + a, t.get("head.largo", 0.0) - 0.3 * a
        clip["gape"] = curve(s, gape, loop)

    # Fermo: appeso nel vento. Solo le punte lavorano; a un certo punto inclina un'ala, una sola, scivola da quella parte, si raddrizza.
    do("fermo", 5.2, loop=True, y=wave(2.5, 0.0, 2), x="0:0 1.9:0 2.7:-9 3.5:-7 4.4:0 5.2:0", roll="0:0 1.8:0 2.6:-9 3.5:-8 4.4:1 5.2:0", head="0:0 1.8:0 2.6:4 3.6:4 4.5:0 5.2:0",
       **layers(near([wave(3.0, 0.1, 4), "0:0 1.7:0 2.5:-24 3.5:-20 4.3:5 5.2:0"]), {"wing3": wave(5.0, 0.35, 4)}, far([wave(3.0, 0.2, 4), "0:0 1.7:0 2.5:14 3.5:12 4.3:-4 5.2:0"]), crest([wave(2.0, 0.0, 4), "0:0 2.0:0 2.3:14 3.4:10 4.2:0 5.2:0"]), arms(wave(7.0, 0.2, 4))), lid="0:.12 1.2:.12 1.3:1 1.42:.12 3.9:.3 4.5:.12 5.2:.12")
    # Cammina: scivola. Nessun colpo d'ala: un'onda lenta gli corre lungo le ali, e si inclina appena, prima da una parte e poi dall'altra.
    do("cammina", 1.8, loop=True, y=wave(3.0, 0.3, 1), x=wave(3.0, 0.0, 1), roll=wave(5.0, 0.25, 1, 3.0), head=wave(3.0, 0.75, 1), **layers(near(wave(15.0, 0.1, 1, -6.0), 0.16), far(wave(13.0, 0.6, 1, -4.0), 0.16), crest(wave(5.0, 0.4, 1, -4.0)), arms(wave(8.0, 0.5, 1, 14.0))), lid=0.14)
    # Incede: da grande: la stessa onda, ma larga e potente, col muso basso e i tentacoli tirati indietro; avanza senza mai fermarsi.
    do("incede", 1.3, loop=True, y=wave(5.0, 0.35, 1), x=wave(4.0, 0.1, 1), roll=wave(6.0, 0.3, 1, 6.0), head=wave(3.0, 0.8, 1, -3.0), **layers(near(wave(26.0, 0.1, 1, -8.0), 0.14), far(wave(22.0, 0.6, 1, -4.0), 0.14), crest(wave(6.0, 0.4, 1, -8.0)), arms(wave(9.0, 0.5, 1, 20.0))), lid=0.16)
    # Corre: ali tirate indietro, muso basso, l'onda si fa piu' svelta.
    do("corre", 0.8, loop=True, y=wave(4.5, 0.55, 1, -2.0), x=wave(4.0, 0.2, 1, 3.0), roll=wave(4.0, 0.3, 1, 13.0), head=wave(3.0, 0.7, 1, -6.0), stretch=0.02, **layers(near(wave(24.0, 0.05, 1, -10.0), 0.07), far(wave(20.0, 0.05, 1, 8.0), 0.07), crest(wave(5.0, 0.4, 1, -16.0)), arms(wave(8.0, 0.4, 1, 26.0))), lid=0.18)
    # Galoppa: carica le ali alte e giunte, le affonda, e da quella spinta sola plana lunghissimo, teso come una lama.
    do("galoppa", 1.04, loop=True, y="0:6 .14:0 .34:16 .6:11 .86:7 1.04:6", x="0:-8 .16:-12 .36:16 .7:8 1.04:-8", roll="0:10 .14:-2 .34:28 .6:24 .86:17 1.04:10", head="0:-4 .14:4 .34:-12 .6:-10 1.04:-4", stretch="0:0 .14:-.05 .34:.07 .7:.03 1.04:0",
       **layers(near("0:30 .14:56 .34:-58 .5:-46 .74:-24 .92:6 1.04:30", 0.035), far("0:18 .14:36 .34:-52 .5:-46 .74:-30 .92:-6 1.04:18", 0.035), crest("0:4 .14:12 .34:-26 .7:-20 1.04:4"), arms("0:22 .16:12 .36:34 .7:30 1.04:22")), lid="0:.15 .3:.4 .6:.2 1.04:.15")
    stride(made, cammina=140.0, incede=190.0, corre=430.0, galoppa=1060.0)
    # Colpisce: arretra con l'ala alta come una falce; picchia radente al suolo, e l'ala gli passa sotto da dietro ad avanti: un taglio solo, lungo, e l'aria resta tagliata.
    do("morde", x=".1:-4 .28:-28 .34:-30 .46:44 .6:52 .8:22 1.0:4 1.12:0", y=".1:4 .28:24 .34:26 .41:-12 .48:26 .6:44 .8:16 1.05:0", roll=".1:-2 .28:16 .34:20 .41:12 .48:-56 .58:-72 .74:-26 .92:5 1.08:0", stretch=".34:-.05 .41:.08 .5:-.05 .64:0",
       **layers(near(".1:8 .28:62 .34:66 .41:-20 .48:-92 .58:-112 .74:-46 .92:14 1.08:0", 0.008), far(".1:4 .28:20 .34:22 .44:-60 .56:-48 .74:-10 .92:8 1.08:0", 0.012), crest(".28:16 .4:-34 .6:-20 .85:12 1.05:0"), arms(".28:-10 .4:30 .5:-28 .7:-16 .95:8 1.1:0")), lid="0:.1 .3:.5 .44:.5 .56:0 1.1:0", gape=".38:0 .46:.8 .6:.5 .74:0")
    # Piomba: s'impenna e sale fino a fermarsi; un istante lassu' immobile; poi cade di piatto, tutto il peso, con le ali che restano indietro; tocca, e le ali schiaffano dopo.
    do("piomba", x=".3:-14 .5:-4 .64:12 .9:12 1.25:0", y=".12:-6 .24:0 .42:56 .55:64 .62:44 .68:-20 .74:-14 .86:-22 1.02:4 1.2:4 1.36:0", roll=".12:3 .26:-34 .4:-48 .52:-12 .6:4 .68:3 .9:2 1.02:-10 1.2:0", stretch=".26:.04 .42:.08 .6:.02 .68:-.16 .76:-.05 .86:-.08 1.02:.03 1.2:0",
       **layers(near(".12:-20 .3:-40 .42:-8 .54:10 .62:56 .67:64 .73:-66 .82:-44 .92:-52 1.06:20 1.22:-4 1.34:0", 0.01), far(".12:-20 .3:-30 .42:0 .54:6 .62:34 .67:40 .73:-70 .82:-50 .92:-56 1.06:12 1.22:-4 1.34:0", 0.01), crest(".3:-20 .54:10 .66:26 .73:-30 .9:-10 1.05:8 1.2:0"), arms(".3:26 .5:0 .64:-14 .72:14 .9:6 1.1:0")), lid=".5:0 .56:.6 .7:.8 .84:.2 1.0:0", gape=".62:0 .69:1 .8:.3 .9:0")
    # Soffia: porta le ali avanti, una da sopra e una da sotto, come due mani attorno a qualcosa; tiene; e le spalanca di scatto. L'ondata parte larga quanto lui.
    do("soffia", x=".12:-4 .24:-12 .3:-14 .37:8 .5:-14 .72:-10 1.0:0", y=".12:4 .24:12 .3:12 .37:14 .5:18 .72:10 1.0:0", roll=".12:4 .24:15 .3:18 .37:-16 .5:-20 .72:-7 .95:0", stretch=".24:-.07 .3:-.1 .37:.08 .5:.02 .65:0",
       **layers(near(".1:16 .24:-104 .3:-114 .37:30 .48:42 .62:30 .8:-6 1.0:0", 0.008), far(".1:10 .24:-112 .3:-124 .37:18 .48:26 .62:16 .8:-6 1.0:0", 0.008), crest(".24:-26 .3:-30 .37:26 .6:16 .9:0"), arms(".24:22 .3:26 .37:-30 .55:-18 .8:6 1.0:0")), lid="0:.1 .24:.7 .3:.8 .36:0 .6:0 1.0:0", gape=".32:0 .37:1 .55:.8 .7:0")
    # Posa: scende, appoggia a terra la punta dell'ala, e disegna una riga lenta da dietro ad avanti; poi la rialza con un colpo secco, come chi firma.
    do("posa", x=".24:-6 .34:-8 .52:8 .64:4 .9:0", y=".1:4 .24:-14 .34:-20 .52:-18 .62:6 .8:3 1.0:0", roll=".24:-7 .34:-9 .52:-20 .62:4 .8:-2 .95:0", head=".24:10 .52:16 .62:0", **layers(near(".1:18 .24:-60 .34:-72 .52:-106 .61:34 .72:16 .84:22 1.0:0", 0.012), far(".24:12 .52:18 .62:-8 .8:0"), crest(".24:-8 .52:-14 .62:18 .8:4 .95:0"), arms(".24:8 .52:18 .62:-14 .85:0")), lid="0:.1 .24:.5 .52:.6 .6:0 .8:.2 1.0:.1 1.15:0")
    # Chiama: sale dritto col muso al cielo e le ali giunte sopra di se'; in cima le apre, larghissime, e grida; poi si lascia tornare giu'.
    do("chiama", x=".1:4 .28:0 .5:-6 .86:-4 1.1:0", y=".1:-16 .28:34 .42:58 .5:60 .84:56 1.0:18 1.14:-4 1.26:0", roll=".1:10 .24:-62 .4:-70 .49:-14 .6:-20 .84:-16 1.02:4 1.16:0", stretch=".1:-.08 .26:.1 .4:.07 .5:-.05 .62:0", **layers(near(".1:44 .24:16 .4:22 .49:-46 .6:-28 .72:-42 .84:-26 1.02:18 1.18:0", 0.01), far(".1:20 .24:66 .4:70 .49:-84 .6:-62 .72:-78 .84:-58 1.02:6 1.18:0", 0.01), crest(".1:-14 .26:-34 .4:-34 .5:30 .84:22 1.05:0"), arms(".1:-10 .28:32 .42:26 .52:-20 .7:0 .84:-10 1.1:0")), lid="0:.1 .3:.6 .46:0 .9:0 1.1:.1 1.3:0", gape=".44:0 .5:1.1 .6:.85 .72:1.1 .84:.9 .94:0")
    # Incita: alza l'ala, alta, e la abbassa in avanti: andate. Una volta per avvertire, la seconda e' l'ordine.
    do("incita", x=".2:-6 .36:2 .62:-12 .78:18 .98:14 1.3:0", y=".2:8 .36:0 .62:12 .78:-4 1.0:2 1.3:0", roll=".2:-14 .36:4 .62:-24 .78:16 1.0:12 1.3:0", head=".62:8 .78:-8 1.1:-6 1.35:0", **layers(near(".2:52 .34:4 .44:8 .62:78 .77:-84 .98:-70 1.2:6 1.4:0", 0.014), far(".2:-8 .36:6 .62:-20 .77:22 .98:14 1.25:0"), crest(".2:12 .36:0 .62:22 .78:-24 1.0:-10 1.3:0"), arms(".2:-10 .36:6 .62:-18 .78:28 1.0:12 1.3:0")), lid="0:.1 .6:.1 .76:.4 1.0:.3 1.3:.1 1.5:0", gape=".7:0 .78:.9 .96:.7 1.08:0")
    # Colpito: perde un'ala: quella vicina gli va sotto, sbanda di fianco e scivola giu'; la ritrova, si rimette in asse da solo, e guarda chi e' stato.
    do("colpito", 1.1, x=".05:-10 .18:-30 .36:-34 .56:-18 .8:-3 1.0:0", y=".05:4 .18:-10 .34:-26 .5:-12 .66:5 .85:0", roll=".05:-16 .16:22 .34:34 .5:12 .64:-10 .8:-4 1.0:0", head=".05:-12 .2:12 .4:8 .62:-6 .84:0", stretch=".04:-.12 .12:.05 .24:0", **layers(near(".05:34 .15:-64 .32:-82 .46:20 .58:30 .74:-8 .92:0", 0.016), far(".05:-20 .16:28 .34:36 .5:-20 .64:-10 .84:0", 0.016), crest(".05:26 .16:-34 .36:-20 .56:16 .8:0"), arms(".05:-30 .18:26 .36:10 .52:-16 .74:0")), lid=".03:1 .2:1 .3:.5 .5:.5 .62:0 .7:.45 1.0:.4 1.1:0", gape=".03:.9 .22:.4 .36:0")
    # Schiva: si mette di taglio: una virata secca sull'ala, sottile come una lama, e il colpo passa sotto. Neanche un battito.
    do("schiva", x=".05:2 .15:-16 .36:-18 .5:-2 .55:0", y=".05:-4 .15:20 .36:24 .47:4 .55:0", roll=".05:5 .15:-56 .36:-60 .46:-8 .55:0", stretch=".12:.05 .36:.04 .46:-.03 .55:0", **layers(near(".05:-10 .15:26 .36:32 .46:-10 .55:0", 0.008), far(".05:-10 .15:-34 .36:-28 .46:4 .55:0", 0.008), crest(".15:-28 .36:-22 .48:6 .55:0"), arms(".15:26 .36:18 .48:-6 .55:0")), lid=".1:0 .16:.45 .36:.45 .48:0")
    # Torna: scivola indietro senza voltarsi, le ali che fanno da freno una alla volta, e si ferma dritto sul suo posto.
    do("balza", x="0:32 .14:26 .3:12 .46:2 .6:-1 .7:0", y="0:-6 .14:-2 .3:9 .46:2 .7:0", roll="0:12 .12:-6 .28:-20 .46:-4 .58:2 .7:0", **layers(near("0:-46 .12:-12 .26:38 .42:12 .56:-5 .7:0", 0.014), far("0:-20 .14:-34 .3:-8 .4:16 .56:-3 .7:0", 0.014), crest("0:-24 .16:0 .3:22 .5:4 .7:0"), arms("0:28 .16:0 .3:-22 .5:6 .7:0")), lid="0:.4 .2:.1 .5:.3 .7:0")
    # Cade: le ali smettono; resta teso, plana giu' in avanti, tocca col mento e striscia sulla pancia finche' si ferma. L'ala vicina si stende dietro, quella lontana gli si ripiega sulla schiena.
    do("cade", x=".12:-3 .3:0 .5:18 .7:36 .86:42 1.0:43", y=".1:5 .22:3 .36:-14 .52:-48 .6:-42 .7:-52 1.0:-52", roll=".12:-10 .26:0 .42:17 .52:13 .62:-4 .74:2 1.0:1", stretch=".5:0 .55:-.1 .64:0 .74:-.07 1.0:-.07",
       **layers({"wing1": ".1:10 .3:4 .5:14 .58:2 .7:-24 .82:-32 1.0:-31", "wing2": ".1:8 .3:4 .5:18 .6:10 .72:-14 .84:-4 1.0:-3", "wing3": ".1:8 .3:4 .52:22 .62:12 .74:-20 .86:4 1.0:0"}, {"far1": ".3:-4 .5:-8 .6:14 .74:-40 .86:-58 1.0:-56", "far2": ".3:-4 .5:-10 .62:18 .76:-10 .88:-36 1.0:-33", "far3": ".5:-12 .64:20 .78:6 .9:-26 1.0:-22"}, crest(".12:12 .4:-10 .56:-34 .7:-26 .85:-38 1.0:-38"), SQUASHED), lid=".08:0 .2:.6 .3:.4 .46:1 1.0:1", gape=".04:0 .1:.7 .3:.3 .52:.6 .7:.3 1.0:.25")
    made["si_rialza"] = rise(r, made["cade"], 1.5, (0.5, 0.82), x=".5:0 .8:-6 1.0:3 1.2:0", y=".3:0 .5:-3 .66:6 .84:26 1.0:12 1.2:-2 1.34:0", roll=".5:0 .62:-6 .8:-14 1.0:-3 1.2:0", **layers(near(".3:0 .46:-12 .56:-22 .74:44 .92:-34 1.08:12 1.26:0", 0.02), far(".4:0 .5:-8 .62:20 .74:30 .92:-34 1.08:10 1.26:0", 0.02), crest(".36:0 .5:14 .8:-10 1.0:26 1.2:0"), arms(".6:0 .84:20 1.02:-12 1.2:0")), head=".94:0 1.0:-7 1.08:7 1.16:-5 1.26:0", lid=".4:0 .5:-.6 .6:-.55 .82:0 .98:.8 1.18:.3 1.36:0")
    # Stanco: le punte delle ali pesano; una scende piano, lo tira da quella parte, e lui la riporta su a fatica. Gli occhi quasi chiusi.
    do("stanco", 4.0, loop=True, y="0:-6 1.0:-9 2.0:-17 2.6:-14 3.2:-4 4.0:-6", x="0:0 1.6:-5 2.4:-8 3.2:0 4.0:0", roll="0:3 1.0:0 2.0:-13 2.5:-12 3.1:5 4.0:3", head="0:7 1.0:8 2.1:15 2.7:9 3.3:4 4.0:7", stretch="0:-.02 2.1:-.05 3.1:.02 4.0:-.02", **layers(near("0:-24 .8:-28 1.6:-42 2.2:-58 2.6:-48 3.1:4 3.5:-14 4.0:-24", 0.07), far("0:-26 .8:-30 1.6:-16 2.2:-8 2.8:-30 3.2:-10 4.0:-26", 0.07), crest("0:-22 1.0:-24 2.2:-34 3.1:-6 4.0:-22"), arms([wave(4.0, 0.0, 2), "0:0 2.2:10 3.2:-8 4.0:0"])), lid="0:.55 1.0:.6 1.9:.95 2.3:1 2.6:.6 3.1:.35 4.0:.55", gape="0:0 2.5:0 2.8:.5 3.2:.3 3.5:0 4.0:0")
    # Impaurito: si fa piccolo e basso, le ali tirate davanti a scudo, le creste schiacciate; un brivido fermo, senza saltare.
    do("teme", 1.8, loop=True, x=lambda p: -14.0 + 1.0 * np.sin(TAU * 20 * p), y=wave(1.6, 0.0, 1, -12.0), roll=wave(2.0, 0.2, 1, -11.0), head=wave(2.0, 0.6, 1, 10.0), stretch=-0.06, **layers(near(lambda p: -76.0 + 2.0 * np.sin(TAU * 20 * p), 0.0), far(lambda p: -84.0 + 2.0 * np.sin(TAU * 20 * p), 0.0), crest(-36.0), arms(18.0)), lid="0:0 1.1:0 1.2:.7 1.36:0 1.8:0")
    # Pronto: come un gheppio fermo nel vento: il muso inchiodato, le ali alte e tese, e le punte che vibrano.
    do("pronto", 1.2, loop=True, y=wave(1.6, 0.0, 1, 3.0), x=-7.0, roll=wave(1.4, 0.2, 1, 15.0), head=wave(1.0, 0.4, 1, -11.0), **layers(near(34.0, 0.0), {"wing3": wave(6.0, 0.0, 6, 2.0), "wing2": wave(2.5, 0.12, 6)}, far(12.0, 0.0), {"far3": wave(5.0, 0.0, 6)}, crest(wave(3.0, 0.0, 2, 18.0)), arms(wave(4.0, 0.2, 2, 14.0))), lid=0.3)
    # Contento: non si scompone: un battito solo, pieno, che lo alza di un palmo, e le creste che tremano.
    do("esulta", y=".1:-7 .24:18 .36:14 .52:-2 .62:0", roll=".1:3 .24:-10 .4:-4 .56:0", head=".24:-5 .34:5 .44:-3 .56:0", stretch=".1:-.05 .22:.06 .4:0", **layers(wings(".09:44 .22:-60 .36:-16 .5:10 .62:0", 0.02), crest(".1:-14 .2:26 .28:8 .34:26 .42:8 .48:20 .6:0"), arms(".1:-10 .24:22 .42:-8 .6:0")), lid=".14:0 .22:.7 .44:.7 .54:0")
    # Trionfa: apre le ali piu' che puo' e si lascia portare su dal vento, a occhi chiusi, piano; poi le raccoglie e china il capo.
    do("trionfa", x=".5:4 .7:2 1.0:0", y=".12:-8 .5:26 .7:30 .84:20 1.0:-3 1.12:0", roll=".12:6 .3:-16 .6:-20 .76:-14 .92:10 1.04:6 1.12:0", head=".3:-6 .7:-8 .92:12 1.04:6 1.12:0", stretch=".12:-.05 .4:.05 .7:.04 .92:-.03 1.05:0", **layers(near(".12:34 .28:-24 .44:-14 .6:-22 .76:-12 .92:26 1.06:0", 0.03), far(".12:20 .28:-74 .44:-62 .6:-72 .76:-56 .92:10 1.06:0", 0.03), crest(".12:-16 .3:28 .74:26 .92:-6 1.08:0"), arms(".12:-10 .3:20 .5:8 .7:16 .92:-10 1.08:0")), lid=".16:0 .3:1 .78:1 .9:.3 1.05:0")
    # Trasale: le creste si drizzano e le ali si tendono in fuori di colpo; un attimo di pietra; poi riprende il vento.
    do("sussulta", x=".07:-12 .28:-13 .6:0", y=".07:-6 .28:-5 .44:5 .6:0", roll=".07:-13 .28:-11 .46:3 .6:0", head=".07:9 .28:8 .5:0", stretch=".06:.06 .2:.03 .4:0", **layers(near(".07:-36 .28:-34 .42:14 .56:0", 0.006), far(".07:-52 .28:-48 .42:6 .56:0", 0.006), crest(".06:34 .28:30 .44:0"), arms(".07:-24 .28:-16 .44:8 .6:0")), lid=".04:-.3 .3:-.3 .4:.6 .54:0", gape=".04:0 .08:.6 .26:.4 .36:0")

    afloat(made, HOVER, bob=1.6, found=(0.4, 0.6))
    rig_squid.puffs(made, ["puff", "slash"], {"soffia": {"puff": [(0.36, 0.86)]}, "morde": {"slash": [(0.45, 0.72)]}})
    rig_squid.fly(made["soffia"], "puff", x=".36:52 .5:104 .86:200 1.15:200", y=".36:-26 .5:-8 .86:0 1.15:0", big=".36:-.55 .44:-.25 .56:-.04 .72:.04 .8:.04 .86:-.9 1.15:-.9", turn="0:0 1.15:0")
    rig_squid.fly(made["morde"], "slash", x=".44:112 .5:176 .66:226 1.15:226", y=".44:6 .5:12 .66:16 1.15:16", big=".44:-.6 .5:-.1 .58:.04 .66:-.04 .72:-.9 1.15:-.9", turn="0:40 .44:40 .52:16 .66:4 1.15:0")
    for title in ("cade", "si_rialza"):
        clip = made[title]
        flat = curve(clip["seconds"], ".48:0 .58:-.5 1.0:-.46" if title == "cade" else "0:-.46 .5:-.46 .74:.08 .9:0")
        for arm in ("arm0", "arm1", "arm2", "arm3", "arm4"):
            clip["tracks"][f"{arm}.lungo"], clip["tracks"][f"{arm}.largo"] = flat, -0.25 * flat
    for clip in made.values():
        # La bocca aperta c'e' o non c'e': non e' una palpebra, si vede anche a chi gli occhi non li chiude.
        clip["tracks"]["show_gape.lungo"] = np.where(np.zeros(len(clip["tracks"]["body.y"])) + clip.get("gape", 0.0) > 0.25, 60.0, 0.0)
    return rig_squid.lids(made, {"near": (11.0, 9.0, 12.4, 10.4), "far": (5.6, 7.0, 10.6, 5.2)})
