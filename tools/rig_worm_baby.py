"""I gesti di Lombrillo, il cucciolo: tondo, testone, curioso di tutto. Si drizza sulla coda per vedere, casca di faccia
quando picchia, si tuffa a testa in giu' nella terra e resta con la coda per aria. La schiena e' quella di rig_worm_spine."""

import numpy as np

from rig_worm_spine import book, gait, rising

TAU = 2 * np.pi
sin = lambda p, times=1, shift=0.0: np.sin(TAU * (p * times - shift))


def clips(w):
    made, do = book(w)
    # Respira, guarda da una parte, poi si allunga a vedere meglio; la coda batte due colpetti.
    do("fermo", 3.4, loop=True, planted=True, front=lambda p: 1.5 * sin(p, 2) - 5 * max(sin(p, 1, 0.3), 0) ** 2, head=lambda p: 3 * sin(p, 2, 0.1) + 9 * max(sin(p, 1, 0.55), 0) ** 3, puff=lambda p: 0.022 * sin(p, 2, 0.2),
       y=0, body_y=lambda p: 1.4 + 1.2 * sin(p, 2, 0.05) + 0.5 * sin(p, 1, 0.3), tail=".5:4 1.5:0 1.7:26 1.86:2 2.02:24 2.2:0 3:4", bolt=lambda p: 7 * sin(p, 2, 0.25), lid="1.2:0 1.27:1 1.36:0 2.7:0 2.77:1 2.86:0")
    made["striscia"] = gait(w, 0.95, {"f1": 0.0, "ff1": 0.42, "f2": 0.3, "f3": 0.64}, 0.62, 24.0, 9.0, y=lambda p: 1.5 * sin(p, 2, 0.05), arch=lambda p: 16 + 15 * sin(p, 1, 0.1), front=lambda p: -3 + 5 * sin(p, 1, 0.45),
                            head=lambda p: 7 * sin(p, 1, 0.7), tail=lambda p: 14 * sin(p, 1, 0.5), bolt=lambda p: 11 * sin(p, 1, 0.75), body_x=lambda p: 3 * sin(p, 1, 0.3), long=lambda p: -0.05 * sin(p, 1, 0.1), lid=".5:0 .56:.9 .63:0")
    made["scivola"] = gait(w, 0.52, {"f1": 0.0, "ff1": 0.4, "f2": 0.28, "f3": 0.62}, 0.52, 27.0, 11.0, y=lambda p: 1.5 + 1.6 * sin(p, 1, 0.1) + 1.3 * sin(p, 2, 0.3), arch=lambda p: 20 + 22 * sin(p, 1, 0.1), front=lambda p: 7 + 7 * sin(p, 1, 0.45),
                           head=lambda p: -4 + 8 * sin(p, 1, 0.75), tail=lambda p: 8 + 18 * sin(p, 1, 0.55), bolt=lambda p: -14 + 13 * sin(p, 1, 0.8), body_x=lambda p: 4 + 4 * sin(p, 1, 0.3), long=lambda p: 0.02 - 0.08 * sin(p, 1, 0.1))
    # A balzi: la schiena si gonfia come un ponte, poi scatta dritta.
    made["balzella"] = gait(w, 0.31, {"f1": 0.80, "ff1": 0.86, "f2": 0.02, "f3": 0.08}, 0.21, 60.0, 13.0, 22.0, lift=lambda p: 16 + 14 * sin(p, 1, 0.18), y=lambda p: 17 + 15 * sin(p, 1, 0.18), arch=lambda p: 24 + 40 * sin(p, 1, 0.92), front=lambda p: 2 - 12 * sin(p, 1, 0.1),
                            tilt=lambda p: 7 * sin(p, 1, 0.42), head=lambda p: -4 + 12 * sin(p, 1, 0.3), tail=lambda p: 10 + 24 * sin(p, 1, 0.45), bolt=lambda p: -20 + 18 * sin(p, 1, 0.5), body_x=lambda p: 4, long=lambda p: 0.03 - 0.12 * sin(p, 1, 0.92))
    # Testata: si drizza sulla coda, vacilla, e si lascia cadere di faccia. Poi un altro colpetto col mento.
    do("testata", front=".14:14 .31:-46 .37:-50 .46:26 .55:20 .62:-14 .7:22 .84:14 1.06:-3", head=".14:8 .31:0 .38:-6 .46:24 .55:16 .62:-8 .7:20 .84:8", tail=".14:-10 .32:26 .46:-14 .52:44 .62:6 .7:30 .9:-4", tilt=".32:-8 .46:6 .6:0 .7:4",
       x=".14:-6 .33:-10 .38:-8 .46:20 .8:17", squash=".14:.1 .3:-.08 .46:-.04 .49:.16 .56:.04 .7:.1 .8:0", bolt=".14:8 .3:-14 .4:-40 .5:46 .62:-16 .72:34 .95:-8", lid=".12:.5 .3:.1 .42:.3 .47:1 .57:.8 .63:.3 .7:1 .86:.7 1:0", reach=".46:8 .6:2 .7:6")
    # Piomba: si schiaccia come una molla, salta dritto, si gira e si pianta di testa nella terra; la coda sventola, poi casca.
    do("piomba", tilt=".18:4 .3:-18 .42:-40 .54:0 .66:62 .8:66 .88:58 1.02:14 1.18:0", front=".18:10 .3:-16 .42:-10 .56:12 .67:10 .88:12 1.05:-10", head=".18:12 .32:-16 .54:8 .67:-14 .9:-10 1.05:14 1.2:-4", y=".22:0 .3:12 .46:74 .54:70 .68:0 .72:0",
       squash=".2:.26 .29:.1 .34:-.12 .5:-.04 .68:.12 .76:0 1.04:.14 1.15:0", x=".2:-8 .34:-2 .54:14 .68:22 .9:18 1.1:4", tail=".2:-14 .34:-22 .52:10 .68:-10 .74:30 .8:-14 .86:26 .94:-4 1.06:24", bolt=".2:12 .36:34 .54:-26 .68:24 .9:8 1.06:-26", lid=".18:.4 .32:0 .6:.5 .68:1 .9:1 1.04:.5 1.16:0")
    # Scossa: si pianta con la pancia, la saetta va indietro, e tutto il corpo da' una frustata in avanti; poi gli resta il tremito addosso.
    do("sparge", front=".22:-26 .27:-28 .34:18 .5:14 .7:4 .95:-2", head=".22:-4 .28:-6 .34:22 .5:12 .75:0", bolt=".12:14 .22:-34 .28:-38 .34:52 .4:40 .52~.74:12:6 .95:-8", arch=".22:-18 .28:-18 .34:18 .6:8", tail=".22:24 .3:28 .36:-16 .52:12 .8:-4",
       x=".22:-10 .28:-10 .34:14 .55:10 .95:0", squash=".2:.08 .3:.12 .36:-.05 .5:.03", crouch=".2:6 .6:4 .95:0", lid=".16:.8 .29:.8 .33:0 .66:0 .72:.9 .82:0", s1_y=".38~.62:0:1.6")
    # Posa: si china davanti, alza il sedere e batte la coda a terra.
    do("posa", front=".12:-6 .24:22 .34:16 .5:12 .8:0", tilt=".12:-3 .23:20 .27:22 .34:-7 .42:-3 .6:0", head=".12:-6 .24:-18 .34:-12 .48:-20 .9:0", s3=".14:6 .24:22 .28:24 .34:-6 .5:0", tail=".12:-10 .24:52 .28:58 .34:-34 .42:-10 .5:-22 .7:6 .95:0",
       squash=".24:.04 .34:.14 .42:0 .5:.05", x=".24:8 .34:4 .6:2", bolt=".12:-8 .25:20 .34:-26 .46:18 .62:-8", lid=".1:0 .2:.3 .32:.4 .35:1 .46:.6 .56:0")
    # Chiama: su dritto sulla coda, la saetta tesa al cielo, e dondola.
    do("chiama", front=".12:12 .28:-48 .42:-38 .56:-52 .7:-40 .86:-50 1.1:-4", head=".12:10 .28:4 .42:10 .56:-4 .7:10 .86:0 1.1:6", bolt=".12:12 .3:22 .34~.86:18:9:.05 1.05:-14", tail=".12:-8 .28:16 .42:4 .56:20 .7:6 .86:16 1.05:-6",
       tilt=".28:-3 .42:2 .56:-4 .7:2 .86:-3 1.1:0", x=".12:-4 .3:-12 .9:-10", puff=".28:.02 .42:.05 .56:.01 .7:.05 .86:.02", squash=".14:.1 .26:-.08 .86:-.08 1.02:.1", lid=".1:.5 .22:0 .4:0 .5:.8 .8:.8 .9:0")
    # Incita: si gonfia tutto, trattiene, e sbotta in un saltello scodinzolando.
    do("sboccia", puff=".2:.12 .48:.17 .55:.02 .66:-.02 .9:.02", arch=".2:18 .48:26 .57:-34 .7:-20 .84:12 .98:-10 1.12:6", front=".2:10 .48:14 .57:-26 .72:-10 .84:4 .98:-8", head=".2:12 .48:14 .57:-20 .84:6 1:-8 1.2:0", y=".5:0 .6:30 .66:28 .8:0 .86:0 .95:9 1.03:0",
       squash=".46:.08 .54:-.1 .7:0 .81:.14 .92:-.03 1.03:.06 1.15:0", tail=".2:-12 .48:-20 .58:40 .68:8 .78:38 .88:6 .98:34 1.08:4 1.2:18", bolt=".2:10 .48:26 .58:-30 .72:20 .86:-20 1:14 1.15:-6", lid=".16:.4 .3:1 .5:1 .56:0 .9:0 .96:1 1.12:1 1.22:0")
    # Colpito: vola all'indietro tutto accartocciato, la saetta gli frusta davanti, e resta gobbo un momento.
    do("colpito", x=".07:-20 .2:-26 .4:-16 .58:-5", arch=".07:-22 .16:58 .32:44 .5:14", front=".06:-34 .16:20 .32:24 .5:6", head=".06:-10 .15:34 .32:26 .5:4", tilt=".06:-12 .18:4 .34:6 .5:0", squash=".06:-.06 .16:.12 .34:.08 .5:0", tail=".07:-26 .18:-30 .34:-24 .52:10",
       y=".06:8 .15:0", bolt=".05:-20 .14:60 .26:26 .4:36 .56:-6", lid=".04:1 .46:1 .56:0")
    # Schiva: si spiaccica a terra come una frittella e schizza indietro.
    do("schiva", squash=".04:-.05 .13:.42 .3:.4 .38:.1 .44:-.08 .5:0", x=".05:4 .14:-26 .36:-32 .5:-6", front=".05:-10 .13:26 .3:22 .4:-12", head=".05:-8 .13:-20 .3:-18 .42:8", reach=".13:20 .3:18 .42:0", nod=".13:44 .3:44 .4:4", crouch=".13:14 .32:14 .42:0", tail=".13:-34 .3:-26 .42:18",
       bolt=".06:10 .14:44 .3:36 .42:-22", lid=".08:.2 .14:1 .28:1 .38:0", splay=".13:20 .32:20 .42:0")
    # Balza: si inarca a ponte e scatta in aria piegato all'insu', con la testa e la coda che quasi si toccano.
    do("balza", arch=".1:46 .15:40 .26:-48 .34:-42 .42:14 .5:20 .62:0", y=".09:0 .16:18 .26:46 .32:42 .42:0", squash=".1:.06 .17:-.1 .4:.02 .45:.18 .56:0", front=".1:8 .26:-18 .42:8 .56:0", tail=".1:-18 .26:36 .36:20 .46:-8 .56:10", head=".1:10 .26:-14 .44:12 .58:0", bolt=".1:14 .2:30 .32:-26 .46:26 .6:-6", lid=".1:.5 .18:0 .4:.4 .45:1 .54:0")
    # Cade: si drizza, gli occhi si chiudono, e viene giu' di fianco con la guancia a terra; la coda arriva per ultima.
    do("cade", front=".1:-36 .22:-42 .37:34 .43:24 .5:14 1:14", head=".1:-6 .22:0 .37:34 .46:58 .54:52 1:54", reach=".22:0 .37:6 .5:8 1:8", nod=".22:0 .37:14 .46:18 .53:14 1:16", tilt=".1:-4 .3:0 .37:10 .5:0", tail=".1:20 .24:6 .37:40 .44:56 .58:-20 .66:-10 1:-22", s3=".37:14 .44:18 .56:0 1:0",
       x=".1:-10 .22:-10 .37:6 1:4", squash=".37:.1 .44:.06 .56:.26 .64:.2 1:.23", lid=".08:.8 .16:.3 .26:1 1:1", bolt=".1:-14 .24:10 .37:-30 .46:46 .56:20 .66:34 1:36", splay=".4:14 1:18", crouch=".3:0 .5:16 1:16")
    made["si_rialza"] = rising(w, made["cade"], 1.15, leave={"": ".34~.74", "s4": ".1~.3", "s5": ".1~.3", "s3": ".08~.3", "lid_near": ".2~.32", "lid_far": ".24~.36"}, arch=".22:0 .42:44 .62:20 .74:-16 .9:0", tail=".2:22 .4:-6 .6:12 .85:-10 1:6", x=".4:-10 .8:-4",
                               head=".3:-10 .5:14 .72:-14 .8:12 .87:-10 .94:7 1.01:-4", bolt=".5:20 .72:-26 .8:26 .87:-20 .94:14 1.02:-6", lid=".5:0 .72:.9 .92:.9 1:0", squash=".6:.06 .74:-.05 .9:0")
    # Stanco: la testa gli e' scivolata avanti e il mento tocca terra; tira su il fiato con tutta la schiena.
    do("stanco", 1.3, loop=True, front=lambda p: 34 - 3 * sin(p), s1=10, head=lambda p: -22 - 3 * sin(p, 1, 0.12), reach=10, nod=lambda p: 34 - 2 * sin(p), arch=lambda p: 10 + 5 * sin(p, 1, 0.05) + 4 * sin(p, 2, 0.12), squash=lambda p: 0.13 - 0.045 * sin(p) - 0.035 * sin(p, 2, 0.1), puff=lambda p: 0.03 + 0.03 * sin(p), tail=lambda p: -26 + 4 * sin(p, 1, 0.2),
       bolt=lambda p: 84 + 6 * sin(p, 1, 0.3), lid=lambda p: 0.72 + 0.12 * sin(p, 1, 0.5), crouch=8)
    # Teme: si appallottola con la testa ritirata, la saetta davanti agli occhi, e trema.
    do("teme", 1.2, loop=True, arch=lambda p: 26 + 3 * sin(p) + 1.2 * sin(p, 12), front=lambda p: -24 + 2 * sin(p), head=lambda p: 30 + 2.2 * sin(p, 12, 0.2), nod=16, reach=-8, squash=lambda p: 0.14 + 0.03 * sin(p), x=lambda p: -14 + 1.3 * sin(p, 12), tail=lambda p: -40 + 5 * sin(p, 12, 0.4), bolt=lambda p: -46 + 5 * sin(p, 12, 0.1),
       lid="0:0 .5:0 .56:1 .66:1 .72:0 1.2:0")
    # Pronto: giu' davanti, su dietro, e il sedere che freme.
    do("pronto", 0.5, loop=True, front=lambda p: 20 + 2 * sin(p), head=lambda p: -20 - 3 * sin(p, 1, 0.2), tilt=lambda p: 5 + 2.2 * sin(p, 1, 0.1) + 1.4 * sin(p, 2, 0.3), s3=lambda p: 14 + 5 * sin(p, 1, 0.05), tail=lambda p: 34 + 24 * sin(p, 1, 0.3), bolt=lambda p: -8 + 8 * sin(p, 1, 0.4), x=lambda p: 4 + 2.5 * sin(p, 1, 0.15), squash=lambda p: 0.05 + 0.03 * sin(p))
    # Esulta: un salto a U, e atterra scodinzolando.
    do("esulta", y=".08:0 .22:40 .3:36 .42:0", arch=".08:30 .2:-52 .32:-40 .44:20 .56:-8", front=".08:14 .2:-24 .42:8 .54:-6", head=".08:12 .22:-8 .42:10 .54:-4", tail=".08:-16 .18:44 .27:4 .36:44 .45:2 .54:26", bolt=".08:18 .2:-30 .3:20 .42:-20 .54:10", squash=".08:.16 .16:-.12 .4:0 .45:.16 .56:0", lid=".14:0 .2:1 .5:1 .6:0")
    # Trionfa: saltella, poi si drizza sulla coda piu' in alto che puo'.
    do("trionfa", y=".08:0 .2:28 .26:26 .36:0 .42:0 .56:0", arch=".08:30 .2:-46 .36:22 .46:0", front=".08:14 .2:-26 .36:16 .52:-50 .64:-40 .76:-54 .88:-42 .98:6", head=".08:10 .2:-4 .36:14 .52:-4 .64:8 .76:-6 .9:8 1:6", tail=".08:-14 .2:40 .36:-6 .52:22 .64:36 .76:14 .88:34 1:0", bolt=".08:16 .2:-26 .36:26 .52:-34 .64:22 .76:-24 .88:20 1:-6",
       squash=".08:.16 .16:-.1 .38:.18 .5:-.1 .64:.02 .76:-.1 .9:.02 .98:.12", x=".36:0 .52:-10 .88:-10 1.02:0", lid=".16:0 .2:.9 .4:.9 .48:0 .62:0 .68:1 .9:1 .98:0")
    # Sussulta: si drizza di botto con la saetta ritta, poi si fa piccolo.
    do("sussulta", front=".07:-42 .16:-32 .3:20 .46:12", head=".07:-4 .3:16 .48:4", arch=".08:-24 .28:36 .46:16", bolt=".06:44 .16:50 .3:16 .46:20", tail=".07:30 .3:-30 .48:-10", x=".07:-12 .3:-15 .46:-7", squash=".07:-.1 .28:.1 .46:.04", y=".07:9 .15:0", lid=".18:0 .24:.9 .36:.9 .44:0")
    return made
