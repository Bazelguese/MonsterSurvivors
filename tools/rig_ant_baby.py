"""Formica corazzata, stadio 1: una neonata curiosa. Il mondo lo tasta con le antenne e lo assaggia con le mandibole; la testa pesa
piu' di lei e la porta in giro. Morde e non molla (tira, tira... e quando si stacca finisce a sedere), si tuffa e resta a testa in
giu', spruzza alzando la pancia sopra la schiena come le formiche acrobate, tamburella con le antenne. Se cade resta a zampe all'aria."""

import numpy as np

from rig_ant import droop, many, say, touch
from rig_bug import leash
from rig_four import TAU, book, digging, follow, gait, layers
from rig_moves import wave

JAWS = {"jaw_near": -20.0, "jaw_far": 22.0, "jaw_near_x": 5.0, "jaw_far_x": -4.0}      # 1 = chiuse, -1 = spalancate
NEAR = {"ear_near": 0.55, "ear_near2": 0.75}     # gradi: + = in su e poi in avanti, davanti alla faccia
FAR = {"ear_far": -0.55, "ear_far2": -0.75}      # gradi: + = in su
# La pancia che si alza si porta sotto le zampe dietro, se no resterebbero attaccate al vuoto.
BUM = {"hips": 1.0, "tail1": 0.3, "rump_x": 0.34, "hn_x": 0.28, "hf_x": 0.28}
SIX = (0.0, 0.5, 0.08, 0.58, 0.54, 0.04)         # quando si posa ogni zampa: fn, ff, hn, hf, mn, mf


# A zampe all'aria: di quanto ogni piede si ritira verso la pancia, e quando (come negli insetti veri, una alla volta).
FOLD = {"fn": (-4, -15, -32, 0.72), "ff": (-14, -10, -32, 0.78), "mn": (0, -17, -32, 0.76), "mf": (2, -15, -32, 0.8), "hn": (12, -13, 30, 0.83), "hf": (4, -5, 30, 0.86)}
FEELERS = (("ear_near", "ear_near2"), ("ear_far", "ear_far2"))


