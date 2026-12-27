"""Fortezzuga, la fortezza: sta immobile a bocca spalancata e muove solo la luce dell'esca. Aspetta. Quando si muove lo fa una
zampa per volta, e ogni pistone che si posa scuote tutto. La sua forza e' la mascella: si chiude in un attimo, senza rincorsa,
e tutto il resto le va dietro. Non schiva: chiude i portoni."""

import numpy as np

from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import wave
from rig_turtle import act, gait, rise

TAU = 2 * np.pi


def clips(r):
    d = r.down
    made = {}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)

    thud = lambda p, times, soft=7.0: np.exp(-soft * ((times * p) % 1.0))
    # Fermo: solo la luce si muove, piano, su e giu' e in tondo, come un pesciolino. Un respiro enorme sotto la corazza.
    do("fermo", 5.0, loop=True, y=wave(0.8, 0.2, 1), puff=wave(0.007, 0.25, 1), shut="0:0 1.8:.05 3.0:.12 3.4:0", head=wave(0.8, 0.3, 1), lure1=lambda p: -9.0 * np.sin(TAU * p) - 4.0 * np.sin(TAU * 3 * p), lure2=lambda p: 12.0 * np.sin(TAU * (p - 0.12)) + 7.0 * np.sin(TAU * (3 * p - 0.1)), lure3=lambda p: 16.0 * np.sin(TAU * (2 * p - 0.2)), lure2_lungo=lambda p: 0.10 * np.sin(TAU * (2 * p - 0.1)), lid="3.6:0 3.75:1 3.9:1 4.1:0", tail="4.2:0 4.5:5 4.8:0")
    # Cammina: un pistone per volta. Si alza piano, resta su, e cade: tutto il castello trema e l'esca dondola.
    made["cammina"] = gait(r, 1.5, (0.25, 0.75, 0.0, 0.5), 0.76, 34.0, 14.0, curl=6.0, late=1.5, y=lambda p: 1.6 - 3.6 * thud(p, 4), dive=wave(1.6, 0.18, 2), head=lambda p: 2.6 * thud(p, 4, 5.0) - 1.0, shut=lambda p: 0.10 + 0.12 * thud(p, 4), lure1=wave(9.0, 0.0, 4), lure3=wave(14.0, 0.3, 4), tail=lambda p: 5.0 * thud(p, 2, 4.0) - 2.0)
    # Corre come una locomotiva: i pistoni danno due colpi e una pausa, la corazza rolla avanti e indietro.
    made["corre"] = gait(r, 0.56, (0.42, 0.54, 0.0, 0.12), 0.46, 52.0, 14.0, curl=12.0, y=lambda p: -1.0 + 3.6 * np.sin(TAU * (2 * p - 0.3)), dive=lambda p: 2.5 + 3.2 * np.sin(TAU * (p - 0.36)), head=lambda p: 2.0 - 2.6 * np.sin(TAU * (p - 0.3)), reach=3.0, shut=lambda p: 0.35 + 0.15 * np.sin(TAU * (2 * p)), lure1=lambda p: -16.0 + 8.0 * np.sin(TAU * (p - 0.1)), lure3=lambda p: 12.0 * np.sin(TAU * (p - 0.3)), squash=lambda p: 0.012 * np.sin(TAU * (2 * p - 0.8)), tail=wave(8.0, 0.2, 1, 4.0))
    # Il passo della partita: una carica a testa bassa, le quattro zampe a poca distanza l'una dall'altra e un tonfo a ogni giro.
    made["galoppa"] = gait(r, 0.42, (0.36, 0.5, 0.0, 0.14), 0.3, 84.0, (16.0, 18.0), curl=(20.0, 26.0), lift=lambda p: 3.0, y=lambda p: 1.5 + 5.0 * np.sin(TAU * (p - 0.42)), dive=lambda p: 3.0 + 4.0 * np.sin(TAU * (p - 0.2)), head=lambda p: 3.0 - 3.4 * np.sin(TAU * (p - 0.14)), reach=4.0, shut=lambda p: 0.45 + 0.2 * np.sin(TAU * (p - 0.3)), lure1=lambda p: -22.0 + 12.0 * np.sin(TAU * (p - 0.1)), lure2=-12.0, lure3=lambda p: 18.0 * np.sin(TAU * (p - 0.35)), squash=lambda p: 0.022 * np.sin(TAU * (p - 0.95)), tail=wave(9.0, 0.3, 1, 8.0))
    # Il morso: la luce si ferma, da' due guizzi per attirare... e i portoni si chiudono. Il corpo parte dopo, trascinato dalla testa. Mastica.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".3:-3 .4:-4 .46:10 .54:15 .74:11 1.04:0", y=".3:-3 .42:-4 .5:3 .57:-6 .74:-2 1.0:0", dive=".42:0 .48:5 .56:2 .74:1 .9:0", reach=".3:-3 .41:-4 .46:11 .74:8 1.0:0", head=".3:-4 .42:-5 .47:5 .55:0 .62:3 .68:-1 .74:2 1.0:0", shut=".3:-.2 .435:-.2 .465:1 .58:1 .63:.72 .68:1 .74:.8 .8:1 .95:.2 1.06:0", lid=".3:.45 .43:.3 .47:.8 .74:.6 .9:0", lure1=".06:0 .12:-20 .18:4 .25:-22 .31:0 .4:14 .5:6 .9:0", lure3=".1:20 .18:-20 .26:22 .34:-8 .5:0", squash=".45:0 .48:.03 .6:0", tail=".4:-6 .5:18 .62:-4 .8:4 1.0:0")
    # Il salto: i pistoni si comprimono fino in fondo, sale poco, e ricade con tutto il castello. Le onde passano due volte.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".28:-6 .5:3 .68:6 .9:4 1.2:0", y=".2:-13 .3:-14 .4:2 .56:4 .67:-14 .73:-4 .79:-10 .86:-6 .97:2 1.17:-9 1.27:0", rear=".3:0 .4:9 .52:6 .64:-5 .68:0", dive=".66:0 .7:5 .78:0", head=".28:5 .42:-6 .6:-3 .69:8 .78:0 .86:3 1.1:0", shut=".25:.5 .4:0 .6:-.2 .68:1 .84:.9 1.0:.3 1.17:.6 1.3:0", squash=".28:.05 .38:-.02 .65:0 .69:.09 .76:-.01 .82:.03 .9:0", front=".3:0 .37:1 .6:1 .67:.1 .86:.1 .95:1 1.1:1 1.17:0", back=".3:0 .39:1 .61:1 .68:.1 .86:.1 .95:1 1.1:1 1.17:0", lid=".3:.4 .6:.4 .69:1 .8:.2 .95:0",
       fn_x=".34:0 .5:8 .68:12 .88:10 1.1:0", ff_x=".34:0 .5:4 .68:9 .88:8 1.1:0", hn_x=".34:0 .5:-8 .7:-6 1.1:0", fn_g=".4:0 .5:14 .64:0", ff_g=".4:0 .5:14 .64:0", hn_g=".4:0 .5:14 .64:0", hf_g=".4:0 .5:14 .64:0", lure1=".3:10 .45:-30 .62:-18 .72:22 .84:-8 1.0:0", lure3=".45:-20 .72:26 .86:-10 1.0:0", tail=".3:-12 .45:12 .7:22 .8:-8 1.0:0")
    # La bordata: chiude i portoni e gonfia la caldaia, poi li spalanca e il colpo esce; i pistoni slittano indietro.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".24:-4 .3:-4 .36:-11 .5:-9 .66:-8 .95:0", y=".24:2 .34:-5 .5~.66:-5:.7 .95:0", rear=".24:3 .34:6 .5:3 .66:2 .9:0", head=".24:5 .3:5 .35:-5 .4~.62:-4:.8 .9:0", reach=".24:-6 .35:8 .62:6 .9:0", shut=".14:1 .3:1 .345:-.2 .62:-.15 .76:.4 .95:0", puff=".24:.035 .3:.038 .36:-.01 .5:0", lid=".12:1 .3:1 .35:.1 .62:.3 .8:0", lure1=".2:16 .3:16 .36:-44 .5:-34 .64:-40 .8:-6 .95:0", lure2=".3:0 .37:-20 .62:-16 .85:0", lure3=".3:0 .38:-30 .62:-20 .8:12 .95:0", tail=".24:-8 .36:16 .6:6 .95:0", front=".34:0 .4:.3 .6:.3 .8:0")
    # Posa l'esca: abbassa la mascella fino a terra e ce la lascia, la luce davanti alla bocca. Vieni, vieni.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:-3 .35:7 .66:7 .95:0", y=".22:1 .35:-10 .66:-10 .95:0", kneel=".22:-3 .35:5 .66:5 .92:0", head=".22:-6 .35:9 .66:8 .92:0", nod=".22:0 .35:5 .66:5 .9:0", reach=".35:5 .66:5 .9:0", shut=".22:.5 .35:0 .66:.05 .8:.4 1.0:0", lid=".3:.4 .66:.5 .85:0", lure1=".22:-20 .34:12 .42:-8 .5:10 .58:-10 .66:8 .9:0", lure2=".34:10 .46:-12 .54:10 .62:-10 .8:0", lure3=".22:-20 .34:14 .44:-18 .52:18 .6:-18 .68:14 .9:0", tail=".24:-6 .36:12 .66:8 .95:0")
    # Chiama: alza l'esca al cielo come un faro, e la luce gira; poi i quattro pistoni battono insieme.
    do("chiama", 1.3, (0.28, 0.86, 1.1), x=".28:-5 .84:-5 1.0:2 1.15:0", y=".12:-6 .28:3 .84:4 .98:-10 1.06:-3 1.2:0", rear=".12:0 .28:7 .84:8 .97:0", front=".12:0 .28:.5 .84:.55 .97:0", head=".12:4 .28:-9 .84:-10 .98:5 1.1:0", shut=".1:.7 .28:-.2 .84:-.2 .97:1 1.1:.5 1.25:0", lid=".28:.8 .84:.9 1.0:0", lure1=".12:12 .28:-46 .42:-34 .56:-50 .7:-34 .84:-48 .98:16 1.12:0", lure2=".28:-26 .84:-26 .98:0", lure3=".28:-60 .42:-90 .56:-50 .7:-90 .84:-60 1.0:20 1.15:0", squash=".95:0 .99:.05 1.08:0", tail=".28:-6 .84:-4 1.0:16 1.15:0")
    # Incita: il pestone. Si alza sui pistoni e batte le due zampe davanti, piano, tre volte: e' un tamburo di guerra.
    beat = lambda *hits: "0:0 " + " ".join(f"{t - 0.16:.2f}:0 {t - 0.06:.2f}:18 {t:.2f}:0" for t in hits)
    do("incita", 1.5, (0.2, 0.55), y=".2:-6 .5:-6 .62:2 .71:-6 .8:0 .86:1 .95:-6 1.04:0 1.1:1 1.19:-6 1.32:0", rear=".5:0 .64:5 .71:0 .8:0 .88:5 .95:0 1.04:0 1.12:5 1.19:0", head=".2:4 .5:5 .64:-5 .71:5 .8:0 .88:-5 .95:5 1.04:0 1.12:-6 1.19:6 1.35:0", shut=".2:1 .55:1 .64:.2 .71:1 .88:.2 .95:1 1.12:0 1.19:1 1.4:0", lid=".2:.8 .5:.8 .62:0", fn_y=beat(0.71, 1.19), ff_y=beat(0.95), lure1=".2:10 .55:10 .66:-24 .74:14 .9:-24 .98:14 1.14:-28 1.22:16 1.4:0", lure3=".66:-20 .76:20 .9:-20 1.0:20 1.14:-20 1.24:20 1.4:0", squash=".69:0 .72:.03 .8:0 .93:0 .96:.03 1.04:0 1.17:0 1.2:.04 1.3:0", tail=".6:-6 .73:14 .88:-6 .97:14 1.12:-6 1.21:16 1.4:0")
    # Colpita: i portoni si chiudono da se' e la corazza prende il colpo. Si muove di niente; si muove l'esca.
    do("colpito", 0.72, x=".06:-5 .2:-2 .36:0", y=".06:-3 .16:-1 .26:-3 .45:0", dive=".06:-2 .16:1 .28:0", head=".05:4 .3:3 .5:0", shut=".05:1 .4:1 .6:.1", lid=".04:1 .3:1 .45:0", squash=".05:.025 .18:0", lure1=".07:26 .18:-20 .3:14 .42:-6 .55:0", lure3=".08:30 .2:-26 .34:14 .5:0", tail=".07:12 .2:-5 .34:0")
    # Schiva? No: si siede. Portoni chiusi, pistoni giu', e il castello e' solo corazza.
    do("schiva", 0.55, (0.13, 0.36), x=".1:-3 .3:-2 .48:0", y=f".1:{-d} .15:{-d + 3} .2:{-d} .32:{-d} .5:0", head=".1:6 .32:6 .48:0", reach=".1:-9 .32:-9 .48:0", shut=".07:1 .33:1 .5:.1", lid=".07:1 .32:1 .42:0", squash=".09:0 .12:.03 .2:0", lure1=".1:18 .3:14 .5:0", tail=".1:-10 .3:-8 .5:0")
    do("balza", 0.7, (0.42,), y="0:-11 .12:1 .28:2 .42:-12 .5:-3 .57:-6 .67:0", rear="0:0 .14:6 .3:2 .4:0", head="0:4 .16:-4 .43:7 .54:0", shut="0:.5 .2:.1 .42:1 .56:.2", squash="0:.04 .14:-.01 .4:0 .43:.07 .52:0", front="0:0 .06:1 .34:1 .42:0", back="0:0 .08:1 .35:1 .42:0", fn_x="0:0 .16:6 .42:6 .6:0", lure1="0:8 .18:-26 .45:20 .56:-6 .68:0", lure3="0:0 .2:-20 .46:24 .58:-8 .68:0", tail="0:-6 .16:8 .45:16 .58:0")
    # A terra: i pistoni davanti perdono pressione, poi quelli dietro; i portoni restano aperti e la luce rotola fuori, spenta.
    do("cade", 1.0, (0.35,), x=".08:-4 .35:-2 1.0:-2", y=f".1:-2 .22:-2 .36:-8 .48:-8 .6:{-d - 2} .67:{-d + 2} .74:{-d} 1.0:{-d}", kneel=".18:0 .35:6 .5:6 .62:0", head=".08:-5 .22:-2 .38:6 .5:3 .64:8 .72:5 .8:6 1.0:6", shut=".08:.8 .25:.2 .5:0 .62:.5 .72:.15 1.0:.15", lid=".08:1 .2:.3 .5:.6 .7:1 1.0:1", squash=".57:0 .61:.06 .7:0",
       fn_x=f".2:0 .36:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".2:0 .38:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".48:0 .6:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".48:0 .6:{r.splay[3]} 1.0:{r.splay[3]}", lure1=".08:16 .3:-14 .5:2 .64:16 .74:4 .84:10 1.0:9", lure2=".5:0 .66:10 1.0:8", lure3=".3:-16 .5:6 .66:-34 .8:-46 .9:-40 1.0:-42", tail=".1:8 .4:6 .62:-12 .72:-5 1.0:-8")
    # Si rialza: la luce si riaccende per prima e guarda in giro; poi i pistoni, dietro e davanti.
    made["si_rialza"] = rise(r, made["cade"], 1.25, (0.3, 0.74), y=".72:0 .84:3 .95:-6 1.05:-1 1.15:0", rear=".5:0 .66:-3 .86:3 .96:0", head=".5:2 .8:-6 .96:4 1.1:0", shut=".6:.3 .8:0 .96:.8 1.1:0", lure1=".1:0 .24:-20 .4:-8 .54:-24 .74:-8 .98:12 1.12:0", lure3=".1:0 .24:-20 .4:20 .54:-20 .8:0", lid=".1:-.1 .3:-.4 .6:0", squash=".92:0 .96:.03 1.05:0", tail=".84:-6 .97:12 1.12:0")
    # Stanca: la luce pende quasi a terra e i portoni non si chiudono. Impaurita: portoni serrati, trema l'esca. Pronta: immobile, bocca spalancata, la luce che chiama.
    do("stanco", 3.8, loop=True, y=wave(1.4, 0.0, 2, -8.0), puff=wave(0.012, 0.0, 2), head=wave(1.6, 0.1, 2, 5.0), nod=3.0, shut=wave(0.1, 0.2, 2, 0.12), lid="0:.5 1.6:.6 1.9:1 2.2:.5", lure1=wave(3.0, 0.0, 1, 12.0), lure3=wave(6.0, 0.2, 1, -10.0), tail=-8.0, fn_x=4.0, hn_x=-3.0)
    do("teme", 1.6, loop=True, y=wave(0.8, 0.0, 2, -10.0), head=5.0, reach=-6.0, shut=0.95, lid="0:.6 .6:.6 .7:1 .8:.6", lure1=wave(3.0, 0.0, 10, 10.0), lure3=wave(7.0, 0.1, 10), tail=-10.0)
    do("pronto", 2.4, loop=True, x=-3.0, y=wave(0.6, 0.0, 1, -7.0), head=-4.0, reach=-3.0, shut=-0.2, lid=0.3, lure1=lambda p: -12.0 + 9.0 * np.sin(TAU * 2 * p), lure2=wave(9.0, 0.15, 2), lure3=wave(24.0, 0.3, 4), tail=wave(3.0, 0.0, 2, 6.0), fn_x=4.0, hn_x=-5.0)
    # Contenta: batte i portoni due volte e fa girare la luce. Quando si vince, si alza sui pistoni e pesta forte.
    do("esulta", JOY, y=".1:-5 .22:3 .34:2 .46:-7 .56:0", rear=".1:0 .22:4 .34:3 .46:0", front=".12:0 .22:.5 .34:.5 .45:0", head=".1:3 .22:-6 .46:4 .58:0", shut=".1:1 .2:0 .28:1 .36:0 .46:1 .56:.3", lure1=".12:12 .24:-40 .34:-20 .42:-40 .54:8", lure3=".14:0 .24:-50 .36:40 .46:-30 .58:0", squash=".44:0 .47:.04 .56:0", tail=".1:-6 .24:14 .46:-6 .56:4")
    do("trionfa", TRIUMPH, y=".1:-7 .24:4 .44:4 .53:-9 .62:-2 .78:4 .9:4 .98:-9 1.06:-2", rear=".1:0 .24:8 .44:8 .52:0 .62:0 .78:8 .9:8 .97:0", front=".1:0 .24:.6 .44:.6 .52:0 .62:0 .78:.6 .9:.6 .97:0", head=".1:4 .24:-9 .44:-10 .53:7 .62:0 .78:-10 .9:-11 .98:6", shut=".1:1 .24:-.2 .44:-.2 .53:1 .64:.6 .78:-.2 .9:-.2 .98:1", lure1=".1:12 .24:-48 .36:-30 .46:-48 .55:18 .78:-48 .88:-34 1.0:18", lure3=".24:-60 .36:20 .46:-60 .56:26 .78:-60 .88:20 1.0:20", squash=".5:0 .54:.06 .62:0 .95:0 .99:.06 1.07:0", tail=".1:-8 .24:6 .54:18 .66:0 .8:6 1.0:18")
    do("sussulta", FLINCH, x=".07:-3 .3:-2 .5:0", y=".08:-6 .3:-5 .5:0", head=".07:3 .3:3 .5:0", shut=".06:1 .34:1 .5:.2", lid=".06:1 .24:1 .36:0", lure1=".08:24 .2:-14 .32:8 .46:0", lure3=".1:30 .22:-20 .36:8 .5:0", tail=".08:8 .22:0")
    return made
