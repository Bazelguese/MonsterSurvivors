"""Scavatorpio: una macchina da miniera. Va a passi tutti uguali, ferma i pezzi di colpo e il corpo vibra perche' il motore
gira. In cima alla coda ha una palla chiodata che pesa piu' di lui: la coda la porta, ma a fermarla non ci riesce, e la palla
finisce la strada da sola e torna indietro. Non salta: va dritto e quello che trova lo schiaccia."""

import numpy as np

from rig_four import TAU, book, follow, gait, layers, rise
from rig_moves import wave

SLAM = {"t1": 54.0, "t2": 34.0, "t3": 18.0, "ball": 14.0}       # 1 = la palla batte davanti
COCK = {"t1": -8.0, "t2": -10.0, "t3": -10.0, "ball": -14.0}    # 1 = tirata indietro
DROP = {"t1": -30.0, "t2": -40.0, "t3": -30.0, "ball": -16.0}   # 1 = per terra, dietro
LIFT = {"kn1": -26.0, "kn2": -24.0, "kf1": -22.0, "kf2": -26.0}
SCOOP = {"kn1": 12.0, "kn2": -34.0, "kf1": 8.0, "kf2": -30.0}   # 1 = le chele raccolgono dal basso


def clips(r):
    d = r.down
    a, b, e, g = r.splay
    made, do = book(r)
    motor = lambda much, times: (lambda p: much * np.sin(TAU * times * p))
    # Una palla appesa: dopo ogni fermata va avanti da sola e torna, sempre meno.
    # Fermo: il motore al minimo; ogni tanto un colpo di tosse, uno sbuffo, e la palla dondola a lungo.
    do("fermo", 4.4, loop=True, y=motor(0.5, 44), squash="0:0 2.0:0 2.06:.03 2.14:-.015 2.24:.03 2.32:0 3.0:0", head="0:0 .8:0 .86:-5 1.5:-5 1.56:4 2.0:4 2.06:7 2.3:0 3.2:0", lid=".8:0 .86:.5 1.5:.5 1.56:0 2.05:.6 2.3:0 3.5:0 3.56:1 3.62:0", x="2.0:0 2.06:-2 2.2:1 2.4:0", **layers(follow({"t1": 1.5, "t2": 2.5, "t3": 4.0, "ball": 7.0}, "0:0 2.0:0 2.12:-1.6 2.5:1.3 2.95:-.9 3.4:.55 3.85:-.25 4.2:0", 0.05), follow(LIFT, "0:0 .9:0 1.0:.16 1.5:.16 1.6:0 2.06:.1 2.3:0", 0.0)))
    # Cammina a cadenza: due zampe, clac, le altre due, clac. Il corpo avanza dritto, fermo come su un binario.
    step = lambda p: np.tanh(7 * np.sin(TAU * p))
    made["cammina"] = gait(r, 0.96, (0.0, 0.5, 0.5, 0.0), 0.62, 24.0, (11.0, 11.0), curl=0.0, late=0.35, y=lambda p: 0.9 * abs(np.sin(TAU * p)) + 0.4 * np.sin(TAU * 10 * p), roll=lambda p: 0.7 * step(p), head=lambda p: 1.2 * step(p - 0.05), **layers(follow({"t1": 1.5, "t2": 3.0, "t3": 5.0, "ball": 9.0}, lambda p: np.sin(2 * TAU * (p - 0.1)), 0.05), follow(LIFT, lambda p: 0.12 + 0.12 * step(p), 0.0)))
    # Corre: la stessa macchina su di giri, piegata in avanti, con le chele davanti come una ruspa.
    made["corre"] = gait(r, 0.5, (0.0, 0.5, 0.5, 0.0), 0.55, 38.0, 14.0, curl=(6.0, 6.0), late=0.5, kneel=3.0, y=lambda p: -3.0 + 1.6 * np.sin(2 * TAU * (p - 0.1)), head=wave(1.2, 0.2, 2, 3.0), **layers(follow(COCK, 1.2), follow({"t1": 2.0, "t2": 3.0, "t3": 5.0, "ball": 9.0}, lambda p: np.sin(2 * TAU * (p - 0.05)), 0.06), follow(SCOOP, lambda p: 0.35 + 0.06 * np.sin(2 * TAU * p), 0.0)))
    made["galoppa"] = gait(r, 0.35, (0.0, 0.5, 0.5, 0.0), 0.3, 50.0, 16.0, curl=(8.0, 8.0), lift=lambda p: 2.0, kneel=4.0, y=lambda p: -2.0 + 2.6 * np.sin(2 * TAU * (p - 0.1)), head=wave(1.2, 0.2, 2, 3.0), **layers(follow(COCK, 1.8), follow({"t1": 2.0, "t2": 3.0, "t3": 5.0, "ball": 8.0}, lambda p: np.sin(2 * TAU * (p - 0.05)), 0.06), follow(SCOOP, lambda p: 0.55 + 0.06 * np.sin(2 * TAU * p), 0.0)))
    # Il colpo: la gru. Carica, si ferma un istante, e la palla cade. Il contraccolpo lo alza da terra; la palla rimbalza una volta.
    do("morde", x=".3:-5 .46:4 .54:-2 .74:2 1.0:0", rear=".14:0 .3:4 .4:4 .46:-7 .54:-3 .62:-5 .74:-3 .9:0", y=".3:1 .46:-3 .54:0 .62:-2 .9:0", head=".3:-8 .4:-8 .46:10 .7:7 .9:0", lid=".3:.4 .44:.4 .46:1 .56:.4 .86:0", squash=".46:.05 .54:0 .63:.03 .72:0", hn_y=".45:0 .5:8 .58:0", mn_y=".45:0 .49:5 .56:0", **layers(follow(COCK, ".1:.3 .28:1.6 .37:1.7 .43:.4 .47:0", 0.004), follow(SLAM, ".36:0 .46:1.04 .5:1.0 .55:.84 .63:1.0 .72:.96 .8:.5 .92:0 1.0:-.06 1.1:0", 0.006), {"ball": ".46:0 .5:12 .56:-14 .64:8 .7:0 .92:-14 1.04:8 1.14:0"}, follow(LIFT, ".3:.3 .46:.7 .7:.3 .95:0", 0.0)))
    # Piomba: due colpi di motore, parte bassa come un rullo, e in fondo butta giu' la palla. Le zampe non lasciano mai terra per molto.
    do("piomba", x=".08:-3 .12:-5 .18:-4 .24:-7 .3:-8 .5:8 .68:12 .76:5 .95:5 1.2:0", kneel=".3:1 .44:5 .62:6 .7:0", y=f".3:-4 .5:-3 .62:0 .68:{-d + 6} .74:{-d + 10} .82:{-d + 6} 1.0:{-d + 8} 1.2:0", front=".34:0 .38:.8 .62:.8 .67:0", back=".34:0 .38:.8 .62:.8 .67:0", fn_g=".34:0 .42:-10 .5:10 .58:-10 .67:0", ff_g=".34:0 .42:10 .5:-10 .58:10 .67:0", mn_g=".34:0 .42:10 .5:-10 .58:10 .67:0", hn_g=".34:0 .42:-10 .5:10 .58:-10 .67:0", squash=".3:.03 .68:.07 .76:.02 .84:.05 1.0:0", head=".12:3 .3:6 .55:4 .69:12 .8:3 1.0:0", lid=".3:.4 .62:.4 .68:1 .84:.5 1.0:0", **layers(follow(COCK, ".12:.5 .16:.4 .24:1.0 .3:1.2 .56:2.0 .64:.6 .7:0", 0.006), follow(SLAM, ".56:0 .69:1.1 .75:.9 .83:1.04 .95:.98 1.1:.2 1.24:0", 0.006), {"ball": ".7:14 .76:-12 .84:8 .92:0 1.12:-10 1.26:6 1.36:0"}, follow(SCOOP, ".3:.5 .6:.8 .7:-.2 .9:0", 0.0)))
    # Soffia: la benna. Abbassa le chele, raschia, e lancia i detriti in avanti; lo sterzo lo fa la palla dietro.
    do("soffia", kneel=".12:3 .24:7 .34:-3 .5:0", x=".12:-2 .24:3 .34:7 .5:4 .8:0", y=".24:-6 .35:1 .5:0", head=".24:10 .34:-9 .5:-6 .75:0", lid=".2:.5 .3:.5 .36:0", squash=".24:.03 .34:-.03 .44:0", **layers(follow({"kn1": 14.0, "kn2": 4.0, "kf1": 8.0, "kf2": 2.0}, ".14:1 .25:1.1 .3:.5 .36:0", 0.0), follow({"kn1": -44.0, "kn2": -44.0, "kf1": -40.0, "kf2": -36.0}, ".25:0 .345:1.05 .42:.9 .6:.8 .85:0", 0.004), follow(COCK, ".24:-1 .35:1.8 .5:.4 .64:.9 .8:.2 1.0:0", 0.012)))
    # Posa: la palla scende piano davanti, con la gru che scatta a ogni tacca; tocca, gira, e risale.
    do("posa", y=".3:-2 .66:-2 .9:0", kneel=".3:2 .66:2 .9:0", head=".3:7 .66:7 .9:0", lid=".26:.4 .7:.4 .8:0", **layers(follow(SLAM, "^.1:.25 ^.16:.5 ^.22:.75 ^.28:.98 .34:1.08 .62:1.06 ^.7:.7 ^.78:.35 ^.86:.05 .98:0", 0.002), {"ball": ".34:0 .42:22 .5:-10 .58:20 .66:0"}, follow(LIFT, ".28:.6 .66:.6 .9:0", 0.0)))
    # Chiama: il motore sale di giri, la palla fa il pendolo sempre piu' largo, le chele si aprono. Poi stacca.
    rev = lambda much: f".28~.84:0:{much}:.025"
    do("chiama", y=[".28:3 .84:3 1.02:0", rev(1.0)], x=rev(0.8), rear=".28:3 .84:4 1.0:0", head=[".28:-8 .84:-8 1.0:3 1.1:0", rev(1.0)], lid=".26:.5 .8:.5 .86:1 1.0:0", **layers(follow({"t1": 4.0, "t2": 5.0, "t3": 8.0, "ball": 14.0}, ".1:-.4 .22:.6 .36:-.9 .5:1.2 .64:-1.5 .78:1.7 .92:-.8 1.06:.4 1.2:0", 0.008), follow(LIFT, ".28:1.1 .84:1.3 1.02:-.1 1.14:0", 0.0)))
    # Incita: tre colpi di maglio con le chele, a tempo, tutti uguali.
    blow = "^.26:1 .5:1 ^.56:-.25 ^.64:1 .7:1 ^.76:-.25 ^.84:1 .9:1 ^.96:-.25 1.2:0"
    do("incita", y="^.26:2 .5:2 ^.56:-3 ^.64:2 .7:2 ^.76:-3 ^.84:2 .9:2 ^.96:-3 1.12:0", head="^.26:-6 .5:-6 ^.56:6 ^.64:-6 .7:-6 ^.76:6 ^.84:-6 .9:-6 ^.96:6 1.15:0", squash=".56:.04 .64:0 .76:.04 .84:0 .96:.05 1.1:0", lid=".54:0 .57:.7 .64:0 .74:0 .77:.7 .84:0 .94:0 .97:.7 1.1:0", **layers(follow({"kn1": -34.0, "kn2": -22.0, "kf1": -30.0, "kf2": -22.0}, blow, 0.0), follow({"t1": 3.0, "t2": 5.0, "t3": 8.0, "ball": 14.0}, ".26:-.6 .58:1 .68:-.7 .78:1 .88:-.7 .98:1 1.12:-.5 1.26:0", 0.008)))
    # Colpito: la lamiera suona. Arretra di uno scatto, il motore perde un colpo, la palla gli dondola addosso.
    do("colpito", 0.95, x="^.05:-7 .16:-7 ^.22:-4 .4:-4 .6:0", y=[".05:-3 .2:-1 .5:0", ".08~.36:0:1:.03"], roll=".05:-3 .12:1 .2:0", head=".05:-9 .14:4 .24:0", lid=".04:1 .2:1 .24:.4 .5:0", squash=".05:.03 .14:0", **layers(follow({"t1": 6.0, "t2": 8.0, "t3": 10.0, "ball": 18.0}, ".08:1.1 .22:-1 .38:.75 .54:-.45 .7:.2 .84:0", 0.012), follow(LIFT, ".05:.4 .2:.1 .4:0", 0.0)))
    # Schiva: non sa farlo. Si abbassa sui pistoni e alza le chele davanti a fare muro.
    do("schiva", y=f"^.1:{-d + 5} .33:{-d + 5} .48:0", x=".1:-3 .33:-3 .5:0", head=".1:8 .33:8 .46:0", lid=".07:1 .3:1 .38:0", fn_x="^.1:8 .33:8 .48:0", ff_x="^.1:7 .33:7 .48:0", mn_x="^.1:-5 .33:-5 .48:0", hn_x="^.1:-6 .33:-6 .48:0", **layers(follow({"kn1": -36.0, "kn2": -40.0, "kf1": -26.0, "kf2": -28.0}, "^.1:1 .33:1 .48:0", 0.0), follow(COCK, ".12:-1.6 .2:.4 .3:-.4 .42:.6 .54:0", 0.006)))
    do("balza", y="0:-7 .1:2 .22:4 .34:1 .42:-9 .49:0 .56:-3 .64:0", head="0:5 .14:-5 .3:0 .43:9 .54:0", front="0:0 .06:1 .33:1 .4:0", back="0:0 .06:1 .33:1 .4:0", squash="0:.03 .1:-.02 .42:.07 .5:0 .56:.02 .64:0", lid=".38:0 .42:.8 .52:0", **layers(follow({"t1": 6.0, "t2": 8.0, "t3": 10.0, "ball": 16.0}, "0:-.6 .14:-1.2 .32:.2 .45:1.5 .55:-.8 .65:0", 0.006), follow(LIFT, "0:0 .14:.5 .34:.4 .43:-.1 .54:0", 0.0)))
    # Cade: si spegne. Scende a scatti, un pistone alla volta, le chele per terra, la palla cade dietro e lo fa sobbalzare.
    do("cade", x=".05:-4 .3:-3 1.0:-3", y=f".05:-1 ^.14:-6 .2:-6 ^.26:-11 .32:-11 ^.38:{-d + 3} .5:{-d + 2} .56:{-d + 5} .63:{-d} 1.0:{-d}", kneel="^.14:3 .2:3 ^.26:0 1.0:0", head=".05:-6 ^.14:3 .2:3 ^.26:6 .32:6 ^.38:11 .56:8 .64:12 1.0:12", nod=".38:0 .5:4 1.0:4", lid=".04:1 .1:.3 .3:.6 .42:1 1.0:1", squash=".38:.03 .56:0 .64:.03 1.0:.03", fn_x=f"^.14:{a} 1.0:{a}", ff_x=f"^.14:{b} 1.0:{b}", mn_x=f"^.26:{e} 1.0:{e}", hn_x=f"^.38:{e} 1.0:{e}",
       **layers(follow(DROP, ".1:-.12 .28:-.05 .44:.5 .54:1.04 .62:.9 .7:1.0 1.0:1", 0.01), {"ball": ".55:-10 .64:12 .74:-5 .84:0"}, follow({"kn1": -22.0, "kn2": -26.0, "kf1": -14.0, "kf2": -18.0}, "^.26:.7 ^.38:1 1.0:1", 0.0)))
    # Si rialza: gira la chiave. Tosse... tosse... parte. E sale tutto insieme, dritto, tremando.
    made["si_rialza"] = rise(r, made["cade"], 1.35, (0.52, 0.9), y=[".1:0 .14:4 .2:0 .3:0 .34:6 .42:0 .9:3 1.0:-2 1.1:0", ".5~.95:0:1.1:.025"], squash=".14:-.02 .2:.02 .34:-.03 .42:.02 .55:0", lid=".12:0 .15:-.7 .22:0 .32:0 .35:-.9 .44:-.2 .5:-1 .8:-.4 .9:0", head=".14:-4 .2:0 .34:-6 .42:0 .7:-6 .95:4 1.08:0", x=".5~.9:0:.9:.025", **layers(follow({"t1": 4.0, "t2": 6.0, "t3": 9.0, "ball": 15.0}, ".6:0 .9:.9 1.0:-1 1.12:.6 1.22:0", 0.006), follow(LIFT, ".7:0 .92:.6 1.05:-.1 1.16:0", 0.0)))
    # Stanco: gira male, perde colpi. Impaurito: tutto in blocco, le chele davanti. Pronto: al massimo dei giri.
    do("stanco", 3.0, loop=True, y="0:-7 .5:-7 .54:-9 .6:-6 .66:-8 .8:-7 1.8:-8 1.84:-10 1.9:-7 2.1:-7", head="0:7 .5:7 .55:11 .7:7 1.8:9 1.85:12 2.0:7", nod=2.0, lid="0:.5 .5:.5 .54:1 .66:.5 1.8:.6 1.85:1 2.1:.5", squash="0:.02 .5:.02 .54:.05 .62:.01 .8:.02 1.8:.02 1.85:.05 1.95:.02", **layers(follow(DROP, wave(0.03, 0.0, 1, 0.3), 0.03), follow({"t1": 1.0, "t2": 2.0, "t3": 3.0, "ball": 6.0}, "0:0 .5:0 .62:-1 .9:.8 1.2:-.4 1.5:0 1.8:0 1.94:-1 2.2:.8 2.5:-.4 2.8:0", 0.03), follow(SCOOP, 0.25)))
    do("teme", 1.0, loop=True, y=lambda p: -9.0 + 0.9 * np.sin(TAU * 20 * p), x=-4.0, head=9.0, reach=-4.0, lid="0:.4 .4:.4 .45:1 .52:1 .57:.4", fn_x=5.0, **layers(follow({"kn1": -32.0, "kn2": -38.0, "kf1": -24.0, "kf2": -28.0}, 1.0), follow(SLAM, 0.3), {"ball": lambda p: 3.0 * np.sin(TAU * 10 * p)}))
    do("pronto", 0.8, loop=True, y=lambda p: -4.0 + 0.8 * np.sin(TAU * 20 * p), kneel=2.0, head=lambda p: -4.0 + 0.8 * np.sin(TAU * 20 * p), lid=0.35, **layers(follow(COCK, 1.2), follow({"t1": 2.0, "t2": 3.0, "t3": 5.0, "ball": 10.0}, lambda p: np.sin(TAU * p), 0.05), follow(SCOOP, lambda p: 0.4 + 0.25 * np.sin(TAU * p), 0.0)))
    # Contento: su e giu' sui pistoni, due colpi. Vinto: la palla gira sopra la testa e gli cade davanti, piantata.
    do("esulta", y="^.1:5 .2:5 ^.26:-8 .32:-8 ^.38:5 .46:5 ^.52:-5 .62:0", head="^.1:-7 .2:-7 ^.26:6 .32:6 ^.38:-7 .46:-7 ^.52:4 .62:0", lid=".1:.6 .5:.6 .6:0", **layers(follow(LIFT, "^.1:1.1 .2:1.1 ^.26:0 .32:0 ^.38:1.1 .46:1.1 ^.52:0 .62:0", 0.0), follow({"t1": 4.0, "t2": 5.0, "t3": 7.0, "ball": 13.0}, ".1:-1 .28:1.1 .4:-1 .54:.8 .65:0", 0.006)))
    do("trionfa", y=[".3:2 .58:3 .66:-7 .73:-3 .8:-5 .95:0", ".1~.58:0:.8:.025"], rear=".3:3 .58:4 .66:-5 .74:-1 .82:-3 1.0:0", head=".3:-7 .58:-9 .66:10 .8:4 .95:-6 1.1:-6", lid=".3:.5 .6:.5 .66:1 .78:.5 .92:.4 1.08:.4", squash=".66:.07 .74:0 .82:.03 .95:0", x=".66:3 .75:-1 .9:0", **layers(follow({"t1": 14.0, "t2": 14.0, "t3": 16.0, "ball": 20.0}, ".1:-.6 .22:.9 .34:-.9 .46:1.0 .56:-1.2 .64:0", 0.008), follow(SLAM, ".56:0 .66:1.08 .73:.88 .81:1.02 .95:.96 1.08:.96", 0.004), follow(LIFT, ".2:.6 .58:1.0 .67:.1 .9:.7 1.1:.7", 0.0)))
    do("sussulta", x="^.07:-4 .2:-4 .36:0", y="^.07:-5 .2:-5 .34:0", head=".07:7 .2:5 .34:0", lid=".05:1 .18:1 .22:.3 .36:0", **layers(follow({"t1": 5.0, "t2": 7.0, "t3": 9.0, "ball": 16.0}, ".09:1 .2:-.8 .32:.5 .44:-.2 .54:0", 0.008), follow(LIFT, "^.07:.6 .2:.5 .36:0", 0.0)))
    return made
