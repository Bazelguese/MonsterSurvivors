"""Corteccino: un coniglietto soffice con una maschera che non sbatte mai le palpebre quando ti guarda. Sta fermo troppo a
lungo, poi gira la testa di scatto. Saltella, si stringe addosso l'orecchio lungo, fa cucu'. E' tenero, e c'e' qualcosa che
non va. L'orecchio lungo e' la sua mano: ci si avvolge, ci saluta, ci frusta."""

import numpy as np

from rig_four import TAU, book, follow, layers, rise
from rig_moves import wave

EAR = {"ear_near": 0.75, "ear_tip": 0.9}      # l'orecchio lungo: + = si alza e passa in avanti; la punta dopo


def clips(r):
    d = r.down
    a, b, e, g = r.splay
    made, do = book(r)
    # Fermo: immobile. TAC, la testa si piega di lato e resta li'. Ti guarda. TAC, torna dritta. Il naso trema appena.
    do("fermo", 5.0, loop=True, puff=wave(0.012, 0.0, 2), head="0:0 1.0:0 ^1.06:-11 2.6:-11 ^2.66:8 3.5:8 ^3.56:0 4.4:0", nod="2.6:0 ^2.66:3 3.5:3 ^3.56:0", lid="4.1:0 4.17:1 4.26:1 4.36:0", ear_far="0:0 1.02:0 1.12:10 1.3:0 2.62:0 2.74:-12 2.95:0 4.0:0 4.06:9 4.12:0 4.2:9 4.3:0", tail1=wave(2.0, 0.2, 1), **layers(follow(EAR, "0:0 1.0:0 1.12:10 1.3:-4 1.5:0 2.62:0 2.76:-12 2.95:5 3.15:0 3.5:0 3.64:9 3.84:-3 4.0:0", 0.05), {"ear_tip": wave(2.0, 0.1, 1)}))
    # Colpisce con l'orecchio: china la testa, l'orecchio gira sopra come una frusta e schiocca davanti. La maschera non cambia faccia.
    do("morde", x=".3:-5 .46:7 .62:5 .8:3 1.02:0", kneel=".12:0 .3:-3 .46:7 .62:5 .85:0", y=".3:-3 .4:2 .47:-6 .7:-3 .95:0", head=".14:-4 .3:-15 .4:-6 .47:20 .62:15 .76:4 .95:0", nod=".3:-2 .47:6 .7:4 .9:0", fn_y=".28:0 .36:8 .45:0", ff_y=".28:0 .36:8 .45:0", fn_x=".28:0 .45:7 .8:7 .95:0", ff_x=".28:0 .45:7 .8:7 .95:0", ear_far=".3:-14 .47:26 .62:-8 .8:4 .95:0", tail1=".3:-10 .47:10 .7:0", **follow(EAR, ".12:-10 .29:-26 .37:40 .46:118 .53:96 .66:88 .86:20 .98:-8 1.08:0", 0.012))
    # Piomba: due balzelli da niente, innocenti... e al terzo e' in aria con tutte e quattro le zampe avanti.
    do("piomba", y=f".05:0 .1:5 .15:-1 .2:6 .26:-4 .3:-9 .42:18 .54:26 .63:10 .68:{-d + 4} .74:{-d + 10} .82:{-d + 5} .98:{-d + 5} 1.18:0", x=".1:2 .2:4 .3:-5 .5:7 .7:9 1.0:7 1.26:0", rear=".3:-3 .42:13 .54:6 .64:-4 .7:0", kneel=".6:0 .68:5 .78:0", front=".04:0 .07:1 .13:1 .15:0 .17:1 .24:1 .26:0 .3:0 .34:1 .6:1 .67:0", back=".04:0 .07:1 .13:1 .15:0 .17:1 .24:1 .26:0 .3:0 .35:1 .6:1 .67:0", fn_x=f".3:0 .52:22 .67:{a} 1.0:{a} 1.16:0", ff_x=f".3:0 .52:20 .67:{b} 1.0:{b} 1.16:0", hn_x=f".3:0 .46:-6 .58:14 .67:4 1.0:4 1.16:0", fn_g=".32:0 .48:-26 .64:0", ff_g=".32:0 .48:-22 .64:0", hn_g=".3:0 .42:14 .56:-8 .66:0", hf_g=".3:0 .42:12 .56:-8 .66:0",
       head=".1:-4 .2:-4 .3:9 .44:-10 .6:6 .69:14 .82:0 1.0:-6 1.2:0", ear_far=".1:-8 .2:-8 .3:6 .46:-24 .7:26 .84:-8 1.0:0", tail1=".42:12 .7:-10 .9:0", **follow(EAR, ".1:-12 .2:-12 .3:10 .46:-30 .6:10 .71:52 .86:-12 1.0:8 1.16:0", 0.02))
    # Soffia: scuote la testa in fretta come un bagnato; dai germogli partono le spine.
    do("soffia", kneel=".24:-3 .34:4 .54:4 .8:0", y=".24:-2 .34:-3 .54:-3 .8:0", head=".12:-8 .24:-16 .32:15 .38:-9 .44:14 .5:-8 .56:11 .64:-3 .76:0", nod=".24:-2 .34:4 .56:3 .75:0", x=".24:-4 .34:4 .54:3 .85:0", lid=".28:0 .33:1 .56:1 .64:0", ear_far=".24:-22 .33:28 .39:-14 .45:26 .51:-12 .57:20 .68:-6 .8:0", tail1=".3~.56:0:8:.06", **follow(EAR, ".24:-30 .34:44 .4:4 .46:42 .52:4 .58:38 .7:-10 .84:0", 0.01))
    # Posa: scava una buchetta, ci mette qualcosa, e ci batte sopra con l'orecchio. Pat pat. Poi ti guarda.
    do("posa", dive=".12:5 .5:5 .66:0", y=".14:-3 .5:-3 .66:0", head=".14:14 .5:15 .6:14 ^.67:-7 .86:-7 1.02:0", nod=".14:4 .56:4 .64:0", fn_x=".06:0 .12:12 .17:-3 .22:12 .27:-3 .34:8 .5:8 .62:0", ff_x=".08:0 .15:10 .2:-3 .25:10 .3:-3 .36:7 .5:7 .64:0", fn_y=".06:0 .1:8 .12:0 .17:0 .2:8 .22:0 .27:0 .31:6 .34:0 .5:0 .56:6 .62:0", ff_y=".08:0 .13:8 .15:0 .2:0 .23:8 .25:0 .3:0 .33:5 .36:0 .52:0 .58:6 .64:0", ear_far=".14:10 .5:14 .68:-16 .85:0", lid=".12:.4 .56:.4 .62:0", tail1=".14:12 .5:10 .7:0", **follow(EAR, ".14:14 .3:40 .37:84 .42:60 .48:86 .54:60 .68:-12 .84:0", 0.008))
    # Chiama: cucu'. Sparisce dietro le zampe con l'orecchio stretto addosso... aspetta... e TAC, eccolo, dritto, la testa storta.
    do("chiama", y=f".12:{-d + 5} .3:{-d + 3} .42:{-d + 3} ^.5:4 .84:3 1.06:0", rear=f".44:0 ^.5:7 .84:7 1.04:0", kneel=".12:5 .42:6 ^.5:0", head=".12:18 .42:19 ^.5:-15 .84:-15 1.04:3 1.15:0", nod=".12:5 .42:6 ^.5:-2 .84:-2 1.02:0", lid=".08:1 .43:1 ^.5:0", front=".44:0 ^.5:.3 .84:.3 1.0:0", fn_x=".12:7 .42:7 .5:0", ff_x=".12:6 .42:6 .5:0", ear_far=".12:22 .42:20 .53:-22 .64:-10 .84:-14 1.05:6 1.18:0", tail1=".12:6 .5:-8 .84:-8 1.05:0", **follow(EAR, ".12:-56 .3:-62 .42:-60 .53:34 .64:-12 .84:-18 1.05:8 1.18:0", 0.008))
    # Incita: batte il piede. Tum. Tum. Tum-tum-tum. Come i conigli quando c'e' pericolo; ma lui sembra contento.
    hits = (0.56, 0.72, 0.86, 0.94, 1.02)
    foot = "0:0 " + " ".join(f"{t - 0.055:.3f}:{12 if t < 0.8 else 9} {t:.3f}:0" for t in hits)
    do("incita", y=".2:-2 .5:-1 .56:-3 .64:0 .72:-3 .8:0 1.02:-3 1.2:0", hn_y=foot, hf_y=foot, hn_g="0:0 " + " ".join(f"{t - 0.055:.3f}:-12 {t:.3f}:0" for t in hits), rear=".2:2 .5:4 1.02:4 1.25:0", front=".3:0 .5:.15 1.02:.15 1.2:0", head="^.24:9 .5:9 ^.56:-6 .66:-6 ^.72:-10 .82:-8 1.02:-12 1.25:0", ear_far=".5:-10 .57:12 .66:-8 .73:12 .87:10 .95:-4 1.03:12 1.2:0", tail1=".5:-6 1.02:-6 1.2:0", **follow(EAR, ".5:-14 .58:14 .66:-10 .74:14 .88:12 .96:-6 1.04:16 1.2:-4 1.32:0", 0.012))
    # Colpito: la testa scatta all'indietro e ci resta un attimo di troppo. Poi TAC, torna a guardarti.
    do("colpito", 1.0, x=".05:-9 .2:-8 .5:-4 .75:0", rear=".05:6 .2:3 .4:0", y=".05:3 .16:-4 .5:-2 .7:0", front=".04:.6 .14:.2 .2:0", head=".05:-24 .5:-22 ^.56:6 .66:3 .76:0", lid=".04:1 .12:1 .18:0", ear_far=".06:28 .2:-16 .36:-8 .58:16 .7:-4 .82:0", tail1=".06:10 .2:-6 .34:0", **follow(EAR, ".06:36 .2:-24 .36:-12 .58:20 .7:-8 .84:0", 0.015))
    # Schiva: si schiaccia a terra e si avvolge nell'orecchio, a occhi chiusi: se non ti vedo non ci sono.
    do("schiva", y=f".09:{-d + 3} .14:{-d + 6} .33:{-d + 4} .47:0", x=".1:-4 .33:-3 .5:0", head=".09:13 .33:13 .46:0", nod=".1:7 .33:7 .44:0", lid=".05:1 .34:1 .43:0", fn_x=".1:7 .33:7 .46:0", ff_x=".1:6 .33:6 .46:0", ear_far=".1:30 .33:28 .47:0", **follow(EAR, ".1:-58 .33:-60 .47:8 .54:0", 0.004))
    do("balza", y="0:-9 .12:8 .24:14 .34:5 .42:-9 .5:2 .58:0", rear="0:-3 .12:12 .28:-2 .38:-6 .43:0", head="0:8 .13:-7 .3:4 .44:11 .56:0", front="0:0 .05:1 .33:1 .4:0", back="0:0 .08:1 .35:1 .42:0", fn_g="0:0 .15:-20 .36:0", ff_g="0:0 .15:-16 .36:0", hn_g="0:0 .15:12 .38:0", hf_g="0:0 .15:10 .38:0", ear_far="0:8 .15:-22 .32:0 .45:24 .58:-6 .67:0", tail1="0:0 .15:10 .44:-10 .56:0", **follow(EAR, "0:8 .15:-30 .3:4 .46:40 .57:-6 .68:0", 0.004))
    # Cade: si affloscia come un pupazzo a cui hanno tolto l'imbottitura. Gli occhi restano aperti fino all'ultimo.
    do("cade", x=".06:-6 .4:-3 1.0:-3", rear=".06:6 .18:0", kneel=".16:0 .34:9 .5:3 .7:0", y=f".06:3 .2:-5 .36:{-0.7 * d:.0f} .5:{-d} .58:{-d + 3} .68:{-d} 1.0:{-d}", squash=".34:.02 .5:.07 .6:.05 1.0:.06", head=".06:-16 .22:6 .42:24 .52:17 .62:22 1.0:21", nod=".3:0 .5:8 1.0:8", lid=".74:0 .84:1 1.0:1", fn_x=f".24:0 .46:{a} 1.0:{a}", ff_x=f".26:0 .48:{b} 1.0:{b}", hn_x=f".3:0 .5:{e} 1.0:{e}", ear_far=".07:26 .24:-10 .5:34 .62:26 .74:30 1.0:30", **follow(EAR, ".07:34 .24:-24 .4:10 .54:-14 .66:-6 1.0:-8", 0.02))
    # Si rialza: la testa per prima, da sola, di scatto, col corpo ancora a terra. Ti guarda. Poi si tira su anche il resto.
    made["si_rialza"] = rise(r, made["cade"], 1.35, (0.62, 0.96), head="^.2:-32 .5:-32 .7:-18 .92:0", nod="^.2:-8 .56:-8 .86:0", lid="^.2:-1 .62:-1 .9:0 1.05:0 1.1:1 1.17:0", y=".62:0 .84:5 .96:-3 1.06:0", ear_far=".22:-40 .34:-24 .5:-30 .8:-10 1.0:0", **follow(EAR, ".22:-30 .34:10 .5:0 .84:-20 1.0:16 1.14:-4 1.26:0", 0.012))
    # Stanco: gli pesa la maschera. Impaurito: avvolto nell'orecchio, sbircia. Pronto: fermo, chino, troppo fermo.
    do("stanco", 3.4, loop=True, y=wave(1.3, 0.0, 1, -8.0), puff=wave(0.014, 0.0, 1), head="0:9 1.5:16 2.0:19 2.1:6 2.4:5 3.0:8", nod="0:3 2.0:7 2.1:2 3.0:3", lid="0:.5 1.6:.8 2.0:1 2.1:0 2.5:.4", ear_far=wave(3.0, 0.2, 1, 22.0), tail1=4.0, **follow(EAR, wave(4.0, 0.2, 1, -10.0), 0.06))
    do("teme", 1.1, loop=True, y=-d + 6.0, x=lambda p: -4.0 + 0.9 * np.sin(TAU * 15 * p), head="0:12 .4:12 .46:7 .8:7 .86:12", nod=6.0, reach=-3.0, fn_x=6.0, ff_x=5.0, ear_far=24.0, tail1=lambda p: 4.0 + 3.0 * np.sin(TAU * 15 * p), **follow(EAR, "0:-60 .4:-60 .46:-40 .8:-40 .86:-60", 0.008))
    do("pronto", 1.6, loop=True, y=-7.0, dive=5.0, head=".7:0 ^.76:-7 1.4:-7 ^1.46:0", nod=3.0, reach=4.0, x=3.0, fn_x=5.0, ff_x=4.0, ear_far=wave(1.5, 0.0, 2, -14.0), tail1=wave(5.0, 0.0, 4, 4.0), **follow(EAR, wave(3.0, 0.1, 2, -20.0), 0.06))
    # Contento: un binky, il salto storto dei conigli felici. Vinto: tre saltelli in tondo, si siede, e ti saluta con l'orecchio.
    do("esulta", y=".1:-7 .22:16 .34:20 .47:-7 .56:0", rear=".1:-2 .22:15 .36:-13 .47:0", x=".22:4 .36:-4 .5:0", head=".1:8 .22:-16 .36:16 .5:-5 .6:0", front=".1:0 .14:1 .42:1 .47:0", back=".1:0 .15:1 .42:1 .48:0", hn_g=".14:0 .24:20 .36:-14 .47:0", hf_g=".14:0 .24:18 .36:-12 .47:0", fn_g=".14:0 .24:-22 .36:14 .46:0", ff_g=".14:0 .24:-18 .36:12 .46:0", ear_far=".22:-26 .36:18 .5:20 .62:0", tail1=".22:14 .36:-14 .5:0", **follow(EAR, ".1:10 .22:-34 .36:30 .5:34 .62:0", 0.012))
    do("trionfa", y=".08:-5 .17:10 .27:-3 .36:11 .46:-3 .56:0", x=".17:-5 .27:-6 .36:5 .46:6 .58:0", rear=".08:0 .17:8 .27:0 .36:8 .46:0 .6:5 1.02:5", front=".09:0 .12:1 .23:1 .27:0 .28:0 .32:1 .42:1 .46:0 .6:.2 1.0:.2", back=".09:0 .12:1 .23:1 .27:0 .28:0 .32:1 .42:1 .46:0", head=".08:6 .17:-7 .27:5 .36:-7 .46:6 ^.58:-12 1.04:-12", ear_far=".17:-16 .28:16 .37:-16 .48:16 .6:-10 1.04:-10", tail1=".17:8 .28:-8 .37:8 .5:0", **follow(EAR, ".17:-24 .28:26 .37:-24 .48:20 .62:56 .71:30 .8:56 .89:30 .98:52 1.06:44", 0.008))
    do("sussulta", y=".07:7 .16:-3 .26:0", front=".03:0 .05:1 .13:1 .16:0", back=".03:0 .05:1 .13:1 .16:0", head="^.08:-10 .3:-10 .42:0", ear_far=".07:-34 .3:-28 .46:0", tail1=".07:12 .2:0", **follow(EAR, ".08:-44 .3:-30 .48:0", 0.004))
    return made
