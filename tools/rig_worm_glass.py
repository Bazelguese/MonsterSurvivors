"""I gesti di Vetrolombro, che il fulmine ce l'ha dentro: le scariche gli corrono da un anello all'altro e lo fanno
scattare. Il collo e' una frusta, il corpo una fisarmonica. La schiena e' quella di rig_worm_spine."""

import numpy as np

from rig_worm_spine import book, gait, rising

TAU = 2 * np.pi
sin = lambda p, times=1, shift=0.0: np.sin(TAU * (p * times - shift))


def clips(w):
    made, do = book(w)
    # Ondeggia piano col collo; ogni tanto una scarica gli sale dalla coda e la testa ha un guizzo.
    do("fermo", 3.4, loop=True, planted=True, neck=[lambda p: 5 * sin(p, 1), "1.95:0 2.05:-9 2.2:3 2.4:0 3.4:0"], head=[lambda p: -4 * sin(p, 1, 0.08), "1.98:0 2.08:8 2.25:-3 2.45:0 3.4:0"], puff=lambda p: 0.015 * sin(p, 2, 0.2), pulse=[(0.3, 0.09, 0.07), (1.35, 0.09, 0.11)],
       tail=lambda p: 7 * sin(p, 1, 0.3), bolt=[lambda p: 6 * sin(p, 2, 0.2), "2.0:0 2.08:20 2.2:-12 2.35:0 3.4:0"], body_y=lambda p: 1 + 0.8 * sin(p, 2, 0.05) + 0.45 * sin(p, 1, 0.0), lid=".8:0 .87:1 .97:0 2.1:0 2.16:1 2.26:0")
    # A fisarmonica: allunga il collo avanti, poi il resto gli corre dietro anello dopo anello.
    made["striscia"] = gait(w, 0.95, {"f1": 0.0, "ff1": 0.12, "f2": 0.8, "g2": 0.64, "f3": 0.48}, 0.6, 24.0, 8.0, neck=lambda p: 6 + 15 * sin(p, 1, 0.75), head=lambda p: -6 - 12 * sin(p, 1, 0.78), long=lambda p: 0.10 * sin(p, 1, 0.75), front=lambda p: 5 * sin(p, 1, 0.6),
                            arch=lambda p: 5 - 9 * sin(p, 1, 0.72), body_x=lambda p: 6 * sin(p, 1, 0.75), tail=lambda p: 12 * sin(p, 1, 0.35), bolt=lambda p: 12 * sin(p, 1, 0.0), pulse=[(0.05, 0.1, 0.13)], lid=".42:0 .49:.9 .57:0")
    made["scivola"] = gait(w, 0.52, {"f1": 0.0, "ff1": 0.12, "f2": 0.8, "g2": 0.64, "f3": 0.48}, 0.5, 27.0, 11.0, neck=lambda p: 22 + 15 * sin(p, 1, 0.75), head=lambda p: -24 - 11 * sin(p, 1, 0.8), long=lambda p: 0.03 + 0.12 * sin(p, 1, 0.75), front=lambda p: 6 * sin(p, 1, 0.6),
                           arch=lambda p: 6 - 14 * sin(p, 1, 0.72), body_x=lambda p: 7 * sin(p, 1, 0.75), tail=lambda p: 12 + 14 * sin(p, 1, 0.4), bolt=lambda p: -20 + 14 * sin(p, 1, 0.05), pulse=[(0.0, 0.06, 0.13)], y=lambda p: 1 + sin(p, 2))
    # Di corsa va come un'onda del mare: su davanti e giu' dietro, poi al contrario.
    made["balzella"] = gait(w, 0.35, {"f1": 0.38, "ff1": 0.46, "f2": 0.62, "g2": 0.76, "f3": 0.86}, 0.26, 54.0, 14.0, 20.0, lift=lambda p: 5 + 5 * sin(p, 1, 0.1), tilt=lambda p: 11 * sin(p, 1, 0.3), front=lambda p: -10 * sin(p, 1, 0.05), neck=lambda p: 14 + 18 * sin(p, 1, 0.42), head=lambda p: -16 - 16 * sin(p, 1, 0.5),
                            arch=lambda p: 6 + 18 * sin(p, 1, 0.85), tail=lambda p: 12 + 26 * sin(p, 1, 0.7), bolt=lambda p: -24 + 18 * sin(p, 1, 0.65), y=lambda p: 11 + 8 * sin(p, 1, 0.1) + 3 * sin(p, 2, 0.6), long=lambda p: 0.04 + 0.08 * sin(p, 1, 0.35))
    # Frustata: il collo si carica all'indietro a S, schiocca in basso, e risale di scatto con un secondo colpo da sotto.
    do("testata", neck=".14:10 .32:-42 .38:-46 .46:54 .54:42 .64:52 .72:-34 .82:-22 1.06:3", head=".14:6 .32:42 .38:46 .46:-34 .54:-26 .64:-20 .72:-26 .84:-10 1.06:0", front=".32:-20 .38:-23 .46:10 .64:9 .72:-16 .9:-3", tail=".16:-12 .34:30 .46:-22 .54:20 .66:-12 .74:34 .92:-6",
       x=".14:-4 .34:-14 .38:-14 .46:22 .64:20 .74:24 .9:14 1.06:0", bolt=".14:10 .34:-30 .4:-42 .48:56 .58:10 .66:22 .74:-50 .86:16", long=".32:-.06 .46:.09 .64:-.02 .72:.07 .9:0", lid=".12:0 .2:.5 .36:.5 .44:0 .47:.9 .56:.5 .66:.5 .72:0", pulse=[(0.12, 0.035, 0.12)])
    # Panciata: si drizza tutto, salta disteso e cade piatto; l'urto gli corre dalla testa alla coda.
    do("piomba", spare=False, front=".16:12 .3:-40 .42:-34 .56:4 .68:0 .8:0 .95:-6 1.1:0", neck=".16:20 .3:-22 .46:-10 .58:26 .68:44 .76:30 .84:40 .98:-12 1.16:0", head=".16:-10 .3:-8 .5:-16 .68:-36 .8:-26 .98:8 1.14:0", tilt=".3:-10 .44:-12 .6:6 .68:0", y=".28:0 .46:52 .54:50 .68:0 .74:0 .78:5 .83:0",
       long=".16:-.1 .3:-.02 .46:.12 .64:.12 .68:.16 .8:.08 1:-.05 1.16:0", squash=".16:.12 .3:0 .66:0 .7:.24 .8:.1 .88:.14 1:0", tail=".16:-10 .3:-22 .5:36 .66:28 .7:-24 .78:22 .88:-6", bolt=".2:14 .34:26 .5:-34 .66:-20 .7:50 .82:-12 .98:16", lid=".16:.4 .28:0 .62:0 .68:1 .84:.9 .96:0",
       x=".2:-8 .36:0 .54:14 .68:22 .88:20 1.1:2", pulse=[(0.70, -0.035, 0.16)], splay=".5:-14 .68:18 .84:14 1:0", crouch=".67:0 .7:8 .88:8 1:0")
    # Cannone: tre scariche gli salgono dalla coda, il collo si tende dritto e la saetta spara in avanti; rincula.
    do("sparge", spare=False, neck=".1:6 .22:-36 .29:-38 .34:44 .42:36 .5:42 .66:10 .95:0", head=".22:26 .29:30 .34:-46 .5:-40 .68:-6 .95:0", long=".22:-.09 .29:-.1 .34:.14 .42:.08 .5:.11 .7:0", x=".22:-12 .29:-13 .34:16 .4:4 .52:0 .8:0", bolt=".22:-26 .29:-34 .34:44 .4:26 .46:36 .54:18 .7:-10 .95:0",
       tail=".12:26 .2:10 .29:32 .36:-20 .46:6 .6:-8", arch=".22:16 .29:18 .34:-14 .46:-4", lid=".2:.6 .3:.7 .34:0 .6:0 .66:.8 .76:0", pulse=[(0.02, 0.026, 0.13), (0.10, 0.026, 0.17), (0.18, 0.022, 0.2)], front=".22:-6 .34:0 .5:-4")
    # Posa: abbassa il muso fino a terra e ci lascia scendere dentro la scarica, premendo due volte.
    do("posa", spare=False, neck=".1:-12 .24:44 .34:54 .42:42 .5:54 .62:40 .84:-6 .98:0", head=".1:6 .24:-24 .34:-30 .42:-16 .5:-30 .64:-14 .86:4", front=".1:-6 .24:3 .34:5 .5:5 .7:2", nod=".24:2 .34:6 .42:0 .5:6 .62:0", tail=".12:-10 .26:34 .34:44 .42:30 .5:46 .66:8 .8:-8", arch=".24:8 .34:14 .42:8 .5:14 .7:4",
       bolt=".12:14 .26:-20 .36:16 .44:-10 .52:18 .7:-10", lid=".2:0 .3:.6 .54:.6 .64:0", x=".12:-5 .26:4 .5:6 .8:0", pulse=[(0.1, 0.035, 0.18), (0.27, 0.035, 0.18)])
    # Chiama: collo e coda si cercano sopra la schiena, a cerchio, e fra i due passa la scarica.
    do("chiama", neck=".12:18 .28:-74 .4:-68 .56:-78 .7:-70 .86:-76 1.1:6", head=".12:0 .28:-4 .4:8 .56:-6 .7:8 .86:-4 1.1:-4", front=".12:8 .28:-12 .86:-14 1.05:4", tail=".12:-16 .28:92 .4:80 .56:98 .7:84 .86:96 1.08:-8", s3=".12:0 .28:14 .86:16 1.05:-3",
       bolt=".12:16 .28:-20 .4~.86:-10:14:.05 1.06:20", lid=".1:.4 .2:0 .36:0 .42:.8 .8:.8 .88:0", pulse=[(0.3, 0.03, 0.12), (0.46, 0.03, 0.12), (0.62, 0.03, 0.14)], x=".28:-4 .86:-4 1.1:0")
    # Incita: pompa su e giu' tre volte, sempre piu' alto, col collo che si allunga come una molla.
    do("sboccia", neck=".1:20 .2:30 .34:-8 .44:26 .56:-16 .7:24 .84:-24 .96:-20 1.16:6", head=".1:6 .2:10 .34:-12 .44:8 .56:-14 .7:8 .84:-18 .98:-14 1.2:0", c1_lungo=".2:-.14 .34:.12 .44:-.14 .56:.18 .7:-.12 .84:.26 .98:.2 1.18:-.06 1.3:0", c2_lungo=".2:-.1 .34:.08 .44:-.1 .56:.12 .7:-.08 .84:.18 .98:.14 1.18:-.04 1.3:0",
       squash=".2:.1 .34:-.03 .44:.1 .56:-.05 .7:.1 .84:-.08 1:-.04 1.18:.06 1.3:0", tail=".2:-14 .34:18 .44:-10 .56:26 .7:-8 .84:38 1:24 1.2:-6", bolt=".2:20 .36:-20 .46:20 .58:-24 .72:20 .86:-30 1:14 1.15:-8", y=".78:0 .86:14 .92:13 1.0:0", lid=".16:.7 .28:0 .4:.7 .5:0 .66:.8 .78:0", pulse=[(0.6, 0.035, 0.16)])
    # Colpito: va in corto. Si irrigidisce ad arco con la testa rovesciata, poi crolla e gli resta un tremito.
    do("colpito", arch=".06:52 .16:58 .26:-20 .36:6 .5:0", neck=".05:-48 .15:-56 .27:34 .4:22 .56:2", head=".05:-24 .15:-30 .27:22 .4:14 .56:0", x=".06:-25 .15:-9 .25:-22 .36:-6 .46:-9 .58:-1", tail=".05:36 .15:48 .27:-26 .4:-12 .58:4", bolt=".05:-34 .14:-46 .27:60 .38:18 .5:26", lid=".04:1 .44:1 .56:0",
       y=".06:9 .14:6 .2:0", long=".06:.05 .16:.06 .27:-.08 .5:0", body_x=".3~.52:0:1.8:.034")
    # Schiva: si richiude tutto come una fisarmonica verso la coda.
    do("schiva", long=".04:.04 .13:-.3 .3:-.28 .42:.09 .52:0", x=".04:4 .14:-34 .32:-36 .5:-4", neck=".05:10 .13:-46 .3:-42 .42:14", head=".05:-4 .13:38 .3:34 .44:-8", front=".13:-8 .3:-8 .42:4", tail=".05:-8 .13:40 .3:34 .42:-16", bolt=".05:-10 .14:40 .28:-6 .42:-26", squash=".13:-.12 .3:-.1 .42:.06", lid=".06:.3 .13:0 .36:0 .42:.8 .52:0")
    # Balza: passa un ostacolo a onda, prima la testa e per ultima la coda.
    do("balza", tilt=".1:4 .2:-24 .28:-4 .36:22 .42:12 .5:0", front=".1:10 .18:-26 .3:4 .4:14 .54:0", neck=".1:20 .18:-14 .3:24 .42:18 .56:-4", head=".1:-6 .2:-14 .32:-6 .42:-20 .56:4", y=".09:0 .2:24 .27:38 .33:30 .42:0", arch=".1:-10 .2:-22 .29:34 .4:-12 .52:0", tail=".1:-14 .2:-26 .32:16 .42:44 .52:-12", bolt=".12:16 .22:28 .34:-26 .46:20", long=".1:-.08 .2:.08 .34:.1 .44:-.08 .58:0", squash=".1:.1 .18:-.03 .43:.13 .54:0", lid=".4:0 .44:.8 .54:0", splay=".2:-10 .34:12 .42:0")
    # Cade: si irrigidisce, e gli anelli si spengono dalla coda alla testa; il collo si stende in avanti con la guancia a terra.
    do("cade", neck=".08:-30 .2:-34 .36:58 .42:44 .5:54 1:52", head=".08:-10 .2:-14 .36:-34 .46:-22 .54:-34 1:-32", front=".08:-8 .2:-10 .36:8 .5:5 1:5", tail=".08:30 .22:26 .36:-18 .46:-8 .56:-16 .8:-14 .84:-4 .9:-14 1:-14", squash=".2:-.03 .28:.04 .4:.16 .48:.08 .58:.2 1:.2", x=".08:-10 .22:-8 .36:8 1:8",
       bolt=".08:-24 .2:-14 .36:-24 .44:50 .54:60 .64:92 .8:90 .84:76 .9:92 1:92", lid=".06:0 .1:.9 .16:.3 .24:1 1:1", crouch=".26:0 .42:12 1:12", splay=".36:18 1:18", nod=".3:0 .4:3 .5:3 1:3", pulse=[(0.16, 0.03, -0.09)])
    made["si_rialza"] = rising(w, made["cade"], 1.15, leave={"": ".3~.72", "s4": ".16~.4", "s5": ".1~.3", "c1": ".42~.76", "c2": ".5~.82", "leaf": ".5~.8", "lid_near": ".34~.42", "lid_far": ".37~.45"}, pulse=[(0.05, 0.03, 0.13), (0.24, 0.03, 0.2)], tail=".08:26 .16:4 .28:34 .4:4 .7:14 .9:-8",
                               front=".24:0 .5:-12 .72:-8 .9:0", neck=".08:-5 .14:0 .28:-12 .34:0 .5:12 .84:-20 .94:6 1.04:0", head=".28:-12 .36:4 .6:10 .84:-12 .93:12 1:-7 1.07:0", bolt=".1:-26 .18:0 .3:-40 .4:0 .84:-26 .92:20 1:-10", x=".5:-10 .8:-4", lid=".86:0 .9:.8 .98:0")
    # Stanco: il collo gli pende davanti a uncino e la testa ciondola; ogni tanto una scarica si perde a meta' strada.
    do("stanco", 1.3, loop=True, planted=False, neck=lambda p: 44 - 6 * sin(p), head=lambda p: -10 + 5 * sin(p, 1, 0.15), arch=lambda p: 10 + 4 * sin(p, 1, 0.02) + 4 * sin(p, 2, 0.32), squash=lambda p: 0.12 - 0.032 * sin(p) - 0.032 * sin(p, 2, 0.3), long=lambda p: 0.02 * sin(p, 1, 0.5), tail=lambda p: -4 + 4 * sin(p, 1, 0.25), bolt=lambda p: 40 + 8 * sin(p, 1, 0.3), crouch=8, lid=lambda p: 0.7 + 0.12 * sin(p, 1, 0.5))
    # Teme: la schiena si alza a gobba, la testa si nasconde li' sotto, e i vetri battono.
    do("teme", 1.2, loop=True, arch=lambda p: 47 + 3 * sin(p) + 1.4 * sin(p, 12), neck=lambda p: 24 + 2 * sin(p) + 1.1 * sin(p, 12, 0.3), head=lambda p: 34 + 1.9 * sin(p, 12, 0.5), c1_lungo=-0.12, c2_lungo=-0.12, x=lambda p: -14 + 1.2 * sin(p, 12), tail=lambda p: -8 + 5 * sin(p, 12, 0.2), bolt=lambda p: -34 + 7 * sin(p, 12, 0.4),
       lid="0:0 .3:0 .36:1 .46:1 .52:0 1.2:0", long=lambda p: -0.05 + 0.015 * sin(p, 12))
    # Pronto: il collo caricato a S come un serpente, che dondola, e le scariche una dietro l'altra.
    do("pronto", 0.5, loop=True, neck=lambda p: -46 + 6 * sin(p), head=lambda p: 40 - 5 * sin(p, 1, 0.1), front=lambda p: -4 + 2 * sin(p, 1, 0.1), x=lambda p: -4 + 4 * sin(p, 1, 0.55), tail=lambda p: 20 + 16 * sin(p, 1, 0.35), bolt=lambda p: -8 + 12 * sin(p, 1, 0.3), pulse=[(0.0, 0.07, 0.1)])
    # Esulta: un guizzo a serpentina, collo e coda da parti opposte.
    do("esulta", neck=".08:24 .2:-40 .3:18 .42:-26 .54:12", head=".08:-8 .2:18 .3:-18 .42:16 .54:-6", tail=".08:-20 .2:-10 .26:44 .36:-14 .46:38 .58:-4", arch=".08:14 .2:-26 .3:24 .42:-16 .54:6", y=".08:0 .19:26 .28:30 .34:20 .42:0", tilt=".2:-12 .32:10 .42:0", bolt=".08:16 .2:-26 .3:24 .42:-24 .54:12", long=".08:-.1 .2:.08 .42:-.06 .54:0", lid=".12:0 .18:1 .48:1 .58:0", pulse=[(0.1, 0.03, 0.12)])
    # Trionfa: collo alto e fermo, la coda batte il tamburo, e a ogni colpo la scarica gli sale fino in testa.
    do("trionfa", neck=".08:24 .22:-34 .34:-26 .52:-38 .64:-30 .76:-40 .9:-34 1.02:4", head=".08:0 .22:22 .34:28 .52:20 .64:30 .76:16 .92:20 1.04:-4", front=".08:10 .22:-14 .52:-16 .76:-20 .9:-16 1.02:3", tail=".08:-10 .18:64 .27:-26 .34:-18 .46:72 .55:-28 .62:-18 .74:80 .83:-30 .94:-8 1.04:8", s3=".18:12 .27:-6 .46:14 .55:-6 .74:18 .83:-6 .96:0",
       bolt=".1:12 .3:-14 .4:22 .5:-14 .68:24 .8:-16 .96:26 1.06:-8", y=".09:0 .18:9 .27:0 .46:0", lid=".24:0 .28:.9 .36:0 .52:0 .56:.9 .64:0 .8:0 .84:1 .98:1 1.06:0", pulse=[(0.25, 0.024, 0.14), (0.53, 0.024, 0.16), (0.81, 0.024, 0.2)], long=".08:-.06 .22:.02 .9:.02 1.02:0")
    # Sussulta: una scossa. Tutti gli anelli si gonfiano insieme, il collo rientra e poi rispunta piano.
    do("sussulta", puff=".05:.13 .12:.1 .22:0", neck=".06:-30 .16:-44 .3:-20 .46:8", head=".06:-20 .16:34 .3:20 .46:-6", c1_lungo=".06:.1 .17:-.2 .32:-.14 .48:0", c2_lungo=".06:.06 .17:-.16 .32:-.1 .48:0", x=".06:-13 .16:-8 .3:-14 .46:-3", tail=".06:50 .18:12 .3:-14 .46:4", bolt=".05:-30 .12:44 .2:-20 .3:16 .4:-6", y=".06:11 .14:0", lid=".1:0 .15:1 .28:1 .38:0", arch=".06:-14 .18:22 .34:12")
    return made
