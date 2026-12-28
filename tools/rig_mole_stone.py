"""Ciottolo, il sasso che ha messo fuori la testa. Sta seduto e non si alza mai: e' un misirizzi, lo spingi e torna su
dondolando. Quando attacca di slancio diventa una palla e rotola addosso, poi rotola indietro. Quando ha paura tira dentro la
testa e torna un sasso. Le zampone fanno tutto il lavoro: camminare, battere, coprirsi il muso."""

import numpy as np

from rig_four import act, curve, rise
from rig_moods import FLINCH, JOY, TRIUMPH
from rig_moves import RATE, wave

TAU = 2 * np.pi


def wobble(s, start, much, beat=0.3, fade=3.2):
    """Il dondolio del misirizzi, che si spegne: da start in poi."""
    t = np.arange(int(round(s * RATE)) + 1) / RATE
    since = np.maximum(t - start, 0.0)
    return much * np.exp(-fade * since) * np.sin(TAU * since / beat) * np.clip((s - t) / 0.12, 0, 1)


def clips(r):
    """Gli altri momenti (fermo, cammina, corre, schianta, galoppa) stanno nella ricetta: erano gia' suoi."""
    made = {}

    def do(title, s, beats=None, loop=False, **how):
        made[title] = act(r, s, beats, loop, **how)

    # La palla di sasso: tira dentro testa e zampe, rotola in avanti un giro intero, picchia, e rotola indietro da dove e' venuto.
    do("piomba", 1.4, (0.3, 0.68, 0.88, 1.18), x=".2:-8 .3:-10 .5:4 .68:8 .8:4 1.18:0", y=".2:-7 .3:-3 .4:8 .6:10 .68:2 .78:9 .88:6 .95:14 1.02:30 1.1:19 1.17:5 1.22:-6 1.3:0", rear=".2:8 .3:10 .38:0", kneel=".1:3 .16:0", roll=".28:0 .36:40 .66:352 .7:360 .84:360 .92:310 1.12:40 1.2:0", reach=".22:0 .34:-16 1.12:-16 1.24:0", head=".2:-6 .34:14 1.12:14 1.24:-8 1.33:3", nod=".3:0 .36:4 1.1:4 1.2:0", snout=".34:0 .4:-12 1.1:-12 1.22:4 1.3:0", snout_lungo=".34:-.12 1.1:-.12 1.2:0", squash=".2:.03 .34:0 .67:0 .71:.08 .8:0 1.18:0 1.22:.05 1.32:0", front=".24:0 .32:1 1.14:1 1.2:0", back=".28:0 .34:1 1.14:1 1.2:0",
       fn_x=".26:0 .36:-8 1.1:-8 1.2:0", fn_y=".26:0 .36:36 1.1:36 1.2:0", ff_x=".26:0 .36:-20 1.1:-20 1.2:0", ff_y=".26:0 .36:36 1.1:36 1.2:0", quill_top=".3:-10 .5:-20 .7:16 .9:18 1.2:-14 1.34:0", quill_back=".3:10 .5:-14 .7:18 .9:10 1.2:8 1.34:0", fringe=".3:0 .5:-16 .7:14 1.2:12 1.34:0")
    # Il lancio: si sporge indietro piu' che puo' sul sedere, e quando torna giu' le zampone aprono la terra. Il dondolio resta.
    do("soffia", 1.15, (0.24, 0.34, 0.5, 0.95), x=".22:-9 .27:-9 .345:10 .5:6 .62:8 .95:0", y=".345:-3 .45:0", rear=".22:15 .27:15 .34:0", kneel=".3:0 .345:12 .46:5 .58:9 .7:4 .85:5 1.0:0", head=".22:8 .27:8 .35:-6 .46:4 .58:-3 .7:2 1.0:0", nod=".34:6 .5:2 .6:4 .9:0", snout=".22:-14 .35:12 .46:-6 .58:5 .75:0", squash=".33:0 .36:.05 .46:0", front=".06:0 .16:1 .28:1 .34:0",
       fn_x=".06:0 .22:16 .28:26 .345:22 .74:22 .92:0", fn_y=".06:0 .22:30 .28:26 .345:0 .74:0 .83:9 .92:0", fn_g=".06:0 .22:-34 .28:-30 .345:0", ff_x=".06:0 .22:4 .28:10 .355:10 .8:10 .97:0", ff_y=".06:0 .22:32 .28:28 .355:0 .8:0 .89:9 .97:0", ff_g=".06:0 .22:-34 .28:-30 .355:0", hn_g=".22:-12 .35:16 .5:4 .62:10 .8:0", quill_top=".22:12 .36:-20 .48:10 .6:-10 .75:0", quill_back=".22:-14 .36:20 .48:-10 .6:10 .75:0", fringe=".22:12 .36:-16 .5:8 .65:0")
    # Posa: scava coi dieci unghioni, una zampa e l'altra, e ci mette il naso dentro.
    dig = lambda at, x: (" ".join([f"{at - 0.15:.2f}:0"] + [f"{t:.2f}:{x} {t + 0.07:.2f}:-6" for t in (at, at + 0.17, at + 0.34)] + [f"{at + 0.55:.2f}:0"]), " ".join([f"{at - 0.15:.2f}:0"] + [f"{t - 0.05:.2f}:20 {t:.2f}:0 {t + 0.07:.2f}:0" for t in (at, at + 0.17, at + 0.34)] + [f"{at + 0.48:.2f}:8 {at + 0.55:.2f}:0"]))
    near, far = dig(0.17, 18), dig(0.255, 12)
    do("posa", 1.15, (0.24, 0.34, 0.5, 0.95), x=".2:5 .7:6 .95:0", y=".2:-2 .7:-2 .9:0", kneel=".17:9 .24:6 .34:10 .42:6 .5:10 .6:7 .7:9 .92:0", head=".2:3 .34:6 .42:1 .5:6 .7:5 .84:-5 1.0:0", nod=".17:5 .7:7 .9:0", snout=".3:8 .36:-4 .42:8 .5:-4 .56:8 .64:-4 .72:6 .8:-6 .88:4 .96:0", fn_x=near[0], fn_y=near[1], ff_x=far[0], ff_y=far[1], hn_g=".2:14 .3:6 .4:14 .5:6 .6:14 .8:0", quill_top=".2:-8 .3:6 .4:-8 .5:6 .6:-8 .8:0", quill_back=".2:10 .3:-6 .4:10 .5:-6 .6:10 .8:0", fringe=".2:-8 .3:8 .4:-8 .5:8 .7:0")
    # Chiama: il naso all'insu', le zampone aperte, dondola di gioia; poi si lascia cadere in avanti, e la terra risponde.
    do("chiama", 1.3, (0.28, 0.86, 1.1), x=".1:3 .28:-8 .45:-4 .6:-9 .75:-5 .86:-9 1.0:8 1.2:0", y=".86:0 1.0:-3 1.1:0", rear=".1:0 .28:13 .44:8 .6:14 .74:9 .86:15 .98:0", kneel=".1:5 .18:0 .92:0 1.0:10 1.1:4 1.25:0", head=".1:7 .28:-7 .6:-10 .86:-10 1.0:3 1.15:0", snout=".28:-16 .36:-8 .44:-20 .52:-8 .6:-20 .68:-8 .76:-20 .86:-14 1.0:12 1.12:0", snout_lungo=".28:.1 .86:.12 1.0:0", squash=".97:0 1.01:.05 1.1:0", front=".1:0 .22:1 .88:1 .97:0",
       fn_x=".1:0 .28:14 .86:16 1.0:14 1.22:0", fn_y=".1:0 .28:28 .44:18 .6:30 .74:18 .86:32 .99:0", fn_g=".1:0 .28:-40 .86:-44 .99:0", ff_x=".1:0 .28:2 .86:2 1.0:8 1.24:0", ff_y=".1:0 .28:26 .44:34 .6:22 .74:34 .86:28 1.0:0", ff_g=".1:0 .28:-40 .86:-44 1.0:0", hn_g=".28:-12 .44:-4 .6:-14 .74:-6 .86:-14 1.0:16 1.15:0", quill_top=".28:12 .44:4 .6:12 .86:12 1.0:-20 1.14:6 1.24:0", quill_back=".28:-12 .6:-14 .86:-12 1.0:20 1.14:-6 1.24:0")
    # Incita: batte le mani. Tre volte, sporgendosi, col naso che va a tempo.
    clap = lambda out, lift: ("0:0 .1:0 .2:{0} .55:{0} .66:{1} .73:{2} .82:{1} .89:{2} .98:{1} 1.05:{2} 1.25:0".format(0, out, -out * 0.3), "0:0 .1:0 .2:{0} .55:{0} .66:{1} .73:{0} .82:{1} .89:{0} .98:{1} 1.05:{0} 1.15:{0} 1.27:0".format(lift, lift * 1.2))
    near, far = clap(-14, 34), clap(16, 34)
    do("incita", 1.5, (0.2, 0.55), rear=".2:7 .55:7 .73:3 .82:8 .89:3 .98:8 1.05:3 1.25:0", x=".2:-4 1.05:-3 1.25:0", head=".2:4 .55:6 .66:-6 .73:4 .82:-6 .89:4 .98:-6 1.05:4 1.25:0", snout=".2:6 .55:8 .66:-14 .73:6 .82:-14 .89:6 .98:-14 1.05:6 1.2:0", front=".1:0 .2:1 1.12:1 1.27:0", fn_x=near[0], fn_y=near[1], ff_x=far[0], ff_y=far[1], fn_g=".1:0 .2:-30 1.12:-30 1.27:0", ff_g=".1:0 .2:-30 1.12:-30 1.27:0", hn_g=".66:14 .73:0 .82:14 .89:0 .98:14 1.05:0", quill_top=".66:8 .74:-10 .82:8 .9:-10 .98:8 1.06:-10 1.2:0", quill_back=".66:-8 .74:10 .82:-8 .9:10 .98:-8 1.06:10 1.2:0", fringe=".66:8 .74:-8 .82:8 .9:-8 1.05:0", squash=".71:0 .74:.02 .8:0 .87:0 .9:.02 .96:0 1.03:0 1.06:.02 1.14:0")
    # Colpito: il misirizzi. Va indietro tutto intero, e torna, e va, e torna, sempre di meno.
    swing = wobble(0.95, 0.0, -20.0, 0.36, 3.6)
    do("colpito", 0.95, rear=-swing, x=swing * 0.7, head=".05:-12 .2:10 .38:-6 .56:4 .75:0", snout=".05:-16 .2:14 .4:-8 .58:5 .75:0", front=".04:1 .14:1 .2:0", fn_x=".18:0 .25:6 .7:6 .82:0", hn_g=swing * 0.7, quill_top=wobble(0.95, 0.03, 22.0, 0.36, 3.2), quill_back=wobble(0.95, 0.03, -22.0, 0.36, 3.2), fringe=wobble(0.95, 0.05, 20.0, 0.36, 3.2), squash=".04:.03 .14:0")
    # Schiva: torna un sasso. La testa sparisce fra le zampone e il colpo ci rimbalza sopra.
    hide = dict(fn_x=".07:4 .34:4 .48:0", fn_y=".07:30 .34:30 .48:0", fn_g=".07:-10 .34:-10 .48:0", ff_x=".07:-14 .34:-14 .48:0", ff_y=".07:34 .34:34 .48:0", ff_g=".07:-10 .34:-10 .48:0")
    do("schiva", 0.55, (0.13, 0.36), y=".08:-4 .32:-4 .46:0", kneel=".08:6 .15:3 .32:4 .46:0", head=".07:13 .34:12 .48:0", nod=".07:12 .34:12 .48:0", reach=".07:-14 .34:-14 .48:0", snout=".07:-18 .34:-18 .48:0", snout_lungo=".07:-.15 .34:-.15 .46:0", squash=".08:.05 .16:.03 .34:.03 .46:0", hn_g=".08:-20 .34:-20 .48:0", quill_top=".07:-20 .2:-10 .34:-14 .5:0", quill_back=".07:18 .2:8 .34:12 .5:0", **hide)
    # Il saltello: a sedere, tonf.
    do("balza", 0.7, (0.42,), y="0:-8 .1:4 .26:7 .42:-8 .5:0 .57:-3 .66:0", rear="0:0 .12:9 .3:3 .4:0 .5:4 .62:0", kneel="0:5 .08:0 .38:0 .43:8 .5:0", head="0:6 .14:-6 .32:0 .44:8 .56:-3 .66:0", snout="0:4 .14:-10 .44:12 .58:0", squash="0:.05 .12:-.03 .38:0 .43:.08 .52:0", front="0:0 .06:1 .34:1 .42:0", back="0:0 .06:1 .36:1 .42:0", fn_y="0:0 .16:14 .36:4 .42:0", ff_y="0:0 .16:16 .36:4 .42:0", quill_top="0:-6 .16:10 .45:-18 .58:6 .68:0", quill_back="0:6 .16:-10 .45:18 .58:-6 .68:0", fringe="0:0 .16:10 .45:-14 .6:0")
    # A terra: il misirizzi che non torna su. Va indietro, torna, e la seconda volta passa il punto: rotola sulla schiena, dondola
    # sul guscio e resta li' a zampe molli, col naso per aria che si affloscia per ultimo.
    do("cade", 1.0, (0.35,), x=".08:-6 .17:5 .35:-16 .5:-26 .62:-19 .74:-23 1.0:-22", y=".08:0 .2:0 .35:11 .43:-2 .5:-12 .62:-13 .74:-13 1.0:-13", kneel=".08:0 .17:10 .24:0", roll=".05:0 .08:-9 .15:0 .22:0 .35:-68 .5:-116 .62:-92 .74:-106 .86:-100 1.0:-101", tumble=".2:0 .28:1 1.0:1",
       front=".05:0 .08:.6 .15:0 .22:0 .3:1 1.0:1", back=".22:0 .3:1 1.0:1", head=".08:-12 .17:9 .3:-4 .42:10 .52:-7 .64:5 .78:-3 .9:0 1.0:0", nod=".17:4 .3:0", snout=".08:-14 .17:8 .36:-12 .5:14 .62:-20 .78:16 .88:10 1.0:12", squash=".34:0 .42:.05 .52:0", lid_faint=".03:0 .06:1 1.0:1",
       fn_g=".3:0 .42:-26 .54:20 .68:-10 .82:6 1.0:4", ff_g=".32:0 .45:-30 .57:24 .72:-12 .86:8 1.0:5", hn_g=".08:-14 .17:10 .36:-24 .5:22 .64:-14 .8:8 1.0:4", quill_top=".08:16 .17:-12 .36:18 .52:-16 .66:8 .8:0", quill_back=".08:-16 .17:14 .36:-16 .52:-6 1.0:-6", fringe=".08:12 .17:-10 .36:14 .54:-16 .7:8 .85:0")
    # Si rialza dondolando sul guscio: un colpo di zampe, un altro piu' forte, e il sedere lo rimette dritto.
    c = made["si_rialza"] = rise(r, made["cade"], 1.15, (0.3, 0.62), y=".08:0 .18:16 .28:0", kneel=".6:0 .7:11 .8:0 .88:4 .97:0", rear=".72:0 .8:6 .88:0", x=".1:0 .18:-4 .28:6 .4:0", head=".1:0 .18:-6 .28:8 .5:0 .7:8 .8:-6 .9:3 1.04:0", snout=".1:0 .2:-14 .3:0 .7:8 .82:-10 .95:0", fn_g=".08:0 .16:-26 .28:20 .45:0", ff_g=".08:0 .18:-26 .3:20 .47:0", hn_g=".08:0 .17:-20 .29:18 .46:0", quill_top=".5:0 .7:-14 .82:12 .98:0", quill_back=".5:0 .7:12 .82:-10 .98:0")
    c["tracks"]["body.giro"] = c["tracks"]["body.giro"] + curve(1.15, ".08:0 .18:-13 .28:0")
    # Stanco sonnecchia appoggiato in avanti; impaurito e' un sasso che trema; pronto dondola e alza un'unghia.
    do("stanco", 3.4, loop=True, kneel=wave(1.6, 0.0, 1, 7.0), y=-3.0, puff=wave(0.016, 0.0, 1), head=wave(2.0, 0.1, 1, 6.0), nod=wave(1.5, 0.1, 1, 7.0), snout=wave(4.0, 0.15, 1, 8.0), fn_x=8.0, ff_x=5.0, quill_top=-6.0, quill_back=8.0, hn_g=10.0)
    do("teme", 1.2, loop=True, x=lambda p: 0.9 * np.sin(TAU * 14 * p), y=-4.0, kneel=5.0, head=12.0, nod=11.0, reach=-13.0, snout="0:-18 .45:-18 .56:-4 .8:-4 .92:-18", squash=0.02, fn_x=4.0, fn_y=lambda p: 28.0 + 1.0 * np.sin(TAU * 14 * p), fn_g=-10.0, ff_x=-14.0, ff_y=lambda p: 32.0 - 1.0 * np.sin(TAU * 14 * p), ff_g=-10.0, hn_g=-18.0, quill_top=lambda p: -12.0 + 3.0 * np.sin(TAU * 14 * p), quill_back=lambda p: 12.0 - 3.0 * np.sin(TAU * 14 * p))
    do("pronto", 1.4, loop=True, x=wave(3.0, 0.0, 1, 1.0), kneel=wave(4.0, 0.0, 1, 5.0), head=wave(4.0, 0.5, 1, -3.0), nod=3.0, snout=wave(6.0, 0.0, 3), fn_x=10.0, fn_g=wave(7.0, 0.0, 2, -7.0), ff_x=7.0, ff_g=wave(7.0, 0.5, 2, -7.0), hn_g=wave(6.0, 0.0, 1, 4.0), quill_top=wave(-4.0, 0.1, 1), quill_back=wave(5.0, 0.1, 1))
    # Contento: dondola forte con le zampone in aria. Quando si vince fa una capriola intera, e ne fa un'altra indietro.
    do("esulta", JOY, x=".08:3 .2:-7 .32:5 .44:-6 .56:2", rear=".08:0 .2:14 .32:2 .44:14 .56:2", y=".08:-4 .2:3 .32:-3 .44:3 .56:-3", head=".08:6 .2:-8 .32:4 .44:-8 .56:3", snout=".2:-14 .32:8 .44:-14 .56:6", front=".08:0 .16:1 .46:1 .56:0", fn_y=".08:0 .2:34 .32:20 .44:34 .56:0", ff_y=".08:0 .2:24 .32:36 .44:24 .56:0", fn_x=".08:0 .2:14 .46:14 .56:4", fn_g=".08:0 .18:-44 .46:-44 .56:0", ff_g=".08:0 .18:-44 .46:-44 .56:0", hn_g=".2:-14 .32:4 .44:-14 .56:4", quill_top=".2:12 .32:-12 .44:12 .56:-8", quill_back=".2:-12 .32:12 .44:-12 .56:8")
    do("trionfa", TRIUMPH, y=".08:-7 .18:12 .4:12 .5:-7 .6:0 .66:-4 .74:12 .94:12 1.02:-5", roll=".12:0 .2:50 .42:340 .48:360 .68:360 .76:310 .94:40 1.0:0", squash=".08:.05 .16:0 .47:0 .52:.07 .62:0 .99:0 1.03:.05", reach=".12:0 .2:-14 .42:-14 .5:0 .68:0 .76:-14 .94:-14 1.0:0", head=".08:6 .2:12 .42:12 .54:-8 .66:6 .76:12 .94:12 1.03:-6", snout=".2:-14 .42:-14 .54:-12 .62:4 .76:-14 .94:-14 1.03:-10", front=".1:0 .15:1 1.0:1 1.05:0", back=".1:0 .15:1 1.0:1 1.05:0", fn_x=".12:0 .2:-8 .42:-8 .5:0 .68:0 .76:-8 .94:-8 1.0:0", fn_y=".12:0 .2:34 .42:34 .5:0 .68:0 .76:34 .94:34 1.0:0", ff_x=".12:0 .2:-18 .42:-18 .5:0 .68:0 .76:-18 .94:-18 1.0:0", ff_y=".12:0 .2:34 .42:34 .5:0 .68:0 .76:34 .94:34 1.0:0", quill_top=".2:-14 .5:-16 .62:8 .76:14 1.02:-12", quill_back=".2:10 .5:12 .62:-8 .76:-12 1.02:9")
    do("sussulta", FLINCH, y=".07:5 .14:-4 .3:-2 .48:0", rear=".07:9 .16:3 .3:0", head=".07:4 .2:11 .34:9 .5:0", nod=".12:8 .34:7 .5:0", reach=".07:-8 .2:-12 .34:-10 .5:0", snout=".07:-18 .34:-12 .5:0", front=".05:.8 .12:0", quill_top=".07:22 .2:-10 .36:0", quill_back=".07:-22 .2:12 .36:0", fringe=".07:18 .2:-8 .36:0", hn_g=".07:-20 .3:-10 .5:0")
    return made
