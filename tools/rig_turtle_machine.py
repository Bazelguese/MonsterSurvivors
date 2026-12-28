"""Elmuga, la macchina che ha preso la testa: niente e' morbido. Si muove a scatti, uno scatto e sta ferma; la testa gira
come una torretta e l'occhio fa da otturatore; cammina col guscio perfettamente in piano, solo le zampe lavorano. Il morso e'
una pressa: si carica a tacche e parte. La coda di segmenti batte come un martello. A terra si spegne, e per rialzarsi si riavvia."""

import numpy as np

from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave
from rig_turtle import act, gait, rise

TAU = 2 * np.pi


def hum(much, times, middle=0.0):
    """Il motore: una vibrazione fitta che non si ferma mai."""
    return lambda p: middle + much * np.sin(TAU * times * p)


def clips(r):
    d = r.down
    made = {}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)

    # Fermo: la torretta. Guarda su, scatto; guarda giu', scatto; l'otturatore si chiude e si riapre; la coda fa un clic.
    do("fermo", 4.8, loop=True, y=hum(0.35, 48), head="0:0 ^.9:-7 ^1.05:-9 ^2.0:4 ^2.15:7 ^3.3:-2 ^3.9:0", reach="0:0 ^.9:3 ^2.0:-4 ^3.3:0", lid="1.4:0 1.45:1 1.55:1 1.6:0 2.5:0 2.55:.55 2.95:.55 3.0:0 3.6:0 3.65:1 3.72:0 3.8:1 3.87:0", shut="0:.42 ^2.1:.1 ^2.6:1 ^3.4:.42", tail="0:0 ^1.7:9 ^1.85:5 ^4.2:-4 ^4.35:0", crest="0:0 ^.9:-5 ^2.0:4 ^3.3:0")
    # Cammina: il guscio va in piano come su un binario, con uno scossone a ogni zampa che si posa; la testa sta puntata.
    clunk = lambda p: -1.6 * np.exp(-9.0 * ((4 * p) % 1.0)) + 1.0
    made["cammina"] = gait(r, 1.0, (0.25, 0.75, 0.0, 0.5), 0.72, 32.0, 10.0, curl=8.0, late=0.6, y=clunk, head=lambda p: 1.4 * np.exp(-9.0 * ((4 * p) % 1.0)), reach=3.0, shut=0.42, tail=lambda p: 7.0 * np.exp(-6.0 * ((2 * p) % 1.0)) - 3.0)
    # Corre: un carro. Bassa, il motore che vibra, le zampe che girano fitte sotto un guscio che non si muove.
    made["corre"] = gait(r, 0.36, (0.0, 0.5, 0.25, 0.75), 0.5, 50.0, 12.0, curl=16.0, y=hum(1.1, 6, -4.0), dive=1.5, reach=hum(0.8, 6, 9.0), head=2.0, shut=1.0, lid=0.3, tail=hum(3.0, 6, -8.0))
    # Il passo della partita: a pistoni, le due davanti e poi le due dietro, e il guscio si inclina di netto avanti e indietro.
    made["galoppa"] = gait(r, 0.3, (0.5, 0.58, 0.0, 0.08), 0.29, 66.0, (13.0, 15.0), curl=(18.0, 26.0), lift=lambda p: 3.0, y=wave(3.4, 0.3, 2, -0.5), dive=lambda p: 1.0 + 4.0 * np.tanh(2.2 * np.sin(TAU * (p - 0.34))), reach=8.0, head=lambda p: -3.4 * np.tanh(2.2 * np.sin(TAU * (p - 0.34))), shut=1.0, lid=0.3, tail=lambda p: 6.0 - 9.0 * np.tanh(2.0 * np.sin(TAU * (p - 0.42))))
    # La pressa: arretra a tacche (clic, clic, clic), poi il pistone parte e chiude. Resta serrata, e si riapre a tacche.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x="^.1:-5 ^.2:-10 ^.3:-15 .39:-15 .45:17 .74:17 ^.84:11 ^.94:5 ^1.04:0", y="^.1:-3 ^.2:-5 ^.3:-7 .39:-7 .45:-4 .74:-4 ^.9:-2 ^1.02:0", reach="^.1:-4 ^.2:-8 ^.3:-13 .4:-13 .455:15 .74:15 ^.84:9 ^.94:3 ^1.04:0", head="^.3:3 .4:3 .455:-2 .5~.72:-1:.9:.03 ^.84:0", shut="^.1:.2 ^.2:-.9 ^.3:-2 .44:-2 .47:1 .74:1 ^.86:0 ^.98:.6 1.1:0", lid="^.2:.5 .42:.5 .47:0 .74:0 ^.86:1 ^.98:0", dive=".39:0 .46:3 .74:2 ^.9:0", tail="^.1:-6 ^.2:-10 ^.3:-14 .4:-14 .47:20 .58:12 .74:12 ^.9:0", squash=".44:0 .47:.035 .56:0",
       hn_x=".3:0 .4:0 .47:0")
    # Il salto: i martinetti si comprimono, parte dritta, e scende in piano come un maglio. Quattro zampe insieme.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".3:-3 .5:3 .68:5 .9:3 1.2:0", y="^.1:-5 ^.2:-9 .3:-11 .38:8 .56:10 .67:-12 .73:-9 .88:-9 .98:4 1.17:-7 ^1.3:0", reach="^.2:-10 .3:-10 .38:0 .66:0 .7:-7 .88:-7 1.0:0", head=".4:-3 .6:4 .68:0 .7~.86:1:1.2:.03 1.0:0", shut=".2:1 .88:1 1.1:.6", lid="^.24:.6 .6:.6 ^.68:0", squash=".3:.02 .4:-.01 .66:0 .69:.06 .78:0", front=".3:0 .36:1 .62:1 .68:.1 .86:.1 .94:1 1.12:1 1.17:0", back=".3:0 .36:1 .62:1 .68:.1 .86:.1 .94:1 1.12:1 1.17:0",
       fn_y=".36:0 .5:-6 .64:0", ff_y=".36:0 .5:-6 .64:0", fn_g=".4:0 .5:8 .62:0", ff_g=".4:0 .5:8 .62:0", hn_g=".4:0 .5:8 .62:0", hf_g=".4:0 .5:8 .62:0", tail="^.2:-8 .38:-14 .6:14 .7:-14 .8:-6 ^1.0:0")
    # Il cannone: si ancora a terra, la coda si pianta dietro, mira... BUM. Il rinculo la spinge indietro tutta intera, poi si riassesta.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x="^.12:4 .27:4 .33:4 .37:-14 .5:-13 ^.66:-8 ^.8:-4 ^.95:0", y="^.12:-6 .33:-7 .37:-5 ^.66:-4 ^.95:0", dive=".33:0 .37:-3 .5:-2 .64:0", reach="^.12:5 ^.22:9 .33:9 .37:-13 .5:-12 ^.66:-6 ^.8:0", head="^.12:-3 ^.22:-5 .33:-5 .37:-9 ^.66:-3 ^.8:0", shut="^.12:.3 ^.22:-2 .58:-2 ^.68:1 ^.9:.5 1.1:0", lid="^.12:.6 .33:.6 .36:0 ^.68:1 ^.78:0", fn_x="^.12:9 .74:9 ^.86:0", fn_y=".06:0 .09:6 .12:0 .8:0 .83:5 .86:0", ff_x="^.18:6 .82:6 ^.94:0", ff_y=".12:0 .15:6 .18:0 .88:0 .91:5 .94:0", tail="^.18:-26 .33:-26 .38:-10 .5:-22 ^.8:0", squash=".34:0 .37:.03 .45:0")
    # Posa col martello: la coda si arma alta e batte a terra, clang, clang. Lei guarda dritto e non si scompone.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".24:-3 .34:3 .5:3 ^.8:0", y=".22:2 .33:2 .35:-5 .42:0 .49:0 .52:-4 .62:0", kneel=".24:0 .33:3 .36:-2 .43:2 .49:2 .53:-1 .62:0", head="^.1:4 .3:4 .35:-3 .42:3 .49:3 .53:-2 ^.8:0", reach="^.1:4 ^.8:0", shut="^.1:1 ^.9:.5 1.1:0", lid="^.1:.55 ^.8:0", tail="^.1:26 ^.2:46 .26:50 .34:-34 .42:30 .48:34 .52:-34 .66:-30 ^.82:-10 ^.95:0")
    # Chiama: i martinetti la alzano una tacca per volta, la torretta punta il cielo, l'occhio lampeggia; poi ricade di schianto.
    do("chiama", 1.3, (0.28, 0.86, 1.1), y="^.1:3 ^.19:6 ^.28:9 .86:9 .96:-11 1.04:-7 ^1.2:0", rear="^.1:2 ^.19:4 ^.28:7 .86:7 .96:0", head="^.1:-5 ^.19:-10 ^.28:-15 .3~.84:-15:.7:.03 .96:5 ^1.1:0", reach="^.28:5 .86:5 .96:0", shut="^.1:1 ^.28:-2 ^.5:-.6 ^.6:-2 ^.72:-.6 ^.8:-2 .92:-2 .97:1 1.2:.4", lid="^.36:1 ^.44:0 ^.54:1 ^.62:0 ^.72:1 ^.8:0", front="^.1:.5 ^.28:.6 .86:.6 .96:0", tail="^.1:-6 ^.19:-12 ^.28:-18 .86:-18 .96:22 ^1.15:0", squash=".94:0 .97:.05 1.06:0")
    # Incita: il fabbro. La coda batte tre colpi sull'incudine, e a ogni colpo la testa fa si'.
    do("incita", 1.5, (0.2, 0.55), y="^.2:-4 .6:-4 .7:-7 .76:-3 .9:-7 .96:-3 1.1:-7 1.2:0", head="^.2:3 .55:3 .62:-8 .7:6 .82:-8 .9:6 1.02:-8 1.1:6 ^1.3:0", reach="^.2:-6 .55:-6 .62:4 1.1:4 ^1.3:0", shut="^.2:1 .62:-1 .7:1 .82:-1 .9:1 1.02:-1 1.1:1 1.3:.4", lid="^.2:1 ^.55:0", tail="^.2:20 .55:20 .62:42 .7:-32 .8:42 .9:-32 1.0:42 1.1:-32 ^1.3:0", squash=".67:0 .71:.02 .78:0 .87:0 .91:.02 .98:0 1.07:0 1.11:.025 1.2:0")
    # Colpita: la lamiera suona e la testa va fuori asse; poi torna a posto in tre scatti, e l'occhio si riaccende.
    do("colpito", 0.72, x=".05:-10 .1~.3:-8:1.4:.03 ^.42:-4 ^.54:0", y=".05:-3 .1~.3:-3:.8:.03 ^.5:0", rear=".05:7 .1~.3:6:1.2:.03 ^.42:2 ^.54:0", fn_x=".08:-7 .4:-7 ^.52:0", fn_y=".03:0 .06:6 .09:0", head=".05:-15 .3:-14 ^.38:-8 ^.48:-3 ^.58:0", reach=".05:-7 .3:-7 ^.42:-3 ^.54:0", shut=".04:-1.5 .28:-1 ^.4:1 ^.6:.3", lid=".04:1 .1:0 .14:1 .3:1 ^.38:.5 ^.48:1 ^.58:0", tail=".06:18 .12:-8 .18:12 .24:-4 .3:0", crest=".05:14 .3:12 ^.42:0")
    # Schiva: i martinetti si sganciano e il guscio cade a terra; il colpo passa sopra; clic, clic, si rialza.
    do("schiva", 0.55, (0.13, 0.36), x=".1:2 .3:2 .5:0", y=f".07:{-d} .1:{-d + 3} .14:{-d} .3:{-d} ^.38:{-d * 0.6:.1f} ^.47:0", reach=".07:-10 .3:-10 ^.4:0", head=".07:4 .3:4 ^.4:0", shut=".06:1 ^.45:.3", lid=".06:.8 .3:.8 ^.38:0", tail=".08:-12 .3:-12 ^.42:0")
    do("balza", 0.7, (0.42,), y="0:-9 .08:3 .3:3 .42:-10 .47:-7 ^.56:-3 ^.65:0", reach="0:-6 .1:3 .4:3 .44:-5 ^.58:0", head="0:0 .43:4 ^.56:0", shut="0:1 ^.6:.5", squash="0:.02 .1:0 .4:0 .43:.05 .5:0", front="0:0 .06:1 .36:1 .42:0", back="0:0 .06:1 .36:1 .42:0", tail="0:-6 .12:-10 .3:8 .44:-14 ^.6:0")
    # A terra: salta la corrente. L'occhio sfarfalla, le zampe cedono a scatti, la coda cade per ultima.
    do("cade", 1.0, (0.35,), x=".06:-6 .3:-4 1.0:-4", y=f"^.14:-4 ^.24:-7 ^.35:{-d * 0.75:.1f} .5:{-d * 0.75:.1f} .57:{-d - 1} .62:{-d + 1} .68:{-d} 1.0:{-d}", head=".06:-8 ^.2:-2 ^.35:4 .52:4 .6:15 .66:12 .72:14 1.0:14", reach=".06:-5 ^.35:2 .6:6 1.0:6", nod=".5:0 .6:11 1.0:11", shut=".06:-1 ^.2:.4 ^.3:-.6 ^.6:.6 1.0:.6", lid=".05:1 .1:.2 ^.2:1 ^.28:.3 ^.38:.8 ^.46:.4 .6:1 1.0:1", tail=".08:10 ^.35:8 .5:8 .72:-22 .78:-16 .84:-20 1.0:-20", squash=".54:0 .58:.05 .66:0",
       fn_x=f"^.24:6 ^.35:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f"^.3:4 ^.42:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f"^.35:-3 .57:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f"^.35:-3 .57:{r.splay[3]} 1.0:{r.splay[3]}")
    # Si riavvia: l'occhio lampeggia, un martinetto, l'altro, la testa torna in asse.
    made["si_rialza"] = rise(r, made["cade"], 1.2, (0.3, 0.72), y=".3:0 ^.42:3 ^.56:6 .74:4 ^.86:0", head="^.5:3 ^.64:7 ^.9:-3 ^1.02:0", lid="^.12:-.6 ^.2:0 ^.28:-.8 ^.36:0 .7:0", shut="^.9:1 ^1.05:.3", tail="^.6:0 ^.84:14 ^.98:0")
    # Stanca: il motore perde colpi. Impaurita: serra tutto e vibra. Pronta: carica a tacche, l'occhio stretto sul bersaglio.
    do("stanco", 3.2, loop=True, y="0:-9 .4~.8:-10:.8:.04 1.35:-8 1.6:-14 2.4:-9 3.2:-9", kneel="0:2 1.35:1 1.6:5 2.4:2", head="0:13 1.0:9 1.35:9 1.6:19 2.6:13", nod="0:7 1.0:4 1.35:4 1.6:11 2.6:7", reach=2.0, shut="0:.2 1.35:.2 1.65:-.6 2.4:.2", lid="0:.5 ^.5:.8 ^.62:.5 ^1.7:1 ^2.1:.5 ^2.3:.8 ^2.4:.5", tail="0:-16 1.35:-16 1.65:-24 2.4:-16", fn_x=5.0, hn_x=-4.0)
    do("teme", 1.6, loop=True, y=hum(0.9, 20, -11.0), reach=-10.0, head=hum(0.8, 20, 4.0), shut=lambda p: 0.75 + 0.25 * np.sin(TAU * 10 * p), lid="0:.7 ^.5:1 ^.6:.7 ^1.1:1 ^1.2:.7", tail=hum(2.0, 20, -18.0))
    do("pronto", 2.0, loop=True, x="0:-3 ^.5:-6 ^1.0:-9 ^1.5:-6 1.9:-3", y=hum(0.5, 24, -6.0), reach="0:-5 ^.5:-8 ^1.0:-11 ^1.5:-8 1.9:-5", head=-2.0, shut="0:-1.2 ^.5:-1.6 ^1.0:-2 ^1.5:-1.6 1.9:-1.2", lid=0.5, tail=hum(1.4, 24, 16.0), fn_x=5.0, hn_x=-6.0)
    # Contenta: la mascella batte come una macchina da scrivere e la coda da' il tempo. Quando si vince, colpi d'incudine.
    do("esulta", JOY, y="^.1:4 ^.22:0 ^.34:4 ^.46:0", head="^.1:-7 ^.46:-3 ^.58:0", shut="^.08:1 ^.15:-1.5 ^.22:1 ^.29:-1.5 ^.36:1 ^.43:-1.5 ^.5:1", lid="^.2:1 ^.3:0", tail="^.1:26 .2:26 .25:-20 .34:26 .42:-20 ^.58:0")
    do("trionfa", TRIUMPH, y="^.1:4 ^.2:8 .5:8 .57:-8 ^.68:3 ^.78:8 .92:8 .98:-7 ^1.08:0", rear="^.1:2 ^.2:5 .5:5 .57:0 ^.78:5 .92:5 .98:0", front="^.1:.5 .5:.5 .57:0 ^.78:.5 .92:.5 .98:0", head="^.1:-6 ^.2:-13 .5:-13 .57:5 ^.78:-13 .92:-13 .98:4", shut="^.2:-2 .5:-2 .57:1 ^.7:1 ^.78:-2 .92:-2 .98:1", lid="^.3:1 ^.38:0", tail="^.1:20 ^.2:40 .48:40 .57:-34 ^.78:40 .92:40 .98:-34 ^1.08:0", squash=".54:0 .58:.04 .66:0 .95:0 .99:.04 1.06:0")
    do("sussulta", FLINCH, x="^.06:-5 ^.4:0", y="^.06:-7 ^.36:-3 ^.46:0", reach="^.06:-9 .3:-9 ^.42:0", head="^.06:-4 ^.42:0", shut="^.06:1 ^.42:.4", lid="^.06:1 ^.2:.4 ^.4:0", tail="^.08:16 ^.36:0")
    return made
