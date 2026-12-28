"""I gesti di Folgoverme, la colonna di vetro: enorme e lento a partire, ma quando la colonna viene giu' trema la terra.
Si muove tutto dal basso verso l'alto, un anello dopo l'altro. La schiena e' quella di rig_worm_spine."""

import numpy as np

from rig_worm_spine import book, gait, rising

TAU = 2 * np.pi
sin = lambda p, times=1, shift=0.0: np.sin(TAU * (p * times - shift))


def clips(w):
    made, do = book(w)
    # La colonna oscilla come un albero; le scariche la risalgono, e a ogni arrivo la testa si scrolla.
    do("fermo", 3.4, loop=True, planted=True, neck=lambda p: 7 * sin(p, 1), head=[lambda p: -6 * sin(p, 1, 0.1), "1.1:0 1.2:-5 1.32:4 1.46:0 2.75:0 2.85:-6 2.97:4 3.12:0 3.4:0"], puff=lambda p: 0.012 * sin(p, 2, 0.2), pulse=[(0.35, 0.1, 0.08), (2.0, 0.1, 0.1)], tail=lambda p: 8 * sin(p, 2, 0.3),
       bolt=[lambda p: 6 * sin(p, 1, 0.25), "1.15:0 1.24:16 1.38:-8 1.5:0 2.8:0 2.88:18 3.02:-8 3.16:0 3.4:0"], body_y=lambda p: 1 + 0.8 * sin(p, 2, 0.05) + 0.45 * sin(p, 1, 0.55), lid="1.12:0 1.2:1 1.3:0 2.78:0 2.86:1 2.95:0")
    # La colonna cade avanti e si trascina dietro il resto.
    made["striscia"] = gait(w, 0.95, {"f1": 0.0, "ff1": 0.12, "f2": 0.82, "g2": 0.66, "f3": 0.5}, 0.62, 24.0, 8.0, neck=lambda p: 7 + 13 * sin(p, 1, 0.75), head=lambda p: -7 - 11 * sin(p, 1, 0.84), arch=lambda p: 4 - 8 * sin(p, 1, 0.7), long=lambda p: 0.05 * sin(p, 1, 0.75), front=lambda p: -2 + 4 * sin(p, 1, 0.62),
                            body_x=lambda p: 4 * sin(p, 1, 0.75), tail=lambda p: 11 * sin(p, 1, 0.35), bolt=lambda p: 12 * sin(p, 1, 0.95), pulse=[(0.1, 0.08, 0.09)], y=lambda p: 1 + sin(p, 1, 0.4))
    made["scivola"] = gait(w, 0.52, {"f1": 0.0, "ff1": 0.12, "f2": 0.82, "g2": 0.66, "f3": 0.5}, 0.52, 27.0, 11.0, neck=lambda p: 30 + 11 * sin(p, 1, 0.75), head=lambda p: -30 - 9 * sin(p, 1, 0.86), arch=lambda p: 6 - 12 * sin(p, 1, 0.7), long=lambda p: 0.02 + 0.07 * sin(p, 1, 0.75), front=lambda p: -2 + 5 * sin(p, 1, 0.62),
                           body_x=lambda p: 5 * sin(p, 1, 0.75), tail=lambda p: 12 + 14 * sin(p, 1, 0.4), bolt=lambda p: -20 + 13 * sin(p, 1, 0.0), pulse=[(0.0, 0.055, 0.1)], y=lambda p: 1.4 + 1.2 * sin(p, 1, 0.3) + sin(p, 2, 0.1))
    # In carica: la colonna si abbassa come un ariete e pompa avanti a ogni slancio.
    made["balzella"] = gait(w, 0.42, {"f1": 0.36, "ff1": 0.44, "f2": 0.58, "g2": 0.72, "f3": 0.84}, 0.42, 46.0, 14.0, 20.0, neck=lambda p: 46 + 20 * sin(p, 1, 0.35), head=lambda p: -40 - 16 * sin(p, 1, 0.46), tilt=lambda p: 8 * sin(p, 1, 0.3), front=lambda p: -3 - 9 * sin(p, 1, 0.05), arch=lambda p: 6 + 17 * sin(p, 1, 0.85),
                            tail=lambda p: 14 + 24 * sin(p, 1, 0.7), bolt=lambda p: -28 + 16 * sin(p, 1, 0.65), y=lambda p: 5 + 4.5 * sin(p, 1, 0.1) + 2 * sin(p, 2, 0.05), long=lambda p: 0.03 + 0.05 * sin(p, 1, 0.35))
    # Martello: la colonna va tutta indietro, sta li' un attimo, e crolla lunga distesa coi denti in terra. Rimbalza e batte ancora.
    do("testata", neck=".12:10 .3:-50 .37:-54 .44:0 1.06:-4", c1=".37:0 .45:66 .53:54 .62:52 .7:66 .8:58 1.06:0", c2=".38:0 .46:20 .54:18 .63:14 .7:7 .8:12 1.06:0", c3=".39:0 .465:-2 .54:6 .63:2 .705:-9 .82:4 1.06:0", head=".12:4 .3:22 .38:26 .46:-24 .54:-34 .62:-38 .7:-26 .82:-32 1.06:2", front=".3:-9 .37:-10 .46:10 .7:9 .9:0", tail=".14:-14 .34:26 .46:-22 .54:32 .64:-8 .74:18 .9:-6", x=".12:-4 .34:-12 .38:-11 .46:14 .8:12",
       squash=".3:-.03 .46:0 .5:.1 .58:.02 .71:.07 .85:0", bolt=".14:10 .32:-26 .4:-40 .49:52 .6:0 .72:30 .9:-14", lid=".12:0 .2:.5 .36:.5 .42:0 .465:1 .56:.4 .66:.4 .7:1 .82:.5 .92:0", c1_lungo=".3:-.05 .46:.05 .8:.02 1:0")
    # Terremoto: si raccoglie su se stesso, si spara in alto tutto intero e ricade a piombo; la colonna si schiaccia come una molla.
    do("piomba", c1_lungo=".2:-.24 .3:.12 .46:.16 .64:.1 .7:-.3 .8:-.08 .88:-.18 1.0:.04 1.14:0", c2_lungo=".2:-.24 .31:.12 .47:.16 .65:.1 .71:-.3 .81:-.08 .89:-.18 1.01:.04 1.15:0", c3_lungo=".2:-.18 .32:.1 .48:.12 .66:.08 .72:-.24 .82:-.06 .9:-.14 1.02:.03 1.16:0",
       y=".26:0 .46:62 .54:60 .68:0 .74:0 .79:7 .85:0", neck=".2:12 .32:-10 .5:-16 .66:6 .72:16 .84:6 .9:12 1.08:-5", head=".2:14 .34:-20 .54:-6 .68:10 .74:22 .84:4 .92:14 1.08:-6", arch=".2:-14 .32:16 .48:34 .6:10 .69:-12 .8:4 .9:-6 1.05:0", squash=".2:.12 .3:-.03 .66:-.02 .7:.26 .79:.04 .88:.15 1.02:0",
       tail=".2:12 .34:-30 .56:14 .68:32 .73:-22 .84:20 .93:-8", bolt=".22:14 .36:32 .56:-28 .68:-34 .73:48 .84:-14 .94:22 1.08:-8", lid=".18:.6 .28:0 .64:0 .68:1 .82:.7 .88:1 1:0", x=".2:-4 .4:6 .68:14 .9:12 1.12:0", splay=".5:-12 .69:18 .88:14 1.02:0", pulse=[(0.70, -0.03, 0.14)])
    # Scossa: carica dal basso con la testa rovesciata, poi butta giu' la testa e la scossa gli scende per tutta la colonna fin sotto terra.
    do("sparge", pulse=[(0.0, 0.026, 0.14), (0.08, 0.026, 0.18), (0.335, -0.02, 0.2), (0.45, -0.02, 0.12)], neck=".1:4 .22:-32 .29:-36 .34:22 .4:8 .47:20 .56:10 .7:2 .95:0", head=".1:4 .22:-26 .29:-32 .34:38 .41:20 .48:34 .6:14 .8:0", c1_lungo=".22:.14 .29:.16 .35:-.18 .43:-.06 .5:-.1 .7:0", c2_lungo=".22:.12 .29:.14 .35:-.14 .43:-.04 .5:-.08 .7:0",
       bolt=".22:20 .29:26 .35:-44 .42:20 .5:-26 .6:12 .75:0", squash=".22:-.05 .29:-.05 .36:.16 .44:.04 .5:.1 .7:0", tail=".2:-14 .29:-20 .35:36 .43:4 .5:24 .66:-6", body_x=".34~.72:0:2.4:.034", x=".28:-7 .35:8 .6:4 .9:0", lid=".2:0 .27:.8 .32:.4 .345:1 .42:.6 .5:1 .62:0", crouch=".29:0 .36:9 .6:4 .8:0")
    # Posa: si piega fino a terra davanti a se' e tira indietro la testa rasoterra, come chi semina.
    do("posa", spare=False, neck=".1:-12 .24:80 .34:103 .42:99 .5:107 .6:95 .8:18 .96:0", head=".1:6 .24:-34 .34:-36 .42:-14 .5:-36 .62:-34 .82:-8 .98:0", front=".1:-4 .24:0 .5:0 .7:0", x=".1:-6 .24:16 .34:6 .5:-10 .66:-6 .9:0", tail=".12:-10 .26:26 .5:44 .66:4 .84:-10", arch=".24:4 .5:10 .7:0", bolt=".12:12 .26:-26 .36:20 .5:26 .7:-16 .9:6",
       lid=".18:0 .28:.55 .54:.55 .64:0", pulse=[(0.16, 0.026, 0.12), (0.3, 0.026, 0.13)])
    # Chiama: la colonna si inarca all'indietro come un arco teso, i denti al cielo, e vibra.
    do("chiama", neck=".12:26 .28:-62 .42~.86:-68:2.2:.04 1.08:8", head=".12:12 .28:-20 .4:-34 .86:-30 1.08:4", front=".12:5 .28:-8 .86:-10 1.05:3", tail=".12:-12 .28:44 .42:34 .56:48 .7:36 .86:46 1.05:-8", c1_lungo=".12:-.08 .3:.06 .86:.08 1.02:0", c2_lungo=".12:-.06 .3:.06 .86:.08 1.02:0", bolt=".12:14 .3:-24 .42~.86:-6:15:.05 1.06:18",
       pulse=[(0.24, 0.028, 0.1), (0.44, 0.028, 0.13), (0.64, 0.028, 0.15)], lid=".1:.4 .2:0 .5:0 .58:.8 .84:.8 .9:0", x=".28:6 .86:7 1.1:0")
    # Incita: batte il passo come un pendolo, avanti, indietro, avanti, e chiude ergendosi piu' alto di tutti.
    do("sboccia", neck=".18:44 .24:46 .5:-40 .56:-42 .8:40 .86:38 1.08:-16 1.2:-14 1.36:4", head=".18:-20 .28:-10 .5:18 .6:6 .8:-18 .9:-6 1.08:-8 1.2:-8 1.36:4", front=".2:6 .52:-8 .82:6 1.08:-10 1.3:0", c1_lungo=".9:-.08 1.08:.18 1.2:.16 1.36:-.03", c2_lungo=".9:-.06 1.08:.16 1.2:.14 1.36:-.03", c3_lungo=".9:-.04 1.08:.12 1.2:.1 1.36:0",
       tail=".2:32 .52:-22 .82:34 1.08:-16 1.3:6", bolt=".18:-20 .28:24 .5:26 .6:-24 .8:-24 .9:22 1.08:-30 1.2:12 1.36:-6", lid=".16:0 .22:.8 .34:0 .5:0 .56:.8 .68:0 1.02:0 1.1:.8 1.22:.8 1.3:0", squash=".22:.06 .36:0 .54:.06 .68:0 .86:.09 1.08:-.06 1.3:0", pulse=[(0.92, 0.024, 0.15)])
    # Colpito: la colonna si spezza a zeta: sotto va indietro, in cima resta avanti, poi la testa penzola.
    do("colpito", c1=".06:-34 .16:-30 .32:-12 .5:2", c2=".07:-10 .17:38 .32:22 .5:4", c3=".07:18 .19:46 .33:30 .52:2", head=".06:26 .18:34 .32:26 .52:-2", front=".06:-12 .2:-4 .4:3", x=".07:-14 .18:-18 .4:-9 .6:-1", tail=".07:-28 .18:-14 .32:16 .5:-6", bolt=".05:-30 .16:58 .28:20 .42:34 .58:-6",
       lid=".04:1 .42:1 .54:0", squash=".06:-.03 .17:.12 .34:.05 .5:0", y=".06:5 .14:0", c1_lungo=".07:.06 .19:-.12 .36:-.05 .52:0")
    # Schiva: la colonna si butta tutta all'indietro, stesa sulla sua stessa schiena, e il colpo le passa sopra.
    do("schiva", neck=".04:12 .14:-104 .3:-108 .42:10 .5:-3", head=".04:4 .14:-10 .3:-4 .42:16 .5:-3", front=".04:3 .14:-12 .3:-12 .42:2", tail=".04:-10 .14:-26 .3:-20 .42:14", x=".04:3 .14:2 .32:2 .46:0", bolt=".05:-14 .14:34 .24:-4 .36:-30 .44:20", squash=".14:.14 .3:.14 .42:-.02", lid=".07:0 .12:.6 .3:.6 .38:0")
    # Balza: pesa troppo per saltare: si accorcia, si allunga di scatto e la colonna si tira dietro il corpo di un palmo.
    do("balza", c1_lungo=".12:-.27 .2:.2 .3:.12 .4:.02 .46:-.2 .58:.03", c2_lungo=".12:-.27 .21:.22 .3:.12 .4:.02 .46:-.2 .58:.03", c3_lungo=".12:-.14 .22:.14 .3:.1 .4:.02 .46:-.14 .58:.02", y=".1:0 .2:20 .27:33 .32:29 .42:0", neck=".12:16 .22:-12 .32:4 .45:20 .58:-4", head=".12:8 .22:-16 .32:0 .46:18 .58:-3",
       arch=".12:-10 .24:34 .34:20 .44:-10 .56:0", squash=".12:.13 .2:-.05 .4:0 .45:.2 .57:0", tail=".12:16 .22:-34 .32:-18 .42:28 .52:-10", bolt=".14:14 .24:26 .36:-26 .47:28 .6:-6", lid=".41:0 .45:1 .53:0", splay=".22:-12 .36:10 .43:0")
    # Cade: oscilla indietro, le scariche si spengono, e viene giu' come un albero, tutta la colonna lunga a terra; un rimbalzo e basta.
    do("cade", neck=".1:-24 .2:-30 .34:0 1:0", c1=".22:0 .37:70 .43:58 .51:80 1:80", c2=".22:0 .37:14 .44:16 .52:3 1:4", c3=".22:0 .375:-6 .44:-2 .525:-7 1:-6", head=".1:-8 .2:-6 .38:-50 .45:-60 .53:-40 1:-38", front=".1:-7 .2:-8 .37:6 .5:0 1:0", tail=".1:18 .2:14 .37:-20 .44:30 .56:-22 .64:-8 1:-14", x=".1:-4 .37:8 1:8", squash=".37:.04 .43:.02 .52:.1 1:.1", c1_largo=".3:0 .4:-.13 1:-.13", c2_largo=".3:0 .4:-.13 1:-.13", c3_largo=".3:0 .4:-.1 1:-.1", bolt=".1:-16 .24:8 .37:-34 .46:80 .55:40 .64:70 1:68",
       lid=".05:0 .1:.9 .16:.4 .24:1 1:1", crouch=".3:0 .44:12 1:12", splay=".4:16 1:16", pulse=[(0.05, 0.03, -0.07)])
    made["si_rialza"] = rising(w, made["cade"], 1.15, leave={"": ".34~.74", "s4": ".08~.3", "s5": ".08~.3", "c1": ".28~.74", "c2": ".4~.86", "c3": ".52~.96", "leaf": ".6~.98", "lid_near": ".16~.26", "lid_far": ".19~.29"}, pulse=[(0.04, 0.03, 0.12), (0.5, 0.04, 0.12)],
                               front=".16:-4 .3:-9 .5:-10 .76:-6 .95:0", tail=".1:24 .22:0 .5:26 .8:-10", arch=".3:-3 .5:-10 .75:4", head=".22:-12 .36:-4 .6:16 .8:14 .97:-10 1.07:3", c3=".5:14 .75:16 .95:-6 1.06:2", bolt=".1:-20 .2:0 .6:20 .9:-22 1.02:14", x=".5:-12 .8:-6", lid=".96:0 1.01:.8 1.07:0", squash=".5:.08 .72:0")
    # Stanco: la colonna si e' piegata a uncino e la testa pesa in fondo, dondolando.
    do("stanco", 1.3, loop=True, c1=lambda p: 10 + 3 * sin(p), c2=lambda p: 26 + 4 * sin(p, 1, 0.06), c3=lambda p: 36 + 4 * sin(p, 1, 0.12), head=lambda p: 2 + 6 * sin(p, 1, 0.22), c1_lungo=lambda p: -0.13 + 0.05 * sin(p, 1, 0.5), c2_lungo=lambda p: -0.06 + 0.03 * sin(p, 1, 0.45), squash=lambda p: 0.1 - 0.035 * sin(p) - 0.03 * sin(p, 2, 0.55), arch=lambda p: 5 + 3 * sin(p) + 2.5 * sin(p, 2, 0.55),
       tail=lambda p: -4 + 4 * sin(p, 1, 0.3), bolt=lambda p: 40 + 9 * sin(p, 1, 0.35), lid=lambda p: 0.7 + 0.12 * sin(p, 1, 0.5), crouch=6)
    # Teme: la colonna si ritira, storta all'indietro, col mento chiuso sul petto; i vetri battono.
    do("teme", 1.2, loop=True, c1=lambda p: -28 + 1.5 * sin(p) + 1.2 * sin(p, 12), c2=lambda p: -8 + 1.4 * sin(p, 12, 0.15), c3=lambda p: 30 + 1.6 * sin(p, 12, 0.3), head=lambda p: 30 + 2.4 * sin(p, 12, 0.45), c1_lungo=-0.2, c2_lungo=-0.2, c3_lungo=-0.1, front=-6, x=lambda p: -8 + 1.2 * sin(p, 12), tail=lambda p: -6 + 6 * sin(p, 12, 0.2),
       bolt=lambda p: 30 + 7 * sin(p, 12, 0.6), squash=lambda p: 0.05 + 0.025 * sin(p), lid="0:0 .3:0 .36:1 .44:1 .5:0 .84:0 .9:1 .96:0 1.2:0")
    # Pronto: la colonna caricata a S, la testa bassa in avanti che fissa, e le scariche che salgono.
    do("pronto", 0.5, loop=True, c1=lambda p: -30 + 4 * sin(p), c2=lambda p: 22 + 4 * sin(p, 1, 0.12), c3=lambda p: 34 + 4 * sin(p, 1, 0.24), head=lambda p: -24 - 6 * sin(p, 1, 0.3), x=lambda p: 3 * sin(p, 1, 0.5), c1_lungo=-0.08, tail=lambda p: 14 + 16 * sin(p, 1, 0.35), bolt=lambda p: -10 + 12 * sin(p, 1, 0.4), pulse=[(0.0, 0.0625, 0.09)], squash=lambda p: 0.03 + 0.02 * sin(p))
    # Esulta: la colonna fa uno schiocco di frusta verso l'alto e il corpo si stacca appena da terra.
    do("esulta", neck=".08:34 .2:-48 .3:-24 .42:24 .54:-6", head=".08:10 .2:-24 .3:14 .42:10 .54:-6", c1_lungo=".08:-.18 .19:.16 .32:.06 .44:-.14 .56:.02", c2_lungo=".08:-.18 .2:.16 .32:.06 .45:-.14 .56:.02", y=".08:0 .2:24 .28:27 .34:18 .42:0", arch=".08:-8 .22:24 .42:-8 .54:0", tail=".08:18 .2:-30 .32:30 .44:-14 .55:10", bolt=".08:18 .2:30 .3:-30 .42:26 .54:-10",
       lid=".12:0 .18:.9 .34:.9 .42:0 .45:.8 .54:0", pulse=[(0.08, 0.02, 0.12)], squash=".08:.1 .18:-.04 .4:0 .45:.14 .56:0")
    # Trionfa: due colpi di maglio a terra e poi su, dritto, a bocca in aria.
    do("trionfa", neck=".09:-24 .22:72 .27:66 .4:-26 .5:76 .56:68 .72:-30 .9:-26 1.03:3", head=".09:6 .22:-6 .27:-20 .4:8 .5:-4 .56:-18 .72:-28 .9:-24 1.03:4", front=".09:-6 .22:6 .4:-7 .5:7 .72:-14 .9:-12 1.03:0", c1_lungo=".56:0 .72:.16 .9:.14 1.03:0", c2_lungo=".56:0 .72:.16 .9:.14 1.03:0", y=".09:0 .16:8 .22:0 .36:0 .43:9 .5:0",
       tail=".09:16 .22:-20 .28:26 .4:20 .5:-20 .57:30 .72:-14 .82:8 .92:-12 1.04:4", bolt=".1:-20 .24:44 .34:-6 .42:-24 .52:46 .64:-10 .74:-26 .84:16 .94:-14 1.04:4", squash=".22:0 .25:.1 .34:0 .5:0 .53:.12 .64:-.02 .9:-.02", lid=".2:0 .23:1 .32:0 .48:0 .51:1 .62:0 .74:0 .8:.8 .94:.8 1.02:0", pulse=[(0.6, 0.024, 0.16)])
    # Sussulta: la testa schizza indietro e la colonna la segue in ritardo, anello dopo anello.
    do("sussulta", c3=".05:-34 .14:-10 .3:16 .46:0", c2=".09:-26 .19:-16 .34:10 .48:0", c1=".13:-22 .24:-20 .4:4 .52:0", head=".05:-20 .16:24 .3:12 .46:-4", x=".08:-6 .26:-9 .46:-2", tail=".06:36 .18:-18 .32:10 .48:-4", bolt=".05:30 .13:-36 .24:30 .36:-10 .5:4", lid=".1:0 .15:1 .24:1 .34:0", c1_lungo=".06:.06 .2:-.1 .4:0", c2_lungo=".06:.06 .2:-.1 .4:0", puff=".05:.05 .14:0")
    return made
