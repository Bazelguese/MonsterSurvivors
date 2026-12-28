"""Il pesce palla piccolo: timido. Si gonfia senza volerlo, a singhiozzo, ogni volta che qualcosa lo spaventa, e allora gli aculei
molli gli saltano su tutti insieme. Per andarsene si sgonfia, e parte storto come un palloncino slacciato. La coda e' grande quanto
lui: quando batte il ventaglio e' lei che porta in giro lui."""

import numpy as np

from rig_float import afloat, both, stride
from rig_four import TAU, book, curve, layers, rise, scaled
from rig_moves import wave


def scale(text, much):
    return scaled(text, much) if isinstance(text, str) else (lambda p: much * text(p)) if callable(text) else much * text


def wide(text):
    """Occhi spalancati (0.15) o strizzati, tutti e due."""
    return {**both("eye_near", text), **both("eye_far", text)}


def look(x=0.0, y=0.0):
    """Dove guarda: il riflesso degli occhi si sposta (pixel: avanti, in su)."""
    return {"glint_x": x, "glint_y": y, "glint_far_x": x, "glint_far_y": y}


def fan(text):
    """Il ventaglio: 1 = chiuso come un pennello, negativo = ancora piu' aperto."""
    return {"up": scale(text, -44.0), "low": scale(text, 34.0)}


def swish(text):
    """Il ventaglio che batte di lato: visto da qui si stringe e si riallarga (0 = com'e', -0.5 = quasi di taglio)."""
    return {"tail2_largo": text, "up_largo": text, "low_largo": text}


