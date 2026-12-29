"""Formica corazzata, stadio 2: l'operaia che non si ferma mai. Tutto quello che fa e' un lavoro: sega, scava, spinge, solleva, scarica.
Non salta e non rotola: ha sei zampe ben piantate e una corazza rigida, e si muove a scatti precisi, un pezzo alla volta, come una
macchina (posizione, fermo, posizione). Le mandibole sono i suoi attrezzi: sega quando scorrono, pala quando stanno basse, pinza quando
portano. Colpita non si ribalta: si schianta piatta e si rialza prima davanti e poi dietro. Se cade, crolla sul lavoro a zampe larghe."""

import numpy as np

from rig_ant import clear, droop, many, reach, say, touch, trot
from rig_bug import leash
from rig_four import TAU, book, follow, gait, layers
from rig_moves import wave

JAWS = {"jaw_near": -11.0, "jaw_far": 10.0}      # 1 = chiuse, -1 = spalancate
SAW = {"jaw_near_x": 9.0, "jaw_far_x": -9.0, "jaw_near": 2.0, "jaw_far": 2.0}     # le due lame scorrono una contro l'altra
NEAR = {"ear_near": 0.6, "ear_near2": 0.6}       # gradi: + = in avanti, davanti alla faccia
FAR = {"ear_far": 0.6, "ear_far2": 0.6}          # gradi: + = in avanti e giu'
BUM = {"hips": 1.0, "rump_x": 0.3, "hn_x": 0.24, "hf_x": 0.24}
SIX = (0.0, 0.5, 0.08, 0.58, 0.54, 0.04)         # quando si posa ogni zampa: fn, ff, hn, hf, mn, mf
FEELERS = (("ear_near", "ear_near2"), ("ear_far", "ear_far2"))


def ticks(p, many_times, hold=0.55):
    """Va da 0 a 1 a scatti: sta ferma per la parte hold di ogni tempo, poi passa svelta a quello dopo."""
    at = (np.asarray(p) % 1.0) * many_times
    part = np.clip((at % 1.0 - hold) / (1 - hold), 0, 1)
    return (np.floor(at) + part * part * (3 - 2 * part)) / many_times


