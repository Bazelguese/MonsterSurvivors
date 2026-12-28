"""Arenigma: la guardiana seduta, la bambina che si sente gia' regina. Non ha mai fretta: la testa resta dritta e in piano
qualunque cosa faccia il corpo, parla con una zampa sola, e se qualcosa la scompone si rimette a posto prima di rispondere.
Le alette non reggono il suo peso: servono a darsi importanza."""

import numpy as np

from rig_four import TAU, book, gait, rise, scaled
from rig_moves import wave


def wings(text):
    """Le alette insieme: + = aperte in su."""
    return {"wn1": text, "wn2": scaled(text, 0.6), "wf1": scaled(text, 0.9)}


def beat(times, much, middle=0.0, late=0.0):
    return {"wn1": wave(much, late, times, middle), "wn2": wave(0.6 * much, late - 0.08, times, 0.5 * middle), "wf1": wave(0.9 * much, late - 0.03, times, 0.9 * middle)}


def clips(r):
    d = r.down
    made, do = book(r)
    # Fermo: fa la statua. Inclina la testa come chi ha appena fatto una domanda, aspetta la risposta, non arriva.
    do("fermo", 5.6, loop=True, puff=wave(0.007, 0.0, 2), head="1.4:0 2.0:-9 3.6:-9 4.2:0", nod="1.4:0 2.0:-2 3.6:-2 4.2:0", lid=".8:0 .95:1 1.05:1 1.2:0 3.0:0 3.1:.6 3.6:.6 3.8:0", cloth="1.6:0 2.1:7 2.6:3 3.6:3 4.3:-5 4.8:0", scarf=wave(2.0, 0.1, 2), tail="0:0 1.2:0 1.4:22 1.7:4 4.4:4 4.6:20 5.0:0", **wings("2.4:0 2.7:20 2.9:6 3.1:18 3.4:0 4.6:0 4.85:16 5.2:0"))
    # Cammina come un gatto sul muro: una zampa alla volta, alta, piegata, posata davanti all'altra. La testa non si muove.
    made["cammina"] = gait(r, 0.92, (0.0, 0.5, 0.72, 0.22), 0.66, 30.0, 20.0, curl=32.0, y=wave(1.6, 0.1, 2, 0.5), dive=wave(1.6, 0.1, 1), head=wave(-1.6, 0.1, 1, -4.0), cloth=wave(3.0, 0.0, 2), scarf=wave(4.0, 0.1, 2), tail=wave(10.0, 0.1, 1, 22.0), wn1=6.0, wf1=6.0)
    # Corre a balzi, con le alette che si aprono a ogni volo e la fanno arrivare un po' piu' in la'.
    made["corre"] = gait(r, 0.5, (0.5, 0.58, 0.0, 0.08), 0.36, 48.0, 18.0, curl=(34.0, 28.0), lift=lambda p: 4.0, y=lambda p: 3.0 + 6.0 * np.sin(TAU * (p - 0.14)), dive=lambda p: 6.0 * np.sin(TAU * (p - 0.42)), head=lambda p: -5.0 - 5.0 * np.sin(TAU * (p - 0.42)), cloth=wave(7.0, 0.8, 1, 6.0), scarf=wave(7.0, 0.7, 1), tail=wave(8.0, 0.2, 1, 22.0), **beat(1, 26.0, 14.0, 0.0))
    made["galoppa"] = gait(r, 0.3, (0.46, 0.54, 0.0, 0.08), 0.26, 64.0, 20.0, curl=(36.0, 30.0), lift=lambda p: 6.0, y=lambda p: 5.0 + 7.0 * np.sin(TAU * (p - 0.16)), dive=lambda p: 6.0 * np.sin(TAU * (p - 0.42)), head=lambda p: -4.0 - 5.0 * np.sin(TAU * (p - 0.42)), reach=4.0, cloth=wave(6.0, 0.8, 1, 12.0), scarf=wave(6.0, 0.7, 1, 6.0), tail=wave(6.0, 0.2, 1, 26.0), **beat(2, 22.0, 20.0, 0.0))
    # Colpisce come chi mette un timbro: si siede dritta, alza una zampa sola, la tiene li' un attimo, e la cala.
    do("morde", x=".3:-5 .38:-5 .46:8 .78:7 1.05:0", rear=".12:0 .3:8 .39:9 .46:0", dive=".42:0 .47:5 .76:3 .95:0", y=".3:2 .46:-5 .76:-3 1.0:0", head=".3:7 .39:8 .47:-2 .76:-1 1.0:0", lid=".1:0 .2:.6 .38:.6 .44:0 .8:0 .9:1 1.0:0", fn_x=".1:0 .28:26 .39:26 .46:30 .78:28 1.04:0", fn_y=".1:0 .28:26 .39:30 .46:0 .78:0 .92:12 1.04:0", fn_g=".1:0 .28:-24 .39:-28 .46:0 .78:0 .92:18 1.04:0", cloth=".3:5 .48:-16 .6:6 .75:0", scarf=".3:-4 .48:12 .62:-5 .8:0", tail=".3:18 .4:20 .48:-8 .62:12 .85:0", **wings(".3:22 .4:26 .48:-16 .6:6 .8:0"))
    # Il salto: un balzo ad ali aperte, plana, atterra leggera e si rimette seduta dritta come se non fosse successo niente.
    do("piomba", y=f".22:-13 .3:-12 .42:16 .52:22 .6:18 .69:-13 .84:-4 .98:0 1.3:0", rear=".3:0 .4:16 .52:6 .6:0 .84:0 .98:9 1.16:9 1.32:0", dive=".5:0 .6:9 .68:7 .82:0", x=".24:-6 .44:4 .7:6 .98:-3 1.32:0", head=".24:7 .42:-12 .56:-3 .7:4 .98:7 1.16:7 1.34:0", front=".3:0 .37:1 .6:1 .68:0 .84:0 .94:.15 1.2:.15 1.3:0", back=".3:0 .37:1 .61:1 .69:0",
       fn_x=".3:0 .44:22 .6:26 .7:8 .95:0", ff_x=".3:0 .44:16 .6:20 .7:6 .95:0", fn_y=".32:0 .46:12 .6:10 .68:0", ff_y=".32:0 .46:14 .6:12 .69:0", fn_g=".32:0 .46:-26 .6:-12 .68:0", ff_g=".32:0 .46:-20 .6:-10 .68:0", hn_g=".3:0 .4:36 .6:10 .7:0", hf_g=".3:0 .4:36 .6:10 .7:0", hn_x=".34:0 .5:8 .68:0", hf_x=".34:0 .5:8 .68:0", lid=".9:0 1.0:1 1.2:1 1.28:0",
       cloth=".28:-8 .44:16 .6:14 .7:-18 .84:7 1.0:0", scarf=".44:12 .7:-12 .86:4 1.0:0", tail=".28:-10 .44:-22 .6:26 .72:-10 .95:18 1.3:0", **wings(".28:-16 .38:52 .46:20 .56:50 .64:44 .7:-8 .86:12 1.05:0"))
    # Lo sguardo: chiude gli occhi. Non si muove niente. Li apre, e basta quello: copricapo e alette saltano indietro.
    do("soffia", x=".33:0 .37:4 .6:3 .9:0", head=".22:5 .32:6 .36:-7 .62:-5 .9:0", nod=".22:3 .32:3 .36:-2 .6:0", lid=".12:1 .325:1 .345:-.1 .7:0", puff=".28:.018 .35:-.006 .5:0", cloth=".33:0 .38:20 .5:9 .62:14 .9:0", scarf=".33:0 .39:16 .52:5 .64:9 .9:0", tail=".24:8 .32:8 .37:30 .55:14 .9:0", **wings(".22:-10 .32:-12 .36:46 .46:32 .62:36 .9:0"))
    # Posa la zampa davanti a se', con cura, e ci si china sopra: il sigillo.
    do("posa", dive=".3:7 .62:7 .92:0", y=".3:-5 .62:-5 .92:0", x=".3:4 .62:4 .92:0", head=".3:8 .62:8 .92:0", nod=".34:4 .62:4 .9:0", lid=".28:.8 .62:.8 .8:0", fn_x=".08:0 .22:24 .34:32 .64:32 .9:0", fn_y=".08:0 .2:22 .28:14 .34:0 .64:0 .78:12 .9:0", fn_g=".08:0 .2:-20 .34:0 .64:0 .78:16 .9:0", cloth=".34:-7 .62:-5 .9:0", tail=".34:22 .6:18 .9:0", **wings(".34:16 .44:8 .6:12 .9:0"))
    # Chiama: seduta alta, ali su, la zampa tesa a indicare. Resta cosi', e il cielo obbedisce.
    do("chiama", rear=".08:0 .27:13 .84:13 1.02:0", x=".27:-4 .84:-4 1.05:0", y=".1:-4 .27:2 .84:2 1.02:-4 1.15:0", head=".27:3 .84:1 1.04:4 1.2:0", front=".1:0 .24:.2 .84:.2 1.0:0", fn_x=".1:0 .27:36 .56:38 .84:37 1.02:4 1.1:0", fn_y=".1:0 .27:34 .56:37 .84:36 .96:16 1.04:0", fn_g=".1:0 .27:-34 .84:-36 .98:-10 1.05:0", cloth=".27:8 .5:3 .84:6 1.05:-10 1.2:0", scarf=".27:7 .84:5 1.05:-8 1.2:0", tail=".27:26 .55:16 .84:26 1.05:0", **wings(".27:48 .45:38 .64:48 .84:44 1.03:-8 1.15:0"))
    # Incita: un inchino, le alette che si aprono; poi rialza il mento.
    do("incita", dive=".2:0 .5:9 .82:9 1.1:0", y=".5:-6 .82:-6 1.1:0", head=".2:-6 .5:11 .82:11 1.06:-7 1.3:0", nod=".5:4 .82:4 1.0:0", lid=".3:0 .46:1 .86:1 1.0:0", fn_x=".22:0 .5:14 .82:14 1.05:0", cloth=".2:4 .52:-10 .82:-7 1.08:9 1.3:0", scarf=".52:-6 1.08:7 1.3:0", tail=".5:26 .82:26 1.1:8 1.3:0", **wings(".2:-6 .52:36 .62:28 .82:34 1.1:0"))
    # Colpita: il copricapo le va di traverso. Chiude gli occhi, lo rimette a posto con uno scatto della testa, naso in su.
    do("colpito", 0.95, x=".07:-9 .22:-7 .5:0", rear=".07:7 .2:0", y=".18:-5 .4:0", front=".05:.6 .16:0", head=".06:-20 .18:12 .32:9 .42:-13 .5:-6 .8:-6", lid=".05:1 .2:.4 .3:1 .72:1 .82:0", cloth=".07:-24 .2:14 .34:10 .44:-18 .54:5 .7:0", scarf=".08:-14 .22:10 .45:-9 .6:0", tail=".07:30 .2:-10 .44:18 .7:0", **wings(".07:44 .2:-10 .42:20 .6:0"))
    # Schiva: le ali per una volta servono: un colpo solo, si alza da terra, e si riposa dov'era.
    do("schiva", y=".07:-6 .16:17 .28:15 .4:0 .46:-3", front=".08:0 .11:1 .34:1 .4:0", back=".08:0 .11:1 .34:1 .4:0", rear=".16:5 .32:2 .42:0", head=".16:-7 .42:3 .52:0", fn_g=".1:0 .18:26 .36:0", hn_g=".1:0 .18:20 .36:0", cloth=".08:-6 .18:-12 .42:10 .54:0", scarf=".18:-10 .42:8 .54:0", tail=".18:-14 .42:14 .54:0", **wings(".07:-16 .13:46 .19:-18 .25:44 .32:-14 .42:12 .52:0"))
    do("balza", y="0:-10 .1:6 .2:15 .3:10 .42:-8 .54:0", rear="0:0 .1:10 .22:2 .3:0", dive=".24:0 .36:5 .43:4 .54:0", head="0:6 .12:-10 .3:-2 .43:5 .58:0", front="0:0 .06:1 .36:1 .42:0", back="0:0 .07:1 .37:1 .43:0", fn_x=".05:0 .18:14 .34:16 .44:0", ff_x=".05:0 .18:8 .34:10 .44:0", fn_g=".04:0 .14:-24 .28:-20 .38:0", ff_g=".04:0 .14:-18 .28:-14 .38:0", hn_g=".04:0 .14:30 .26:16 .38:0", hf_g=".04:0 .14:30 .26:16 .38:0",
       cloth="0:-6 .14:13 .32:6 .45:-13 .6:0", tail="0:0 .14:-18 .3:22 .46:-8 .62:0", **wings("0:-12 .1:46 .19:10 .28:40 .44:-10 .58:0"))
    # Cade nella posa della sfinge: si distende con le zampe avanti, la testa ancora alta. Poi anche quella, piano.
    do("cade", y=f".08:2 .34:{-d + 6} .42:{-d} 1.0:{-d}", x=".07:-5 .34:3 1.0:3", rear=".07:6 .16:0", head=".07:-14 .2:4 .36:-6 .6:-7 .86:11 1.0:10", nod=".6:0 .86:9 1.0:9", lid=".06:1 .16:.3 .5:.4 .82:1 1.0:1", fn_x=f".12:0 .34:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".12:0 .34:{r.splay[1]} 1.0:{r.splay[1]}", fn_y=".12:0 .22:7 .34:0", ff_y=".14:0 .24:7 .34:0", hn_x=f".2:0 .4:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".2:0 .4:{r.splay[3]} 1.0:{r.splay[3]}", cloth=".07:-16 .22:12 .38:-8 .6:0 .88:-7 1.0:-4", scarf=".08:-10 .38:8 1.0:4", tail=".08:26 .38:-6 .6:10 .86:-20 1.0:-20", **wings(".07:40 .36:14 .6:16 .88:-22 1.0:-20"))
    # Si rialza: prima gli occhi, poi la testa, poi tutto il resto; una scrollata, e il mento su.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.24, 0.7), head=".08:0 .26:-12 .5:-9 .8:-8 .88:7 .96:-8 1.1:0", lid=".06:0 .16:-.9 .24:-.6 .5:0", rear=".4:0 .62:6 .82:0", cloth=".3:7 .86:0 .9:-12 .98:11 1.08:-5 1.2:0", scarf=".9:-8 .98:8 1.1:0", tail=".5:10 .8:22 1.1:0", **wings(".5:10 .84:0 .9:30 1.0:8 1.08:24 1.2:0"))
    # Stanca tiene la schiena dritta ma la testa no; impaurita si raccoglie dietro una zampa, sbircia col mento su, e ci torna; pronta e' un gatto prima del balzo.
    do("stanco", 3.6, loop=True, y=wave(1.0, 0.0, 1, -7.0), puff=wave(0.012, 0.0, 1), head="0:9 1.4:13 2.2:14 2.5:4 3.0:7", nod="0:3 2.2:7 2.5:1 3.0:2", lid="0:.6 1.6:.9 2.2:.9 2.5:.3 3.0:.5", cloth=wave(2.0, 0.2, 1, -4.0), tail=-16.0, fn_x=6.0, **beat(1, 2.0, -20.0))
    do("teme", 1.8, loop=True, x="0:-6 .02~.86:-6:.9:.07 .92:-6 1.04:-2 1.36:-2 1.46:-6 1.48~1.78:-6:.9:.07 1.8:-6", y="0:-11 .9:-11 1.04:-6 1.36:-6 1.46:-12 1.8:-11", rear="0:4 .9:4 1.04:1 1.36:1 1.46:5 1.8:4", head="0:15 .9:15 1.04:-3 1.18:-3 1.24:3 1.36:3 1.46:16 1.8:15", nod="0:8 .9:8 1.04:0 1.36:0 1.46:8 1.8:8", reach="0:-12 .9:-12 1.04:-3 1.36:-3 1.46:-12 1.8:-12", lid="0:1 .94:1 1.02:0 1.36:0 1.42:1 1.8:1",
       front=0.2, fn_x="0:24 .9:24 1.04:18 1.36:18 1.46:24 1.8:24", fn_y="0:24 .02~.86:24:1.2:.07 .92:24 1.04:15 1.36:15 1.46:25 1.48~1.78:24:1.2:.07 1.8:24", fn_g=-22.0, cloth="0:-6 .02~.86:-6:4:.07 .92:-6 1.04:8 1.2:-3 1.36:0 1.46:-12 1.48~1.78:-6:4:.07 1.8:-6", scarf="0:0 .9:0 1.04:6 1.36:4 1.46:-6 1.8:0", tail="0:-20 .9:-20 1.04:12 1.36:12 1.46:-22 1.8:-20", **wings("0:-14 .02~.86:-14:5:.07 .92:-14 1.04:34 1.36:30 1.46:-16 1.48~1.78:-14:5:.07 1.8:-14"))
    do("pronto", 1.2, loop=True, x=wave(3.5, 0.0, 2), y=wave(1.5, 0.2, 2, -10.0), dive=wave(2.0, 0.0, 2, 11.0), head=wave(2.0, 0.3, 2, -11.0), reach=4.0, cloth=wave(3.0, 0.2, 2, 4.0), tail=wave(24.0, 0.0, 1, 14.0), fn_x="0:10 .12:10 .24:16 .36:10 1.2:10", fn_y="0:0 .12:0 .24:11 .36:0 1.2:0", fn_g="0:0 .12:0 .24:-14 .36:0 1.2:0",
       ff_x="0:7 .72:7 .84:13 .96:7 1.2:7", ff_y="0:0 .72:0 .84:11 .96:0 1.2:0", ff_g="0:0 .72:0 .84:-14 .96:0 1.2:0", **beat(2, 9.0, 18.0))
    # Contenta non lo ammette: petto in fuori, occhi chiusi, e le alette che la tradiscono. Vinto: il timbro, e poi le ali.
    do("esulta", rear=".1:0 .22:6 .5:6 .62:0", head=".1:3 .24:-8 .5:-8 .64:0", puff=".24:.02 .5:.02 .64:0", lid=".14:1 .52:1 .62:0", cloth=".24:6 .5:4 .64:0", tail=".2:24 .35:12 .5:24 .64:0", **wings(".12:0 .2:34 .28:6 .36:34 .44:6 .52:32 .64:0"))
    do("trionfa", rear=".08:0 .22:11 .36:12 .46:0 .6:0 .74:8 1.0:8", y=".46:-6 .6:0", dive=".42:0 .47:5 .58:0", head=".22:7 .36:8 .48:-2 .74:-3 1.0:-6", front=".5:0 .74:.15 1.0:.15", lid=".62:0 .74:1 1.05:1", fn_x=".08:0 .22:26 .36:26 .46:28 .62:26 .74:8 1.0:4", fn_y=".08:0 .22:26 .36:30 .46:0 .64:0 .7:10 .78:0", fn_g=".08:0 .22:-24 .36:-28 .46:0", cloth=".22:6 .48:-16 .6:7 .76:4", scarf=".48:12 .62:-5 .78:0", tail=".22:18 .48:-8 .7:26 1.05:26", **wings(".22:20 .37:26 .48:-16 .62:30 .74:46 .86:36 .98:46"))
    do("sussulta", y=".06:7 .16:-4 .34:0", x=".06:-5 .4:0", head=".06:-14 .2:6 .36:-5 .5:0", front=".04:.7 .1:0", back=".04:.7 .1:0", lid=".04:-.1 .2:-.1 .28:1 .42:1 .5:0", cloth=".07:-18 .2:12 .34:-4 .5:0", scarf=".07:-10 .2:8 .4:0", tail=".06:36 .3:12 .5:0", **wings(".06:50 .22:30 .36:8 .5:0"))
    return made
