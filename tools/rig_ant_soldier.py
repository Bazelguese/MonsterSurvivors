"""Formica corazzata, stadio 3: il soldato. La testa pesa piu' di tutto il resto, e il corpo passa la vita a tenerla su: ogni gesto
comincia dalla testa e il corpo le va dietro in ritardo. La usa come maglio (piomba), come portone (posa, teme), come tamburo (chiama),
e le mandibole sono una tagliola: si aprono piano, tremano, e scattano con un colpo che butta indietro anche lui (morde). Sta fermo
quando gli altri si agitano. Quando cade e' lei che lo tira giu': prima la testa, poi, un pezzo alla volta, tutto il resto."""

import numpy as np

from rig_ant import clear, droop, many, reach, say, touch
from rig_bug import leash
from rig_four import TAU, book, follow, gait, layers
from rig_moves import wave

JAWS = {"jaw_near": -13.0, "jaw_far": 9.0}       # 1 = chiuse, -1 = spalancate
NEAR = {"ear_near": 0.6, "ear_near2": 0.6}       # gradi: + = in su e poi in avanti
FAR = {"ear_far": 0.6, "ear_far2": 0.6}          # gradi: + = in giu', - = in su
BUM = {"hips": 1.0, "rump_x": 0.24, "hn_x": 0.2, "hf_x": 0.2}
SIX = (0.0, 0.5, 0.08, 0.58, 0.54, 0.04)         # quando si posa ogni zampa: fn, ff, hn, hf, mn, mf
FEELERS = (("ear_near", "ear_near2"), ("ear_far", "ear_far2"))


