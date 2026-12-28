"""Scavino, il minatore: cieco, frenetico, sempre basso. Il mondo lo legge con la punta della trivella e con le unghie: tasta,
picchietta, ascolta. Cammina come se nuotasse, tirandosi avanti con le pale. Non si alza mai: se c'e' un pericolo va giu'."""

import numpy as np

import rig_mole
from rig_four import act, digging, gait, rise
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_mole import hum, ring, spin
from rig_moves import wave

TAU = 2 * np.pi


def clips(r):
    d = r.down
    made = {"trapana": rig_mole.drill(), "scava": rig_mole.swim()}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)
        return made[title]

    # Fermo: tasta. Tic tic a sinistra con la punta, tic tic a destra, poi appoggia l'orecchio... e picchietta con un'unghia.
    c = do("fermo", 4.4, loop=True, y=wave(0.8, 0.0, 2), puff=wave(0.012, 0.0, 2), nod="0:0 .5:4 .56:7 .62:4 .7:7 .78:4 1.3:-1 1.7:4 1.76:7 1.82:4 1.9:7 1.98:4 2.5:9 3.2:9 3.5:0", head="0:0 .5:5 .78:5 1.3:-6 1.7:-3 1.98:-3 2.5:9 3.2:9 3.5:-3 3.7:0", reach="0:0 .5:5 .78:5 1.3:0 1.7:-3 1.98:-3 2.5:1 3.5:0", ruff="1.2:0 1.35:8 1.6:0 2.5:-6 3.3:-6 3.5:8 3.7:0", crest="1.2:0 1.35:-8 1.6:0 3.4:0 3.52:-10 3.7:0", fn_g="0:0 2.7:0 2.78:-15 2.85:0 2.93:-15 3.0:0 3.08:-15 3.15:0")
    ring(c, 0.56, 0.7, 1.76, 1.9, 2.85, 3.0, 3.15, much=0.9)
    # Cammina: le pale si allungano, si piantano e tirano, una e l'altra; la pancia striscia e la trivella apre la strada.
    made["cammina"] = gait(r, 0.84, (0.0, 0.5, 0.5, 0.0), 0.6, 46.0, 14.0, curl=(-20.0, 18.0), y=wave(2.0, 0.1, 2, -7.0), x=wave(3.0, 0.35, 2), dive=wave(2.4, 0.1, 1, 1.0), head=wave(5.0, 0.3, 1, 1.0), nod=wave(2.0, 0.2, 2, 3.0), reach=wave(4.0, 0.1, 2, 2.0), ruff=wave(6.0, 0.4, 2), crest=wave(-5.0, 0.45, 2))
    # Corre a bracciate, il doppio piu' in fretta.
    made["corre"] = gait(r, 0.4, (0.0, 0.5, 0.42, 0.92), 0.42, 62.0, 18.0, curl=(-26.0, 26.0), y=wave(3.6, 0.35, 2, -4.0), dive=wave(4.0, 0.1, 1, 3.0), head=wave(6.0, 0.35, 1, 2.0), nod=wave(3.0, 0.2, 2, 3.0), reach=wave(3.0, 0.1, 2, 7.0), ruff=wave(8.0, 0.5, 2, -4.0), crest=wave(-7.0, 0.5, 2, -6.0))
    # Il passo della partita (in sella: da solo va sotto terra): salta in avanti e atterra scavando, le due pale insieme.
    c = made["galoppa"] = gait(r, 0.28, (0.4, 0.46, 0.0, 0.06), 0.27, 60.0, (24.0, 18.0), curl=(-30.0, 34.0), lift=lambda p: 4.0, y=lambda p: 5.0 * np.sin(TAU * (p - 0.06)), dive=lambda p: 3.0 + 7.5 * np.sin(TAU * (p - 0.3)), head=lambda p: 1.0 - 7.0 * np.sin(TAU * (p - 0.26)), nod=lambda p: 3.0 + 3.0 * np.sin(TAU * (p - 0.35)), reach=7.0, ruff=wave(8.0, 0.6, 1, -8.0), crest=wave(-8.0, 0.6, 1, -10.0), squash=lambda p: 0.018 * np.sin(TAU * (p - 0.65)))
    hum(c, 1.6, 2)
    # Il salto e' un tuffo: si butta a muso in giu', la trivella entra per prima e mezzo corpo le va dietro. Poi riemerge.
    c = do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".24:-10 .44:6 .68:10 .88:8 1.18:0", y=".22:-14 .3:-12 .42:10 .54:14 .68:-10 .76:-13 .88:-12 1.02:6 1.18:-8 1.3:0", rear=".3:0 .4:8 .48:0", dive=".44:0 .58:16 .68:15 .88:14 1.02:0", head=".24:-6 .4:-8 .58:14 .68:10 .72:13 .76:9 .8:13 .84:9 .88:12 1.04:-8 1.2:4 1.32:0", reach=".24:-6 .58:5 .7:9 .76:5 .82:9 .88:6 1.05:0", squash=".25:.03 .4:-.02 .66:0 .7:.04 .8:0", front=".3:0 .37:1 .6:1 .68:0 .9:0 .97:1 1.1:1 1.17:0", back=".3:0 .37:1 .84:1 .98:1 1.1:1 1.17:0",
       fn_x=".3:0 .44:26 .58:30 .68:24 .88:8 1.05:0", ff_x=".3:0 .44:22 .58:24 .68:20 .88:6 1.05:0", fn_y=".3:0 .44:20 .58:18 .68:0", ff_y=".3:0 .44:22 .58:20 .69:0", fn_g=".32:0 .44:-30 .6:-20 .69:0", ff_g=".32:0 .44:-30 .6:-20 .7:0", hn_g=".32:0 .44:36 .6:24 .74:30 .82:14 .9:24 1.05:0", hf_g=".32:0 .44:36 .6:24 .76:14 .84:28 .92:10 1.05:0", ruff=".3:8 .46:-16 .68:14 .8:-6 1.05:-10 1.2:0", crest=".3:6 .46:14 .68:-22 .85:-12 1.05:8 1.2:0")
    spin(c, 0.2, 0.92, 11.0)
    ring(c, 0.68, 0.8, 1.18)
    # Il lancio, com'e' scritto nella sua scheda: un colpo d'artigli a terra. Tutte e due le pale, e la crepa parte dalle unghie.
    c = do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".2:-10 .27:-10 .345:10 .62:8 .92:0", y=".2:-4 .345:-12 .44:-7 .52:-10 .7:-7 .92:0", rear=".2:4 .27:4 .33:0", dive=".29:0 .35:6 .46:2 .6:3 .85:0", head=".2:-4 .27:-4 .35:8 .46:-3 .56:3 .7:0", nod=".2:-2 .35:4 .6:3 .85:0", reach=".22:-6 .35:4 .6:3 .85:0", squash=".33:0 .36:.04 .46:0", fn_x=".04:0 .18:22 .27:34 .345:30 .74:30 .9:0", ff_x=".04:0 .18:20 .27:30 .345:26 .8:26 .97:0", fn_y=".04:0 .18:34 .27:34 .345:0 .74:0 .82:9 .9:0", ff_y=".04:0 .18:34 .27:34 .345:0 .8:0 .88:9 .97:0", fn_g=".04:0 .2:-40 .28:-34 .345:0", ff_g=".04:0 .2:-40 .28:-34 .345:0", ruff=".22:12 .36:-18 .48:8 .65:0", crest=".22:8 .36:-20 .48:8 .65:0")
    spin(c, 0.02, 0.3, 7.0)
    ring(c, 0.345, much=3.6)
    # Posa: scava una buca vera, le pale a turno velocissime, e la trivella che rifinisce il fondo.
    c = do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".2:3 .7:5 .92:0", y=".18:-10 .26:-14 .34:-10 .42:-14 .5:-10 .58:-14 .7:-10 .9:0", dive=".2:8 .28:10 .36:7 .44:11 .52:7 .6:11 .72:5 .9:0", head=".2:4 .32:6 .42:2 .52:7 .62:3 .74:-6 .82:2 .95:0", nod=".2:5 .66:6 .82:0", ruff=".26:8 .34:-8 .42:8 .5:-8 .58:8 .72:0", crest=".26:-8 .34:8 .42:-8 .5:8 .58:-8 .72:0", hn_x=".02:0 .14:-10 .76:-10 .92:0", hn_y=".02:0 .08:7 .14:0 .76:0 .84:7 .92:0", **digging(0.08, 0.7, 0.88, x=26, y=20, step=0.09))
    spin(c, 0.24, 0.72)
    ring(c, 0.3, 0.45, 0.6, much=1.8)
    # Chiama: bussa alla terra. La testa giu', la trivella che gira piano contro il suolo, e tutto il corpo che fa da cassa.
    c = do("chiama", 1.3, (0.28, 0.86, 1.1), x=".12:-5 .28:4 .86:4 1.1:0", y=".12:-2 .28:-14 .32~.84:-15:1.0:.03 .98:3 1.1:-4 1.2:0", dive=".28:5 .86:5 .98:0", head=".12:-8 .28:12 .86:12 .98:-10 1.1:3 1.2:0", nod=".28:7 .86:7 .98:0", reach=".28:3 .32~.84:4:1.6:.03 .98:0", ruff=".28:-10 .32~.84:-8:3:.03 1.0:12 1.15:0", crest=".28:-10 .32~.84:-10:3:.03 1.0:12 1.15:0", fn_x=".06:0 .2:18 .9:18 1.06:0", fn_y=".06:0 .13:10 .2:0 .9:0 .98:10 1.06:0", ff_x=".12:0 .26:14 .94:14 1.1:0", ff_y=".12:0 .19:10 .26:0 .94:0 1.02:10 1.1:0")
    spin(c, 0.2, 0.9, 12.0)
    ring(c, 0.3, 0.42, 0.54, 0.66, 0.78, 0.98, much=2.4, late=0.03)
    # Incita: il codice dei minatori. Tre colpi d'unghia con una zampa, tre con l'altra, e un giro di trivella.
    tap = lambda *hits: "0:0 " + " ".join(f"{t - 0.07:.2f}:0 {t - 0.035:.3f}:-22 {t:.2f}:0" for t in hits)
    c = do("incita", 1.5, (0.2, 0.55), y=".2:-9 .55:-10 .9:-9 1.02:4 1.2:0", dive=".2:3 .9:3 1.02:0", head=".2:7 .55:7 .9:5 1.02:-12 1.1:-7 1.18:-12 1.36:0", nod=".2:4 .9:4 1.02:0", fn_g=tap(0.3, 0.38, 0.46), ff_g=tap(0.64, 0.72, 0.8), ruff=".9:-6 1.04:14 1.14:0 1.22:10 1.36:0", crest=".9:-6 1.04:14 1.14:0 1.22:10 1.36:0")
    spin(c, 0.94, 1.34, 11.0)
    ring(c, 0.3, 0.38, 0.46, 0.64, 0.72, 0.8, 1.0, much=1.6)
    # Colpito: la trivella, urtata, gira da sola e lo confonde; tasta l'aria per capire da dove e' venuto.
    c = do("colpito", 0.74, x=".06:-10 .2:-7 .5:0", y=".06:-2 .16:-10 .4:-5 .6:0", dive=".06:-3 .16:2 .3:0", head=".06:-12 .16:8 .28:-9 .38:6 .48:-5 .62:0", nod=".16:4 .4:0", reach=".06:-9 .2:-4 .34:5 .48:0", ruff=".07:-20 .2:14 .32:-8 .5:0", crest=".07:-18 .2:14 .32:-8 .5:0", fn_x=".06:0 .14:-10 .4:-10 .54:0", fn_y=".06:0 .1:10 .14:0 .4:0 .47:7 .54:0")
    spin(c, 0.04, 0.4, 8.0)
    ring(c, 0.05, much=4.5, late=0.012)
    # Schiva: giu'. In un attimo e' mezzo sotto le proprie pale, e resta fuori solo la pietra.
    c = do("schiva", 0.55, (0.13, 0.36), x=".1:2 .3:2 .46:0", y=f".08:{-d + 4} .13:{-d + 8} .3:{-d + 6} .46:0", head=".08:12 .3:11 .46:0", nod=".08:5 .3:5 .45:0", reach=".08:-6 .3:-6 .45:0", fn_x=".08:20 .3:20 .46:0", fn_y=".04:0 .06:8 .09:0 .34:0 .4:8 .46:0", ff_x=".08:14 .3:14 .47:0", ff_y=".04:0 .06:8 .09:0 .35:0 .41:8 .47:0", hn_x=".08:-12 .3:-12 .46:0", ruff=".08:-16 .3:-10 .5:0", crest=".08:-22 .3:-18 .5:0")
    ring(c, 0.09, 0.2)
    c = do("balza", 0.7, (0.42,), y="0:-14 .1:4 .24:7 .42:-15 .5:-8 .58:-3 .68:0", rear="0:0 .1:6 .2:0", dive="0:3 .16:0 .3:8 .42:9 .54:2 .66:0", head="0:4 .12:-8 .32:4 .44:8 .56:0", squash="0:.04 .12:-.03 .4:0 .44:.05 .54:0", front="0:0 .05:1 .32:1 .41:0", back="0:0 .08:1 .37:1 .43:0", fn_x="0:0 .16:22 .42:20 .62:0", ff_x="0:0 .16:18 .42:16 .62:0", fn_g="0:0 .16:-28 .36:-14 .42:0", ff_g="0:0 .16:-28 .36:-14 .42:0", hn_g="0:0 .14:32 .36:0", hf_g="0:0 .14:32 .36:0", ruff="0:0 .16:-12 .45:14 .6:0", crest="0:0 .16:12 .45:-16 .6:0")
    ring(c, 0.42)
    # A terra: le pale scivolano via in avanti, si spiaccica, la trivella fa ancora due giri a vuoto e si ferma.
    c = do("cade", 1.0, (0.35,), x=".07:-6 .22:2 .4:5 1.0:5", y=f".1:-4 .24:-14 .36:{-d - 1} .44:{-d + 3} .52:{-d} 1.0:{-d}", dive=".1:0 .24:5 .36:0", kneel=".3:0 .37:5 .5:4 .62:7 1.0:7", head=".07:-9 .24:6 .38:4 .48:-6 .6:19 .67:14 .74:17 1.0:17", nod=".24:3 .4:0 .5:0 .6:7 1.0:7", squash=".33:0 .37:.06 .48:0", fn_x=f".1:0 .34:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".1:0 .34:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".16:0 .36:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".16:0 .36:{r.splay[3]} 1.0:{r.splay[3]}", ruff=".08:-16 .38:16 .5:-4 .64:8 1.0:6", crest=".08:-14 .38:-20 .52:-4 .66:-14 1.0:-12")
    spin(c, 0.3, 0.8, 4.0)
    ring(c, 0.06, 0.37, much=3.4)
    c = made["si_rialza"] = rise(r, made["cade"], 1.2, (0.16, 0.56), y=".16:0 .27:8 .42:6 .52:0 .66:-5 .8:4 .92:-4 1.05:0", dive=".3:0 .5:6 .74:0", head=".3:-4 .5:7 .72:-6 .8:5 .88:-5 .96:3 1.08:0", ruff=".72:12 .8:-12 .88:12 .96:-8 1.08:0", crest=".72:12 .8:-12 .88:12 .96:-8 1.08:0", fn_y=".2:0 .28:6 .36:0 .44:0 .52:9 .6:0", ff_y=".28:0 .36:6 .44:0 .52:0 .6:9 .68:0")
    spin(c, 0.62, 0.98, 9.0)
    ring(c, 0.8, 0.88, much=2.0)
    # Stanco si appoggia sulla trivella; impaurito e' rasoterra, immobile, e sono i cristalli a tradirlo; pronto e' un motore acceso.
    do("stanco", 3.2, loop=True, y=wave(2.0, 0.0, 2, -15.0), puff=wave(0.016, 0.0, 2), dive=5.0, head=wave(1.5, 0.1, 2, 9.0), nod=8.0, ruff=wave(3.0, 0.2, 2, -5.0), crest=-10.0, fn_x=12.0, ff_x=8.0)
    hum(do("teme", 1.2, loop=True, x=-4.0, y=-22.0, head=8.0, nod=4.0, reach=-7.0, ruff=-14.0, crest=-20.0, fn_x=8.0, ff_x=6.0, hn_x=-6.0), 2.2, 16)
    c = do("pronto", 1.6, loop=True, x=wave(1.0, 0.0, 8, -5.0), y=wave(0.8, 0.0, 8, -13.0), dive=5.0, head=wave(1.0, 0.0, 8, 0.0), nod=3.0, reach=-3.0, ruff=wave(2.0, 0.0, 8, 6.0), crest=wave(2.0, 0.0, 8, 6.0), fn_x="0:12 .5:12 .6:20 .7:20 .82:6 1.1:6 1.25:12", fn_y="0:0 .5:0 .56:10 .62:0 .86:0 1.1:0 1.18:4 1.25:0", ff_x=12.0, hn_x=-8.0)
    spin(c, 0.0, 1.6, 5.0)
    hum(c, 1.2, 8)
    # Contento: due bracciate a vuoto e la trivella che canta. Quando si vince si tuffa, riemerge, e si tuffa ancora.
    c = do("esulta", JOY, y=".08:-12 .2:-4 .3:-12 .42:-4 .54:-10", dive=".08:3 .2:-2 .3:3 .42:-2 .54:2", head=".08:5 .2:-10 .3:4 .42:-10 .54:3", ruff=".1:-8 .22:12 .32:-8 .44:12 .56:0", crest=".1:-8 .22:12 .32:-8 .44:12 .56:0", fn_x=".06:0 .18:26 .28:4 .5:0", fn_y=".06:0 .14:26 .22:22 .3:0", fn_g=".06:0 .16:-34 .3:0", ff_x=".28:0 .4:24 .52:4 .6:0", ff_y=".28:0 .36:28 .44:24 .53:0", ff_g=".28:0 .38:-34 .53:0")
    spin(c, 0.06, 0.6, 11.0)
    ring(c, 0.1, 0.3, 0.52)
    c = do("trionfa", TRIUMPH, y=".08:-14 .2:11 .32:12 .46:-16 .58:-10 .66:-14 .76:10 .86:10 .98:-14", rear=".08:0 .17:9 .26:0 .64:0 .73:9 .8:0", dive=".2:0 .34:14 .46:12 .6:2 .74:0 .88:14 .98:10", head=".08:5 .2:-8 .34:8 .46:7 .58:-6 .66:4 .76:-8 .88:8 .98:5", squash=".08:.03 .2:-.02 .46:.05 .56:0 .76:-.02 .98:.05", front=".08:0 .13:1 .36:1 .45:0 .64:0 .69:1 .9:1 .97:0", back=".08:0 .15:1 .42:1 .48:0 .64:0 .71:1 .95:1 1.0:0", fn_x=".1:0 .22:22 .46:18 .62:0 .76:22 .98:14", ff_x=".1:0 .22:18 .46:14 .62:0 .76:18 .98:10", hn_g=".12:0 .22:30 .42:0 .68:0 .78:30 .95:0", hf_g=".12:0 .22:30 .42:0 .68:0 .78:30 .95:0", ruff=".2:-12 .48:14 .6:0 .76:-12 1.0:12", crest=".2:12 .48:-16 .6:0 .76:12 1.0:-14")
    spin(c, 0.1, 1.04, 11.0)
    ring(c, 0.46, 0.98, much=3.4)
    c = do("sussulta", FLINCH, y=".07:-22 .32:-18 .5:0", x=".07:-4 .3:-3 .5:0", head=".07:8 .3:6 .5:0", reach=".07:-9 .3:-7 .5:0", ruff=".07:-20 .3:-12 .5:0", crest=".07:-22 .3:-16 .5:0")
    ring(c, 0.06, much=3.6)
    return made
