"""Sassorpio: un sasso che ogni tanto si ricorda di essere uno scorpione. Il corpo e' di pietra e non si piega: dondola, si
stacca appena da terra e ricasca. Tutto quello che ha da dire lo dice con la coda, che e' svelta quanto lui e' lento. Quando
ha paura chiude gli occhi, si mette la coda sopra e fa il sasso."""

import numpy as np

from rig_four import TAU, book, follow, gait, layers, rise, scaled
from rig_moves import wave

STING = {"t1": 50.0, "t2": 26.0, "t3": 2.0, "t4": -14.0, "t5": -22.0}      # 1 = il pungiglione arriva davanti al muso
LONG = {"t1_lungo": 0.1, "t2_lungo": 0.14, "t3_lungo": 0.18, "t4_lungo": 0.18}      # nello scatto si allunga
CURL = {"t1": -6.0, "t2": -8.0, "t3": -10.0, "t4": -14.0, "t5": -22.0}     # 1 = si srotola all'indietro, carica
WRAP = {"t1": 30.0, "t2": 22.0, "t3": 16.0, "t4": 6.0, "t5": 4.0}          # 1 = si posa sul dorso, a coprirlo
HIDE = {"t1": 60.0, "t2": 28.0, "t3": -2.0, "t4": -4.0, "t5": 0.0}         # 1 = la palla davanti agli occhi, a coprirli
LIMP = {"t1": -123.0, "t2": 26.0, "t3": -16.0, "t4": -42.0, "t5": -24.0}   # 1 = stesa per terra, dietro, lunga


