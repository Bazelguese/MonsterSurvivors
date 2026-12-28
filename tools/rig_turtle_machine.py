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
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x="^.1:-9 ^.2:-18 ^.3:-27 .39:-28 .45:28 .52:22 .74:22 ^.84:14 ^.94:6 ^1.04:0", y="^.1:-5 ^.2:-9 ^.3:-13 .39:-13 .45:-5 .52:-8 .74:-8 ^.9:-3 ^1.02:0", rear=".39:0 .42:5 .46:0", reach="^.1:-6 ^.2:-12 ^.3:-18 .4:-18 .455:23 .74:20 ^.84:12 ^.94:4 ^1.04:0", nod="^.1:2 ^.3:6 .4:6 .455:0", head="^.1:-3 ^.2:-6 ^.3:-9 .4:-9 .46:9 .53:2 .56~.72:3:1.2:.03 ^.84:0", shut="^.1:.2 ^.2:-.9 ^.3:-2 .44:-2 .47:1 .74:1 ^.86:0 ^.98:.6 1.1:0", lid="^.2:.5 .42:.5 .47:0 .74:0 ^.86:1 ^.98:0", dive=".41:0 .46:9 .53:4 .74:4 ^.9:0", tail="^.1:-9 ^.2:-16 ^.3:-22 .4:-22 .48:38 .57:14 .64:24 .76:16 ^.92:0", crest=".4:6 .48:-12 .58:6 .68:0", squash=".44:0 .47:.05 .58:0",
       fn_x="^.2:-9 ^.3:-13 .37:-13 .455:22 .78:22 ^.92:0", fn_y=".12:0 .175:6 .2:0 .37:0 .41:13 .455:0 .84:0 .88:7 .92:0", ff_x="^.12:-9 ^.3:-18 .38:-18 .465:18 .86:18 ^1.0:0", ff_y=".06:0 .095:6 .12:0 .24:0 .275:6 .3:0 .38:0 .42:11 .465:0 .92:0 .96:6 1.0:0", hn_x=".44:0 .52:-6 .7:-6 ^.86:0")
    # Il salto: i martinetti si comprimono, parte dritta, e scende in piano come un maglio. Quattro zampe insieme.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".3:-3 .5:3 .68:5 .9:3 1.2:0", y="^.1:-5 ^.2:-9 .3:-11 .38:8 .56:10 .67:-12 .73:-9 .88:-9 .98:4 1.17:-7 ^1.3:0", reach="^.2:-10 .3:-10 .38:0 .66:0 .7:-7 .88:-7 1.0:0", head=".4:-3 .6:4 .68:0 .7~.86:1:1.2:.03 1.0:0", shut=".2:1 .88:1 1.1:.6", lid="^.24:.6 .6:.6 ^.68:0", squash=".3:.02 .4:-.01 .66:0 .69:.06 .78:0", front=".3:0 .36:1 .62:1 .68:.1 .86:.1 .94:1 1.12:1 1.17:0", back=".3:0 .36:1 .62:1 .68:.1 .86:.1 .94:1 1.12:1 1.17:0",
       fn_y=".36:0 .5:-6 .64:0", ff_y=".36:0 .5:-6 .64:0", fn_g=".4:0 .5:8 .62:0", ff_g=".4:0 .5:8 .62:0", hn_g=".4:0 .5:8 .62:0", hf_g=".4:0 .5:8 .62:0", tail="^.2:-8 .38:-14 .6:14 .7:-14 .8:-6 ^1.0:0")
    # Il cannone: si ancora a terra, la coda si pianta dietro, mira... BUM. Il rinculo la spinge indietro tutta intera, poi si riassesta.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x="^.1:-4 ^.18:-9 .29:-10 .345:14 .4:-16 .5:-22 .58:-22 ^.7:-14 ^.83:-6 ^.95:0", y="^.1:-2 .22:1 .29:1 .35:-12 .42:-8 .58:-10 ^.72:-5 ^.95:0", rear="^.1:4 .22:12 .29:13 .345:0", dive=".32:0 .355:10 .43:1 .5:4 .6:3 ^.72:0", front=".05:0 .1:.4 .29:.6 .345:0", reach="^.1:-4 .22:-8 .29:-8 .35:20 .42:4 .58:2 ^.72:0", nod=".22:-4 .29:-4 .35:8 .58:5 ^.74:0", head="^.1:-7 .22:-20 .29:-22 .355:16 .42:2 .46~.58:6:1.6:.03 ^.7:2 ^.84:0", chest_lungo=".08:0 .22:.09 .29:.1 .36:-.03 .5:0", chest_largo=".08:0 .22:.13 .29:.15 .36:-.05 .5:0", shut="^.1:1 .3:1 .335:-2 .6:-2 ^.7:1 ^.9:.5 1.1:0", lid="^.12:.6 .29:.8 .34:0 .58:0 ^.68:1 ^.78:0",
       hn_x=".36:0 .46:-16 .68:-16 ^.8:0", hn_y=".7:0 .75:6 .8:0", hf_x=".38:0 .48:-14 .76:-14 ^.88:0", hf_y=".78:0 .83:6 .88:0", fn_x=".28:0 .345:12 .42:-8 .5:-14 .84:-14 ^.95:0", fn_y=".28:5 .345:0 .86:0 .9:6 .95:0", ff_x=".28:0 .35:10 .44:-10 .5:-12 .9:-12 ^1.02:0", ff_y=".93:0 .97:5 1.02:0", tail="^.1:-14 .22:-26 .3:-26 .37:28 .46:-18 .56:-6 .66:-14 ^.8:0", crest=".22:10 .3:10 .37:-14 .48:4 .6:0", squash=".33:0 .36:.05 .45:0")
    # Posa col martello: la coda si arma alta e batte a terra, clang, clang. Lei guarda dritto e non si scompone.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".24:-3 .34:3 .5:3 ^.8:0", y=".22:2 .33:2 .35:-5 .42:0 .49:0 .52:-4 .62:0", kneel=".24:0 .33:3 .36:-2 .43:2 .49:2 .53:-1 .62:0", head="^.1:4 .3:4 .35:-3 .42:3 .49:3 .53:-2 ^.8:0", reach="^.1:4 ^.8:0", shut="^.1:1 ^.9:.5 1.1:0", lid="^.1:.55 ^.8:0", tail="^.1:26 ^.2:46 .26:50 .34:-34 .42:30 .48:34 .52:-34 .66:-30 ^.82:-10 ^.95:0")
    # Chiama: i martinetti la alzano una tacca per volta, la torretta punta il cielo, l'occhio lampeggia; poi ricade di schianto.
    do("chiama", 1.3, (0.28, 0.86, 1.1), y="^.1:3 ^.19:6 ^.28:9 .86:9 .96:-11 1.04:-7 ^1.2:0", rear="^.1:2 ^.19:4 ^.28:7 .86:7 .96:0", head="^.1:-5 ^.19:-10 ^.28:-15 .3~.84:-15:.7:.03 .96:5 ^1.1:0", reach="^.28:5 .86:5 .96:0", shut="^.1:1 ^.28:-2 ^.5:-.6 ^.6:-2 ^.72:-.6 ^.8:-2 .92:-2 .97:1 1.2:.4", lid="^.36:1 ^.44:0 ^.54:1 ^.62:0 ^.72:1 ^.8:0", front="^.1:.5 ^.28:.6 .86:.6 .96:0", tail="^.1:-6 ^.19:-12 ^.28:-18 .86:-18 .96:22 ^1.15:0", squash=".94:0 .97:.05 1.06:0")
    # Incita: il fabbro. La coda batte tre colpi sull'incudine, e a ogni colpo la testa fa si'.
    do("incita", 1.5, (0.2, 0.55), y="^.2:-4 .6:-4 .7:-7 .76:-3 .9:-7 .96:-3 1.1:-7 1.2:0", head="^.2:3 .55:3 .62:-8 .7:6 .82:-8 .9:6 1.02:-8 1.1:6 ^1.3:0", reach="^.2:-6 .55:-6 .62:4 1.1:4 ^1.3:0", shut="^.2:1 .62:-1 .7:1 .82:-1 .9:1 1.02:-1 1.1:1 1.3:.4", lid="^.2:1 ^.55:0", tail="^.2:20 .55:20 .62:42 .7:-32 .8:42 .9:-32 1.0:42 1.1:-32 ^1.3:0", squash=".67:0 .71:.02 .78:0 .87:0 .91:.02 .98:0 1.07:0 1.11:.025 1.2:0")
    # Colpita: la lamiera suona e la testa va fuori asse; poi torna a posto in tre scatti, e l'occhio si riaccende.
    do("colpito", 0.72, x=".05:-20 .1:-25 .14~.3:-24:1.4:.03 ^.4:-16 ^.49:-8 ^.58:0", y=".05:0 .1:-3 .14~.3:-3:1:.03 ^.5:0", rear=".05:12 .1:15 .14~.3:14:1.2:.03 ^.4:8 ^.49:3 ^.58:0", front=".03:0 .05:.7 .1:.2 .16:0", fn_x=".05:-10 .12:-14 .42:-14 ^.54:0", fn_y=".46:0 .5:7 .54:0", ff_x=".05:-8 .13:-12 .5:-12 ^.62:0", ff_y=".54:0 .58:6 .62:0", hn_x=".05:-14 .11:-20 .36:-20 ^.48:0", hn_y=".4:0 .44:6 .48:0", hf_x=".05:-12 .12:-17 .44:-17 ^.56:0", hf_y=".48:0 .52:6 .56:0", head=".05:-20 .1:-26 .3:-24 ^.38:-15 ^.48:-6 ^.58:0", reach=".05:-10 .3:-10 ^.42:-5 ^.54:0", nod=".05:-3 .3:2 ^.5:0", shut=".04:-1.8 .28:-1.2 ^.4:1 ^.6:.3", lid=".04:1 .1:0 .14:1 .3:1 ^.38:.5 ^.48:1 ^.58:0", tail=".06:30 .12:-20 .18:18 .24:-10 .3:-4 ^.48:0", crest=".05:18 .3:14 ^.42:0")
    # Schiva: i martinetti si sganciano e il guscio cade a terra; il colpo passa sopra; clic, clic, si rialza.
    do("schiva", 0.55, (0.13, 0.36), x=".1:2 .3:2 .5:0", y=f".07:{-d} .1:{-d + 3} .14:{-d} .3:{-d} ^.38:{-d * 0.6:.1f} ^.47:0", reach=".07:-10 .3:-10 ^.4:0", head=".07:4 .3:4 ^.4:0", shut=".06:1 ^.45:.3", lid=".06:.8 .3:.8 ^.38:0", tail=".08:-12 .3:-12 ^.42:0")
    do("balza", 0.7, (0.42,), y="0:-9 .08:3 .3:3 .42:-10 .47:-7 ^.56:-3 ^.65:0", reach="0:-6 .1:3 .4:3 .44:-5 ^.58:0", head="0:0 .43:4 ^.56:0", shut="0:1 ^.6:.5", squash="0:.02 .1:0 .4:0 .43:.05 .5:0", front="0:0 .06:1 .36:1 .42:0", back="0:0 .06:1 .36:1 .42:0", tail="0:-6 .12:-10 .3:8 .44:-14 ^.6:0")
    # A terra: salta la corrente. L'occhio sfarfalla, le zampe cedono a scatti, la coda cade per ultima.
    do("cade", 1.0, (0.35,), x=".06:-10 .2:-7 ^.35:3 .56:8 1.0:8", y=f".06:0 ^.16:-5 ^.25:-8 ^.35:-13 .5:-13 .57:{-d - 1} .62:{-d + 3} .69:{-d} 1.0:{-d}", kneel="^.16:4 ^.25:7 ^.35:10 .5:10 .57:3 1.0:3", rear=".06:7 .14:0", front=".04:0 .06:.5 .13:0", head=".06:-14 ^.2:-4 ^.35:10 .5:10 .58:22 .64:16 .72:20 1.0:20", reach=".06:-8 ^.35:5 .58:11 1.0:11", nod="^.35:6 .5:6 .58:15 .64:11 .72:14 1.0:14", shut=".06:-1.6 ^.2:.4 ^.3:-1 .52:-1 .58:.6 .66:-1 1.0:-1", lid=".05:1 .1:.2 ^.2:1 ^.28:.3 ^.38:.8 ^.46:.4 .6:1 1.0:1", tail=".07:18 ^.2:4 ^.35:24 .5:24 .62:-14 .68:-4 .82:-30 1.0:-30", crest=".57:0 .62:12 .7:4 1.0:4", squash=".54:0 .58:.06 .66:0",
       fn_x=f"^.16:12 ^.28:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f"^.22:9 ^.35:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f"^.35:-6 .5:-6 .58:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f"^.35:-5 .52:-5 .6:{r.splay[3]} 1.0:{r.splay[3]}")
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
