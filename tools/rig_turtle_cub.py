"""Ferruga, la piccola golosa: sta ferma a bocca aperta finche' non passa qualcosa, poi CLACK e mastica. Cammina svelta a
passettini, morde e non molla piu' (tira all'indietro con tutte le zampe), e quando ha paura rientra nel guscio e sbircia."""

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

    # Fermo: una trappola a bocca aperta. Una mosca: la prende al volo, la mastica, e si rimette in posa.
    do("fermo", 4.6, loop=True, y=wave(0.7, 0.2, 2), puff=wave(0.008, 0.25, 2), shut="0:-.5 2.3:-.6 2.6:-1 ^2.7:1 2.95:1 3.05:.3 3.15:1 3.3:.3 3.4:1 3.6:.5 4.1:-.4", reach="2.2:0 2.56:-7 2.7:12 2.85:9 3.2:3 3.6:0", head="1.2:0 1.7:-3 2.2:-3 2.56:-7 2.7:5 2.9:2 3.05:-2 3.15:2 3.3:-2 3.4:2 3.7:0", nod="2.6:-2 ^2.7:3 3.0:0", lid="2.62:0 2.7:.8 2.9:.7 3.45:.6 3.6:0 4.0:0 4.06:1 4.14:0", tail="2.72:0 2.8:16 2.92:-8 3.05:12 3.2:0")
    # Cammina a passettini fitti, la testa va avanti e indietro come una gallina, il guscio dondola.
    made["cammina"] = gait(r, 0.7, (0.3, 0.8, 0.0, 0.5), 0.64, 24.0, 9.0, curl=16.0, y=wave(1.6, 0.05, 2, 0.4), dive=wave(2.6, 0.15, 1), reach=wave(5.0, 0.3, 2, 2.0), head=wave(3.0, 0.55, 2), shut=wave(0.14, 0.1, 1, 0.25), tail=wave(16.0, 0.0, 2), lid=0.0)
    # Corre: due zampe in croce per volta, il collo tutto fuori, la coda che gira come un'elica.
    made["corre"] = gait(r, 0.34, (0.0, 0.5, 0.5, 0.0), 0.46, 48.0, 13.0, curl=24.0, y=wave(3.0, 0.4, 2, -1.0), dive=wave(2.2, 0.2, 1, 1.0), reach=wave(3.0, 0.2, 2, 12.0), head=wave(2.5, 0.5, 2, -3.0), shut=wave(0.15, 0.1, 2, -0.2), tail=wave(24.0, 0.0, 2, 8.0))
    # Il passo della partita: zampetta a rotta di collo, pancia bassa, e fra un appoggio e l'altro non tocca terra.
    made["galoppa"] = gait(r, 0.23, (0.0, 0.5, 0.54, 0.04), 0.27, 58.0, 15.0, curl=30.0, lift=lambda p: 3.0, y=wave(4.0, 0.35, 2, 0.5), dive=wave(2.6, 0.2, 1, 2.0), reach=wave(2.0, 0.2, 2, 14.0), head=wave(2.0, 0.6, 2, -4.0), shut=wave(0.2, 0.0, 1, -0.6), tail=wave(12.0, 0.0, 2, 18.0))
    # Il morso: rientra nel guscio, scatta col collo, chiude, e tira all'indietro puntando le zampe. Non molla.
    do("morde", 1.15, (0.34, 0.46, 0.74, 1.04, 0.10, 0.22), x=".3:-12 .36:-13 .46:17 .53:6 .58:10 .64:3 .69:9 .74:5 .95:-2 1.05:0", y=".3:-9 .4:-8 .48:-4 .74:-8 1.0:0", dive=".3:-4 .46:6 .53:-3 .58:2 .64:-4 .69:1 .76:-3 1.0:0", reach=".12:-4 .3:-17 .37:-17 .46:21 .74:18 .95:2 1.05:0", head=".3:6 .38:-9 .46:3 .53:9 .58:-5 .64:9 .69:-6 .75:7 1.0:0", shut=".1:.8 .3:1 .36:.4 .42:-1.4 .445:-1.4 .475:1 .76:1 .86:-.4 .96:.6 1.05:0", lid=".3:.5 .42:0 .47:.9 .74:.8 .9:0",
       hn_x=".5:0 .56:-9 .72:-9 .84:0", hn_y=".5:0 .53:6 .56:0 .72:0 .78:6 .84:0", hf_x=".58:0 .64:-9 .78:-9 .9:0", hf_y=".58:0 .61:6 .64:0 .78:0 .84:6 .9:0", tail=".3:-14 .48:30 .55:8 .62:28 .69:8 .8:16 1.0:0")
    # Il salto: si chiude tutta nel guscio e cade come un sasso; poi le zampe rispuntano, prima due e poi due.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".26:-5 .5:4 .68:6 .9:4 1.2:0", y=".24:-10 .3:-10 .42:4 .6:6 .68:-15 .74:-5 .8:-14 .92:-10 1.05:4 1.18:-6 1.28:0", rear=".3:0 .42:10 .55:0 .62:-4 .68:0", reach=".26:-6 .34:8 .46:-17 .86:-17 .96:12 1.1:0", head=".34:-8 .46:6 .86:6 .95:-8 1.08:0", nod=".46:4 .84:4 .95:0", shut=".26:.6 .45:1 .86:1 .94:-1.2 1.02:1 1.15:0", lid=".4:0 .48:1 .84:1 .92:0", squash=".64:0 .69:.08 .75:-.02 .8:.05 .9:0", front=".3:0 .37:1 .6:1 .68:.15 .84:.15 .98:0", back=".3:0 .37:1 .6:1 .68:.15 .84:.15 .98:0",
       fn_x=".3:0 .46:12 .62:12 .7:12 .84:12 .94:0", ff_x=".3:0 .46:-14 .62:-14 .7:9 .84:9 .94:0", hn_x=".3:0 .46:-10 .62:-10 .7:-14 .92:-14 1.04:0", hf_x=".3:0 .46:-8 .62:-8 .7:-12 .92:-12 1.04:0", fn_y=".3:0 .46:22 .6:20 .69:0", ff_y=".3:0 .46:22 .6:20 .69:0", hn_y=".3:0 .46:18 .6:16 .69:0", hf_y=".3:0 .46:18 .6:16 .69:0", tail=".3:-10 .46:26 .66:20 .72:-12 .85:0 .95:18 1.2:0")
    # Lo sputo: si riempie le guance tirandosi dentro, e lo lancia fuori con tutto il collo; il guscio rincula.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:4 .27:5 .35:-9 .5:-6 .64:-7 .95:0", y=".22:-6 .34:-3 .64:-4 .95:0", dive=".22:4 .34:-5 .62:-3 .9:0", reach=".22:-16 .27:-16 .34:15 .62:11 .9:0", head=".22:9 .27:10 .34:-9 .4~.62:-7:1.5 .9:0", shut=".12:1 .27:1 .33:-1.7 .58:-1.4 .66:1 .78:.2 .9:.5 1.05:0", puff=".22:.04 .28:.045 .36:-.015 .6:0", lid=".12:.9 .28:.9 .34:.3 .62:.4 .8:0", tail=".24:-14 .36:30 .5:10 .62:20 .95:0")
    # Posa la tagliola: la depone piano con la bocca, fa un passo indietro, e la guarda tutta contenta.
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:3 .34:8 .5:8 .66:-8 .84:-8 1.0:0", y=".22:-3 .34:-10 .5:-9 .66:-2 1.0:0", dive=".22:2 .34:7 .5:6 .66:-1 1.0:0", reach=".22:-4 .34:12 .48:12 .62:-13 .82:-12 1.0:0", head=".22:-6 .34:14 .48:12 .62:-7 .82:-8 1.0:0", nod=".22:0 .34:8 .5:7 .62:0", shut=".1:1 .3:1 .36:-1.3 .5:-1.2 .62:.8 .8:.8 .95:0", lid=".3:.6 .5:.4 .6:0 .72:0 .76:1 .82:0",
       hn_x=".5:0 .62:-9 .84:-9 .97:0", hn_y=".5:0 .56:8 .62:0 .84:0 .9:7 .97:0", ff_x=".52:0 .64:-9 .86:-9 1.0:0", ff_y=".52:0 .58:8 .64:0 .86:0 .93:7 1.0:0", tail=".3:-8 .5:-6 .64:22 .72:-6 .8:20 .9:-4 1.0:0")
    # Chiama: si alza piu' che puo' sulle zampe davanti e grida con la bocca spalancata, tremando fino alla coda.
    do("chiama", 1.3, (0.28, 0.86, 1.1), x=".12:4 .28:-6 .84:-6 1.0:2 1.12:0", y=".12:-9 .26:4 .84:4 .98:-7 1.1:0", rear=".12:0 .28:9 .84:10 .97:0", reach=".12:-13 .28:10 .84:11 .98:0", head=".12:10 .28:-15 .32~.84:-16:1.3 1.0:4 1.1:0", shut=".1:1 .16:1 .28:-1.8 .4:-1.2 .5:-1.9 .62:-1.2 .72:-1.9 .84:-1.3 .96:1 1.1:0", lid=".12:.7 .26:1 .84:1 1.0:0", front=".14:0 .28:.5 .84:.55 .97:0", tail=".12:-10 .3~.84:20:9 1.0:-8 1.15:0")
    # Incita: sparisce nel guscio... cucu'! Due volte, con la bocca aperta.
    do("incita", 1.5, (0.2, 0.55), y=".2:-12 .55:-12 .66:3 .76:2 .86:-9 .92:-9 1.02:3 1.15:0", reach=".18:-17 .55:-17 .64:14 .76:12 .85:-15 .92:-15 1.01:14 1.15:10 1.35:0", head=".18:8 .55:8 .64:-12 .7:-6 .76:-10 .85:7 .92:7 1.01:-13 1.08:-7 1.15:-11 1.35:0", shut=".14:1 .55:1 .63:-1.6 .76:-1.4 .84:1 .92:1 1.0:-1.7 1.15:-1.4 1.25:.6 1.4:0", lid=".16:1 .55:1 .62:0 .82:0 .86:1 .92:1 1.0:0", nod=".2:4 .55:4 .64:0", squash=".2:.03 .55:.03 .65:-.02 .8:0", tail=".2:-14 .55:-14 .66:24 .74:4 .8:20 .9:-12 1.02:24 1.1:4 1.2:18 1.4:0")
    # Colpita: DONG. Il guscio suona, la testa e' gia' dentro; poi sbircia con un occhio.
    do("colpito", 0.72, x=".05:-15 .13:-10 .2:-14 .3:-10 .4:-9 .6:0", y=".05:-3 .13:-12 .21:-8 .3:-12 .42:-11 .62:0", rear=".05:11 .13:-4 .21:6 .29:-2 .36:0", reach=".05:-17 .4:-17 .5:-6 .66:0", head=".05:12 .13:3 .21:10 .4:7 .5:-3 .66:0", nod=".05:3 .4:3 .55:0", shut=".04:1 .42:1 .6:.2", lid=".04:1 .36:1 .44:.35 .58:0", front=".03:0 .05:.7 .12:0",
       fn_x=".05:-4 .4:-6 .5:0", ff_x=".05:-4 .42:-5 .54:0", hn_x=".05:-8 .42:-8 .54:0", hf_x=".05:-7 .46:-7 .58:0", fn_y=".4:0 .45:6 .5:0", hn_y=".42:0 .48:6 .54:0", tail=".05:34 .13:-18 .21:22 .29:-12 .37:8 .45:0")
    # Schiva mostrando la schiena: abbassa la testa sotto l'orlo del guscio e il colpo ci scivola sopra.
    do("schiva", 0.55, (0.13, 0.36), x=".1:5 .3:4 .46:0", y=".08:-9 .3:-10 .45:0", dive=".1:9 .3:8 .46:0", reach=".07:-17 .3:-17 .44:0", head=".07:12 .3:11 .45:0", nod=".08:4 .3:4 .45:0", shut=".06:1 .32:1 .5:0", lid=".06:1 .3:1 .4:0", tail=".1:-16 .3:-10 .48:0")
    # Il salto corto: un balzello di quattro zampe insieme, ricade di pancia e rimbalza.
    do("balza", 0.7, (0.42,), y="0:-10 .1:4 .24:6 .42:-13 .49:-4 .56:-9 .65:0", reach="0:-8 .12:12 .34:10 .43:-10 .55:0", head="0:4 .14:-7 .34:-4 .43:8 .55:0", shut="0:.6 .12:-1.2 .38:-1 .43:1 .55:.3", squash="0:.03 .12:-.02 .38:0 .43:.07 .5:0", front="0:0 .05:1 .34:1 .42:0", back="0:0 .05:1 .34:1 .42:0", fn_x="0:0 .16:14 .42:8 .6:0", ff_x="0:0 .16:9 .42:6 .6:0", hn_x="0:0 .16:-12 .42:-6 .6:0", hf_x="0:0 .16:-9 .42:-4 .6:0", tail="0:-8 .16:26 .44:-10 .55:8 .66:0")
    # A terra: una zampa cede, poi l'altra, il guscio si posa, e la testa resta fuori con la lingua di traverso.
    do("cade", 1.0, (0.35,), x=".1:-5 .3:-2 1.0:-2", y=f".1:-3 .24:-6 .36:-10 .5:{-d - 2} .57:{-d + 3} .66:{-d} 1.0:{-d}", kneel=".1:0 .22:9 .36:10 .5:3 1.0:3", rear=".08:4 .18:0", reach=".08:-14 .3:-10 .5:4 .64:9 1.0:9", head=".08:5 .26:-6 .42:-8 .56:16 .64:9 .72:13 1.0:13", nod=".44:0 .57:16 .64:11 .72:14 1.0:14", shut=".06:1 .28:.8 .42:-.6 .56:.7 .64:-.2 .75:.45 1.0:.45", lid=".08:.9 .24:.3 .5:.6 .7:1 1.0:1", squash=".46:0 .52:.06 .6:0",
       fn_x=f".14:0 .3:{r.splay[0]} 1.0:{r.splay[0]}", ff_x=f".22:0 .38:{r.splay[1]} 1.0:{r.splay[1]}", hn_x=f".34:0 .5:{r.splay[2]} 1.0:{r.splay[2]}", hf_x=f".34:0 .5:{r.splay[3]} 1.0:{r.splay[3]}", tail=".1:16 .4:10 .54:-6 .64:8 .8:-12 1.0:-14")
    # Si rialza: prima rientra tutta, poi spunta fuori di colpo.
    made["si_rialza"] = rise(r, made["cade"], 1.15, (0.2, 0.55), y=".55:0 .66:-8 .78:5 .9:-3 1.0:0", reach=".2:0 .4:-20 .62:-16 .75:12 .95:0", head=".4:4 .62:6 .75:-9 .95:0", shut=".3:.7 .62:1 .74:-1.4 .88:1 1.0:0", lid=".55:.3 .7:0", tail=".5:0 .74:22 .84:-6 .95:0")
    # Stanca respira a bocca aperta, in fretta; impaurita sta dentro e sbircia; pronta e' una tagliola carica.
    do("stanco", 2.4, loop=True, y=wave(2.4, 0.0, 3, -13.0), puff=wave(0.022, 0.0, 3), kneel=3.0, reach=wave(2.0, 0.1, 3, 6.0), head=wave(4.0, 0.12, 3, 15.0), nod=12.0, shut=wave(0.35, 0.2, 3, -0.8), lid="0:.55 1.1:.6 1.3:1 1.55:1 1.75:.55", tail=wave(3.0, 0.3, 3, -20.0), fn_x=6.0, ff_x=4.0, hn_x=-5.0)
    do("teme", 1.6, loop=True, y=lambda p: -13.0 + 0.8 * np.sin(TAU * 12 * p), reach="0:-17 .7:-17 .85:-7 1.2:-7 1.3:-17", head="0:7 .7:7 .85:-2 1.2:-2 1.3:7", nod=3.0, shut=lambda p: 0.9 + 0.1 * np.sin(TAU * 12 * p), lid="0:.8 .7:.8 .84:0 1.2:0 1.28:.9", squash=0.02, tail=-18.0)
    do("pronto", 1.8, loop=True, x=-4.0, y=wave(1.0, 0.0, 2, -8.0), dive=3.0, reach=wave(1.5, 0.0, 2, -12.0), head=-3.0, shut=wave(0.12, 0.0, 6, -1.3), lid=0.25, tail=wave(9.0, 0.0, 6, 14.0), fn_x=6.0, ff_x=4.0, hn_x=-6.0, hf_x=-5.0)
    # Contenta: saltella sul posto e batte la mascella. Quando si vince pesta le zampe davanti, una e l'altra.
    do("esulta", JOY, y=".09:-9 .2:8 .3:7 .42:-8 .5:0 .58:-3", rear=".09:0 .2:8 .32:5 .42:0", reach=".09:-8 .2:12 .4:6 .6:0", head=".09:6 .2:-11 .42:4 .6:0", shut=".09:1 .16:-1.4 .24:1 .3:-1.4 .38:1 .46:-1 .54:.6", front=".08:0 .13:1 .34:1 .42:0", back=".08:0 .13:1 .34:1 .42:0", lid=".12:0 .18:.9 .44:.9 .52:0", tail=".09:-10 .18:28 .26:4 .34:28 .42:4 .5:22")
    stomp = lambda *hits: "0:0 " + " ".join(f"{t - 0.12:.2f}:0 {t - 0.05:.2f}:20 {t:.2f}:0" for t in hits)
    do("trionfa", TRIUMPH, y=".1:-6 .2:2 .27:-5 .4:2 .47:-5 .6:2 .67:-5 .8:4 .9:-8 1.0:0", dive=".2:-3 .27:3 .4:-3 .47:3 .6:-3 .67:3 .8:-6 .9:4 1.0:0", reach=".1:-6 .2:12 .85:13 .92:-4 1.05:0", head=".1:5 .2:-10 .27:-3 .4:-10 .47:-3 .6:-10 .67:-3 .8:-15 .9:6 1.05:0", shut=".1:1 .2:-1.4 .27:1 .4:-1.4 .47:1 .6:-1.4 .67:1 .78:-1.9 .88:-1.2 .92:1 1.05:0", lid=".18:.9 .9:.9 1.0:0", fn_y=stomp(0.27, 0.67), ff_y=stomp(0.47), tail=".1:-10 .2:26 .3:0 .4:26 .5:0 .6:26 .7:0 .8:28 .92:-8")
    do("sussulta", FLINCH, x=".07:-6 .3:-4 .5:0", y=".07:-9 .34:-10 .5:0", reach=".06:-17 .34:-16 .5:0", head=".06:6 .34:5 .5:0", shut=".05:1 .36:1 .5:0", lid=".05:1 .3:1 .4:0", tail=".08:20 .2:-10 .4:0")
    return made