def clips(r):
    made, do = book(r)
    # Fermo: e' un sasso. Solo la coda si guarda attorno, e a meta' da' un colpetto a vuoto; gli occhi la seguono.
    do("fermo", 5.0, loop=True, squash=wave(0.008, 0.0, 2), lid="1.0:0 1.06:1 1.12:0 1.2:1 1.27:0 3.9:0 3.97:1 4.05:0", roll="2.2:0 2.5:-2 2.72:3 3.0:0", fn_g="0:0 3.4:0 3.5:7 3.6:0 3.7:6 3.8:0",
       **layers(follow({"t1": 7.0, "t2": 8.0, "t3": 8.0, "t4": 9.0, "t5": 12.0}, wave(1.0, 0.0, 1), 0.05), follow(STING, "0:0 2.1:0 2.5:-.12 2.66:.42 2.8:.2 3.3:0", 0.02)))
    # Cammina dondolando da una parte e dall'altra, come un sasso che qualcuno spinge: si appoggia di qua, si tira avanti, si ferma, di la'.
    tock = lambda p: np.sin(TAU * p) * (1 + 0.35 * np.cos(2 * TAU * p))
    heave = lambda p: np.sin(2 * TAU * p + 0.9) + 0.45 * np.sin(4 * TAU * p + 0.4)
    made["cammina"] = gait(r, 0.92, (0.0, 0.5, 0.5, 0.0), 0.62, 15.0, (8.0, 8.0), curl=(8.0, 10.0), roll=lambda p: 5.2 * tock(p), x=lambda p: 3.4 * heave(p), y=lambda p: 5.0 * abs(np.sin(TAU * p)) ** 1.6 - 1.0, squash=lambda p: 0.03 * np.cos(2 * TAU * p), lid=0.0, **follow({"t1": 8.0, "t2": 8.0, "t3": 7.0, "t4": 8.0, "t5": 10.0}, lambda p: -tock(p - 0.12), 0.03))
    # Corre: un sasso tirato a rimbalzello. Tocca, schizza via tenendo il muso alto, ripicchia di muso; la coda sventola dopo.
    skip = lambda p: abs(np.sin(np.pi * p)) ** 0.7
    slap = lambda p: np.exp(-((((p + 0.5) % 1.0) - 0.5) / 0.09) ** 2)
    made["corre"] = gait(r, 0.34, (0.0, 0.08, 0.1, 0.04), 0.4, 26.0, (7.0, 8.0), curl=(8.0, 10.0), lift=lambda p: 2.0, y=lambda p: 13.0 * skip(p - 0.18) - 2.0, roll=lambda p: 2.0 + 9.0 * slap(p - 0.2) - 6.0 * slap(p - 0.45), x=lambda p: 3.0 * np.sin(2 * TAU * p), squash=lambda p: 0.1 * slap(p - 0.2) - 0.03, **follow({"t1": 13.0, "t2": 11.0, "t3": 8.0, "t4": 7.0, "t5": 12.0}, lambda p: 0.9 * np.sin(TAU * (p - 0.02)) - 0.3, 0.04))
    made["galoppa"] = gait(r, 0.33, (0.0, 0.08, 0.1, 0.04), 0.15, 44.5, (8.0, 9.0), curl=(9.0, 12.0), lift=lambda p: 5.0, y=lambda p: 3.0 + 17.0 * skip(p - 0.1), roll=lambda p: 4.0 + 10.0 * slap(p - 0.12) - 8.0 * slap(p - 0.4), x=lambda p: 3.5 * np.sin(2 * TAU * p + 0.6), squash=lambda p: 0.11 * slap(p - 0.12) - 0.03, **follow({"t1": 12.0, "t2": 10.0, "t3": 8.0, "t4": 6.0, "t5": 11.0}, lambda p: 0.9 * np.sin(TAU * (p - 0.02)) - 0.9, 0.04))
    # Il colpo: il sasso si inclina indietro, la coda passa sopra e pianta il pungiglione. Resta incastrato: tira, tira, si stacca.
    stuck = ".3:0 .4:.2 .46:1.0 .56:.7 .62:1.15 .68:.75 .74:1.2 .8:.2 .9:0"
    do("morde", x=".3:-14 .46:14 .56:12 .62:3 .68:10 .74:-1 .82:-14 .95:-4 1.06:0", rear=".12:0 .32:17 .45:-6 .56:-5 .62:3 .68:-3 .74:5 .83:14 .95:-2 1.04:0", squash=".34:-.04 .47:.1 .56:.03 .62:-.03 .68:.03 .74:-.05 .84:0", lid=".4:0 .45:1 .54:.3 .6:1 .68:.4 .73:1 .82:0", fn_g=".32:-14 .46:6 .62:-8 .68:4 .74:-10 .84:0", ff_g=".32:-12 .46:5 .8:0",
       **layers(follow(CURL, ".08:.2 .32:1.5 .42:0", 0.008), follow(STING, ".3:0 .36:.1 .46:1.1 .56:1.0 .62:.96 .68:1.02 .74:.92 .8:.3 .88:-.3 .98:.15 1.05:0", 0.006), follow(LONG, stuck, 0.0)))
    # Piomba: un sasso che salta sta su poco e viene giu' tanto, di pancia. La coda arriva dopo di lui, e batte lei il secondo colpo.
    do("piomba", rear=".28:12 .4:26 .56:10 .66:0", kneel=".56:0 .63:9 .68:0", y=".28:-8 .42:26 .54:36 .62:20 .68:-14 .75:2 .81:-12 .9:-6 1.1:0", squash=".12:.04 .29:.16 .37:-.09 .6:-.06 .68:.22 .75:.03 .81:.13 .92:.05 1.12:0", x=".28:-10 .5:8 .7:12 .95:6 1.25:0", front=".3:0 .35:1 .6:1 .67:0", back=".3:0 .36:1 .6:1 .67:0", fn_g=".32:0 .46:-22 .66:0", ff_g=".32:0 .46:-18 .66:0", hn_g=".32:0 .46:14 .66:0", mn_g=".32:0 .46:12 .66:0", lid=".6:0 .67:1 .9:1 1.0:0",
       **layers(follow(CURL, ".29:1.0 .5:1.7 .62:.8 .72:0", 0.008), follow(STING, ".56:0 .7:.2 .81:1.08 .92:.95 1.04:.4 1.18:-.1 1.28:0", 0.01)))
    # Soffia: una catapulta. La coda si tira giu' dietro fino a terra, trema tesa, e scatta: il ciottolo parte e il sasso rincula.
    do("soffia", kneel=".1:0 .24:11 .34:0", rear=".3:0 .37:15 .46:6 .56:11 .72:0", x=".24:8 .36:-14 .5:-8 .56:-10 .85:0", squash=".24:.1 .34:-.05 .46:.04 .6:0", lid=".12:.4 .26:.5 .33:1 .42:1 .5:0", fn_g=".24:8 .36:-16 .7:0", ff_g=".24:6 .36:-14 .7:0",
       **layers(follow(CURL, ".12:1.4 .24:3.4 .27:3.2 .3:3.4 .36:-.4 .5:.2 .7:0", 0.004), follow(STING, ".28:0 .36:.8 .44:.5 .56:.66 .8:.1 .95:0", 0.006)))
    # Posa: il pungiglione scende piano davanti, tocca, e il sasso ci si appoggia sopra tre volte per farlo entrare.
    lean = ".12:-4 .27:-2 .34:9 .41:3 .5:10 .57:3 .66:11 .76:4 .9:-3 1.02:0"
    do("posa", x=lean, kneel=scaled(lean, 0.8), squash=".27:0 .34:.08 .41:.02 .5:.09 .57:.02 .66:.1 .78:0", lid=".3:.45 .6:.45 .66:1 .74:1 .84:0", **layers(follow(STING, ".1:-.15 .27:.95 .34:1.12 .42:.98 .5:1.12 .58:.98 .66:1.12 .76:.8 .96:0", 0.004), follow(LONG, ".27:.3 .7:.5 .9:0", 0.0)))
    # Chiama: si tira su in due strappi finche' la coda e' dritta in cielo, che vibra come un sonaglio, e batte le chele per aria.
    clack = lambda dt: " ".join(f"{t + dt:.2f}:16 {t + dt + 0.06:.2f}:-6" for t in (0.36, 0.5, 0.64, 0.76)) + " 1.0:0"
    do("chiama", rear=".06:-3 .14:9 .2:7 .3:20 .5:17 .7:20 .86:18 1.0:-4 1.1:0", x=".14:-4 .3:-8 .86:-8 1.02:4 1.14:0", squash=".06:.06 .16:-.03 .3:-.06 .84:-.06 1.01:.1 1.14:0", lid=".28:0 .36:.5 .8:.5 .92:0 1.0:1 1.08:0", fn_g=f".3:-10 {clack(0.0)}", ff_g=f".3:-10 {clack(0.07)}",
       **layers(follow({"t1": -4.0, "t2": -12.0, "t3": -18.0, "t4": -22.0, "t5": -16.0}, ".08:-.2 .15:.5 .2:.4 .3:1 .84:1 1.02:-.5 1.14:.15 1.24:0", 0.008), {"t3": ".3~.84:0:4:.03", "t4": ".3~.84:0:7:.03", "t5": ".3~.84:0:10:.03"}))
    # Incita: bussa con la coda sul proprio dorso, che rimbomba. Toc, toc... toc toc, TOC.
    knock = "0:0 .18:-.5 .3:-.4 .5:.0 .56:.95 .62:.5 .72:.95 .78:.4 .9:.95 .95:.6 1.0:.95 1.06:.2 1.13:1.0 1.36:0"
    do("incita", y=".5:0 .57:-6 .64:0 .73:-6 .8:1 .91:-6 .96:-2 1.01:-7 1.06:6 1.14:-11 1.24:2 1.34:0", squash=".5:-.02 .57:.09 .64:0 .73:.09 .8:-.01 .91:.09 .96:.02 1.01:.1 1.06:-.05 1.14:.17 1.24:-.02 1.34:0", lid=".54:0 .58:.8 .64:0 .71:.8 .8:0 .9:.8 1.02:.8 1.06:0 1.12:1 1.2:1 1.28:0", roll=".5:-4 .58:3 .73:-4 .91:4 1.01:-4 1.14:2 1.28:0", fn_g="1.0:0 1.06:-14 1.14:6 1.26:0", ff_g="1.0:0 1.06:-12 1.14:5 1.26:0", **layers(follow(WRAP, knock, 0.006), {"t4": scaled(knock, 34.0), "t5": scaled(knock, 30.0)}))
    # Colpito: suona a pietra. Va indietro tutto intero, si ribalta quasi sul sedere e dondola finche' non si posa.
    do("colpito", 0.9, x=".05:-20 .2:-17 .5:-8 .78:0", rear=".06:22 .15:17 .26:-5 .36:9 .46:-3 .56:3 .66:0", squash=".05:.07 .14:-.03 .26:.07 .36:0 .46:.04 .6:0", lid=".04:1 .42:1 .52:.4 .7:0", fn_g=".06:-26 .16:-16 .26:4 .4:0", ff_g=".06:-24 .16:-14 .26:4 .4:0", **layers(follow({"t1": 20.0, "t2": 18.0, "t3": 16.0, "t4": 14.0, "t5": 16.0}, ".07:1.2 .17:-.9 .27:.9 .37:-.6 .47:.4 .57:-.25 .67:.1 .78:0", 0.012)))
    # Schiva: fa il sasso. Si butta giu' piatto, chele larghe, e si mette la palla della coda davanti agli occhi: non c'e' nessuno.
    do("schiva", y=".09:-25 .14:-22 .33:-22 .42:2 .48:0", x=".09:-14 .33:-14 .47:0", squash=".09:.16 .14:.11 .33:.11 .42:-.03 .5:0", lid=".05:1 .34:1 .42:0", fn_x=".09:-14 .33:-14 .46:0", ff_x=".09:-6 .33:-6 .46:0", hn_x=".09:-14 .33:-14 .46:0", mn_x=".09:-14 .33:-14 .46:0", **layers(follow(HIDE, ".1:1.04 .15:.97 .33:1 .48:0", 0.002)))
    # Balza: si schiaccia, schizza in alto con le chele aperte e atterra come cade un sasso: una botta e basta.
    do("balza", y="0:-9 .08:6 .2:30 .3:22 .42:-10 .5:1 .58:-2 .64:0", squash="0:.13 .09:-.09 .34:-.05 .43:.18 .5:.01 .58:.04 .66:0", roll="0:4 .1:-12 .3:5 .42:3 .5:0", front="0:0 .06:1 .34:1 .41:0", back="0:0 .06:1 .34:1 .41:0", fn_g="0:0 .16:-20 .4:0", ff_g="0:0 .16:-18 .4:0", hn_g="0:0 .16:16 .4:0", lid=".36:0 .42:1 .5:0", **layers(follow(CURL, "0:-.8 .12:1.3 .3:.5 .44:-1.4 .54:.4 .66:0", 0.004)))
    # Cade: la coda per prima. Prova a tenerla su, si ammoscia un pezzo alla volta e si stende dietro; il sasso si tira indietro, poi
    # crolla in avanti sulla pancia, le chele scivolano larghe e gli occhi si chiudono.
    do("cade", x=".08:-8 .3:-10 .56:26 1.0:25", rear=".08:12 .18:6 .34:15 .44:4 .52:0", roll=".46:0 .56:9 .66:4 .78:6 1.0:6", y=".34:0 .55:-26 .63:-20 .72:-26 1.0:-25", squash=".08:.05 .2:0 .4:-.03 .55:.13 .64:.03 .74:.07 1.0:.06", lid=".05:1 .14:.2 .32:.5 .44:.3 .6:1 1.0:1", fn_x=".36:0 .56:10 1.0:10", ff_x=".36:0 .56:28 1.0:27", fn_g=".08:-12 .2:0 .34:-12 .56:8 1.0:6", ff_g=".08:-10 .2:0 .34:-10 .56:-6 1.0:-5", hn_x=".38:0 .58:11 1.0:11", mn_x=".38:0 .58:11 1.0:11", hn_y=".38:0 .48:7 .58:0", mn_y=".38:0 .48:7 .58:0",
       **layers(follow(LIMP, ".08:.1 .16:0 .3:.35 .42:.45 .6:1.05 .68:.95 .76:1.0 1.0:1", 0.012), follow(STING, ".08:.2 .16:-.1 .3:.1 .44:0", 0.01)))
    # Si rialza: prima un occhio, poi la coda si arrotola un anello dopo l'altro, e infine il sasso si stacca da terra con uno strappo.
    made["si_rialza"] = rise(r, made["cade"], 1.3, (0.42, 0.86), fn_y=".5:0 .62:6 .72:0 .8:5 .88:0", hn_y=".56:0 .66:6 .78:0", mn_y=".62:0 .72:6 .84:0", ff_y=".58:0 .7:6 .82:0", lid_near=".12:0 .2:-.7 .3:-.7", lid=".34:0 .42:-.9 .6:-.2 .8:0 1.02:0 1.07:1 1.14:0", y=".5:0 .62:4 .7:-3 .9:9 1.0:-4 1.1:0", roll=".6:-4 .7:2 .88:-9 1.0:4 1.12:0", squash=".6:-.03 .7:.04 .88:-.07 1.0:.1 1.1:0", **follow({"t1": 8.0, "t2": 10.0, "t3": 12.0, "t4": 14.0, "t5": 18.0}, ".5:0 .78:.8 .92:-1.1 1.02:.5 1.16:0", 0.012))
    # Stanco: e' sceso quasi a terra, pende in avanti, e la coda se la trascina dietro. Ogni respiro la palla prova ad alzarsi e ricade.
    do("stanco", 3.2, loop=True, y=wave(2.2, 0.0, 1, -17.0), squash=wave(0.022, 0.0, 1, 0.05), roll=wave(1.6, 0.2, 1, 6.0), lid="0:.55 1.2:.72 1.5:1 1.8:1 2.1:.55 3.2:.55", fn_x=-9.0, ff_x=7.0, mn_x=-8.0, hn_x=-8.0, **layers(follow(LIMP, lambda p: 0.86, 0.0), {"t4": wave(6.0, 0.05, 1), "t5": "0:0 .5:16 .8:18 1.0:0 1.1:4 1.2:0 3.2:0"}))
    # Impaurito: il sasso, con la palla davanti agli occhi. Trema a scatti, e ogni tanto l'occhio vicino sbircia da sotto.
    shiver = lambda p: 0.5 + 0.5 * np.sin(TAU * p)
    do("teme", 1.6, loop=True, y=-19.0, x=lambda p: 1.6 * shiver(p) * np.sin(TAU * 19 * p) - 7.0, roll=lambda p: 1.3 * shiver(p) * np.sin(TAU * 13 * p + 1.0) + 2.0, squash=lambda p: 0.1 + 0.02 * np.sin(TAU * p), lid_far=1.0, lid_near="0:1 .85:1 .93:.5 1.25:.5 1.31:1 1.6:1", fn_x=-14.0, ff_x=-3.0, hn_x=-13.0, mn_x=-13.0, **layers(follow(HIDE, lambda p: 0.97 + 0.025 * shiver(p) * np.sin(TAU * 19 * p)), {"t1": "0:0 .82:0 .94:-15 1.24:-15 1.33:0 1.6:0", "t4": "0:0 .84:0 .96:-20 1.22:-20 1.33:0 1.6:0"}))
    # Pronto: acquattato sulle chele, muso basso, la coda alta che prende la mira: finge a destra, finge a sinistra.
    do("pronto", 1.2, loop=True, kneel=wave(1.6, 0.0, 1, 8.0), y=wave(1.0, 0.0, 2, -5.0), x=lambda p: 6.0 + 3.0 * np.sin(TAU * p) + 1.2 * np.sin(3 * TAU * p), squash=wave(0.02, 0.2, 2, 0.05), lid=0.3, fn_g=wave(6.0, 0.0, 2), ff_g=wave(6.0, 0.4, 2), **layers(follow(CURL, lambda p: 0.9 + 0.35 * np.sin(TAU * p), 0.03), follow(STING, lambda p: 0.3 + 0.2 * np.sin(2 * TAU * p + 1.0), 0.03)))
    # Contento: si dondola come un sasso in bilico, di qua e di la', sempre di piu', alzando ogni volta la chela da quella parte.
    rock = ".12:-9 .27:10 .43:-11 .58:14 .72:-6 .84:0"
    do("esulta", roll=rock, y=".12:3 .2:0 .27:4 .35:0 .43:7 .5:-3 .58:7 .66:-3 .74:2 .84:0", x=".12:-7 .27:0 .43:-10 .58:2 .74:-3 .84:0", squash=".12:-.03 .2:.06 .27:-.03 .35:.07 .43:-.05 .5:.1 .58:-.05 .66:.09 .8:0", lid=".1:0 .18:1 .22:0 .33:1 .37:0 .4:1 .62:1 .72:0", fn_g=".12:-14 .2:0 .43:-24 .52:0", ff_g=".12:-14 .2:0 .43:-24 .52:0", hn_y=".2:0 .27:8 .35:0 .5:0 .58:12 .66:0", mn_y=".2:0 .27:6 .35:0 .5:0 .58:9 .66:0", **follow({"t1": 12.0, "t2": 12.0, "t3": 10.0, "t4": 12.0, "t5": 16.0}, scaled(rock, 0.09), 0.02))
    # Vinto: gira la coda come un lazo, la pianta davanti con una botta, e poi si alza ritto sul sedere con la coda in cielo.
    do("trionfa", squash=".1:.06 .2:0 .56:.04 .68:.17 .78:-.05 .92:.02 1.0:-.03", rear=".1:-3 .3:5 .44:-2 .57:14 .68:-7 .78:8 .92:24 .98:21 1.12:22", x=".1:4 .3:-4 .44:4 .57:-10 .69:14 .8:2 .94:-8 1.12:-8", lid=".62:0 .68:1 .76:.2 .9:0 .96:1 1.02:0 1.12:0", fn_g=".57:-14 .68:8 .78:0 .92:-22 1.0:-14 1.12:-16", ff_g=".57:-12 .68:6 .78:0 .92:-20 1.0:-12 1.12:-14",
       **layers(follow({"t1": 20.0, "t2": 18.0, "t3": 16.0, "t4": 14.0, "t5": 16.0}, ".08:-.6 .17:.9 .26:-.8 .35:.9 .44:-.8 .54:-.6 .7:0", 0.012), follow(STING, ".5:0 .58:-.1 .69:1.1 .76:1.0 .88:.1 .98:-.1 1.12:-.1", 0.004), follow(LONG, ".6:0 .69:1 .8:.1 .9:0", 0.0), {"t3": ".8:0 .95:-14 1.12:-14", "t4": ".8:0 .95:-22 1.12:-22", "t5": ".8:0 .95:-18 1.12:-18"}))
    # Sussulta: la coda scatta dritta e lo tira su da terra, come se qualcuno l'avesse preso per la punta. Ricade tutto insieme.
    do("sussulta", y=".03:-5 .08:22 .13:24 .2:-9 .27:1 .34:0", x=".08:-5 .2:-9 .4:0", squash=".03:.07 .08:-.1 .14:-.05 .2:.15 .28:0", rear=".03:0 .1:7 .2:-3 .28:0", front=".02:0 .05:1 .14:1 .19:0", back=".02:0 .05:1 .14:1 .19:0", fn_g=".04:0 .1:-18 .2:0", ff_g=".04:0 .1:-16 .2:0", hn_g=".04:0 .1:16 .2:0", lid=".12:0 .18:1 .28:1 .36:0", **layers(follow({"t1": -6.0, "t2": -14.0, "t3": -20.0, "t4": -24.0, "t5": -22.0}, ".06:1.3 .14:1.0 .24:-1.0 .34:.3 .44:0", 0.004)))
    return made
