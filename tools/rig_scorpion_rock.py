"""Sassorpio: un sasso che ogni tanto si ricorda di essere uno scorpione. Il corpo e' di pietra e non si piega: dondola, si
stacca appena da terra e ricasca. Tutto quello che ha da dire lo dice con la coda, che e' svelta quanto lui e' lento. Quando
ha paura chiude gli occhi, si mette la coda sopra e fa il sasso."""

import numpy as np

from rig_four import TAU, book, follow, gait, layers, rise, scaled
from rig_moves import wave

STING = {"t1": 44.0, "t2": 24.0, "t3": 4.0, "t4": -10.0, "t5": -16.0}      # 1 = il pungiglione arriva davanti al muso
CURL = {"t1": -6.0, "t2": -8.0, "t3": -10.0, "t4": -14.0, "t5": -22.0}     # 1 = si srotola all'indietro, carica
WRAP = {"t1": 30.0, "t2": 22.0, "t3": 16.0, "t4": 6.0, "t5": 4.0}          # 1 = si posa sul dorso, a coprirlo
LIMP = {"t1": -46.0, "t2": -34.0, "t3": -12.0, "t4": 6.0, "t5": 12.0}      # 1 = stesa per terra, dietro


def clips(r):
    made, do = book(r)
    # Fermo: e' un sasso. Solo la coda si guarda attorno, e a meta' da' un colpetto a vuoto; gli occhi la seguono.
    do("fermo", 5.0, loop=True, squash=wave(0.008, 0.0, 2), lid="1.0:0 1.06:1 1.12:0 1.2:1 1.27:0 3.9:0 3.97:1 4.05:0", roll="2.2:0 2.5:-2 2.72:3 3.0:0", fn_g="0:0 3.4:0 3.5:7 3.6:0 3.7:6 3.8:0",
       **layers(follow({"t1": 7.0, "t2": 8.0, "t3": 8.0, "t4": 9.0, "t5": 12.0}, wave(1.0, 0.0, 1), 0.05), follow(STING, "0:0 2.1:0 2.5:-.12 2.66:.42 2.8:.2 3.3:0", 0.02)))
    # Cammina dondolando da una parte e dall'altra, come un sasso che qualcuno spinge: si appoggia di qua, tira avanti le chele di la'.
    tock = lambda p: np.sin(TAU * p) * (1 + 0.35 * np.cos(2 * TAU * p))
    made["cammina"] = gait(r, 0.92, (0.0, 0.5, 0.5, 0.0), 0.62, 15.0, (6.0, 7.0), curl=(6.0, 9.0), roll=lambda p: 3.4 * tock(p), y=lambda p: 2.6 * abs(np.sin(TAU * p)), lid=0.0, **follow({"t1": 6.0, "t2": 6.0, "t3": 5.0, "t4": 6.0, "t5": 8.0}, lambda p: -tock(p - 0.12), 0.03))
    # Corre: sempre un sasso, ma a saltelli, uno dietro l'altro, e la coda fa da bilanciere.
    hop = lambda p: max(np.sin(TAU * p), -0.12)
    made["corre"] = gait(r, 0.34, (0.0, 0.08, 0.1, 0.04), 0.4, 26.0, (7.0, 8.0), curl=(8.0, 10.0), lift=lambda p: 2.0, y=lambda p: 8.0 * hop(p - 0.42), roll=lambda p: 4.0 + 3.4 * np.sin(TAU * (p - 0.1)), squash=lambda p: 0.05 * max(np.sin(TAU * (p + 0.12)), 0.0), **follow({"t1": 10.0, "t2": 8.0, "t3": 6.0, "t4": 5.0, "t5": 9.0}, lambda p: 0.9 * np.sin(TAU * (p - 0.02)) - 0.3, 0.04))
    made["galoppa"] = gait(r, 0.27, (0.0, 0.08, 0.1, 0.04), 0.17, 34.0, (8.0, 9.0), curl=(9.0, 12.0), lift=lambda p: 5.0, y=lambda p: 4.0 + 10.0 * hop(p - 0.4), roll=lambda p: 6.0 + 4.0 * np.sin(TAU * (p - 0.1)), squash=lambda p: 0.05 * max(np.sin(TAU * (p + 0.14)), 0.0), **follow({"t1": 10.0, "t2": 8.0, "t3": 6.0, "t4": 5.0, "t5": 9.0}, lambda p: 0.9 * np.sin(TAU * (p - 0.02)) - 0.8, 0.04))
    # Il colpo: il sasso si inclina indietro, la coda passa sopra e pianta il pungiglione. Resta incastrato: tira, tira, si stacca.
    do("morde", x=".3:-6 .46:7 .74:5 .84:-3 1.02:0", rear=".12:0 .32:9 .45:-4 .56:-3 .62:1 .68:-2 .74:2 .82:7 .95:0", y=".3:2 .46:-2 .8:1 1.0:0", squash=".34:-.02 .47:.06 .56:.02 .8:0", lid=".4:0 .45:1 .54:.3 .6:1 .68:.4 .73:1 .82:0", fn_g=".32:-9 .46:4 .8:0", ff_g=".32:-7 .46:3 .8:0", fn_y=".12:0 .32:5 .44:0", ff_y=".12:0 .32:5 .44:0",
       **layers(follow(CURL, ".08:.2 .32:1.2 .42:0", 0.008), follow(STING, ".3:0 .36:.1 .46:1.12 .56:1.0 .62:1.06 .68:.98 .74:1.05 .8:.3 .88:-.2 .98:.1 1.05:0", 0.006)))
    # Piomba: un sasso che salta sta su poco e viene giu' tanto. La coda arriva dopo di lui.
    do("piomba", rear=".28:6 .4:12 .56:4 .66:0", kneel=".54:0 .62:8 .68:0", y=".3:-2 .42:10 .56:14 .64:4 .68:-3 .74:4 .8:-2 .88:0", squash=".12:.02 .29:.11 .36:-.05 .6:-.04 .68:.15 .74:.03 .8:.09 .9:.05 1.1:0", x=".3:-4 .5:4 .7:6 .95:3 1.2:0", front=".3:0 .35:1 .6:1 .67:0 .7:0 .73:1 .78:0", back=".3:0 .36:1 .6:1 .67:0 .7:0 .73:1 .78:0", fn_g=".32:0 .46:-10 .66:0", ff_g=".32:0 .46:-8 .66:0", lid=".6:0 .67:1 .9:1 1.0:0",
       **layers(follow(CURL, ".29:1.0 .5:1.3 .62:.6 .7:0", 0.008), follow(STING, ".56:0 .7:.2 .8:1.1 .92:.95 1.02:.4 1.16:-.1 1.26:0", 0.01)))
    # Soffia: un colpo di coda dal basso, come una catapulta: il sasso si pianta e gli parte un ciottolo.
    do("soffia", kneel=".1:0 .24:5 .34:-2 .5:0", rear=".3:0 .36:6 .46:2 .6:0", x=".24:3 .35:-6 .5:-3 .8:0", squash=".24:.07 .34:-.02 .44:.02 .6:0", y=".34:2 .42:0", lid=".12:.4 .26:.4 .34:1 .46:0", fn_g=".24:5 .35:-8 .6:0", ff_g=".24:4 .35:-6 .6:0",
       **layers(follow(CURL, ".12:.6 .25:1.7 .31:1.6 .36:-.4 .5:.2 .7:0", 0.006), follow(STING, ".28:0 .36:.75 .44:.5 .56:.62 .8:.1 .95:0", 0.008)))
    # Posa: il pungiglione scende piano davanti, tocca, spinge tre volte. Il sasso guarda.
    do("posa", kneel=".28:4 .7:4 .92:0", squash=".3:.05 .7:.05 .9:0", lid=".3:.45 .72:.45 .86:0", x=".3:-2 .7:-2 .9:0", **layers(follow(STING, ".08:-.05 .27:.95 .34:1.12 .42:.98 .5:1.12 .58:.98 .66:1.1 .76:.8 .96:0", 0.004)))
    # Chiama: la coda dritta in cielo vibra come un sonaglio, e il sasso batte le chele.
    clack = " ".join(f"{t:.2f}:9 {t + 0.07:.2f}:0" for t in (0.36, 0.5, 0.64, 0.78))
    do("chiama", y=".1:-1 .28:2 .84:2 1.05:0", rear=".28:5 .84:5 1.05:0", squash=".12:.05 .28:-.03 .84:-.03 1.02:.05 1.18:0", lid=".28:1 .84:1 1.0:0", fn_g=f".3:0 {clack}", ff_g=f".34:0 {clack}", fn_y=".28:5 .84:5 1.0:0", ff_y=".28:5 .84:5 1.0:0",
       **layers(follow({"t1": -4.0, "t2": -14.0, "t3": -22.0, "t4": -26.0, "t5": -20.0}, ".08:-.2 .28:1 .84:1 1.06:-.2 1.2:0", 0.008), {"t3": ".3~.84:0:4:.03", "t4": ".3~.84:0:7:.03", "t5": ".3~.84:0:10:.03"}))
    # Incita: bussa con la coda sul proprio dorso. Toc, toc... toc toc toc.
    knock = "0:0 .18:-.4 .3:-.3 .5:.1 .56:.95 .62:.6 .72:.95 .78:.6 .9:.95 .95:.7 1.0:.95 1.05:.7 1.1:.95 1.3:0"
    do("incita", squash=".5:0 .57:.06 .64:.01 .73:.06 .8:.01 .91:.06 .96:.03 1.01:.06 1.06:.03 1.11:.06 1.2:0", lid=".54:0 .58:.8 .64:0 .71:.8 .8:0 .9:.8 1.12:.8 1.2:0", roll=".5:-2 .6:2 .73:-2 .91:2 1.01:-2 1.12:1 1.25:0", **layers(follow(WRAP, knock, 0.006), {"t4": scaled(knock, 34.0), "t5": scaled(knock, 30.0)}))
    # Colpito: non fa una piega. Suona a pietra, trema, e la coda ci mette un po' a smettere.
    do("colpito", 0.9, x=".05:-8 .16:-7 .4:-3 .7:0", roll=".05:-6 .14:3 .22:-3 .3:2 .38:-1 .46:0", squash=".05:.05 .16:0", lid=".04:1 .4:1 .5:0", fn_g=".06:-7 .2:0", ff_g=".06:-6 .2:0", **layers(follow({"t1": 16.0, "t2": 14.0, "t3": 12.0, "t4": 10.0, "t5": 12.0}, ".07:1 .16:-.8 .25:.6 .34:-.45 .43:.3 .52:-.2 .62:.1 .72:0", 0.012)))
    # Schiva: fa il sasso. Si appiattisce, occhi chiusi, coda posata sul dorso: non c'e' nessuno.
    do("schiva", squash=".09:.13 .14:.11 .33:.11 .46:0", lid=".06:1 .36:1 .45:0", fn_x=".09:-6 .33:-6 .46:0", ff_x=".09:-5 .33:-5 .46:0", hn_x=".09:5 .33:5 .46:0", mn_x=".09:4 .33:4 .46:0", **layers(follow(WRAP, ".11:1.05 .16:.95 .33:.95 .5:0", 0.002), {"t4": ".11:34 .33:34 .5:0", "t5": ".12:30 .33:30 .5:0"}))
    do("balza", y="0:-1 .1:4 .24:8 .36:2 .42:-2 .48:2 .54:0", squash="0:.1 .1:-.04 .34:-.03 .43:.12 .5:.03 .6:0", roll="0:0 .12:-5 .3:4 .42:0", front="0:0 .06:1 .34:1 .41:0", back="0:0 .06:1 .34:1 .41:0", lid=".38:0 .43:1 .5:0", **layers(follow(CURL, "0:.6 .14:1.0 .32:.3 .45:-.9 .56:.3 .66:0", 0.004)))
    # Cade: la coda per prima. Si ammoscia un pezzo alla volta, tira indietro il sasso, che dondola e si ferma storto.
    do("cade", x=".06:-5 .5:-4 1.0:-4", roll=".06:-7 .16:4 .34:-9 .5:-3 .62:-7 .74:-4 1.0:-5", squash=".06:.04 .2:0 .4:.06 .56:.12 .7:.09 1.0:.1", y="1.0:0", lid=".05:1 .14:.3 .3:.5 .5:1 1.0:1", fn_x=".3:0 .6:-7 1.0:-7", ff_x=".3:0 .6:-7 1.0:-7", fn_g=".3:0 .6:4 1.0:4", hn_x=".3:0 .6:5 1.0:5",
       **layers(follow(LIMP, ".08:-.1 .2:.15 .36:.6 .5:1.08 .6:.9 .7:1.02 1.0:1", 0.02)))
    # Si rialza: prima un occhio, poi la coda si arrotola un anello dopo l'altro, e infine il sasso si raddrizza con un colpetto.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.36, 0.78), lid=".1:0 .16:-.8 .24:0 .3:-1 .5:-1 .62:0 1.0:0 1.05:1 1.12:0", roll=".7:4 .8:-3 .9:1 1.0:0", squash=".6:.02 .82:-.03 .92:.05 1.02:0", **follow({"t1": 8.0, "t2": 10.0, "t3": 12.0, "t4": 14.0, "t5": 18.0}, ".4:0 .7:.8 .86:-.8 .98:.4 1.12:0", 0.012))
    # Stanco: pende da una parte e la coda si appoggia per terra. Impaurito: il sasso, ma trema. Pronto: la coda sceglie dove.
    do("stanco", 3.2, loop=True, squash=wave(0.02, 0.0, 1, 0.07), roll=wave(0.8, 0.2, 1, -4.0), lid="0:.55 1.2:.75 1.5:1 1.7:1 1.9:.55", **layers(follow(LIMP, wave(0.05, 0.1, 1, 0.62), 0.03)))
    do("teme", 1.1, loop=True, squash=0.1, x=lambda p: 0.9 * np.sin(TAU * 14 * p), lid="0:1 .5:1 .56:.35 .74:.35 .8:1", fn_x=-6.0, ff_x=-5.0, hn_x=4.0, **layers(follow(WRAP, lambda p: 0.95 + 0.03 * np.sin(TAU * 14 * p)), {"t4": 34.0, "t5": 30.0}))
    do("pronto", 1.2, loop=True, kneel=wave(1.0, 0.0, 2, 3.0), squash=wave(0.015, 0.2, 2, 0.03), lid=0.25, fn_g=wave(4.0, 0.0, 2), ff_g=wave(4.0, 0.4, 2), **layers(follow(CURL, lambda p: 0.7 + 0.25 * np.sin(TAU * p), 0.03), follow(STING, lambda p: 0.14 + 0.12 * np.sin(2 * TAU * p + 1.0), 0.03)))
    # Contento: due saltelli da sasso. Vinto: gira la coda come un lazo e la pianta per terra, ritta.
    do("esulta", y=".1:0 .17:9 .27:-1 .36:12 .47:-2 .54:0", squash=".09:.08 .16:-.04 .27:.1 .35:-.04 .47:.11 .58:0", front=".09:0 .12:1 .23:1 .27:0 .29:0 .32:1 .43:1 .47:0", back=".09:0 .12:1 .23:1 .27:0 .29:0 .32:1 .43:1 .47:0", lid=".1:0 .16:1 .5:1 .58:0", roll=".17:5 .27:0 .36:-5 .47:0", **layers(follow({"t1": 12.0, "t2": 12.0, "t3": 12.0, "t4": 12.0, "t5": 16.0}, ".09:.5 .17:-.8 .27:.8 .36:-1 .48:.7 .6:0", 0.008)))
    do("trionfa", squash=".1:.05 .56:.03 .68:.1 .78:-.02 1.0:0", rear=".3:3 .56:4 .68:-3 .78:0 1.0:3", lid=".62:0 .68:1 .78:.2 .9:1 1.06:1", fn_g=".68:5 .8:0", y=".68:-1 .74:3 .82:0",
       **layers(follow({"t1": 20.0, "t2": 18.0, "t3": 16.0, "t4": 14.0, "t5": 16.0}, ".08:-.6 .17:.9 .26:-.8 .35:.9 .44:-.8 .54:-.6 .7:0", 0.012), follow(STING, ".5:0 .58:-.1 .69:1.1 .76:1.0 .88:.1 1.0:-.2 1.12:-.2", 0.004), {"t4": ".8:0 .95:-20 1.12:-20", "t5": ".8:0 .95:-14 1.12:-14"}))
    do("sussulta", y=".08:6 .16:0", squash=".03:.04 .08:-.05 .17:.09 .3:0", front=".02:0 .05:1 .13:1 .16:0", back=".02:0 .05:1 .13:1 .16:0", lid=".07:0 .12:0 .18:1 .3:0", **layers(follow({"t1": -8.0, "t2": -16.0, "t3": -20.0, "t4": -22.0, "t5": -26.0}, ".06:1.1 .16:.8 .3:-.25 .42:0", 0.004)))
    return made