def clips(r, shell, hull):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    jaws = lambda how: follow(JAWS, how, 0.0)
    near = lambda how: follow(NEAR, how, 0.03)
    far = lambda how: follow(FAR, how, 0.03)
    both = lambda how: layers(near(how), far(how))
    bum = lambda how: follow(BUM, how, 0.0)
    wag = lambda how: follow({"hips": 1.0, "tail1": 0.3, "rump_x": 0.08}, how, 0.0)     # mentre cammina i piedi vanno per conto loro
    # Fermo: tasta davanti con un'antenna, poi con l'altra; sente qualcosa, piega la testa, assaggia l'aria. La pancia respira.
    do("fermo", 4.8, loop=True, head="0:0 .5:5 1.3:6 1.6:-1 2.0:-9 2.9:-8 3.2:3 3.7:4 4.2:0", reach="0:0 .5:4 1.3:4 1.8:0", nod="0:0 .5:3 1.3:3 1.7:0", lid="1.72:0 1.78:1 1.85:0 2.5:0 2.56:1 2.62:0 2.7:1 2.77:0 4.3:0 4.36:1 4.43:0",
       tail1=wave(3.0, 0.1, 3), hips=wave(1.6, 0.0, 3), hips_lungo=wave(0.025, 0.0, 3), *many(jaws("0:0 2.95:0 3.1:-.7 3.22:.8 3.36:-.6 3.48:.8 3.7:0"),
       far("0:0 .35:-20 .55:-58 .7:-34 .85:-62 1.0:-36 1.15:-60 1.5:-10 2.0:16 2.9:12 3.4:0"), near("0:0 .4:14 1.3:10 1.7:50 1.95:22 2.15:54 2.35:26 2.55:50 3.1:-16 3.5:-6 4.1:0")))
    # Cammina: la testa dondola di qua e di la' e lei le va dietro, a passetti; le antenne tastano una alla volta.
    made["cammina"] = gait(r, 0.52, SIX, 0.58, 24.0, (10.0, 9.0), curl=(10.0, 10.0), roll=wave(2.6, 0.05, 1), y=lambda p: 0.5 + 1.6 * np.sin(2 * TAU * (p - 0.1)), head=wave(5.0, 0.28, 1, 2.0), nod=wave(2.0, 0.1, 2),
                           hips=wave(4.0, 0.55, 1, 2.0), tail1=wave(6.0, 0.7, 1), **layers(near(lambda p: 22.0 + 26.0 * np.sin(TAU * p)), far(lambda p: -30.0 + 24.0 * np.sin(TAU * p))))
    # Corre: la testa davanti tira, la pancia rimbalza dietro, le antenne giu' all'indietro.
    made["corre"] = gait(r, 0.32, SIX, 0.46, 34.0, (13.0, 12.0), curl=(14.0, 14.0), lift=lambda p: 2.0, kneel=3.0, y=lambda p: 1.0 + 3.6 * np.sin(2 * TAU * (p - 0.12)), roll=wave(2.4, 0.1, 1), head=wave(3.6, 0.3, 2, -4.0), reach=4.0,
                         **layers(wag(wave(6.0, 0.35, 2, 8.0)), {"tail1": wave(8.0, 0.5, 2)}, near(wave(9.0, 0.4, 2, -30.0)), far(wave(9.0, 0.45, 2, 34.0)), jaws(-0.3)))
    # Galoppa: a tuffi, tre zampe e tre zampe, con la pancia alta che le balla dietro.
    made["galoppa"] = gait(r, 0.22, SIX, 0.17, 38.0, (17.0, 14.0), curl=(18.0, 18.0), lift=lambda p: 3.0, kneel=4.0, y=lambda p: -0.6 + 3.8 * np.sin(2 * TAU * (p - 0.12)), roll=wave(2.5, 0.05, 1), head=wave(5.0, 0.3, 2, -6.0), reach=6.0,
                           **layers(wag(wave(7.0, 0.35, 2, 13.0)), {"tail1": wave(10.0, 0.5, 2)}, near(wave(6.0, 0.4, 2, -46.0)), far(wave(6.0, 0.45, 2, 40.0)), jaws(-0.5)))
    # Morde: lo tocca due volte con le antenne, CHOMP. E non molla: tira indietro col sedere per aria, uno strattone, due... si stacca e cade a sedere.
    do("morde", x=".07:3 .13:1 .19:4 .33:-17 .46:20 .53:12 .59:19 .65:9 .71:17 .77:-13 .86:-7 1.04:0", y=".33:-6 .4:9 .46:-2 .53:-5 .65:-6 .74:2 .78:-3 .88:0", kneel=".1:2 .2:3 .33:-9 .46:9 .53:4 .6:8 .66:2 .71:7 .77:-12 .87:-5 1.0:0",
       head=".1:5 .2:7 .33:-17 .46:13 .53:20 .59:10 .65:24 .72:13 .8:-17 .88:8 .95:-3 1.05:0", reach=".33:-3 .46:9 .72:9 .78:0", lid=".4:0 .45:1 .73:1 .78:0 .88:0 .92:1 .98:0", squash=".32:.07 .4:-.04 .47:.06 .54:0 .76:0 .79:.1 .88:0",
       *many(jaws(".2:0 .33:-1.1 .43:-1.3 .465:1.15 .735:1.15 .765:-1 .86:.5 .96:0"), bum(".33:-4 .46:14 .53:27 .59:17 .65:31 .71:18 .77:-9 .87:6 1.0:0"), {"tail1": ".5:0 .56:14 .62:-8 .68:14 .8:-12 .92:5 1.05:0"},
                far(".07:-55 .12:-30 .18:-58 .33:30 .46:44 .7:36 .81:-16 .93:10 1.05:0"), near(".08:64 .14:34 .2:62 .33:-20 .46:-46 .7:-36 .81:20 .93:-6 1.05:0")))
    # Piomba: si tuffa di testa con tutto il corpo dietro. TOC: resta piantata a testa in giu' con le zampe che remano, poi casca giu'.
    do("piomba", x=".14:-8 .3:-14 .5:4 .68:14 .9:14 1.0:16 1.2:6 1.35:0", y=".14:3 .3:-9 .46:34 .56:30 .66:4 .69:-2 .74:0 .92:0 .97:8 1.05:-5 1.13:4 1.22:0", roll=".3:-9 .46:12 .68:74 .75:64 .83:73 .9:66 1.04:-4 1.13:3 1.24:0", squash=".3:.12 .4:-.09 .6:-.05 .69:.09 .76:-.02 .84:0 1.05:.12 1.14:-.03 1.25:0",
       front=".3:0 .35:1 .98:1 1.03:0", back=".3:0 .35:1 .98:1 1.03:0", tumble=".34:0 .5:1 .92:1 1.02:0", head=".3:-14 .5:-16 .68:8 .8:-4 .9:2 1.05:14 1.2:0", lid=".62:0 .67:1 .8:1 .86:.3 .98:.3 1.04:1 1.12:0",
       fn_x=".68:0 .73:9 .79:-9 .85:9 .91:-6 .98:0", ff_x=".68:0 .73:-9 .79:9 .85:-9 .91:6 .98:0", mn_x=".7:0 .75:-9 .81:9 .87:-9 .93:6 .98:0", hn_x=".7:0 .75:10 .81:-10 .87:10 .93:-6 .98:0", mf_x=".7:0 .75:9 .81:-9 .87:9 .93:0", hf_x=".7:0 .75:-8 .81:8 .87:-8 .93:0",
       *many(jaws(".2:0 .32:-1.1 .64:-1.2 .68:1 .9:.8 1.1:0"), both(".3:20 .46:-40 .66:-30 .72:30 .85:10 1.05:34 1.16:-10 1.3:0"), {"hips": ".5:-6 .7:14 .8:-6 .9:6 1.05:-10 1.15:4 1.25:0", "tail1": ".6:0 .72:18 .82:-10 .92:8 1.06:-14 1.18:5 1.3:0"}))
    # Soffia: alza la pancia sopra la schiena, la punta in avanti, la gonfia... e spruzza. Lo sforzo la spinge col muso per terra.
    do("soffia", kneel=".12:5 .24:8 .34:10 .42:8 .5:9 .7:4 .9:0", x=".12:3 .24:3 .34:-9 .44:-4 .6:0", y=".24:0 .34:-9 .5:-5 .7:0", head=".1:3 .24:-15 .34:4 .5:0 .8:0", nod=".34:4 .6:2 .8:0", lid=".18:.5 .3:1 .5:1 .6:0", hips_lungo=".12:.02 .24:.12 .3:.15 .35:-.14 .43:.03 .5:-.07 .6:.02 .75:0", hips_largo=".12:.02 .24:.12 .3:.17 .35:-.05 .5:0",
       *many(bum(".04:-6 .14:42 .24:72 .31:80 .35:92 .42:74 .5:86 .64:44 .8:-6 .92:0"), {"tail1": ".12:-8 .24:14 .31:-10 .35:32 .43:10 .5:26 .7:0 .84:-9 .95:0"}, jaws(".24:-.5 .33:.9 .5:.6 .7:0"), both(".24:-34 .33:-44 .38:20 .5:0 .7:8 .9:0")))
    # Posa: raspa una buchetta a testa bassa, ci lascia cadere quello che aveva in bocca, e ci batte sopra col mento. Toc toc.
    do("posa", kneel=".08:8 .26:8 .34:12 .42:2 .5:11 .57:3 .64:11 .74:2 .9:0", y=".08:-4 .3:-5 .42:0 .5:-5 .57:0 .64:-5 .8:0", x=".1:4 .26:2 .34:7 .6:7 .9:0", head=".08:6 .16:10 .24:6 .34:12 .42:-8 .5:12 .57:-8 .64:12 .74:-12 .9:0", lid=".3:0 .36:.6 .46:.3 .5:1 .56:.2 .64:1 .7:0",
       *many(digging(0.04, 0.28, 0.36, feet=("fn", "ff"), x=13, y=10, step=0.07), jaws(".04:1 .3:1 .35:-1 .44:0 .5:.4 .7:0"), bum(".1:16 .17:22 .25:16 .34:24 .42:8 .5:18 .57:6 .64:16 .8:0"), both(".1:26 .3:20 .36:-24 .5:-14 .74:24 .95:0")))
    # Chiama: si alza sulle zampe di dietro e chiama le sorelle, le antenne che frullano e la pancia che batte per terra.
    do("chiama", kneel=".1:7 .2:-22 .28:-33 .5:-29 .68:-34 .84:-30 .97:5 1.08:0", x=".1:4 .28:-7 .84:-7 1.0:3 1.15:0", y=".1:-4 .28:0 .97:-4 1.1:0", head=".1:12 .28:-15 .4:-9 .52:-17 .64:-9 .76:-17 .86:-10 .98:13 1.12:0", front=".12:0 .24:.9 .86:.9 .95:0", lid=".26:0 .3:1 .8:1 .88:0",
       fn_x=".2:0 .32:12 .42:0 .52:14 .62:2 .72:14 .84:4 .95:0", fn_y=".2:0 .32:9 .42:0 .52:10 .62:0 .72:10 .84:0", ff_x=".2:0 .36:0 .46:12 .56:0 .66:12 .76:0 .95:0", ff_y=".2:0 .36:0 .46:10 .56:0 .66:10 .76:0", fn_g=".2:0 .3:-20 .84:-20 .95:0", ff_g=".2:0 .3:-20 .84:-20 .95:0",
       *many({"hips": ".12:-6 .28:20 .38:6 .46:20 .54:6 .62:20 .7:6 .78:20 .88:4 1.0:-6 1.1:0", "tail1": ".28:8 .36:-8 .44:8 .52:-8 .6:8 .68:-8 .76:8 .9:0"}, jaws(".2:0 .28:-1.1 .4:.2 .5:-1.1 .62:.2 .74:-1.1 .86:.6 1.0:0"),
                far([".2:0 .28:26 .84:26 1.0:-14 1.15:0", ".28~.86:0:15:.045"]), near([".2:0 .28:24 .84:24 1.0:30 1.15:0", ".3~.88:0:15:.045"])))
    # Incita: tamburella con le antenne addosso ai compagni, tatatata, tatatata, col sedere che va a tempo; poi un saltino e via.
    drum = lambda late: [f".12:0 .2:44 .92:44 1.06:-20 1.24:0", f"{0.2 + late}~.52:0:24:.06", f"{0.6 + late}~.92:0:26:.06"]
    do("incita", kneel=".2:9 .54:6 .6:10 .92:8 1.05:-8 1.2:3 1.35:0", x=".2:9 .54:5 .6:11 .9:10 1.05:-3 1.3:0", y=".94:-3 1.03:9 1.12:15 1.2:0 1.27:3 1.34:0", head=".2:9 .55:-4 .6:10 .92:8 1.05:-16 1.2:9 1.35:0", reach=".2:5 .92:5 1.05:0", lid=".55:0 .58:1 .62:0 .98:0 1.03:1 1.16:1 1.22:0", squash=".94:.08 1.04:-.06 1.2:.09 1.3:0",
       *many(near(drum(0.0)), far([f".12:0 .2:-44 .92:-44 1.06:24 1.24:0", ".23~.52:0:24:.06", ".63~.92:0:26:.06"]), bum(".2:12 .28:22 .36:10 .44:22 .52:10 .62:24 .7:12 .78:24 .86:12 .94:-6 1.08:26 1.2:-6 1.32:0"), {"tail1": ".3:8 .38:-6 .46:8 .56:-4 .66:8 .74:-6 .82:8 1.1:12 1.22:-10 1.36:0"}, jaws(".98:0 1.05:-1 1.2:.8 1.35:0")))
    # Colpita: va a sedere all'indietro con le zampette davanti per aria, dondola come un sasso tondo, e scrolla la testa.
    do("colpito", 0.95, roll=".08:-26 .16:-38 .27:-27 .37:-34 .5:4 .57:-3 .66:0", x=".08:-14 .16:-22 .4:-18 .6:-4 .8:0", y=".06:6 .14:2 .46:2 .52:-3 .6:0", squash=".04:-.06 .13:.09 .22:0 .5:.08 .6:0", front=".03:0 .08:1 .42:1 .5:0", back=".04:0 .1:1 .42:1 .52:0", tumble=".04:0 .1:1 .42:1 .52:0",
       head=".06:-20 .16:10 .27:-6 .37:8 .5:12 .58:-9 .66:9 .74:-6 .84:0", lid=".03:1 .3:1 .36:.4 .48:1 .74:1 .82:0", fn_y=".08:0 .14:8 .2:-4 .27:8 .34:-3 .44:0", ff_y=".08:0 .14:-4 .2:8 .27:-4 .34:8 .44:0", mn_x=".1:0 .16:8 .23:-6 .3:7 .4:0", hn_x=".05:0 .12:34 .42:34 .52:0", hf_x=".05:0 .12:10 .42:10 .52:0", hn_y=".05:0 .12:40 .2:37 .27:44 .34:36 .42:34 .52:0",
       *many(both(".06:36 .16:-46 .28:20 .4:-24 .54:26 .66:-16 .8:0"), jaws(".05:-1.1 .16:.4 .3:-.3 .5:.6 .7:0"), {"tail1": ".08:-10 .16:14 .27:-10 .38:9 .52:-10 .66:0"}))
    # Schiva: si spiattella e scappa all'indietro in tre passettini, tic tic tic, con le antenne appiattite.
    do("schiva", squash=".06:.14 .1:.2 .32:.18 .39:-.05 .47:0", y=".05:-2 .1:-11 .15:-7 .19:-12 .24:-8 .28:-12 .34:-9 .42:3 .5:0", x=".04:3 .1:-9 .13:-9 .19:-18 .22:-18 .28:-27 .35:-26 .52:0", head=".08:12 .3:10 .4:-10 .5:0", lid=".05:1 .14:1 .18:.3 .32:.3 .4:0",
       fn_x=".07:0 .13:-14 .22:-14 .27:-26 .36:-26 .5:0", mn_x=".04:0 .1:-10 .18:-10 .24:-22 .36:-22 .5:0", hn_x=".04:0 .1:-12 .18:-12 .24:-24 .36:-24 .5:0", ff_x=".04:0 .1:-12 .18:-12 .24:-24 .36:-24 .5:0", mf_x=".07:0 .13:-14 .22:-14 .27:-26 .36:-26 .5:0", hf_x=".07:0 .13:-12 .22:-12 .27:-24 .36:-24 .5:0",
       fn_y=".07:0 .1:8 .13:0 .21:0 .24:8 .27:0", mn_y=".04:0 .07:8 .1:0 .18:0 .21:8 .24:0", hn_y=".04:0 .07:8 .1:0 .18:0 .21:8 .24:0", ff_y=".04:0 .07:8 .1:0 .18:0 .21:8 .24:0",
       *many(near(".07:-44 .32:-48 .42:18 .53:0"), far(".07:46 .32:50 .42:-14 .53:0"), jaws(".08:.9 .3:.9 .42:0"), bum(".1:-10 .3:-10 .4:14 .52:0")))
    # Torna indietro: un salto all'indietro, col sedere che tocca per primo; ci rimbalza sopra e poi cade giu' la testa.
    do("balza", y="0:-5 .06:14 .16:27 .26:23 .42:-3 .48:7 .55:-2 .62:0", x="0:-5 .12:4 .28:7 .42:0 .5:-3 .62:0", roll="0:4 .08:-10 .26:-17 .42:-15 .48:-4 .55:7 .64:0", squash="0:.12 .07:-.09 .3:-.03 .43:.11 .5:-.03 .56:.07 .64:0", front="0:0 .04:1 .44:1 .54:0", back="0:0 .04:1 .38:1 .42:0",
       head="0:10 .1:-12 .3:-4 .43:-12 .55:17 .64:0", lid=".36:0 .42:1 .52:1 .6:0", *many(both("0:-10 .1:-34 .28:-10 .44:32 .56:-20 .68:0"), {"hips": "0:6 .1:-12 .3:4 .43:13 .52:-5 .62:0", "tail1": "0:6 .12:-14 .3:6 .44:16 .54:-9 .66:0"}, jaws("0:.5 .1:-.7 .4:-.7 .45:.7 .6:0"),
       {"fn_x": ".06:0 .14:8 .3:6 .5:0", "hn_x": ".06:0 .14:-7 .3:-5 .4:0", "mn_y": ".06:0 .16:-3 .4:0"}))
    # Cade: barcolla, si siede, e rotola sulla schiena. Le zampe remano, poi si ripiegano una a una come negli insetti veri; le antenne per ultime.
    legs, back = {}, {}
    for foot, (dx, dy, turn, at) in FOLD.items():
        k = 1 if foot in ("fn", "mf", "hn") else -1
        legs[f"{foot}_x"] = f"{'.1:0 .24:26' if foot[0] == 'h' else '.3:0'} .44:0 .5:{9 * k} .56:{-9 * k} .62:{8 * k} {at - 0.06}:{-4 * k} {at}:{dx} 1.0:{dx}"
        legs[f"{foot}_y"] = f"{at - 0.1}:0 {at}:{dy * 1.15:.1f} {at + 0.07}:{dy} 1.0:{dy}"
        legs[f"{foot}_g"] = f"{at - 0.08}:0 {at}:{turn} 1.0:{turn}"
        first = 0.0 if foot == "fn" else 0.1
        back[f"{foot}_x"] = f"0:{dx} {0.1 + first}:{dx} {0.16 + first:.2f}:{8 * k} {0.22 + first:.2f}:{-8 * k} {0.29 + first:.2f}:{10 * k} {0.36 + first:.2f}:{-10 * k} .52:{9 * k} .6:0"
        back[f"{foot}_y"] = f"0:{dy} {0.1 + first}:{dy} {0.18 + first:.2f}:-2 .6:0"
        back[f"{foot}_g"] = f"0:{turn} {0.1 + first}:{turn} {0.2 + first:.2f}:0"
    do("cade", roll=".08:-24 .15:-14 .22:-22 .47:-150 .54:-178 .63:-158 .72:-169 .81:-162 1.0:-164", x=".08:-14 .2:-10 .45:-8 1.0:-8", y=".07:5 .14:0 .28:0 .37:9 .46:14 .54:0 1.0:0", squash=".05:-.05 .13:.08 .22:0 .5:.09 .6:0 1.0:.02", front=".03:0 .1:1 1.0:1", back=".1:0 .24:1 1.0:1", tumble=".05:0 .24:1 1.0:1",
       head=".06:-18 .15:12 .24:-8 .47:-12 .6:8 .7:-3 .8:3 1.0:3", lid=".04:1 .13:.5 .24:.6 .44:1 1.0:1", *many(legs, near(".09:18 .22:-28 .4:26 .54:-50 .66:-26 .76:-46 1.0:-40"), far(".09:18 .22:-24 .42:22 .56:-40 .7:4 .82:-28 1.0:-22"), jaws(".06:-1.1 .3:-.4 .5:-1 .7:-.35 1.0:-.4"),
       {"hips": ".3:8 .52:-10 .62:6 .74:-3 .84:0 1.0:0", "tail1": ".3:8 .54:-16 .64:9 .76:-4 .86:0 1.0:0"}))
    # Si rialza: una zampa si muove, poi tutte; dondola sulla schiena, una volta, due, e alla terza si ribalta e resta un attimo stordita.
    do("si_rialza", 1.35, roll="0:-164 .18:-164 .32:-144 .44:-182 .58:-120 .8:4 .88:-5 .97:2 1.05:0", x="0:-8 .3:-8 .8:0", y=".6:0 .74:5 .84:-3 .92:2 1.0:0", squash="0:.02 .55:0 .8:0 .85:.1 .94:-.02 1.03:0", front="0:1 .72:1 .82:0", back="0:1 .72:1 .82:0", tumble="0:1 .72:1 .82:0",
       lid="0:1 .28:1 .34:.2 .42:.9 .5:0 .74:0 .82:1 .9:0 1.06:0 1.1:1 1.18:0", head="0:3 .2:3 .32:10 .44:-8 .58:8 .74:-8 .86:14 .98:-7 1.1:5 1.2:0", *many(back, near("0:-40 .14:-40 .2:-20 .3:-44 .42:-10 .58:-40 .76:-44 .88:30 1.02:-12 1.16:0"), far("0:-22 .14:-22 .2:-4 .3:-26 .42:4 .58:-20 .76:-34 .88:30 1.02:-12 1.16:0"),
       {"tail1": ".34:9 .45:-9 .58:10 .86:-13 .98:5 1.1:0"}, jaws("0:-.4 .4:-.6 .8:0 .87:.8 1.0:0")))
    # Stanca: la testa pesa. Cala, cala, il mento tocca terra e le antenne si afflosciano; uno sbadiglio, la ritira su, e ricomincia a calare.
    do("stanco", 3.6, loop=True, kneel="0:3 1.0:4 1.9:6 2.5:6 2.75:0 3.1:0 3.6:3", y="0:-4 1.0:-5 1.9:-7 2.5:-8 2.75:-2 3.1:-2 3.6:-4", x="0:0 1.9:4 2.5:4 2.8:-3 3.6:0", head="0:7 1.0:9 1.9:13 2.5:14 2.72:-10 3.1:-9 3.6:7", nod="0:1 1.9:2 2.5:2 2.75:0 3.1:0 3.6:1", lid="0:.55 .9:.75 1.8:1 2.62:1 2.72:.3 2.85:1 3.12:1 3.25:.4 3.6:.55",
       hips="0:-7 1.0:-10 1.9:-13 2.5:-14 2.8:4 3.6:-7", hips_lungo=wave(0.035, 0.1, 3), tail1="0:-6 1.9:-12 2.5:-12 2.85:4 3.6:-6", *many(near("0:-50 1.0:-60 1.9:-74 2.5:-76 2.8:-18 3.1:-24 3.6:-50"), far("0:-52 1.0:-62 1.9:-78 2.5:-80 2.8:-14 3.1:-22 3.6:-52"), jaws("0:-.25 1.9:-.3 2.55:-.3 2.78:-1.3 3.05:-1.3 3.2:.4 3.6:-.25")))
    # Impaurita: si fa pallina, il muso sotto, le antenne sugli occhi; trema, sbircia da sotto un'antenna e si ricopre.
    do("teme", 1.6, loop=True, kneel=5.0, y=lambda p: -9.0 + 0.8 * np.sin(TAU * 21 * p), x=lambda p: -10.0 + 1.1 * np.sin(TAU * 21 * p + 1), head="0:14 .5:14 .64:0 .95:1 1.06:16 1.6:14", nod="0:4 .5:4 .64:0 .95:0 1.06:5 1.6:4", squash=0.05, lid="0:1 .56:1 .62:0 .74:0 .78:.8 .82:0 .96:0 1.0:1 1.6:1", hips=-20.0, tail1=lambda p: -20.0 + 1.5 * np.sin(TAU * 21 * p), rump_x=4.0,
       fn_x=-8.0, ff_x=-8.0, mn_x=-3.0, hn_x=9.0, hf_x=7.0, *many(near(["0:92 .5:92 .64:40 .95:42 1.07:96 1.6:92", lambda p: 2.5 * np.sin(TAU * 21 * p)]), far("0:-84 .5:-84 1.0:-82 1.6:-84"), jaws(0.9)))
    # Pronta: bassa davanti, il sedere alto che scodinzola, le antenne puntate, e fa clac clac con le mandibole.
    do("pronto", 1.1, loop=True, kneel=wave(1.5, 0.0, 2, 9.0), y=wave(1.5, 0.1, 2, -4.0), x=wave(2.5, 0.25, 1, 4.0), head=wave(2.0, 0.2, 2, -8.0), reach=3.0, lid=0.25, fn_x=7.0, ff_x=5.0, *many(bum(lambda p: 27.0 + 7.0 * np.sin(4 * TAU * p)), {"tail1": lambda p: 12.0 * np.sin(4 * TAU * (p - 0.06))}, near(wave(5.0, 0.0, 2, 52.0)), far(wave(5.0, 0.3, 2, -26.0)), jaws("0:-.6 .26:-.7 .36:.8 .46:-.6 .56:.8 .7:-.6 1.1:-.6")))
    # Contenta: saltella sulle zampe davanti e su quelle dietro, a dondolo, e batte le mandibole.
    do("esulta", y=".07:-4 .16:13 .27:-1 .37:17 .49:-2 .56:3 .63:0", roll=".07:5 .16:-19 .26:-4 .36:15 .47:3 .58:0", x=".16:-5 .36:5 .6:0", squash=".07:.09 .16:-.06 .27:.1 .37:-.06 .49:.1 .6:0", head=".07:10 .16:-14 .27:12 .37:-16 .49:12 .6:0", lid=".1:0 .14:1 .5:1 .58:0", front=".1:0 .14:.9 .22:.9 .27:0", back=".28:0 .32:.8 .42:.8 .48:0",
       *many(jaws(".1:-1 .18:1 .26:-1.1 .36:1 .46:-1 .56:0"), both(".08:-14 .18:26 .28:-16 .39:28 .51:-14 .63:0"), bum(".08:-6 .17:-9 .27:10 .37:28 .49:-5 .62:0"), {"tail1": ".18:-12 .28:14 .4:18 .52:-10 .64:0"}))
    # Vinto: tutta dritta sulle zampe di dietro, tira pugnetti e fa clac verso il cielo; perde l'equilibrio, cade seduta e resta li' tutta fiera.
    do("trionfa", roll=".1:7 .22:-40 .32:-46 .42:-42 .52:-48 .64:-40 .71:-31 .8:-35 .9:-31 1.02:-6 1.12:0", x=".1:5 .24:-6 .5:-12 .64:-20 .9:-18 1.05:-3", y=".08:-5 .2:6 .3:5 .5:7 .6:4 .68:0 .74:2 .8:0 .92:0 1.0:2 1.07:-2", squash=".08:.09 .2:-.07 .5:-.04 .68:.12 .76:-.02 .84:.03 1.0:0", front=".1:0 .18:1 .92:1 1.03:0", back=".12:0 .22:1 .92:1 1.03:0", tumble=".12:0 .22:1 .92:1 1.03:0",
       head=".09:12 .22:-13 .32:-5 .4:-17 .5:-5 .58:-16 .7:15 .8:-4 .92:-8 1.06:6", lid=".26:0 .3:1 .54:1 .6:0 .67:1 .76:1 .82:0", fn_x=".2:0 .28:10 .36:-2 .44:10 .52:-2 .6:4 .7:10 .9:12 1.02:0", ff_x=".2:0 .28:-2 .36:9 .44:-2 .52:9 .6:0 .7:7 .9:8 1.02:0", fn_y=".2:0 .28:8 .36:0 .44:8 .52:0 .7:-3 .9:-3 1.02:0", ff_y=".2:0 .28:0 .36:8 .44:0 .52:8 .7:-3 .9:-3 1.02:0", hn_x=".12:0 .22:28 .6:30 .7:36 .92:36 1.03:0", hf_x=".6:0 .7:12 .92:12 1.03:0", hn_y=".12:0 .22:40 .6:44 .68:42 .76:34 .92:33 1.03:0", mn_x=".2:0 .28:6 .36:-4 .44:6 .52:-4 .62:0",
       *many(jaws(".2:0 .26:-1.2 .33:1 .4:-1.2 .47:1 .55:-1.2 .67:.9 .8:0 .9:-.8 1.04:0"), both(".1:-16 .24:30 .36:14 .5:34 .62:8 .7:-34 .82:32 .94:22 1.08:0"), {"tail1": ".22:-9 .34:7 .46:-7 .58:7 .69:15 .8:-8 .92:3 1.04:0", "hips": ".22:12 .5:16 .66:9 .92:9 1.05:0"}))
    # Sussulta: salta su con tutte e sei le zampe tese, antenne dritte; atterra larga e si guarda attorno.
    do("sussulta", y=".03:-3 .08:20 .14:23 .22:-5 .3:-1 .38:0", x=".08:-3 .22:-9 .36:-6 .55:0", roll=".08:-9 .16:4 .24:0", squash=".03:.05 .08:-.11 .15:-.05 .22:.14 .3:0", front=".03:0 .06:.7 .18:.7 .22:0", back=".03:0 .06:.7 .18:.7 .22:0", head=".08:-16 .22:14 .32:-9 .42:-9 .54:0", lid=".07:0 .2:0 .22:1 .28:0 .4:0 .44:1 .5:0",
       fn_x=".05:0 .1:9 .24:9 .4:0", ff_x=".05:0 .1:9 .24:9 .4:0", hn_x=".05:0 .1:-9 .24:-9 .4:0", hf_x=".05:0 .1:-6 .24:-6 .4:0", *many(near(".04:0 .11:46 .18:36 .27:10 .36:34 .45:12 .57:0"), far(".04:0 .11:34 .18:28 .27:-10 .36:16 .56:0"), jaws(".08:-1.2 .2:-1 .24:.9 .36:0"), bum(".08:-14 .22:12 .32:0"), {"tail1": ".1:-16 .23:16 .34:-6 .46:0"}))
    roots = {foot: tuple(r.joints[foot]) for foot in r.feet}
    leash({title: clip for title, clip in made.items() if title in ("morde", "soffia", "posa", "chiama", "incita", "balza", "esulta", "sussulta", "schiva", "teme", "pronto", "stanco")}, roots, 13.0, pivot=tuple(r.pivot))
    # Dove rotola, si siede o crolla poggia davvero per terra; altrove si corregge solo chi ci finirebbe dentro.
    seated = {"cade": ".42:0 .54:1 1.0:1", "si_rialza": "0:1 .3:1 .5:0", "colpito": ".07:0 .13:1 .48:1 .56:0", "piomba": ".66:0 .69:1 .92:1 .98:0", "trionfa": ".62:0 .68:1 .92:1 1.03:0"}
    for title, clip in made.items():
        lying = title in ("cade", "si_rialza")      # le antenne molleggiano oltre: da steso si posano con piu' margine
        droop(shell, touch(shell, clip, hull, seated.get(title), above=5.0 if lying else None), FEELERS, room=18.0 if lying else 4.0)
    return made