def clips(r, coat):
    made, write = book(r)

    def do(title, s=None, loop=False, gape=0.0, more=(), **how):
        write(title, s, loop, **layers(how, *more))
        clip = made[title]
        clip["tracks"]["lid_gape.lungo"] = np.clip(curve(clip["seconds"], gape, loop), 0, 1)

    paddle = lambda much, times, shift=0.0, middle=0.0: wave(much, shift, times, middle)
    fins = lambda much, times, middle=0.0: {"fin": paddle(much, times, 0.0, middle), "finfar": paddle(-much * 0.8, times, 0.1, -middle), "low1": paddle(much * 0.5, times, 0.3), "low2": paddle(much * 0.6, times, 0.45)}
    quills = lambda text, lag=0.0: layers(coat.raised(text, lag), coat.grown(scale(text, 0.28), lag))

    # Fermo: si guarda attorno coi riflessi degli occhi, le pinnette frullano. Poi, senza motivo: hic! E un altro, piu' grosso. Si vergogna, e si sgonfia.
    do("fermo", 4.8, loop=True, y="0:0 .7:3 1.5:-1 2.3:2 2.86:-1 2.94:7 3.12:1 3.3:0 3.38:11 3.62:2 4.2:-3 4.8:0", x="0:0 2.86:1 2.96:-4 3.3:-1 3.4:-6 3.8:-2 4.8:0", roll="0:0 1.0:3 2.0:-2 2.86:2 2.95:-6 3.2:1 3.3:2 3.4:-9 3.7:3 4.3:5 4.8:0",
       puff="0:0 .8:.02 1.6:0 2.4:.02 2.84:-.02 2.93:.12 3.2:.06 3.3:.05 3.38:.25 3.7:.2 4.05:.05 4.25:-.03 4.8:0", **quills("0:0 2.84:-.2 2.92:.7 3.2:.3 3.3:.25 3.37:1.15 3.7:.9 4.1:-.15 4.8:0"), **fins(15.0, 12), **fan("0:0 .8:.12 1.6:-.04 2.4:.12 2.86:.2 2.96:-.16 3.3:.1 3.4:-.24 4.0:.16 4.8:0"), **swish("0:0 .6:-.22 1.2:0 1.8:-.22 2.4:0 3.0:-.1 3.4:.05 4.0:-.25 4.8:0"),
       tail="0:0 .6:7 1.2:-5 1.8:7 2.4:-4 2.95:14 3.2:0 3.4:22 3.8:-6 4.8:0", **look("0:0 .5:0 .6:2 1.2:2 1.3:-4 2.0:-4 2.1:0 4.0:0 4.1:-3 4.6:-3 4.8:0", "0:0 1.3:0 1.4:1.5 2.0:1.5 2.1:0 4.0:0 4.1:-2 4.6:-2 4.8:0"), **wide("0:0 2.84:0 2.92:.12 3.2:.04 3.3:.04 3.37:.18 3.8:.1 4.1:0 4.8:0"),
       lid="1.5:0 1.57:1 1.66:0 2.62:0 2.7:1 2.78:0 4.0:0 4.12:.55 4.5:.5 4.62:0", **both("mouth", "0:0 2.84:-.06 2.92:.12 3.2:0 3.3:-.05 3.37:.18 3.8:.05 4.1:-.05 4.8:0"), gape="2.88:0 2.94:.5 3.1:0 3.33:0 3.39:.8 3.7:.2 4.0:.35 4.3:0")
    # Cammina: una sventolata grande della coda, e lui le va dietro dondolando come una boccia tirata per il filo.
    do("cammina", 1.2, loop=True, x="0:0 .2:-4 .5:6 .9:2 1.2:0", y="0:0 .3:4 .7:-3 1.2:0", roll="0:-3 .25:7 .6:-6 .95:4 1.2:-3", puff=wave(0.02, 0.1, 1), tail="0:-8 .3:26 .65:-24 1.0:6 1.2:-8", **fan("0:0 .3:.35 .5:-.12 .9:.05 1.2:0"), **swish("0:0 .22:-.45 .45:.06 .75:-.35 1.0:.04 1.2:0"), **fins(18.0, 3, -6.0), **coat.raised(wave(0.12, 0.3, 1, -0.1), 0.02), **look(-1.5), dors=wave(6.0, 0.2, 1), **both("mouth", wave(0.05, 0.0, 2)), lid="0:0 .6:0 .67:0 1.2:0")
    # Corre: pinne chiuse addosso, il ventaglio batte a remate svelte e il sedere gli va da tutte le parti.
    do("corre", 0.6, loop=True, x=wave(3.0, 0.1, 2), y=wave(3.5, 0.2, 1), roll=wave(9.0, 0.1, 1, 4.0), squash=wave(0.035, 0.3, 2), tail=wave(32.0, 0.0, 1, 3.0), **fan(wave(0.28, 0.2, 2, 0.35)), **swish(wave(0.28, 0.1, 2, -0.2)), fin=wave(8.0, 0.0, 2, -34.0), finfar=wave(8.0, 0.0, 2, 26.0), low1=wave(8.0, 0.2, 2, 16.0), low2=wave(8.0, 0.3, 2, 24.0), dors=wave(5.0, 0.2, 2, -14.0), **coat.raised(wave(0.15, 0.2, 2, -0.45), 0.01), **look(-2.5), **wide(0.05), **both("mouth", -0.06))
    # Galoppa: un palloncino che si sgonfia. Sputa aria a scoppiettii e va via allungato e storto, il ventaglio chiuso che frulla.
    do("galoppa", 0.6, loop=True, x="0:0 .1:4 .22:-2 .34:5 .5:-3 .6:0", y="0:0 .12:7 .27:-4 .42:4 .6:0", roll="0:4 .1:-9 .24:15 .38:-6 .5:12 .6:4", squash="0:.12 .1:.18 .22:.09 .36:.19 .5:.1 .6:.12", puff=-0.03, tail=wave(17.0, 0.0, 3), **fan(wave(0.12, 0.3, 3, 0.72)), **swish(wave(0.16, 0.0, 3, -0.22)), fin=wave(6.0, 0.0, 4, -44.0), finfar=wave(6.0, 0.0, 4, 32.0), low1=wave(9.0, 0.2, 4, 26.0), low2=wave(9.0, 0.3, 4, 36.0), dors=wave(7.0, 0.2, 4, -24.0),
       **coat.raised(wave(0.12, 0.2, 4, -0.8), 0.006), **look(-3.0), lid=0.22, **both("mouth", wave(0.08, 0.0, 4, 0.08)), gape=wave(0.3, 0.1, 4, 0.45))
    # Colpisce: hic, hic, HIC: a ogni singhiozzo e' piu' grosso, a occhi strizzati... e rimbalza addosso di pancia, tutto aculei. Lo stupisce piu' di tutti, e si sgonfia.
    do("morde", x=".1:-4 .2:-9 .33:-24 .39:-26 .455:32 .52:36 .62:12 .78:-6 1.0:0", y=".06:6 .1:2 .17:9 .22:4 .31:16 .38:15 .46:-3 .56:12 .7:2 .84:-5 1.0:0", roll=".08:-7 .14:2 .19:-12 .24:-2 .33:-22 .39:-24 .455:16 .54:24 .68:-9 .84:5 1.0:0", puff=".03:-.03 .08:.1 .13:.07 .18:.2 .24:.16 .3:.36 .4:.38 .455:.32 .5:.2 .56:.38 .72:.22 .9:-.04 1.05:0", squash=".4:0 .46:-.16 .54:.1 .64:-.03 .74:0",
       **quills(".03:-.2 .08:.5 .13:.3 .18:.8 .24:.6 .3:1.2 .4:1.25 .46:1.6 .6:1.2 .78:.4 .92:-.25 1.05:0"), lid=".06:.4 .2:1 .5:1 .56:0", **wide(".1:0 .5:0 .58:.2 .76:.1 .9:0"), tail=".12:14 .2:-6 .34:-26 .39:-24 .49:26 .6:-18 .74:12 .87:-5 1.0:0", **fan(".1:.2 .34:.7 .4:.7 .5:-.2 .7:.2 .9:0"), fin=".1:-20 .2:10 .34:-46 .46:30 .6:-20 .8:8 1.0:0", finfar=".34:36 .46:-26 .7:10 .95:0", **both("mouth", ".08:.14 .13:-.02 .18:.2 .24:0 .3:.1 .4:-.1 .47:.2 .7:.06 .9:0"), gape=".06:0 .09:.6 .13:0 .16:0 .19:.8 .25:0 .55:0 .62:.7 .8:.4 .95:0")
    # Piomba: sale a colpi di pinna, si raggomitola e fa una capriola: il ventaglio gli passa sopra la testa e SBAM, schiaffo. Finisce il giro stordito.
    do("piomba", y=".08:-7 .3:20 .5:36 .62:26 .69:4 .8:8 .96:20 1.08:-4 1.2:3 1.4:0", x=".1:3 .3:-10 .5:-2 .68:16 .8:14 1.0:4 1.2:0", roll="0:0 .1:-9 .3:-26 .42:-8 .56:90 .68:192 .74:203 .84:206 1.04:372 1.14:352 1.26:363 1.4:360", squash=".08:.1 .3:-.05 .68:.02 .72:.12 .82:0", puff=".3:.06 .5:-.05 .68:.03 1.04:.06 1.2:0",
       tail=".1:-10 .3:-34 .46:-40 .6:-34 .69:22 .78:8 .9:-14 1.06:18 1.2:-6 1.4:0", **fan(".1:.2 .4:.5 .58:-.1 .69:-.3 .84:-.2 1.05:.2 1.3:0"), **swish(".3:0 .5:-.3 .66:.12 .72:.2 .84:0"), **coat.raised(".3:-.5 .6:-.7 .72:.6 .9:-.2 1.1:.3 1.3:0", 0.008), fin=".08:26 .16:-38 .24:26 .32:-40 .6:-46 .72:24 .95:-20 1.2:0", finfar=".08:-20 .16:30 .24:-20 .32:32 .6:30 .95:14 1.2:0",
       lid=".4:0 .5:.9 .7:1 .82:0 1.04:0 1.12:.6 1.24:.6 1.34:0", **wide(".3:.08 .5:0 .84:.14 1.1:0"), **both("mouth", ".3:-.1 .69:.14 .9:0 1.1:.1 1.3:0"), gape=".66:0 .7:.6 .82:.1 1.05:.5 1.25:0")
    # Soffia: beve tutto d'un fiato, le guance prima, poi la pancia; diventa enorme, lo trattiene un attimo... e lo sputa: il getto lo spinge via, sempre piu' sgonfio e floscio.
    do("soffia", x=".1:3 .24:7 .32:9 .36:-6 .52:-26 .7:-24 1.0:0", y=".1:-3 .3:7 .36:2 .5:9 .66:-6 .82:-3 1.0:0", roll=".1:9 .22:-10 .32:-15 .37:9 .44:3 .5:10 .56:4 .7:-5 .85:3 1.0:0", puff=".05:-.05 .12:.08 .22:.3 .31:.4 .35:.28 .5:-.06 .62:-.12 .78:-.08 1.0:0", squash=".34:0 .5:.12 .7:.1 .9:0", snout_lungo=".06:0 .14:.16 .28:.06 .33:.12 .37:-.12 .55:-.06 .7:0", snout_largo=".06:0 .14:.14 .28:0 .33:-.06 .38:.24 .52:.12 .7:0",
       **quills(".08:-.2 .22:.7 .31:1.2 .36:.9 .5:-.5 .72:-.9 .95:0", 0.004), lid=".1:0 .24:.35 .32:.7 .36:.3 .5:.5 .66:.5 .78:0", **wide(".12:.08 .3:0"), **both("mouth", ".06:.2 .14:.3 .22:.0 .31:-.2 .35:.42 .5:.3 .66:.0 .8:0"), mouth_x=".31:-3 .36:7 .5:5 .7:0", gape=".03:.4 .14:.9 .2:.3 .24:0 .32:0 .35:1 .5:.9 .66:.3 .8:0", tail=".24:-18 .32:-20 .42:22 .5:-14 .58:14 .68:-7 .8:0", **fan(".24:-.2 .32:-.24 .4:.5 .7:.4 .95:0"), fin=".12:20 .3:-26 .38:34 .6:10 .8:0", finfar=".3:24 .38:-26 .7:0", low2=".32:-10 .4:26 .7:0")
    # Posa: scende a testa in giu', guarda bene dove, e ci stampa un bacio che lascia il segno; poi schizza su di mezzo metro, rosso di vergogna.
    do("posa", y=".18:6 .34:-16 .5:-17 .56:-16 .66:14 .8:6 .95:-3 1.1:0", x=".18:-4 .34:12 .52:13 .66:-7 .9:0", roll=".16:-8 .34:44 .52:47 .6:22 .68:-12 .84:5 1.0:0", squash=".3:-.05 .42:.09 .5:.02 .6:-.09 .72:0", **both("mouth", ".2:-.12 .32:.1 .4:.34 .5:.36 .55:-.15 .64:.1 .8:0"), mouth_x=".3:0 .42:4 .5:5 .56:-2 .7:0", gape=".52:0 .57:.5 .68:0", lid=".2:0 .3:.4 .38:1 .52:1 .58:0", **wide(".56:0 .64:.18 .85:.08 1.0:0"), **look(".1:-2 .3:-2 .7:3 .95:3 1.1:0", ".1:-3 .3:-3 .7:2 .95:0"),
       tail=".18:8 .32:-22 .42:-10 .5:-24 .6:20 .75:-10 .95:0", **fan(".3:.3 .5:-.1 .6:.7 .8:0"), fin=".2:-20 .3:24 .4:-14 .5:20 .62:-44 .8:0", finfar=".3:-20 .5:-16 .62:34 .8:0", **quills(".5:-.3 .57:.6 .7:.2 .9:0"), puff=".55:0 .62:.08 .8:0")
    # Chiama: spalanca la coda come un pavone e chiama con due O; poi si accorge che l'hanno guardato tutti, e la richiude in fretta.
    do("chiama", y=".12:-8 .28:14 .4:10 .54:17 .7:12 .86:12 1.02:-9 1.16:-4 1.3:0", x=".12:4 .28:-4 .54:-7 .86:-4 1.02:-9 1.2:0", roll=".12:14 .28:-20 .4:-12 .54:-27 .7:-18 .86:-16 1.02:12 1.16:6 1.3:0", puff=".12:-.04 .26:.12 .4:.05 .52:.18 .66:.06 .86:.02 1.0:-.05 1.2:0", tail=".12:-20 .28:16 .54:22 .84:14 1.0:-20 1.15:-6 1.3:0", **fan(".12:.6 .28:-.3 .4:-.2 .54:-.38 .84:-.3 .98:.95 1.12:.7 1.3:0"), **swish(".12:-.35 .28:.14 .54:.22 .84:.12 1.0:-.4 1.3:0"),
       **both("mouth", ".12:-.1 .26:.25 .38:0 .52:.32 .68:0 .9:-.15 1.2:0"), gape=".2:0 .27:.9 .38:.1 .46:.1 .53:1 .66:.1 .74:0", lid=".22:0 .28:.5 .38:0 .5:.6 .66:.2 .76:0 1.04:0 1.12:.5 1.24:0", **wide(".72:0 .84:.18 1.0:.14 1.12:0"), **look(".7:0 .78:3 .9:3 .94:-3 1.1:-3 1.2:0"), fin=".12:20 .28:-34 .4:-16 .54:-40 .84:-26 1.0:24 1.2:0", finfar=".12:-16 .28:28 .54:32 .84:20 1.0:-20 1.2:0", **quills(".26:.5 .4:.3 .53:.8 .84:.4 1.0:-.5 1.2:0", 0.005))
    # Incita: batte le pinnette, saltella di qua e di la', e per l'entusiasmo gli scappa un singhiozzo che lo fa volare.
    do("incita", y=".1:-6 .22:8 .34:-4 .46:9 .58:-5 .7:8 .82:-6 .92:-7 1.0:28 1.16:16 1.32:-3 1.5:0", x=".22:6 .46:-7 .7:6 .92:0 1.02:-5 1.3:0", roll=".1:0 .22:13 .34:0 .46:-13 .58:0 .7:12 .84:2 .92:4 1.02:-18 1.18:8 1.34:-3 1.5:0", squash=".1:.08 .22:-.04 .34:.08 .46:-.04 .58:.08 .7:-.04 .84:.1 .92:.11 1.0:0", puff=".9:-.02 .99:.3 1.14:.24 1.32:0", fin=".1:20 .16:-34 .22:18 .28:-34 .34:18 .4:-34 .46:18 .52:-34 .58:18 .64:-34 .7:18 .8:-10 .92:16 1.0:-46 1.2:-20 1.4:0", finfar=".1:-16 .16:28 .22:-14 .28:28 .34:-14 .4:28 .46:-14 .52:28 .58:-14 .64:28 .7:-14 .8:8 .92:-14 1.0:36 1.2:16 1.4:0",
       **both("mouth", ".22:.1 .34:-.05 .46:.1 .58:-.05 .7:.1 .9:-.14 .99:.22 1.2:0"), gape=".14:.2 .22:.6 .34:.1 .46:.6 .58:.1 .7:.6 .84:0 .95:0 1.0:.9 1.2:.2 1.35:0", lid=".14:0 .2:.7 .7:.7 .82:0", **wide(".94:0 1.0:.2 1.2:.1 1.35:0"), tail=".1:-10 .22:16 .34:-14 .46:16 .58:-14 .7:16 .9:-20 1.02:26 1.2:-10 1.4:0", **fan(".22:-.15 .34:.3 .46:-.15 .58:.3 .7:-.15 .9:.5 1.0:-.3 1.3:0"), **quills(".9:-.2 .98:1.2 1.16:.8 1.36:0"))
    # Colpito: la botta lo ammacca, poi lo spavento lo gonfia di colpo: rimbalza via a scatti come una palla, e si sgonfia piano, con gli occhi grandi cosi'.
    do("colpito", 0.95, x=".05:-15 .16:-34 .34:-22 .5:-16 .8:0", y=".05:-3 .13:14 .3:-7 .42:9 .56:-2 .7:2 .85:0", roll=".05:-20 .14:-52 .26:-16 .36:20 .5:-14 .64:7 .8:0", squash=".04:-.2 .1:.06 .3:.14 .38:-.06 .5:0", puff=".05:-.06 .12:.32 .3:.28 .5:.2 .72:-.03 .88:0", **quills(".05:-.6 .11:1.4 .3:1.1 .5:.7 .72:-.2 .88:0"), lid=".03:1 .11:1 .17:0 .6:0 .68:1 .76:0", **wide(".1:0 .18:.24 .5:.16 .75:0"), **both("mouth", ".05:-.2 .13:.24 .4:.05 .6:0"), gape=".04:.3 .13:1 .34:.4 .55:.5 .75:0", tail=".06:-34 .19:30 .32:-20 .44:18 .6:-8 .8:0", **fan(".05:.6 .16:-.3 .4:.3 .7:0"), fin=".05:36 .15:-46 .3:20 .5:-10 .7:0", finfar=".05:-26 .15:34 .35:-14 .6:0", low1=".08:-20 .2:20 .5:0", low2=".08:-26 .22:24 .5:0")
    # Schiva: fffft: si sgonfia del tutto e resta piatto come una frittella, rasoterra, finche' e' passato.
    do("schiva", y=".05:5 .14:-40 .3:-40 .4:8 .5:0", x=".12:-5 .3:-6 .5:0", roll=".05:-4 .14:3 .3:3 .4:-6 .5:0", squash=".04:-.05 .13:.52 .3:.5 .38:-.1 .46:.03 .52:0", **coat.raised(".12:-1.1 .3:-1.0 .4:.5 .52:0"), **coat.grown(".12:-.35 .3:-.35 .4:.1 .52:0"), tail=".05:10 .14:-30 .3:-26 .4:18 .52:0", **fan(".13:.9 .3:.8 .4:-.2 .52:0"), fin=".13:-38 .3:-36 .4:20 .52:0", finfar=".13:30 .3:28 .42:0", low1=".13:40 .3:38 .42:0", low2=".13:62 .3:60 .42:0", dors=".13:-46 .3:-42 .42:0", eye_near_lungo=".13:-.3 .3:-.28 .4:.12 .52:0", eye_far_lungo=".13:-.3 .3:-.28 .4:.1 .52:0", mouth_lungo=".13:-.4 .3:-.35 .4:.1 .52:0", eye_near_largo=".13:.05 .3:.05 .42:0", mouth_largo=".13:.1 .3:.1 .42:0", gape=".05:.6 .13:.8 .2:0")
    # Balza indietro: parte gonfio, molla l'aria dalla bocca e schizza via all'indietro a zig zag; arriva sgonfio e traballa.
    do("balza", x="0:12 .08:0 .16:-16 .24:-8 .34:-18 .42:-6 .56:3 .7:0", y="0:-4 .07:16 .15:9 .23:30 .32:14 .42:-13 .5:-4 .7:0", roll="0:-6 .07:22 .15:-24 .24:26 .33:-16 .42:9 .54:-6 .7:0", puff="0:.3 .06:.24 .2:.04 .34:-.08 .5:-.05 .7:0", squash="0:-.04 .2:.1 .36:.05 .42:.2 .52:-.04 .64:0", **coat.raised("0:1.2 .1:.6 .3:-.8 .5:-.3 .7:0"), tail="0:-16 .08:18 .17:-18 .26:16 .35:-14 .44:12 .56:-5 .7:0", **fan("0:-.2 .1:.6 .34:.7 .5:.1 .7:0"), fin="0:-44 .2:-30 .42:26 .6:0", finfar="0:34 .2:24 .42:-18 .6:0", **both("mouth", "0:.36 .2:.24 .36:0 .5:0"), gape="0:1 .1:.9 .3:.6 .38:0", **wide("0:.12 .3:.16 .42:0"), lid=".38:0 .43:1 .5:.3 .6:0")
    # Cade: un ultimo singhiozzo enorme, poi l'aria esce tutta: gira su se' stesso sgonfiandosi, e quello che arriva a terra e' un palloncino vuoto, a pancia in su.
    do("cade", x=".08:-8 .2:-2 .32:-12 .45:-4 1.0:-4", y=".07:12 .16:20 .26:4 .34:14 .5:-60 .56:-52 .64:-82 1.0:-82", roll=".08:-14 .16:14 .26:-60 .36:-104 .5:-176 .58:-160 .68:-172 1.0:-170", puff=".04:-.04 .09:.36 .16:.3 .34:0 .48:-.08 1.0:-.08", squash=".16:0 .34:.08 .46:.12 .52:.42 .58:.28 .66:.4 1.0:.42", **coat.raised(".08:1.4 .16:1.1 .4:-.5 .56:-1.0 1.0:-1.0"), **coat.grown(".08:.35 .3:0 .56:-.25 1.0:-.25"),
       lid=".05:0 .12:.2 .3:.4 .46:1 1.0:1", **wide(".09:.22 .24:.08 .4:0 1.0:0"), more=[dict(eye_near_lungo="0:0 .46:0 .54:-.22 1.0:-.22", eye_far_lungo="0:0 .46:0 .54:-.22 1.0:-.22")], mouth_lungo="0:0 .46:0 .56:-.2 1.0:-.2", gape=".04:0 .09:.9 .3:.8 .5:.2 .56:.7 .66:.5 1.0:.5", tail=".08:28 .16:-28 .24:24 .32:-20 .44:-34 .56:-8 .68:-48 .78:-42 1.0:-43", up=".3:0 .5:10 .66:-34 1.0:-32", low=".3:0 .5:-10 .66:14 1.0:12", fin=".08:-44 .2:26 .4:-20 .56:28 1.0:28", finfar=".08:34 .3:-10 .56:-24 1.0:-24", low1=".3:0 .56:40 1.0:40", low2=".3:0 .56:66 1.0:66", dors=".3:0 .54:-56 1.0:-56")
    # Si rialza: si riempie a singhiozzi, uno, due, tre: al terzo si raddrizza di scatto, sbatte gli occhi e scrolla la coda.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.44, 0.76), y=".12:0 .18:10 .26:0 .32:14 .42:0 .5:26 .7:16 .86:-6 1.0:2 1.25:0", squash=".12:0 .17:-.16 .26:-.06 .31:-.26 .42:-.12 .5:-.36 .7:-.02 .84:.06 1.0:0", roll=".17:8 .26:0 .31:-10 .42:0 .78:-14 .9:8 1.02:-4 1.14:0", puff=".12:0 .5:.1 .56:.3 .72:.22 .92:-.02 1.1:0", tail=".17:20 .26:-10 .31:24 .42:-14 .5:-26 .66:22 .8:-18 .94:12 1.1:0", **fan(".5:0 .6:-.25 .8:.2 1.0:0"), **quills(".46:0 .54:1.1 .72:.8 .92:-.1 1.1:0"))
    made["si_rialza"]["tracks"]["lid_gape.lungo"] = np.clip(curve(1.25, "0:.5 .12:.5 .17:.95 .26:.3 .31:1 .42:.3 .5:1 .66:.2 .8:0 1.25:0"), 0, 1)
    for eye in ("lid_near", "lid_far"):
        made["si_rialza"]["tracks"][f"{eye}.lungo"] = np.clip(curve(1.25, "0:1 .3:1 .42:.9 .52:.1 .6:0 .86:0 .92:1 .99:0 1.05:1 1.12:0 1.25:0"), 0, 1)
    # Stanco: mezzo sgonfio, la pancia che pende, la coda che trascina. Prova a gonfiarsi, regge un attimo, e l'aria gli scappa.
    do("stanco", 3.2, loop=True, y="0:-14 .8:-17 1.3:-13 1.6:-4 1.8:-5 2.1:-17 2.4:-21 3.2:-14", x="0:0 1.5:2 1.62:-2 2.3:3 3.2:0", roll="0:13 .8:17 1.3:12 1.6:-3 1.8:0 2.15:18 2.5:22 3.2:13", puff="0:-.06 1.3:-.06 1.6:.12 1.8:.1 2.1:-.09 3.2:-.06", squash="0:.13 .5:.16 1.0:.13 1.3:.14 1.6:0 1.8:.02 2.15:.2 2.6:.16 3.2:.13", tail="0:-20 .8:-26 1.4:-16 1.65:4 2.2:-28 2.7:-22 3.2:-20", **fan("0:.55 .8:.65 1.6:.2 2.1:.75 3.2:.55"), **coat.raised("0:-.8 1.3:-.8 1.6:.4 1.8:.2 2.15:-1.1 3.2:-.8", 0.01), fin="0:14 .5:22 1.0:12 1.6:-24 2.1:26 2.7:14 3.2:14", finfar="0:-12 1.0:-16 1.6:18 2.1:-20 3.2:-12", low1="0:14 1.6:0 2.2:20 3.2:14", low2="0:20 1.6:4 2.2:28 3.2:20", dors="0:-22 1.6:-6 2.2:-30 3.2:-22",
       lid="0:.55 .6:.65 1.2:.5 1.5:.1 1.8:.1 2.1:1 2.5:1 2.7:.55 3.2:.55", **both("mouth", "0:0 1.4:-.1 1.7:-.15 1.9:.15 2.3:.05 3.2:0"), gape="0:.3 .4:.15 .8:.35 1.2:.1 1.4:0 1.8:0 1.92:.8 2.3:.5 2.7:.2 3.2:.3", **look(0.0, "0:-2 1.5:0 2.2:-3 3.2:-2"))
    # Impaurito: gonfio come un pallone e non riesce a smettere; trema tutto, gli occhi enormi, la coda chiusa stretta.
    do("teme", 1.2, loop=True, x=lambda p: -13.0 + 1.6 * np.sin(TAU * 15 * p), y=wave(2.0, 0.0, 2, 6.0), roll=lambda p: -11.0 + 1.6 * np.sin(TAU * 13 * p) + 3 * np.sin(TAU * p), puff=wave(0.02, 0.0, 3, 0.28), **layers(coat.raised(lambda p: 1.15 + 0.12 * np.sin(TAU * 14 * p), 0.02), coat.grown(0.3)), tail=lambda p: -16.0 + 2 * np.sin(TAU * 13 * p), **fan(wave(0.03, 0.0, 8, 0.85)), fin=paddle(12.0, 9, 0.0, -14.0), finfar=paddle(10.0, 9, 0.2, 12.0), low1=paddle(6.0, 9, 0.3, 10.0), low2=paddle(6.0, 9, 0.4, 10.0),
       **wide(wave(0.025, 0.0, 5, 0.2)), **{k: v for k, v in look(lambda p: 1.0 * np.sin(TAU * 12 * p) + (2.5 if 0.45 < p < 0.75 else -2.0), 0.0).items()}, lid="0:0 .84:0 .9:1 .96:0 1.2:0", **both("mouth", wave(0.05, 0.0, 14, -0.12)), gape=0.0)
    # Pronto: mezzo pieno, si fa coraggio: respiri corti, le pinne che frullano, gli aculei che salgono e scendono a onda.
    do("pronto", 1.0, loop=True, x=wave(1.8, 0.2, 1, 3.0), y=wave(2.5, 0.0, 2, 2.0), roll=wave(2.5, 0.1, 2, 6.0), puff=wave(0.045, 0.0, 2, 0.13), **coat.raised(wave(0.35, 0.0, 1, 0.6), 0.055), **coat.grown(0.12), tail=wave(9.0, 0.0, 2, -6.0), **fan(wave(0.12, 0.1, 2, 0.25)), **swish(wave(0.12, 0.0, 2, -0.1)), **fins(17.0, 6, -8.0), lid=0.3, **look(-2.5), **both("mouth", wave(0.06, 0.0, 2, -0.1)))
    do("esulta", y=".09:-9 .2:20 .32:14 .42:16 .54:-6 .66:0", roll=".09:9 .2:-22 .3:-6 .4:-18 .54:7 .66:0", puff=".09:-.05 .18:.22 .34:.14 .5:0", tail=".09:-22 .2:30 .3:-10 .4:26 .54:-8 .66:0", **fan(".09:.7 .2:-.34 .3:.1 .4:-.3 .56:.1 .66:0"), **swish(".09:-.3 .2:.2 .3:-.2 .4:.16 .6:0"), **quills(".09:-.4 .19:1.1 .36:.6 .52:0", 0.004), fin=".09:22 .2:-46 .28:0 .36:-44 .5:10 .6:0", finfar=".09:-18 .2:36 .28:0 .36:34 .5:0", **both("mouth", ".18:.26 .4:.14 .54:0"), gape=".12:0 .19:.9 .4:.6 .54:0", lid=".14:0 .2:.8 .42:.8 .52:0")
    # Trionfa: due giravolte del ventaglio, sempre piu' gonfio di orgoglio, e in cima al secondo salto fa la ruota.
    do("trionfa", y=".09:-8 .22:12 .34:8 .45:-8 .53:-9 .66:30 .8:26 .92:-5 1.02:-7 1.12:0", x=".22:7 .5:0 .66:-6 .95:0", roll="0:0 .09:7 .22:16 .34:-10 .46:6 .53:12 .64:-34 .74:-20 .82:-30 .94:6 1.12:0", puff=".09:-.04 .22:.12 .45:.06 .53:.02 .64:.36 .82:.32 .98:0", tail=".09:-20 .22:30 .34:-24 .46:16 .54:-28 .66:26 .75:12 .83:24 .96:-10 1.12:0", **fan(".09:.6 .22:-.2 .34:.4 .53:.9 .65:-.42 .84:-.36 1.0:.2 1.12:0"), **swish(".22:-.4 .34:.1 .5:-.4 .65:.26 .84:.2 1.0:0"), **quills(".22:.5 .5:-.3 .64:1.4 .84:1.1 1.0:0", 0.006), fin=".09:20 .22:-36 .34:10 .53:26 .66:-50 .74:-20 .82:-48 1.0:0", finfar=".22:28 .34:-8 .53:-18 .66:38 .74:14 .82:36 1.0:0", **both("mouth", ".22:.15 .45:-.08 .64:.3 .84:.2 1.0:0"), gape=".15:0 .22:.7 .4:.1 .55:0 .65:1 .84:.8 .98:0", lid=".16:0 .22:.6 .4:0 .6:0 .68:.8 .86:.8 .96:0")
    # Sussulta: hic! Gonfio e dritto come un riccio in un attimo, poi deglutisce.
    do("sussulta", x=".06:-10 .26:-6 .6:0", y=".06:13 .2:2 .32:4 .6:0", roll=".06:-13 .2:-3 .3:-7 .6:0", puff=".05:.3 .22:.22 .4:.02 .6:0", **quills(".05:1.4 .24:.9 .44:-.1 .6:0"), **wide(".05:.26 .3:.12 .5:0"), **both("mouth", ".05:.24 .2:0 .32:-.18 .46:0"), gape=".03:0 .07:.9 .18:0", tail=".06:26 .2:-12 .36:4 .6:0", **fan(".06:-.3 .2:.5 .45:0"), fin=".06:-46 .24:0 .4:0", finfar=".06:34 .24:0", lid=".3:0 .37:1 .45:0")
    afloat(made, 20.0, spine=[("tail1", 5.0, 0.1), ("up", 5.0, 0.3), ("low", 4.0, 0.36)], waves={"fermo": (3, 0.6), "stanco": (2, 0.5), "pronto": (2, 0.5), "": (1, 0.0)}, bob=0.0)
    return stride(made, cammina=62.0, corre=160.0, galoppa=280.0)