def clips(r, shell, hull):
    made, write = book(r)
    do = lambda title, *parts, **how: say(write, title, *parts, **how)
    jaws, saw = (lambda how: follow(JAWS, how, 0.0)), (lambda how: follow(SAW, how, 0.0))
    near, far = (lambda how: follow(NEAR, how, 0.03)), (lambda how: follow(FAR, how, 0.03))
    both = lambda how: layers(near(how), far(how))
    bum = lambda how: follow(BUM, how, 0.0)
    wag = lambda how: follow({"hips": 1.0, "rump_x": 0.08}, how, 0.0)     # mentre cammina i piedi vanno per conto loro
    beat = lambda p, late=0.0: np.sin(2 * TAU * (np.asarray(p) - late))
    # Fermo: affila le lame una contro l'altra, si ferma, controlla con le antenne a scatti (destra, sinistra, avanti) e ricomincia.
    do("fermo", 4.4, loop=True, head="0:0 .3:4 1.5:4 1.75:-3 2.5:-3 2.65:3 3.2:3 3.35:-1 4.0:0", nod="0:0 .3:2 1.5:2 1.8:0", y="0:0 .3:-2 1.5:-2 1.8:.5 3.2:.5 3.5:-1 4.4:0", lid=".2:0 .35:.35 1.5:.35 1.6:1 1.68:0 2.9:0 2.96:1 3.04:0 3.9:0 3.96:1 4.04:0", hips=wave(1.4, 0.0, 2),
       *many(jaws(".1:0 .3:.75 1.5:.75 1.7:-.5 3.3:-.5 3.42:.9 3.55:-.3 3.67:.9 3.9:0"), saw(".3:0 .5:1 .72:-1 .94:1 1.16:-1 1.38:1 1.55:0"),
             near("0:0 1.6:0 1.75:44 2.05:44 2.15:-16 2.5:-16 2.6:58 3.1:58 3.3:0"), far("0:0 1.6:0 1.75:-26 2.05:-26 2.15:24 2.5:24 2.6:-14 3.1:-14 3.3:0")))
    # Cammina: marcia a scatti, tre zampe e tre zampe, e a ogni scatto si ferma un attimo. La testa resta in piano, come se portasse un peso.
    made["cammina"] = gait(r, 0.62, SIX, 0.6, 24.0, (11.0, 10.0), curl=(8.0, 8.0), y=lambda p: 1.0 + 1.8 * beat(p, 0.1), roll=lambda p: -1.5 + 3.0 * np.where(p < 0.5, ticks(2 * p, 1), 1 - ticks(2 * p - 1, 1)), head=lambda p: -4.0 - 3.0 * np.where(p < 0.5, ticks(2 * p, 1), 1 - ticks(2 * p - 1, 1)),
                           **layers(wag(wave(2.5, 0.2, 2)), jaws(0.55), near(lambda p: 10.0 + 9.0 * beat(p, 0.22)), far(lambda p: -4.0 + 9.0 * beat(p, 0.26))))
    # Corre: bassa e tesa come un carrello, le mandibole a cuneo davanti, le antenne piegate indietro.
    made["corre"] = gait(r, 0.34, SIX, 0.46, 34.0, (13.0, 12.0), curl=(14.0, 14.0), kneel=2.0, y=lambda p: -1.5 + 2.4 * beat(p, 0.12), head=wave(2.0, 0.3, 2, 3.0), reach=5.0, **layers(wag(wave(3.0, 0.3, 2, 3.0)), jaws(0.8), near(wave(5.0, 0.4, 2, -40.0)), far(wave(5.0, 0.45, 2, -44.0))))
    # Galoppa: la stessa macchina al massimo: il muso solca, la corazza sbatte, le lame scattano a ogni passo.
    made["galoppa"] = gait(r, 0.24, SIX, 0.21, 34.0, (15.0, 13.0), curl=(18.0, 18.0), kneel=3.0, y=lambda p: 1.0 + 3.6 * beat(p, 0.12), roll=wave(1.6, 0.05, 2), head=wave(3.0, 0.3, 2, 5.0), reach=8.0, **layers(wag(wave(5.0, 0.35, 2, 6.0)), jaws(wave(0.3, 0.2, 2, 0.5)), near(wave(6.0, 0.4, 2, -54.0)), far(wave(6.0, 0.45, 2, -60.0))))
    # Morde: apre, entra, stringe. E poi SEGA: avanti, indietro, avanti, indietro con tutto il corpo, finche' il pezzo si stacca e lo butta via di lato.
    do("morde", x=".12:-4 .3:-14 .36:-14 .46:22 .53:6 .6:23 .67:7 .74:24 .84:2 1.05:0", y=".3:-6 .46:-3 .74:-4 .83:3 .95:-1 1.05:0", kneel=".3:-4 .46:4 .74:4 .84:-6 1.0:0", head=".12:4 .3:-13 .4:-10 .46:8 .53:4 .6:9 .67:4 .74:10 .83:-24 .9:-15 1.05:0", reach=".3:-4 .46:9 .74:9 .84:0", lid=".4:0 .45:.5 .74:.5 .8:1 .86:0",
       *many(jaws(".1:0 .3:-1.5 .42:-1.6 .465:.9 .74:.9 .8:1 .86:-1.2 .96:.5 1.08:0"), saw(".46:0 .53:1.1 .6:-1.1 .67:1.1 .74:-1.1 .82:0"), bum(".3:7 .46:-6 .53:3 .6:-6 .67:3 .74:-7 .86:9 1.0:0"), near(".3:20 .46:-50 .74:-40 .85:26 1.05:0"), far(".3:-20 .46:-46 .74:-40 .85:22 1.05:0")))
    # Piomba: non salta, CARICA: abbassa le pale, corre rasoterra come una ruspa, si infila sotto e SOLLEVA con tutta la schiena.
    do("piomba", x=".16:-6 .3:-14 .44:6 .68:14 .8:6 1.0:8 1.3:0", y=".3:-8 .5:-7 .66:-9 .76:5 .9:4 1.02:-4 1.12:0", kneel=".3:2 .5:7 .66:9 .74:-26 .9:-24 1.0:5 1.15:0", head=".16:4 .3:6 .5:8 .66:9 .75:-27 .84:-20 .92:-24 1.02:14 1.18:0", reach=".3:-3 .5:8 .68:8 .9:0", front=".68:0 .74:1 .9:1 .98:0", lid=".6:0 .68:.7 .8:1 .92:.5 1.02:1 1.12:0",
       fn_g=".7:0 .76:-24 .9:-24 1.0:0", *many(trot(0.3, 0.68, 0.07, 10, 9), jaws(".3:-.9 .62:-.9 .7:1 .9:1 1.0:-.4 1.15:0"), bum(".3:-3 .5:6 .66:9 .76:-13 .92:-11 1.04:9 1.18:0"), both(".3:-30 .5:-56 .66:-56 .8:30 .92:10 1.04:-24 1.2:0")))
    # Soffia: lancia un masso. Lo pinza da terra, se lo carica dietro la testa... e lo scaglia, mandibole che si aprono di colpo.
    do("soffia", kneel=".08:8 .12:9 .23:-27 .27:-28 .36:9 .44:4 .5:6 .75:0", x=".1:5 .24:-13 .28:-14 .34:12 .5:7 .8:0", y=".1:-6 .24:0 .34:-5 .5:-3 .8:0", head=".1:11 .23:-32 .27:-34 .37:13 .44:7 .53:10 .77:0", front=".13:0 .2:1 .29:1 .34:0", lid=".16:0 .22:.8 .3:.6 .34:0 .55:0 .6:1 .68:0", fn_x=".14:0 .24:6 .34:9 .7:0", ff_x=".14:0 .24:9 .34:11 .7:0",
       *many(jaws(".04:-1 .11:1 .28:1 .36:-1.5 .5:-1.3 .75:0"), bum(".1:8 .26:-15 .34:12 .44:4 .52:7 .8:0"), both(".1:-20 .22:32 .28:34 .4:-42 .52:-20 .62:-30 .9:0")))
    # Posa: scava una trincea e alza il muro: una palata di qua, una di la', poi pianta le lame e SPINGE il mucchio. Fa un passo indietro a guardare.
    do("posa", kneel=".08:9 .13:1 .18:9 .26:-4 .34:15 .5:13 .62:-13 .78:-9 .95:0", x=".08:-3 .14:-8 .2:-3 .27:-14 .34:24 .5:21 .64:-14 .8:-9 1.0:0", y=".08:-8 .13:-2 .18:-8 .26:0 .34:-9 .5:-8 .64:1 .8:0", head=".08:11 .13:0 .18:10 .27:-14 .34:6 .5:6 .62:-19 .72:-10 .84:-13 1.0:0", reach=".26:-6 .34:12 .5:12 .62:0", lid=".28:0 .34:.8 .48:.8 .56:0 .72:0 .76:1 .82:0", front=".56:0 .62:.8 .76:.8 .84:0",
       *many(jaws(".28:0 .34:.7 .5:.7 .62:-.6 .8:0"), {"jaw_near": ".02:0 .07:12 .16:-26 .24:0 .34:4 .5:4 .6:0", "jaw_far": ".08:0 .16:12 .25:-28 .33:-3 .5:-3 .6:0"}, bum(".08:12 .13:4 .18:12 .26:-6 .34:20 .5:17 .62:-9 .85:0"), both(".08:-20 .15:12 .22:-12 .35:-48 .5:-40 .64:36 .84:24 1.05:0")))
    # Chiama: la corazza che raschia. Muso basso, alza la pancia di pietra e la fa vibrare contro la schiena, forte, piano, forte; le antenne girano.
    do("chiama", kneel=".12:-3 .28:6 .86:6 1.05:0", y=".28:-3 .86:-3 1.05:0", x=".28:4 .86:4 1.0:0", head=".12:-8 .28:6 .5:2 .66:8 .86:5 .98:-6 1.15:0", lid=".22:0 .3:1 .8:1 .88:0", *many({"hips": [".1:-6 .28:22 .86:22 1.0:-5 1.12:0", ".28~.5:0:8:.034", ".6~.86:0:9:.034"], "rump_x": ".1:-2 .28:7 .86:7 1.0:-1 1.12:0", "hn_x": ".28:5 .86:5 1.05:0", "hf_x": ".28:5 .86:5 1.05:0"},
       jaws(".2:0 .28:.8 .48:.8 .54:-1 .6:.8 .84:.8 .9:-1 1.05:0"), near(".28:50 .4:-20 .52:54 .64:-20 .76:54 .88:-20 1.05:0"), far(".28:-26 .4:30 .52:-28 .64:30 .76:-28 .88:26 1.05:0")))
    # Incita: oh... ISSA! Si carica un peso immaginario, lo tira su con tutte e sei le zampe, e batte le zampe tre a tre: al lavoro!
    do("incita", y=".2:-13 .26:-12 .37:7 .47:7 .55:-13 .62:-12 .73:7 .9:7 .97:-7 1.04:2 1.12:-6 1.19:2 1.27:-5 1.36:0", x=".2:5 .37:-4 .55:5 .73:-6 1.0:0", kneel=".2:6 .37:-13 .47:-12 .55:7 .73:-24 .9:-22 .97:5 1.04:-8 1.12:4 1.19:8 1.27:-2 1.38:0", head=".2:9 .37:-18 .47:-16 .55:10 .73:-26 .82:-20 .9:-24 .97:12 1.04:-12 1.12:9 1.19:-6 1.27:7 1.38:0", squash=".2:.05 .36:-.04 .55:.05 .72:-.04 .97:.05 1.05:0", front=".28:0 .36:.7 .48:.7 .54:0 .64:0 .72:1 .91:1 .96:0", lid=".28:0 .34:1 .46:1 .5:0 .64:0 .7:1 .88:1 .94:0",
       *many({f"{f}_y": ".97:0 1.05:17 1.12:0" for f in ("fn", "mf", "hn")}, {f"{f}_y": "1.12:0 1.2:17 1.27:0" for f in ("ff", "mn", "hf")}, {f"{f}_x": f".3:0 .38:{v} .9:{v} 1.0:0" for f, v in (("hn", 5), ("hf", 5))},
             jaws(".2:.9 .37:.9 .47:.2 .55:.9 .89:.9 1.0:-.9 1.12:.8 1.21:-.6 1.3:.8 1.44:0"), bum(".2:9 .37:-11 .55:9 .73:-13 .97:8 1.05:-4 1.12:6 1.2:-4 1.28:5 1.42:0"), both(".2:30 .37:-34 .55:30 .73:-40 .9:-30 1.0:14 1.08:-14 1.16:12 1.22:-14 1.3:10 1.44:0")))
    # Colpita: la botta la schianta piatta, le zampe scivolano larghe, la corazza sbatte. Si rialza un pezzo alla volta: davanti, poi dietro.
    do("colpito", 0.95, y=".04:3 .12:-23 .19:-19 .26:-22 .4:-22 .52:-13 .6:-13 .72:1 .8:0", x=".04:-8 .12:-18 .4:-17 .66:-6 .85:0", kneel=".12:5 .4:5 .52:-9 .6:-9 .73:2 .82:0", squash=".04:-.03 .12:.07 .2:0 .4:0", head=".04:-18 .12:12 .2:3 .27:9 .4:9 .52:-12 .62:-8 .74:4 .85:0", lid=".03:1 .3:1 .38:.5 .46:1 .56:0 .76:0 .8:1 .86:0",
       *many({f"{f}_x": f".05:0 .13:{v} {a}:{v} {a + 0.09:.2f}:0" for f, v, a in (("fn", 24, 0.42), ("ff", 24, 0.46), ("mn", -9, 0.52), ("mf", 9, 0.52), ("hn", -20, 0.6), ("hf", -16, 0.64))}, {f"{f}_y": f"{a}:0 {a + 0.045:.3f}:9 {a + 0.09:.2f}:0" for f, a in (("fn", 0.42), ("ff", 0.46), ("hn", 0.6), ("hf", 0.64))},
       jaws(".03:0 .11:-1.7 .4:-1.4 .54:.5 .7:0"), {"hips": ".04:-8 .12:-9 .19:7 .26:-4 .33:0 .52:-7 .6:-8 .72:4 .84:0"}, both(".04:-24 .12:44 .22:16 .4:30 .54:-24 .7:12 .86:0")))
    # Schiva: marcia indietro. Nasconde il muso e alza la corazza davanti a se' come uno scudo, mentre le zampe la portano via.
    do("schiva", x=".04:2 .13:-15 .24:-27 .36:-25 .54:0", y=".05:-4 .13:-9 .3:-9 .42:1 .52:0", kneel=".04:3 .13:8 .3:8 .42:-2 .52:0", head=".04:6 .13:17 .3:16 .42:-7 .53:0", reach=".13:-9 .3:-9 .42:0", lid=".04:0 .1:1 .2:1 .26:.4 .34:.4 .42:0", *many(trot(0.03, 0.4, 0.065, 11, 9), bum(".05:4 .13:17 .3:15 .42:-4 .52:0"), jaws(".05:0 .12:1 .32:1 .4:-.7 .52:0"), both(".04:0 .13:-58 .3:-60 .42:16 .54:0")))
    # Torna indietro: una spinta secca di tutte e sei le zampe, atterra su tre, poi sulle altre tre, e chiude le lame: posto ripreso.
    do("balza", y="0:-11 .07:8 .17:22 .27:18 .38:-9 .46:-1 .52:-5 .6:0", x="0:9 .1:4 .3:-5 .42:-3 .6:0", roll="0:8 .1:-9 .2:-5 .3:7 .38:4 .46:-3 .56:0", head="0:9 .1:12 .2:-10 .3:-14 .38:12 .47:-9 .56:3 .66:0", front="0:0 .05:.9 .34:.9 .4:0", back="0:0 .05:.9 .34:.9 .4:0", squash="0:.05 .1:-.05 .3:0 .39:.07 .48:0", lid=".34:0 .38:1 .46:0",
       *many({f"{f}_y": ".06:0 .16:8 .3:4 .36:0" for f in ("fn", "mf", "hn")}, {f"{f}_y": ".06:0 .16:-4 .28:9 .38:13 .46:0" for f in ("ff", "mn", "hf")}, {f"{f}_x": f".06:0 .17:{v} .3:{v} .4:0" for f, v in (("fn", -9), ("ff", -7), ("hn", 9), ("hf", 6))},
             jaws("0:.8 .1:-1.2 .36:-1.4 .46:1.1 .58:0"), {"hips": "0:-8 .1:13 .2:4 .3:-10 .4:12 .5:-4 .62:0"}, both("0:-34 .12:38 .28:-26 .41:36 .54:-12 .66:0")))
    # Cade: le zampe davanti cedono, le lame si piantano per terra e lei prova ancora a tirarsi su. Poi cedono anche quelle dietro e crolla a zampe larghe.
    do("cade", y=".08:-6 .2:-14 .34:-8 .42:-10 .6:-30 .67:-27 .75:-30 1.0:-30", x=".08:-6 .2:-2 .34:-6 .6:4 1.0:4", kneel=".08:-5 .2:13 .34:4 .42:7 .6:4 1.0:4", head=".08:-14 .2:14 .34:-9 .44:4 .6:15 .68:9 .76:14 1.0:14", nod=".6:0 .7:3 1.0:3", lid=".05:1 .14:.4 .34:.5 .44:.8 .56:1 1.0:1", squash=".6:.05 .7:0 1.0:0",
       *many({f"{f}_x": f".1:0 {a}:{0.4 * v:g} {a + 0.08:.2f}:{0.5 * v:g} .52:{0.6 * v:g} .62:{v} 1.0:{v}" for f, v, a in (("fn", 30, 0.18), ("ff", 34, 0.14), ("mn", -14, 0.3), ("mf", 10, 0.3), ("hn", -24, 0.4), ("hf", -26, 0.36))}, {f"{f}_g": f".5:0 .66:{v} 1.0:{v}" for f, v in (("fn", 30), ("ff", 30), ("hn", -30), ("hf", -30))},
       jaws(".08:-1.2 .2:-.6 .34:.8 .5:.2 .62:-1.3 1.0:-1.1"), {"hips": ".08:5 .2:13 .34:6 .44:13 .6:-6 .67:3 .75:-3 1.0:-3", "rump_x": ".2:3 .44:3 .6:0"}, near(".08:-20 .22:40 .36:-6 .6:80 .72:118 1.0:120"), far(".08:-20 .22:30 .36:-14 .6:50 .74:66 1.0:64")))
    # Si rialza: prima le antenne sentono, poi pianta le lame e fa leva davanti, poi alza dietro, e si scrolla la polvere dalla corazza.
    do("si_rialza", 1.35, y="0:-30 .12:-29 .22:-26 .34:-26 .5:-17 .62:-17 .78:2 .88:-1 .96:0", x="0:4 .34:2 .5:-4 .8:0", kneel="0:4 .3:4 .5:-10 .64:-9 .8:3 .92:0", head="0:14 .22:14 .34:19 .5:-9 .64:-5 .8:7 .9:0", nod="0:3 .3:3 .45:0", lid="0:1 .16:1 .24:.4 .34:.4 .4:1 .5:0 .96:0 1.0:1 1.16:1 1.22:0", roll=[".9:0", ".95~1.2:0:4:.062"],
       *many({f"{f}_x": f"0:{v} {a}:{v} {a + 0.11:.2f}:0" for f, v, a in (("fn", 30, 0.34), ("ff", 34, 0.42), ("mn", -14, 0.56), ("mf", 10, 0.56), ("hn", -24, 0.62), ("hf", -26, 0.7))}, {f"{f}_y": f"{a}:0 {a + 0.055:.3f}:8 {a + 0.11:.2f}:0" for f, a in (("fn", 0.34), ("ff", 0.42), ("hn", 0.62), ("hf", 0.7))}, {f"{f}_g": f"0:{v} .3:{v} .5:0" for f, v in (("fn", 30), ("ff", 30), ("hn", -30), ("hf", -30))},
       jaws("0:-1.1 .3:-1.1 .38:.6 .6:.3 .8:0 1.2:0 1.24:.9 1.33:0"), {"hips": ["0:-3 .3:-3 .5:-9 .64:-10 .8:6 .92:0", ".97~1.22:0:7:.062"]}, near("0:120 .12:120 .2:60 .28:76 .46:-20 .7:20 .9:0 1.22:0"), far("0:64 .1:64 .17:20 .25:44 .46:-24 .7:16 .9:0 1.22:0")))
    # Stanca: le ginocchia tremano. Cala, si puntella, si ritira su a scatti di un dito... e cede di nuovo. Le lame strisciano per terra.
    do("stanco", 3.4, loop=True, y="0:-6 .7:-13 .85:-9 1.3:-16 1.45:-12 1.9:-19 2.5:-19 2.75:-11 2.9:-12 3.1:-6 3.4:-6", x="0:0 1.9:5 2.5:5 3.1:0 3.4:0", kneel="0:3 1.3:6 1.9:8 2.5:8 2.8:0 3.1:2 3.4:3", head="0:8 .7:12 .85:8 1.3:13 1.45:9 1.9:16 2.5:15 2.75:0 2.95:5 3.4:8", lid="0:.5 .8:.7 1.8:.9 2.0:1 2.4:1 2.6:.4 3.4:.5",
       *many(jaws("0:-.5 1.9:-.9 2.5:-.9 2.8:-.2 3.4:-.5"), {"hips": ["0:-4 1.3:-7 1.9:-9 2.5:-9 2.8:2 3.1:-3 3.4:-4", wave(1.0, 0.0, 5)]}, near("0:36 .7:48 .85:40 1.3:56 1.9:70 2.5:72 2.8:30 3.1:34 3.4:36"), far("0:24 .7:34 1.3:40 1.9:50 2.5:50 2.8:14 3.1:22 3.4:24")))
    # Impaurita: si rincantuccia nella corazza e tira su le lame incrociate davanti alla faccia, come uno steccato; ogni tanto le apre e guarda.
    shake = lambda v: lambda p: v * np.sin(TAU * 20 * np.asarray(p))
    do("teme", 1.6, loop=True, x=lambda p: -13.0 + 0.9 * np.sin(TAU * 20 * p + 1), y=lambda p: -9.0 + 0.7 * np.sin(TAU * 20 * p), kneel=-4.0, reach=-8.0, head="0:-4 .7:-4 .82:-9 1.15:-8 1.27:-3 1.6:-4", lid="0:1 .74:1 .8:.15 1.16:.15 1.24:1 1.6:1", hips=-9.0,
       fn_x=-9.0, ff_x=-6.0, mn_x=2.0, hn_x=10.0, hf_x=8.0, jaw_near=["0:-34 .7:-34 .82:-6 1.15:-6 1.27:-35 1.6:-34", shake(1.0)], jaw_far=["0:-24 .7:-24 .82:-44 1.15:-44 1.27:-23 1.6:-24", shake(1.0)], jaw_near_x=-6.0, jaw_far_x=-8.0, *many(near([-46.0, shake(2.0)]), far([-50.0, shake(2.0)])))
    # Pronta: dondola avanti e indietro come un motore acceso, le lame scorrono una sull'altra, la zampa davanti raspa.
    do("pronto", 1.2, loop=True, x=lambda p: 3.0 + 5.0 * np.sin(TAU * p), y=lambda p: -6.0 + 1.6 * np.sin(2 * TAU * p), kneel=wave(2.0, 0.25, 1, 4.0), head=wave(3.0, 0.3, 1, -2.0), reach=wave(2.0, 0.1, 1, 3.0), lid=0.3, fn_x="0:0 .2:12 .45:-6 .6:-6 .8:12 1.05:-6 1.2:0", fn_y="0:0 .1:8 .22:1 .45:0 .6:0 .7:8 .82:1 1.05:0 1.2:0",
       *many(jaws(0.7), saw(lambda p: np.sin(2 * TAU * p)), bum(wave(4.0, 0.2, 1, 6.0)), near(wave(7.0, 0.1, 2, 40.0)), far(wave(7.0, 0.2, 2, 6.0))))
    # Contenta: batte il tempo con le zampe, tre e tre, e la testa va di qua e di la' come un martelletto.
    do("esulta", y=".06:-5 .14:3 .2:-5 .28:3 .34:-5 .42:3 .5:-3 .6:0", kneel=".06:4 .14:-19 .2:6 .28:9 .34:3 .42:-19 .5:4 .6:0", x=".14:-5 .28:5 .42:-5 .56:0", head=".06:8 .14:-20 .2:12 .28:5 .34:12 .42:-22 .5:9 .6:0", front=".07:0 .13:1 .16:1 .2:0 .35:0 .41:1 .44:1 .48:0", lid=".08:0 .12:1 .46:1 .54:0",
       *many({f"{f}_y": ".06:0 .13:12 .2:0 .34:0 .41:12 .48:0" for f in ("fn", "mf")}, {f"{f}_y": ".2:0 .27:18 .34:0" for f in ("mn", "hf", "hn")},
             jaws(".06:.6 .13:-.9 .2:.7 .27:-.8 .34:.7 .41:-.9 .49:.7 .61:0"), bum(".07:8 .14:-9 .2:4 .28:23 .34:2 .42:-9 .5:6 .62:0"), near(".14:22 .22:-12 .29:22 .36:-12 .43:22 .53:-6 .65:0"), far(".14:-20 .22:14 .29:-20 .36:14 .43:-20 .53:6 .65:0")))
    # Vinto: solleva il bottino sopra la testa, tenendolo stretto fra le lame, lo mostra di qua e di la', e lo posa con un tonfo.
    do("trionfa", kneel=".1:8 .16:8 .32:-30 .42:-27 .78:-29 .88:9 .98:-1 1.06:0", x=".1:4 .32:-9 .48:-13 .62:-6 .76:-12 .88:3 1.02:0", y=".12:-8 .32:3 .78:3 .88:-9 .96:1 1.04:0", head=".12:10 .32:-33 .42:-25 .5:-34 .6:-24 .69:-35 .78:-27 .88:13 .98:-6 1.07:0", front=".18:0 .28:1 .8:1 .86:0", lid=".2:0 .28:1 .72:1 .8:0 .86:.8 .96:0", squash=".12:.04 .32:-.05 .78:-.03 .89:.07 1.0:0",
       fn_x=".22:0 .32:9 .5:2 .62:10 .78:3 .88:0", ff_x=".22:0 .32:3 .5:11 .62:2 .78:9 .88:0", *many(jaws(".05:-1 .13:1.1 .84:1.1 .89:-1.2 1.02:0"), bum(".12:7 .32:-13 .5:-9 .62:-14 .78:-11 .89:11 1.0:0"), near(".12:20 .32:-30 .46:10 .58:-24 .7:12 .8:-10 .9:34 1.05:0"), far(".12:20 .32:-40 .46:0 .58:-36 .7:0 .8:-20 .9:26 1.05:0")))
    # Sussulta: si blocca. Tutta dritta in punta di zampe, rigida, le antenne tese; un attimo di niente; poi si rimette giu' a scatti.
    do("sussulta", y=".04:-4 .1:12 .26:12 .32:4 .38:4 .45:-2 .53:0", x=".1:-7 .26:-7 .4:-3 .55:0", head=".1:-19 .26:-19 .33:-8 .39:-8 .47:4 .55:0", reach=".1:-5 .26:-5 .4:0", lid=".08:0 .28:0 .31:1 .36:0", *many({f"{f}_x": f".04:0 .1:{v} .3:{v} .44:0" for f, v in (("fn", -10), ("ff", -10), ("mn", 3), ("hn", 11), ("hf", 9))},
       jaws(".04:.5 .1:-1.5 .26:-1.5 .33:.8 .45:0"), {"hips": ".05:3 .11:-10 .26:-10 .34:-3 .4:-3 .48:3 .56:0"}, near(".04:0 .1:-34 .26:-34 .36:14 .44:-4 .56:0"), far(".04:0 .1:-52 .26:-52 .36:10 .44:-6 .56:0")))
    roots = {foot: tuple(r.joints[foot]) for foot in r.feet}
    leash({title: clip for title, clip in made.items() if title in ("morde", "soffia", "posa", "chiama", "schiva", "teme", "pronto", "stanco", "trionfa", "esulta")}, roots, 12.0, pivot=tuple(r.pivot))
    blades = {bone: hull.pop(bone) for bone in ("jaw_near", "jaw_far")}
    for clip in made.values():
        reach(shell, droop(shell, clear(shell, touch(shell, clip, hull), blades), FEELERS), r.legs)
    return made