def clips(r, shell, hull, blades):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    jaws = lambda how: follow(JAWS, how, 0.0)
    near, far = (lambda how: follow(NEAR, how, 0.04)), (lambda how: follow(FAR, how, 0.04))
    bum = lambda how: follow(BUM, how, 0.0)
    wag = lambda how: follow({"hips": 1.0, "rump_x": 0.08}, how, 0.0)     # mentre cammina i piedi vanno per conto loro
    maul = lambda how: follow({"neck": 0.55, "head": 0.45}, how, 0.02)    # collo e testa insieme: + = giu' in avanti
    # Fermo: di guardia. Il testone pende piano da una parte e dall'altra e lui lo riprende; una volta chiude la tagliola, tac.
    do("fermo", 5.2, loop=True, y=wave(1.0, 0.1, 2, -0.5), x="0:0 1.4:2 2.6:-1 3.9:1 5.2:0", lid="1.0:0 1.07:1 1.15:0 3.3:0 3.37:1 3.45:0", hips=wave(2.0, 0.1, 2), hips_lungo=wave(0.03, 0.0, 2),
       *many(maul("0:0 1.3:7 1.7:6 2.5:-6 3.0:-6 3.9:4 5.2:0"), jaws("0:0 2.4:0 3.05:-.9 3.2:-.9 3.27:1.2 3.45:.8 4.2:0"), near("0:0 1.2:10 2.2:-12 3.0:4 3.28:-14 3.7:6 5.2:0"), far("0:0 1.2:-14 2.2:12 3.0:-10 3.28:10 3.7:-4 5.2:0")))
    # Cammina: un passo pesante, e a ogni passo il testone va giu' tardi, come un pendolo.
    made["cammina"] = gait(r, 0.8, SIX, 0.62, 28.0, (12.0, 11.0), curl=(8.0, 8.0), y=lambda p: 1.8 * np.sin(2 * TAU * (p - 0.12)), roll=wave(1.4, 0.0, 2), x=wave(1.5, 0.2, 2),
                           **layers({"neck": wave(4.5, 0.34, 2, 1.0), "head": wave(3.0, 0.42, 2, -1.0)}, wag(wave(4.0, 0.3, 2)), jaws(wave(0.25, 0.45, 2)), near(wave(7.0, 0.5, 2)), far(wave(7.0, 0.5, 2))))
    # Incede: da élite: marcia col testone alto che spazza di qua e di la', le mandibole che si aprono e si chiudono piano a ogni passo.
    made["incede"] = gait(r, 0.62, SIX, 0.55, 50.0, (17.0, 15.0), curl=(12.0, 12.0), kneel=-2.0, y=lambda p: 1.5 + 2.6 * np.sin(2 * TAU * (p - 0.12)), roll=wave(1.6, 0.0, 2), **layers({"neck": wave(8.0, 0.2, 1, -7.0), "head": wave(-5.0, 0.3, 1, 5.0)}, wag(wave(5.0, 0.3, 2, -3.0)), jaws(wave(0.42, 0.4, 1, 0.34)), near(wave(12.0, 0.45, 1, 8.0)), far(wave(12.0, 0.6, 1, 8.0))))
    # Corre: cala la testa davanti a se' come un ariete e le corre dietro.
    made["corre"] = gait(r, 0.4, SIX, 0.48, 42.0, (15.0, 14.0), curl=(14.0, 14.0), kneel=3.0, y=lambda p: -3.0 + 3.0 * np.sin(2 * TAU * (p - 0.12)), **layers({"neck": wave(4.0, 0.34, 2, 22.0), "head": wave(2.5, 0.42, 2, -8.0)}, wag(wave(5.0, 0.35, 2, 8.0)), jaws(0.7), near(wave(6.0, 0.4, 2, -18.0)), far(wave(6.0, 0.45, 2, -20.0))))
    # Galoppa: ormai non puo' piu' fermarsi: la testa ha preso velocita', la pancia vola, le mandibole sbattono.
    made["galoppa"] = gait(r, 0.27, SIX, 0.24, 42.0, (18.0, 16.0), curl=(18.0, 18.0), kneel=5.0, y=lambda p: -2.0 + 4.6 * np.sin(2 * TAU * (p - 0.12)), roll=wave(2.4, 0.05, 2), **layers({"neck": wave(5.0, 0.34, 2, 34.0), "head": wave(3.0, 0.42, 2, -14.0)}, wag(wave(8.0, 0.35, 2, 16.0)), jaws(wave(0.4, 0.2, 2, 0.3)), near(wave(7.0, 0.4, 2, -26.0)), far(wave(7.0, 0.45, 2, -34.0))))
    # Morde: la tagliola. Tira indietro la testa e apre piano, piano, trema... SNAP! Il contraccolpo butta indietro lui.
    do("morde", x=".2:-7 .36:-10 .46:17 .53:-10 .62:-17 .78:-9 1.05:0", y=".2:-5 .36:-7 .46:-2 .55:2 .7:-3 .9:0", kneel=".2:-4 .36:-6 .46:6 .55:-11 .66:-7 .85:2 1.05:0", front=".48:0 .55:.7 .62:.6 .7:0", lid=".3:0 .44:.4 .47:1 .6:1 .68:0",
       *many({"neck": ".2:-11 .36:-15 .46:22 .54:-9 .64:-14 .8:4 1.05:0", "head": [".2:-9 .36:-12 .46:4 .55:-19 .66:-7 .82:6 1.05:0", ".26~.42:0:2.5:.03"]}, jaws([".1:-.4 .36:-2 .435:-2.1 .465:1.5 .6:1.2 .8:.6 1.05:0", ".24~.43:0:.18:.03"]), bum(".2:7 .36:9 .47:-8 .56:12 .72:-4 .95:0"),
             near(".3:18 .46:-24 .57:26 .75:-8 1.0:0"), far(".3:-16 .46:-24 .57:18 .75:-8 1.0:0")))
    # Piomba: il maglio. Si tira tutto in piedi con la testa dietro la schiena, e la lascia cadere. BOOM: il sedere salta su. Poi la ritira su in due strappi.
    do("piomba", x=".16:3 .34:-16 .5:-10 .68:14 .9:11 1.15:3 1.35:0", y=".16:-7 .34:2 .5:12 .66:-14 .76:-9 .84:-15 .98:-13 1.12:-3 1.3:0", kneel=".16:5 .34:-27 .52:-30 .66:13 .76:17 .86:11 1.0:9 1.14:-3 1.3:0", front=".2:0 .3:1 .58:1 .66:0", back=".34:0 .44:.6 .58:.6 .66:0", squash=".66:0 .69:.06 .78:0", lid=".5:0 .66:1 .9:1 1.0:.4 1.12:1 1.2:0",
       fn_x=".22:0 .34:14 .56:20 .68:16 .95:16 1.12:0", ff_x=".22:0 .34:10 .56:24 .68:18 .98:18 1.16:0", fn_g=".2:0 .34:-24 .56:-24 .66:0", ff_g=".2:0 .34:-24 .56:-24 .66:0", hn_y=".66:0 .73:16 .82:0", hf_y=".67:0 .75:18 .84:0",
       *many({"neck": ".16:10 .34:-24 .54:-30 .67:60 .76:52 .84:60 .95:58 1.03:34 1.09:40 1.22:-5 1.35:0", "head": ".16:4 .34:-18 .54:-22 .67:-38 .76:-50 .84:-42 .95:-40 1.03:-24 1.22:-4 1.35:0"}, jaws(".2:0 .4:-1.3 .64:-1.2 .68:1 .95:.6 1.25:0"), bum(".16:6 .34:-12 .54:-14 .68:10 .75:34 .86:-6 1.0:4 1.2:0"),
             near(".34:22 .54:44 .68:-34 .8:12 1.0:-10 1.25:0"), far(".34:-20 .54:26 .68:-34 .8:8 1.0:-8 1.25:0")))
    # Soffia: il grido. Si raccoglie dentro la corazza, poi allunga il collo e spalanca la tagliola tutta aperta, che vibra.
    do("soffia", kneel=".12:3 .24:6 .34:-9 .55:-8 .75:0", x=".24:-11 .34:15 .56:13 .8:0", y=".24:-11 .34:2 .55:1 .75:0", squash=".24:.04 .34:-.03 .5:0", front=".25:0 .33:.5 .54:.5 .62:0", lid=".14:0 .22:1 .29:1 .34:0 .6:0 .65:1 .72:0", fn_x=".25:0 .34:13 .58:13 .72:0", ff_x=".25:0 .34:16 .6:16 .74:0",
       *many({"neck": ".12:-6 .24:-20 .34:34 .55:32 .75:0", "head": [".12:8 .24:26 .34:-34 .55:-32 .75:0", ".34~.58:0:4:.034"], "neck_lungo": ".24:-.18 .34:.12 .55:.1 .75:0"}, jaws([".12:.6 .24:1.3 .3:1.2 .35:-2.4 .54:-2.2 .75:0", ".34~.56:0:.3:.034"]), bum([".24:10 .34:-14 .55:-12 .75:0", ".34~.55:0:4:.04"]), near(".24:34 .35:-30 .55:-26 .8:0"), far(".24:20 .35:-44 .55:-40 .8:0")))
    # Posa: il portone. Cala la testa davanti a se', la pianta per terra e ci si chiude dietro, puntellato sulle zampe dietro. Non passa nessuno.
    do("posa", kneel=".14:-7 .24:-9 .34:15 .62:14 .82:0", x=".14:-5 .24:-7 .34:5 .4:3 .62:3 .85:0", y=".24:-1 .34:-17 .4:-14 .5:-16 .62:-16 .82:0", lid=".28:0 .34:1 .62:1 .7:0", squash=".33:0 .36:.05 .42:0", hn_x=".2:0 .34:-15 .62:-15 .8:0", hf_x=".24:0 .37:-17 .64:-17 .82:0",
       *many({"neck": ".14:-9 .24:-13 .34:44 .4:40 .62:42 .8:-4 1.0:0", "head": ".14:-10 .24:-14 .34:-30 .4:-24 .62:-26 .8:-6 1.0:0"}, jaws(".2:-.9 .3:-1 .345:1.4 .62:1.4 .8:-.3 1.0:0"), bum(".24:-9 .34:15 .41:9 .5:13 .62:12 .82:0"), near(".24:16 .36:-30 .62:-24 .84:10 1.05:0"), far(".24:-12 .36:-30 .62:-26 .84:-6 1.05:0")))
    # Chiama: l'allarme dei soldati: batte testa e pancia per terra, una su e l'altra giu', tum, tum, tum.
    do("chiama", roll=".1:-4 .28:13 .4:-11 .52:13 .64:-11 .76:13 .88:-8 1.02:2 1.14:0", y=".12:0 .28:-13 .4:-8 .52:-13 .64:-8 .76:-13 .9:-3 1.1:0", x=".28:4 .4:-3 .52:4 .64:-3 .76:4 1.0:0", lid=".22:0 .28:1 .34:.2 .46:.2 .52:1 .58:.2 .7:.2 .76:1 .86:0",
       *many({"neck": ".12:-10 .28:34 .4:-10 .52:34 .64:-10 .76:36 .9:-8 1.1:0", "head": ".12:-6 .28:-17 .4:-14 .52:-17 .64:-14 .76:-16 .9:-6 1.1:0"}, jaws(".2:-.8 .28:1.2 .4:-.8 .52:1.2 .64:-.8 .76:1.2 .92:-.4 1.1:0"), {"hips": ".28:17 .4:-22 .52:17 .64:-22 .76:17 .9:-12 1.06:0"}, near(".28:-24 .42:20 .54:-24 .66:20 .78:-24 .92:16 1.12:0"), far(".28:-22 .42:16 .54:-22 .66:16 .78:-22 .92:12 1.12:0")))
    # Incita: si impenna alto davanti ai compagni, due colpi di tagliola, e poi butta giu' il testone: di la', avanti!
    do("incita", kneel=".12:6 .26:-28 .86:-27 .98:9 1.2:6 1.38:0", x=".12:4 .26:-13 .84:-11 .98:16 1.18:14 1.4:0", y=".12:-6 .26:2 .86:2 .98:-7 1.2:-5 1.38:0", front=".14:0 .24:1 .86:1 .94:0", lid=".44:0 .48:1 .52:0 .66:0 .7:1 .74:0 .96:0 1.0:.5 1.2:.5 1.28:0",
       fn_x=".18:0 .28:12 .48:4 .66:14 .86:8 .98:18 1.2:18 1.36:0", ff_x=".18:0 .28:4 .48:14 .66:4 .86:12 .98:14 1.24:14 1.4:0", fn_y=".9:0 1.2:0 1.28:7 1.36:0", *many({"neck": ".12:8 .28:-14 .42:-8 .48:-15 .62:-8 .7:-15 .84:-18 .98:38 1.06:33 1.2:34 1.4:0", "head": ".12:4 .28:-10 .42:-4 .48:-12 .62:-4 .7:-12 .84:-14 .98:-20 1.2:-19 1.4:0"},
             jaws(".26:-1.4 .43:-1.5 .48:1.1 .56:.6 .65:-1.5 .7:1.1 .82:.8 .98:-1 1.2:-.8 1.4:0"), bum(".12:7 .27:-14 .86:-12 .98:14 1.2:11 1.4:0"), near(".28:20 .48:-14 .58:16 .7:-14 .84:20 1.0:-30 1.2:-20 1.42:0"), far(".28:-14 .48:14 .58:-14 .7:14 .84:-10 1.0:-34 1.2:-26 1.42:0")))
    # Colpito: suona come una campana: la testa vola indietro e se lo porta via, poi torna e lo tira in avanti; lui la rincorre con le zampe.
    do("colpito", 0.95, x=".07:-13 .16:-21 .3:-13 .42:3 .56:-4 .75:0", y=".07:2 .16:-4 .4:-8 .56:-3 .75:0", roll=".07:-10 .17:-15 .3:-3 .42:9 .56:-3 .72:0", front=".04:0 .1:1 .2:.8 .3:0", back=".28:0 .38:.6 .46:0", lid=".03:1 .2:1 .27:.5 .38:1 .6:1 .7:0", fn_x=".22:0 .3:-12 .42:14 .6:14 .74:0", ff_x=".26:0 .34:-8 .46:16 .64:16 .78:0",
       *many({"neck": ".06:-24 .16:-36 .3:-10 .42:34 .5:24 .6:-6 .74:4 .88:0", "head": ".06:-20 .16:-30 .28:-22 .42:6 .52:-12 .62:-10 .76:3 .88:0"}, jaws(".05:-1.6 .18:-1.2 .3:.4 .43:1.1 .6:-.4 .8:0"), bum(".08:-10 .17:-14 .3:4 .43:17 .56:-4 .74:0"), near(".06:-40 .18:30 .34:-10 .46:-36 .62:14 .84:0"), far(".06:20 .18:40 .34:-14 .46:-34 .62:10 .84:0")))
    # Schiva: il corpo resta e la testa no: la ripiega sulla schiena, il colpo le passa davanti, e la rimette a posto.
    do("schiva", x=".04:2 .13:-12 .25:-15 .36:-9 .54:0", y=".05:-3 .13:-14 .28:-15 .4:-2 .52:0", kneel=".04:2 .13:-6 .28:-7 .42:3 .54:0", lid=".05:0 .1:.8 .24:.8 .3:0", *many({"neck": ".04:5 .13:-48 .27:-52 .42:9 .55:0", "head": ".04:2 .13:-14 .27:-18 .43:6 .55:0"}, jaws(".04:.3 .12:1.4 .28:1.3 .4:-.8 .54:0"),
       bum(".06:3 .14:13 .28:10 .42:-6 .54:0"), near(".13:26 .28:34 .42:-20 .55:0"), far(".13:36 .28:44 .42:-16 .55:0")))
    # Torna indietro: si stacca da terra di poco; atterrano le zampe dietro, poi quelle davanti, e per ultima la testa, che rimbalza sul collo.
    do("balza", y="0:-18 .07:4 .16:30 .22:31 .3:19 .39:-8 .46:-14 .54:-3 .64:0", x="0:12 .1:9 .3:-9 .42:-7 .62:0", roll="0:9 .1:-12 .22:-21 .34:-13 .44:6 .54:-1 .64:0", front="0:0 .05:.9 .38:.9 .44:0", back="0:0 .05:.9 .31:.9 .37:0", lid=".4:0 .46:1 .54:0", squash="0:.05 .1:-.04 .3:0 .42:.05 .52:0",
       *many({"neck": "0:20 .1:10 .22:-16 .36:-20 .46:30 .54:8 .6:14 .7:0", "head": "0:-6 .12:4 .24:-12 .38:-14 .47:8 .55:-6 .7:0"}, jaws("0:.8 .15:-.9 .38:-1.2 .47:1.2 .62:0"), {"hips": "0:9 .1:-8 .28:6 .37:-10 .47:9 .6:0"}, near("0:-20 .14:16 .36:26 .48:-32 .62:0"), far("0:-20 .14:12 .36:24 .48:-30 .62:0")))
    # Cade: non riesce piu' a tenerla su. La testa va giu', la riprende, va giu' ancora, BOOM; dondola sulle mandibole... e rotola in avanti sulla calotta, tirandosi dietro tutto il resto.
    do("cade", x=".08:-7 .2:-1 .32:-6 .5:8 .62:6 .8:2 1.0:2", y=".08:-2 .2:-9 .32:-5 .48:-27 .56:-19 .64:-22 .78:-33 .84:-30 .9:-34 1.0:-34", kneel=".08:-7 .2:9 .32:-4 .48:20 .58:23 .66:18 .78:3 1.0:3", lid=".05:1 .12:.4 .3:.5 .42:.8 .5:1 1.0:1", squash=".47:0 .5:.05 .58:0 .78:.03 .86:0",
       *many({f"{f}_x": f".2:0 .4:{0.4 * v:g} .5:{0.6 * v:g} {a}:{v} 1.0:{v}" for f, v, a in (("fn", 34, 0.62), ("ff", 40, 0.58), ("mn", -24, 0.76), ("mf", 14, 0.78), ("hn", -8, 0.82), ("hf", 12, 0.86))}, {f"{f}_y": f".48:0 .56:{v} .7:{0.8 * v:g} .8:0" for f, v in (("hn", 20), ("hf", 24))},
             {"neck": ".08:-16 .2:24 .32:2 .4:16 .49:74 .57:66 .66:58 .8:24 .87:29 .94:22 1.0:22", "head": ".08:-12 .2:4 .32:-10 .44:-48 .49:-60 .57:-58 .66:-34 .8:78 .87:65 .94:75 1.0:75", "head_largo": ".62:0 .8:-.12 1.0:-.12", "jaw_far": ".66:0 .8:28 1.0:28"}, jaws(".08:-1.3 .3:-.3 .47:-1.6 .51:.4 .6:-.7 1.0:-.8"), {"hips": ".08:-6 .2:9 .32:0 .5:22 .58:28 .66:20 .79:-9 .85:-3 .91:-8 1.0:-8", "rump_x": ".5:4 .66:4 .8:0"},
             near(".08:-20 .22:14 .36:-6 .5:-50 .62:24 .74:-40 .84:120 .93:92 1.0:100"), far(".08:10 .22:-10 .36:4 .5:-60 .62:24 .74:-30 .84:-70 .93:-56 1.0:-60")))
    # Si rialza: prima il corpo, con la testa ancora per terra come un sasso; poi tira, non viene; tira ancora, e il testone sale, passa di la' e torna in piombo.
    do("si_rialza", 1.35, x="0:2 .3:2 .5:7 .62:-3 .7:4 .86:-9 1.0:1 1.15:0", y="0:-34 .16:-34 .34:-22 .41:-6 .5:-10 .6:-8 .68:-13 .86:3 .98:-3 1.1:0", kneel="0:3 .16:3 .36:15 .5:20 .6:12 .68:17 .86:-8 1.0:2 1.12:0", lid="0:1 .14:1 .24:.4 .52:.4 .58:1 .66:.5 .74:1 .84:0 1.08:0 1.12:1 1.2:0",
       *many({f"{f}_x": f"0:{v} {a}:{v} {a + 0.12:.2f}:0" for f, v, a in (("fn", 34, 0.42), ("ff", 40, 0.5), ("mn", -24, 0.24), ("mf", 14, 0.28), ("hn", -8, 0.12), ("hf", 12, 0.16))}, {f"{f}_y": f"{a}:0 {a + 0.06:.2f}:9 {a + 0.12:.2f}:0" for f, a in (("fn", 0.42), ("ff", 0.5), ("mn", 0.24), ("mf", 0.28), ("hn", 0.12), ("hf", 0.16))},
             {"neck": "0:22 .14:22 .22:19 .3:26 .5:72 .59:54 .68:68 .86:-15 .98:7 1.1:-3 1.22:0", "head": "0:75 .14:75 .22:70 .32:74 .5:-62 .59:-58 .68:-60 .84:-22 .96:-4 1.1:3 1.22:0", "head_largo": "0:-.12 .3:-.12 .48:0", "jaw_far": "0:28 .3:28 .42:0"}, jaws("0:-.8 .4:-.8 .6:.9 .68:.4 .82:.8 .92:-.9 1.02:1 1.16:0"), {"hips": "0:-8 .14:-8 .3:12 .5:20 .62:4 .69:13 .86:-11 1.0:6 1.14:0"},
             near("0:100 .14:100 .22:80 .32:110 .46:-30 .62:-14 .7:-26 .87:-34 1.02:14 1.2:0"), far("0:-60 .14:-60 .22:-54 .32:-60 .46:10 .62:6 .7:26 .87:24 1.02:-12 1.2:0")))
    # Stanco: la testa vince. Scende un poco alla volta fino a posarsi sulle mandibole; dorme in piedi; si accorge, uno strappo, e ricomincia.
    do("stanco", 4.0, loop=True, y="0:-7 1.2:-12 2.1:-19 3.0:-20 3.25:-7 3.5:-9 4.0:-7", x="0:0 2.1:4 3.0:4 3.3:-5 3.6:0 4.0:0", kneel="0:4 1.2:8 2.1:15 3.0:16 3.25:-3 3.55:3 4.0:4", lid="0:.45 1.2:.7 1.9:.9 2.2:1 2.95:1 3.1:.2 3.4:.2 4.0:.45",
       *many({"neck": "0:12 .8:20 .95:16 1.5:30 1.65:26 2.1:46 3.0:48 3.25:-3 3.5:9 4.0:12", "head": "0:2 1.5:-8 2.1:-30 3.0:-31 3.25:-10 3.5:0 4.0:2"}, jaws("0:-.4 2.0:-.8 2.15:-.3 3.0:-.4 3.2:.7 3.5:0 4.0:-.4"), {"hips": ["0:-9 2.1:-14 3.0:-14 3.3:3 3.6:-7 4.0:-9", wave(2.0, 0.0, 4)]}, near("0:-20 1.5:-30 2.2:-46 3.0:-48 3.3:16 3.6:-16 4.0:-20"), far("0:20 1.5:30 2.2:44 3.0:46 3.3:-6 3.6:16 4.0:20")))
    # Impaurito: anche un soldato. Abbassa il portone e ci si rannicchia dietro, tutto dietro la sua testa; ogni tanto la tira su di un dito e guarda.
    shake = lambda v, late=0.0: lambda p: v * np.sin(TAU * 20 * np.asarray(p) + late)
    do("teme", 1.6, loop=True, x=lambda p: 7.0 + 0.9 * np.sin(TAU * 20 * p + 1), y=lambda p: -21.0 + 0.7 * np.sin(TAU * 20 * p), kneel="0:7 .8:7 .92:3 1.2:3 1.32:8 1.6:7", lid="0:1 .84:1 .93:.1 1.2:.1 1.28:1 1.6:1", fn_x=8.0, ff_x=10.0, mn_x=9.0, hn_x=15.0, hf_x=12.0,
       *many({"neck": ["0:36 .8:36 .92:20 1.2:20 1.32:38 1.6:36", shake(0.7)], "head": "0:-10 .8:-10 .92:-14 1.2:-14 1.32:-10 1.6:-10"}, jaws(1.4), {"hips": [-17.0, shake(1.4, 2.0)]}, near([-30.0, shake(2.0)]), far([-36.0, shake(2.0)])))
    # Pronto: alto sulle zampe davanti, la tagliola aperta che trema, e il testone che dondola lento da una parte all'altra: vieni, vieni.
    do("pronto", 1.6, loop=True, kneel=wave(2.0, 0.1, 1, -8.0), y=wave(1.6, 0.3, 2, -2.0), x=wave(4.0, 0.2, 1, -3.0), front=0.45, lid=0.2, fn_x=9.0, ff_x=12.0, mn_x=3.0, *many({"neck": wave(7.0, 0.0, 1, 7.0), "head": wave(6.0, 0.12, 1, -9.0)}, jaws([-1.5, lambda p: 0.1 * np.sin(TAU * 16 * p)]), {"hips": wave(4.0, 0.1, 2, -7.0)},
       near(wave(8.0, 0.2, 1, 12.0)), far(wave(8.0, 0.25, 1, -16.0))))
    # Contento: due testate all'aria, tac, tac, e la pancia che batte per terra in risposta. Per lui e' gia' tanto.
    do("esulta", y=".07:-8 .16:1 .28:-8 .38:1 .5:-4 .62:0", kneel=".07:6 .17:-14 .28:6 .39:-16 .5:3 .62:0", x=".07:3 .17:-6 .28:3 .39:-7 .52:0", front=".08:0 .15:.9 .2:.9 .27:0 .3:0 .37:.9 .42:.9 .48:0", lid=".08:0 .13:1 .48:1 .56:0",
       *many({"neck": ".07:17 .17:-22 .28:17 .39:-25 .5:8 .63:0", "head": ".07:2 .18:-15 .28:2 .4:-17 .51:3 .63:0"}, jaws(".07:-1.1 .17:-1.3 .2:1 .29:-1 .39:-1.3 .42:1 .52:0"), {"hips": ".07:13 .18:-17 .28:13 .4:-19 .52:5 .63:0"}, near(".09:-16 .2:24 .3:-16 .42:26 .53:-8 .65:0"), far(".09:-14 .2:18 .3:-14 .42:18 .53:-6 .65:0")))
    # Vinto: si inchina fino a terra, poi si drizza in tutta la sua altezza e resta li', monumento, con la tagliola aperta al cielo; SNAP, e giu' di peso.
    do("trionfa", kneel=".16:14 .22:14 .4:-33 .5:-30 .76:-32 .88:8 .97:-2 1.07:0", x=".16:5 .4:-15 .76:-16 .88:5 1.02:0", y=".16:-15 .22:-15 .4:3 .5:1 .76:3 .88:-11 .97:1 1.06:0", front=".24:0 .34:1 .78:1 .86:0", lid=".12:0 .17:1 .24:1 .3:0 .64:0 .69:1 .8:1 .9:0", fn_x=".28:0 .42:20 .76:22 .88:0", ff_x=".28:0 .42:26 .76:28 .88:0", fn_g=".28:0 .42:-26 .76:-26 .87:0", ff_g=".28:0 .42:-26 .76:-26 .87:0", mn_x=".28:0 .42:8 .76:8 .88:0",
       *many({"neck": ".16:42 .22:42 .4:-18 .5:-12 .66:-15 .7:-22 .78:-16 .88:26 .97:-5 1.08:0", "head": ".16:-28 .22:-28 .4:-18 .5:-10 .66:-14 .7:-22 .78:-14 .88:-6 .98:4 1.08:0"}, jaws(".14:1 .24:1 .42:-1.9 .655:-2.1 .695:1.3 .8:1 .9:-.6 1.05:0"), bum(".16:15 .4:-17 .52:-13 .76:-16 .89:15 .99:-5 1.08:0"), near(".16:-24 .4:26 .56:12 .7:34 .9:-30 1.05:0"), far(".16:-26 .4:-10 .56:-24 .7:12 .9:-28 1.05:0")))
    # Sussulta: la tagliola scatta da sola, TAC, e il contraccolpo lo fa rinculare di un passo; guarda in su, poi rimette giu' il testone.
    do("sussulta", x=".05:3 .11:-13 .24:-14 .4:-6 .57:0", y=".04:-4 .1:7 .18:-3 .3:0", roll=".04:3 .11:-8 .2:-4 .34:0", front=".04:0 .08:.8 .14:.8 .19:0", lid=".05:0 .08:1 .14:0 .34:0 .38:1 .43:0", fn_x=".06:0 .12:-4 .24:-4 .36:0", *many({"neck": ".04:4 .11:-19 .26:-15 .42:7 .57:0", "head": ".04:2 .11:-16 .28:-18 .42:2 .57:0"}, jaws(".03:-.6 .07:1.5 .2:1.3 .32:-.5 .5:0"),
       bum(".04:3 .11:-12 .2:7 .34:0"), near(".05:-6 .12:36 .22:24 .32:34 .46:-6 .58:0"), far(".05:6 .12:-46 .22:-34 .32:-44 .46:6 .58:0")))
    roots = {foot: tuple(r.joints[foot]) for foot in r.feet}
    leash({title: clip for title, clip in made.items() if title not in ("cammina", "incede", "corre", "galoppa", "cade", "si_rialza", "fermo")}, roots, 15.0, pivot=tuple(r.pivot))
    for title, clip in made.items():
        floor = 3.0 if title in ("cade", "si_rialza") else 1.0      # la calotta che rotola ha il bordo piu' largo dei punti contati
        reach(shell, droop(shell, clear(shell, touch(shell, clip, hull, floor=floor), blades), FEELERS, room=3.0 + floor), r.legs)
    return made
